#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")" && pwd)"
python3 -m venv "$ROOT/.venv"
"$ROOT/.venv/bin/pip" install -r "$ROOT/backend/requirements.txt"
( cd "$ROOT/frontend" && npm install )
echo "Starting API on http://127.0.0.1:8001 and UI on http://127.0.0.1:5173"
"$ROOT/.venv/bin/uvicorn" app.main:app --app-dir "$ROOT/backend" --port 8001 --reload &
API_PID=$!
trap 'kill $API_PID' EXIT
( cd "$ROOT/frontend" && npm run dev -- --host 127.0.0.1 )
