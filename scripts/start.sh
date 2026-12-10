#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
if curl -fsS --max-time 1 http://127.0.0.1:8765/data?after=0 >/dev/null 2>&1; then
  echo "Port 8765 is already serving a local app. Stop that instance first." >&2; exit 1
fi
./scripts/build.sh "${1:-}"
mkdir -p .run
APP="$PWD/build/AirPodsMotionLab.app"
open "$APP"
if [[ "${1:-}" == "--memoji" ]]; then
  if curl -fsS --max-time 1 http://127.0.0.1:8766/health >/dev/null 2>&1; then
    echo "Port 8766 already in use; using existing renderer."
  else
    nohup "$PWD/build/memoji-server" > .run/memoji.log 2>&1 </dev/null &
    echo $! > .run/memoji.pid
  fi
fi
open http://127.0.0.1:8765/
