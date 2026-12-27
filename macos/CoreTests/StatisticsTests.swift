import Foundation
import Testing

@MainActor
struct StatisticsTests {
    private let tallinn: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Europe/Tallinn")!
        calendar.firstWeekday = 2
        return calendar
    }()

    private func date(_ iso: String) throws -> Date {
        try Date(iso, strategy: .iso8601)
    }

    @Test func dayKeyUsesLocalMidnight() throws {
        #expect(tallinn.dayKey(for: try date("2026-04-10T22:30:00Z")) == "2026-04-11")
    }

    @Test func creditGroupsByTrimmedLabel() {
        var stats = Statistics()
        stats.credit(minutes: 25, completed: true, label: "golang ", on: "2026-04-01")
        stats.credit(minutes: 25, completed: true, label: "golang", on: "2026-04-01")
        stats.credit(minutes: 25, completed: true, label: " ", on: "2026-04-01")
        stats.credit(minutes: 3, completed: false, label: "golang", on: "2026-04-01")
        #expect(stats.dailyStats["2026-04-01"] == DayStats(
            pomodoros: 3, focusMinutes: 78, sessions: [LabelStats(label: "golang", count: 2, minutes: 53)]))
        #expect(stats.totalPomodoros == 3)
        #expect(stats.totalFocusMinutes == 78)
    }

    @Test func olderLabelsGetEstimatedMinutes() throws {
        let json = #"{"pomodoros":4,"focusMinutes":100,"sessions":[{"label":"golang","count":3}]}"#
        let day = try JSONDecoder().decode(DayStats.self, from: Data(json.utf8))
        #expect(day.sessions == [LabelStats(label: "golang", count: 3, minutes: 75)])
    }

    @Test func lookalikesAreFoundAndMerged() {
        var stats = Statistics()
        for (label, minutes) in [("eesti keel", 100), ("eesti keelt", 50), ("Eesti keelt", 25), ("golang", 10), ("go", 5)] {
            stats.credit(minutes: minutes, completed: true, label: label, on: "2026-04-01")
        }
        #expect(stats.lookalikeLabels() == [["eesti keel", "eesti keelt", "Eesti keelt"]])
        stats.rename(["eesti keelt", "Eesti keelt"], to: "eesti keel")
        #expect(stats.labelTotals().first == LabelStats(label: "eesti keel", count: 3, minutes: 175))
        #expect(stats.totalFocusMinutes == 190)
        #expect(stats.lookalikeLabels().isEmpty)
    }

    @Test func canonicalLabelReusesKnownSpelling() {
        var stats = Statistics()
        stats.credit(minutes: 25, completed: true, label: "golang", on: "2026-04-01")
        #expect(stats.canonicalLabel(for: " Golang ") == "golang")
        #expect(stats.canonicalLabel(for: "rust") == "rust")
    }

    @Test func streakSurvivesUntilTodayIsOver() throws {
        var stats = Statistics()
        for day in ["2026-04-07", "2026-04-09", "2026-04-10"] {
            stats.credit(minutes: 25, completed: true, label: "", on: day)
        }
        #expect(stats.streak(asOf: try date("2026-04-10T12:00:00Z"), calendar: tallinn) == 2)
        #expect(stats.streak(asOf: try date("2026-04-11T12:00:00Z"), calendar: tallinn) == 2)
        #expect(stats.streak(asOf: try date("2026-04-12T12:00:00Z"), calendar: tallinn) == 0)
    }

    @Test func monthGridStartsOnFirstWeekday() throws {
        let grid = tallinn.monthGrid(containing: try date("2026-04-15T12:00:00Z"))
        #expect(grid.prefix { $0 == nil }.count == 2)
        #expect(grid.count == 32)
    }
}

@MainActor
struct FilesTests {
    private let root = URL.temporaryDirectory.appending(path: UUID().uuidString)

    private func write(_ text: String, to name: String, in directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: directory.appending(path: name))
    }

    @Test func importsTauriDataOnce() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let legacy = root.appending(path: "old")
        let files = AppFiles(directory: root.appending(path: "new"))
        try write(#"{"settings":{"workMins":40,"autostartEnabled":true}}"#, to: "settings.json", in: legacy)
        try write(#"{"stats":{"totalPomodoros":1,"totalFocusMinutes":25,"dailyStats":{"2026-04-01":{"pomodoros":1,"focusMinutes":25}}}}"#,
                  to: "stats.json", in: legacy)

        files.importTauriDataIfNeeded(from: legacy)
        #expect(files.preferences.load()?.workMins == 40)
        #expect(files.preferences.load()?.longBreakMins == 15)
        #expect(files.statistics.load()?.dailyStats["2026-04-01"]?.pomodoros == 1)

        files.statistics.save(Statistics(totalPomodoros: 9))
        files.importTauriDataIfNeeded(from: legacy)
        #expect(files.statistics.load()?.totalPomodoros == 9)
    }

    @Test func recordedSessionsSurviveReloadWithNotes() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        let files = AppFiles(directory: root)
        let store = StatisticsStore(file: files.statistics, sessionsFile: files.focusLog, breaksFile: files.breakLog)
        let session = FocusSession(label: "golang", start: .now.addingTimeInterval(-1500), end: .now, minutes: 25, completed: true)
        store.record(session)
        store.setNote("generics", for: session.id)

        let reloaded = StatisticsStore(file: files.statistics, sessionsFile: files.focusLog, breaksFile: files.breakLog)
        #expect(reloaded.sessions(on: .now).map(\.note) == ["generics"])
        #expect(reloaded.day(.now).focusMinutes == 25)
        #expect(reloaded.suggestions(for: "GO") == ["golang"])
    }

    @Test func breakLogKeepsOnlyRealBreaksOfTheLatestDay() {
        defer { try? FileManager.default.removeItem(at: root) }
        let files = AppFiles(directory: root)
        let store = StatisticsStore(file: files.statistics, sessionsFile: files.focusLog, breaksFile: files.breakLog)
        let yesterday = Date.now.addingTimeInterval(-86400)
        func rest(until end: Date, seconds: TimeInterval) -> BreakRecord {
            BreakRecord(stage: .shortBreak, start: end.addingTimeInterval(-seconds), end: end)
        }
        store.record(rest(until: yesterday, seconds: 300))
        store.record(rest(until: .now, seconds: 20))
        #expect(store.breaks.map(\.end) == [yesterday])
        store.record(rest(until: .now, seconds: 300))
        #expect(store.breaks.count == 1)
        #expect(files.breakLog.load()?.count == 1)
    }

    @Test func unreadableFileIsKeptAside() throws {
        defer { try? FileManager.default.removeItem(at: root) }
        try write("not json", to: "stats.json", in: root)
        #expect(AppFiles(directory: root).statistics.load() == nil)
        let names = try FileManager.default.contentsOfDirectory(atPath: root.path)
        #expect(names.count == 1 && names[0].hasPrefix("stats.json.unreadable-"))
    }
}
