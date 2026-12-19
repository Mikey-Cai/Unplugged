#!/bin/zsh
# Builds Unplugged, installs it to ~/Applications, starts it at login, and (optionally) pins it to the Dock.
# Usage: ./install.sh [--dry-run]
set -euo pipefail
cd "${0:A:h}"
DRY=0; [[ "${1:-}" == "--dry-run" ]] && DRY=1
run() { echo "+ $*"; (( DRY )) || "$@"; }

DEST="$HOME/Applications/Unplugged.app"
AGENT="$HOME/Library/LaunchAgents/io.github.mikey-cai.unplugged.plist"
LSREG=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister

run ./build.sh
run mkdir -p "$HOME/Applications" "$HOME/Library/LaunchAgents"
if [[ -d "$DEST" ]]; then run pkill -f "$DEST/Contents/MacOS/Unplugged" || true; run rm -rf "$DEST"; fi
run ditto build/Unplugged.app "$DEST"
run "$LSREG" -f "$DEST"

echo "+ write $AGENT"
(( DRY )) || cat > "$AGENT" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>io.github.mikey-cai.unplugged</string>
  <key>ProgramArguments</key>
  <array><string>/usr/bin/open</string><string>-g</string><string>-a</string><string>$DEST</string><string>--args</string><string>--background</string></array>
  <key>RunAtLoad</key><true/>
</dict>
</plist>
EOF
run launchctl bootout "gui/$(id -u)/io.github.mikey-cai.unplugged" 2>/dev/null || true
run launchctl bootstrap "gui/$(id -u)" "$AGENT"

echo
REPLY=""
if (( ! DRY )) && [[ -t 0 ]]; then
  read -q "REPLY?Add Unplugged to the Dock now? (restarts the Dock) [y/N] " || true
  echo
fi
if [[ "$REPLY" == "y" ]]; then
  # The Dock only loads a tile plugin for items whose "dock-extra" flag is 1; a plain `defaults write` of a new
  # persistent-apps entry gets dock-extra=0 and the icon never changes. So we write the entry with dock-extra=1.
  run defaults write com.apple.dock persistent-apps -array-add \
    "<dict><key>tile-data</key><dict><key>file-data</key><dict><key>_CFURLString</key><string>file://$DEST/</string><key>_CFURLStringType</key><integer>15</integer></dict><key>dock-extra</key><integer>1</integer></dict></dict>"
  run killall Dock
else
  echo "Drag $DEST into the Dock yourself. If the icon never switches between the two states, see the 'Dock icon never changes' row in AGENTS.md."
fi
echo
echo "Done. On first launch Unplugged asks which paired Bluetooth device to toggle, and macOS asks for Bluetooth access."
