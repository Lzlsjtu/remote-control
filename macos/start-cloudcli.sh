#!/bin/bash
# Starts CloudCLI bound to this Mac's Tailscale address, so only devices on your tailnet can reach it.
#   ./start-cloudcli.sh           foreground: server output stays in this window
#   ./start-cloudcli.sh /log      unattended: server output goes to logs/cloudcli.log
# The launchd job (install-autostart.sh) runs it with /log.
set -u
PORT=3001
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/cloudcli/node_modules/@cloudcli-ai/cloudcli/dist-server/server/modules/cli/cli.js"
LOG="$ROOT/logs/cloudcli.log"

if [[ ! -f "$APP" ]]; then
  echo "[ERROR] CloudCLI is not installed: $APP"
  echo "         Run:  npm install --prefix \"$ROOT/cloudcli\""
  exit 1
fi

# launchd gives jobs a minimal PATH; add where node and the claude CLI live on a typical Mac.
export PATH="$HOME/.local/bin:/opt/homebrew/bin:/usr/local/bin:$PATH"

if lsof -nP -iTCP:"$PORT" -sTCP:LISTEN >/dev/null 2>&1; then
  echo "CloudCLI is already running on port $PORT."
  exit 0
fi

# Wait up to about 2 minutes for Tailscale to come up and assign this Mac's address.
TS=/Applications/Tailscale.app/Contents/MacOS/Tailscale
command -v tailscale >/dev/null 2>&1 && TS="$(command -v tailscale)"
HOST=""
for _ in $(seq 1 40); do
  [[ -z "$HOST" ]] && HOST="$("$TS" ip -4 2>/dev/null | head -1)"
  [[ -z "$HOST" ]] && sleep 3
done
if [[ -z "$HOST" ]]; then
  echo "[ERROR] Tailscale is not connected on this Mac, so its Tailscale address is unknown."
  exit 1
fi

export HOST SERVER_PORT="$PORT"

if [[ "${1:-}" == "/log" ]]; then
  mkdir -p "$ROOT/logs"
  exec >>"$LOG" 2>&1
else
  echo "CloudCLI is starting at http://$HOST:$PORT"
  echo "Keep this window open while you need it. Press Ctrl-C or run stop-cloudcli.sh to stop."
  echo
fi

# caffeinate keeps the Mac from idle-sleeping while the server runs, so a task
# started from the phone keeps going. Closing the lid still sleeps the Mac.
node "$APP" &
NODE_PID=$!
trap 'kill "$NODE_PID" 2>/dev/null' TERM INT HUP
caffeinate -i -w "$NODE_PID" &
wait "$NODE_PID"
