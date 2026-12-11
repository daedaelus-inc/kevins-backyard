#!/bin/bash
# Build script for DAEDAELUS Kevin's Backyard
# Run from: ~/CLAUDE-CODE/KEVINS-BACKYARD/KevinsBackyard/  (or let the DAE Launcher menu run it)
#
# DEPLOY PATTERN (same as AELink Console and Fabric Console, 02026-DEC-04):
#   1. Kill running instance
#   2. Build via swift build (SPM)
#   3. Bundle .app to ~/Applications/DAE (persistent; /tmp is emptied at restart), /tmp symlink kept
#   4. Relaunch, unless NO_OPEN=1 (the DAE Launcher sets it and opens the app itself)
#   RELEASE_DEPLOY=path: build the app there for a release package; do not stop, link or open anything
set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
APP_NAME="KevinsBackyard"
DISPLAY_NAME="Kevin's Backyard"
DEPLOY_DIR="$HOME/Applications/DAE/$APP_NAME.app"
if [ -n "$RELEASE_DEPLOY" ]; then DEPLOY_DIR="$RELEASE_DEPLOY"; NO_OPEN=1; fi
mkdir -p "$(dirname "$DEPLOY_DIR")"

echo "◇ Building DÆDÆLUS $DISPLAY_NAME..."

[ -n "$RELEASE_DEPLOY" ] || { killall "$APP_NAME" 2>/dev/null && echo "  ↳ Killed running instance" && sleep 0.5 || true; }

cd "$SCRIPT_DIR"
swift build -c release 2>&1

APP_DIR="$DEPLOY_DIR/Contents/MacOS"
rm -rf "$DEPLOY_DIR"
mkdir -p "$APP_DIR"
cp .build/release/"$APP_NAME" "$APP_DIR/"

cat > "$DEPLOY_DIR/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleName</key>
    <string>DÆDÆLUS Kevin's Backyard</string>
    <key>CFBundleIdentifier</key>
    <string>com.daedaelus.KevinsBackyard</string>
    <key>CFBundleVersion</key>
    <string>0.8.2</string>
    <key>CFBundleShortVersionString</key>
    <string>0.9.1</string>
    <key>CFBundleExecutable</key>
    <string>KevinsBackyard</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo ""
echo "✅ Build complete: $DEPLOY_DIR"
[ -n "$RELEASE_DEPLOY" ] || { [ -L /tmp/$APP_NAME.app ] || rm -rf /tmp/$APP_NAME.app; ln -sfn "$DEPLOY_DIR" /tmp/$APP_NAME.app 2>/dev/null || true; }
xattr -cr "$DEPLOY_DIR" 2>/dev/null || true
if [ -z "$NO_OPEN" ]; then echo "◇ Launching..."; open "$DEPLOY_DIR"; echo "✅ $DISPLAY_NAME running."; fi
