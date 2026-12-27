import ServiceManagement
import SwiftUI

struct GeneralSettings: View {
    @Environment(AppModel.self) private var model
    @State private var launchesAtLogin = SMAppService.mainApp.status == .enabled
    @State private var launchAtLoginError: String?

    var body: some View {
        @Bindable var preferences = model.preferences

        Section {
            Toggle(isOn: $launchesAtLogin) {
                Text("Launch at login")
                if let launchAtLoginError { Text(launchAtLoginError) }
            }
            .onChange(of: launchesAtLogin) { applyLaunchAtLogin() }
        }
        Section {
            Toggle(isOn: $preferences.values.hotKeyEnabled) {
                Text("Global shortcut")
                Text("Starts or pauses the timer from any app.")
            }
            if preferences.values.hotKeyEnabled {
                LabeledContent("Start or pause") { HotKeyRecorder() }
            }
        }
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

struct TimerSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var preferences = model.preferences

        Section {
            Picker("Preset", selection: presetSelection) {
                ForEach(preferences.values.presets) { Text($0.displayName).tag(Optional($0.id)) }
                if preferences.values.preset == nil {
                    Divider()
                    Text("Custom").tag(DurationPreset.ID?.none)
                }
            }
            NumberRow(title: "Focus, min", value: $preferences.values.workMins, range: DurationPreset.workRange)
            NumberRow(title: "Short break, min", value: $preferences.values.shortBreakMins, range: DurationPreset.shortBreakRange)
            NumberRow(title: "Long break, min", value: $preferences.values.longBreakMins, range: DurationPreset.longBreakRange)
            NumberRow(title: "Focus sessions per cycle", value: $preferences.values.cyclesBeforeLongBreak, range: DurationPreset.sessionsRange)
        } footer: {
            if preferences.values.preset == nil {
                Button("Save as Preset…", action: model.addPreset)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        Section {
            NumberRow(title: "Daily goal, sessions", value: $preferences.values.dailyGoal, range: 1...30)
        }
        Section {
            Toggle("Start next stage automatically", isOn: $preferences.values.autoStartNext)
            Toggle("Ask for a label before starting", isOn: $preferences.values.requireLabelOnStart)
        }
    }

    private var presetSelection: Binding<DurationPreset.ID?> {
        Binding { model.preferences.values.preset?.id } set: { id in
            if let preset = model.preferences.values.presets.first(where: { $0.id == id }) {
                model.preferences.values.apply(preset)
            }
        }
    }
}

struct FocusSettings: View {
    @Environment(AppModel.self) private var model
    @State private var missingShortcuts: [String]?
    @State private var isTestingDND = false

    var body: some View {
        @Bindable var preferences = model.preferences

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
                Text("macOS allows this only through the Shortcuts app.")
            }
            if preferences.values.dndEnabled, let missingShortcuts {
                if missingShortcuts.isEmpty { dndTest } else { dndSetup(missingShortcuts) }
            }
        }
        .task(id: preferences.values.dndEnabled) { await findMissingShortcuts() }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await findMissingShortcuts() }
        }
    }

    @ViewBuilder
    private func dndSetup(_ missingShortcuts: [String]) -> some View {
        Text("Add each shortcut below: click Add, confirm with “Add Shortcut” in the window that opens, then come back here.")
            .foregroundStyle(.secondary)
        ForEach(missingShortcuts, id: \.self) { shortcut in
            LabeledContent("“\(shortcut)” shortcut") {
                Button("Add…") { DoNotDisturb.openForAdding(shortcut) }
            }
        }
    }

    private var dndTest: some View {
        LabeledContent {
            Button("Test") {
                isTestingDND = true
                Task {
                    await model.testDoNotDisturb()
                    isTestingDND = false
                }
            }
            .disabled(isTestingDND || model.engine.status != .idle)
        } label: {
            Label("Shortcuts added", systemImage: "checkmark.circle.fill")
            Text("Test turns Do Not Disturb on for 3 seconds. If macOS asks for permission, allow it.")
        }
    }

    private func findMissingShortcuts() async {
        guard model.preferences.values.dndEnabled else { return }
        missingShortcuts = await DoNotDisturb.missingShortcuts()
    }
}

struct NotificationSettings: View {
    @Environment(AppModel.self) private var model
    @State private var notificationsDenied = false

    var body: some View {
        @Bindable var preferences = model.preferences

        Section {
            Toggle(isOn: $preferences.values.notificationsEnabled) {
                Text("Notifications")
                if preferences.values.notificationsEnabled, notificationsDenied {
                    Text("Turned off in System Settings › Notifications.")
                }
            }
            Toggle("Sounds", isOn: $preferences.values.soundEnabled)
        }
        .task(id: preferences.values.notificationsEnabled) { notificationsDenied = await Notifier.isDenied() }
        Section {
            Toggle(isOn: $preferences.values.fullScreenBreak) {
                Text("Full-screen breaks")
                Text("Covers all displays when a focus session ends. Press Esc to close.")
            }
        }
    }
}

struct MenuBarSettings: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var preferences = model.preferences

        Section {
            Toggle(isOn: $preferences.values.liveActivityEnabled) {
                Text("Live Activity")
                Text("Shows the running timer as a pill. When off, the time appears next to the icon.")
            }
        }
        Section {
            Picker("Icon", selection: $preferences.values.menuBarStyle) {
                ForEach(MenuBarStyle.allCases, id: \.self) { style in
                    Label { Text(style.title) } icon: { Image(nsImage: style.image(fractionRemaining: 0.7)) }
                }
            }
        }
    }
}
