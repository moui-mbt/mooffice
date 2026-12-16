#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
images="$root/docs/images"
evidence="$root/docs/evidence/file-dialogs"
mkdir -p "$images" "$evidence"

for mode in slide sheet write; do
  for size in 1440x900 720x480; do
    width="${size%x*}"
    height="${size#*x}"
    MOOFFICE_UI_SHOT="$mode" moui agent screenshot "$root" \
      --app tools/screenshot_ui_v3 \
      --out "$images/file-dialogs-$mode-$size.png" \
      --width "$width" \
      --height "$height" \
      --scale 2.0 \
      --json > "$evidence/$mode-$size.json"
  done
done
