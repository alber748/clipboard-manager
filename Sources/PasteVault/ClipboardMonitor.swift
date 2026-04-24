import AppKit
import Foundation

// Polls NSPasteboard every 0.5s for changes
final class ClipboardMonitor {
    private var timer: Timer?
    private var lastChangeCount: Int = NSPasteboard.general.changeCount

    func startMonitoring() {
        // Run on main run loop so we can touch NSPasteboard safely
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            self?.poll()
        }
        RunLoop.main.add(timer!, forMode: .common)
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func poll() {
        let pb = NSPasteboard.general
        guard pb.changeCount != lastChangeCount else { return }
        lastChangeCount = pb.changeCount

        // Ignore changes we triggered ourselves
        if InternalPasteFlag.isActive { return }

        guard let item = ClipboardItem.from(pasteboard: pb) else { return }
        ClipboardStore.shared.add(item)
    }
}

// Prevent recording our own paste-back into pasteboard as a new item
enum InternalPasteFlag {
    static var isActive = false
}
