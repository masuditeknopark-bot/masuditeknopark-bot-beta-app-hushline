#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
checkpoint=$(mktemp -d)
processes=()
server=""
cleanup() {
  for process in "${processes[@]}" "$server"; do
    if [[ -n "$process" ]]; then kill "$process" 2>/dev/null || true; fi
  done
  rm -rf "$checkpoint"
}
trap cleanup EXIT

start_peer() {
  local log=$1
  shift
  timeout 45 godot --headless --script tests/public.gd -- "$@" >"$log" 2>&1 &
  processes+=("$!")
}

wait_for_peers() {
  local failed=0
  for process in "${processes[@]}"; do
    wait "$process" || failed=1
  done
  processes=()
  cat "$1"/*.log
  if (( failed )) || grep -qE 'SCRIPT ERROR|^ERROR:' "$1"/*.log; then
    exit 1
  fi
}

mkdir "$checkpoint/lan" "$checkpoint/dedicated"
unset HUSHLINE_PUBLIC_HOST
start_peer "$checkpoint/lan/host.log" host "$checkpoint/lan"
start_peer "$checkpoint/lan/guest.log" guest "$checkpoint/lan"
wait_for_peers "$checkpoint/lan"

godot --headless -- --public-server=beta >"$checkpoint/dedicated/server.log" 2>&1 &
server=$!
for _ in {1..80}; do
  if grep -q "Beta ready" "$checkpoint/dedicated/server.log"; then break; fi
  sleep .1
done
for index in {1..9}; do
  start_peer "$checkpoint/dedicated/guest-$index.log" dedicated "$checkpoint/dedicated" "$index" --public-host=127.0.0.1
done
wait_for_peers "$checkpoint/dedicated"
