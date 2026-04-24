# Paste Vault

A lightweight, native macOS clipboard manager built entirely with Swift and SwiftUI. Lives in the menu bar, zero dock footprint.

## Features

- **Clipboard history** — keeps the last 10 copied items (text, images, RTF)
- **Auto-paste** — select an item and it's pasted instantly into whatever app you were using
- **Pin items** — pin entries to keep them forever, regardless of the 10-item limit
- **Reorder** — move items up or down via the context menu
- **Persists across restarts** — history is saved to disk in JSON
- **Launches at login** — registers itself via `SMAppService` (macOS 13+)
- **Duplicate detection** — identical consecutive copies are ignored

## Requirements

- macOS 13 Ventura or later
- **Accessibility permission** — required for the auto-paste feature (`⌘V` simulation)

## Install

### From source

```bash
git clone https://github.com/alberfunes/paste-vault.git
cd paste-vault
./install.sh
```

`install.sh` compiles the app, copies it to `/Applications`, sets up a LaunchAgent for login autostart, and launches it.

**On first launch macOS will ask for Accessibility permission** — go to
`System Settings → Privacy & Security → Accessibility` and enable Paste Vault.
Without this the popup works but auto-paste is disabled.

### Build only (no install)

```bash
./build.sh
# produces PasteVault.app in the project directory
```

### Build a distributable DMG

```bash
./make_dmg.sh          # uses version from Info.plist
./make_dmg.sh 1.2.0    # override version
# output: dist/PasteVault-x.x.x.dmg
```

## Usage

| Action | Result |
|---|---|
| `⌥V` | Open / close the history popup |
| Click an item | Copies it to the clipboard and auto-pastes into the previous app |
| Hover → `⋯` menu | Pin, reorder, or delete an item |
| Trash icon (header) | Clear all unpinned items |
| `Esc` or click outside | Close the popup without pasting |

## Project structure

```
Sources/PasteVault/
├── main.swift                 # Entry point — bootstraps NSApplication
├── AppDelegate.swift          # App lifecycle, status bar menu, login item
├── ClipboardMonitor.swift     # Polls NSPasteboard every 0.5 s for changes
├── ClipboardStore.swift       # Observable store: history, persistence, dedup
├── ClipboardItem.swift        # Model (text / image / RTF) + pasteboard factory
├── PopupWindowController.swift # NSPanel that floats near the cursor
├── ClipboardHistoryView.swift  # SwiftUI root view of the popup
├── ClipboardItemRow.swift      # Individual row with hover menu
├── HotkeyManager.swift        # Carbon hotkey (⌥V) — no Accessibility needed
├── PasteSimulator.swift       # Simulates ⌘V via CGEvent
└── Logger.swift               # Appends timestamped lines to ~/Library/Logs/PasteVault/
```

**Key flows:**

- **Copy detection**: `ClipboardMonitor` polls `NSPasteboard.changeCount`. On change it creates a `ClipboardItem` and hands it to `ClipboardStore`.
- **Popup**: `HotkeyManager` fires a `Notification` on `⌥V`; `PopupWindowController` shows an `NSPanel` (`.nonactivatingPanel` so the previous app keeps focus).
- **Paste**: when an item is selected, it's written to the pasteboard, the panel closes, the previous app is re-activated, and `PasteSimulator.simulateCmdV()` posts a `CGEvent` for `⌘V`.

## Logs

Runtime logs are written to:

```
~/Library/Logs/PasteVault/pastevault.log
```

Tail in real time:

```bash
tail -f ~/Library/Logs/PasteVault/pastevault.log
```

## Signing & notarization (for App Store / public distribution)

See the commented section at the bottom of `make_dmg.sh`. You'll need:

1. An Apple Developer Program membership ($99/year)
2. A `Developer ID Application` certificate
3. An app-specific password from [appleid.apple.com](https://appleid.apple.com)

## License

MIT — do whatever you want with it.
