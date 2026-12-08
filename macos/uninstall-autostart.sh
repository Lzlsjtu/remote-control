#!/bin/bash
# Removes the launchd agent. The server keeps running until you run stop-cloudcli.sh.
LABEL="com.cloudcli.server"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
rm -f "$PLIST"
echo "Removed launchd agent '$LABEL'."
