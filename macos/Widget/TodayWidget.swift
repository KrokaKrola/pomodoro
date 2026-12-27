import SwiftUI
import WidgetKit

struct TodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: WidgetSnapshot.widgetKind, provider: TodayProvider()) { entry in
            TodayWidgetView(entry: entry)
                .containerBackground(for: .widget) { entry.snapshot.stage.gradient }
                .environment(\.colorScheme, .dark)
        }
        .configurationDisplayName("Today")
        .description("The timer, today’s goal and the last seven days.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct TodayEntry: TimelineEntry {
    let date: Date
    var snapshot: WidgetSnapshot
}

private struct TodayProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodayEntry { TodayEntry(date: .now, snapshot: WidgetSnapshot()) }

    func getSnapshot(in context: Context, completion: @escaping (TodayEntry) -> Void) {
        completion(TodayEntry(date: .now, snapshot: Self.read()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodayEntry>) -> Void) {
        let snapshot = Self.read()
        var entries = [TodayEntry(date: .now, snapshot: snapshot)]
        if let end = snapshot.endDate, end > .now {
            var finished = snapshot
            finished.endDate = nil
            finished.remainingSeconds = 0
            entries.append(TodayEntry(date: end, snapshot: finished))
        }
        if let midnight = Calendar.current.nextDate(after: .now, matching: DateComponents(hour: 0), matchingPolicy: .nextTime) {
            var tomorrow = entries.last?.snapshot ?? snapshot
            tomorrow.todayPomodoros = 0
            tomorrow.week = tomorrow.week.dropFirst() + [WidgetSnapshot.Day(date: midnight, minutes: 0)]
            entries.append(TodayEntry(date: max(midnight, entries.last?.date ?? midnight), snapshot: tomorrow))
        }
        completion(Timeline(entries: entries, policy: .never))
    }

    /// The sandboxed extension sees its container as home, so the real one comes from the user database.
    private static func read() -> WidgetSnapshot {
        guard let home = getpwuid(getuid())?.pointee.pw_dir else { return WidgetSnapshot() }
        let file = URL(filePath: String(cString: home))
            .appending(path: "Library/Application Support/com.pomodoro.mac/\(WidgetSnapshot.fileName)")
        guard let data = try? Data(contentsOf: file) else { return WidgetSnapshot() }
        return (try? JSONDecoder().decode(WidgetSnapshot.self, from: data)) ?? WidgetSnapshot()
    }
}

struct TodayWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodayEntry

    var body: some View {
        HStack(spacing: 18) {
            timer
            if family == .systemMedium { week }
        }
    }

    private var timer: some View {
        let snapshot = entry.snapshot

        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(snapshot.stage.title).font(.headline)
                Spacer()
                Button(intent: ToggleTimerIntent()) {
                    Image(systemName: snapshot.endDate == nil ? "play.fill" : "pause.fill")
                }
                .buttonBorderShape(.circle)
                .tint(.white)
            }
            Group {
                if let end = snapshot.endDate, end > entry.date {
                    Text(timerInterval: entry.date...end, countsDown: true, showsHours: false)
                } else {
                    Text(Duration.seconds(snapshot.remainingSeconds), format: .time(pattern: .minuteSecond(padMinuteToLength: 2)))
                }
            }
            .font(.system(size: 30, weight: .bold).width(.expanded))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .monospacedDigit()
            Text(snapshot.taskLabel.isEmpty ? " " : snapshot.taskLabel)
                .font(.caption).foregroundStyle(.secondary).lineLimit(1)
            Spacer(minLength: 0)
            ProgressView(value: Double(min(snapshot.todayPomodoros, snapshot.dailyGoal)), total: Double(max(1, snapshot.dailyGoal)))
                .tint(.white)
            Text("\(snapshot.todayPomodoros) of \(snapshot.dailyGoal) today").font(.caption).foregroundStyle(.secondary)
        }
    }

    private var week: some View {
        let busiest = max(1, entry.snapshot.week.map(\.minutes).max() ?? 1)

        return VStack(alignment: .leading, spacing: 6) {
            Text("\(entry.snapshot.streak)-day streak").font(.caption).foregroundStyle(.secondary)
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(entry.snapshot.week, id: \.date) { day in
                    VStack(spacing: 3) {
                        GeometryReader { area in
                            UnevenRoundedRectangle(topLeadingRadius: 3, topTrailingRadius: 3)
                                .fill(day.minutes > 0 ? AnyShapeStyle(.white) : AnyShapeStyle(.primary.opacity(0.12)))
                                .frame(height: max(3, area.size.height * Double(day.minutes) / Double(busiest)))
                                .frame(maxHeight: .infinity, alignment: .bottom)
                        }
                        Text(day.date, format: .dateTime.weekday(.narrow)).font(.caption2).foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
