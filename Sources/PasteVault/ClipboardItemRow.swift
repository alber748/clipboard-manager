import SwiftUI
import AppKit

// MARK: - Single clipboard item row

struct ClipboardItemRow: View {
    let item: ClipboardItem
    let index: Int
    let isHovered: Bool
    let isCopied: Bool
    let onSelect: () -> Void
    let onPin: () -> Void
    let onDelete: () -> Void
    let onMoveUp: () -> Void
    let onMoveDown: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            // ── Main tap area ────────────────────────────────────────────
            Button(action: onSelect) {
                HStack(spacing: 10) {
                    indexBadge
                    contentPreview
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.leading, 14)
                .padding(.trailing, 6)
                .padding(.vertical, 10)
                .frame(minHeight: 66)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // ── Three-dot menu (visible on hover) ────────────────────────
            if isHovered {
                threeDotsMenu
                    .padding(.trailing, 10)
                    .transition(.opacity.combined(with: .scale(scale: 0.85, anchor: .trailing)))
            }
        }
        .background(
            isCopied
                ? Color.green.opacity(0.15)
                : isHovered
                    ? Color.accentColor.opacity(0.12)
                    : Color.clear
        )
        .animation(.easeInOut(duration: 0.12), value: isHovered)
        .animation(.easeInOut(duration: 0.12), value: isCopied)
    }

    // MARK: Index badge

    private var indexBadge: some View {
        ZStack {
            Circle()
                .fill(item.isPinned ? Color.yellow.opacity(0.2) : Color.primary.opacity(0.08))
                .frame(width: 26, height: 26)
            if item.isPinned {
                Image(systemName: "pin.fill")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(.yellow)
            } else {
                Text("\(index)")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
    }

    // MARK: Content preview

    @ViewBuilder
    private var contentPreview: some View {
        switch item.type {
        case .text, .rtf:
            textPreview

        case .image:
            imagePreview
        }
    }

    private var textPreview: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(item.displayText ?? "")
                .font(.system(size: 12.5))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .truncationMode(.tail)

            HStack(spacing: 6) {
                if item.type == .rtf {
                    badge("RTF", color: .purple)
                }
                Text(item.timestamp.relativeString)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                if let text = item.displayText, text.count > 0 {
                    Text("·")
                        .foregroundStyle(.quaternary)
                    Text("\(text.count) car.")
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    private var imagePreview: some View {
        HStack(spacing: 10) {
            if let img = item.image {
                Image(nsImage: img)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 48, height: 48)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(
                        RoundedRectangle(cornerRadius: 6)
                            .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                    )
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Imagen")
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(.primary)
                HStack(spacing: 6) {
                    if let d = item.imageData {
                        Text(ByteCountFormatter.string(fromByteCount: Int64(d.count), countStyle: .file))
                            .font(.system(size: 10))
                            .foregroundStyle(.tertiary)
                        Text("·")
                            .foregroundStyle(.quaternary)
                    }
                    Text(item.timestamp.relativeString)
                        .font(.system(size: 10))
                        .foregroundStyle(.tertiary)
                }
            }
        }
    }

    // MARK: Three-dot menu

    private var threeDotsMenu: some View {
        Menu {
            Button {
                onPin()
            } label: {
                Label(
                    item.isPinned ? "Desfijar" : "Fijar",
                    systemImage: item.isPinned ? "pin.slash" : "pin"
                )
            }

            Divider()

            Button { onMoveUp() } label: {
                Label("Mover arriba", systemImage: "chevron.up")
            }
            Button { onMoveDown() } label: {
                Label("Mover abajo", systemImage: "chevron.down")
            }

            Divider()

            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Eliminar", systemImage: "trash")
            }
        } label: {
            Image(systemName: "ellipsis")
                .font(.system(size: 12, weight: .medium))
                .rotationEffect(.degrees(90))
                .foregroundStyle(.secondary)
                .frame(width: 28, height: 28)
                .background(Color.primary.opacity(0.07))
                .clipShape(RoundedRectangle(cornerRadius: 7))
        }
        .menuStyle(.borderlessButton)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    // MARK: Helpers

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 9, weight: .semibold))
            .padding(.horizontal, 5)
            .padding(.vertical, 2)
            .background(color.opacity(0.15))
            .foregroundStyle(color)
            .clipShape(Capsule())
    }
}
