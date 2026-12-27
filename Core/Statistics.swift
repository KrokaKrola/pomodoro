import Foundation

struct LabelStats: Codable, Equatable {
    var label: String
    var count: Int
    var minutes: Int
}

struct DayStats: Codable, Equatable {
    var pomodoros = 0
    var focusMinutes = 0
    var sessions: [LabelStats] = []

    mutating func add(_ entry: LabelStats) {
        if let index = sessions.firstIndex(where: { $0.label == entry.label }) {
            sessions[index].count += entry.count
            sessions[index].minutes += entry.minutes
        } else {
            sessions.append(entry)
        }
    }
}

extension DayStats {
    private struct SavedLabel: Decodable {
        var label: String
        var count: Int
        var minutes: Int?
    }

    /// Older data has no minutes per label, so they are estimated from the day's average.
    init(from decoder: Decoder) throws {
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        let pomodoros = try saved.decode(Int.self, forKey: .pomodoros)
        let focusMinutes = try saved.decode(Int.self, forKey: .focusMinutes)
        let average = pomodoros > 0 ? Double(focusMinutes) / Double(pomodoros) : 0
        let labels = try saved.decodeIfPresent([SavedLabel].self, forKey: .sessions) ?? []
        self.init(pomodoros: pomodoros, focusMinutes: focusMinutes, sessions: labels.map {
            LabelStats(label: $0.label, count: $0.count, minutes: $0.minutes ?? Int((Double($0.count) * average).rounded()))
        })
    }
}

struct Statistics: Codable, Equatable {
    var totalPomodoros = 0
    var totalFocusMinutes = 0
    var dailyStats: [String: DayStats] = [:]

    mutating func credit(minutes: Int, completed: Bool, label: String, on dayKey: String) {
        var day = dailyStats[dayKey] ?? DayStats()
        let count = completed ? 1 : 0
        day.focusMinutes += minutes
        day.pomodoros += count
        totalFocusMinutes += minutes
        totalPomodoros += count
        let label = label.trimmingCharacters(in: .whitespacesAndNewlines)
        if !label.isEmpty { day.add(LabelStats(label: label, count: count, minutes: minutes)) }
        dailyStats[dayKey] = day
    }

    /// Renaming to a label that already exists merges the two.
    mutating func rename(_ old: Set<String>, to new: String) {
        for (key, day) in dailyStats where day.sessions.contains(where: { old.contains($0.label) }) {
            var renamed = day
            renamed.sessions = []
            for var entry in day.sessions {
                if old.contains(entry.label) { entry.label = new }
                renamed.add(entry)
            }
            dailyStats[key] = renamed
        }
    }

    /// Longest first. `keys` limits the days, nil means all time.
    func labelTotals(in keys: Set<String>? = nil) -> [LabelStats] {
        var total = DayStats()
        for (key, day) in dailyStats where keys?.contains(key) ?? true {
            day.sessions.forEach { total.add($0) }
        }
        return total.sessions.sorted { ($0.minutes, $1.label) > ($1.minutes, $0.label) }
    }

    /// Labels that differ only in case or a short ending, like "keel" and "Keelt"; most used first.
    func lookalikeLabels() -> [[String]] {
        var groups: [[String]] = []
        for label in labelTotals().map(\.label) {
            if let index = groups.firstIndex(where: { $0[0].looksLike(label) }) {
                groups[index].append(label)
            } else {
                groups.append([label])
            }
        }
        return groups.filter { $0.count > 1 }
    }

    /// Reuses the spelling already in the statistics.
    func canonicalLabel(for text: String) -> String {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let known = labelTotals().map(\.label)
        return known.contains(text) ? text : known.first { $0.caseInsensitiveCompare(text) == .orderedSame } ?? text
    }

    /// A day without pomodoros yet doesn't break the streak until it is over.
    func streak(asOf today: Date, calendar: Calendar = .current) -> Int {
        func hasPomodoros(_ date: Date) -> Bool {
            (dailyStats[calendar.dayKey(for: date)]?.pomodoros ?? 0) > 0
        }
        func dayBefore(_ date: Date) -> Date {
            calendar.date(byAdding: .day, value: -1, to: date) ?? .distantPast
        }
        var day = hasPomodoros(today) ? today : dayBefore(today)
        var length = 0
        while hasPomodoros(day) {
            length += 1
            day = dayBefore(day)
        }
        return length
    }
}

private extension String {
    func looksLike(_ other: String) -> Bool {
        let (short, long) = count <= other.count ? (lowercased(), other.lowercased()) : (other.lowercased(), lowercased())
        return long.hasPrefix(short) && (long.count == short.count || (short.count >= 5 && long.count - short.count <= 2))
    }
}

extension Calendar {
    /// Local-time "yyyy-MM-dd".
    func dayKey(for date: Date) -> String {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    func days(in component: Component, containing date: Date) -> [Date] {
        guard let interval = dateInterval(of: component, for: date) else { return [] }
        var days: [Date] = []
        var day = interval.start
        while day < interval.end {
            days.append(day)
            day = self.date(byAdding: .day, value: 1, to: day) ?? interval.end
        }
        return days
    }

    /// Days of the month padded with nil so index 0 falls on `firstWeekday`.
    func monthGrid(containing date: Date) -> [Date?] {
        let days = days(in: .month, containing: date)
        guard let first = days.first else { return [] }
        let padding = (component(.weekday, from: first) - firstWeekday + 7) % 7
        return Array(repeating: nil, count: padding) + days
    }
}
