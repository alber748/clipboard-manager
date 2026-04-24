#!/bin/bash
# make_dmg.sh — Genera PasteVault-x.x.x.dmg listo para distribuir
#
# Uso:
#   ./make_dmg.sh            # usa la versión de Info.plist
#   ./make_dmg.sh 1.2.0      # sobreescribe la versión
#
# Requisitos: Xcode CLI tools (hdiutil, plutil — ya vienen con macOS)
# Para firmar/notarizar antes de subir a una tienda:
#   1. Conseguir Apple Developer Program ($99/año)
#   2. Descomentar la sección "FIRMA & NOTARIZACIÓN" al final del script

set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="PasteVault"
BUNDLE="$DIR/$APP_NAME.app"
DIST_DIR="$DIR/dist"

# ── Versión ───────────────────────────────────────────────────────────────────
VERSION="${1:-}"
if [ -z "$VERSION" ]; then
    VERSION=$(plutil -extract CFBundleShortVersionString raw "$DIR/Info.plist" 2>/dev/null || echo "1.0.0")
fi
DMG_NAME="${APP_NAME}-${VERSION}.dmg"
DMG_PATH="$DIST_DIR/$DMG_NAME"

echo "▶ Compilando $APP_NAME $VERSION..."
"$DIR/build.sh"

echo "▶ Preparando carpeta dist..."
rm -rf "$DIST_DIR"
mkdir -p "$DIST_DIR"

# ── Staging area ──────────────────────────────────────────────────────────────
STAGING="$DIST_DIR/_staging"
mkdir -p "$STAGING"
cp -r "$BUNDLE" "$STAGING/$APP_NAME.app"
ln -s /Applications "$STAGING/Applications"   # flecha "arrastrar aquí"

# ── Crear DMG temporal (r/w) ─────────────────────────────────────────────────
TMP_DMG="$DIST_DIR/_tmp.dmg"
hdiutil create \
    -volname "$APP_NAME $VERSION" \
    -srcfolder "$STAGING" \
    -ov \
    -fs HFS+ \
    -format UDRW \
    "$TMP_DMG" > /dev/null

# ── Compactar a DMG de sólo lectura (UDZO = zlib comprimido) ─────────────────
hdiutil convert "$TMP_DMG" \
    -format UDZO \
    -imagekey zlib-level=9 \
    -o "$DMG_PATH" > /dev/null

# ── Limpieza ──────────────────────────────────────────────────────────────────
rm -rf "$STAGING" "$TMP_DMG"

echo ""
echo "╔══════════════════════════════════════════════════════════╗"
printf "║  ✓ %-52s ║\n" "$DMG_NAME generado"
printf "║    %-52s ║\n" "dist/$DMG_NAME"
echo "║                                                          ║"
echo "║  Para distribuir directamente: comparte el .dmg          ║"
echo "║  Para Mac App Store: firma + notariza primero            ║"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

# ── FIRMA & NOTARIZACIÓN (descomenta cuando tengas Apple Developer) ───────────
# TEAM_ID="XXXXXXXXXX"
# IDENTITY="Developer ID Application: Tu Nombre ($TEAM_ID)"
# APPLE_ID="tu@email.com"
# APP_PASSWORD="xxxx-xxxx-xxxx-xxxx"   # app-specific password de appleid.apple.com
#
# echo "▶ Firmando app..."
# codesign --deep --force --verify --verbose \
#     --sign "$IDENTITY" \
#     --options runtime \
#     --entitlements "$DIR/entitlements.plist" \
#     "$STAGING/$APP_NAME.app"
#
# echo "▶ Firmando DMG..."
# codesign --sign "$IDENTITY" "$DMG_PATH"
#
# echo "▶ Enviando para notarización (puede tardar varios minutos)..."
# xcrun notarytool submit "$DMG_PATH" \
#     --apple-id "$APPLE_ID" \
#     --password "$APP_PASSWORD" \
#     --team-id "$TEAM_ID" \
#     --wait
#
# echo "▶ Grapando ticket de notarización..."
# xcrun stapler staple "$DMG_PATH"
# echo "✓ Listo para subir."
