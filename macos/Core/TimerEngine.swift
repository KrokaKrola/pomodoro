import Foundation
import Observation

enum TimerStatus {
    case idle, running, paused
}

enum TimerEvent: Equatable {
    case stateChanged
    case focusCredited(minutes: Int, completed: Bool)
    /// Sent while `stageStartedAt` still belongs to the break.
    case breakTaken(Stage)
    case stageEnded(finished: Stage, next: Stage, skipped: Bool)
}

struct PlannedStage: Equatable {
    var stage: Stage
    /// Position in the cycle, for focus sessions.
    var session: Int?
    var seconds: Int
}

struct TimerSnapshot: Codable, Equatable {
    var stage: Stage
    var remainingSeconds: Int
    var totalSeconds: Int
    var currentPomodoro: Int
    var manuallyRemovedSeconds: Int
    var stageStartedAt: Date?
    var isExtension: Bool?
}

@Observable
final class TimerEngine {
    private(set) var stage = Stage.work
    private(set) var status = TimerStatus.idle
    private(set) var remainingSeconds: Int
    private(set) var totalSeconds: Int
    private(set) var currentPomodoro = 1
    /// Wall-clock moment the current stage first ran.
    private(set) var stageStartedAt: Date?
    private(set) var isExtension = false
    /// Set during the break after a completed focus session, so it can be extended.
    private var justFinishedPomodoro: Int?

    @ObservationIgnored var onEvent: ((TimerEvent) -> Void)?
    @ObservationIgnored private var deadline: TimeInterval = 0
    @ObservationIgnored private var manuallyRemovedSeconds = 0
    @ObservationIgnored private var ticker: Task<Void, Never>?

    private let preferences: PreferencesStore
    private let awakeTime: () -> TimeInterval
    private let ticksAutomatically: Bool

    /// `systemUptime` excludes sleep, so closing the lid pauses the countdown.
    init(
        preferences: PreferencesStore,
        awakeTime: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime },
        ticksAutomatically: Bool = true
    ) {
        self.preferences = preferences
        self.awakeTime = awakeTime
        self.ticksAutomatically = ticksAutomatically
        let seconds = preferences.values.seconds(for: .work)
        remainingSeconds = seconds
        totalSeconds = seconds
    }

    // MARK: Derived state

    var fractionRemaining: Double {
        totalSeconds > 0 ? Double(remainingSeconds) / Double(totalSeconds) : 1
    }

    var clockText: String {
        String(format: "%02d:%02d", remainingSeconds / 60, remainingSeconds % 60)
    }

    var isAtCycleStart: Bool { status == .idle && stage == .work && currentPomodoro == 1 }
    var canSkip: Bool { status != .idle || stage.isBreak }
    var canExtendFocus: Bool { stage.isBreak && justFinishedPomodoro != nil }
    var canAddMinute: Bool { status != .idle && remainingSeconds < totalSeconds }
    var canRemoveMinute: Bool { status != .idle && remainingSeconds > 0 }

    private var focusedSeconds: Int { totalSeconds - remainingSeconds - manuallyRemovedSeconds }

    /// nil unless running; moves later if the Mac sleeps. Reads `remainingSeconds` so views follow every change.
    var expectedEnd: Date? {
        guard status == .running, remainingSeconds > 0 else { return nil }
        return Date.now.addingTimeInterval(deadline - awakeTime())
    }

    /// Everything after the current stage, up to and including the long break.
    var upcoming: [PlannedStage] {
        guard stage != .longBreak else { return [] }
        let preferences = preferences.values
        let lastSession = preferences.cyclesBeforeLongBreak

        func breakAfter(_ session: Int) -> PlannedStage {
            let next: Stage = session >= lastSession ? .longBreak : .shortBreak
            return PlannedStage(stage: next, seconds: preferences.seconds(for: next))
        }
        var plan = stage == .work ? [breakAfter(currentPomodoro)] : []
        let nextSession = stage == .work ? currentPomodoro + 1 : currentPomodoro
        guard nextSession <= lastSession else { return plan }
        for session in nextSession...lastSession {
            plan.append(PlannedStage(stage: .work, session: session, seconds: preferences.seconds(for: .work)))
            plan.append(breakAfter(session))
        }
        return plan
    }

    /// nil during the long break.
    var secondsUntilLongBreak: Int? {
        guard stage != .longBreak else { return nil }
        return upcoming.dropLast().map(\.seconds).reduce(remainingSeconds, +)
    }

    // MARK: Actions

    func start() {
        guard status != .running else { return }
        run()
        onEvent?(.stateChanged)
    }

    func pause() {
        guard status == .running else { return }
        tick()
        guard status == .running else { return }
        status = .paused
        ticker?.cancel()
        onEvent?(.stateChanged)
    }

    /// Pauses and gives back the time spent away from the Mac.
    func pause(discardingSeconds idle: Int) {
        guard status == .running else { return }
        remainingSeconds = min(totalSeconds, remainingSeconds + idle)
        status = .paused
        ticker?.cancel()
        onEvent?(.stateChanged)
    }

    /// Leaves the break and continues the focus session that just ended.
    func extendFocus(byMinutes minutes: Int) {
        guard stage.isBreak, let pomodoro = justFinishedPomodoro else { return }
        reportBreak()
        enter(.work)
        currentPomodoro = pomodoro
        isExtension = true
        totalSeconds = minutes * 60
        remainingSeconds = totalSeconds
        run()
        onEvent?(.stateChanged)
    }

    func toggle() {
        status == .running ? pause() : start()
    }

    func skip() {
        guard canSkip else { return }
        if status == .idle {
            enter(.work)
            onEvent?(.stateChanged)
        } else {
            endStage(skipped: true)
        }
    }

    func reset() {
        creditPartialFocus()
        reportBreak()
        currentPomodoro = 1
        enter(.work)
        onEvent?(.stateChanged)
    }

    func adjust(bySeconds delta: Int) {
        guard status != .idle else { return }
        let adjusted = min(max(remainingSeconds + delta, 0), totalSeconds)
        let change = adjusted - remainingSeconds
        manuallyRemovedSeconds -= change
        deadline += TimeInterval(change)
        remainingSeconds = adjusted
        if status == .running, adjusted == 0 {
            endStage(skipped: false)
        } else {
            onEvent?(.stateChanged)
        }
    }

    func tick() {
        guard status == .running else { return }
        let left = max(0, Int((deadline - awakeTime()).rounded(.up)))
        if left != remainingSeconds { remainingSeconds = min(left, totalSeconds) }
        if left == 0 { endStage(skipped: false) }
    }

    func applyDurationsIfIdle() {
        guard status == .idle else { return }
        enter(stage)
    }

    // MARK: Persistence

    var snapshot: TimerSnapshot {
        TimerSnapshot(
            stage: stage, remainingSeconds: remainingSeconds, totalSeconds: totalSeconds,
            currentPomodoro: currentPomodoro, manuallyRemovedSeconds: manuallyRemovedSeconds,
            stageStartedAt: stageStartedAt, isExtension: isExtension)
    }

    func restore(_ saved: TimerSnapshot) {
        currentPomodoro = max(1, saved.currentPomodoro)
        enter(saved.stage)
        guard (1..<max(1, saved.totalSeconds)).contains(saved.remainingSeconds) else { return }
        totalSeconds = saved.totalSeconds
        remainingSeconds = saved.remainingSeconds
        manuallyRemovedSeconds = saved.manuallyRemovedSeconds
        stageStartedAt = saved.stageStartedAt
        isExtension = saved.isExtension ?? false
        status = .paused
    }

    // MARK: Internals

    private func run() {
        deadline = awakeTime() + TimeInterval(remainingSeconds)
        status = .running
        stageStartedAt = stageStartedAt ?? .now
        startTicker()
    }

    private func enter(_ newStage: Stage) {
        ticker?.cancel()
        stage = newStage
        status = .idle
        totalSeconds = preferences.values.seconds(for: newStage)
        remainingSeconds = totalSeconds
        manuallyRemovedSeconds = 0
        stageStartedAt = nil
        isExtension = false
        if newStage == .work { justFinishedPomodoro = nil }
    }

    private func endStage(skipped: Bool) {
        let finished = stage
        let finishedPomodoro = currentPomodoro
        if finished == .work {
            if skipped {
                creditPartialFocus()
            } else {
                onEvent?(.focusCredited(minutes: max(0, focusedSeconds) / 60, completed: !isExtension))
            }
        }
        reportBreak()
        enter(stageAfterCurrent())
        if finished == .work, !skipped { justFinishedPomodoro = finishedPomodoro }
        if preferences.values.autoStartNext { run() }
        onEvent?(.stageEnded(finished: finished, next: stage, skipped: skipped))
        onEvent?(.stateChanged)
    }

    private func stageAfterCurrent() -> Stage {
        guard stage == .work else { return .work }
        if currentPomodoro >= preferences.values.cyclesBeforeLongBreak {
            currentPomodoro = 1
            return .longBreak
        }
        currentPomodoro += 1
        return .shortBreak
    }

    private func creditPartialFocus() {
        guard stage == .work, status != .idle else { return }
        let minutes = focusedSeconds / 60
        if minutes > 0 { onEvent?(.focusCredited(minutes: minutes, completed: false)) }
    }

    private func reportBreak() {
        if stage.isBreak, status != .idle { onEvent?(.breakTaken(stage)) }
    }

    private func startTicker() {
        ticker?.cancel()
        guard ticksAutomatically else { return }
        ticker = Task { [weak self] in
            while let delay = self?.delayUntilNextSecond, !Task.isCancelled {
                try? await Task.sleep(for: .seconds(delay), tolerance: .milliseconds(20), clock: .suspending)
                guard !Task.isCancelled else { return }
                self?.tick()
            }
        }
    }

    private var delayUntilNextSecond: TimeInterval {
        let left = deadline - awakeTime()
        let justPastBoundary = 0.005
        return max(0, left - (left.rounded(.up) - 1)) + justPastBoundary
    }
}
