import SwiftUI

struct SessionProgress: View {
    @Environment(AppModel.self) private var model
    var font = Font.title3

    var body: some View {
        let engine = model.engine

        VStack(alignment: .leading, spacing: 10) {
            GeometryReader { area in
                Capsule().fill(.white.opacity(0.2))
                Rectangle()
                    .fill(.white)
                    .frame(width: area.size.width * (1 - engine.fractionRemaining))
                    .animation(.linear(duration: 0.5), value: engine.fractionRemaining)
            }
            .clipShape(.capsule)
            .frame(height: 10)
            .accessibilityHidden(true)
            Text(summary)
                .font(font)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
    }

    private var summary: String {
        let engine = model.engine
        guard let seconds = engine.secondsUntilLongBreak else { return "Next: a new cycle" }
        let count = model.preferences.values.cyclesBeforeLongBreak
        let session = "ession \(min(engine.currentPomodoro, count)) of \(count)"
        return "\(engine.stage == .work ? "S" : "Next: s")\(session), \(seconds.minutesRoundedUp.hoursAndMinutes) to long break"
    }
}
