import SwiftUI

struct BreakScreenView: View {
    @Environment(AppModel.self) private var model
    let close: () -> Void

    var body: some View {
        let engine = model.engine

        ZStack {
            DriftingGradient(tint: engine.stage.tint)
            VStack(spacing: 28) {
                Text(engine.stage.title)
                    .font(.title.weight(.medium))
                    .foregroundStyle(.white.opacity(0.8))
                Text(engine.clockText)
                    .font(.system(size: 150, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.snappy, value: engine.remainingSeconds)
                Text("Stand up, stretch, look at something far away.")
                    .font(.title3)
                    .foregroundStyle(.white.opacity(0.8))
                GlassEffectContainer(spacing: 14) {
                    HStack(spacing: 14) {
                        if engine.status != .running {
                            Button("Start Break", systemImage: "play.fill", action: engine.start)
                        }
                        if engine.canExtendFocus {
                            Button("\(AppModel.extensionMinutes) More Minutes", systemImage: "plus", action: model.extendFocus)
                        }
                        Button("Skip Break", systemImage: "forward.end.fill", action: engine.skip)
                        Button("Close", systemImage: "xmark", action: close)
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

private struct DriftingGradient: View {
    let tint: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { context in
            let time = context.date.timeIntervalSinceReferenceDate / 6
            let drift = Float(sin(time)) * 0.18, sway = Float(cos(time * 0.7)) * 0.18
            MeshGradient(
                width: 3, height: 3,
                points: [
                    [0, 0], [0.5 + drift, 0], [1, 0],
                    [0, 0.5 + sway], [0.5 + sway, 0.5 + drift], [1, 0.5 - sway],
                    [0, 1], [0.5 - drift, 1], [1, 1],
                ],
                colors: [
                    .black, tint.mix(with: .black, by: 0.75), .black,
                    tint.mix(with: .black, by: 0.7), tint.mix(with: .black, by: 0.35), tint.mix(with: .black, by: 0.8),
                    .black, tint.mix(with: .black, by: 0.65), .black,
                ])
        }
    }
}
