import Foundation
import Observation

enum MenuBarStyle: String, Codable, CaseIterable {
    case ring, timer, hourglass
}

struct HotKey: Codable, Equatable {
    var keyCode: UInt32
    /// Carbon modifier mask
    var modifiers: UInt32
    var title: String

    static let controlOptionP = HotKey(keyCode: 35, modifiers: 0x1800, title: "⌃⌥P")
}

struct DurationPreset: Identifiable, Equatable {
    let name: String
    let work: Int
    let shortBreak: Int
    let longBreak: Int

    var id: String { name }

    static let all = [
        DurationPreset(name: "Quick", work: 15, shortBreak: 3, longBreak: 10),
        DurationPreset(name: "Classic", work: 25, shortBreak: 5, longBreak: 15),
        DurationPreset(name: "Deep work", work: 50, shortBreak: 10, longBreak: 20),
        DurationPreset(name: "Long haul", work: 90, shortBreak: 20, longBreak: 30),
    ]
}

/// Keys match the Tauri app's settings.json, so the same type decodes both.
struct Preferences: Codable, Equatable {
    var workMins = 25
    var shortBreakMins = 5
    var longBreakMins = 15
    var cyclesBeforeLongBreak = 4
    var dailyGoal = 8
    var autoStartNext = false
    var requireLabelOnStart = false
    var idlePauseEnabled = true
    var idlePauseMins = 5
    var soundEnabled = true
    var notificationsEnabled = true
    var dndEnabled = false
    var fullScreenBreak = false
    var liveActivityEnabled = true
    var menuBarStyle = MenuBarStyle.ring
    var hotKeyEnabled = true
    var hotKey = HotKey.controlOptionP

    func seconds(for stage: Stage) -> Int {
        switch stage {
        case .work: workMins * 60
        case .shortBreak: shortBreakMins * 60
        case .longBreak: longBreakMins * 60
        }
    }

    var preset: DurationPreset? {
        DurationPreset.all.first { $0.work == workMins && $0.shortBreak == shortBreakMins && $0.longBreak == longBreakMins }
    }

    mutating func apply(_ preset: DurationPreset) {
        workMins = preset.work
        shortBreakMins = preset.shortBreak
        longBreakMins = preset.longBreak
    }
}

extension Preferences {
    init(from decoder: Decoder) throws {
        self.init()
        let saved = try decoder.container(keyedBy: CodingKeys.self)
        func read<T: Decodable>(_ key: CodingKeys, into value: inout T) throws {
            value = try saved.decodeIfPresent(T.self, forKey: key) ?? value
        }
        try read(.workMins, into: &workMins)
        try read(.shortBreakMins, into: &shortBreakMins)
        try read(.longBreakMins, into: &longBreakMins)
        try read(.cyclesBeforeLongBreak, into: &cyclesBeforeLongBreak)
        try read(.dailyGoal, into: &dailyGoal)
        try read(.autoStartNext, into: &autoStartNext)
        try read(.requireLabelOnStart, into: &requireLabelOnStart)
        try read(.idlePauseEnabled, into: &idlePauseEnabled)
        try read(.idlePauseMins, into: &idlePauseMins)
        try read(.soundEnabled, into: &soundEnabled)
        try read(.notificationsEnabled, into: &notificationsEnabled)
        try read(.dndEnabled, into: &dndEnabled)
        try read(.fullScreenBreak, into: &fullScreenBreak)
        try read(.liveActivityEnabled, into: &liveActivityEnabled)
        try read(.menuBarStyle, into: &menuBarStyle)
        try read(.hotKeyEnabled, into: &hotKeyEnabled)
        try read(.hotKey, into: &hotKey)
    }
}

@Observable
final class PreferencesStore {
    var values: Preferences {
        didSet {
            guard values != oldValue else { return }
            file?.save(values)
            onChange?()
        }
    }

    @ObservationIgnored var onChange: (() -> Void)?
    @ObservationIgnored private let file: JSONFile<Preferences>?

    init(_ values: Preferences = Preferences(), file: JSONFile<Preferences>? = nil) {
        self.values = file?.load() ?? values
        self.file = file
    }
}
