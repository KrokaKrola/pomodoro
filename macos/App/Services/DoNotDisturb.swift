import Foundation
import os

/// macOS has no public API for Focus modes, so this runs user-made Shortcuts.
final class DoNotDisturb {
    static let enableShortcut = "Enable DND"
    static let disableShortcut = "Disable DND"

    private var isActive = false

    func enable() {
        guard !isActive else { return }
        isActive = true
        Self.launch(["run", Self.enableShortcut])
    }

    func disableIfActive() {
        guard isActive else { return }
        isActive = false
        Self.launch(["run", Self.disableShortcut])
    }

    static func missingShortcuts() async -> [String] {
        let installed = await installedShortcuts()
        return [enableShortcut, disableShortcut].filter { !installed.contains($0) }
    }

    private static func installedShortcuts() async -> Set<String> {
        await withCheckedContinuation { continuation in
            let output = Pipe()
            let process = makeProcess(["list"])
            process.standardOutput = output
            process.terminationHandler = { @Sendable _ in
                let data = output.fileHandleForReading.readDataToEndOfFile()
                let names = String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init)
                continuation.resume(returning: Set(names))
            }
            do { try process.run() } catch { continuation.resume(returning: []) }
        }
    }

    private static func launch(_ arguments: [String]) {
        do { try makeProcess(arguments).run() } catch {
            Logger().error("shortcuts \(arguments) failed: \(error)")
        }
    }

    private static func makeProcess(_ arguments: [String]) -> Process {
        let process = Process()
        process.executableURL = URL(filePath: "/usr/bin/shortcuts")
        process.arguments = arguments
        return process
    }
}
