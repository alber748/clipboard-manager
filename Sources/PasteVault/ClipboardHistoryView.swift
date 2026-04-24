import SwiftUI
import AppKit

// MARK: - Main popup view

struct ClipboardHistoryView: View {
    @ObservedObject private var store = ClipboardStore.shared
    @State private var hoveredID: UUID? = nil
    @State private var copiedID: UUID? = nil   // feedback visual
    let onDismiss: () -> Void
    let onPaste: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider().opacity(0.5)
            content
            Divider().opacity(0.5)
            footer
        }
        .frame(width: 390)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(.regularMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.white.opacity(0.1), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.35), radius: 24, x: 0, y: 8)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            Image(systemName: "doc.on.clipboard.fill")
                .foregroundStyle(Color.accentColor)
            Text("Portapapeles")
                .font(.system(size: 13, weight: .semibold))
            Spacer()
            Text("⌥V para cerrar")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
            if !store.items.isEmpty {
                Button {
                    store.clearUnpinned()
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Limpiar historial (mantiene fijados)")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }

    // MARK: Content

    @ViewBuilder
    private var content: some View {
        if store.items.isEmpty {
            emptyState
        } else {
            ScrollView(showsIndicators: false) {
                LazyVStack(spacing: 0) {
                    // Pinned section
                    if !store.pinned.isEmpty {
                        sectionLabel(icon: "pin.fill", title: "Fijados", color: .yellow)
                        ForEach(Array(store.pinned.enumerated()), id: \.element.id) { idx, item in
                            itemRow(item: item, displayIndex: idx + 1)
                            if idx < store.pinned.count - 1 { rowDivider }
                        }
                        if !store.unpinned.isEmpty { sectionDivider }
                    }

                    // Recent section
                    if !store.unpinned.isEmpty {
                        if !store.pinned.isEmpty {
                            sectionLabel(icon: "clock", title: "Recientes", color: .secondary)
                        }
                        ForEach(Array(store.unpinned.enumerated()), id: \.element.id) { idx, item in
                            itemRow(item: item, displayIndex: store.pinned.count + idx + 1)
                            if idx < store.unpinned.count - 1 { rowDivider }
                        }
                    }
                }
            }
            .frame(maxHeight: 430)
        }
    }

    // MARK: Item row

    private func itemRow(item: ClipboardItem, displayIndex: Int) -> some View {
        ClipboardItemRow(
            item: item,
            index: displayIndex,
            isHovered: hoveredID == item.id,
            isCopied: copiedID == item.id,
            onSelect: { select(item) },
            onPin: { store.togglePin(item.id) },
            onDelete: { store.delete(item.id) },
            onMoveUp: { store.moveUp(item.id) },
            onMoveDown: { store.moveDown(item.id) }
        )
        .onHover(perform: { hovered in
            if store.items.contains(item) {
                hoveredID = hovered ? item.id : nil
            }
        })
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            Text("\(store.items.count) elemento\(store.items.count == 1 ? "" : "s")")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
            Spacer()
            Text("Clic para copiar · ⌘V para pegar")
                .font(.system(size: 10))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }

    // MARK: Empty state

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.on.clipboard")
                .font(.system(size: 36))
                .foregroundStyle(.tertiary)
            Text("Sin elementos copiados")
                .font(.callout)
                .foregroundStyle(.secondary)
            Text("Copia algo para empezar")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: .infinity)
        .padding(40)
    }

    // MARK: Section helpers

    private func sectionLabel(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 9, weight: .medium))
                .foregroundStyle(color)
            Text(title.uppercased())
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.tertiary)
                .tracking(0.5)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private var rowDivider: some View {
        Divider().padding(.leading, 52).opacity(0.4)
    }

    private var sectionDivider: some View {
        Divider().padding(.vertical, 4).opacity(0.5)
    }

    // MARK: - Select: copy to clipboard and close

    private func select(_ item: ClipboardItem) {
        Logger.log("[Select] Item tapped: \(item.displayText?.prefix(40) ?? "<image>")")
        copiedID = item.id
        InternalPasteFlag.isActive = true
        store.copyToPasteboard(item)
        Logger.log("[Select] Copied to pasteboard — scheduling paste")

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
            onPaste()   // closes popup + restores focus + simulates ⌘V
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                InternalPasteFlag.isActive = false
                copiedID = nil
            }
        }
    }
}
