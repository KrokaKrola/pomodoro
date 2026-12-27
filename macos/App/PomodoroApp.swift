import SwiftUI

@main
struct PomodoroApp: App {
    /// Also names the saved window frame.
    static let mainWindowID = "focus"
    static let settingsWindowID = "settings"

    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    private let model = AppModel.shared

    var body: some Scene {
        Window("Pomodoro", id: Self.mainWindowID) {
            MainView()
                .environment(model)
        }
        .defaultSize(width: 900, height: 560)
        .windowResizability(.contentMinSize)
        .commands { TimerCommands(model: model) }

        // A `Settings` scene would force the centered toolbar of tabbed preferences.
        Window("Settings", id: Self.settingsWindowID) {
            SettingsView()
                .environment(model)
        }
        .defaultSize(width: 715, height: 640)
        .windowResizability(.contentSize)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
        .commandsRemoved()

        MenuBarExtra {
            MenuBarView()
                .environment(model)
        } label: {
            MenuBarLabel(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }
}

private struct TimerCommands: Commands {
    let model: AppModel

    var body: some Commands {
        CommandGroup(replacing: .appSettings) { SettingsMenuItem() }
        CommandMenu("Timer") { TimerMenu(model: model) }
        CommandGroup(before: .toolbar) { ViewMenu(model: model) }
    }
}

private struct SettingsMenuItem: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Settings…", systemImage: "gearshape") { openWindow(id: PomodoroApp.settingsWindowID) }
            .keyboardShortcut(",")
    }
}

/// Items stay enabled: SwiftUI refreshes them only when the menu opens, so a stale disabled item would block its shortcut.
private struct TimerMenu: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button(model.engine.status.primaryActionTitle) {
            if model.needsLabelConfirmation { openWindow(id: PomodoroApp.mainWindowID) }
            model.toggleTimer()
        }
        .keyboardShortcut(.return)

        Button("Skip") { model.engine.skip() }
            .keyboardShortcut(.rightArrow, modifiers: [.command, .option])

        Button("Stop…") {
            guard !model.engine.isAtCycleStart else { return }
            openWindow(id: PomodoroApp.mainWindowID)
            model.requestStop()
        }
        .keyboardShortcut(".")

        Divider()

        Button("Add 1 Minute") { model.engine.adjust(bySeconds: 60) }
            .keyboardShortcut("+")
        Button("Remove 1 Minute") { model.engine.adjust(bySeconds: -60) }
            .keyboardShortcut("-")
        Button("Extend Focus by \(AppModel.extensionMinutes) Minutes", action: model.extendFocus)
            .keyboardShortcut("e")
    }
}

private struct ViewMenu: View {
    let model: AppModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button("Timer") { show(.timer) }.keyboardShortcut("1")
        Button("Statistics") { show(.statistics) }.keyboardShortcut("2")
        Divider()
    }

    private func show(_ tab: MainTab) {
        openWindow(id: PomodoroApp.mainWindowID)
        model.tab = tab
    }
}
