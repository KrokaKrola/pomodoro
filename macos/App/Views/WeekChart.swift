import Charts
import SwiftUI

struct WeekChart: View {
    @Environment(AppModel.self) private var model
    @State private var visibleWeek = Date.now
    @State private var hoveredDate: Date?

    private let calendar = Calendar.current

    var body: some View {
        let days = calendar.days(in: .weekOfYear, containing: visibleWeek)

        VStack(alignment: .leading, spacing: 14) {
            header(days)
            Chart {
                ForEach(days, id: \.self) { day in
                    BarMark(x: .value("Day", day, unit: .day), y: .value("Hours", hours(day)), width: .fixed(22))
                        .foregroundStyle(Color.chartAccent.opacity(isDimmed(day) ? 0.4 : 1))
                        .clipShape(UnevenRoundedRectangle(topLeadingRadius: 4, topTrailingRadius: 4))
                        .accessibilityLabel(Text(day, format: .dateTime.weekday(.wide)))
                        .accessibilityValue(minutes(day).compactDuration)
                }
                RuleMark(y: .value("Goal", goalHours))
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                    .foregroundStyle(Color.secondary)
                    .annotation(position: .top, alignment: .trailing, spacing: 2) {
                        Text("Goal \(goalMinutes.compactDuration)").font(.caption2).foregroundStyle(Color.secondary)
                    }
            }
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) {
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1)).foregroundStyle(.primary.opacity(0.08))
                    AxisValueLabel { if let hours = value.as(Double.self) { Text("\(hours.formatted())h") } }
                }
            }
            .chartXSelection(value: $hoveredDate)
            .frame(height: 150)
        }
    }

    private func header(_ days: [Date]) -> some View {
        let total = days.map(minutes).reduce(0, +)

        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                if let hovered = days.first(where: { isHovered($0) }) {
                    Text(hovered, format: .dateTime.weekday(.wide).day().month())
                        .font(.headline)
                    Text("\(minutes(hovered).compactDuration), ^[\(model.statistics.day(hovered).pomodoros) session](inflect: true)")
                        .foregroundStyle(.secondary)
                } else {
                    Text(weekTitle(days)).font(.headline)
                    Text(comparison(total: total)).foregroundStyle(.secondary)
                }
            }
            .monospacedDigit()
            Spacer()
            PeriodButtons(
                unit: "week",
                canGoBack: hasEarlierData(than: days),
                canGoForward: !calendar.isDate(visibleWeek, equalTo: model.today, toGranularity: .weekOfYear),
                move: { visibleWeek = calendar.date(byAdding: .weekOfYear, value: $0, to: visibleWeek) ?? visibleWeek })
        }
    }

    private func weekTitle(_ days: [Date]) -> String {
        guard let first = days.first, let last = days.last,
              !calendar.isDate(visibleWeek, equalTo: model.today, toGranularity: .weekOfYear) else { return "This week" }
        return (first..<last).formatted(.interval.day().month())
    }

    private func comparison(total: Int) -> String {
        let previousWeek = calendar.date(byAdding: .weekOfYear, value: -1, to: visibleWeek) ?? visibleWeek
        let previous = calendar.days(in: .weekOfYear, containing: previousWeek).map(minutes).reduce(0, +)
        guard previous > 0, total > 0 else { return total.compactDuration }
        let change = abs(total - previous).compactDuration
        return total == previous ? "\(total.compactDuration), same as the week before"
            : "\(total.compactDuration), \(change) \(total > previous ? "more" : "less") than the week before"
    }

    private var goalMinutes: Int { model.preferences.values.dailyGoal * model.preferences.values.workMins }
    private var goalHours: Double { Double(goalMinutes) / 60 }
    private func minutes(_ day: Date) -> Int { model.statistics.day(day).focusMinutes }
    private func hours(_ day: Date) -> Double { Double(minutes(day)) / 60 }

    private func isHovered(_ day: Date) -> Bool {
        hoveredDate.map { calendar.isDate($0, inSameDayAs: day) } ?? false
    }

    private func isDimmed(_ day: Date) -> Bool { hoveredDate != nil && !isHovered(day) }

    private func hasEarlierData(than days: [Date]) -> Bool {
        guard let first = days.first, let earliest = model.statistics.values.dailyStats.keys.min() else { return false }
        return earliest < calendar.dayKey(for: first)
    }
}
