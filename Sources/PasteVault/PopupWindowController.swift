import AppKit
import SwiftUI

// MARK: - Popup window that floats near the cursor

final class PopupWindowController {
    private var panel: NSPanel?
    private var clickMonitor: Any?
    private var keyMonitor: Any?
    private var isShowing = false
    private var previousApp: NSRunningApplication?

    // MARK: - Toggle

    func toggle() {
        isShowing ? hide() : show()
    }

    // MARK: - Show

    func show() {
        guard !isShowing else { hide(); return }

        previousApp = NSWorkspace.shared.frontmostApplication
        Logger.log("[Popup] Showing — previous app: \(previousApp?.bundleIdentifier ?? "nil")")

        let popupWidth: CGFloat  = 390
        let popupHeight: CGFloat = calculateHeight()

        let origin = bestOrigin(size: NSSize(width: popupWidth, height: popupHeight))

        // Build hosting view
        let rootView = ClipboardHistoryView(
            onDismiss: { [weak self] in self?.hide() },
            onPaste:   { [weak self] in self?.hideAndPaste() }
        )
        let hosting   = NSHostingView(rootView: rootView)
        hosting.frame = NSRect(x: 0, y: 0, width: popupWidth, height: popupHeight)

        // Build panel (non-activating: keeps focus on frontmost app)
        let p = NSPanel(
            contentRect: NSRect(x: origin.x, y: origin.y, width: popupWidth, height: popupHeight),
            styleMask:   [.borderless, .nonactivatingPanel],
            backing:     .buffered,
            defer:       false
        )
        p.contentView        = hosting
        p.isOpaque           = false
        p.backgroundColor    = .clear
        p.hasShadow          = true
        p.level              = .floating
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.isMovable          = false

        self.panel    = p
        self.isShowing = true
        // makeKeyAndOrderFront lets SwiftUI buttons receive clicks
        // nonactivatingPanel ensures the previous app doesn't lose focus
        p.makeKeyAndOrderFront(nil)

        startMonitors()
    }

    // MARK: - Hide

    func hide() {
        guard isShowing else { return }
        Logger.log("[Popup] Hiding")
        panel?.orderOut(nil)
        panel     = nil
        isShowing = false
        stopMonitors()
    }

    /// Hides the popup, restores focus to the previous app, then simulates ⌘V.
    func hideAndPaste() {
        let app = previousApp
        Logger.log("[Popup] hideAndPaste — restoring \(app?.bundleIdentifier ?? "nil")")
        hide()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.08) {
            if let app = app {
                Logger.log("[Popup] Activating previous app")
                app.activate(options: [])
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.06) {
                PasteSimulator.simulateCmdV()
            }
        }
    }

    // MARK: - Positioning logic
    //
    // Default: bottom-right of cursor.
    // Falls back to other quadrants when near a screen edge.

    private func bestOrigin(size: NSSize) -> NSPoint {
        let mouse  = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { $0.frame.contains(mouse) }
                  ?? NSScreen.main
        let frame  = screen?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)

        let offset: CGFloat = 12

        // Candidate origins: bottom-right, bottom-left, top-right, top-left
        let candidates: [(CGFloat, CGFloat)] = [
            (mouse.x + offset,             mouse.y - size.height - offset),  // ↘ default
            (mouse.x - size.width - offset, mouse.y - size.height - offset),  // ↙
            (mouse.x + offset,             mouse.y + offset),                 // ↗
            (mouse.x - size.width - offset, mouse.y + offset),                // ↖
        ]

        for (cx, cy) in candidates {
            let candidate = NSRect(x: cx, y: cy, width: size.width, height: size.height)
            if frame.contains(candidate) {
                return NSPoint(x: cx, y: cy)
            }
        }

        // Clamp to screen as last resort
        let x = min(max(mouse.x + offset, frame.minX + 8), frame.maxX - size.width - 8)
        let y = min(max(mouse.y - size.height - offset, frame.minY + 8), frame.maxY - size.height - 8)
        return NSPoint(x: x, y: y)
    }

    private func calculateHeight() -> CGFloat {
        let count = ClipboardStore.shared.items.count
        // Header 48 + rows (72 each, capped) + footer 36 + optional section headers 24
        let rows = min(count, 10)
        let hasSections = !ClipboardStore.shared.pinned.isEmpty && !ClipboardStore.shared.unpinned.isEmpty
        let sectionH: CGFloat = hasSections ? 48 : 24
        return CGFloat(rows) * 72 + 48 + 36 + sectionH
    }

    // MARK: - Monitors

    private func startMonitors() {
        // Close on outside click
        clickMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            guard let self, let p = self.panel else { return }
            let loc = NSEvent.mouseLocation
            if !p.frame.contains(loc) {
                DispatchQueue.main.async { self.hide() }
            }
        }

        // Escape key to close
        keyMonitor = NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return }
            if event.keyCode == 53 { // Escape
                DispatchQueue.main.async { self.hide() }
            }
        }
    }

    private func stopMonitors() {
        if let m = clickMonitor { NSEvent.removeMonitor(m); clickMonitor = nil }
        if let m = keyMonitor   { NSEvent.removeMonitor(m); keyMonitor   = nil }
    }
}
