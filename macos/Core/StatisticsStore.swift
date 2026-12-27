import Foundation
import Observation

struct FocusSession: Codable, Identifiable, Equatable {
    var id = UUID()
    var label: String
    var start: Date
    var end: Date
    /// Can be shorter than `end - start` because of pauses.
    var minutes: Int
    var completed: Bool
    var note = ""
}

@Observable
final class StatisticsStore {
    private(set) var values: Statistics
    private(set) var sessions: [FocusSession]
    @ObservationIgnored private let file: JSONFile<Statistics>
    @ObservationIgnored private let sessionsFile: JSONFile<[FocusSession]>

    init(file: JSONFile<Statistics>, sessionsFile: JSONFile<[FocusSession]>) {
        self.file = file
        self.sessionsFile = sessionsFile
        values = file.load() ?? Statistics()
        sessions = sessionsFile.load() ?? []
    }

    /// Belongs to the day it ended on.
    func record(_ session: FocusSession) {
        values.credit(
            minutes: session.minutes, completed: session.completed, label: session.label,
            on: Calendar.current.dayKey(for: session.end))
        sessions.append(session)
        save()
    }

    func setNote(_ note: String, for id: FocusSession.ID) {
        guard let index = sessions.firstIndex(where: { $0.id == id }), sessions[index].note != note else { return }
        sessions[index].note = note
        sessionsFile.save(sessions)
    }

    func rename(_ labels: Set<String>, to new: String) {
        values.rename(labels, to: new)
        for index in sessions.indices where labels.contains(sessions[index].label) { sessions[index].label = new }
        save()
    }

    func day(_ date: Date) -> DayStats {
        values.dailyStats[Calendar.current.dayKey(for: date)] ?? DayStats()
    }

    func sessions(on date: Date) -> [FocusSession] {
        sessions.filter { Calendar.current.isDate($0.end, inSameDayAs: date) }
    }

    func suggestions(for text: String, limit: Int = 6) -> [String] {
        let recent = sessions.suffix(50).reversed().map(\.label).filter { !$0.isEmpty }
        var seen = Set<String>()
        return (recent + values.labelTotals().map(\.label))
            .filter { seen.insert($0).inserted }
            .filter { $0 != text && (text.isEmpty || $0.localizedStandardContains(text)) }
            .prefix(limit).map { $0 }
    }

    private func save() {
        file.save(values)
        sessionsFile.save(sessions)
    }
}
