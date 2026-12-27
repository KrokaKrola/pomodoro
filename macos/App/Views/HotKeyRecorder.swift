import AppKit
import Carbon.HIToolbox
import SwiftUI

struct HotKeyRecorder: View {
    @Environment(AppModel.self) private var model
    @State private var monitor: Any?

    var body: some View {
        Button(monitor == nil ? model.preferences.values.hotKey.title : "Type a shortcut…") {
            monitor == nil ? startRecording() : stopRecording()
        }
        .monospacedDigit()
        .onDisappear(perform: stopRecording)
    }

    private func startRecording() {
        model.registerHotKey(whileRecording: true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == UInt16(kVK_Escape) {
                stopRecording()
            } else if let hotKey = HotKey(event) {
                model.preferences.values.hotKey = hotKey
                stopRecording()
            } else {
                NSSound.beep()
            }
            return nil
        }
    }

    private func stopRecording() {
        guard let monitor else { return }
        NSEvent.removeMonitor(monitor)
        self.monitor = nil
        model.registerHotKey()
    }
}

private extension HotKey {
    /// nil without ⌘, ⌃ or ⌥, because plain keys would stop working everywhere.
    init?(_ event: NSEvent) {
        let flags = event.modifierFlags
        guard !flags.isDisjoint(with: [.command, .control, .option]) else { return nil }
        let known: [(NSEvent.ModifierFlags, Int, String)] = [
            (.control, controlKey, "⌃"), (.option, optionKey, "⌥"), (.shift, shiftKey, "⇧"), (.command, cmdKey, "⌘"),
        ]
        let pressed = known.filter { flags.contains($0.0) }
        self.init(
            keyCode: UInt32(event.keyCode),
            modifiers: UInt32(pressed.map(\.1).reduce(0, |)),
            title: pressed.map(\.2).joined() + Self.keyName(event))
    }

    static func keyName(_ event: NSEvent) -> String {
        switch Int(event.keyCode) {
        case kVK_Space: "Space"
        case kVK_Return: "↩"
        case kVK_Tab: "⇥"
        case kVK_Delete: "⌫"
        case kVK_LeftArrow: "←"
        case kVK_RightArrow: "→"
        case kVK_UpArrow: "↑"
        case kVK_DownArrow: "↓"
        default: event.characters(byApplyingModifiers: [])?.uppercased() ?? "Key \(event.keyCode)"
        }
    }
}
