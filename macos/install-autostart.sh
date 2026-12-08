#!/bin/bash
# Registers a launchd agent that starts CloudCLI in the background at login and restarts it if it exits.
# No administrator rights needed. Run:  ./install-autostart.sh
set -eu
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
LABEL="com.cloudcli.server"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"

mkdir -p "$ROOT/logs" "$HOME/Library/LaunchAgents"
sed -e "s|__ROOT__|$ROOT|g" -e "s|__HOME__|$HOME|g" "$ROOT/macos/$LABEL.plist.template" > "$PLIST"
plutil -lint "$PLIST" >/dev/null

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
launchctl bootstrap "gui/$(id -u)" "$PLIST"

echo "Installed launchd agent '$LABEL'. It starts at login."
echo "Start it right now with:  launchctl kickstart -k gui/$(id -u)/$LABEL"
