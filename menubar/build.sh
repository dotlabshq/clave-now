#!/bin/bash
# Builds "clave now.app" (a menu bar item to start and stop the clave now screen) and puts it in /Applications (your user account is an administrator, so no password is needed).
set -e
here="$(cd "$(dirname "$0")" && pwd)"
repo="$(dirname "$here")"
nodebin="$(realpath "$(command -v node)")"
app="/Applications/clave now.app"
rm -rf "$app"
mkdir -p "$app/Contents/MacOS"
swiftc -O "$here/ClaveNow.swift" -o "$app/Contents/MacOS/ClaveNow"
cat > "$app/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>one.clave.now</string>
  <key>CFBundleName</key><string>clave now</string>
  <key>CFBundleExecutable</key><string>ClaveNow</string>
  <key>CFBundleIconFile</key><string>ClaveNow</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>LSMinimumSystemVersion</key><string>13.0</string>
  <key>LSUIElement</key><true/>
  <key>NSCalendarsUsageDescription</key><string>clave now shows your next meeting from your work calendar.</string>
  <key>NSCalendarsFullAccessUsageDescription</key><string>clave now shows your next meeting from your work calendar.</string>
  <key>ClaveNowDir</key><string>$repo</string>
  <key>ClaveNowNode</key><string>$nodebin</string>
</dict></plist>
PLIST
mkdir -p "$app/Contents/Resources"
# The app icon (made by menubar/make-icon.cjs); Finder, Raycast and the Dock show it.
cp "$here/ClaveNow.icns" "$app/Contents/Resources/ClaveNow.icns"
# A fixed signing identity, so macOS remembers the permissions you grant (Calendar, login item) across rebuilds. An ad hoc
# signature changes with every build, and macOS then asks again each time. The certificate is a self-signed one in the login
# keychain; its name is internal and stays "DeskCat Local" so that no new certificate has to be made.
CERT="DeskCat Local"
if security find-identity -p codesigning | grep -q "$CERT"; then
  codesign --force --sign "$CERT" --identifier one.clave.now "$app"
else
  echo "No $CERT certificate: signing ad hoc, so macOS will ask for permissions again after each build."
  codesign --force --sign - "$app" >/dev/null 2>&1 || true
fi
echo "Built $app"
