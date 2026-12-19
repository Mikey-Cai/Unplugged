#!/bin/zsh
# Builds build/Unplugged.app (app + Dock tile plugin + icons). No dependencies beyond Xcode Command Line Tools.
# Signing: set SIGN_IDENTITY to a codesigning identity (e.g. an "Apple Development" certificate hash) to keep the
# Bluetooth permission across rebuilds; otherwise the app is ad-hoc signed and macOS asks for Bluetooth access again
# after every rebuild. Never add --options runtime here (not needed, and it complicates the Bluetooth entitlement).
set -euo pipefail
cd "${0:A:h}"
APP=build/Unplugged.app
TILE="$APP/Contents/PlugIns/StateTile.docktileplugin"
SIGN="${SIGN_IDENTITY:--}"

rm -rf build/Unplugged.app build/icons
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$TILE/Contents/MacOS" "$TILE/Contents/Resources"

swift scripts/make-icons.swift build/icons
iconutil -c icns build/icons/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"
cp build/icons/State_bt.png build/icons/State_wired.png "$TILE/Contents/Resources/"

swiftc -O -target "$(uname -m)-apple-macosx13.0" Sources/Unplugged/main.swift -o "$APP/Contents/MacOS/Unplugged"
clang -bundle -fobjc-arc -O2 -mmacosx-version-min=13.0 -framework AppKit Sources/StateTile/StateTile.m -o "$TILE/Contents/MacOS/StateTile"
cp Resources/Info.plist "$APP/Contents/Info.plist"
cp Resources/StateTile-Info.plist "$TILE/Contents/Info.plist"

codesign --force -s "$SIGN" -i io.github.mikey-cai.unplugged.tile "$TILE"
codesign --force -s "$SIGN" -i io.github.mikey-cai.unplugged "$APP"
codesign --verify --strict "$APP"
echo "built $APP"
