#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
checkpoint=$(mktemp -d)
port=${1:-17677}
processes=()
cleanup() {
  for process in "${processes[@]}"; do
    kill "$process" 2>/dev/null || true
  done
  rm -rf "$checkpoint"
}
trap cleanup EXIT

start_peer() {
  local log=$1
  shift
  timeout 35 godot --headless --script tests/network.gd -- "$@" >"$log" 2>&1 &
  processes+=("$!")
}

wait_for_peers() {
  local failed=0
  for process in "${processes[@]}"; do
    wait "$process" || failed=1
  done
  processes=()
  cat "$@"/*.log
  if (( failed )) || grep -qE 'SCRIPT ERROR|^ERROR:' "$@"/*.log; then
    exit 1
  fi
}

mkdir "$checkpoint/rounds" "$checkpoint/full"
start_peer "$checkpoint/rounds/host.log" host "$checkpoint/rounds" "$port"
start_peer "$checkpoint/rounds/guest.log" guest "$checkpoint/rounds" "$port"
wait_for_peers "$checkpoint/rounds"

start_peer "$checkpoint/full/host.log" host_full "$checkpoint/full" "$port"
for index in {1..4}; do
  start_peer "$checkpoint/full/guest-$index.log" guest_full "$checkpoint/full" "$port" "$index"
done
wait_for_peers "$checkpoint/full"
