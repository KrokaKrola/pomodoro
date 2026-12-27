import SwiftUI

extension DurationPreset {
    static let workRange = 1...120
    static let shortBreakRange = 1...30
    static let longBreakRange = 1...60
    static let sessionsRange = 1...10

    var lengths: String { "\(work) / \(shortBreak) / \(longBreak) min, \(sessions) sessions" }
}

extension AppModel {
    func addPreset() {
        let preset = preferences.values.addPreset(named: "New Preset")
        settingsNavigation.open(.preset(preset.id))
    }

    func removePreset(_ id: DurationPreset.ID) {
        settingsNavigation.leave(.preset(id), for: .presets)
        preferences.values.removePreset(id)
    }
}

struct PresetList: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let preferences = model.preferences.values

        Section {
            ForEach(preferences.presets) { preset in
                Button { model.settingsNavigation.open(.preset(preset.id)) } label: {
                    row(preset, isInUse: preset.id == preferences.preset?.id)
                }
                .buttonStyle(.plain)
                .hoverHighlight(in: .rect(cornerRadius: 8), color: .primary.opacity(0.07), outset: CGSize(width: 6, height: 5))
                .contextMenu {
                    Button("Use") { model.preferences.values.apply(preset) }
                    Button("Edit…") { model.settingsNavigation.open(.preset(preset.id)) }
                    Divider()
                    Button("Delete", role: .destructive) { model.removePreset(preset.id) }
                }
            }
        } footer: {
            Button("Add Preset…", action: model.addPreset)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
    }

    private func row(_ preset: DurationPreset, isInUse: Bool) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(preset.displayName)
                Text(preset.lengths).font(.callout).foregroundStyle(.secondary).monospacedDigit()
            }
            Spacer()
            if isInUse { Text("In use").foregroundStyle(.secondary) }
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(.rect)
    }
}

struct PresetEditor: View {
    @Environment(AppModel.self) private var model
    @State private var isConfirmingDelete = false
    let id: DurationPreset.ID

    var body: some View {
        if let preset = model.preferences.values.presets.first(where: { $0.id == id }) {
            let binding = Binding { preset } set: { model.preferences.values.update($0) }
            let isInUse = model.preferences.values.preset?.id == id

            Section {
                TextField("Name", text: binding.name, prompt: Text("Untitled"))
            }
            Section {
                NumberRow(title: "Focus, min", value: binding.work, range: DurationPreset.workRange)
                NumberRow(title: "Short break, min", value: binding.shortBreak, range: DurationPreset.shortBreakRange)
                NumberRow(title: "Long break, min", value: binding.longBreak, range: DurationPreset.longBreakRange)
                NumberRow(title: "Focus sessions per cycle", value: binding.sessions, range: DurationPreset.sessionsRange)
            } footer: {
                HStack {
                    Button("Delete Preset…", role: .destructive) { isConfirmingDelete = true }
                    Spacer()
                    Button(isInUse ? "In Use" : "Use This Preset") { model.preferences.values.apply(preset) }
                        .disabled(isInUse)
                }
            }
            .alert("Delete “\(preset.displayName)”?", isPresented: $isConfirmingDelete) {
                Button("Delete", role: .destructive) { model.removePreset(id) }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The timer keeps its current lengths.")
            }
        }
    }
}
