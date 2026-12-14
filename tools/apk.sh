#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
touch build/.gdignore
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
base="${XDG_DATA_HOME:-$HOME/.local/share}/godot/export_templates/4.7.2.stable/android_debug.apk"
python3 tools/min_sdk.py "$base" "$tmp/api29.apk"
zipalign -P 16 -f 4 "$tmp/api29.apk" build/android10.apk
godot --headless --export-debug Android "$tmp/Hushline.apk"
apk="$tmp/Hushline.apk"
apksigner verify --verbose "$apk"
zipalign -c -P 16 4 "$apk"
aapt dump badging "$apk" > "$tmp/info"
grep -Fx "sdkVersion:'29'" "$tmp/info"
grep -Fx "native-code: 'arm64-v8a'" "$tmp/info"
grep 'targetSdkVersion' "$tmp/info"
aapt dump permissions "$apk" > "$tmp/permissions"
grep -Fx "uses-permission: name='android.permission.INTERNET'" "$tmp/permissions"
cp "$apk" build/Hushline.apk
