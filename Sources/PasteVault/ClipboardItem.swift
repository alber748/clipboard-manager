import AppKit
import Foundation

// MARK: - Model

enum ClipboardContentType: String, Codable {
    case text
    case image
    case rtf
}

struct ClipboardItem: Identifiable, Codable, Equatable {
    let id: UUID
    var type: ClipboardContentType
    var textContent: String?
    var imageData: Data?
    var rtfData: Data?
    var isPinned: Bool
    var timestamp: Date

    // MARK: Display helpers

    var displayText: String? {
        switch type {
        case .text:
            return textContent
        case .rtf:
            guard let data = rtfData,
                  let attributed = try? NSAttributedString(
                    data: data,
                    options: [.documentType: NSAttributedString.DocumentType.rtf],
                    documentAttributes: nil
                  ) else { return nil }
            return attributed.string
        case .image:
            return nil
        }
    }

    var image: NSImage? {
        guard type == .image, let data = imageData else { return nil }
        return NSImage(data: data)
    }

    var typeLabel: String {
        switch type {
        case .text: return "Texto"
        case .image: return "Imagen"
        case .rtf: return "RTF"
        }
    }

    // MARK: Factory

    static func from(pasteboard: NSPasteboard) -> ClipboardItem? {
        // 1. Plain text
        if let text = pasteboard.string(forType: .string), !text.isEmpty {
            return ClipboardItem(
                id: UUID(), type: .text,
                textContent: text, imageData: nil, rtfData: nil,
                isPinned: false, timestamp: Date()
            )
        }

        // 2. Image
        if let image = NSImage(pasteboard: pasteboard),
           let tiff = image.tiffRepresentation,
           let bitmap = NSBitmapImageRep(data: tiff),
           let png = bitmap.representation(using: .png, properties: [:]) {
            // Skip huge images (>15 MB)
            if png.count <= 15_000_000 {
                return ClipboardItem(
                    id: UUID(), type: .image,
                    textContent: nil, imageData: png, rtfData: nil,
                    isPinned: false, timestamp: Date()
                )
            }
        }

        // 3. RTF
        if let data = pasteboard.data(forType: .rtf) {
            return ClipboardItem(
                id: UUID(), type: .rtf,
                textContent: nil, imageData: nil, rtfData: data,
                isPinned: false, timestamp: Date()
            )
        }

        return nil
    }

    static func == (lhs: ClipboardItem, rhs: ClipboardItem) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Date helper

extension Date {
    var relativeString: String {
        let diff = Date().timeIntervalSince(self)
        if diff < 5    { return "ahora" }
        if diff < 60   { return "\(Int(diff))s" }
        if diff < 3600 { return "\(Int(diff / 60)) min" }
        if diff < 86400 { return "\(Int(diff / 3600)) h" }
        let f = DateFormatter()
        f.dateFormat = "dd/MM"
        return f.string(from: self)
    }
}
