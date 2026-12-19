#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="MeteoAMWidget"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"
TMP_ICONSET="$BUILD_DIR/AppIcon.iconset"

echo "1/4 Compilazione release Swift ($APP_NAME)..."
swift build -c release --disable-sandbox --package-path "$ROOT_DIR"

BIN_PATH="$(swift build -c release --disable-sandbox --show-bin-path --package-path "$ROOT_DIR")/$APP_NAME"

echo "2/4 Creazione bundle $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"

echo "3/4 Generazione icona AppIcon.icns..."
swift "$ROOT_DIR/scripts/generate_icon.swift" "$TMP_ICONSET"
iconutil -c icns "$TMP_ICONSET" -o "$RESOURCES_DIR/AppIcon.icns"
rm -rf "$TMP_ICONSET"

echo "4/4 Firma ad-hoc..."
codesign --force --deep --sign - "$APP_BUNDLE"

echo "Fatto! App pronta in: $APP_BUNDLE"
echo "Per avviarla: open \"$APP_BUNDLE\""
