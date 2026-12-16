#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
images="$root/docs/images"
size="${1:-}"

case "$size" in
  1440x900) width=1440; height=900; title_size=28 ;;
  1280x800) width=1280; height=800; title_size=26 ;;
  720x480) width=720; height=480; title_size=18 ;;
  *)
    echo "usage: $0 <1440x900|1280x800|720x480>" >&2
    exit 2
    ;;
esac

out="$images/ui-v3-before-after-$size.png"
args=()
for workspace in moslide mosheet mowrite; do
  case "$workspace" in
    moslide) title="MoSlide" ;;
    mosheet) title="MoSheet" ;;
    mowrite) title="MoWrite" ;;
  esac
  v2="$images/ui-v2-$workspace-$size.png"
  v3="$images/ui-v3-$workspace-$size.png"
  if [[ "$size" == "720x480" && "$workspace" == "mosheet" ]]; then
    title="$title data tools"
    v2="$images/ui-v2-mosheet-advanced-$size.png"
    v3="$images/ui-v3-mosheet-tools-$size.png"
  fi
  [[ -f "$v2" ]] || { echo "missing $v2" >&2; exit 1; }
  [[ -f "$v3" ]] || { echo "missing $v3" >&2; exit 1; }
  args+=(
    -label "v2 · $title · $size" "$v2"
    -label "v3 · $title · $size" "$v3"
  )
done

montage "${args[@]}" \
  -tile 2x3 \
  -geometry "${width}x${height}+12+18" \
  -background "#F1F3F5" \
  -fill "#111827" \
  -font DejaVu-Sans \
  -pointsize "$title_size" \
  -depth 8 \
  -strip \
  "$out"

echo "$out"
