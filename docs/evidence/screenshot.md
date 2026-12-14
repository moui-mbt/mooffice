# MoOffice screenshot evidence

## MoSlide M5 result

- Artifact: `docs/images/moslide-m5.png`
- Format: PNG, 2160×1440, 8-bit RGBA, sRGB
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `9bc3a1e89085cac690d788b130e3e93b69c14a0171ad1bb1ad1143475b608cb9`
- The screenshot app is `tools/screenshot_moslide_m5`. It seeds only through
  public `Msg`/`update`: `StartPresentation(true)`, one real
  `PresentationTick(65000)`, `PresentationSeek(1, 0, 0.5)` at page 2's
  Fade/FlyIn/Wipe click cue, and `PresentationToggleNotes`. No screenshot-only
  draw calls, document edits, or fake animation frames are used.
- The capture shows a chrome-free presentation slide, the real page-2 CJK
  content, header page counter `2 / 5`, elapsed timer `01:05`, `Step 1/2`,
  notes-open/fullscreen status, a real notes panel from `MoNotes`, and the
  bottom shortcut hint. There is no editor toolbar, thumbnail rail, inspector,
  ruler, or shape handle. Exact editor selection accent `#0D7AC7` has 0
  pixels.
- Mid-cue typed animation checks: title `#2` is the 500 ms On Click Fade and
  appears as the 80% navy/white blend `#4C7294` (10194 px, 557×62 box at
  x=117..673, y=224..285). Body `#3` is the 800 ms FlyIn Right and appears as
  the 50% blend `#8FA6BC` (2703 px, 238×40 box at x=197..434, y=383..422),
  shifted right by about 84 px. Card `#4` is the 700 ms Wipe Up and its
  `#E2EFF5` fill covers a 452×154 box at x=917..1368, y=391..544, about 57%
  of the full ~457×274 px frame. The later After Previous Appear target `#5`
  (`#E87E44`) has 0 exact pixels, so it is not painted early.
- Fixture checks: page 2 has a non-empty real notes story, page 3 has no
  notes, and the same `fixtures/mooffice-demo.pptx` retains M3 chart/notes/
  transition content and the M4 real 3×3 table with a merged cell. Raw JSON
  is in `docs/evidence/moslide-m5-screenshot-skia.json`; size, SHA-256, OCR,
  pixel and command details are in
  `docs/evidence/moslide-m5-screenshot-checks.txt`.

Successful capture command:

```sh
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
MOUI_SKIA_STUB_MODE=build LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
  moui agent screenshot --project "$PWD" --app tools/screenshot_moslide_m5 \
    --out docs/images/moslide-m5.png --width 1080 --height 720 --json
```

The command returned `ok: true`, `renderer: skia`, `width: 2160`,
`height: 1440`, and `diagnostics: []`. This is a real offscreen Skia render,
not a mocked image; CI does not run it because the GitHub runner does not
install the full Skia/Vulkan toolchain.

## MoWrite M0 result

- Artifact: `docs/images/mowrite-m0.png`
- Format: PNG, 2160×1440, 8-bit RGBA
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `26419f0b486a024c805fdf48f909a055530b7ac02fd4eb52b463fee20afeacaa`
- The screenshot app is `tools/screenshot_mowrite_m0`. It switches to MoWrite
  through public `Msg`/`update`, replaces body paragraph `p[2]` with
  `华南办公室季度纪要：CJK 段落已编辑 · MoWrite M0`, commits it, then selects
  `p[3]`, starts its editor, and leaves
  `第二段 CJK 编辑中 · 真实 pagelayout 首页` as a pending draft. The capture
  therefore shows the real `pagelayout` first page, page rail with three pages,
  edited CJK text, paragraph highlighter, bottom editor, dirty status, paragraph
  address, zoom, and undo/redo state.
- OCR with `chi_sim+eng` sees `MoWrite`, `MoOffice MoWrite M0 · DOCX 文档`,
  `华南办公室季度纪要: CJK 段落已编辑 · MoWrite M0`,
  `段落编辑 p[3] run p[3]/r[1]`,
  `第二段 CJK 编辑中 · 真实 pagelayout 首页`,
  `第 1/3 页`, `未保存`, `撤销1/重做0`, `缩放100%`, and the status text
  `正在编辑段落 p[3]`.

The exact successful offscreen command was:

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a" \
MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0 \
MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm' \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_mowrite_m0 \
  --out "$ROOT/docs/images/mowrite-m0.png" --json
```

The command returned `ok: true`, `renderer: skia`, `width: 2160`,
`height: 1440`, and `diagnostics: []`. The raw JSON is in
`docs/evidence/mowrite-m0-screenshot-skia.txt`; the size, hash, seeded state,
and OCR output are recorded in
`docs/evidence/mowrite-m0-screenshot-checks.txt`. The cached Skia release asset
was verified against the locked SHA-256 before this capture. The local Skia
stub archive is a build cache and is not checked in. This is a real offscreen
Skia render, not a mocked image; CI does not run it because the GitHub runner
does not install the full Skia/Vulkan link toolchain.

## MoWrite M1 result

- Artifact: `docs/images/mowrite-m1.png`
- Format: PNG, 2160×1440, 8-bit RGBA, sRGB, non-interlaced
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `6b7109b3c618e295539831be8e840c6c6762e06da64ce171a75705cf5f5987a4`
- The screenshot app is `tools/screenshot_mowrite_m1`. It loads the checked-in
  3-page fixture `fixtures/mooffice-demo.docx`, selects paragraph `p[9]` and
  its middle run `p[9]/r[2]`, edits the run to
  `多 run 已编辑 · CJK 截图` through `WriteDraftChanged` + `CommitWriteParagraph`,
  then applies bold, underline, 18 pt, `#C55A11`, and center alignment through
  the public messages. It leaves the page-2 rail selection, dirty state, and
  text inspector visible.
- The fixture provides the real 3-page pagination, two OOXML page breaks, CJK
  title, three-run mixed-format paragraph, centered/left-aligned paragraphs,
  and editable body region. The screenshot is not seeded with screenshot-only
  layout or placeholder text.
- Tesseract OCR (`chi_sim+eng`, psm 6) sees `MoWrite · 第 2/3 页`, `未保存`,
  `段落 p[9] · run p[9]/r[2]`, `撤销6/重做0`, `缩放100%`, the page-2 heading,
  the mixed-run CJK body, run format labels, and the alignment/insert/delete
  controls. OCR variants such as `pl9]`/`nrt2]` are expected for CJK UI text.
- Pixel checks on the exact PNG find `#1F4E79` 2812 px, `#008080` 552 px, and
  `#C55A11` 1855 px, matching the three fixture run colors (the edited target
  run is the 18 pt orange run). The raw MoUI response is in
  `docs/evidence/mowrite-m1-screenshot-skia.json`; the command, seeded state,
  OCR excerpt, hash, and pixel counts are in
  `docs/evidence/mowrite-m1-screenshot-checks.txt`.

The successful command reused the verified Skia release/stub from the local
MoWrite M0 cache and a local `libvulkan.so` linker alias:

```sh
ROOT="$PWD"
CACHE="/home/chuang/orca/workspaces/mooffice/mooffice-mowrite-m0/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$CACHE/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a" \
MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0 \
MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm' \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_mowrite_m1 \
  --out "$ROOT/docs/images/mowrite-m1.png" --json
```

The command returned `ok: true`, `renderer: skia`, `width: 2160`,
`height: 1440`, and `diagnostics: []`. Re-running it produced the same
SHA-256. This is a real offscreen Skia render, not a mocked image; CI does not
run the screenshot because the GitHub runner does not install the full
Skia/Vulkan link toolchain.

## MoSheet M0 result

- Artifact: `docs/images/mosheet-m0.png`
- Format: PNG, 2160×1440, RGBA
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `84d0bf6df4891e32fcdf1121dae47f41a1cf69ef3aa22abc01e3edf8eca85b2d`
- Seeded through the public `Msg`/`update` path: switch to MoSheet, select the
  `数据` sheet, select `A4`, start inline editing, type
  `CJK 已编辑 · MoSheet M0`, commit, and leave `A4` selected. The capture shows
  the virtual grid, row/column headers, selected-cell frame, formula bar,
  sheet tabs, dirty status, zoom/undo state, and the edited CJK cell.
- OCR sanity check sees `A4`, `CJK 已编辑 · MoSheet M0`, `-SUM(B2:B`,
  `MoSheet · 2/2`, the `概览`/`数据` tabs, and the formula cells.

The screenshot app is `tools/screenshot_sheet_m0`. The requested command is:

```sh
moui agent screenshot --project . --app tools/screenshot_sheet_m0 \
  --out docs/images/mosheet-m0.png --json
```

On this machine the default link line needs the Skia development name
`libvulkan.so`; only the runtime name `libvulkan.so.1` is installed. The
successful offscreen command reused the cached Skia release/stub and a local
linker alias (`/tmp/mooffice-vulkan-dev/libvulkan.so`):

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a" \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_sheet_m0 \
  --out "$ROOT/docs/images/mosheet-m0.png" --json
```

The command returned:

```json
{
  "schemaVersion": 1,
  "ok": true,
  "tool": "agent.screenshot",
  "toolVersion": "0.10.7",
  "project": {
    "root": "/home/chuang/orca/workspaces/mooffice/mooffice-m0",
    "module": "moui-mbt/mooffice",
    "app": "tools/screenshot_sheet_m0"
  },
  "artifact": {
    "path": "/home/chuang/orca/workspaces/mooffice/mooffice-m0/docs/images/mosheet-m0.png",
    "width": 2160,
    "height": 1440,
    "renderer": "skia",
    "scheme": "light"
  },
  "diagnostics": []
}
```

The raw response is stored in
`docs/evidence/mosheet-m0-screenshot-skia.txt`. This is a real offscreen Skia
render, not a mocked image. CI does not run this screenshot command because the
GitHub runner does not install the full Skia/Vulkan link toolchain.

## MoSheet M1 result

- Artifact: `docs/images/mosheet-m1.png`
- Format: PNG, 2160×1440, 8-bit RGBA, sRGB, non-interlaced
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `38d7d56041d1907915f2f697d0147165a804c557044df69633e3e516e55dbcfb`
- The screenshot app is `tools/screenshot_sheet_m1`. It loads the checked-in
  programmatic fixture `fixtures/mooffice-sheet.xlsx`, anchors at `D6`, sends
  four `Shift+ArrowUp` and two `Shift+ArrowLeft` through the public
  `Msg`/`update` path, and leaves active cell `B2` with normalized range
  `B2:D6` (`5×3`). The capture therefore shows the virtual grid, normalized
  range overlay, active-cell frame, row/column header selection state, formula
  bar/name box, format toolbar, sheet rail, dirty/zoom/undo state, and
  `剪贴板 仅应用内` in the offscreen context.
- The fixture supplies the visible bold/filled/centered CJK header, formula
  cells, 30/24/28/34 pt row heights, and 18/11/13/15 character column widths,
  so these are real XLSX-derived values rather than screenshot-only constants.
- Tesseract OCR (`chi_sim+eng`, psm 6) sees `B2:D6`, the `5x3` range size,
  `项目` / `一月` / `二月` / `合计`, the formula/total row, `复制源 2x3`,
  `复制文本`, `TRUE`, `合并标题`, the `MoSheet · M1 证据 (1/1)` status, and
  `剪贴板 仅应用内`.
- Pixel checks against the fixture fills find 91,797 exact `#1F4E79` header
  pixels and 20,263 exact `#FFF2CC` total-row pixels; selection/overlay blues
  such as `#CCE6FF` and `#DFECFC` are also present.

The requested command is:

```sh
moui agent screenshot --project . --app tools/screenshot_sheet_m1 \
  --out docs/images/mosheet-m1.png --json
```

On this machine the default link line again needs the development name
`libvulkan.so`; only `libvulkan.so.1` is installed. The successful offscreen
command reused the verified Skia release and the current same-toolchain stub
cache, with a local linker alias:

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-299/libmoui_skia_stub.a" \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_sheet_m1 \
  --out "$ROOT/docs/images/mosheet-m1.png" --json
```

The command returned `ok: true`, `renderer: skia`, `width: 2160`,
`height: 1440`, and `diagnostics: []`. The raw JSON is stored in
`docs/evidence/mosheet-m1-screenshot-skia.json`; the geometry, hash, seeded
state, OCR excerpt, and pixel checks are in
`docs/evidence/mosheet-m1-screenshot-checks.txt`. This is a real offscreen
Skia render, not a placeholder or mocked image. CI does not run this command
because the GitHub runner does not install the full Skia/Vulkan toolchain.

## MoSheet M2 result

- Artifact: `docs/images/mosheet-m2.png`
- Format: PNG, 2160×1440, 8-bit RGBA, sRGB, non-interlaced
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `3c8c9ef714b913e402cfa8a0a02cc8bbfce7bc93ad469334846d561b9e9ae27d`
- The screenshot app is `tools/screenshot_sheet_m2`. It loads the checked-in
  programmatic fixture `fixtures/mooffice-sheet.xlsx`, switches to the `计算`
  sheet (index 1), anchors at `D5`, sends two `Shift+ArrowUp` and three
  `Shift+ArrowLeft` through the public `Msg`/`update` path, leaving active
  cell `A3` with normalized range `A3:D5` (`3×4`), then zooms to 120%.
- The fixture supplies `A3=SUM(A1:A2)`, `B1=A3*2`, the absolute reference
  `C1=$A$3+10`, the quoted cross-sheet references
  `汇总!B2='计算'!A3+1` / `C2='计算'!$A$3+2`, the cycle `D4=D4+1`,
  divide-zero and invalid-reference cells, General/`0.00`/`0.00%`/`¥`/`$`
  formats, and M1 bold plus `#E2EFDA` fill styles. No placeholder image is
  used.
- The capture shows formula bar raw formula `=SUM(A1:A2)` next to the separate
  display value `5`, grid formatted values including `1,234.50`, `12.34%`,
  `¥1,234.50` and `$1,234.50`, the number-format picker, the `A3:D5` range
  selection with M1 formatting, three tabs (`M1 证据` / `计算` / `汇总`) with
  `计算` active, and the status
  `重算 16/16 个公式 · 循环 1`, `使用范围 A1:E7`, `缩放 120%`.
- Tesseract OCR (`chi_sim+eng`, psm 6) sees `fx A3:D5`, `=SUM(A1:A2)`,
  `显示 5`, `1.234.50`/`1234.50`, `12.34%`, `L.234.50`, the `M1 证据` and
  `汇总` tabs, `MoSheet - 计算 (2/3)`, `范围 A3:D5 - 3x4`,
  `重算 16/16 个公式 :循环1`, `使用范围 Al:E7`, and `缩放 120%`; OCR variants
  such as `Al:E7` are expected. Pixel checks find 11,280 exact `#E2EFDA`
  pixels, 44,746 `#CCE6FF` selection pixels and 65,952 `#DFECFC` range-overlay
  pixels.

The successful command reused the verified Skia release/stub and local
`libvulkan.so` linker alias:

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_SKIA_LIB=skia \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-299/libmoui_skia_stub.a" \
MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0 \
MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm' \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_sheet_m2 \
  --out "$ROOT/docs/images/mosheet-m2.png" --json
```

The command returned `ok: true`, `renderer: skia`, `width: 2160`,
`height: 1440`, and `diagnostics: []`; re-running it produced the same
SHA-256. The raw JSON is in
`docs/evidence/mosheet-m2-screenshot-skia.json`; the seeded state, OCR excerpt,
hash, and pixel checks are in
`docs/evidence/mosheet-m2-screenshot-checks.txt`. This is a real offscreen
Skia render, not a mocked image; CI does not run it because the GitHub runner
does not install the full Skia/Vulkan link toolchain.

## M1 result

- Artifact: `docs/images/moslide-m1.png`
- Format: PNG, 2160×1440, RGBA
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `0fa6fd28d35755e6b02c11fe659cc5bfdd38fb03556ecbead9290240d5eaff11`
- The seeded app loads the demo, selects the body text shape `#3` on slide 2,
  opens its in-place editor, and sets the draft text to
  `正文 M1 已编辑 · 选择框 + 文本编辑`. The capture therefore shows the selection
  frame, all eight handles, the overlay text field, both real content thumbnails,
  and the dirty/status UI. OCR sanity checks see the title bar, toolbar,
  `1. MoOffice M0` / `2. M0 vertical spike` thumbnails, the edited CJK body text,
  and the `2/2` status line. A pixel sanity check finds the accent selection
  component spanning `(714,542)–(1389,896)`, which contains the 1.5px frame and
  the eight resize handles around the inset editor overlay.

The screenshot app is `tools/screenshot_m1` and uses the public `Msg`/`update`
path, so it does not special-case the renderer. The default requested command is:

```sh
moui agent screenshot --project . --app tools/screenshot_m1 \
  --out docs/images/moslide-m1.png --json
```

On this machine the default link line fails because only `libvulkan.so.1` is
installed while Skia requests the development name `-lvulkan`. The successful
offscreen capture reused the cached Skia and stub build plus a local linker
alias:

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a" \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_m1 \
  --out "$ROOT/docs/images/moslide-m1.png" --json
```

The command returned:

```json
{
  "schemaVersion": 1,
  "ok": true,
  "tool": "agent.screenshot",
  "toolVersion": "0.10.7",
  "project": {
    "root": "/home/chuang/orca/workspaces/mooffice/mooffice-m0",
    "module": "moui-mbt/mooffice",
    "app": "tools/screenshot_m1"
  },
  "artifact": {
    "path": "/home/chuang/orca/workspaces/mooffice/mooffice-m0/docs/images/moslide-m1.png",
    "width": 2160,
    "height": 1440,
    "renderer": "skia",
    "scheme": "light"
  },
  "diagnostics": []
}
```

The raw response is also stored in
`docs/evidence/moslide-m1-screenshot-skia.txt`. This is a real offscreen
Skia render, not a mocked image. CI does not run this screenshot command because
the GitHub runner does not install the full Skia/Vulkan link toolchain.

## M0 result

### Result

- Artifact: `docs/images/moslide-m0.png`
- Format: PNG, 2160×1440, sRGB, RGBA
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- OCR sanity check sees the document title bar, both slide list entries,
  `MoOffice M0`, and the `1/2` status line.

### Commands

The exact requested command on this machine is:

```sh
moui agent screenshot --project . --out docs/images/moslide-m0.png --json
```

With `MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` (the fast-check workaround) it aborts
with `could not create the skia renderer`, because that hatch intentionally links
the SKIA-unavailable stub. Without the hatch, the real offscreen Skia link on
this machine initially failed at `/usr/bin/ld: cannot find -lvulkan`: only
`libvulkan.so.1` was installed, while the Skia link line requests the
development name `-lvulkan`. Raw logs are in
`docs/evidence/moslide-m0-screenshot.txt`,
`docs/evidence/moslide-m0-screenshot-xvfb.txt`, and
`docs/evidence/moslide-m0-screenshot-skia-blocker.txt`; the successful JSON
response is in `docs/evidence/moslide-m0-screenshot-skia.txt`.

The successful capture used the existing cached Skia release and stub plus a
local development symlink to the installed Vulkan runtime. The cache paths are
absolute because MoUI runs the Skia prebuild from the dependency directory, so
relative paths can resolve against the wrong working directory:

```sh
ROOT="$PWD"
SKIA_CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so

MOUI_SKIA_SKIA_INCLUDE="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$SKIA_CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$SKIA_CACHE/stub-build/linux-skia-392403-10-291/libmoui_skia_stub.a" \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --out "$ROOT/docs/images/moslide-m0.png" --json
```

The command returned:

```json
{
  "schemaVersion": 1,
  "ok": true,
  "tool": "agent.screenshot",
  "toolVersion": "0.10.7",
  "artifact": {
    "path": "docs/images/moslide-m0.png",
    "width": 2160,
    "height": 1440,
    "renderer": "skia",
    "scheme": "light"
  },
  "diagnostics": []
}
```

`xvfb-run` was also attempted; it did not fix the missing Skia/Vulkan link
component. With the local Vulkan symlink and cached paths, the offscreen path
does not require a display. The committed PNG was regenerated from the final
renderer source (11 tests passing) and has SHA-256
`e8ba87b40dc036776418abf36edecac4aca59f040dc9eed00fed2a5cf0a28b25`.

## MoSlide M4 result

- Artifact: `docs/images/moslide-m4.png`
- Format: PNG, 2160×1440, 8-bit RGBA, non-interlaced (1080×720 logical at 2×)
- Renderer reported by MoUI: `skia`
- MoUI diagnostics: `[]`
- SHA-256: `e79363def0918a0aadfdbe359968b7abbe81fd539f43ddd8730a9a965ef407af`
- The screenshot app is `tools/screenshot_moslide_m4`. It seeds only through
  public `Msg`/`update`: load the built-in fixture, click the center of the real
  table graphic frame, select the merged origin cell `R2C2`, close the text
  inspector, expand the table and animation inspectors, start the paint-only
  preview, and advance to the completed FlyIn step. The capture shows the real
  3×3 CJK table with its merged cell, the table inspector, all three animation
  rows, and the status line at preview step `2/3`, progress `100%`. The seed
  does not mutate the document or push undo.
- The table is parsed from `fixtures/mooffice-demo.pptx` through
  `MoShapeKind::Table` / `MoTable`; the renderer consumes no PPTX, table XML,
  or chart types. Shape `#9` has frame
  `x=3200000, y=4389120, cx=5400000, cy=1650000` EMU, grid widths
  `1600000/1900000/1900000`, row heights `550000` EMU, and one
  `grid_span=2` merged origin with a covered cell.
- Pixel checks on the exact PNG find 32,315 exact header-fill `#DBEAF7`
  pixels at x 835..1440, y 938..996; grid boundaries at x
  833, 1012/1013, 1228/1229, 1443/1444 and y 935, 996, 1059, 1121; selection
  accent `#0D7AC7` spanning x 832..1443, y 935..1123. The right table edge
  (x=1443) stays inside the slide page edge (x=1504), so all three columns are
  visible.
- The merged origin text occupies x 1022..1128, y 1010..1030 (850 teal-ish
  pixels). The covered subcell x 1228..1443 contains zero such pixels, proving
  the merged text is painted once rather than duplicated.
- Full-image OCR (`chi_sim+eng`, psm 6) finds the three animation rows
  `step 1 · #2 · Fade · On Click · 600ms`,
  `step 2 · #9 · FlyIn Right · After Previous · 800ms`, and
  `step 3 · #3 · Wipe Up · After Previous · 500ms`, plus `2/3` and `100%` in
  the status line. CJK OCR remains noisy, so the seeded model state and the
  DTO/app tests pin exact labels and values.

The exact successful offscreen command was:

```sh
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
MOUI_SKIA_STUB_MODE=build LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
  moui agent screenshot --project "$PWD" --app tools/screenshot_moslide_m4 \
    --out docs/images/moslide-m4.png --width 1080 --height 720 --json
```

The command returned `ok: true`, `renderer: skia`, `width: 2160`,
`height: 1440`, and `diagnostics: []`. The raw JSON is stored in
`docs/evidence/moslide-m4-screenshot-skia.json`; geometry, OCR, hash, and pixel
checks are in `docs/evidence/moslide-m4-screenshot-checks.txt`. This is a real
offscreen Skia render, not a mocked image. CI does not run this command because
the GitHub runner does not install the full Skia/Vulkan link toolchain.
