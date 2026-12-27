import SwiftUI

struct BreakScreenView: View {
    @Environment(AppModel.self) private var model
    let close: () -> Void

    var body: some View {
        let engine = model.engine

        ZStack {
            StageBackdrop(stage: engine.stage, drifts: true)
            VStack(spacing: 28) {
                Text(engine.stage.title)
                    .font(.title.weight(.medium))
                    .foregroundStyle(.white.opacity(0.8))
                Text(engine.clockText)
                    .font(.system(size: 190, weight: .bold).width(.expanded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: engine.remainingSeconds)
                Text("Stand up, stretch, look at something far away.")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.8))
                GlassEffectContainer(spacing: 14) {
                    HStack(spacing: 14) {
                        Group {
                            if engine.status != .running {
                                Button("Start Break", systemImage: "play.fill", action: engine.start)
                            }
                            if engine.canExtendFocus {
                                Button("\(AppModel.extensionMinutes) More Minutes", systemImage: "plus", action: model.extendFocus)
                            }
                            Button("Skip Break", systemImage: "forward.end.fill", action: engine.skip)
                            Button("Close", systemImage: "xmark", action: close)
                        }
                        .hoverHighlight(in: .capsule)
                    }
                    .buttonStyle(.glass)
                    .controlSize(.extraLarge)
                }
                .padding(.top, 20)
            }
        }
        .foregroundStyle(.white)
        .environment(\.colorScheme, .dark)
        .ignoresSafeArea()
    }
}
