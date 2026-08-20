#!/usr/bin/env bash
set -euo pipefail

# Builds a proper MacNotch.app bundle from the Swift Package and stages it
# in ./build/MacNotch.app. A real .app bundle (rather than the raw
# executable `swift run` produces) is required for icon, login-item, and
# LSUIElement behavior to work correctly.
#
# Usage: ./scripts/build-app.sh [debug|release]

CONFIG="${1:-release}"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

echo "Building MacNotch ($CONFIG)…"
swift build -c "$CONFIG"

BIN_PATH="$(swift build -c "$CONFIG" --show-bin-path)"
APP_DIR="$ROOT_DIR/build/MacNotch.app"
CONTENTS_DIR="$APP_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$APP_DIR"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"

cp "$BIN_PATH/MacNotch" "$MACOS_DIR/MacNotch"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
if [ -f "$ROOT_DIR/Resources/AppIcon.icns" ]; then
  cp "$ROOT_DIR/Resources/AppIcon.icns" "$RESOURCES_DIR/AppIcon.icns"
fi

echo "Built $APP_DIR"
echo "Run it with: open \"$APP_DIR\""
echo "(First launch: macOS will ask you to allow Automation access for Quick Actions.)"
