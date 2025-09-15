#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_PROJECT="$ROOT_DIR/pomodoroProject_app/pomodoroProject_app.xcodeproj"
SCHEME="pomodoroProject_app"
BUILD_DIR="$ROOT_DIR/build"
DIST_DIR="$ROOT_DIR/dist"

echo "[1/4] Cleaning output folders"
rm -rf "$BUILD_DIR" "$DIST_DIR"
mkdir -p "$BUILD_DIR" "$DIST_DIR"

echo "[2/4] Building Release with xcodebuild"
set +e
xcodebuild -project "$APP_PROJECT" -scheme "$SCHEME" -configuration Release -derivedDataPath "$BUILD_DIR" | xcpretty
XC_STATUS=$?
set -e
if [ $XC_STATUS -ne 0 ]; then
  echo "Warning: xcodebuild returned non-zero (continuing)."
fi

APP_PATH=$(find "$BUILD_DIR/Build/Products/Release" -maxdepth 1 -name "*.app" -print -quit)
if [ -z "${APP_PATH:-}" ]; then
  echo "Error: built .app not found in $BUILD_DIR/Build/Products/Release" >&2
  exit 1
fi
echo "Built app: $APP_PATH"

DMG_PATH="$DIST_DIR/PomodoroOverlay.dmg"
ZIP_PATH="$DIST_DIR/PomodoroOverlay.zip"

if command -v create-dmg >/dev/null 2>&1; then
  echo "[3/4] Creating DMG via create-dmg"
  create-dmg --overwrite --volname "Pomodoro Overlay" "$DMG_PATH" "$APP_PATH" || true
else
  echo "create-dmg not found; skipping DMG creation. Install via: brew install create-dmg"
fi

echo "[4/4] Creating zip as fallback"
ditto -c -k --sequesterRsrc --keepParent "$APP_PATH" "$ZIP_PATH"

echo "Artifacts:"
ls -lh "$DIST_DIR"
echo "Done."


