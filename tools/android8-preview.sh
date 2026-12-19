#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
touch build/.gdignore
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.2.stable/android_debug.apk"
python3 tools/min_sdk.py "$base" "$tmp/api26.apk" 26
zipalign -P 16 -f 4 "$tmp/api26.apk" build/android8.apk
for row in "ARM64:arm64-v8a" "ARMv7:armeabi-v7a"; do
  label=${row%:*}
  abi=${row#*:}
  apk="$tmp/Hushline-0.0.1-preview-$label.apk"
  godot --headless --export-debug "Android 8 $label" "$apk"
  apksigner verify "$apk"
  zipalign -c -P 16 4 "$apk"
  aapt dump badging "$apk" > "$tmp/info"
  grep -Fx "sdkVersion:'26'" "$tmp/info"
  grep -Fx "native-code: '$abi'" "$tmp/info"
  cp "$apk" "build/$(basename "$apk")"
done
