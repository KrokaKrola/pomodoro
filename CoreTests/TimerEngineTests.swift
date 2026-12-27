import Testing

@MainActor
final class TimerEngineTests {
    private let preferences = PreferencesStore()
    private var now = 1000.0
    private var events: [TimerEvent] = []
    private lazy var engine: TimerEngine = {
        let engine = TimerEngine(preferences: preferences, awakeTime: { [unowned self] in now }, ticksAutomatically: false)
        engine.onEvent = { [unowned self] in if $0 != .stateChanged { events.append($0) } }
        return engine
    }()

    private func pass(minutes: Double) {
        now += minutes * 60
        engine.tick()
    }

    @Test func countsDownFromClockNotTicks() {
        engine.start()
        pass(minutes: 10)
        #expect(engine.clockText == "15:00")
    }

    @Test func pauseFreezesTime() {
        engine.start()
        pass(minutes: 5)
        engine.pause()
        pass(minutes: 60)
        engine.start()
        pass(minutes: 1)
        #expect(engine.clockText == "19:00")
    }

    @Test func completingFocusCreditsItAndWaitsAtBreak() {
        engine.start()
        pass(minutes: 25)
        #expect(events == [
            .focusCredited(minutes: 25, completed: true),
            .stageEnded(finished: .work, next: .shortBreak, skipped: false),
        ])
        #expect(engine.stage == .shortBreak)
        #expect(engine.status == .idle)
        #expect(engine.clockText == "05:00")
    }

    @Test func autoStartRunsNextStage() {
        preferences.values.autoStartNext = true
        engine.start()
        pass(minutes: 25)
        #expect(engine.status == .running)
        pass(minutes: 5)
        #expect(engine.stage == .work)
        #expect(engine.currentPomodoro == 2)
    }

    @Test func longBreakFollowsLastSessionAndRestartsCycle() {
        preferences.values.autoStartNext = true
        preferences.values.cyclesBeforeLongBreak = 2
        engine.start()
        pass(minutes: 25)
        pass(minutes: 5)
        pass(minutes: 25)
        #expect(engine.stage == .longBreak)
        #expect(engine.currentPomodoro == 1)
    }

    @Test func skippingFocusCreditsOnlyWholeMinutesWorked() {
        engine.start()
        pass(minutes: 7.5)
        engine.skip()
        #expect(events.first == .focusCredited(minutes: 7, completed: false))
        #expect(engine.stage == .shortBreak)
    }

    @Test func removedMinutesAreNotCredited() {
        engine.start()
        pass(minutes: 5)
        for _ in 0..<10 { engine.adjust(bySeconds: -60) }
        #expect(engine.clockText == "10:00")
        pass(minutes: 10)
        #expect(events.first == .focusCredited(minutes: 15, completed: true))
    }

    @Test func addedMinutesAreCreditedAndCappedAtStageLength() {
        engine.start()
        pass(minutes: 2)
        for _ in 0..<5 { engine.adjust(bySeconds: 60) }
        #expect(engine.clockText == "25:00")
        pass(minutes: 25)
        #expect(events.first == .focusCredited(minutes: 27, completed: true))
    }

    @Test func skippingIdleBreakReturnsToFocusSilently() {
        engine.start()
        engine.skip()
        events = []
        engine.skip()
        #expect(engine.stage == .work)
        #expect(engine.currentPomodoro == 2)
        #expect(events.isEmpty)
    }

    @Test func idleFocusCannotBeSkipped() {
        engine.skip()
        #expect(engine.isAtCycleStart)
    }

    @Test func resetReturnsToFirstSession() {
        engine.start()
        engine.skip()
        engine.reset()
        #expect(engine.isAtCycleStart)
        #expect(engine.clockText == "25:00")
    }

    @Test func durationChangesApplyToIdleStageOnly() {
        engine.start()
        preferences.values.workMins = 50
        engine.applyDurationsIfIdle()
        #expect(engine.totalSeconds == 25 * 60)
        engine.skip()
        preferences.values.shortBreakMins = 7
        engine.applyDurationsIfIdle()
        #expect(engine.stage == .shortBreak)
        #expect(engine.clockText == "07:00")
    }

    @Test func timeAwayIsGivenBack() {
        engine.start()
        pass(minutes: 10)
        engine.pause(discardingSeconds: 5 * 60)
        #expect(engine.status == .paused)
        #expect(engine.clockText == "20:00")
        engine.skip()
        #expect(events.first == .focusCredited(minutes: 5, completed: false))
    }

    @Test func extendingFocusAddsMinutesNotAnotherPomodoro() {
        engine.start()
        pass(minutes: 25)
        #expect(engine.canExtendFocus)
        events = []
        engine.extendFocus(byMinutes: 5)
        #expect(engine.stage == .work)
        #expect(engine.currentPomodoro == 1)
        pass(minutes: 5)
        #expect(events.first == .focusCredited(minutes: 5, completed: false))
        #expect(engine.stage == .shortBreak)
        #expect(engine.currentPomodoro == 2)
        #expect(engine.clockText == "05:00")
    }

    @Test func skippedFocusCannotBeExtended() {
        engine.start()
        engine.skip()
        #expect(!engine.canExtendFocus)
    }

    @Test func restoresInterruptedSessionAsPaused() {
        engine.start()
        pass(minutes: 10)
        let restored = TimerEngine(preferences: preferences, ticksAutomatically: false)
        restored.restore(engine.snapshot)
        #expect(restored.status == .paused)
        #expect(restored.clockText == "15:00")
    }

    @Test func planCoversTheRestOfTheCycle() {
        #expect(engine.upcoming.map(\.stage) == [
            .shortBreak, .work, .shortBreak, .work, .shortBreak, .work, .longBreak,
        ])
        #expect(engine.upcoming.compactMap(\.session) == [2, 3, 4])
        #expect(engine.secondsUntilLongBreak == (4 * 25 + 3 * 5) * 60)
    }

    @Test func planFollowsManualSkips() {
        engine.start()
        pass(minutes: 10)
        engine.skip()
        #expect(engine.stage == .shortBreak)
        #expect(engine.upcoming.compactMap(\.session) == [2, 3, 4])
        engine.skip()
        #expect(engine.upcoming.compactMap(\.session) == [3, 4])
        #expect(engine.secondsUntilLongBreak == (3 * 25 + 2 * 5) * 60)
    }

    @Test func planEndsWithTheLongBreak() {
        for _ in 1...3 {
            engine.start()
            engine.skip()
            engine.skip()
        }
        #expect(engine.upcoming.map(\.stage) == [.longBreak])
        engine.start()
        engine.skip()
        #expect(engine.stage == .longBreak)
        #expect(engine.upcoming.isEmpty)
        #expect(engine.secondsUntilLongBreak == nil)
    }

    @Test func onlyStartedBreaksAreReported() {
        engine.start()
        pass(minutes: 25)
        engine.skip()
        #expect(!events.contains(.breakTaken(.shortBreak)))
        engine.start()
        pass(minutes: 25)
        engine.start()
        pass(minutes: 2)
        engine.extendFocus(byMinutes: 5)
        #expect(events.last == .breakTaken(.shortBreak))
    }
}
