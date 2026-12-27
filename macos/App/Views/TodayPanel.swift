import SwiftUI

struct TodayPanel: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let done = model.todayStats.pomodoros
        let goal = model.preferences.values.dailyGoal

        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today").font(.title3.weight(.semibold))
                Spacer()
                Text("\(done) of \(goal), \(model.todayStats.focusMinutes.hoursAndMinutes)").foregroundStyle(.secondary)
            }
            GoalBar(done: done, goal: goal)
            DayTimeline()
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
                Capsule().fill(.white.opacity(index < done ? 1 : 0.2)).frame(height: 6)
            }
        }
        .animation(.smooth, value: done)
        .accessibilityHidden(true)
    }
}
