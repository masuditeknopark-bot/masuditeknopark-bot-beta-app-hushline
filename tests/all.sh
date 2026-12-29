#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
logs=$(mktemp -d)
trap 'rm -rf "$logs"' EXIT
# Keep practice rewards and roster unlocks separate from the developer wallet.
export XDG_DATA_HOME="$logs/data"
wallet="$XDG_DATA_HOME/godot/app_userdata/Hushline"
mkdir -p "$wallet"
printf "%s\n" "[shop]" "purchased=[2, 3, 4, 5, 6]" > "$wallet/player_points.cfg"
for suite in flower animation shop phase1 dummy killer survivors glass_house map_expansion abilities rework bots interpolation azure_status stun_immunity azure_match round_features network public; do
  echo "Running $suite"
  case "$suite" in
    network|public) cmd=(bash "tests/$suite.sh") ;;
    *) cmd=(timeout 100 godot --headless --fixed-fps 60 --script "tests/$suite.gd") ;;
  esac
  log="$logs/$suite"
  if ! "${cmd[@]}" >"$log" 2>&1 || ! grep -q '^PASS ' "$log" || grep -qE 'SCRIPT ERROR|^ERROR:' "$log"; then
    cat "$log"
    exit 1
  fi
  echo "$(grep -c '^PASS ' "$log") checks passed"
done
echo "Total $(grep -h '^PASS ' "$logs"/* | wc -l) checks passed"
