import SwiftUI

struct StatisticsView: View {
    static let widthForColumns: CGFloat = 780

    let isActive: Bool
    let hasColumns: Bool
    @State private var scrollPosition = ScrollPosition()
    @State private var visibleMonth = Date.now
    @State private var selectedDay = Date.now

    var body: some View {
        ScrollView {
            let layout = hasColumns
                ? AnyLayout(HStackLayout(alignment: .top, spacing: 14)) : AnyLayout(VStackLayout(spacing: 14))
            layout {
                VStack(spacing: 14) {
                    TodaySummary()
                    WeekChart().card()
                    LabelBreakdown().card()
                }
                VStack(spacing: 14) {
                    MonthHeatmap(visibleMonth: $visibleMonth, selectedDay: $selectedDay).card()
                    DayDetail(day: selectedDay).card()
                }
            }
            .frame(maxWidth: 1100)
            .padding(20)
            .frame(maxWidth: .infinity)
        }
        .scrollPosition($scrollPosition)
        .disabled(!isActive)
        .onChange(of: isActive) {
            if !isActive { scrollPosition.scrollTo(edge: .top) }
        }
    }
}

private struct TodaySummary: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let stats = model.statistics.values
        let done = model.todayStats.pomodoros
        let goal = model.preferences.values.dailyGoal

        HStack(spacing: 18) {
            ZStack {
                Circle().stroke(.primary.opacity(0.08), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: min(1, Double(done) / Double(max(1, goal))))
                    .stroke(Color.chartAccent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 0) {
                    Text("\(done)").font(.system(.title, design: .rounded, weight: .semibold))
                    Text("of \(goal)").font(.caption).foregroundStyle(.secondary)
                }
                .monospacedDigit()
            }
            .frame(width: 84, height: 84)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(done) of \(goal) sessions today")

            Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 10) {
                GridRow {
                    figure("Focus today", model.todayStats.focusMinutes.compactDuration)
                    figure("Day streak", "\(stats.streak(asOf: model.today))")
                }
                GridRow {
                    figure("All time", stats.totalFocusMinutes.compactDuration)
                    figure("Sessions", "\(stats.totalPomodoros)")
                }
            }
            Spacer(minLength: 0)
        }
        .card()
    }

    private func figure(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(value).font(.system(.title3, design: .rounded, weight: .semibold)).monospacedDigit()
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(minWidth: 90, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct MonthHeatmap: View {
    @Environment(AppModel.self) private var model
    @Binding var visibleMonth: Date
    @Binding var selectedDay: Date

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: 7)

    var body: some View {
        let days = calendar.monthGrid(containing: visibleMonth)
        let busiest = days.compactMap { $0 }.map(minutes).max() ?? 0

        VStack(spacing: 12) {
            HStack {
                Text(visibleMonth, format: .dateTime.month(.wide).year())
                    .font(.headline)
                Spacer()
                PeriodButtons(
                    unit: "month",
                    canGoBack: hasEarlierData,
                    canGoForward: !calendar.isDate(visibleMonth, equalTo: model.today, toGranularity: .month),
                    move: { visibleMonth = calendar.date(byAdding: .month, value: $0, to: visibleMonth) ?? visibleMonth })
            }
            LazyVGrid(columns: columns, spacing: 5) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                }
                ForEach(Array(days.enumerated()), id: \.offset) { _, day in
                    if let day {
                        dayCell(day, busiest: busiest)
                    } else {
                        Color.clear
                    }
                }
            }
        }
    }

    private func dayCell(_ day: Date, busiest: Int) -> some View {
        let minutes = minutes(on: day)
        let level = heatLevel(minutes, busiest: busiest)
        let isSelected = calendar.isDate(day, inSameDayAs: selectedDay)

        return Button { selectedDay = day } label: {
            VStack(spacing: 1) {
                Text(day, format: .dateTime.day())
                    .font(.callout.weight(calendar.isDate(day, inSameDayAs: model.today) ? .bold : .regular))
                if minutes > 0 {
                    Text(minutes.compactDuration)
                        .font(.system(size: 9, weight: .medium, design: .rounded))
                }
            }
            .foregroundStyle(level > 0.5 ? AnyShapeStyle(Color(hex: 0x2E0C2C)) : AnyShapeStyle(day > model.today ? .tertiary : .primary))
            .frame(maxWidth: .infinity, minHeight: 38)
            .background(level > 0 ? AnyShapeStyle(Color.chartAccent.opacity(level)) : AnyShapeStyle(.primary.opacity(0.05)),
                        in: .rect(cornerRadius: 10))
            .overlay {
                if isSelected { RoundedRectangle(cornerRadius: 10).strokeBorder(.primary.opacity(0.7), lineWidth: 2) }
            }
        }
        .buttonStyle(.plain)
        .hoverHighlight(in: .rect(cornerRadius: 10))
        .accessibilityLabel(Text("\(day, format: .dateTime.day().month(.wide)), \(minutes) minutes focused"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func minutes(on day: Date) -> Int { model.statistics.day(day).focusMinutes }

    private func heatLevel(_ minutes: Int, busiest: Int) -> Double {
        guard minutes > 0 else { return 0 }
        return switch Double(minutes) / Double(busiest) {
        case ..<0.25: 0.2
        case ..<0.5: 0.4
        case ..<0.75: 0.7
        default: 0.95
        }
    }

    private var hasEarlierData: Bool {
        guard let monthStart = calendar.dateInterval(of: .month, for: visibleMonth)?.start,
              let earliest = model.statistics.values.dailyStats.keys.min() else { return false }
        return earliest < calendar.dayKey(for: monthStart)
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let offset = calendar.firstWeekday - 1
        return Array(symbols[offset...] + symbols[..<offset])
    }
}

private struct DayDetail: View {
    @Environment(AppModel.self) private var model
    let day: Date

    var body: some View {
        let stats = model.statistics.day(day)
        let sessions = model.statistics.sessions(on: day)

        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(day, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.headline)
                Spacer()
                if stats.focusMinutes > 0 {
                    Text("^[\(stats.pomodoros) session](inflect: true) · \(stats.focusMinutes.compactDuration)")
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }
            }
            if stats.focusMinutes == 0 {
                Text("No focus sessions")
                    .foregroundStyle(.secondary)
            } else if sessions.isEmpty {
                ForEach(stats.sessions, id: \.label) { entry in
                    HStack {
                        Text(entry.label)
                        Spacer()
                        Text(entry.minutes.compactDuration).foregroundStyle(.secondary).monospacedDigit()
                    }
                }
            } else {
                ForEach(sessions, content: SessionRow.init)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct SessionRow: View {
    let session: FocusSession

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Text(session.start, format: .dateTime.hour().minute())
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .frame(width: 44, alignment: .leading)
            Capsule()
                .fill(Color.chartAccent.opacity(session.completed ? 1 : 0.35))
                .frame(width: 4)
            VStack(alignment: .leading, spacing: 2) {
                Text(session.label.isEmpty ? "No label" : session.label)
                if !session.note.isEmpty {
                    Text(session.note).font(.callout).foregroundStyle(.secondary)
                }
            }
            Spacer()
            Text(session.minutes.compactDuration)
                .foregroundStyle(.secondary)
                .monospacedDigit()
        }
        .fixedSize(horizontal: false, vertical: true)
        .help("\(session.start.formatted(date: .omitted, time: .shortened)) – \(session.end.formatted(date: .omitted, time: .shortened))\(session.completed ? "" : ", not completed")")
    }
}

struct PeriodButtons: View {
    let unit: String
    let canGoBack: Bool
    let canGoForward: Bool
    let move: (Int) -> Void

    var body: some View {
        HStack(spacing: 2) {
            Button("Previous \(unit)", systemImage: "chevron.left") { move(-1) }.dimmedWhenDisabled(!canGoBack)
            Button("Next \(unit)", systemImage: "chevron.right") { move(1) }.dimmedWhenDisabled(!canGoForward)
        }
        .labelStyle(.iconOnly)
        .buttonStyle(QuietButtonStyle())
        .padding(EdgeInsets(top: -5, leading: 0, bottom: -5, trailing: -8))
    }
}
