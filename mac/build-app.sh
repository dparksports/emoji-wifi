#!/bin/bash
set -e

APP_NAME="EmojiWifi"
BUILD_DIR=".build/release"
APP_DIR="${APP_NAME}.app"

# CLT 27.0's macOS 27 SDK implements SwiftUI's @State etc. as macros, but the
# CLT (unlike full Xcode) doesn't ship the SwiftUIMacros plugin, so SwiftUI
# fails to compile against it. Only when building with the CLT (not full
# Xcode, which has the plugin), fall back to the last SDK that still uses
# plain property wrappers. Remove this once CLT ships the macro plugin.
if [ -z "$SDKROOT" ] && [ -d "/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk" ] \
    && [[ "$(xcode-select -p)" == *CommandLineTools* ]]; then
    export SDKROOT="/Library/Developer/CommandLineTools/SDKs/MacOSX26.5.sdk"
fi

echo "🔨 Building ${APP_NAME}..."
swift build -c release 2>&1

echo "📦 Creating app bundle..."

# Clean previous build
rm -rf "$APP_DIR"

# Create bundle structure
mkdir -p "$APP_DIR/Contents/MacOS"
mkdir -p "$APP_DIR/Contents/Resources"

# Copy binary
cp "$BUILD_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/"

# Copy SPM resource bundle (SPM generates this alongside the binary)
RESOURCE_BUNDLE="${BUILD_DIR}/${APP_NAME}_${APP_NAME}.bundle"
if [ ! -d "$RESOURCE_BUNDLE" ]; then
    echo "❌ SPM resource bundle not found at $RESOURCE_BUNDLE" >&2
    exit 1
fi
cp -R "$RESOURCE_BUNDLE" "$APP_DIR/Contents/Resources/"
echo "   Copied resource bundle"

# Newer SwiftPM toolchains (e.g. GitHub's macOS runners) emit resource
# bundles in a flat layout — files at the bundle root, no Contents/Info.plist.
# Bundle(path:) can't load those, and the app would crash at startup
# (Bundle.module's fatalError). Normalize to the classic macOS layout.
TARGET_BUNDLE="$APP_DIR/Contents/Resources/${APP_NAME}_${APP_NAME}.bundle"
if [ ! -f "$TARGET_BUNDLE/Contents/Info.plist" ]; then
    echo "   Normalizing flat resource bundle to Contents/Resources layout..."
    mkdir -p "$TARGET_BUNDLE/Contents/Resources"
    mv "$TARGET_BUNDLE"/*.csv "$TARGET_BUNDLE"/*.json "$TARGET_BUNDLE/Contents/Resources/"
    cat > "$TARGET_BUNDLE/Contents/Info.plist" << 'BUNDLE_PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key>
    <string>com.emojiwifi.app.resources</string>
    <key>CFBundleName</key>
    <string>EmojiWifi_EmojiWifi</string>
    <key>CFBundlePackageType</key>
    <string>BNDL</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
</dict>
</plist>
BUNDLE_PLIST
fi

# Prove the shipped bundle is loadable-layout before we sign anything
test -f "$TARGET_BUNDLE/Contents/Info.plist"
test -f "$TARGET_BUNDLE/Contents/Resources/EmojiCatalog.json"
test -f "$TARGET_BUNDLE/Contents/Resources/single.csv"
test -f "$TARGET_BUNDLE/Contents/Resources/combos.csv"
echo "   Resource bundle verified (Contents/Info.plist + resources present)"

# Copy App Icon
if [ -f "${APP_NAME}.icns" ]; then
    cp "${APP_NAME}.icns" "$APP_DIR/Contents/Resources/"
    echo "   Copied app icon"
fi

# Create Info.plist
cat > "$APP_DIR/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleExecutable</key>
    <string>EmojiWifi</string>
    <key>CFBundleIdentifier</key>
    <string>com.emojiwifi.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>EmojiWifi</string>
    <key>CFBundleIconFile</key>
    <string>EmojiWifi</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>2026.12.13</string>
    <key>CFBundleVersion</key>
    <string>7</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSCameraUsageDescription</key>
    <string>EmojiWifi needs camera access to scan WiFi QR codes.</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSUIElement</key>
    <false/>
</dict>
</plist>
PLIST

# Sign the app bundle
echo "🔐 Signing app bundle (ad-hoc — not notarized; see README for first-launch notes)..."
codesign --force --sign - "$APP_DIR"

# Optional DMG: ./build-app.sh --dmg
if [ "$1" == "--dmg" ]; then
    echo "📀 Creating ${APP_NAME}.dmg..."
    hdiutil create -volname "${APP_NAME}" -srcfolder "${APP_DIR}" -ov -format UDZO "${APP_NAME}.dmg" -quiet
    echo "   ${APP_NAME}.dmg ready"
fi

echo ""
echo "✅ Built successfully: ${APP_DIR}"
echo "   To run:  open ${APP_DIR}"
echo "   To install: cp -R ${APP_DIR} /Applications/"
