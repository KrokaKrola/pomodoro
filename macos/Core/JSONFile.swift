import Foundation
import os

struct JSONFile<Value: Codable> {
    let url: URL

    var exists: Bool { FileManager.default.fileExists(atPath: url.path) }

    func load() -> Value? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        do {
            return try JSONDecoder().decode(Value.self, from: data)
        } catch {
            keepUnreadableCopy()
            return nil
        }
    }

    func save(_ value: Value) {
        do {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            try encoder.encode(value).write(to: url, options: .atomic)
        } catch {
            Logger().error("Saving \(url.lastPathComponent) failed: \(error)")
        }
    }

    private func keepUnreadableCopy() {
        let stamp = Int(Date.now.timeIntervalSince1970)
        let backup = url.appendingPathExtension("unreadable-\(stamp)")
        try? FileManager.default.moveItem(at: url, to: backup)
        Logger().error("\(url.lastPathComponent) is unreadable, kept as \(backup.lastPathComponent)")
    }
}
