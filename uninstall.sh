#!/bin/zsh
# Stops Unplugged, removes the login agent and moves the app to the Trash. Remove the Dock icon by dragging it out.
set -euo pipefail
launchctl bootout "gui/$(id -u)/io.github.mikey-cai.unplugged" 2>/dev/null || true
rm -f "$HOME/Library/LaunchAgents/io.github.mikey-cai.unplugged.plist"
pkill -f "Unplugged.app/Contents/MacOS/Unplugged" 2>/dev/null || true
if [[ -d "$HOME/Applications/Unplugged.app" ]]; then
  osascript -e "tell application \"Finder\" to delete POSIX file \"$HOME/Applications/Unplugged.app\"" >/dev/null
fi
defaults delete io.github.mikey-cai.unplugged 2>/dev/null || true
echo "Unplugged removed (app moved to the Trash). Drag its icon out of the Dock if it is still there."
