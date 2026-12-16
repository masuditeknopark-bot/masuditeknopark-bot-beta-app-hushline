#!/usr/bin/env bash
# Start one independent, authoritative process per public room.
set -euo pipefail
cd "$(dirname "$0")/.."
pids=()
cleanup() {
  for pid in "${pids[@]}"; do
    kill "$pid" 2>/dev/null || true
  done
  wait || true
}
trap cleanup EXIT
trap 'exit 0' TERM INT
for room in alpha beta ultra; do
  godot --headless -- --public-server="$room" &
  pids+=("$!")
done
wait -n
