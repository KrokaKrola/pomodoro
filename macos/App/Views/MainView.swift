import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("showsTodayPanel") private var showsTodayPanel = true

    var body: some View {
        @Bindable var model = model

        Group {
            switch model.tab {
            case .timer: TimerView(showsTodayPanel: showsTodayPanel)
            case .statistics: StatisticsView()
            }
        }
        .frame(minWidth: 440, maxWidth: .infinity, minHeight: 460, maxHeight: .infinity)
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
