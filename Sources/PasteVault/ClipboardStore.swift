import AppKit
import Foundation
import Combine

// MARK: - Persistent clipboard store (singleton)

final class ClipboardStore: ObservableObject {
    static let shared = ClipboardStore()

    @Published private(set) var items: [ClipboardItem] = []

    private let maxUnpinned = 10
    private let storageURL: URL

    private init() {
        let support = FileManager.default.urls(
            for: .applicationSupportDirectory, in: .userDomainMask
        ).first!
        let dir = support.appendingPathComponent("ClipboardManager", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        storageURL = dir.appendingPathComponent("history.json")
        loadFromDisk()
    }

    // MARK: - Public API

    func add(_ item: ClipboardItem) {
        // Deduplicate: skip if identical to most recent unpinned
        if let first = unpinned.first {
            if isDuplicate(item, of: first) { return }
        }

        var updated = items

        // Remove existing duplicate anywhere in the list
        updated.removeAll { isDuplicate(item, of: $0) }

        // Insert right after pinned items
        let pinnedCount = updated.filter { $0.isPinned }.count
        updated.insert(item, at: pinnedCount)

        // Trim unpinned to maxUnpinned
        var unpinnedSeen = 0
        updated = updated.filter { i in
            if i.isPinned { return true }
            unpinnedSeen += 1
            return unpinnedSeen <= maxUnpinned
        }

        items = updated
        saveToDisk()
    }

    func togglePin(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }) else { return }
        items[idx].isPinned.toggle()
        // Re-sort: pinned items float to top
        let pinned = items.filter { $0.isPinned }
        let unpinnedList = items.filter { !$0.isPinned }
        items = pinned + unpinnedList
        saveToDisk()
    }

    func delete(_ id: UUID) {
        items.removeAll { $0.id == id }
        saveToDisk()
    }

    func moveUp(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }), idx > 0 else { return }
        items.swapAt(idx, idx - 1)
        saveToDisk()
    }

    func moveDown(_ id: UUID) {
        guard let idx = items.firstIndex(where: { $0.id == id }), idx < items.count - 1 else { return }
        items.swapAt(idx, idx + 1)
        saveToDisk()
    }

    func copyToPasteboard(_ item: ClipboardItem) {
        let pb = NSPasteboard.general
        pb.clearContents()
        switch item.type {
        case .text:
            if let t = item.textContent { pb.setString(t, forType: .string) }
        case .image:
            if let d = item.imageData, let img = NSImage(data: d) { pb.writeObjects([img]) }
        case .rtf:
            if let d = item.rtfData { pb.setData(d, forType: .rtf) }
        }
    }

    func clearUnpinned() {
        items.removeAll { !$0.isPinned }
        saveToDisk()
    }

    // MARK: - Computed

    var pinned: [ClipboardItem]   { items.filter { $0.isPinned } }
    var unpinned: [ClipboardItem] { items.filter { !$0.isPinned } }

    // MARK: - Persistence

    private func saveToDisk() {
        let enc = JSONEncoder()
        enc.dateEncodingStrategy = .iso8601
        guard let data = try? enc.encode(items) else { return }
        try? data.write(to: storageURL, options: .atomic)
    }

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: storageURL) else { return }
        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        if let loaded = try? dec.decode([ClipboardItem].self, from: data) {
            items = loaded
        }
    }

    // MARK: - Helpers

    private func isDuplicate(_ a: ClipboardItem, of b: ClipboardItem) -> Bool {
        guard a.type == b.type else { return false }
        switch a.type {
        case .text: return a.textContent == b.textContent
        case .rtf:  return a.rtfData == b.rtfData
        case .image: return false // images always unique
        }
    }
}
