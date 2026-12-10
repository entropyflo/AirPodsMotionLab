#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
# Restrict termination to this checkout's exact executables.
bridge="$PWD/build/AirPodsMotionLab.app/Contents/MacOS/AirPodsMotionLab"
renderer="$PWD/build/memoji-server"
for pid in $(pgrep -x AirPodsMotionLab || true) $(pgrep -x memoji-server || true); do
  cmd="$(ps -p "$pid" -o command= 2>/dev/null || true)"
  if [[ "$cmd" == "$bridge" || "$cmd" == "$renderer" ]]; then kill "$pid" 2>/dev/null || true; fi
done
rm -f .run/memoji.pid
echo "Stopped this checkout's services."
