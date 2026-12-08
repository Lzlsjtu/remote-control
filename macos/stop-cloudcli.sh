#!/bin/bash
# Stops the CloudCLI server (and the agent processes it started).
PORT=3001
PIDS="$(lsof -nP -t -iTCP:"$PORT" -sTCP:LISTEN 2>/dev/null | sort -u)"
if [[ -z "$PIDS" ]]; then
  echo "CloudCLI is not running on port $PORT."
  exit 0
fi
for pid in $PIDS; do
  PGID="$(ps -o pgid= -p "$pid" 2>/dev/null | tr -d ' ')"
  echo "Stopping CloudCLI (PID $pid)..."
  if [[ -n "$PGID" ]]; then kill -TERM -- -"$PGID" 2>/dev/null; else kill -TERM "$pid" 2>/dev/null; fi
  kill -TERM "$pid" 2>/dev/null
done
