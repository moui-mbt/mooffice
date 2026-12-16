#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
evidence="$root/docs/evidence/ui-v3"
tmp="${MOOFFICE_UI_V3_TMP:-${TMPDIR:-/tmp}/mooffice-ui-v3-inspect}"
mkdir -p "$evidence" "$tmp"

audit() {
  local mode="$1"
  local width="$2"
  local height="$3"
  local slug="$4"
  local raw="$tmp/inspect-$slug.full.json"
  MOOFFICE_UI_SHOT="$mode" moui agent inspect "$root" \
    --app tools/screenshot_ui_v3 \
    --width "$width" \
    --height "$height" \
    --scale 2.0 \
    --only semantics,view_tree,layout \
    --json > "$raw"
  python3 tools/screenshot_ui_v3/audit.py "$raw" \
    --semantics-out "$evidence/inspect-$slug.json" \
    --summary-out "$evidence/audit-$slug.json" \
    --width "$width" \
    --height "$height"
}

audit slide 1440 900 moslide-1440x900
audit slide-inspector 1440 900 moslide-inspector-1440x900
audit sheet 1440 900 mosheet-1440x900
audit sheet-tools-all 1440 900 mosheet-tools-1440x900
audit write 1440 900 mowrite-1440x900
audit write-tables 1440 900 mowrite-tables-1440x900
audit write-page 1440 900 mowrite-page-1440x900

audit slide 1280 800 moslide-1280x800
audit sheet-tools-all 1280 800 mosheet-tools-1280x800
audit write-tables 1280 800 mowrite-tables-1280x800

audit slide 720 480 moslide-720x480
audit slide-inspector 720 480 moslide-inspector-720x480
audit sheet 720 480 mosheet-720x480
audit sheet-tools-all 720 480 mosheet-tools-720x480
audit write 720 480 mowrite-720x480
audit write-tables 720 480 mowrite-tables-720x480
audit write-page 720 480 mowrite-page-720x480
