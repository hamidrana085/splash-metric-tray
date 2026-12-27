#!/bin/bash
# Builds Splash Monitor as a standalone .app bundle.
# Usage: ./build.sh
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP="$DIR/Splash Monitor.app"
CONTENTS="$APP/Contents"

SDK="$(xcrun --show-sdk-path)"
TARGET="arm64-apple-macos13"

echo "Assembling bundle..."
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources"
cp "$DIR/Resources/Info.plist" "$CONTENTS/Info.plist"
if [ -f "$DIR/Resources/AppIcon.icns" ]; then
    cp "$DIR/Resources/AppIcon.icns" "$CONTENTS/Resources/AppIcon.icns"
fi

echo "Compiling sources..."
swiftc -O -sdk "$SDK" -target "$TARGET" \
    "$DIR"/Sources/*.swift \
    -o "$CONTENTS/MacOS/SplashMonitor"

# Ad-hoc sign so macOS lets the app run without a developer certificate.
codesign --force --sign - "$APP" 2>/dev/null || true

echo "Done: $APP"
