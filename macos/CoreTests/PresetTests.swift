import Foundation
import Testing

@MainActor
struct PresetTests {
    @Test func unmatchedLengthsBecomeAnOwnPreset() {
        var preferences = Preferences()
        preferences.workMins = 35
        #expect(preferences.preset == nil)
        let added = preferences.addPreset(named: "Mine")
        #expect(added.work == 35)
        #expect(preferences.preset == added)
    }

    @Test func editingThePresetInUseChangesTheTimer() {
        var preferences = Preferences()
        var classic = preferences.preset!
        classic.work = 30
        preferences.update(classic)
        #expect(preferences.workMins == 30)
        #expect(preferences.preset?.id == classic.id)

        var other = preferences.presets[0]
        other.work = 10
        preferences.update(other)
        #expect(preferences.workMins == 30)
    }

    @Test func equalPresetsAreToldApart() {
        var preferences = Preferences()
        let copy = preferences.addPreset(named: "Copy of Classic")
        #expect(preferences.preset?.id == copy.id)
        preferences.apply(preferences.presets.first { $0.name == "Classic" }!)
        #expect(preferences.preset?.name == "Classic")
    }

    @Test func deletingThePresetInUseKeepsTheLengths() {
        var preferences = Preferences()
        preferences.removePreset(preferences.preset!.id)
        #expect(preferences.preset == nil)
        #expect(preferences.workMins == 25)
    }

    @Test func presetsSurviveSavingAndOldFilesGetTheBuiltInOnes() throws {
        var preferences = Preferences()
        preferences.workMins = 35
        _ = preferences.addPreset(named: "Mine")
        let reloaded = try JSONDecoder().decode(Preferences.self, from: JSONEncoder().encode(preferences))
        #expect(reloaded == preferences)

        let old = try JSONDecoder().decode(Preferences.self, from: Data(#"{"workMins": 35}"#.utf8))
        #expect(old.presets == DurationPreset.builtIn)
    }
}
