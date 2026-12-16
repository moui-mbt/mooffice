#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
evidence="$root/docs/evidence/file-dialogs"
tmp="${MOOFFICE_UI_V2_TMP:-${TMPDIR:-/tmp}/mooffice-file-dialogs-inspect}"
mkdir -p "$evidence" "$tmp"

for mode in slide sheet write; do
  for size in 1440x900 720x480; do
    width="${size%x*}"
    height="${size#*x}"
    raw="$tmp/inspect-$mode-$size.full.json"
    MOOFFICE_UI_SHOT="$mode" moui agent inspect "$root" \
      --app tools/screenshot_ui_v3 \
      --width "$width" \
      --height "$height" \
      --scale 2.0 \
      --only semantics,view_tree,layout \
      --json > "$raw"
    python3 "$root/tools/screenshot_ui_v3/audit.py" "$raw" \
      --semantics-out "$evidence/inspect-$mode-$size.json" \
      --summary-out "$evidence/audit-$mode-$size.json" \
      --width "$width" \
      --height "$height"
  done
done
