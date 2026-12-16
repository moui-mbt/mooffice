# MoOffice UI/UX Overhaul Evidence

Baseline: `origin/main@316664a1` (MoSheet M5 PR #17 squash merge).
Branch: `wzzc-dev/mooffice-ui-overhaul`.
MoUI: `0.10.7`, pinned by the workspace; no newer API is assumed.

This change is UI-only. Model/Msg/update, DTOs, engines, parsing/saving,
renderer coordinates and hit testing are unchanged except for the existing
local `ui_details_open` / `ToggleUiDetails` state used by the “更多工具”
collapse. Every new button is bound to an existing `Msg`.

## Design system

Central tokens and helpers live in `app/ui_theme.mbt`:

- Background `#F4F6F9`, surface `#FFFFFF`, alternate surface `#F8FAFC`,
  accent `#0D7AC7`, text `#1F2937`, muted text `#64748B`, border `#E5EAF0`.
- Soft success/warning/error text and background pairs; selection uses a
  light accent tint plus accent border.
- Shared toolbar/format/status heights (44/44/28 DIP), 4/8/12/16/20/24
  spacing, 32 DIP controls, 1 DIP borders and 6 DIP corner radii.
- Shared `action_button`, `format_button`, grouped labels, dividers, panel
  headers, empty notes and save-status helpers.

The three workspaces use the same title bar, save-status pill, status bar,
control heights and disabled/selected conventions. MoUI 0.10.7’s real
segmented control, wrap, scroll view, picker and text field APIs are used;
no fake menu/popover/file-dialog APIs were added.

## Screenshots

All captures are real offscreen Skia renders through
`tools/screenshot_ui_overhaul/`, using only public `Msg`/`update` state
transitions. The tool records MoUI’s JSON envelope under
`docs/evidence/ui-overhaul/`; every capture reports `"ok": true`,
`renderer: "skia"` and zero diagnostics. Physical pixels are 2× logical
(`--scale 2.0`).

| Capture | Artifact | PNG | MoUI JSON | SHA-256 |
| --- | --- | --- | --- | --- |
| `ui-moslide-1440x900` | 2880×1800 | `docs/images/ui-moslide-1440x900.png` | `docs/evidence/ui-overhaul/ui-moslide-1440x900.json` | `70b525fc60a181dfbdad26de8c400cfa4c91ef6ccdfa553ad9561f94f7015ec1` |
| `ui-moslide-details-1440x900` | 2880×1800 | `docs/images/ui-moslide-details-1440x900.png` | `docs/evidence/ui-overhaul/ui-moslide-details-1440x900.json` | `da9838eb5297b69fe3497da8d7f950b3b3cfc480070ccc1d66b782317739f6b9` |
| `ui-moslide-inspector-1440x900` | 2880×1800 | `docs/images/ui-moslide-inspector-1440x900.png` | `docs/evidence/ui-overhaul/ui-moslide-inspector-1440x900.json` | `f3e6f6dc374504f476454d083d8627a6c33efc7c8d49338bc9361bacc6ee051a` |
| `ui-moslide-1280x800` | 2560×1600 | `docs/images/ui-moslide-1280x800.png` | `docs/evidence/ui-overhaul/ui-moslide-1280x800.json` | `edb66b701c78ac3eac5d8d7bdf8f51f9cbee0370512ed86647624430811e1cb8` |
| `ui-moslide-details-1280x800` | 2560×1600 | `docs/images/ui-moslide-details-1280x800.png` | `docs/evidence/ui-overhaul/ui-moslide-details-1280x800.json` | `b09d9db15ce16f86e63885ece5bbd89be84fafdc457026e5ebbcdeb8b581a20f` |
| `ui-moslide-inspector-1280x800` | 2560×1600 | `docs/images/ui-moslide-inspector-1280x800.png` | `docs/evidence/ui-overhaul/ui-moslide-inspector-1280x800.json` | `a4a78b4e493eebec101094fe889b1c4cc962686441944e51800d19f1d624f9d6` |
| `ui-moslide-720x480` | 1440×960 | `docs/images/ui-moslide-720x480.png` | `docs/evidence/ui-overhaul/ui-moslide-720x480.json` | `a79bffaa8bf26eac1083401425d5e113868d1d88c91da8c6c768cab8a643dab5` |
| `ui-mosheet-1440x900` | 2880×1800 | `docs/images/ui-mosheet-1440x900.png` | `docs/evidence/ui-overhaul/ui-mosheet-1440x900.json` | `eb17c26918a4a9f87958084966bd22f0be6c3c6ef5f83f29b87b3e4e216385c4` |
| `ui-mosheet-advanced-1440x900` | 2880×1800 | `docs/images/ui-mosheet-advanced-1440x900.png` | `docs/evidence/ui-overhaul/ui-mosheet-advanced-1440x900.json` | `dffec0721f546468e8fc8979cc4666dd06efbbdcbb86a2d03a54a49267ea6fb8` |
| `ui-mosheet-m5-1440x900` | 2880×1800 | `docs/images/ui-mosheet-m5-1440x900.png` | `docs/evidence/ui-overhaul/ui-mosheet-m5-1440x900.json` | `0a70ef58dcaf8b9abbbbd5f52b11ff955bd0f143ffe94f200880a5b19d856816` |
| `ui-mosheet-1280x800` | 2560×1600 | `docs/images/ui-mosheet-1280x800.png` | `docs/evidence/ui-overhaul/ui-mosheet-1280x800.json` | `3ddb7440146bdbac687b5dd71fe688b645db9928ecbbf567455c7f1df4755ff1` |
| `ui-mosheet-advanced-1280x800` | 2560×1600 | `docs/images/ui-mosheet-advanced-1280x800.png` | `docs/evidence/ui-overhaul/ui-mosheet-advanced-1280x800.json` | `47bcb74f8b59f52c002f9f12122581f3e9050c50a73cb1200e0b54958fa58dd6` |
| `ui-mosheet-m5-1280x800` | 2560×1600 | `docs/images/ui-mosheet-m5-1280x800.png` | `docs/evidence/ui-overhaul/ui-mosheet-m5-1280x800.json` | `765e00a64a6c79484727e5dd09734e446a37c8018343cbd9359ac5951be486e1` |
| `ui-mosheet-advanced-720x480` | 1440×960 | `docs/images/ui-mosheet-advanced-720x480.png` | `docs/evidence/ui-overhaul/ui-mosheet-advanced-720x480.json` | `9f302b6fcb29cfcdffd4983e1cb1b3dd2a6a49ea2c9c0a7c83566ac102c952a5` |
| `ui-mosheet-m5-720x480` | 1440×960 | `docs/images/ui-mosheet-m5-720x480.png` | `docs/evidence/ui-overhaul/ui-mosheet-m5-720x480.json` | `87230a9f90cb7d880d6ba03510f34ebbe3f131cbd16e81e61c461dc557d6d36d` |
| `ui-mowrite-1440x900` | 2880×1800 | `docs/images/ui-mowrite-1440x900.png` | `docs/evidence/ui-overhaul/ui-mowrite-1440x900.json` | `dafb63694ee67fda3ca6a2db826d16bc1ca60cb3550953c5480ad5d9a7e02ae9` |
| `ui-mowrite-details-1440x900` | 2880×1800 | `docs/images/ui-mowrite-details-1440x900.png` | `docs/evidence/ui-overhaul/ui-mowrite-details-1440x900.json` | `57d8e06860d56c6f0ab01fa2d1c20dce06d04f69012358b1fcfe1f93dbd1f997` |
| `ui-mowrite-tables-1440x900` | 2880×1800 | `docs/images/ui-mowrite-tables-1440x900.png` | `docs/evidence/ui-overhaul/ui-mowrite-tables-1440x900.json` | `d508e454bf6a5841fd4354095062340b9f2830c6e34626de9c8539c58ef33b58` |
| `ui-mowrite-page-1440x900` | 2880×1800 | `docs/images/ui-mowrite-page-1440x900.png` | `docs/evidence/ui-overhaul/ui-mowrite-page-1440x900.json` | `fd8c4a78174114b2c267427877541e72ac7b1688d52d37b342839306c7e3963f` |
| `ui-mowrite-header-footer-1440x900` | 2880×1800 | `docs/images/ui-mowrite-header-footer-1440x900.png` | `docs/evidence/ui-overhaul/ui-mowrite-header-footer-1440x900.json` | `98968cf84557ef5558927b2a0e74a4bd8c035792819f9b81f8415b05450bb5aa` |
| `ui-mowrite-1280x800` | 2560×1600 | `docs/images/ui-mowrite-1280x800.png` | `docs/evidence/ui-overhaul/ui-mowrite-1280x800.json` | `f20576fba717ce726b5a5d1fc56aa6d00a9614095020fb2fde5bc86b6e0cdc0c` |
| `ui-mowrite-details-1280x800` | 2560×1600 | `docs/images/ui-mowrite-details-1280x800.png` | `docs/evidence/ui-overhaul/ui-mowrite-details-1280x800.json` | `b1bacad9c4724fe6e543668b0d53e5e465422bf79ebb35adff744cf8c3cfa417` |
| `ui-mowrite-tables-1280x800` | 2560×1600 | `docs/images/ui-mowrite-tables-1280x800.png` | `docs/evidence/ui-overhaul/ui-mowrite-tables-1280x800.json` | `701a5a111474dd9b277e12d710a68cc7a8fbd64a774a24a5adeb741aafe259f2` |
| `ui-mowrite-page-1280x800` | 2560×1600 | `docs/images/ui-mowrite-page-1280x800.png` | `docs/evidence/ui-overhaul/ui-mowrite-page-1280x800.json` | `c97d89ef2a7f58713edca17e0180c23d98fe2d2dd7a16fe5335554dcd23fbd33` |
| `ui-mowrite-header-footer-1280x800` | 2560×1600 | `docs/images/ui-mowrite-header-footer-1280x800.png` | `docs/evidence/ui-overhaul/ui-mowrite-header-footer-1280x800.json` | `ddcc6d90b4f713764ce1a5164f71257002341528455a5173b89d7a8c8b59bac9` |
| `ui-mowrite-720x480` | 1440×960 | `docs/images/ui-mowrite-720x480.png` | `docs/evidence/ui-overhaul/ui-mowrite-720x480.json` | `2ae98ea3de675bd86b90dd823f2cd9f3f6f3a34758124ecf69f5c417c0481484` |
| `ui-mowrite-tables-720x480` | 1440×960 | `docs/images/ui-mowrite-tables-720x480.png` | `docs/evidence/ui-overhaul/ui-mowrite-tables-720x480.json` | `a4d17fe64d42cfe7724ca61c4e07bb97db99196a05237b64e5b7ef0a047a25d5` |

Representative capture command (the exact Skia include/lib/stub environment
points to the pinned 0.10.7 cache; `MOUI_SKIA_DISABLE_PREBUILD_SKIA` is unset
for rendering):

```sh
export MOOFFICE_UI_SHOT=slide      # replaced by the desired screenshot mode
moui agent screenshot --project "$PWD" --app tools/screenshot_ui_overhaul \
  --out "$PWD/docs/images/ui-moslide-1440x900.png" \
  --width 1440 --height 900 --scale 2.0 --json
```

The committed JSON files are the direct MoUI envelopes. Tesseract (English)
and ImageMagick spot checks confirm non-blank renders, 2× dimensions and
visible `MoOffice` / workspace labels; examples:

```text
ui-moslide-1440x900.png  2880x1800  mean=0.955829 std=0.138833
ui-mosheet-m5-1440x900.png 2880x1800 mean=0.950012 std=0.149977
ui-mowrite-tables-1440x900.png 2880x1800 mean=0.934879 std=0.138858
```

## Responsive / semantics audit

Each screenshot mode was rendered with `moui agent inspect --only semantics`
at four viewport sizes. The helper counts nodes that escape the viewport
unless they are descendants of a real MoUI `ScrollView` (scrollable content
is intentionally allowed to extend inside its viewport). Diagnostics are the
top-level MoUI diagnostics array.

| Viewport | Modes audited | Non-scroll edges | Diagnostics |
| --- | --- | --- | --- |
| 1920×1080 | slide, slide-details, slide-inspector, sheet, sheet-advanced, sheet-m5, write, write-details, write-tables, write-page, write-header-footer | 0 | 0 |
| 1440×900 | same 11 modes | 0 | 0 |
| 1280×800 | same 11 modes | 0 | 0 |
| 720×480 | same 11 modes | 0 | 0 |

At 720×480 MoSheet’s advanced rows (details bars, conditional-format/freeze
panel and M5 find/sort/filter panel) are placed in a dedicated vertical
`ScrollView` with a 122 DIP budget; the grid keeps a 150 DIP minimum and the
status bar remains inside the viewport. At 720 the status-bar M5 summary
uses `查2 排✓ 筛✓` instead of a long sentence, so selection/save/zoom remain
scannable. No document coordinates, zoom or hit-testing code changed.

## MoSheet M5 preservation

M5 is already on `main@316664a1`; the UI branch was rebased onto it before PR.
Find/replace, rectangle sort and header filter entries remain in the
“查找视图” bar, with their panels below and their state summaries in the
status bar. The M5 picker state is untouched; filter remains a session-view
feature (not persisted), matching the merged M5 contract. All M5 buttons use
the existing `Sheet*` messages and none of its workflow was reimplemented in
the UI.

## Commands and results

```sh
export MOUI_SKIA_DISABLE_PREBUILD_SKIA=1
moon check --deny-warn                                  # exit 0
moon check --target wasm-gc --deny-warn                 # exit 0
moon fmt --check                                        # exit 0
moon test -p moui-mbt/mooffice_pptx -p moui-mbt/mooffice_pdf_export \
  -p moui-mbt/mooffice_xlsx -p moui-mbt/mooffice_docx \
  -p moui-mbt/mooffice/editors/moslide -p moui-mbt/mooffice/editors/mosheet \
  -p moui-mbt/mooffice/editors/mowrite -p moui-mbt/mooffice/app \
  --target native                                       # 305/305 passed
```

The screenshot/inspect runs used the pinned local Skia build, not a native
window launch; the evidence above does not claim native-window screenshots.

## Known limitations / visible downgrades

- This v1 evidence predates the FileServices integration. The UI exposes
  “加载示例” (not a fake file picker) and keeps save on the real `Save`
  message; current desktop builds additionally provide native open/save-as
  through MoUI 0.10.7 `AppEnvironment` / `FileServices`.
- Low-frequency operations live under the real “更多工具” collapse, not a
  fabricated menu/popover. At 720×480 MoSheet’s advanced area scrolls within
  its budget instead of shrinking the grid below the usable minimum.
- Opening a MoUI picker in the offscreen screenshot tool can emit renderer
  scope diagnostics; evidence captures keep the filter picker closed and
  seed its state through public messages. This is an evidence-tool limitation,
  not an editor behavior change.
- Long M5/diagnostic strings are shortened in the compact status bar; the
  corresponding panels still show the complete state and error text.
- MoSheet filter remains a session view (M5 contract), so it is not written
  back as `autoFilter`/hidden rows.
- Screenshot artifacts are 2× offscreen Skia surfaces. No native-window
  capture or native fullscreen claim is made by this UI branch.

## Files touched

- `app/app.mbt`, `app/ui_theme.mbt`: shell, tokens, responsive layout,
  workspace panels and status bars; existing `Msg`/DTO/engine boundaries.
- `app/ui_theme_wbtest.mbt`: white-box tests for path-name display and
  character-safe truncation helpers.
- `app/sheet_m5.mbt`, `app/pkg.generated.mbti`: already part of the branch’s
  shared-shell/M5 UI integration; M5 behavior is not reimplemented.
- `README.md`, `docs/evidence/ui-overhaul.md`, `docs/evidence/ui-overhaul/*`.
- `docs/images/ui-*.png`, `tools/screenshot_ui_overhaul/`.
