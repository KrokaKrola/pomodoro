import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    private static let panelAnimation = Animation.smooth(duration: 0.45)

    @AppStorage("showsTodayPanel") private var showsTodayPanel = true
    /// Kept here because the tabs are recreated on every switch.
    @State private var width: CGFloat = 0

    var body: some View {
        @Bindable var model = model

        Group {
            switch model.tab {
            case .timer: TimerView(isPanelVisible: showsTodayPanel && width >= TimerView.widthForPanel)
            case .statistics: StatisticsView(hasColumns: width >= StatisticsView.widthForColumns)
            }
        }
        .frame(minWidth: 440, maxWidth: .infinity, minHeight: 460, maxHeight: .infinity)
        .animation(Self.panelAnimation, value: showsTodayPanel)
        .onGeometryChange(for: CGFloat.self, of: \.size.width) { newWidth in
            let panelFitChanged = width > 0 && (width >= TimerView.widthForPanel) != (newWidth >= TimerView.widthForPanel)
            withAnimation(panelFitChanged ? Self.panelAnimation : nil) { width = newWidth }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("View", selection: $model.tab) {
                    Text("Timer").tag(MainTab.timer)
                    Text("Statistics").tag(MainTab.statistics)
                }
                .pickerStyle(.segmented)
            }
            ToolbarItem(placement: .primaryAction) {
                if model.tab == .timer {
                    Button("Today", systemImage: "sidebar.right") {
                        showsTodayPanel.toggle()
                    }
                    .help(showsTodayPanel ? "Hide today’s sessions" : "Show today’s sessions")
                }
            }
        }
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(model.tab == .timer ? .hidden : .automatic, for: .windowToolbar)
        .containerBackground(for: .window) {
            StageBackdrop(stage: model.engine.stage)
                .overlay(.black.opacity(model.tab == .statistics ? 0.55 : 0))
        }
        .onBackdrop()
        .tint(.white.opacity(0.35))
        .preferredColorScheme(.dark)
    }
}

extension View {
    /// Text levels for the colored backdrop. The system's gray levels are too faint on it.
    func onBackdrop() -> some View {
        foregroundStyle(.white, .white.opacity(0.78), .white.opacity(0.4))
    }

    /// Explicit text colors switch off the system's own dimming.
    func dimmedWhenDisabled(_ isDisabled: Bool) -> some View {
        disabled(isDisabled).opacity(isDisabled ? 0.4 : 1)
    }

    func card() -> some View {
        padding(18).background(.white.opacity(0.09), in: .rect(cornerRadius: 22))
    }
}
