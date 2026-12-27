import Observation
import SwiftUI

enum SettingsPage: Hashable {
    case general, timer, presets, focus, notifications, menuBar
    case preset(DurationPreset.ID)

    static let sidebarGroups: [[SettingsPage]] = [[.general], [.timer, .presets], [.focus, .notifications], [.menuBar]]

    var sidebarPage: SettingsPage {
        if case .preset = self { .presets } else { self }
    }

    var title: String {
        switch self {
        case .general: "General"
        case .timer: "Timer"
        case .presets, .preset: "Presets"
        case .focus: "Focus"
        case .notifications: "Notifications & Sound"
        case .menuBar: "Menu Bar"
        }
    }

    var summary: String {
        switch self {
        case .general: "Choose how Pomodoro starts and which shortcut controls it."
        case .timer: "Set how long you focus and rest, and how many sessions you aim for each day."
        case .presets, .preset: "Save sets of lengths and switch between them from the timer."
        case .focus: "Keep your focus time accurate and free of interruptions."
        case .notifications: "Choose how Pomodoro tells you that a session or break is over."
        case .menuBar: "Choose how the timer looks in the menu bar."
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape.fill"
        case .timer: "timer"
        case .presets, .preset: "square.stack.fill"
        case .focus: "moon.fill"
        case .notifications: "bell.badge.fill"
        case .menuBar: "menubar.rectangle"
        }
    }

    var color: Color {
        switch self {
        case .general, .menuBar: .gray
        case .timer: .red
        case .presets, .preset: .orange
        case .focus: .indigo
        case .notifications: .pink
        }
    }

    /// Names of the settings on the page, for search.
    private var contents: String {
        switch self {
        case .general: "launch at login global keyboard shortcut hot key"
        case .timer: "length minutes short long break sessions cycle daily goal start automatically label"
        case .presets, .preset: "length minutes classic custom"
        case .focus: "pause walk away idle do not disturb"
        case .notifications: "sounds alerts full-screen breaks"
        case .menuBar: "live activity icon ring hourglass"
        }
    }

    func matches(_ query: String) -> Bool {
        title.localizedStandardContains(query) || contents.localizedStandardContains(query)
    }
}

@Observable
final class SettingsNavigation {
    private var history: [SettingsPage] = [.general]
    private var position = 0

    var page: SettingsPage { history[position] }
    var canGoBack: Bool { position > 0 }
    var canGoForward: Bool { position < history.count - 1 }

    func open(_ page: SettingsPage) {
        guard page != self.page else { return }
        history = history[...position] + [page]
        position += 1
    }

    func goBack() { if canGoBack { position -= 1 } }
    func goForward() { if canGoForward { position += 1 } }

    /// For a page that no longer exists.
    func leave(_ page: SettingsPage, for replacement: SettingsPage) {
        history = history[...position].filter { $0 != page }
        if history.last != replacement { history.append(replacement) }
        position = history.count - 1
    }
}
