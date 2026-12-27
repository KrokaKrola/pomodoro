import SwiftUI

struct TodayPanel: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let done = model.todayStats.pomodoros
        let goal = model.preferences.values.dailyGoal
        let sessions = model.statistics.sessions(on: model.today)

        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today").font(.title3.weight(.semibold))
                Spacer()
                Text(model.todayStats.focusMinutes.compactDuration).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 7) {
                GoalBar(done: done, goal: goal)
                Text(done >= goal ? "Goal reached, \(done) of \(goal)" : "\(done) of \(goal) sessions")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            if sessions.isEmpty {
                Spacer()
                Text("Finished sessions show up here.")
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                Spacer()
            } else {
                ScrollView {
                    VStack(spacing: 14) { ForEach(sessions.reversed(), content: SessionRow.init) }
                }
                .scrollIndicators(.never)
            }
        }
        .monospacedDigit()
        .padding(20)
        .frame(maxHeight: .infinity, alignment: .top)
        .glassEffect(.regular, in: .rect(cornerRadius: 26))
    }
}

private struct GoalBar: View {
    let done: Int
    let goal: Int

    var body: some View {
        HStack(spacing: 4) {
            ForEach(0..<max(1, goal), id: \.self) { index in
                Capsule().fill(.white.opacity(index < done ? 1 : 0.2)).frame(height: 8)
            }
        }
        .animation(.smooth, value: done)
        .accessibilityHidden(true)
    }
}
