import AppKit
import CoreGraphics

enum PasteSimulator {
    /// Simulates ⌘V on the currently active application.
    /// Requires Accessibility permission (AXIsProcessTrusted).
    static func simulateCmdV() {
        guard AXIsProcessTrusted() else {
            Logger.log("[Paste] ERROR — Accessibility not trusted, cannot simulate ⌘V")
            return
        }
        let src     = CGEventSource(stateID: .hidSystemState)
        let keyDown = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: true)
        let keyUp   = CGEvent(keyboardEventSource: src, virtualKey: 0x09, keyDown: false)
        keyDown?.flags = .maskCommand
        keyUp?.flags   = .maskCommand
        keyDown?.post(tap: .cgAnnotatedSessionEventTap)
        keyUp?.post(tap: .cgAnnotatedSessionEventTap)
        Logger.log("[Paste] ⌘V simulated OK")
    }
}
