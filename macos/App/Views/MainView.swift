import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var model = model

        Group {
            switch model.tab {
            case .timer: TimerView()
            case .statistics: StatisticsView()
            }
        }
        .frame(minWidth: 420, maxWidth: .infinity, minHeight: 520, maxHeight: .infinity)
        .toolbar {
            ToolbarItem(placement: .principal) {
                Picker("View", selection: $model.tab) {
                    Text("Timer").tag(MainTab.timer)
                    Text("Statistics").tag(MainTab.statistics)
                }
                .pickerStyle(.segmented)
            }
        }
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(model.tab == .timer ? .hidden : .automatic, for: .windowToolbar)
        .containerBackground(for: .window) {
            StageGlow(stage: model.engine.stage, isVisible: model.tab == .timer)
        }
    }
}

/// Neutral window with a soft light behind the dial.
private struct StageGlow: View {
    let stage: Stage
    let isVisible: Bool

    var body: some View {
        ZStack {
            Rectangle().fill(.background)
            RadialGradient(
                colors: [stage.tint.opacity(0.22), stage.tint.opacity(0)],
                center: UnitPoint(x: 0.5, y: 0.36), startRadius: 40, endRadius: 330)
            .opacity(isVisible ? 1 : 0)
        }
        .animation(.smooth(duration: 0.8), value: stage)
        .animation(.smooth, value: isVisible)
    }
}

extension View {
    func card() -> some View {
        padding(16).background(.primary.opacity(0.045), in: .rect(cornerRadius: 20))
    }
}
