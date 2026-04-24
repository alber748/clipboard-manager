import Carbon.HIToolbox
import Foundation

// MARK: - Notification

extension Notification.Name {
    static let toggleClipboardPopup = Notification.Name("toggleClipboardPopup")
}

// MARK: - Carbon hotkey (no Accessibility permission needed)

// Must be a free function (C-compatible) — cannot capture context
private func hotkeyCallback(
    _: EventHandlerCallRef?,
    _: EventRef?,
    _: UnsafeMutableRawPointer?
) -> OSStatus {
    DispatchQueue.main.async {
        NotificationCenter.default.post(name: .toggleClipboardPopup, object: nil)
    }
    return noErr
}

final class HotkeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var handlerRef: EventHandlerRef?

    /// Registers Option+V as the global hotkey.
    func register() {
        var eventSpec = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )

        let status = InstallEventHandler(
            GetApplicationEventTarget(),
            hotkeyCallback,
            1,
            &eventSpec,
            nil,
            &handlerRef
        )

        guard status == noErr else {
            Logger.log("[Hotkey] InstallEventHandler failed: \(status)")
            return
        }

        // kVK_ANSI_V = 9, optionKey = 0x0800
        let hotKeyID = EventHotKeyID(signature: 0x434C504D /* "CLPM" */, id: 1)
        let regStatus = RegisterEventHotKey(
            UInt32(kVK_ANSI_V),
            UInt32(optionKey),
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if regStatus != noErr {
            Logger.log("[Hotkey] RegisterEventHotKey failed: \(regStatus)")
        } else {
            Logger.log("[Hotkey] ⌥V registered successfully")
        }
    }

    func unregister() {
        if let ref = hotKeyRef {
            UnregisterEventHotKey(ref)
            hotKeyRef = nil
        }
    }

    deinit { unregister() }
}
