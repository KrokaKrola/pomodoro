import Carbon.HIToolbox
import os

/// Carbon hot keys work system-wide without Accessibility permission.
final class GlobalHotKey {
    private static var action: () -> Void = {}
    private var reference: EventHotKeyRef?

    init(action: @escaping () -> Void) {
        Self.action = action
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            MainActor.assumeIsolated { GlobalHotKey.action() }
            return noErr
        }, 1, &pressed, nil, nil)
    }

    /// nil turns the hot key off.
    func register(_ hotKey: HotKey?) {
        if let reference { UnregisterEventHotKey(reference) }
        reference = nil
        guard let hotKey else { return }
        let id = EventHotKeyID(signature: OSType(0x504F_4D4F), id: 1)
        let status = RegisterEventHotKey(hotKey.keyCode, hotKey.modifiers, id, GetApplicationEventTarget(), 0, &reference)
        if status != noErr { Logger().error("Hot key \(hotKey.title) unavailable: \(status)") }
    }
}
