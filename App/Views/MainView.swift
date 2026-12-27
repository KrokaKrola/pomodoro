import SwiftUI

struct MainView: View {
    @Environment(AppModel.self) private var model
    private static let panelAnimation = Animation.smooth(duration: 0.45)
    private static let pickerSlide = Duration.seconds(0.35)

    @AppStorage("showsTodayPanel") private var showsTodayPanel = true
    @State private var width: CGFloat = 0
    /// Follows `model.tab` once the picker's slide is over, for changes slow enough to freeze it.
    @State private var settledTab = MainTab.timer

    var body: some View {
        @Bindable var model = model

        // Both stay alive: building a page on every switch would freeze the picker's slide.
        ZStack {
            TimerView(isActive: isActive(.timer), isPanelVisible: showsTodayPanel && width >= TimerView.widthForPanel)
                .shown(model.tab == .timer)
            StatisticsView(isActive: isActive(.statistics), hasColumns: width >= StatisticsView.widthForColumns)
                .id(Calendar.current.startOfDay(for: model.today))
                .shown(model.tab == .statistics)
        }
        .task(id: model.tab) {
            try? await Task.sleep(for: Self.pickerSlide)
            if !Task.isCancelled { settledTab = model.tab }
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
                // Hidden by opacity with its own glass, because removing the item relayouts the toolbar.
                Button { showsTodayPanel.toggle() } label: {
                    Image(systemName: "sidebar.right")
                        .font(.system(size: 15))
                        .frame(width: 36, height: 36)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .hoverHighlight(in: .circle)
                .glassEffect(.regular.interactive(), in: .circle)
                .padding(.trailing, 4)
                .accessibilityLabel("Today")
                .help(showsTodayPanel ? "Hide today’s sessions" : "Show today’s sessions")
                .shown(model.tab == .timer)
            }
            .sharedBackgroundVisibility(.hidden)
        }
        .toolbar(removing: .title)
        .toolbarBackgroundVisibility(settledTab == .timer ? .hidden : .automatic, for: .windowToolbar)
        .containerBackground(for: .window) {
            StageBackdrop(stage: model.engine.stage)
                .overlay { Color.black.opacity(model.tab == .statistics ? 0.55 : 0).animation(.easeInOut(duration: 0.25), value: model.tab) }
        }
        .onBackdrop()
        .tint(.white.opacity(0.35))
        .preferredColorScheme(.dark)
    }

    private func isActive(_ tab: MainTab) -> Bool { tab == model.tab || tab == settledTab }
}

private extension View {
    /// Fades out before the other page fades in, so that their texts don't overlap.
    func shown(_ isShown: Bool) -> some View {
        animation(isShown ? .easeOut(duration: 0.2).delay(0.1) : .easeOut(duration: 0.12)) { $0.opacity(isShown ? 1 : 0) }
            .accessibilityHidden(!isShown)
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
