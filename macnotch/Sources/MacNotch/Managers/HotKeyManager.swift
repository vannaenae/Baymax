import Foundation
import Carbon.HIToolbox

/// Registers one global hotkey (via Carbon's RegisterEventHotKey — still
/// the standard, fully public way to do this on macOS; there is no modern
/// AppKit/SwiftUI replacement, and this exact approach is what most
/// hotkey-capable Mac utilities use under the hood) to summon the expanded
/// notch from anywhere. Disabled until the user picks a key combo in
/// Settings (keyCode 0 = unset).
final class HotKeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var eventHandler: EventHandlerRef?
    var onTrigger: (() -> Void)?

    private static let signature: OSType = 0x4D4E4348 // 'MNCH'

    func register(keyCode: UInt32, modifiers: UInt32) {
        unregister()
        guard keyCode != 0 else { return }

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: OSType(kEventHotKeyPressed)
        )

        InstallEventHandler(
            GetApplicationEventTarget(),
            { _, _, userData in
                guard let userData else { return noErr }
                let manager = Unmanaged<HotKeyManager>.fromOpaque(userData).takeUnretainedValue()
                manager.onTrigger?()
                return noErr
            },
            1,
            &eventType,
            Unmanaged.passUnretained(self).toOpaque(),
            &eventHandler
        )

        let hotKeyID = EventHotKeyID(signature: Self.signature, id: 1)
        RegisterEventHotKey(keyCode, modifiers, hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let eventHandler {
            RemoveEventHandler(eventHandler)
            self.eventHandler = nil
        }
    }
}
