#!/bin/bash
set -e

DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="PasteVault"
BINARY="$DIR/.build/release/$APP_NAME"
BUNDLE="$DIR/$APP_NAME.app"

echo "▶ Compilando $APP_NAME..."
cd "$DIR"
swift build -c release 2>&1

echo "▶ Creando bundle .app..."
rm -rf "$BUNDLE"
mkdir -p "$BUNDLE/Contents/MacOS"
mkdir -p "$BUNDLE/Contents/Resources"

# Always copy fresh binary (never stale)
cp "$BINARY"         "$BUNDLE/Contents/MacOS/$APP_NAME"
cp "$DIR/Info.plist" "$BUNDLE/Contents/"

echo ""
echo "✓ Bundle creado en: $BUNDLE"
echo ""
echo "Para instalar en /Applications, ejecuta:  ./install.sh"
