import SwiftUI

struct MenuBarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let engine = model.engine

        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(engine.stage.title)
                    .font(.headline)
                    .foregroundStyle(engine.stage.tint)
                Text(engine.clockText)
                    .font(.system(size: 44, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: engine.remainingSeconds)
                if !model.taskLabel.isEmpty {
                    Text(model.taskLabel)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            CycleIndicator(
                stage: engine.stage,
                currentPomodoro: engine.currentPomodoro,
                sessionsPerCycle: model.preferences.values.cyclesBeforeLongBreak)
            TimerControls(stop: engine.reset)
                .onChange(of: model.pendingConfirmation) {
                    if model.pendingConfirmation != nil { openMainWindow() }
                }
            if engine.canExtendFocus {
                Button("Focus \(AppModel.extensionMinutes) more minutes", action: model.extendFocus)
                    .buttonStyle(.link)
            }
            Divider()
            HStack {
                Button("Open Pomodoro", action: openMainWindow)
                Spacer()
                Button("Settings", systemImage: "gearshape") {
                    openSettings()
                    NSApp.activate()
                }
                .labelStyle(.iconOnly)
                Button("Quit", systemImage: "power") { NSApp.terminate(nil) }
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(.borderless)
        }
        .padding(16)
        .frame(width: 280)
    }

    private func openMainWindow() {
        openWindow(id: PomodoroApp.mainWindowID)
        NSApp.activate()
    }
}
