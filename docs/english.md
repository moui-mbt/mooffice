# MoOffice English Reference

This page keeps the long-form English notes that previously lived in the
README. The concise overview at the end of the README is the entry point;
this document preserves the per-milestone implementation and evidence
details for contributors who need them.

MoOffice is a developer-preview MoonBit office suite built on MoUI. MoSlide
M0-M5, MoSheet M0-M5, and MoWrite M0-M5 are merged on `main`; MoWrite M5 is
PR #19 at `f56c5342`, UI v4 is PR #23 at `7abcd294`, native file-dialog
integration is PR #22 at `2261986e`, and the README screenshot refresh is
PR #24 at `9950d2b9`. The default startup remains MoSlide.

MoSlide M5 consumes only MoOffice slide/animation/transition/notes DTOs.
On Click, With Previous, and After Previous are grouped into real cues;
Fade/FlyIn/Wipe/Appear progress is painted from per-target delay/duration on
16 ms timer ticks, and Fade/Push/Wipe slide changes complete before new-page
entrance cues start. Entry commits pending text but restores the prior
undo/redo snapshot, so it adds no undo record; exit restores the original
slide/shape selection with unchanged bytes, dirty, and history. Presentation
state never enters PDF, dirty, undo, or OOXML. Space/arrow/PageDown advance,
reverse keys back through steps and prior pages, Home/End and Shift+Home/End
jump first/last and first/last-step, B blacks out, N shows real `MoNotes` or
“本页无备注”, F toggles native fullscreen when available, and Esc exits.
Rapid input deterministically finishes the old transition/cue before starting
the next, so no two slides remain after a transition. Known limits are basic
entrance/transition effects only (no path/audio/video/trigger/exit-emphasis/
SmartArt or PowerPoint easing), speed-mapped durations, instant fallback plus
a diagnostic for unsupported effects, and windowed presentation when native
fullscreen is absent.

`engines/pptx` remains the only package importing `@pptx`, `@chart`, `@notes`,
or `pagelayout`; `MoChart` carries kind/title/categories/series/frame/
diagnostic, `MoTransition` carries kind/direction/speed/auto-advance, and
`MoNotes` carries plain-text paragraphs. The chart renderer, canvas, thumbnails
and screenshot consume `MoChart` only. Chart parts are resolved from each
slide's chart `GraphicFrameContent(rid)` relationship; inline literals and
`strRef`/`numRef` caches are extracted, and unsupported/corrupt charts keep
their frame with a readable diagnostic instead of crashing the deck. The
fixture has five slides including bar (2x2), line (3x1), pie (4x1) charts,
a Fade/Medium/5000 ms transition, and two notes paragraphs. Chart-data edits
rebuild the chart shape at the same frame/z-order (only one visible chart,
old part removed when unreferenced), but explicitly reset PowerPoint chart
styles. PDF export keeps the non-chart deck working and returns a precise
`Unsupported` graphic-frame error for chart/table decks without writing a
partial PDF. Animation XML is typed and editable since M4, and M5 plays the
typed timeline in presentation mode.

MoWrite M5 keeps `engines/docx` as the only package importing
docx2html/pagelayout/OOXML and adds MoOffice-owned `MoWriteFindScope`,
`MoWriteFindOptions`, `MoWriteFindHit`, `MoWriteFindSummary`, and
`MoWriteTextStats` DTOs. Find is read-only over body paragraphs and table
cells by default, follows the annotated document order (paragraph, run, then
table row/column), starts after the current selection, wraps at the end, and
supports explicit table exclusion, case matching, ASCII whole-word
boundaries, and documented CJK substring behavior. Hits carry stable
paragraph/cell addresses, run ranges, Unicode-scalar offsets, page indexes,
replaceability, and diagnostics; cross-page page indexes come from the
actual rendered `MoDocTextItem` run with paragraph-first-page fallback.
Next/previous synchronizes page, selection, scroll offset, and a real
run-level highlight without dirtying the document or adding history.

Replacement splices only the affected run text. A cross-run hit keeps the
first affected run's formatting and clears the remaining covered run text
while retaining their containers, and the UI says so explicitly. Current/all
replacements each push one 50-step-bounded undo snapshot; the app accepts a
new `MoDoc` only after every splice succeeds, so a failure cannot expose a
half-edited document. Stats cover body and table-cell text, exclude
header/footer and invisible XML fields, count Unicode scalars, CJK Han
characters in the documented ranges, and ASCII word runs plus one unit per
Han character. The checked-in three-page `fixtures/mooffice-mowrite-m5.docx`
fixes stats at 445 characters, 220 Han, 245 words, 25 paragraphs, one table,
and three pages while retaining real furniture, page setup, explicit breaks,
and a 4x4 table. The four offscreen Skia captures reproduce
`renderer=skia` with capture `diagnostics=[]`; `moui agent inspect` separately
reports a Skia text-layout warning for the stats/narrow states, documented
in the checks file. Known limits are no regex/cross-document search,
header/footer/formula/text-box body search, comments/revisions/collaboration,
run-granularity highlighting, first-run-only
formatting for cross-run replacement, and native-only DOCX replacement/save
under wasm-gc (read-only search/stats keep the same DTO shape).

MoSheet M5 keeps `engines/xlsx` as the only package importing `@mbtexcel` and
adds `MoFindOptions`/`MoFindResult`/`MoReplaceSummary`/`MoSortSpec`/
`MoFilterValue`/`MoFilterState` as MoOffice-owned DTOs. Find searches display
text by default and raw formula text only with `include_formulas`, starting
at the active cell in row-major order with wrap; next/previous, case,
whole-cell, selection/current-sheet scope, and clear display/formula
diagnostics are covered. Replace preserves number type when the replacement
is numeric, otherwise writes text, and keeps the target style id, number
format, validation, and comment. Formula cells are skipped unless formula
search is enabled and the replacement is legal `=` formula text; a
display-only formula hit is explicitly non-replaceable. Replace current/all
use one bounded snapshot each and recalculate through the real M2 engine.

Sort accepts a rectangular pure-value range with an optional fixed header.
It moves typed values, style ids, number formats, and blanks; ascending order
is numbers -> text -> booleans -> blanks, descending reverses it, and ties
use the original row index so equal keys stay stable. Formula, merge,
validation, and comment overlaps are rejected before mutation; single-row/
single-column, out-of-bounds, and out-of-range key errors are readable. A
successful sort is one 50-step-bounded undo snapshot and survives save/
reopen. Filtering is a view state: unique display values/counts cover text,
number, boolean, and blank; applying hides nonmatching data rows while
keeping the header, clearing restores all rows, and hidden rows are not
selectable/editable. Find on a hidden row clears the filter and jumps to the
visible hit; sheet/document switches clear the view. Filter never enters the
document, dirty, undo, XLSX `autoFilter`, or hidden-row properties.

The checked-in `fixtures/mooffice-sheet-m5.xlsx` has six sheets, activates
`M5 查找排序筛选`, and keeps the M3/M4 evidence beside the M5 `A1:D5` CJK
table, `F1:H6` find area, and `H6=UPPER(F2)` formula. The real 2160x1440
Skia capture has `renderer=skia`, `diagnostics=[]`, SHA-256
`2172b4b2840531668122496ac4595780ff0da42e865a04c540f2554c15305f14`, and
shows the F6 find highlight, sorted table, active filter with three hidden
rows, filter picker, CJK grid, and status line. The eight-package native gate
passed 324/324 tests at M5 delivery and now passes 339/339; `moon check --deny-warn` for native/wasm-gc and
`moon fmt --check` pass. Known limits are view-only filters (not persisted),
pure-value rectangle sort only (no formula-reference translation or
structural sort), formula replacement only for legal formula text, no
per-cell progress UI for replace-all, and native-only XLSX I/O under
wasm-gc.

MoSheet M4 keeps `engines/xlsx` as the only package importing `@mbtexcel` and
exposes `MoMergedRange`, `MoDataValidation`, and `MoCellComment` beside the
existing cell/chart/CF/freeze DTOs. Merge ranges come from real
`get_merge_cells` plus `get_merge_cells_info` origin values; the engine
rejects single-cell, overlapping/nested, and non-empty-covered requests before
calling `merge_cells`, and `unmerge_range` requires the full existing
rectangle so partial selection cannot silently unmerge. The DTO-only grid
paints the origin fill/text once across a frozen-aware merged rectangle,
centers it, skips covered text/markers/internal grid lines, and normalizes a
click inside the merge to the whole range. Merging does not move chart
anchors or alter conditional formats/freeze panes; comments in covered cells
survive merge/unmerge and save/reopen. Data validation reads
`get_data_validations` into List/Unsupported DTOs: only inline comma/quoted
lists become enforceable `List` rules, while range/named and non-list rules
keep their source and diagnostic. `add_data_validation_list` is followed by a
readback verification, clear operations target the selected overlap while
preserving other ranges and unsupported rules, and cell commits validate the
fresh display value against items/allow_blank while keeping an invalid draft
and the original cell. Classic comments carry cell/author/text/optional
width/height, use merge origin, render a red corner marker and inspector, and
add/replace/delete with one 50-step snapshot each. The checked-in
`fixtures/mooffice-sheet-m4.xlsx` has a 3-column CJK merged title, two inline
list rules plus one unsupported range rule, two real comments, and retained
M3 chart/CF/freeze state; the 2160x1440 Skia capture has
`renderer=skia`, `diagnostics=[]`, and SHA-256
`468df26beb3d307715786f68d5b433755b29fc12d3051c3f676adf0741612ea7`.
Known limits are non-overlapping rectangular merge only, no nested/cross-sheet
merge, inline-list validation only (the dependency reads `show_drop_down`
back as false), and classic plain-text comments only, with no
replies/threads/rich text/images/author management. MoSlide M0-M5, MoSheet
M0-M5, and MoWrite M0-M5 remain regression-covered.

MoSheet M3 keeps `engines/xlsx` as the only package importing `@mbtexcel`,
`@mbtexcel/inspect`, or upstream `@xlsx` types. `Worksheet::charts()` provides
each chart's anchor/XML/drawing frame; `chart_kinds`/`chart_series`/
`chart_title` identify Col/Bar/Line/Pie and the `c:f` categories/values
ranges, which the engine resolves within the same workbook and reads
cell-by-cell. Text/numeric categories and numeric values (missing points stay
`present=false`) become `MoSheetChart`; unsupported charts and corrupt XML
keep their frame with a readable diagnostic. Selection-based insertion uses
`add_chart_with_options` to produce real chart parts and embedded workbooks,
and deletion uses `delete_chart` without touching cell data.
`MoConditionalFormat` resolves dataBar/colorScale/iconSet/basic-cellIs rules
and dxf fill/font into MoOffice DTOs; `MoFreezePanes` keeps frozen rows/cols,
top-left cell and selection. The DTO-only renderer draws charts above cells
but below headers, uses freeze-aware coordinates for scroll/hit/edit, and
paints conditional fills before cell text. Apply/clear and freeze changes are
50-step undoable and save/reopen-stable; same-range CF rules append in
upstream order while other ranges are preserved. Known limits are
Col/Bar/Line/Pie only, no chart style/data-label/trendline fidelity or chart
drag/resize, the basic conditional-format subset, unsupported split panes,
native-only XLSX I/O under wasm-gc, and no print or PDF export.

`engines/docx` remains the only package importing docx2html/pagelayout and
exposes MoOffice-owned DOCX DTOs. M3 adds `MoHeaderFooter` (kind Default/
First/Even variants, per-paragraph plain text, `present`, diagnostic),
`MoPageSetup` (paper/orientation/page size/margins/header-footer distance/
multi-section state), and `MoPageBreak` (paragraph anchor/index, ordinal,
explicit kind). `header_footer_dtos` maps the final section's header/footer
refs to real `word/headerN.xml` / `word/footerN.xml` parts and keeps
`present=false` distinct from a present empty story. `render_docx` furniture
items stay in the per-page DTO and are drawn with the body; corrupt story
parts are sanitized only for the render copy so the body still opens with
`furniture_degraded=true` and a readable diagnostic.

Header/footer edits splice only the target story paragraph's `w:t` nodes:
the first text node receives the new text, later nodes are cleared, paragraph
count and first-run formatting are preserved, and media/tables/relationships/
unknown parts are untouched. `insert_page_break_after` inserts a real
`<w:r><w:br w:type="page"/></w:r>`; `delete_page_break(paragraph, ordinal)`
removes the matching explicit break. The reader ignores
`w:lastRenderedPageBreak`, so automatic pagination never becomes a deletable
DTO. `set_page_setup` patches only the final body `w:sectPr` `w:pgSz`/
`w:pgMar`; multi-section documents report `multi_section=true`, disable the
UI, and preserve every original `w:sectPr`.

`MoDoc::export_pdf` serializes the current in-memory DOCX (including unsaved
edits), runs `pagelayout.docx.render_docx` and `pagelayout.pdf.render_pdf`, and
returns PDF bytes/pages/font substitutions. M3 evidence exports the checked-in
fixture after load/save/reopen: `pdfinfo` reports 3 pages, A4
595.3x841.9 pts and 214793 bytes; `pdftotext` shows the first/even/default
header+footer variants on pages 1/2/3; `pdfimages` lists a real 240x135 PNG
and JPEG on page 3; `pdftoppm` pixel checks confirm furniture, table and image
ink. A second export after `set_page_setup(Letter, Landscape)` is 792x612 pts
with the same per-page furniture. The wasm-gc stub keeps the same M3 DTO/API
shape but reports "PDF 导出仅 native" instead of faking success.

MoWrite M4 keeps `engines/docx` as the only package importing
docx2html/pagelayout/@xml/@splice and parses each target `w:tbl` fragment into
MoOffice-owned `MoDocTable`/`MoDocTableRow`/`MoDocTableCell` DTOs. Tables
carry a stable `tbl[n]` id/address, rows/columns, grid widths, row heights/
rules/header flags, merge counts, diagnostics and editability; cells carry
row/column, grid/row span, vMerge state, covered/origin, page rectangle,
paragraph/run addresses, shading, four-sided borders, horizontal/vertical
alignment and an editable address. Covered cells reuse the origin rectangle
and are neither painted nor hit as separate cells; row/grid inconsistencies,
nested tables and non-rectangular merges keep a renderable table with a
readable Chinese diagnostic and disable structural edits.

Every M4 command rewrites only the selected table XML span through a
source-pinned `SplicePlan`: `insert_table_row`/`delete_table_row`,
`insert_table_column`/`delete_table_column`, `set_table_column_width`,
`set_table_row_height`, `merge_table_cells`, `split_table_cell`,
`set_table_cell_shading`, `set_table_cell_borders`,
`set_table_cell_horizontal_alignment` and
`set_table_cell_vertical_alignment`. Row/column edits update `w:tblGrid`,
grid spans, vMerge continuations and `w:tcW`; inserting through a vertical
merge extends rowSpan, deleting a merge-origin row promotes the next row, and
deleting a column shrinks spans without a dangling grid. Width edits update
the grid and every related `w:tcW`/`w:tblW` plus fixed layout; height edits
write `w:trHeight` with Auto/AtLeast. `pagelayout@0.8.5` ignores
`hRule=exact`, so exact height is explicitly `Unsupported` and the UI
disables it rather than claiming success.

Merge accepts only a rectangle and requires an origin at its left-top.
`KeepOrigin` keeps only the origin text; `AppendText` explicitly appends every
non-empty covered cell paragraph to the origin and the chosen policy is shown
before save. Split restores a 1x1 grid, keeps origin text in the left-top cell,
clears continuation cells and merge marks. Covered-cell run writes are
rejected. Shading writes solid `w:shd` and can be cleared; four-sided borders
write single-line `w:tcBorders` and can be cleared per side; horizontal
alignment writes `w:jc` and vertical alignment writes `w:vAlign`. Each edit is
read back immediately and compared, otherwise the command raises `EditFailed`.
Each command is one 50-step-bounded undo snapshot; pending CJK run edits are
committed before cell/table/page switches, structural/format commands, undo/
redo and save.

The checked-in `fixtures/mooffice-mowrite-m4.docx` is a real 4x4 CJK table
with an existing 2-column header merge, a 2-row vertical merge, 122/108/122/
108 pt grid widths, a 30 pt header row, shading, four-sided borders and
horizontal/vertical alignment, plus retained M2 PNG/JPEG media, six
first/even/default header/footer stories, two explicit page breaks and A4
portrait setup over at least three pages. Preservation tests inject an
unknown `customXml` part, perform column/row/width/height/merge/format edits,
save and reopen twice, and assert every non-`document.xml` ZIP part is
byte-identical, the unknown part and both images survive, all six stories,
both page breaks and A4 setup remain, and the 4x4 structure/dimensions/
formats/text are stable. Native PDF evidence exports after append-merge, green
shading, 128 pt width and 48 pt atLeast height: `pdfinfo` reports 3 A4
595.3x841.9 pts pages and 219579 bytes; `pdftotext` includes 项目 A /
负责人：张伟; `pdfimages` lists real 240x135 PNG/JPEG; `pdftoppm` page 3
contains the updated borders, merged-cell shading and grid geometry. The
2160x1440 Skia capture has `renderer=skia`, `diagnostics=[]`, and SHA-256
`ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`; it shows
the real table, selected merged origin `tbl[1]/tr[3]/tc[3]`, both inspectors
and the M4 status line. Known limits are no nested-table structural editing,
non-rectangular or cross-table merges, complex/theme/diagonal borders,
in-cell charts/formulas/form fields, image insertion/replacement/crop,
footnotes/endnotes, columns, multi-section editing, rich header/footer fields,
or exact row-height layout; unsupported content keeps its XML and a
readable disabled diagnostic. DOCX I/O and PDF remain native-only under
wasm-gc, with a same-shaped DTO stub.

MoWrite M2 remains regression-covered: real table DTOs and pagelayout
geometry, table-cell selection and run-level text/format editing with splice
save/reopen, real embedded PNG/JPEG rendering with byte-for-byte media and
relationship preservation, and native-only full-document PDF export.

The eight-package native headless gate now passes 339/339 tests; native and
wasm-gc `moon check --deny-warn` and `moon fmt --check` pass. The real
2160x1440 MoSheet M3 offscreen Skia capture has `renderer=skia`,
`diagnostics=[]`, and SHA-256
`5f6cee1217b9f20a2a62c5e2127f9e5206b088fae1f39ef7103be19ab777ffef`.
The real 2160x1440 MoSheet M4 capture also has `renderer=skia`,
`diagnostics=[]`, and SHA-256
`468df26beb3d307715786f68d5b433755b29fc12d3051c3f676adf0741612ea7`;
it shows the CJK merged title, A4:B4 selection, validation/comment panels and
markers, and the M4 status line.
The real 2160x1440 MoWrite M3 offscreen Skia capture has `renderer=skia`,
`diagnostics=[]`, and SHA-256
`bfc8e54cab03671d146cc01f4691c5bf8d33df95b144165b637a4d333fd2e55c`;
it shows page 2's even header/footer, the explicit-break rail, the page-setup
panel and the status bar. Evidence is in
`docs/evidence/mowrite-m3-screenshot-skia.json` and
`docs/evidence/mowrite-m3-screenshot-checks.txt`. The real 2160x1440 MoWrite
M4 offscreen Skia capture also has `renderer=skia`, `diagnostics=[]`, and
SHA-256 `ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`;
it shows the real 4x4 table, merged origin `tbl[1]/tr[3]/tc[3]`, structure/
format inspectors and status bar. Evidence is in
`docs/evidence/mowrite-m4.json`,
`docs/evidence/mowrite-m4-screenshot-skia.json` and
`docs/evidence/mowrite-m4-screenshot-checks.txt`. Known limits are MoWrite M3
plain-text default header/footer editing only (first/even variants are
read/render parity), no footnotes/endnotes, columns, multi-section editing,
rich header/footer/fields or creating missing stories, `w:sectPr` page/
margin-only writeback, explicit `w:br type=page` detection only, and
native-only DOCX/PDF under wasm-gc; MoSheet
chart types limited to Col/Bar/Line/Pie, no chart style/data-label/trendline
fidelity or drag/resize, the basic conditional-format subset, unsupported
split panes, and no native XLSX I/O under wasm-gc, print or PDF; MoSheet M4
limits are rectangular non-overlapping merge only, no
nested/cross-sheet merge, inline-list validation only (with upstream
`show_drop_down=false` readback), and classic plain-text comments only with no
replies/threads/rich text/images/author management; MoSheet M5 limits are
view-only non-persisted filtering, pure-value rectangle sorting only (no
formula-reference translation or structural sort), formula replacement only
for legal formula text, and no per-cell progress UI for replace-all; MoSlide M3 limits remain
bar/line/pie, chart rebuild style reset,
graphic-frame PDF unsupported; M4 added typed, editable entrance animations
and M5 plays them in presentation; MoWrite M2
limits remain run-level text formatting, read-only images, PNG/JPEG only, and
no full DOCX/PDF fidelity; MoWrite M4 limits are no nested-table structural
editing, non-rectangular/cross-table merge, complex/theme/diagonal borders,
in-cell charts/formulas/form fields, image insertion/replacement/crop,
footnotes/endnotes, columns, multi-section editing, rich header/footer fields,
or exact row-height layout. MoSlide M0-M5, MoSheet M0-M5, and MoWrite M0-M5
remain regression-covered by the same native gate, which now has 339 tests.
