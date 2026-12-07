#!/bin/sh
set -eu

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_PATH="$ROOT_DIR/dist/iOSUpdateMonitor.app"
DERIVED_DATA_ROOT="$HOME/Library/Developer/Xcode/DerivedData"
XCODE_PRODUCT=""

for candidate in "$DERIVED_DATA_ROOT"/ios-update-monitor-macos-*/Build/Products/Debug/iOSUpdateMonitor; do
    if [ -x "$candidate" ] && { [ -z "$XCODE_PRODUCT" ] || [ "$candidate" -nt "$XCODE_PRODUCT" ]; }; then
        XCODE_PRODUCT="$candidate"
    fi
done

if [ -z "$XCODE_PRODUCT" ]; then
    echo "Build the iOSUpdateMonitor scheme in Xcode first; its Debug executable was not found." >&2
    exit 1
fi

rm -rf "$APP_PATH"
mkdir -p "$APP_PATH/Contents/MacOS" "$APP_PATH/Contents/Resources"
cp "$XCODE_PRODUCT" "$APP_PATH/Contents/MacOS/iOSUpdateMonitor"
cp "$ROOT_DIR/Resources/AppIcon.icns" "$APP_PATH/Contents/Resources/AppIcon.icns"

cat > "$APP_PATH/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>it</string>
    <key>CFBundleExecutable</key>
    <string>iOSUpdateMonitor</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.iosupdatemonitor.mac</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>iOS Update Monitor</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleSupportedPlatforms</key>
    <array>
        <string>MacOSX</string>
    </array>
    <key>CFBundleShortVersionString</key>
    <string>0.3.1</string>
    <key>CFBundleVersion</key>
    <string>5</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.utilities</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSPrincipalClass</key>
    <string>NSApplication</string>
</dict>
</plist>
PLIST

printf 'APPL????' > "$APP_PATH/Contents/PkgInfo"
codesign --force --deep --sign - "$APP_PATH"

printf 'Created %s using %s\n' "$APP_PATH" "$XCODE_PRODUCT"
