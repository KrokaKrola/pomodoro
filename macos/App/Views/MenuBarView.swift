import SwiftUI

struct MenuBarView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let engine = model.engine

        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                StageHeading(font: .headline)
                Text(engine.clockText)
                    .font(.system(size: 56, weight: .bold).width(.expanded))
                    .monospacedDigit()
                    .fixedSize()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: engine.remainingSeconds)
                if !model.taskLabel.isEmpty {
                    Text(model.taskLabel)
                        .font(.title3)
                        .lineLimit(1)
                }
            }
            SessionProgress(font: .callout)
            TimerControls(isCompact: true, stop: engine.reset)
                .onChange(of: model.pendingConfirmation) {
                    if model.pendingConfirmation != nil { openMainWindow() }
                }
            if engine.canExtendFocus {
                Button("Focus \(AppModel.extensionMinutes) more minutes", action: model.extendFocus)
                    .buttonStyle(ChipStyle())
            }
            Rectangle().fill(.white.opacity(0.15)).frame(height: 1)
            HStack {
                Button("Open Pomodoro", action: openMainWindow)
                    .buttonStyle(QuietButtonStyle(textPadding: 8))
                    .padding(.leading, -8)
                Spacer()
                Button("Settings", systemImage: "gearshape") {
                    openWindow(id: PomodoroApp.settingsWindowID)
                    NSApp.activate()
                }
                .labelStyle(.iconOnly)
                Button("Quit", systemImage: "power") { NSApp.terminate(nil) }
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(QuietButtonStyle())
        }
        .padding(18)
        .frame(width: 290)
        .background { StageBackdrop(stage: engine.stage) }
        .onBackdrop()
        .environment(\.colorScheme, .dark)
    }

    private func openMainWindow() {
        openWindow(id: PomodoroApp.mainWindowID)
        NSApp.activate()
    }
}
