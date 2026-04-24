import AppKit

// Entry point: no Dock icon, runs as background agent
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
