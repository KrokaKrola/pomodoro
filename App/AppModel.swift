import AppKit
import Observation
import WidgetKit

enum MainTab: Hashable {
    case timer, statistics
}

enum Confirmation {
    case stop, startWithoutLabel
}

@Observable
final class AppModel {
    static let shared = AppModel()
    static let extensionMinutes = 5

    let preferences: PreferencesStore
    let statistics: StatisticsStore
    let engine: TimerEngine
    let liveActivity = LiveActivity()
    let settingsNavigation = SettingsNavigation()

    var tab = MainTab.timer
    var pendingConfirmation: Confirmation?
    private(set) var taskLabel = ""
    /// Text in the label field. Clicking a button doesn't end editing, so timer actions commit it.
    var labelDraft = ""
    private(set) var today = Date.now
    /// Set while the timer is paused because the user left.
    private(set) var pausedWhileAway = false
    /// The focus session the current break follows, for adding a note.
    private(set) var lastSessionID: FocusSession.ID?

    @ObservationIgnored private let files: AppFiles
    @ObservationIgnored private let notifier = Notifier()
    @ObservationIgnored private let doNotDisturb = DoNotDisturb()
    @ObservationIgnored private let awayMonitor = AwayMonitor()
    @ObservationIgnored private let breakScreen = BreakScreen()
    @ObservationIgnored private lazy var hotKey = GlobalHotKey { [weak self] in self?.toggleTimer() }
    @ObservationIgnored private var appNapBlocker: NSObjectProtocol?
    @ObservationIgnored private var autosave: Timer?
    @ObservationIgnored private var terminationSignal: DispatchSourceSignal?
    @ObservationIgnored private var lastWidgetSnapshot: WidgetSnapshot?

    init(files: AppFiles = .standard) {
        files.importTauriDataIfNeeded()
        self.files = files
        preferences = PreferencesStore(file: files.preferences)
        statistics = StatisticsStore(file: files.statistics, sessionsFile: files.focusLog, breaksFile: files.breakLog)
        engine = TimerEngine(preferences: preferences)

        if let saved = files.session.load() {
            engine.restore(saved.timer)
            taskLabel = saved.taskLabel
            labelDraft = taskLabel
        }
        engine.onEvent = { [weak self] in self?.handle($0) }
        preferences.onChange = { [weak self] in self?.applyPreferences() }
        awayMonitor.onAway = { [weak self] in self?.pauseWhileAway(idleSeconds: $0) }
        awayMonitor.onReturn = { [weak self] in self?.welcomeBack() }
        notifier.onAction = { [weak self] in self?.perform($0) }
        TimerIntentActions.toggle = { [weak self] in self?.engine.toggle() }
        TimerIntentActions.skip = { [weak self] in self?.engine.skip() }
        registerHotKey()
        syncLiveActivity()
        syncWidget()
        observeSystem()
    }

    var todayStats: DayStats { statistics.day(today) }

    var needsLabelConfirmation: Bool {
        engine.status == .idle && engine.stage == .work
            && preferences.values.requireLabelOnStart && taskLabel.isEmpty
    }

    // MARK: Actions

    func toggleTimer() {
        commitLabelDraft()
        if needsLabelConfirmation {
            tab = .timer
            pendingConfirmation = .startWithoutLabel
        } else {
            engine.toggle()
        }
    }

    func requestStop() {
        tab = .timer
        pendingConfirmation = .stop
    }

    func confirm(_ confirmation: Confirmation) {
        switch confirmation {
        case .stop: engine.reset()
        case .startWithoutLabel: engine.start()
        }
    }

    func extendFocus() {
        engine.extendFocus(byMinutes: Self.extensionMinutes)
    }

    func setLabel(_ text: String) {
        let label = statistics.values.canonicalLabel(for: text)
        labelDraft = label
        guard label != taskLabel else { return }
        taskLabel = label
        saveSession()
        syncLiveActivity()
        syncWidget()
    }

    func commitLabelDraft() {
        if labelDraft != taskLabel { setLabel(labelDraft) }
    }

    func renameLabels(_ labels: Set<String>, to new: String) {
        let new = new.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !new.isEmpty else { return }
        statistics.rename(labels, to: new)
        if labels.contains(taskLabel) { setLabel(new) }
    }

    // MARK: Timer events

    private func handle(_ event: TimerEvent) {
        commitLabelDraft()
        switch event {
        case .stateChanged:
            if engine.status != .paused { pausedWhileAway = false }
            if engine.stage == .work { breakScreen.hide() }
            saveSession()
            syncDoNotDisturb()
            syncAppNap()
            syncAwayMonitor()
            syncLiveActivity()
            syncWidget()
            if engine.status == .running, preferences.values.notificationsEnabled {
                notifier.requestAuthorizationIfUndecided()
            }
        case let .focusCredited(minutes, completed):
            let session = FocusSession(
                label: taskLabel, start: engine.stageStartedAt ?? .now, end: .now, minutes: minutes, completed: completed)
            today = .now
            statistics.record(session)
            lastSessionID = session.id
        case let .breakTaken(stage):
            statistics.record(BreakRecord(stage: stage, start: engine.stageStartedAt ?? .now, end: .now))
        case let .stageEnded(finished, next, skipped):
            announce(finished: finished, next: next, skipped: skipped)
            if finished == .work, !skipped, preferences.values.fullScreenBreak { breakScreen.show(model: self) }
        }
    }

    private func announce(finished: Stage, next: Stage, skipped: Bool) {
        if preferences.values.soundEnabled {
            NSSound(named: finished == .work ? "Hero" : "Glass")?.play()
        }
        guard preferences.values.notificationsEnabled, !skipped else { return }
        let verb = engine.status == .running ? "Starting" : "Up next:"
        notifier.post(
            finished == .work ? .focusEnded : .breakEnded,
            title: finished == .work ? "Focus session complete" : "Break over, time to focus",
            body: "\(verb) \(next.title)")
    }

    private func perform(_ action: Notifier.Action) {
        switch action {
        case .start: engine.start()
        case .extendFocus: extendFocus()
        }
    }

    // MARK: Away

    private func pauseWhileAway(idleSeconds: Int) {
        guard engine.status == .running else { return }
        engine.pause(discardingSeconds: idleSeconds)
        pausedWhileAway = true
    }

    private func welcomeBack() {
        guard pausedWhileAway, preferences.values.notificationsEnabled else { return }
        notifier.post(.welcomeBack, title: "Welcome back", body: "The timer paused while you were away.")
    }

    /// Keeps watching after an automatic pause, to notice the return.
    private func syncAwayMonitor() {
        guard !pausedWhileAway else { return }
        if engine.status == .running, engine.stage == .work, preferences.values.idlePauseEnabled {
            awayMonitor.watch(limitSeconds: preferences.values.idlePauseMins * 60)
        } else if engine.status != .paused {
            awayMonitor.stop()
        }
    }

    // MARK: Syncing

    private func applyPreferences() {
        engine.applyDurationsIfIdle()
        syncDoNotDisturb()
        syncAwayMonitor()
        syncLiveActivity()
        syncWidget()
        registerHotKey()
    }

    /// Carbon captures the hot key globally, so it must be off while a new one is being recorded.
    func registerHotKey(whileRecording: Bool = false) {
        let isOn = preferences.values.hotKeyEnabled && !whileRecording
        hotKey.register(isOn ? preferences.values.hotKey : nil)
    }

    /// A paused focus session keeps whatever mode it already has.
    private func syncDoNotDisturb() {
        guard preferences.values.dndEnabled, engine.stage == .work, engine.status != .idle else {
            doNotDisturb.disableIfActive()
            return
        }
        if engine.status == .running { doNotDisturb.enable() }
    }

    func testDoNotDisturb() async {
        doNotDisturb.enable()
        try? await Task.sleep(for: .seconds(3))
        syncDoNotDisturb()
    }

    private func syncAppNap() {
        if engine.status == .running {
            appNapBlocker = appNapBlocker ?? ProcessInfo.processInfo.beginActivity(
                options: .userInitiatedAllowingIdleSystemSleep, reason: "Timer is running")
        } else if let blocker = appNapBlocker {
            ProcessInfo.processInfo.endActivity(blocker)
            appNapBlocker = nil
        }
    }

    private func syncLiveActivity() {
        guard engine.status != .idle, preferences.values.liveActivityEnabled else { return liveActivity.end() }
        liveActivity.show(LiveActivity.State(
            stage: engine.stage,
            taskLabel: taskLabel,
            remainingSeconds: engine.remainingSeconds,
            totalSeconds: engine.totalSeconds,
            endDate: engine.expectedEnd))
    }

    private func syncWidget() {
        let stats = statistics.values
        let week = (0..<7).reversed().compactMap { Calendar.current.date(byAdding: .day, value: -$0, to: today) }
        let snapshot = WidgetSnapshot(
            stage: engine.stage,
            isIdle: engine.status == .idle,
            remainingSeconds: engine.remainingSeconds,
            totalSeconds: engine.totalSeconds,
            endDate: engine.expectedEnd,
            taskLabel: taskLabel,
            dailyGoal: preferences.values.dailyGoal,
            streak: stats.streak(asOf: today),
            todayPomodoros: todayStats.pomodoros,
            week: week.map { WidgetSnapshot.Day(date: $0, minutes: statistics.day($0).focusMinutes) })
        guard snapshot != lastWidgetSnapshot else { return }
        lastWidgetSnapshot = snapshot
        files.widget.save(snapshot)
        WidgetCenter.shared.reloadTimelines(ofKind: WidgetSnapshot.widgetKind)
    }

    private func saveSession() {
        files.session.save(SavedSession(timer: engine.snapshot, taskLabel: taskLabel))
    }

    // MARK: System

    private func observeSystem() {
        autosave = .scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.engine.status == .running else { return }
                self.saveSession()
            }
        }
        observe(.default, .NSCalendarDayChanged) { model in
            model.today = .now
            model.syncWidget()
        }
        observe(.default, NSApplication.willTerminateNotification) { $0.cleanUpBeforeQuitting() }
        // The countdown stops during sleep, so the end date moves.
        observe(NSWorkspace.shared.notificationCenter, NSWorkspace.didWakeNotification) { model in
            model.syncLiveActivity()
            model.syncWidget()
        }
        quitCleanlyWhenKilled()
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name, _ action: @escaping @MainActor @Sendable (AppModel) -> Void) {
        center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                if let self { action(self) }
            }
        }
    }

    private func cleanUpBeforeQuitting() {
        engine.pause()
        doNotDisturb.disableIfActive()
        liveActivity.endBeforeQuitting()
    }

    /// `kill` skips `willTerminate`, which would leave the Live Activity in the menu bar.
    /// Exits directly, because an open alert blocks `NSApp.terminate`.
    private func quitCleanlyWhenKilled() {
        signal(SIGTERM, SIG_IGN)
        let source = DispatchSource.makeSignalSource(signal: SIGTERM, queue: .main)
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated { self?.cleanUpBeforeQuitting() }
            exit(0)
        }
        source.resume()
        terminationSignal = source
    }
}
