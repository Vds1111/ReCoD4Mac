#!/bin/bash
set -e
REPO_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
APP_OUT="$REPO_DIR/build-mac/KisakCOD-MP-Launcher.app"
mkdir -p "$APP_OUT/Contents/MacOS" "$APP_OUT/Contents/Resources"
cp "$REPO_DIR/build-mac/ports/ios/engine/kisakcod_mp_host" "$APP_OUT/Contents/MacOS/kisakcod_mp_host"
clang -x objective-c -fobjc-arc -framework Cocoa "$REPO_DIR/ports/macos/KisakCODLauncher.mm" -o "$APP_OUT/Contents/MacOS/KisakCOD-MP-Launcher"
codesign --force --deep --sign - "$APP_OUT"
echo "Built $APP_OUT"
