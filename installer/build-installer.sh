#!/bin/bash
# Builds Yapfast.app + a drag-to-install .dmg for Apple Silicon Macs, from the
# already-built binary. Run from anywhere; it uses paths relative to this file.
#
# Before running, build the binary once (from the repo root):
#   cargo build --locked --profile fast
#
# Output: Yapfast-<version>-macOS-arm64.dmg next to this script.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="$(dirname "$HERE")"
SRC="$REPO/target/fast/yapfast"
VERSION="$(sed -n 's/^version = "\([^"]*\)".*/\1/p' "$REPO/Cargo.toml" | head -1)"
DMG="$HERE/Yapfast-$VERSION-macOS-arm64.dmg"

[ -x "$SRC" ] || { echo "no binary at $SRC — run: cargo build --locked --profile fast" >&2; exit 1; }

STAGE="$HERE/.staging/Yapfast"
APP="$STAGE/Yapfast.app"
rm -rf "$HERE/.staging"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

cp "$SRC" "$APP/Contents/MacOS/yapfast"
chmod +x "$APP/Contents/MacOS/yapfast"

# Rebuild the .icns from the repo SVG if iconutil + rsvg are around; else reuse
# the committed one next to this script.
SVG="$REPO/assets/icons/app/icon.svg"
if command -v rsvg-convert >/dev/null && command -v iconutil >/dev/null; then
  SET="$(mktemp -d)/yapfast.iconset"; mkdir -p "$SET"
  for s in 16 32 64 128 256 512; do
    rsvg-convert -w "$s" -h "$s" -o "$SET/icon_${s}x${s}.png" "$SVG"
    rsvg-convert -w $((s*2)) -h $((s*2)) -o "$SET/icon_${s}x${s}@2x.png" "$SVG"
  done
  iconutil -c icns "$SET" -o "$APP/Contents/Resources/yapfast.icns"
else
  cp "$HERE/yapfast.icns" "$APP/Contents/Resources/yapfast.icns"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleName</key><string>Yapfast</string>
  <key>CFBundleDisplayName</key><string>Yapfast</string>
  <key>CFBundleIdentifier</key><string>io.github.yapfast.Yapfast</string>
  <key>CFBundleExecutable</key><string>yapfast</string>
  <key>CFBundleIconFile</key><string>yapfast</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>LSMinimumSystemVersion</key><string>11.0</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSMicrophoneUsageDescription</key><string>Yapfast uses the microphone for voice calls.</string>
  <key>NSCameraUsageDescription</key><string>Yapfast uses the camera for video calls.</string>
  <key>CFBundleURLTypes</key>
  <array><dict>
    <key>CFBundleURLName</key><string>Yapfast</string>
    <key>CFBundleURLSchemes</key><array><string>yapfast</string></array>
  </dict></array>
</dict>
</plist>
PLIST

# Drag target inside the DMG window.
ln -s /Applications "$STAGE/Applications"

# Ad-hoc sign (no Apple Developer ID here). --deep is fine for a single bundle.
codesign --force --deep --sign - "$APP"

rm -f "$DMG"
TMP="$HERE/.tmp.dmg"
hdiutil create -volname "Yapfast" -srcfolder "$STAGE" -ov -format UDRW "$TMP" >/dev/null
hdiutil convert "$TMP" -format UDZO -o "$DMG" >/dev/null
rm -f "$TMP"
rm -rf "$HERE/.staging"

cd "$HERE" && shasum -a 256 "$(basename "$DMG")" > SHA256SUMS
echo "built $(basename "$DMG"): $(du -h "$DMG" | cut -f1)"
