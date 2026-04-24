#!/bin/bash
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="PasteVault"
BUNDLE="$DIR/$APP_NAME.app"
DEST="/Applications/$APP_NAME.app"
LAUNCH_AGENT="$HOME/Library/LaunchAgents/com.personal.pastevault.plist"

# ── Build ────────────────────────────────────────────────────────────────────
echo "▶ Compilando..."
"$DIR/build.sh"

# ── Stop running instance ────────────────────────────────────────────────────
echo "▶ Deteniendo instancia anterior (si hay)..."
pkill -x "$APP_NAME" 2>/dev/null || true
sleep 0.5

# ── Install to /Applications ─────────────────────────────────────────────────
echo "▶ Instalando en $DEST..."
rm -rf "$DEST"
cp -r "$BUNDLE" "$DEST"

# ── LaunchAgent (fallback for login item) ────────────────────────────────────
echo "▶ Configurando inicio automático..."
mkdir -p "$(dirname "$LAUNCH_AGENT")"
cat > "$LAUNCH_AGENT" << PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.personal.pastevault</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Applications/PasteVault.app/Contents/MacOS/PasteVault</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <false/>
    <key>ProcessType</key>
    <string>Interactive</string>
</dict>
</plist>
PLIST

launchctl unload "$LAUNCH_AGENT" 2>/dev/null || true
launchctl load -w "$LAUNCH_AGENT"

# ── Launch ───────────────────────────────────────────────────────────────────
# LaunchAgent ya inicia la app con RunAtLoad=true.
# Si tras 1 segundo no hay proceso corriendo, lo abrimos como fallback.
echo "▶ Lanzando $APP_NAME..."
sleep 1
if ! pgrep -x "$APP_NAME" > /dev/null 2>&1; then
    open "$DEST"
fi

echo ""
echo "╔══════════════════════════════════════════════════════╗"
echo "║  ✓ Paste Vault instalado y en ejecución              ║"
echo "║                                                      ║"
echo "║  ⌥V  →  Mostrar/ocultar historial                    ║"
echo "║  🖥   →  Ícono en la barra de menú                   ║"
echo "║                                                      ║"
echo "║  IMPORTANTE: la primera vez macOS pedirá permiso     ║"
echo "║  de Accesibilidad — acéptalo para auto-pegar.        ║"
echo "╚══════════════════════════════════════════════════════╝"
