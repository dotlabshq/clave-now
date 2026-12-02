#!/bin/bash
# Builds the release: dist/clave-now-<version>-macos.zip, holding "clave now.app" with everything it runs inside it.
#
# The app carries the committed files of this repository (git archive HEAD, so nothing local such as config.local.json or a
# token gets in) in Contents/Resources/app, and lot-map's drawing code built into workmap/vendor/, so the map works without
# the lot-map plugin. Node is not inside: the app runs the node on your PATH. One binary for Apple silicon and Intel.
#
# It is signed ad hoc, not notarized, so macOS quarantines the download; the README says how to clear it (xattr).
#
#   menubar/release.sh            build dist/
#   gh release create v<version> dist/clave-now-<version>-macos.zip ...   (by hand, after looking at it)
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
cd "$repo"
version="$(node -p "require('./package.json').version")"
if [ -n "$(git status --porcelain)" ]; then echo "Commit first: the release is built from HEAD." >&2; exit 1; fi
[ -f workmap/vendor/map.js ] || node workmap/vendor.mjs

dist="$repo/dist"
app="$dist/clave now.app"
res="$app/Contents/Resources"
rm -rf "$dist"
mkdir -p "$app/Contents/MacOS" "$res/app"

for arch in arm64 x86_64; do
  swiftc -O -target "$arch-apple-macos13" "$here/ClaveNow.swift" -o "$dist/ClaveNow-$arch"
done
lipo -create "$dist/ClaveNow-arm64" "$dist/ClaveNow-x86_64" -output "$app/Contents/MacOS/ClaveNow"
rm "$dist"/ClaveNow-*

cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>one.clave.now</string>
  <key>CFBundleName</key><string>clave now</string>
  <key>CFBundleExecutable</key><string>ClaveNow</string>
  <key>CFBundleIconFile</key><string>ClaveNow</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>$version</string>
  <key>CFBundleVersion</key><string>$version</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSCalendarsUsageDescription</key><string>clave now shows your next meeting from your work calendar.</string>
  <key>NSCalendarsFullAccessUsageDescription</key><string>clave now shows your next meeting from your work calendar.</string>
</dict></plist>
PLIST
cp "$here/ClaveNow.icns" "$res/ClaveNow.icns"

git archive HEAD | tar -x -C "$res/app"
cp -R workmap/vendor "$res/app/workmap/vendor"

codesign --force --deep --sign - "$app"
(cd "$dist" && ditto -c -k --keepParent "clave now.app" "clave-now-$version-macos.zip")
shasum -a 256 "$dist/clave-now-$version-macos.zip" | tee "$dist/clave-now-$version-macos.zip.sha256"
echo "Built $dist/clave-now-$version-macos.zip"
