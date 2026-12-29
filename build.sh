#!/bin/bash
# Builds "build/One Eye Open.app" for Apple silicon and Intel. Needs Xcode or its Command Line Tools.
#   ./build.sh          build the app
#   ./build.sh --zip    also pack build/One-Eye-Open-<version>.zip and print its checksum
set -euo pipefail
cd "$(dirname "$0")"

VERSION=1.0.0
MIN_MACOS=14.0
APP="build/One Eye Open.app"
RES="$APP/Contents/Resources"
work=$(mktemp -d)

compile() { # output, then swiftc arguments. Both processor types are compiled at the same time, then joined
  local out="$1" arch pids=(); shift
  for arch in arm64 x86_64; do
    swiftc -O -target "$arch-apple-macos$MIN_MACOS" "$@" -o "$work/$(basename "$out").$arch" & pids+=($!)
  done
  for pid in "${pids[@]}"; do wait "$pid"; done
  lipo -create "$work/$(basename "$out")".{arm64,x86_64} -output "$out"
}

mkdir -p "$APP/Contents/MacOS" "$RES"
compile "$APP/Contents/MacOS/OneEyeOpen" -module-name OneEyeOpen -parse-as-library app/*.swift
compile "$RES/thermal" helper/thermal.swift
cp helper/helper.sh helper/setup.sh LICENSE "$RES/"
swiftc tools/app-icon.swift -o "$work/app-icon"
"$work/app-icon" "$work/AppIcon.iconset"
iconutil -c icns "$work/AppIcon.iconset" -o "$RES/AppIcon.icns"

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>io.github.bluespotato.one-eye-open</string>
  <key>CFBundleName</key><string>One Eye Open</string>
  <key>CFBundleExecutable</key><string>OneEyeOpen</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$VERSION</string>
  <key>CFBundleVersion</key><string>$VERSION</string>
  <key>LSMinimumSystemVersion</key><string>$MIN_MACOS</string>
  <key>LSUIElement</key><true/>
  <key>NSHumanReadableCopyright</key><string>MIT License</string>
</dict>
</plist>
PLIST

# Ad-hoc signature: enough to run, but not notarized by Apple (see "First launch" in the README)
codesign --force --sign - "$RES/thermal"
codesign --force --sign - "$APP"
codesign --verify --deep --strict "$APP"
echo "Built $APP ($VERSION)"

if [ "${1:-}" = "--zip" ]; then
  zip="One-Eye-Open-$VERSION.zip"
  ditto -c -k --keepParent "$APP" "build/$zip"
  (cd build && shasum -a 256 "$zip")
fi
