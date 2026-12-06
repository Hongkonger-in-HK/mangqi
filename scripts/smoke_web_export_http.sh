#!/usr/bin/env bash
# Serve build/web and verify index.html loads. Prints SMOKE_WEB_EXPORT_OK.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
WEB="$ROOT/build/web"
PORT="${1:-8765}"
if [[ ! -f "$WEB/index.html" ]]; then
  echo "FAIL missing $WEB/index.html" >&2
  exit 1
fi
cd "$WEB"
python3 -m http.server "$PORT" >/tmp/mangqi_web_http.log 2>&1 &
PID=$!
cleanup() { kill "$PID" 2>/dev/null || true; }
trap cleanup EXIT
sleep 0.6
CODE=$(curl -s -o /tmp/mangqi_web_index.html -w "%{http_code}" "http://127.0.0.1:${PORT}/")
if [[ "$CODE" != "200" ]]; then
  echo "FAIL http $CODE" >&2
  exit 1
fi
if ! grep -q "Mangqi\|godot\|engine\|canvas" /tmp/mangqi_web_index.html; then
  echo "FAIL index.html unexpected content" >&2
  head -c 400 /tmp/mangqi_web_index.html >&2
  exit 1
fi
# wasm/pck presence
for f in index.js index.wasm index.pck; do
  if [[ ! -f "$WEB/$f" ]]; then
    echo "FAIL missing $f" >&2
    exit 1
  fi
done
echo "SMOKE_WEB_EXPORT_OK http://127.0.0.1:${PORT}/ index+wasm+pck"
