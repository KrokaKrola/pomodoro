import Foundation

/// What the desktop widget shows. The app writes it, the widget extension only reads it.
nonisolated struct WidgetSnapshot: Codable, Equatable {
    static let fileName = "widget.json"
    static let widgetKind = "TodayWidget"

    struct Day: Codable, Equatable {
        var date: Date
        var minutes: Int
    }

    var stage = Stage.work
    var isIdle = true
    var remainingSeconds = 25 * 60
    var totalSeconds = 25 * 60
    /// nil unless running
    var endDate: Date?
    var taskLabel = ""
    var dailyGoal = 8
    var streak = 0
    var todayPomodoros = 0
    /// Last seven days, today last.
    var week: [Day] = []
}
