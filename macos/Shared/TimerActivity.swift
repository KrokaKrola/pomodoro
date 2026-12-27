import ActivityKit
import AppIntents

nonisolated struct TimerActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var stage: Stage
        var taskLabel: String
        var remainingSeconds: Int
        var totalSeconds: Int
        /// nil while paused
        var endDate: Date?

        var runningInterval: ClosedRange<Date>? {
            endDate.map { $0.addingTimeInterval(-TimeInterval(totalSeconds))...$0 }
        }
    }
}

/// Live Activity intents run in the app's process; the app fills these in at launch.
enum TimerIntentActions {
    static var toggle: () -> Void = {}
    static var skip: () -> Void = {}
}

struct ToggleTimerIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Pause or Resume Timer"
    static let isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        TimerIntentActions.toggle()
        return .result()
    }
}

struct SkipStageIntent: LiveActivityIntent {
    static let title: LocalizedStringResource = "Skip Stage"
    static let isDiscoverable = false

    @MainActor func perform() async throws -> some IntentResult {
        TimerIntentActions.skip()
        return .result()
    }
}
