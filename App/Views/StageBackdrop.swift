import SwiftUI

struct StageBackdrop: View {
    let stage: Stage
    /// Off in the main window, where a constant animation would only drain the battery.
    var drifts = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 20, paused: !drifts || reduceMotion)) { context in
            let time = drifts ? context.date.timeIntervalSinceReferenceDate / 6 : 0
            mesh(drift: Float(sin(time)) * 0.18, sway: Float(cos(time * 0.7)) * 0.18)
        }
        .animation(.smooth(duration: 1.2), value: stage)
        .ignoresSafeArea()
    }

    private func mesh(drift: Float, sway: Float) -> some View {
        let shades = stage.shades
        return MeshGradient(
            width: 3, height: 3,
            points: [
                [0, 0], [0.55 + drift, 0], [1, 0],
                [0, 0.5 + sway], [0.45 + sway, 0.45 + drift], [1, 0.55 - sway],
                [0, 1], [0.5 - drift, 1], [1, 1],
            ],
            colors: [
                shades.bright, shades.bright, shades.middle,
                shades.middle, shades.middle, shades.deep,
                shades.deep, shades.deep, shades.deep,
            ])
    }
}
