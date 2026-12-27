import AppIntents

struct StartTimerIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Timer"
    static let description = IntentDescription("Starts or resumes the current stage.")

    @Parameter(title: "Label", description: "What you are working on")
    var label: String?

    @MainActor func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppModel.shared
        if let label, !label.isEmpty { model.setLabel(label) }
        model.engine.start()
        return .result(dialog: "\(model.engine.stage.title): \(model.engine.clockText) left")
    }
}

struct PauseTimerIntent: AppIntent {
    static let title: LocalizedStringResource = "Pause Timer"

    @MainActor func perform() async throws -> some IntentResult {
        AppModel.shared.engine.pause()
        return .result()
    }
}

struct StopTimerIntent: AppIntent {
    static let title: LocalizedStringResource = "Stop Timer"
    static let description = IntentDescription("Stops the timer and restarts the cycle.")

    @MainActor func perform() async throws -> some IntentResult {
        AppModel.shared.engine.reset()
        return .result()
    }
}

struct SkipTimerStageIntent: AppIntent {
    static let title: LocalizedStringResource = "Skip to Next Stage"

    @MainActor func perform() async throws -> some IntentResult {
        AppModel.shared.engine.skip()
        return .result()
    }
}

struct TodayFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Today’s Focus Time"
    static let description = IntentDescription("Returns the minutes focused today.")

    @MainActor func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let today = AppModel.shared.todayStats
        return .result(value: today.focusMinutes, dialog: "\(today.pomodoros) sessions, \(today.focusMinutes.compactDuration) of focus today")
    }
}

struct PomodoroShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: StartTimerIntent(), phrases: ["Start \(.applicationName)", "Start a \(.applicationName) timer"],
            shortTitle: "Start Timer", systemImageName: "play.fill")
        AppShortcut(
            intent: PauseTimerIntent(), phrases: ["Pause \(.applicationName)"],
            shortTitle: "Pause Timer", systemImageName: "pause.fill")
        AppShortcut(
            intent: TodayFocusIntent(), phrases: ["How long did I focus in \(.applicationName)"],
            shortTitle: "Today’s Focus", systemImageName: "chart.bar.fill")
    }
}
