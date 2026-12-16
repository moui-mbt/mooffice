#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
images="$root/docs/images"
evidence="$root/docs/evidence/ui-v3"
mkdir -p "$images" "$evidence"

capture() {
  local mode="$1"
  local width="$2"
  local height="$3"
  local slug="$4"
  local png="$images/ui-v3-$slug.png"
  local json="$evidence/$slug.json"
  MOOFFICE_UI_SHOT="$mode" moui agent screenshot "$root" \
    --app tools/screenshot_ui_v3 \
    --out "$png" \
    --width "$width" \
    --height "$height" \
    --scale 2.0 \
    --json > "$json"
  echo "$png"
}

capture slide 1440 900 moslide-1440x900
capture slide-inspector 1440 900 moslide-inspector-1440x900
capture sheet 1440 900 mosheet-1440x900
capture sheet-tools-all 1440 900 mosheet-tools-1440x900
capture write 1440 900 mowrite-1440x900
capture write-tables 1440 900 mowrite-tables-1440x900
capture write-page 1440 900 mowrite-page-1440x900
capture write-header-footer 1440 900 mowrite-header-footer-1440x900
capture write-find 1440 900 mowrite-find-1440x900

capture slide 1280 800 moslide-1280x800
capture slide-inspector 1280 800 moslide-inspector-1280x800
capture sheet 1280 800 mosheet-1280x800
capture sheet-tools-all 1280 800 mosheet-tools-1280x800
capture write 1280 800 mowrite-1280x800
capture write-tables 1280 800 mowrite-tables-1280x800
capture write-page 1280 800 mowrite-page-1280x800
capture write-header-footer 1280 800 mowrite-header-footer-1280x800

capture slide 720 480 moslide-720x480
capture slide-inspector 720 480 moslide-inspector-720x480
capture sheet 720 480 mosheet-720x480
capture sheet-tools-all 720 480 mosheet-tools-720x480
capture write 720 480 mowrite-720x480
capture write-tables 720 480 mowrite-tables-720x480
capture write-page 720 480 mowrite-page-720x480
capture write-header-footer 720 480 mowrite-header-footer-720x480
