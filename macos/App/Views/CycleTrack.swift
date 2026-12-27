import SwiftUI

/// The whole cycle as one line. Segment widths match their length; breaks are thinner.
struct CycleTrack: View {
    @Environment(AppModel.self) private var model
    private let gap: CGFloat = 4

    var body: some View {
        let engine = model.engine
        let segments = segments

        GeometryReader { area in
            let totalMinutes = segments.map(\.minutes).reduce(0, +)
            let available = area.size.width - gap * CGFloat(segments.count - 1)
            HStack(spacing: gap) {
                ForEach(Array(segments.enumerated()), id: \.offset) { index, segment in
                    let width = max(4, available * CGFloat(segment.minutes) / CGFloat(max(1, totalMinutes)))
                    Capsule()
                        .fill(.white.opacity(0.2))
                        .overlay(alignment: .leading) {
                            Rectangle().fill(.white).frame(width: width * filled(index))
                        }
                        .clipShape(.capsule)
                        .frame(width: width, height: segment.stage.isBreak ? 5 : 12)
                        .help("\(segment.stage.title), \(segment.minutes) min")
                }
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: 12)
        .animation(.linear(duration: 0.5), value: engine.fractionRemaining)
        .animation(.smooth, value: currentIndex)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(engine.stage.title), step \(currentIndex + 1) of \(segments.count) in this cycle")
    }

    private var segments: [(stage: Stage, minutes: Int)] {
        let preferences = model.preferences.values
        let sessions = max(1, preferences.cyclesBeforeLongBreak)
        return (1...sessions).flatMap { number -> [(stage: Stage, minutes: Int)] in
            let isLast = number == sessions
            return [
                (.work, preferences.workMins),
                isLast ? (.longBreak, preferences.longBreakMins) : (.shortBreak, preferences.shortBreakMins),
            ]
        }
    }

    /// `currentPomodoro` already points at the next session during a short break.
    private var currentIndex: Int {
        switch model.engine.stage {
        case .work: (model.engine.currentPomodoro - 1) * 2
        case .shortBreak: max(1, model.engine.currentPomodoro * 2 - 3)
        case .longBreak: segments.count - 1
        }
    }

    private func filled(_ index: Int) -> Double {
        index == currentIndex ? 1 - model.engine.fractionRemaining : index < currentIndex ? 1 : 0
    }
}
