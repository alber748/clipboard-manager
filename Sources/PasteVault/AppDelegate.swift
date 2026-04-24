import AppKit
import SwiftUI
import ServiceManagement

// MARK: - App orchestrator

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem?
    private var monitor: ClipboardMonitor?
    private var hotkey: HotkeyManager?
    private var popup: PopupWindowController?

    // MARK: Launch

    func applicationDidFinishLaunching(_ note: Notification) {
        Logger.log("[App] Launched — PID \(ProcessInfo.processInfo.processIdentifier)")
        Logger.log("[App] Log file: \(Logger.logPath)")

        // Enforce single instance — terminate immediately if another copy is already running
        let others = NSRunningApplication.runningApplications(withBundleIdentifier: "com.alberfunes.pastevault")
            .filter { $0.processIdentifier != ProcessInfo.processInfo.processIdentifier }
        if !others.isEmpty {
            Logger.log("[App] Duplicate instance detected — exiting")
            NSApp.terminate(nil)
            return
        }

        // Request Accessibility permission (needed for ⌘V simulation)
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        let trusted = AXIsProcessTrustedWithOptions(opts)
        Logger.log("[App] Accessibility trusted: \(trusted)")

        setupStatusBar()

        monitor = ClipboardMonitor()
        monitor?.startMonitoring()

        hotkey = HotkeyManager()
        hotkey?.register()

        popup = PopupWindowController()

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(togglePopup),
            name: .toggleClipboardPopup,
            object: nil
        )

        // Register login item on first launch
        registerLoginItemIfNeeded()
    }

    // MARK: - Status bar

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let btn = statusItem?.button else { return }
        btn.image = NSImage(systemSymbolName: "doc.on.clipboard.fill",
                            accessibilityDescription: "Clipboard Manager")
        btn.image?.size = NSSize(width: 16, height: 16)

        let menu = NSMenu()
        let showItem = NSMenuItem(
            title: "Mostrar historial  ⌥V",
            action: #selector(togglePopup),
            keyEquivalent: ""
        )
        showItem.target = self
        menu.addItem(showItem)
        menu.addItem(.separator())

        let loginItem = NSMenuItem(
            title: "Iniciar al encender el Mac",
            action: #selector(toggleLoginItem),
            keyEquivalent: ""
        )
        loginItem.target = self
        loginItem.state  = loginItemEnabled ? .on : .off
        menu.addItem(loginItem)
        menu.addItem(.separator())

        let quit = NSMenuItem(title: "Salir", action: #selector(NSApp.terminate(_:)), keyEquivalent: "q")
        quit.target = NSApp
        menu.addItem(quit)

        statusItem?.menu = menu
    }

    // MARK: - Actions

    @objc private func togglePopup() {
        popup?.toggle()
    }

    @objc private func toggleLoginItem() {
        if #available(macOS 13, *) {
            let svc = SMAppService.mainApp
            do {
                if svc.status == .enabled {
                    try svc.unregister()
                } else {
                    try svc.register()
                }
            } catch {
                Logger.log("[App] Login item toggle failed: \(error)")
            }
            // Refresh checkmark
            if let menu = statusItem?.menu {
                for item in menu.items where item.action == #selector(toggleLoginItem) {
                    item.state = loginItemEnabled ? .on : .off
                }
            }
        }
    }

    // MARK: - Login item

    private var loginItemEnabled: Bool {
        if #available(macOS 13, *) {
            return SMAppService.mainApp.status == .enabled
        }
        return false
    }

    private func registerLoginItemIfNeeded() {
        guard #available(macOS 13, *) else { return }
        let svc = SMAppService.mainApp
        guard svc.status == .notRegistered else { return }
        try? svc.register()
        Logger.log("[App] Registered login item")
    }

}
