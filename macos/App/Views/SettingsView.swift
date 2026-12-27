import ServiceManagement
import SwiftUI

struct SettingsView: View {
    var body: some View {
        TabView {
            Tab("Timer", systemImage: "timer") { TimerSettings() }
            Tab("Focus", systemImage: "moon") { FocusSettings() }
            Tab("Alerts", systemImage: "bell") { AlertSettings() }
            Tab("Menu Bar", systemImage: "menubar.rectangle") { MenuBarSettings() }
        }
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct TimerSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var preferences = model.preferences

        Form {
            Section("Length") {
                NumberRow(title: "Focus, min", value: $preferences.values.workMins, range: 1...120)
                NumberRow(title: "Short break, min", value: $preferences.values.shortBreakMins, range: 1...30)
                NumberRow(title: "Long break, min", value: $preferences.values.longBreakMins, range: 1...60)
                NumberRow(title: "Focus sessions per cycle", value: $preferences.values.cyclesBeforeLongBreak, range: 1...10)
            }
            Section {
                NumberRow(title: "Daily goal, sessions", value: $preferences.values.dailyGoal, range: 1...30)
                Toggle("Start next stage automatically", isOn: $preferences.values.autoStartNext)
                Toggle("Ask for a label before starting", isOn: $preferences.values.requireLabelOnStart)
            }
        }
        .formStyle(.grouped)
    }
}

private struct FocusSettings: View {
    @Environment(AppModel.self) private var model
    @State private var missingShortcuts: [String] = []

    var body: some View {
        @Bindable var preferences = model.preferences

        Form {
            Section {
                Toggle(isOn: $preferences.values.idlePauseEnabled) {
                    Text("Pause when I walk away")
                    Text("Time without keyboard or mouse input isn’t counted.")
                }
                if preferences.values.idlePauseEnabled {
                    NumberRow(title: "Away after, min", value: $preferences.values.idlePauseMins, range: 1...30)
                }
            }
            Section {
                Toggle(isOn: $preferences.values.dndEnabled) {
                    Text("Do Not Disturb while focusing")
                    if preferences.values.dndEnabled, !missingShortcuts.isEmpty {
                        Text("Create in the Shortcuts app: \(missingShortcuts.map { "“\($0)”" }.formatted(.list(type: .and))).")
                    }
                }
            }
        }
        .formStyle(.grouped)
        .task(id: preferences.values.dndEnabled) {
            if preferences.values.dndEnabled { missingShortcuts = await DoNotDisturb.missingShortcuts() }
        }
    }
}

private struct AlertSettings: View {
    @Environment(AppModel.self) private var model
    @State private var notificationsDenied = false

    var body: some View {
        @Bindable var preferences = model.preferences

        Form {
            Toggle("Sounds", isOn: $preferences.values.soundEnabled)
            Toggle(isOn: $preferences.values.notificationsEnabled) {
                Text("Notifications")
                if preferences.values.notificationsEnabled, notificationsDenied {
                    Text("Turned off in System Settings › Notifications.")
                }
            }
            Toggle(isOn: $preferences.values.fullScreenBreak) {
                Text("Full-screen breaks")
                Text("Covers all displays when a focus session ends. Press Esc to close.")
            }
        }
        .formStyle(.grouped)
        .task(id: preferences.values.notificationsEnabled) { notificationsDenied = await Notifier.isDenied() }
    }
}

private struct MenuBarSettings: View {
    @Environment(AppModel.self) private var model
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchAtLoginError: String?

    var body: some View {
        @Bindable var preferences = model.preferences

        Form {
            Section {
                Toggle(isOn: $preferences.values.liveActivityEnabled) {
                    Text("Live Activity")
                    Text("Shows the running timer as a pill. When off, the time appears next to the icon.")
                }
                Picker("Icon", selection: $preferences.values.menuBarStyle) {
                    ForEach(MenuBarStyle.allCases, id: \.self) { style in
                        Label { Text(style.title) } icon: { Image(nsImage: style.image(fractionRemaining: 0.7)) }
                    }
                }
            }
            Section {
                Toggle("Global shortcut", isOn: $preferences.values.hotKeyEnabled)
                if preferences.values.hotKeyEnabled {
                    LabeledContent("Start or pause") { HotKeyRecorder() }
                }
                Toggle(isOn: $launchesAtLogin) {
                    Text("Launch at login")
                    if let launchAtLoginError { Text(launchAtLoginError) }
                }
            }
        }
        .formStyle(.grouped)
        .onChange(of: launchesAtLogin) { applyLaunchAtLogin() }
    }

    private func applyLaunchAtLogin() {
        let service = SMAppService.mainApp
        guard launchesAtLogin != (service.status == .enabled) else { return }
        do {
            if launchesAtLogin { try service.register() } else { try service.unregister() }
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = error.localizedDescription
            launchesAtLogin = service.status == .enabled
        }
    }
}

private struct NumberRow: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                Text("\(value)").monospacedDigit()
                Stepper(title, value: $value, in: range).labelsHidden()
            }
        }
    }
}
