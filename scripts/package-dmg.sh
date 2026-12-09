#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT_PATH="$ROOT_DIR/iResign.xcodeproj"
INFO_PLIST="$ROOT_DIR/AppSigner/Info.plist"
TARGET_NAME="iResign"
APP_NAME="iResign"
BUILD_ROOT="$ROOT_DIR/build"
RELEASE_DIR="$BUILD_ROOT/Release"
STAGE_DIR="$BUILD_ROOT/dmg-stage"

VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" "$INFO_PLIST" 2>/dev/null || echo "1.0.0")
DMG_PATH="$BUILD_ROOT/iResign-${VERSION}.dmg"
EXISTING_APP=""

if [[ "${1:-}" == "--app" && -n "${2:-}" ]]; then
    EXISTING_APP="$2"
fi

find_developer_dir() {
    local current_dir
    current_dir="$(xcode-select -p 2>/dev/null || true)"
    if [[ -n "$current_dir" && "$current_dir" != *"CommandLineTools"* && -x "$current_dir/usr/bin/xcodebuild" ]]; then
        echo "$current_dir"
        return 0
    fi

    if [[ -x "/Applications/Xcode.app/Contents/Developer/usr/bin/xcodebuild" ]]; then
        echo "/Applications/Xcode.app/Contents/Developer"
        return 0
    fi

    for app in /Applications/Xcode*.app; do
        if [[ -x "$app/Contents/Developer/usr/bin/xcodebuild" ]]; then
            echo "$app/Contents/Developer"
            return 0
        fi
    done

    return 1
}

if [[ -n "$EXISTING_APP" ]]; then
    APP_PATH="$EXISTING_APP"
    if [[ ! -d "$APP_PATH" ]]; then
        echo "Error: App bundle not found at $APP_PATH" >&2
        exit 1
    fi
else
    DEV_DIR="$(find_developer_dir || true)"
    if [[ -z "$DEV_DIR" ]]; then
        echo "Error: Full Xcode installation not found in /Applications." >&2
        echo "Please install Xcode or pass an exported .app via: $0 --app \"/path/to/iResign.app\"" >&2
        exit 1
    fi
    export DEVELOPER_DIR="$DEV_DIR"
    echo "Using Xcode: $DEVELOPER_DIR"

    rm -rf "$RELEASE_DIR"
    mkdir -p "$RELEASE_DIR"

    echo "Building $APP_NAME ($VERSION) [Release]..."
    "$DEVELOPER_DIR/usr/bin/xcodebuild" \
        -project "$PROJECT_PATH" \
        -target "$TARGET_NAME" \
        -configuration Release \
        CONFIGURATION_BUILD_DIR="$RELEASE_DIR" \
        clean build

    APP_PATH="$RELEASE_DIR/$APP_NAME.app"
    if [[ ! -d "$APP_PATH" ]]; then
        echo "Error: Built app not found at $APP_PATH" >&2
        exit 1
    fi
fi

echo "Staging DMG contents..."
rm -rf "$STAGE_DIR" "$DMG_PATH"
mkdir -p "$STAGE_DIR"
ditto "$APP_PATH" "$STAGE_DIR/$APP_NAME.app"
ln -s /Applications "$STAGE_DIR/Applications"

echo "Creating DMG: $DMG_PATH"
if diskutil image create from "$STAGE_DIR" --volumeName "$APP_NAME" --format UDZO "$DMG_PATH" 2>/dev/null; then
    true
else
    hdiutil create \
        -volname "$APP_NAME" \
        -srcfolder "$STAGE_DIR" \
        -ov \
        -format UDZO \
        "$DMG_PATH"
fi

rm -rf "$STAGE_DIR"

echo ""
echo "Done! macOS installer created at:"
echo "  $DMG_PATH"
