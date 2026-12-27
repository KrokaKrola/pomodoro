import Foundation

struct AppFiles {
    let directory: URL

    var preferences: JSONFile<Preferences> { file("preferences.json") }
    var statistics: JSONFile<Statistics> { file("stats.json") }
    var session: JSONFile<SavedSession> { file("session.json") }
    var focusLog: JSONFile<[FocusSession]> { file("sessions.json") }
    var breakLog: JSONFile<[BreakRecord]> { file("breaks.json") }
    var widget: JSONFile<WidgetSnapshot> { file(WidgetSnapshot.fileName) }

    private func file<T>(_ name: String) -> JSONFile<T> {
        JSONFile(url: directory.appending(path: name))
    }

    /// `POMODORO_DATA_DIR` keeps development runs away from real data.
    static var standard: AppFiles {
        if let override = ProcessInfo.processInfo.environment["POMODORO_DATA_DIR"] {
            return AppFiles(directory: URL(filePath: override))
        }
        return AppFiles(directory: .applicationSupportDirectory.appending(path: "com.pomodoro.mac"))
    }

    /// Copies data from the Tauri app without modifying it.
    func importTauriDataIfNeeded(from legacy: URL = .applicationSupportDirectory.appending(path: "com.pomodoro.timer")) {
        struct LegacySettings: Decodable { var settings: Preferences? }
        struct LegacyStats: Decodable { var stats: Statistics? }

        func read<T: Decodable>(_ type: T.Type, _ name: String) -> T? {
            guard let data = try? Data(contentsOf: legacy.appending(path: name)) else { return nil }
            return try? JSONDecoder().decode(type, from: data)
        }
        if !preferences.exists, let settings = read(LegacySettings.self, "settings.json")?.settings {
            preferences.save(settings)
        }
        if !statistics.exists, let stats = read(LegacyStats.self, "stats.json")?.stats {
            statistics.save(stats)
        }
    }
}

struct SavedSession: Codable {
    var timer: TimerSnapshot
    var taskLabel: String
}
