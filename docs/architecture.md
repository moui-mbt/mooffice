# MoOffice 架构（MoSlide M5 + MoSheet M5 + MoWrite M5）

MoOffice 的长期目标是单一 MoUI 壳承载多种文档类型，而不是为每个格式复制一套应用。
MoSlide M0-M5、MoSheet M0-M5 与 MoWrite M0-M4 已合并到 `main`：
MoSlide M5 由 PR #16 合并到
`6b48d54a00e8881ffbdfb0eaf8e84f392ea75893`，MoWrite M4 由 PR #15 合并到
`8c6da1de4171310c2a698e21734568daff221d99`，MoSheet M4 由 PR #14 合并到
`86bde2592346da9e69c868804798ba07fcdc1a55`，MoSlide M4 由 PR #13 合并到
`ea0d20113da4bfa6303729ff744cec73da9d7575`，MoWrite M3 由 PR #12 合并到
`bb9e0df85ed00df87f365a4d04c56859bd7c6385`；统一 UI/UX 外壳由 PR #18
合并到 `3420797e`。当前工作基线为 `main@3420797e`。当前分支
`wzzc-dev/mooffice-mowrite-m5` 在统一外壳上交付 **MoWrite M5**：
文档级查找替换、CJK/Unicode 统计、跨页命中导航、真实 DOCX round-trip、
50 步有界历史与 fixture/截图/测试。MoSlide M0-M5、MoSheet M0-M5 与
MoWrite M0-M4 行为保持不变，且不带参数启动仍默认加载 MoSlide。

## 分层

```text
app/                       共享 TEA model/update/view；只依赖 MoOffice DTO
editors/moslide/           幻灯片自绘 renderer、table DTO 绘制、presentation 状态机、命中测试、handle、缩略图
editors/mosheet/           虚拟表格 metrics/viewport、范围命中、grid paint、resize、M3 DTO overlay
editors/mowrite/           DOCX 页面 viewport、文本/表格 cell 命中、纸张/文字/表格/图片绘制
engines/pptx/              pptx/chart/notes 适配器；拥有 MoOffice DTO、table/timing、图表/媒体解析与编辑/保存
engines/pdf_export/        native-only PPTX→PDF seam，拥有 FontRegistry 接线
engines/pdf_export_stub/   wasm-gc 同形 PDF API，明确返回 native-only
engines/xlsx/              xlsx 适配器；唯一接触 moonbitlang/mbtexcel + inspect 的 native 包，拥有 M3/M4/M5 DTO
engines/xlsx_stub/         wasm-gc 同形 DTO 预览适配器，不执行 XLSX I/O
engines/docx/              docx2html/pagelayout 的唯一 native 边界；M5 查找/替换/统计、M4 表格 DTO、目标 splice 与 PDF
engines/docx_stub/         wasm-gc 同形 DTO 预览适配器，不执行 DOCX I/O
linux_skia/                平台入口：参数读取、文件注入、保存回调
macos_skia/                平台入口
windows_skia/              平台入口
web_wasm/                  wasm-gc 平台入口；只提供预览 DTO
fixtures/                  程序化生成的可复现 PPTX/XLSX/DOCX
tools/fixture/             PPTX fixture 生成器
tools/xlsx_fixture/        XLSX fixture 生成器
tools/docx_fixture/        DOCX fixture 生成器
tools/screenshot_m1/       MoSlide M1 截图状态
tools/screenshot_moslide_m2/ MoSlide M2 截图状态
tools/screenshot_moslide_m3/ MoSlide M3 图表/切换/备注截图状态
tools/screenshot_moslide_m4/ MoSlide M4 表格/动画/预览截图状态
tools/screenshot_moslide_m5/ MoSlide M5 演示/动画/备注截图状态
tools/screenshot_sheet_m0/ MoSheet M0 截图状态
tools/screenshot_sheet_m1/ MoSheet M1 截图状态
tools/screenshot_sheet_m2/ MoSheet M2 截图状态（公式/格式/工作表）
tools/screenshot_sheet_m3/ MoSheet M3 图表/条件格式/冻结截图状态
tools/screenshot_sheet_m4/ MoSheet M4 合并/验证/批注截图状态
tools/screenshot_mosheet_m5/ MoSheet M5 查找/排序/筛选截图状态
tools/screenshot_mowrite_m0/ MoWrite M0 截图状态
tools/screenshot_mowrite_m1/ MoWrite M1 截图状态
tools/screenshot_mowrite_m2/ MoWrite M2 表格/图片/cell 编辑/PDF 截图状态
tools/screenshot_mowrite_m3/ MoWrite M3 页眉页脚/分页符/页面设置截图状态
tools/screenshot_mowrite_m4/ MoWrite M4 真实表格结构/格式/合并截图状态
tools/screenshot_mowrite_m5/ MoWrite M5 查找/替换/CJK 统计/跨页导航截图状态
tools/mowrite_pdf_export/    MoWrite M2 native PDF 证据导出 CLI
tools/mowrite_m3_pdf_export/ MoWrite M3 native PDF/furniture 证据导出 CLI
tools/mowrite_m4_pdf_export/ MoWrite M4 表格结构/格式 PDF round-trip 证据 CLI
tools/pdf_export_demo/      native PDF 证据导出 CLI
core/                      （后续）session、共享命令总线、undo/autosave
```

依赖方向固定为：

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx + chart/notes + ooxml/opc
                    -> app -> engines/pdf_export -> pagelayout/pptx + pagelayout/pdf
                    -> editors/mosheet -> engines/xlsx  -> moonbitlang/mbtexcel
                    -> engines/xlsx -> moonbitlang/mbtexcel/inspect（chart XML 解析）
                    -> editors/mowrite -> engines/docx  -> docx2html/pagelayout + pagelayout/pdf
```

`@pptx` / `@presentation` / `@slide` / `@chart` / `@notes` 类型不会出现在
`app`、`editors` 或平台入口的 model/view 代码中。适配器公开
`PptxDocument`、`MoSlide`、`MoShape`、`MoFrame`、`MoParagraph`、`MoRun`、
`MoRunFormat`、`MoImage`、`MoChart`、`MoTable`、`MoTableCell`、
`MoAnimation`（含 delay_ms）、`MoTransition`、`MoNotes`、
`MoInsertKind` 等 MoOffice-owned DTO。`MoImage` 同时携带原始 media bytes、
MIME、OPC part 名、像素尺寸、矩形 crop 和可读诊断；`MoChart` 携带
kind/title/categories/series/frame/诊断，renderer 只消费这些字段，不重新打开
PPTX 或 chart XML。`MoTable` 携带 rows/cols、row_heights/col_widths（EMU）、
cell 文本/段数/grid_span/row_span/merge/covered、fill/border 与 `MoFrame`；
`MoAnimation` 携带 target shape id、effect、start、duration、paragraph 与
delay、step order。`editors/moslide/presentation.mbt` 另以
`MoPresentationCue` / `MoPresentationState` 表达 cue 分组、transition
进度、elapsed、step、black/notes/fullscreen 与 diagnostic；它们只是
paint/UI 状态，不是文档 DTO，也不进入 undo、dirty、保存或 PDF。
app/editors 只消费这些 DTO，不接触 table/timing XML。

`@pagelayout_pptx` / `@pagelayout_pdf` 类型只存在于 `engines/pdf_export`。
该包只接收当前内存 PPTX bytes，返回 `MoPdfResult`（PDF bytes、页数、字体替换
列表）；app 不接触 `pagelayout` 的 model、font 或 renderer 类型。

`@xlsx` / `@mbtexcel` 类型同样只存在于 `engines/xlsx`。MoSheet 公开
`MoWorkbook`、`MoSheet`、`MoCell`、`MoCellAddress`、`MoCellKind`、
`MoCellValue`、`MoCellStyle`、`MoStyleEdit`、`MoNumberFormat`、
`MoCalcError`、`MoUsedRange`、`MoRecalcInfo`、`MoXlsxError`，以及
`MoMergedRange`、`MoDataValidation`、`MoCellComment`，以及
`load` / `save` / `set_cell_value` / `set_range` / `clear_range` /
`set_style_range` / `set_number_format_range` / `recalculate_all` /
`recalculate_with_limit` / `add_sheet` / `rename_sheet` / `delete_sheet` /
`set_row_height` / `set_col_width` / `merge_range` / `unmerge_range` /
`apply_list_validation` / `clear_list_validations` /
`add_cell_comment` / `replace_cell_comment` / `delete_cell_comment` 等操作。
`MoCellValue`
显式区分空白、字符串、数值、布尔与公式；`MoCellStyle` 暴露 bold、italic、
font_size_pt、font_color_hex、fill_hex、align、font_family、has_border、
number_format、语义 `number_format_kind` 与原始 style_id。`MoCell` 分开保存
raw/formula、新鲜 `display`、格式化 `formatted_display`、XLSX cached
`cached_display` 与 `MoCalcError?`；`MoSheet` 用稀疏
`Map[String, MoCell]` 保存 cell，带 workbook 顺序 `index`、稀疏
`used_range`，并用以 1 为起点的 `Map[Int32, Double]` 保存显式行高（pt）与
列宽（Excel 字符单位），同时携带 workbook 默认真值、原始 `merged_ranges`
字符串与 M4 的 `merged_cells`/`data_validations`/`comments` DTO 列表。
app 的 `SheetState` 只持有这些 DTO、active sheet、anchor/active cell、
clipboard、zoom、dirty、编辑 drafts、resize 状态、M3/M4 面板与历史，不接触
`@xlsx.Style`、`MergeCell`、`DataValidation`、`Comment` 或 XML。

`@docx` / `@pagelayout` 类型只存在于 `engines/docx`。MoWrite 公开 `MoDoc`、
`MoDocParagraph`、`MoDocRun`、`MoDocRunFormat`、`MoDocAlign`、`MoDocPage`、
`MoDocPageItem`（含 `Text` / `Rect` / `Image` / `Table` / `LineBreak` /
`Unsupported`）、`MoDocTextItem`、`MoDocTable`、`MoDocTableItem`、
`MoDocTableCell`、`MoDocCellRect`、`MoDocCellBorders`、`MoDocVMerge`、
`MoDocTableRow`、`MoDocHeightRule`、`MoDocVerticalAlign`、
`MoDocMergeContentPolicy`、`MoDocBorderChoice`、`MoDocCellBorderUpdate`、
`MoDocImageItem`、`MoHeaderFooterKind`、`MoHeaderFooterVariant`、
`MoHeaderFooter`、`MoPaper`、`MoOrientation`、`MoPageSetup`、
`MoPageBreakKind`、`MoPageBreak`、`MoDocPdfResult`、`MoDocColor` 与
`MoDocxError`；页面带
一基页码、pt 尺寸和页面项，文本项带 `paragraph_index` / `run_index` 回映，
table cell 带稳定地址、行列、边框/合并、页内矩形与 cell 内段落索引，图片
项带原始 bytes、MIME、像素尺寸、显示 frame、relationship id、part name 与
`renderable` 诊断。M4 的 `MoDocTable` 另带 `id`、`grid_widths_pt`、
`row_items`、`has_merged_cells`、`merged_cell_count`、`nested_table_count`、
`editable` 与 `diagnostics`；`MoDocTableRow` 带 `height_pt`/`height_rule`/
`is_header`/`diagnostics`；cell 另带 `row_span`、`vmerge`、`covered`、
`origin_row`/`origin_col`、`shading`、四边 `borders`、
`horizontal_alignment` 与 `vertical_alignment`。M3 的页眉页脚 DTO 以
`kind`（Header/Footer）、
`variant`（Default/First/Even）、逐段纯文本 `paragraphs`、`present` 与可空
`diagnostic` 表示 story；页眉页脚不进入正文 paragraph 列表。`MoPageSetup`
暴露 paper/orientation、page width/height、四边 margin、header/footer
distance、`multi_section`/`section_count` 与 `editable`/`diagnostic`；
`MoPageBreak` 暴露段落索引、稳定 anchor 地址、paragraph 内 ordinal 与
`Explicit` kind，明确不与自动分页混淆。操作面为
`load` / `save` / `replace_paragraph_text`（M0 单 run 兼容路径）/
`replace_run_text` / `format_run` / `set_paragraph_alignment` /
`insert_paragraph_after` / `delete_paragraph` / `replace_cell_run_text` /
`format_cell_run` / `insert_table_row` / `delete_table_row` /
`insert_table_column` / `delete_table_column` / `set_table_column_width` /
`set_table_row_height` / `merge_table_cells` / `split_table_cell` /
`set_table_cell_shading` / `set_table_cell_borders` /
`set_table_cell_horizontal_alignment` / `set_table_cell_vertical_alignment` /
`edit_header_footer` / `insert_page_break_after` / `delete_page_break` /
`set_page_setup` / `export_pdf`，以及只读访问器
`table_count` / `table_at` / `cell_at` / `header_footers` /
`header_footer` / `page_setup` / `page_breaks` / `page_break_at` /
`furniture_degraded`。app 的 `WriteState` 只持有这些 DTO、当前页、
段落/run 与 table cell 选择、页眉页脚 kind/variant/draft/editing、页面设置
draft、选中的显式分页符、M4 表格结构/格式面板、列宽/行高 draft、行高
hRule、合并 anchor/内容策略、viewport、dirty、编辑草稿、PDF 状态与历史。
MoSlide M2 的 PDF 输出路径、页数、字节数与错误仍放在 `Model` 顶层，和
MoSlide 文档状态绑定，不进入 MoSheet/MoWrite。

## 文档切换与状态隔离

`app` 的 `DocKind::{MoSlide, MoSheet, MoWrite}` 是最小 workspace switch。标题栏
segmented control 只切换当前工作区；每个工作区保留自己的 document/DTO、
selection、dirty、save path、编辑状态与 undo/redo 历史：

- `Model` 顶层字段继续承载 MoSlide 的 `document`、`selected`、run 选择、
  run/文本草稿、chart draft、transition、notes draft、M4 table cell/
  column-width draft、animation draft 与 preview 状态、dirty、PDF 状态与
  历史。
- `SheetState` 承载 MoSheet workbook、sheet/cell 选择、滚动/zoom、M3
  chart/CF/freeze 面板与 M4 merge/validation/comment 面板、draft、状态与
  历史。
- `WriteState` 承载 `MoDoc`、当前页、段落/run/table cell 选择、滚动/zoom、
  M3 页眉页脚 kind/variant/draft/editing、页面设置 draft、选中的显式
  分页符、M4 表格结构/格式折叠面板、列宽/行高 draft 与 hRule、合并
  anchor/内容策略、编辑草稿与历史。

切换前若当前工作区有 pending edit，会先提交：MoSlide 提交当前 run、文本
overlay、chart data、table cell draft 或 notes draft，
MoSheet 提交 cell/formula draft（M4 面板 draft 只属于 MoSheet），MoWrite
提交段落 draft 与 header/footer draft。MoWrite 在切换表格/cell/页面、
结构或格式命令、保存与 undo/redo 前也先提交 pending run 编辑。
切回已有工作区时恢复
其状态；尚无 DOCX 时加载内置 MoWrite demo。M4 仍不尝试完整多文档
`DocumentSession` 重构，默认启动页仍是 MoSlide。MoSlide 在切换 shape/slide、
格式命令、插入图片、图表/切换/备注/表格/动画变更、保存、undo/redo、PDF
导出与幻灯片管理前都会提交 pending run/chart/notes/table 草稿；切换 shape
时只有同一个 shape 保留 run 选择，否则清空。图表、表格、切换、动画与备注
状态只属于 MoSlide Model 顶层，
不进入 MoSheet/MoWrite 的 `SheetState` / `WriteState`。MoWrite M3 的
m3 panel/header-footer editing/page setup draft/break selection 只属于
`WriteState`，M4 的 selected table/cell、structure/format panel、draft、
merge anchor 与 table history 也只属于 `WriteState`，不会影响
MoSlide/MoSheet 的 selection、dirty 或历史。

## 命令与状态

所有文档修改都经 `app.Msg` 与 `update_with_save`。MoSlide M1 的原有命令面保持：

- 加载与选择：`LoadDemo` / `LoadBytes` / `SelectSlide` / `ClearSelection`。
- 画布输入：`CanvasPointer`（Down/Move/Up/Cancel）与 `CanvasKey`。
- shape 编辑：`DeleteSelected` / `NudgeSelected` / `DuplicateShape` /
  `BringForward` / `SendBackward` / `StartTextEditSelected` /
  `TextDraftChanged` / `CommitText` / `CancelTextEdit`。
- 格式、插入与幻灯片管理：`ToggleBold` / `ToggleItalic` / `ChangeFontSize` /
  `SetTextColor` / `SetAlignment` / `InsertShape` / `AddSlide` /
  `DuplicateSlide` / `DeleteSlide` / `MoveSlideUp` / `MoveSlideDown`。
- 历史与保存：`Undo` / `Redo` / `Save`。

MoSlide M2 新增命令面：

- run 编辑：`StartRunEditSelected` / `SelectRun` / `RunDraftChanged` /
  `CommitRunDraft` / `CancelRunDraft` / `CommitTextAndNewParagraph`。
- 格式与检查器：`ToggleUnderline` / `ToggleTextInspector`；已有
  `ToggleBold` / `ToggleItalic` / `ChangeFontSize` / `SetTextColor` /
  `SetAlignment` 在选中 run 时改为 `format_run`，否则回退到 legacy
  whole-shape 格式。
- 图片与导出：`InsertPicture` / `ExportPdf`。

MoSlide M3 新增命令面：

- 图表插入：`InsertChart(MoChartKind::{Bar, Line, Pie})`；插入使用
  `PptxDocument::insert_chart`，立即选中新 chart shape。
- 图表数据：`ToggleChartInspector` / `ChartTitleDraftChanged` /
  `ChartCategoryDraftChanged` / `ChartSeriesLabelDraftChanged` /
  `ChartSeriesValueDraftChanged` / `AddChartCategory` /
  `DeleteChartCategory` / `AddChartSeries` / `DeleteChartSeries` /
  `CommitChartData` / `CancelChartData`。提交走
  `PptxDocument::replace_chart_data`，按当前 kind 重建同 frame/z-order 的
  chart shape。
- 切换：`SetTransition(MoTransitionKind)` / `SetTransitionDirection` /
  `SetTransitionSpeed` / `SetTransitionAdvance(Int32?)` /
  `ToggleTransitionClick` / `ToggleTransitionInspector`；
  `PptxDocument::set_transition` 只改 current slide。
- 备注：`NotesDraftChanged` / `CommitNotes` / `CancelNotes` /
  `ToggleNotesInspector`；`PptxDocument::set_notes` 写回纯文本段落。

MoSlide M4 新增命令面：

- 表格插入与选择：`InsertTable` / `ToggleTableInspector` /
  `SelectTableCell(row, column)`；插入走
  `PptxDocument::insert_table`（真实 `Table::of_grid` +
  `GraphicFrame::of_table`），生成 3×3 table graphic frame 并立即选中。
- cell 编辑：`StartTableCellEdit` / `TableCellDraftChanged` /
  `CommitTableCell` / `CancelTableCellEdit`；只改目标 cell 的 text body，
  CJK/回车分段/清空均可，covered cell 只读。
- 行列与 grid：`InsertTableRow` / `DeleteTableRow` / `InsertTableColumn` /
  `DeleteTableColumn` / `TableColumnWidthDraftChanged` /
  `ApplyTableColumnWidth`；结构命令同步更新 grid 与每行 cell 数，至少保留
  1×1；已有 merge 的表格拒绝结构编辑，避免破坏合并几何。
- 动画：`ToggleAnimationInspector` / `AnimationEffectChanged` /
  `AnimationStartChanged` / `AnimationDurationDraftChanged` / `AddAnimation` /
  `RemoveShapeAnimations`；写入 typed `Timeline`，时长限制 200–2000ms。
- 预览：`StartAnimationPreview` / `ExitAnimationPreview` /
  `AnimationPreviewAdvance` / `AnimationPreviewBack` /
  `AnimationPreviewRestart`；预览只改 paint 状态，不进入 undo，不写文档。

文本 shape 的 `StartTextEditSelected` 优先进入 run 模式；没有 run 的旧 shape
仍使用 plain-text overlay。`CommitTextAndNewParagraph` 在一次 undo 快照内提交
当前 run 并插入新段落，`Backspace` 只在当前 run 内删除，不跨段合并。

图表、切换与备注命令都先确保 pending chart/notes draft 已提交，再把当前内存
deck 序列化为一个字节快照 push 到有界 50 步 undo/redo；切换 shape/slide、
保存、undo/redo 前也会提交 pending 编辑。M4 的 table cell、行列/列宽与动画
命令使用同一 50 步快照路径；预览命令不 push 历史。view 只发 `Msg`，不直接
修改 DTO。

MoSheet M1/M2 的命令面：

- 加载：`LoadSheetDemo` / `LoadSheetBytes`；CLI 字节由 `Model::new` 按
  `.xlsx` / `.xlsm` 扩展名路由到 MoSheet。
- sheet/范围：`SelectSheet` / `SelectCell` / `SheetPointer` / `SheetKey` /
  `SheetScroll` / `SheetZoomBy`。`SheetPointer` 同时承载单击、拖动范围、
  Shift+click 与行/列头边界 resize；`SheetKey` 处理方向键、Shift+方向键、
  copy/cut/paste 与 undo/redo 快捷键。
- 编辑：`StartCellEdit` / `CellDraftChanged` / `CommitCell` /
  `CancelCellEdit` / `FormulaDraftChanged` / `CommitFormula`。
- 剪贴板与格式：`SheetCopy` / `SheetCut` / `SheetPaste` /
  `SheetFormat(MoStyleEdit)`。
- 数字格式：`SheetSetNumberFormat(MoNumberFormat)` /
  `SheetNumberFormatExpanded(Bool)`；格式命令作用于当前规范化矩形范围。
- 工作表管理：`SheetAddSheet` / `SheetDeleteSheet` / `StartSheetRename` /
  `SheetRenameDraftChanged(String)` / `CommitSheetRename` /
  `CancelSheetRename`；`SelectSheet` 通过 `set_active_sheet` 持久化，但切换
  本身不 push undo。
- 行列尺寸：`SheetSetRowHeight` / `SheetSetColWidth`；拖动过程只更新当前
  preview 状态，pointer Up 才 push 一次 undo snapshot。
- 历史与保存：`Undo` / `Redo` / `Save`，均按当前 `DocKind` 分发。

MoSheet M3/M4 新增命令面：

- 图表：`SheetInsertChart(MoSheetChartKind)` / `SheetSelectChart` /
  `SheetDeleteChart`；插入/删除各一个 50 步 snapshot，图表面板只发 DTO
  request。
- 条件格式与冻结：`SheetToggleCfPanel` / `SheetCf*DraftChanged` /
  `SheetApplyDataBar` / `SheetApplyColorScale` / `SheetApplyIconSet` /
  `SheetApplyCellIs` / `SheetClearConditionalFormats`；
  `SheetToggleFreezePanel` / `SheetFreezeRows` / `SheetFreezeCols` /
  `SheetFreezeAtCell` / `SheetUnfreezePanes`。应用/清除/冻结各一个
  snapshot，`SelectSheet` 与 panel 开合不进历史。
- 合并：`SheetMergeCells` / `SheetUnmergeCells`。命令先提交 pending
  cell/formula draft，取当前 workspace 的规范化矩形选区；engine 做
  single-cell/冲突/非空 covered 与完整 unmerge 校验后才写回真实
  worksheet，成功后更新 `merged_cells`、dirty 与状态栏。
- 数据验证：`SheetToggleValidationPanel(Bool)` /
  `SheetValidationItemsDraftChanged(String)` /
  `SheetToggleValidationAllowBlank` / `SheetApplyListValidation` /
  `SheetClearListValidation`；apply/clear 各一个 snapshot，面板列表只
  读取 `MoDataValidation`。
- 批注：`SheetToggleCommentPanel(Bool)` /
  `SheetCommentAuthorDraftChanged(String)` /
  `SheetCommentTextDraftChanged(String)` / `SheetAddComment` /
  `SheetReplaceComment` / `SheetDeleteComment`；add/replace/delete 各一个
  snapshot，author 默认 `wzzc-dev`。
- 上述 M3/M4 命令都通过 `app.update` 修改 DTO；view 不直接改
  `MoMergedRange`/`MoDataValidation`/`MoCellComment`，也不接触上游类型。

MoWrite M1/M2 的命令面：

- 加载：`LoadWriteDemo` / `LoadWriteBytes`；CLI 字节由 `Model::new` 按
  `.docx` 扩展名路由到 MoWrite。
- 页面/段落：`SelectWritePage` / `SelectWriteParagraph` /
  `SelectWriteRun` / `SelectWriteCell(table_index, row, column)` /
  `WritePointer`（点击命中、wheel 滚动、Ctrl/Cmd+wheel zoom）/
  `WriteKey`（PageUp/PageDown/Enter/F2/Escape/Ctrl/Cmd+Z/Y）/
  `WriteZoomBy`。
- 编辑：`StartWriteParagraphEdit` / `WriteDraftChanged` /
  `CommitWriteParagraph` / `CancelWriteParagraphEdit`。
- run/段落格式：`WriteToggleBold` / `WriteToggleItalic` /
  `WriteToggleUnderline` / `WriteSetFontSize` / `WriteSetColor` /
  `WriteSetAlignment`；`ToggleWriteTextInspector` 折叠/展开右侧检查器。
- 段落结构：`InsertWriteParagraph` / `DeleteWriteParagraph`。
- M3 页眉页脚：`ToggleWriteHeaderFooter` / `WriteSelectHeaderFooterKind` /
  `WriteSelectHeaderFooterVariant` / `StartWriteHeaderFooterEdit` /
  `WriteHeaderFooterDraftChanged` / `CommitWriteHeaderFooter` /
  `CancelWriteHeaderFooterEdit`。
- M3 分页符：`InsertWritePageBreak` / `DeleteWritePageBreak` /
  `SelectWritePageBreak`；只暴露 XML 中的真实
  `<w:br w:type="page"/>`，不把 pagelayout 自动分页生成可删除 DTO。
- M3 页面设置：`ToggleWritePageSetup` / `WriteSetPaper` /
  `WriteSetOrientation` / `WritePageSetupDraftChanged` /
  `WriteApplyPageSetup`；应用后立即重新 load/分页，多节文档 disabled。
- PDF 导出：`ExportPdf`；MoWrite 先提交 pending edit、序列化当前 `MoDoc`，
  再 native `export_pdf`；MoSlide 保持原有 PPTX PDF 路径。
- 历史与保存：`Undo` / `Redo` / `Save`，均按当前 `DocKind` 分发。

view 不直接编辑 DTO；按钮、键盘、pointer 事件都只产生消息。切换段落/页码/
doc kind 或保存前会提交 pending edit。

## MoSlide 图片 media 与关系解析边界

`engines/pptx` 的图片 reading path：

1. 通过 `Presentation::opc_package()` 找到 presentation part，读取 presentation
   part 的 `sld_ids`，再用 `relationships_for(presentation_part)` 与
   `@opc.resolve_target` 得到每张 slide 的 part 名。这样 slide 顺序沿用源
   presentation，不靠固定文件名猜测。
2. 对 `@slide.Picture` 读取 `blip_fill.embed_id`；用该 slide part 的
   relationships 解析到 media target，再用 `part_by_name` 读取原始 part bytes。
   关系或 part 缺失时返回 `MoImage::unsupported` 诊断，不 fallback 到假图。
3. `@oxml.detect_image_format` / `detect_image_dimensions` 生成 MIME 与像素
   尺寸；`blip_fill.src_rect` 的 left/top/right/bottom percentage 进入
   `MoImage`。即使未知格式，原始 bytes 与 part 名仍保留，renderer 只显示
   “图片未渲染：...”诊断。
4. `MoShape.kind = Image` 同时携带 `MoFrame`（x/y/cx/cy、rotation、flip）；
   DTO 在 `rebuilt_slides()` 中重新构造，viewer 不需要重新访问 presentation。

插入路径：

1. app 的 `InsertPicture` 使用 engine 内置的真实 PNG bytes，计算 slide 内的
   默认 frame，并调用 `PptxDocument::insert_picture`。
2. `insert_picture` 先调用 `Presentation::embed_image_mut` 注册新的 media part，
   再用返回的 embed id 构造 `Picture::of_image`；`with_shape_auto_id` 分配 shape
   id，随后 `refresh_document` 刷新 DTO。
3. 保存走 upstream `Presentation::save()`，已有 media part 与关系由 OPC 模型
   保留；adapter 测试覆盖插入后原 PNG 与新 media 同时存在。

渲染路径在 `editors/moslide`：`shape_px_rect` + `transform_for` 处理 frame、
rotation 与 flip；`draw_image` 使用 DTO 的 data URI 和 `src_rect`，crop 百分比
转换为像素矩形，`ImageFit::Stretch` 保持 M2 的显式 frame 语义。M2 只承诺
PNG/JPEG 与矩形 crop，不解析 SVG/蒙版/效果。

## MoSlide multi-run 文本边界

读取时 `map_paragraph` 遍历 `TextBody.paragraphs`，把 `RunContent` 与
`FieldContent` 映射为 `MoRun`，保留文本、字号、颜色、粗体、斜体、下划线、
font family 与段落对齐；break/math 不进入可编辑 run，但仍留在 upstream
paragraph content 中。`MoParagraph`/`MoRun` 是 renderer 的唯一输入。

`editors/moslide` 的 `wrap_paragraph` 按 run 的字体尺寸逐字符测量：CJK 按
全宽、拉丁按近似比例，换行和行高由最大 run 尺寸决定；绘制时每个 atom 使用
自己的 `FontSpec`，下划线用独立 stroke overlay，对齐按段落对齐。这个布局是
editor 的稳定近似，不是 PowerPoint 完整 shaping/line-breaking 引擎。

写回路径：

1. `edit_run(slide, shape, paragraph, run, text)` 校验 DTO 地址，只替换目标
   `RunContent`/`FieldContent` 的 `text`，其他 run、paragraph content 和
   upstream 字段通过 `{ ..run, text, }` / `{ ..paragraph, content }` 保留。
2. `format_run` 只 patch `bold`/`italic`/`underline`/`font_size`/`color` 与
   段落 `align` 的已知字段；未编辑的 `RunProperties`（包括未知字段）随
   struct update 保留。M2 不支持跨 run 范围格式化。
3. `insert_paragraph_after` 在目标段落后插入新 `Paragraph`，继承原 paragraph
   properties 与目标 run properties，再刷新 DTO；app 的 Enter 使用它与
   `edit_run` 组成一个 undo 快照。

app 侧只有 run-draft/格式/检查器消息能进入 DTO；切换 shape/slide/文档类型、
保存、导出、undo/redo 或插入前提交 pending run，避免丢字。右侧“文字”
检查器逐段列出 run，是逐 run 文本与格式编辑的可靠路径。

## MoSlide chart part / relationship 边界

`engines/pptx` 的 chart reading path 与 M2 图片路径共用 OPC 关系解析：

1. `@slide.GraphicFrame` 的 `content` 若是
   `GraphicFrameContent::ChartContent(rid)`，先用 shape transform 构造
   `MoFrame`；即使后续解析失败，frame 也保留在 DTO 中。
2. 以当前 slide part 为 source，通过 `presentation.opc_package()` 的
   `relationships_for(slide_part)` 找到 `rid` 对应的 relationship，再用
   `@opc.resolve_target` 解析到 `ppt/charts/chartN.xml`。关系缺失或 part
   缺失时生成 `MoChart::unsupported` 与可读 diagnostic，不让整份 deck
   打开失败。
3. `@chart.Chart::parse(part.bytes())` 只在该 engine 包内调用。plot kind
   映射为 `MoChartKind::Bar` / `Line` / `Pie`，其他 plot 保留为
   `Unsupported(local_name)`；`bar_dir` 转为 `horizontal_bars`。
4. series 数据从 `ChartSeriesCore.cat` / `val` 的 `XmlElement` 中提取：
   `strCache`/`strLit` 与 `numCache`/`numLit` 的 `<c:pt idx><c:v>` 都支持，
   reference 形式优先读 cache。点集按显式 `idx` 排序后生成 categories 与
   series values；无法解析的数值保留原 series，并在 DTO 中给出首个可读
   diagnostic。
5. 标题优先读 typed chart title 的 cached literal；读不到则为 `None`。DTO
   保存 chart part 名用于诊断，但 app/editor 不接触 `XmlElement`。

插入和重建路径：

1. `PptxDocument::insert_chart` 用 `ChartData::with_category` /
   `with_series` 构造真实数据，再由 `Chart::of_bar` / `of_line` / `of_pie`
   构造 chart。
2. `Presentation::add_chart_mut(... embed_data=data)` 生成 chart part、
   content type、slide relationship、`<p:graphicFrame>` 与 embedded
   workbook；返回值经 `refresh_document` 变成 `MoChart`，新 shape 立即选中。
3. 数据编辑当前采用 **rebuild** 而不是原地 replace chart part：
   `replace_chart_data` 删除旧 chart shape，在相同 frame 插入新 chart，
   恢复 rotation/flip、z-order，并仅在旧 chart part 不再被任何 slide
   引用时删除 part/relationship/content-type override。embedded workbook
   不主动删除，避免误伤共享 workbook。
4. 重建会重置图表样式。这是明确的产品限制；UI 与 README 都显示
   “重建图表会重置图表样式”。测试断言只有一个可见 chart，保存/重开后
   categories、series label、values 与 frame 一致。

## MoSlide chart DTO 与 DTO-only renderer

`MoChart` 是 chart 的唯一跨包表示：

```text
MoChart {
  kind: Bar | Line | Pie | Unsupported(label)
  title: String?
  categories: Array[String]
  series: Array[MoChartSeries { label, values }]
  frame: MoFrame
  horizontal_bars: Bool
  diagnostic: String?
  part_name: String
}
```

`MoShape.kind = Chart` 并携带 `chart : MoChart?`。图表因此进入已有 shape
选择、拖动、缩放、删除、复制、z-order 与 50 步 undo/redo；选中时复用普通
shape 的 frame 与 8 个 handle。左侧缩略图与主画布都调用
`editors/moslide/chart_renderer.mbt`，不重新解析 PPTX/chart part：

- Bar 按当前 series 最大绝对值归一化，支持多 series、水平/垂直柱；
- Line 绘制折线与数据点，支持多 series；
- Pie 使用 series[0] 的 values 绘制扇区；
- 标题、坐标轴、网格线、legend 与类别/数值文本按 frame 缩放；
- `push_clip`/`pop_clip` 以 chart frame 为裁剪边界，不画到幻灯片外；
- Unsupported 图表显示“暂不支持此图表类型”的可读占位，保留 frame；
- 损坏 chart part 的 frame 仍可选中/移动，diagnostic 在状态栏与检查器显示。

## MoSlide transition / notes DTO

`MoTransition` 是 typed 切换的唯一跨包表示：

```text
MoTransition {
  kind: NoTransition | Fade | Push | Wipe | Unsupported(label)
  direction: Left | Right | Up | Down | None
  speed: Slow | Medium | Fast
  advance_after_ms: Int32?
  advance_on_click: Bool
}
```

`Slide.transition` 由 upstream typed `<p:transition>` 映射；未知 typed 切换
进入 `Unsupported(label)`，UI 只显示“未识别切换”，不主动重写原始 XML。
`PptxDocument::set_transition` 只作用于 current slide，保存/重开后 Fade /
Push / Wipe、方向、speed 与 auto-advance 均可再读；M3 不播放动画。

`MoNotes { paragraphs: Array[String], diagnostic: String? }` 是演讲者备注的
唯一跨包表示。读取从 slide part 的 `@opc.rt_notes_slide` relationship
解析 notes part，用 `@notes.NotesSlide::parse` 找 body placeholder，再取
段落 `plain_text`。写回走 `Presentation::set_notes_mut`，由上游创建
notes master、notesSlide 与关系。备注不进入 shape 列表；UI 文本区使用
Enter 分段，切换 slide/shape、保存前提交 pending 文本。M3 只承诺纯文本。

## MoSlide table graphic frame 与 DTO-only renderer

表格的读取边界在 `engines/pptx/adapter.mbt` 与
`engines/pptx/table_animation.mbt`：

1. `@slide.Shape::GraphicFrame(frame)` 只在
   `frame.content = @slide.GraphicFrameContent::TableContent(table)` 时映射为
   `MoShapeKind::Table`；chart/chartEx/other 仍走 M3 的 chart 或 unsupported
   分支，不能把 table 误判为 chart/图片。
2. `map_table` 读取 `Table.rows`、`Table.grid`、每行 `TableRow.height`、
   每个 `TableCell` 的 `text_body`、`grid_span`/`row_span`、
   `h_merge`/`v_merge`、cell properties 的 fill/border 与 owning
   `GraphicFrame` 的 `MoFrame`。`TextBody` 段落逐段保留为
   `MoTableCell.paragraphs`，`text` 是段落 plain text 拼接；row/col 使用
   cell 在 grid 中的零基 origin 坐标，covered cell 显式记录。
3. DTO 单位统一为 EMU：`row_heights_emu`、`col_widths_emu`、`frame`。渲染
   时若 grid 总和与 frame extent 不一致，按 track 比例归一化；保存时写回
   原值。row/cell 数量与 grid 不一致、merge 数据损坏或 cell 缺失时保留
   shape frame 与已读出的 cell，同时在 `MoTable.diagnostic` 中给出可读
   诊断，不让整份 deck 打开失败。
4. `MoTable` 是唯一跨包表示。`app` 和 `editors/moslide` 不接触
   `@slide.Table`、`TableRow`、`TableCell` 或 OOXML XML。

`editors/moslide/table_renderer.mbt` 只消费 `MoTable`：

- 按 `col_widths_emu` / `row_heights_emu` 生成 col/row offsets，绘制真实
  网格、cell fill、读取到的 border 与默认细边框；表头行缺省 fill 使用
  header 底色。
- 合并区域只在 origin cell 绘制一次文本；covered cell 跳过 fill 文本绘制，
  但 grid 内部线按 origin span 隐藏。cell 文本按 cell rect `push_clip`，
  支持 CJK、多段与换行/省略，不画到 table frame 外。
- 主画布、缩略图与截图共用同一 `draw_table`；选择框复用 M1 的 frame 与
  8 handles，cell 选择 overlay 只画 origin 的实际 span。命中测试把合并区域
  解析为 origin，covered cell 不会被当成独立可编辑文本。
- 表格插入走 `PptxDocument::insert_table`：engine 内用
  `Table::of_grid(rows~, cols~, col_width~, row_height~)` 或等价
  `Table::of_rows(rows, col_widths~)` 构造真实 table，再用
  `GraphicFrame::of_table(id~, name~, x~, y~, cx~, cy~, table)` 写入
  `<p:graphicFrame>`。新增 shape 进入同一 z-order、选择和 50 步 undo；
  frame 默认居中并落在 slide 边界内。
- 删除/复制只作用于目标 `MoShapeKind::Table`；复制保持 table DTO 与 frame，
  但不复制动画（见下节）。保存写回原 table part 的 grid/cell 结构，不把
  整张表替换成图片。

## MoSlide cell 编辑、行列更新与 typed Timeline

cell 文本编辑走 `PptxDocument::edit_table_cell`：

1. 先定位目标 slide 的 `GraphicFrame`，确认是 `TableContent`，再按
   row/col 找到 origin cell。covered cell 直接返回可读拒绝，不允许写回
   重复文本。
2. 新文本按 `\n` 分成段落，优先保留 origin cell 第一个 run 的字体、字号、
   颜色等可读属性；无法读取的属性使用 table/cell 现有格式，不把整个 cell
   降级成 plain text shape。空字符串清空文本但保留 cell/grid 结构。
3. 写回只修改目标 cell 的 `TextBody`；其他 cell、table grid、merge 结构、
   table properties、图片、未知 part 与 slide 其他 shape 不变。
4. 行列命令先校验 row/col 与 merge：已有 merge 的表格在 M4 拒绝结构编辑，
   只在 UI 中保留 origin 文本编辑；增删行列同步更新 grid、每行 cell 数和
   frame 内 track 数，至少保留 1×1，列宽编辑只改选中列并校验正数 EMU。
5. 插入/删除/编辑/列宽均把当前 deck `save()` 成字节快照 push 到 50 步
   undo/redo；保存/重开后 cell 文本逐段一致，grid、row/col 与 frame 逐项
   一致。

动画读取与写入使用 engine 内部边界：

1. build 目标优先读取 upstream `Slide.timing : Timeline?` 的
   `Timeline.steps`；每个 step 映射为 `MoAnimation { step, target_shape_id,
   effect, start, duration_ms, paragraph, diagnostic }`。Fade、FlyIn、
   Wipe、Appear 映射到 `MoAnimEffect`；其他 effect 映射为
   `Unsupported(label)` 并保留原 `<p:timing>` XML，UI 显示“未识别动画”，
   写回时拒绝该 step，不删除原有 XML。
2. 当前依赖的 parsed deck 还把原始 timing 保存在 `Slide.extension`；当
   typed timing 不可用或需要保留未知 step 时，engine 从
   `<p:timing>` XML 解析 step/order/target/start/duration，作为只读 DTO
   暴露。损坏 timing 只设置 `MoSlide.animation_diagnostic`，slide 仍可打开。
3. 对 M4 写入的 step，engine 用 `Timeline::new` +
   `on_click` / `with_previous` / `after_previous` 重建 typed timeline，
   `Slide::with_animations` 写回；动画列表按 step 顺序保存，删除 shape 时
   用 `remove_animations_for_shape` 清理其引用。添加/移除动画都进入 50 步
   undo，M3 transition/notes 通过保留 slide extension/其他 XML 共存。
4. 复制 shape 不复制动画：复制出的 shape 得到新 id 与空动画引用；原
   shape 的动画保留。该限制在动画面板/文档中显示，不伪装成“复制动画”。

预览不是文档状态机：`StartAnimationPreview` 记录 paint-only 的
`preview_active`/`preview_step`/`preview_progress`；`draw_slide_preview`
按 step 顺序显示，Fade 使用 opacity、FlyIn 使用 translate+opacity、Wipe 使用
clip rect，Appear 到半程后出现；On Click/With Previous/After Previous 的
顺序在预览按钮中可逐步推进。预览不 push undo、不写 `MoSlide`，退出时清空
preview 状态并恢复 `draw_slide` 静态视图。PDF 导出忽略 preview 状态，只导出
当前 DTO 文档。

## PDF export 边界与 native-only seam

`engines/pdf_export/export_pdf(Bytes)` 的顺序固定为：

0. 先用 `@pptx` OPC model 扫描 slides；若存在 chart/table 等 graphic frame，
   直接返回精确
   `MoPdfError::Unsupported("pagelayout PPTX 不支持 graphicFrame（图表/表格）...")`。
   `pagelayout@0.8.5` 的 PPTX layout 明确不支持 graphic frame；在 layout/render
   之前检测可避免写出半截或空 PDF。错误文本点名 feature，app/UI 显示
   “PDF 导出不支持图表/表格”。
1. `@pagelayout_pptx.layout_presentation(pptx_bytes, allow_bundled_fallbacks=true)`
   生成 layout model；layout 自带 `FontRegistry`，bundled CJK fallback 可覆盖
   demo 的 `Noto Sans SC` 文本。
2. `@pagelayout_pdf.render_pdf(layout.model, options=RenderOptions::new(
   fonts=layout.fonts))` 使用**同一个** FontRegistry 渲染 PDF；避免 layout 与
   PDF 字体选择不一致。
3. 返回 `MoPdfResult { bytes, pages, font_substitutions }`。layout/render
   的 upstream 错误被捕获成 `MoPdfError::PdfFailed`，app 把它显示为可读错误，
   不把部分/空 PDF 当成功。

app 的 `ExportPdf` 先提交 pending run/chart/notes 编辑，再调用
`PptxDocument::save_bytes()` 序列化**当前内存**演示；导出不读取上次保存文件，
所以未保存编辑会进入 PDF。输出路径为：

- CLI 打开的文档：源文件目录下的 `moslide-demo.pdf`；
- 内置 demo：当前目录的 `moslide-demo.pdf`。

成功时状态栏显示路径、页数、字节数与字体替换数；写入失败保留路径与结果元数据
并显示错误。native 构建使用 `engines/pdf_export/`；wasm-gc 构建由
`engines/pdf_export_stub/` 提供同形 `export_pdf`，明确返回 `NativeOnly`，
UI 按钮 disabled 并显示“PDF 导出仅 native”，不会生成假 PDF。

已检入证据：`docs/evidence/moslide-m2.pdf`（`%PDF-1.7`，2 页，
720×540 pts，148400 bytes）、`moslide-m2-pdfinfo.txt`、
`moslide-m2-pdftoppm.txt`、`moslide-m2-page-1.png` 与
`moslide-m2-pdftext.txt`；第一页 PNG 由真实 `pdftoppm` 生成，文本抽取包含
CJK，像素检查确认图片区域不是占位色块。该证据使用保留的 non-chart demo
（`demo_non_chart_bytes()`），不包含 M3 chart/table graphic frame；含 chart
deck 与仅含 table deck 的 PDF 路径都由 app/adapter 测试断言返回
`Unsupported` 且 `pdf_path=""`、`pdf_pages=0`、`pdf_bytes=0`，不生成半截
文件。M4 额外断言 Fade/FlyIn/Wipe 动画与 preview 状态存在时，非表格 deck
的静态 PDF bytes 与无动画静态 deck 相同；动画不会进入 PDF，也不会影响
`Unsupported` 的 table/chart 判定。

## DOCX 全篇页面 DTO、多 run 与编辑边界

`engines/docx` 的 reading path：

1. `docx2html.read_docx_annotated(BytesView)` 返回 mutation-safe annotated
   result；适配器保存 document、main story source 与源字节。
2. 遍历 document 的直接正文段落与表格，为每个段落保留稳定地址 `p[3]`、段落
   对齐和 `plain_text`，为每个 run 保留 `p[3]/r[2]`、原文及
   `MoDocRunFormat`（bold / italic / underline / font_size_pt / font_family /
   color）。表格走 `Table` / `TableRow` / `TableCell` 注解，生成
   `tbl[1]/tr[2]/tc[3]` 与 cell 内 `.../p[1]/r[1]` 地址；M2 的 cell 文本
   可编辑集合与 M1 一致。段落含 tab/换行/域、超链接/字段、页眉页脚、评论等
   复杂内容时会得到 `unsupported_reason`，不静默改写。图片 run 由 OPC media
   与关系解析为真实 `MoDocImageItem`，不从 alt text 或占位文本推断内容。
3. `pagelayout.docx.render_docx(Bytes)` 生成真实 **全篇** `PageModel`。适配器
   把每个 page 的 `GlyphRun` 转成 `MoDocTextItem`（位置、baseline、size、
   width、字体、bold/italic、颜色和源段落/run 回映），把 `Rect` 转成
   `MoDocRectItem`，把 `Image` 转成带真实 frame、media bytes 与 diagnostic 的
   `MoDocImageItem`。表格通过 `@pagelayout.docx.Table` / `layout_table` 的
   `TableLayoutResult` / `PlacedCell` 转成 `MoDocTableItem` 与
   `MoDocTableCell`（页内矩形、行高、列宽、边框、shading、合并标记）；
   页面模型因此新增 `Table` 与真实 `Image` 变体，M1 的 `Text` / `Rect` /
   `LineBreak` 保持兼容。`Graphic` 只保留真实几何占位框并标注 unsupported。
   glyph text 内含换行时额外生成 `LineBreak` 页面项；真实 OOXML page break
   由 `pagelayout` 分成独立页面，而不是伪造一条“换行文本”。`MoDocPage` 带
   一基页码 `number`、`width_pt`、`height_pt` 和 items；`MoDoc` 公开
   `page_count`、`page_at`、`page_for_paragraph`、`paragraph_count`、
   `table_count`、`table_at`、`cell_at` 与 `editable`。

页面 text run 到源段落/run 的映射按 `PageModel` 中 glyph run 的顺序拼接
文本流，再依次查找每个源段落的 `plain_text` 区间，并在段落内按各 run 的文本
长度定位源 run。CJK/空格可能被上游拆成多个 glyph run，但顺序保留，因此每个
页面文本项都能回映到 `p[i]` 和 `p[i]/r[j]`。若任何行无法映射，适配器会加入
UI 可见 note，点击高亮只覆盖已映射行，不伪造归属。页眉页脚、未知 page item
或 `pagelayout` 报 unsupported 的内容保留可读 note/真实几何占位框；表格与
PNG/JPEG 图片不降级为假网格或假图，已知格式必须绘制真实几何/像素。

### 页面渲染、导航与缓存失效

`editors/mowrite` 只消费 DTO：

- `WritePageViewport` 提供 fit scale、0.5×–2.5× zoom、scroll clamp、
  `page_rect`、`text_rect` 与 `hit_test_text` / `hit_test_paragraph` 纯函数。
  `hit_test_text` 返回 `{ paragraph_index, run_index }`，命中来自实际
  `MoDocTextItem` 的页面矩形，而不是固定网格。
- `hit_test_cell` 对当前页的 `MoDocTableItem.cells` 做真实矩形命中，返回
  `{ table_index, row, column, cell_address }`；页面切换后只换页，cell 仍从
  当前页 DTO 命中。M4 起 covered cell 不进入可编辑选择，并由
  `origin_cell_at` 解析到 origin；绘制/选中只画 origin 一次，covered 不重复
  绘制。M2 的只读合并几何语义由 M4 的 origin/covered DTO 取代。
- 一个 `measured_canvas` 绘制当前页：纸张阴影/边框、真实 glyph text、矩形、
  table cell 边框/shading/选中高亮、真实 PNG/JPEG 像素（data URI），以及
  `LineBreak` 与选中段落/run 高亮。图片按 DTO frame 绘制，未知格式显示诊断
  不画假图；表格位置/列宽/行高来自 `pagelayout`，不使用等宽占位网格。
- 左栏列出所有真实页 `第 1 页..第 N 页` 并高亮当前页；点击页码、上一页/
  下一页按钮、`PageUp`/`PageDown` 和滚轮都只产生 `Msg`。页面切换只改
  `page_index`/滚动位置，不重建文档。
- 页面模型在 adapter 内由当前 DOCX 状态全篇生成；**任何**文本、run 格式、
  段落对齐、table cell 文本/格式、插入或删除命令都经 splice 后重新
  `MoDoc::load`，重新分页并替换全部页面 DTO。因此页面缓存失效条件是“任何
  内容或结构编辑”；页面导航、缩放、滚动和选择不触发失效。当前没有跨命令
  保留的 per-page cache，避免编辑后显示旧页。

### run 文本、格式与段落写回

`MoDoc` 的写回操作都使用 source-pinned splice，并在每次成功 splice 后重新
load：

- `replace_run_text(paragraph_index, run_index, text)` 校验段落/run 与
  `editable`，用 `plan_run_text_replacement(..., at_relative=run.address,
  expect=old_text, text=new_text)` 只替换目标 run 的文本；其他 run 和未知
  run 属性由上游 struct/字节保留。app 的 `CommitWriteParagraph` 走此路径，
  不把多 run 段落压成单 run。
- `format_run(...)` 对目标 run 的 bold / italic / underline / color 使用
  `plan_docx_format` 产生最小 plan，再用 `splice_docx` 写回；app 每次工具
  栏操作只传一个属性，因此一次用户操作只形成一个 undo 快照。未知的
  `RunProperties` 尽量保留；M1 只承诺 bold / italic / underline /
  font_size_pt / color 的保存回开，font_family 只读展示。
- 上游 plan 不覆盖的 run 字号 (`w:sz` / `w:szCs`) 与段落对齐 (`w:jc`) 由
  `engines/docx/xml_patch.mbt` 做字节级 patch：先通过
  `body_run_span` / `body_paragraph_span` 定位目标标签，只改/补目标属性，
  其他 XML 字节通过 `SplicePlan` 保留。字号以 half-point 写入并 clamp
  6–96 pt；对齐只接受 Left/Center/Right 对应的 OOXML 值。未知对齐/空 run
  会明确返回 `Unsupported`，不伪造成功。
- `insert_paragraph_after(paragraph_index, text)` 使用
  `plan_docx_paragraph_insertion`，在目标段之后插入一个新段落和至少一个可编辑
  CJK run；app 使用固定 `新段落（CJK 可编辑）` 文本，并继承当前段首个 run 的
  bold/italic/underline。插入前通过
  `sweep_archive_para_id_values` 扫描整个 archive 的 paraId，避免新段落复用
  其他 XML part 的身份。
- `delete_paragraph(paragraph_index)` 使用
  `plan_docx_paragraph_deletion`；文档只剩一个正文段落时明确拒绝。app 在删除
  后选择原位置的下一个段落，若删的是最后一段则选择上一段，页面/run 选择随之
  刷新。
- `splice_docx(source_bytes, plan)` 只修改 plan 指定的主文档 part；未修改的
  ZIP part 按原 bytes 复制。adapter 测试额外注入 `customXml/...` 未知 part，
  编辑一个 run 后保存并断言未知 part 逐字节保持。M1–M4 不声明完整 OOXML
  fidelity；M2/M3/M4 的表格/图片/furniture 只承诺 fixture 覆盖的路径，复杂
  页眉页脚、脚注、批注、公式、图表等未建模内容仍可能有上游限制。

### table cell 文本编辑与 splice 边界（M2 起，M4 延续）

M2 的表格文本编辑与 splice 边界在 M4 继续使用；M4 的结构/格式命令见
“MoWrite M4 表格结构、单元格格式与写回边界”：

- `MoDoc::cell_at(table_index, row, column)` 只从已构建的 `MoDocTable` DTO
  查找 cell；cell 的 `address`、行列、grid span/vmerge、边框、shading、页内
  矩形与段落索引都来自 annotated 结果 + `layout_table`，editors 不重新解析
  DOCX。`MoDoc::cell_for_paragraph` 用于把页面 glyph run 回映到 cell。
- `replace_cell_run_text(table, row, column, run_index, text)` 先校验 cell
  存在、`editable=true` 且不是 covered cell，再取该 cell 的首个段落索引，
  复用 `replace_run_text` 的 `plan_run_text_replacement` + `splice_docx`：
  只替换目标 run 文本，`w:tblPr`/`w:tblGrid`/边框/列宽/其他 cell 与未知
  OOXML 均不在 plan 中，因此逐字节保留。splice 后重新 `MoDoc::load`，
  cell 地址与表格结构必须仍在；若上游 plan 无法定位则返回 `Unsupported`
  或 `EditFailed`，不会伪造编辑成功。
- `format_cell_run(...)` 对 cell 的首个段落 run 复用 M1 的
  `format_run`/`plan_docx_format`（bold/italic/underline/font_size/color），
  一次工具操作只产生一个 undo 快照。M2 只承诺 run 级格式；cell 内其它段落
  与非首个段落暂不新增编辑入口。
- `insert_paragraph_after` / `delete_paragraph` 对 `tbl[...]` 地址明确返回
  `Unsupported`，正文段落命令不用于 cell 内段落。M4 对 covered cell 标注
  `covered=true` 且 `editable=false`，编辑/格式命令要求 origin；app 的
  cell 选择会先解析 origin，因此不会把内容重复写入 continuation cell。
- adapter 测试编辑 `tbl[1]/tr[2]/tc[2]` 后保存/重开，断言 3×3、9 个 cell、
  目标文本/格式、邻接 cell 文本、cell 矩形与页数保持；另注入未知
  `customXml/...` part 后编辑 cell，断言该 part 与
  `word/_rels/document.xml.rels` 逐字节不变。

### 图片 media/关系读取边界

页面模型中的 `Image` 是真实像素，不是占位框：

- `pagelayout.docx.render_docx` 产出 `ImageItem` 的 frame（`x/y/w/h`）、
  MIME 与 bytes；`engines/docx` 再把它与 OPC 包内 `word/media/*` 条目按
  原始 bytes 精确匹配，从 `word/_rels/document.xml.rels` 读取 relationship
  id，并保留 `part_name`。PNG 像素尺寸来自 IHDR，JPEG 来自 SOF 段。
- `MoDocImageItem` 暴露 bytes、MIME、pixel width/height、显示 frame、
  `relationship_id`、`part_name`、`renderable` 与可读
  `unsupported_reason`。只有 PNG/JPEG 标记为可渲染；未知格式保留原始
  bytes 并显示诊断，不重编码、不压缩、不画假图。
- 渲染器只消费 `MoDocImageItem`，用 DTO bytes 生成 data URI 并按 frame 保持
  纵横比绘制。保存路径不做图片重编码：`splice_docx` 复制所有未修改 ZIP
  part，包括 `word/media/*` 与 rels；测试编辑 table cell 后断言两个 media
  part、`document.xml.rels` 与注入未知 part 都逐字节保持。
- M2 不新增/替换/裁剪/浮动定位图片；已有图片只读显示。若
  `pagelayout` 未把某个 image 放进页面模型，DTO/UI 只会保留可读诊断，不会
  根据 alt text 或文件名伪造图片。

### PDF 导出 native-only seam

MoWrite 的 PDF 导出是完整文档 seam，而不是把页面截图拼成 PDF：

- native `MoDoc::export_pdf` 先使用当前内存 `MoDoc` 的 `save()` bytes
  （包含未保存的 run/table cell 编辑），调用
  `@pagelayout.docx.render_docx` 生成全篇 `PageModel`，再调用
  `@pagelayout.pdf.render_pdf`。成功时返回
  `MoDocPdfResult{bytes, pages, font_substitutions}`；任何 layout/render
  上游错误都转为 `PdfFailed` 可读消息，不返回半截 PDF。
- `pdf_available()` / `pdf_unavailable_reason()` 是 target seam：native 为
  true/None；`engines/docx_stub` 为 false/有原因，`export_pdf` 返回
  `NativeOnly("PDF 导出仅 native...")`。app 工具栏显示 “PDF 仅 native”，
  状态栏显示原因，不会假装导出成功。
- app 在 `ExportPdf` 前提交 pending edit，成功后把 PDF bytes 写入
  `mowrite-demo.pdf`（CLI 打开时在源文件旁；demo 在当前目录），状态栏显示
  路径、页数、字节数；导出本身不置 dirty，也不在失败时写半截文件。PDF
  字体由 native pagelayout/fontconfig 注册，fixture 的 CJK 文本在
  `pdftotext`/`pdftoppm` 中可见；当前 DTO 的 `font_substitutions` 为空
  数组，fixture 未观察到字体替换。证据为
  `docs/evidence/mowrite-m2.pdf`（3 页、612×792 pts、215421 bytes）与
  `mowrite-m2-page-3.png`。

app 在每次实际修改前用当前 `MoDoc::save()` 取得字节快照，成功后 push 到有界
50 步 undo stack 并清空 redo。undo/redo 重新 `MoDoc::load` 恢复文档；保存始终
序列化当前状态，因此撤销后保存会写入回退后的文本。切换段落、页面、文档或保存
前都会提交 pending run draft；格式、对齐、插入、删除、保存和 undo/redo 前也
先提交 pending 编辑。保存失败会把上游 `DocxError` 转成状态栏可读错误，不吞掉。

CLI 打开的 `.docx` 保存回来源路径；内置 demo 保存到当前目录的
`mowrite-demo-edited.docx`。M2 的 fixture 仍是 3 页、14 个直接正文段落、含
真实 OOXML page break 与三 run 混合格式，并新增 3×3 CJK 表格、真实 PNG/JPEG
和编辑 cell；表格/图片落在第 3 页。保存/重开断言页数、段落顺序、CJK 文本、
run 数、表格结构、cell 文本/格式、media/rels 与未知 part 保持。证据见
`docs/evidence/mowrite-m2.json`、`docs/images/mowrite-m2.png`、
`docs/evidence/mowrite-m2.pdf`、`docs/evidence/mowrite-m2-page-3.png` 与
`docs/evidence/mowrite-m2-screenshot-checks.txt`；M1 历史证据仍保留在
`docs/evidence/mowrite-m1.json` 与 `docs/images/mowrite-m1.png`。

## MoWrite M4 表格结构、单元格格式与写回边界

M4 在 M2 的页面表格 DTO 上建立真实可编辑模型，仍然只有 `engines/docx`
接触 `docx2html` / `pagelayout` / XML；app 与 editors 只消费
MoOffice-owned DTO、结构和格式命令结果。

### 表格 DTO、grid/row/cell/merge/covered 模型

- `MoDocTable` 带稳定 `id`（当前等于 `tbl[n]` 地址）、`rows`、`columns`、
  `grid_widths_pt`、`row_items`、`has_merged_cells`、`merged_cell_count`、
  `nested_table_count`、`editable` 与 `diagnostics`。grid 宽度来自
  `w:tblGrid/w:gridCol`；缺失或零宽列按 `w:tblW`/内容宽度回退并留下诊断，
  首次结构写回会重建合法 grid。
- `MoDocTableRow` 带 `index`、`address`、`height_pt`、`height_rule`、
  `is_header`（读取 `w:tblHeader`）、`cells`、`editable` 与行级
  `diagnostics`。行 grid 跨度与表格列数不一致时，该行保留可渲染内容并
  标注诊断，整表结构编辑转只读。
- `MoDocTableCell` 带 grid `row`/`column`、`tbl[i]/tr[j]/tc[k]` 地址、
  `grid_span`、`row_span`、`vmerge`、`covered`、origin 坐标、`merged`、
  四边 `borders`、`shading`、`horizontal_alignment`/`vertical_alignment`、
  `page_index`、页内 `rect`、cell 内 `paragraph_indexes`、`editable` 与
  `unsupported_reason`。covered cell 不重复成文本 item；`origin_cell_at`
  把点击/编辑目标归一到 origin。
- 地址与段落身份来自 `docx2html` 的 annotated 结果；目标表格自身的
  `w:tbl` XML span 由 engine 独立解析，拥有 `w:gridSpan`、`w:vMerge`、
  `w:tblGrid`、`w:trHeight`、`w:tcW`、`w:tcBorders`、`w:shd`、
  `w:jc`/`w:vAlign` 的结构语义。`pagelayout.docx::render_docx` 的
  `layout_table` / placed cell 提供真实页内矩形，因此表格按实际位置、
  列宽和行高绘制，不使用等宽占位网格。
- 表格可跨页或位于任意页。`MoDocTableItem` 只列当前页可见 cell；翻页后
  仍从该页 DTO 命中并编辑 `tbl[i]/tr[j]/tc[k]` 对应 cell。合并单元格只画
  origin 一次，covered cell 不画文本/边框，也不成为选中目标。
- 无 origin 的 continuation、竖合并跨度不一致、缺少 grid、行跨度超限或
  列数不一致都进入可读中文 `diagnostics`；文档仍打开并渲染可读部分，
  `editable=false`，结构/格式命令返回 `Unsupported` 而不是静默重写。
  嵌套表格与非矩形合并只读，并在表格/状态栏诊断中说明。

### 行列增删、列宽/行高与 grid 同步

所有结构命令只 splice 目标 `w:tbl` 片段：`apply_table_element` 用
`SplicePlan` 替换 annotated 的 table span，未修改的 ZIP part 按原 bytes
复制，不重建整份文档。每次 splice 后立即 `MoDoc::load` 并读回表格；
行数、列数、跨度或尺寸不一致时返回 `EditFailed`，不保留半成功状态。

- 在当前 cell 上方/下方插入行：按当前 grid 和跨页 merge 重建一行；
  竖合并内部插入的是同 `gridSpan` 的 `vMerge` continuation，其他位置是
  带空段落和合法 `w:tcPr` 的新 cell。行数读回后必须 +1。
- 在当前 cell 左侧/右侧插入列：每行在目标 grid 列插入空 cell；插入点
  落在既有 `gridSpan` 内时扩大该 origin 的跨度。列宽取当前列平均宽度，
  随后重建 `w:tblGrid`、每个 cell 的 `w:tcW`、`w:tblW`（dxa）和 fixed
  `w:tblLayout`。列数读回后必须 +1。
- 删除当前行/列：拒绝删除最后一行/列。删除竖合并 origin 行时，把下一行
  的 continuation 提升为 `restart`，保留剩余 origin 文本/合并；删除穿过
  合并的列时收缩 origin `gridSpan` 并同步每行 cell 数，不留下悬空 merge。
- `set_table_column_width` 接受有限正数 pt，换算 twips 后同时更新目标
  `w:gridCol` 与所有受该列影响的 cell `w:tcW`（合并 cell 宽度为跨列宽度
  之和），并更新表格总宽。读回容差 0.6 pt。
- `set_table_row_height` 把 pt 写入 `w:trHeight` 的 `w:val` 与
  `w:hRule`，至少/自动语义可 round-trip；`hRule=exact` 明确
  `Unsupported`，因为 `pagelayout@0.8.5` 忽略 exact 高度做排版，UI 将
  “固定高度”disabled 并显示原因。负数、非有限值或超出 twip 安全范围
  可读拒绝。
- 每个增删行/列、列宽或行高操作恰好形成一个 50 步有界 undo/redo 快照；
  保存/重开后结构、grid 宽度、行高和 hRule 逐项保持，重新
  `render_docx` 后页数与 cell 矩形同步更新。

### 合并/拆分与内容策略

- `merge_table_cells` 只接受表格内的非空矩形范围；非矩形、越界、单 cell
  或与既有合并冲突的范围在 mutation 前拒绝并给出可读错误。
- origin 保留左上 cell 的文本/段落/格式，写入真实 `w:gridSpan` 与
  `w:vMerge w:val="restart"`；覆盖范围内的 continuation cell 由 engine
  生成，带相同跨度但不再复制 origin 文本。
- 内容策略显式暴露在 UI：
  `KeepOrigin` 仅保留 origin 文本；`AppendText` 把其他非空 covered cell
  的段落追加到 origin，保持原段落顺序。合并前 app 显示当前策略与操作
  说明，不无提示丢文本。
- `split_table_cell` 只作用于 origin：恢复 1×1 网格，origin 文本留在左上，
  其余新 cell 为空，清理 continuation 与 merge 标记；读回
  `gridSpan=1`、`rowSpan=1`。
- covered cell 的文本/格式写回明确拒绝；app 选择 covered 时归一为 origin，
  既有 M2 cell run 文本编辑仍只写 origin，不会产生重复内容。

### 单元格格式写回与未知 OOXML 保留

- 底纹写 `w:shd`（clear/auto/solid fill），清除时移除该 child；
  边框用 `w:tcBorders` 的四边 `w:top/bottom/left/right`，至少支持
  single 线型的宽度/颜色，并可逐边 Keep/Clear/Set；水平对齐写 cell 内
  段落的 `w:jc`（左/中/右），垂直对齐写 `w:vAlign`（上/中/下）。
- 不支持的复杂/主题边框、未知 pattern 或无法定位的 cell 属性保持只读，
  在格式面板与诊断中 disabled；engine 返回 `Unsupported`，不把未写入
  的属性报告为成功。
- 每次格式命令只改目标 cell/table 的 XML child，splice 复制其他表格行/
  cell、正文、图片 media 与 rels、页眉页脚 part、显式分页符、单节
  `w:sectPr` 和未知 ZIP part。adapter 测试注入 `customXml/...` 未知 part，
  编辑后断言逐字节不变。
- 保存/重开逐项核对底纹、四边边框、水平/垂直对齐、合并跨度与 covered
  状态；再做一次保存/重开保持稳定。所有合并/拆分/格式操作各形成一个
  50 步有界 undo/redo 命令。

### pagination 与 sectPr 边界

- 任何结构、行高或格式写回都重新 `MoDoc::load` 并由 `pagelayout` 全篇
  重新分页；`MoDocPage`、cell 页内矩形和页数都来自新 layout，不使用旧页
  缓存。行高变化可能改变页数；表格跨页时每页只绘制该页可见部分，不重复
  整表，行拆分由上游 pagination 决定。
- 表格命令不触碰 body `w:sectPr` 或 story part。A4/Letter 页面尺寸/
  方向、四边 margin、header/footer distance、页眉页脚内容和显式分页符
  在表格编辑后保持；多节文档仍只读并保留所有 sectPr。
- 表格 XML 无法解析或 layout 部分失败时，adapter 保留 fallback table/
  可读诊断和其余可渲染页面，不让整份 DOCX 打开失败；对应结构编辑
  disabled。

### PDF 表格验证与 Unsupported 边界

- `export_pdf` 继续使用当前内存 `MoDoc` 的 `save()` bytes（包含未保存的
  表格结构/格式编辑）走 `render_docx → render_pdf`；失败返回
  `PdfFailed`，不写半截或空白 PDF。
- `tools/mowrite_m4_pdf_export/` 在结构/格式编辑后先 save/reopen，再从
  重开文档导出 `docs/evidence/mowrite-m4.pdf`：3 页 A4
  595.3×841.9 pts；`pdftotext` 含修改后的表头/cell 文本；
  `pdfimages` 列出现有 PNG/JPEG；`pdftoppm` 第 3 页像素检查能看到更新
  后的合并 cell、底纹、边框与列宽/行高。页眉页脚文本仍在对应页出现。
- 复杂边框/主题样式、固定行高、嵌套表格结构与非矩形 merge 在 PDF
  路径同样标为 `Unsupported`/只读并保留可读诊断；wasm-gc `docx_stub`
  保持同形 DTO/API，但 DOCX 编辑和 PDF 明确 native-only。

### 三编辑器状态隔离

MoSlide 仍是默认启动页，MoSlide/MoSheet/MoWrite 三标签共享同一 MoUI 壳
但各自持有 document/DTO、selection、dirty、draft 与 50 步历史。MoWrite
M4 的 selected table/cell、结构/格式折叠面板、列宽/行高 draft 与 hRule、
merge anchor/内容策略只存在 `WriteState`，不会进入 MoSlide 的 Model 顶层
或 MoSheet 的 `SheetState`。切换表格/cell/页面、保存、结构/格式命令与
undo/redo 前先提交 pending run 编辑；55 次 mutation 只保留最近 50 个
快照。M5 的 find query/选项/命中/替换计数/stats 面板与页码 draft 也只
存在 `WriteState`，不进入 MoSlide 的 Model 顶层或 MoSheet 的
`SheetState`。MoSlide M0–M5、MoSheet M0–M5、MoWrite M0–M5 的既有测试
继续作为回归门禁。

## MoWrite M5 文档级查找替换、CJK 统计与跨页导航

M5 仍以 `engines/docx` 为唯一上游边界。开工 spike 通过现有 DTO 与 command
确认了以下事实：

1. `MoDocParagraph.plain_text` 与逐 `MoDocRun.text` 可稳定组成正文段落/
   表格 cell 的搜索源；段落/run/cell 地址来自 mutation-safe annotated
   DTO，表格 cell 段落仍是普通 `p[i]`，同时可由 `cell_for_paragraph`
   反查 `tbl[i]/tr[j]/tc[k]`。
2. `replace_run_text` 的 source-pinned splice 只改目标 run 的 `w:t`，
   未编辑 run 属性、table XML、header/footer parts、显式分页符、单节
   `w:sectPr` 与其他 ZIP part 按原 bytes 保留；替换后重新 load/reflow，
   保存/重开可复核文本与保留格式。
3. `MoDocParagraph` 只直接知道首所在页；跨页 hit 必须查
   `MoDocPage.items` 中真实 `MoDocTextItem` 的 `paragraph_index` /
   `run_index` 回映。映射顺序为页面顺序 + 页面内真实 text item 顺序；
   首受影响 run 未出现在任何页面时退回 `page_for_paragraph` 首页。
4. 文本切片使用 `String.to_array()` 的 Unicode 标量索引，不用 UTF-8
   byte offset；CJK 与 emoji 不会出现半字符。保存仍是现有 DOCX engine
   byte path，不新增第二套 writer。

### 查找 DTO、顺序与页面映射

- `MoWriteFindScope::{Document, Selection}` 与
  `MoWriteFindOptions{query, replacement, match_case, whole_word, scope,
  scope_paragraph, include_tables}` 定义在 engine；app/editors 不接触
  docx2html/pagelayout/OOXML。
- `MoWriteFindHit` 携带 `paragraph_index`、稳定 `paragraph_address`、
  `run_start`/`run_end`、Unicode `start_char`/`length_chars`、匹配文本、
  `page_index`、table/cell/row/column 地址、`replaceable`、`special` 与
  `diagnostic`。`MoWriteFindSummary` 携带 hits、hit count、current index、
  replacement count 与 unmatched reason。
- `find_text` 遍历 annotated 文档顺序：正文段落按段落索引，段内按
  run 文本拼接，表格 cell 的段落排在表格真实位置之后；同一表格内按
  行优先 cell 顺序。这个顺序由测试固定，不使用页面坐标重新排序，因此
  跨页/同页 hit 顺序一致。
- 从当前选区开始：下一处找同段落更大 `start_char` 或后续段落，上一处
  反向；末尾/开头 wrap。当前 app 的选区是段落/run 地址，run 起点作为
  搜索起点，不在 run 内维护独立文本光标。
- 大小写开关关闭时使用 ASCII 大小写折叠（CJK/emoji 不受影响），开启时
  按 code point 精确比较。整词只对纯 ASCII 字母/数字/下划线 query 应用
  ASCII 词边界；CJK 无空格边界时整词明确等于子串匹配，并在 UI/测试中
  固定该规则，不伪装成 Unicode regex word boundary。
- 页眉页脚、公式、文本框与不可见 XML 字段不在正文搜索范围。表格 cell
  默认包含，可显式排除；选区范围把搜索锁定到当前段落/cell，空选区给出
  可读中文原因。无 query/无匹配也返回 `unmatched_reason`，不伪造 hit。

### 替换 splice、格式与 undo

- `replace_text_range` 校验段落/cell 可编辑性与标量范围，定位所有与命中
  相交的直接 run，按 run 逆序调用 `replace_run_text`，避免前面 run 的
  文本变化影响后续索引。一次替换只在 app 接收全部成功 splice 后发布新
  `MoDoc`；中途失败时原 DTO 不变，因此不会留下半截文档。
- 单 run 命中完整保留该 run 格式。跨 run 命中把 replacement 写入首个
  受影响 run，保留其格式；后续覆盖 run 保留容器但清空被覆盖文本。这是
  明确限制：M5 不做跨 run 字符级格式重建，不把首 run 格式复制给整个
  replacement，也不删除 run 容器。UI/README 显示该边界。
- 替换当前与替换全部各自只 push 一个 50 步有界 undo 快照；替换完成后
  用同一 options 重新查找，下一次查找能找到新文本或显示剩余/无匹配。
  重复替换、replacement 与命中相同、不可替换 hit 与 pending edit 状态
  都不写文档、不增长历史。替换全部预先过滤不可替换 hit 并显示 skipped
  计数；替换失败保留原文档和可读错误。
- 查找、下一处/上一处、页跳转、字数统计与高亮只读，不 dirty、不入
  undo；替换/撤销/重做会通过现有 `MoWrite` history 路径刷新 find hits。
  未命中段落、表格结构、分页、页眉页脚、页面设置与其他 ZIP part 不被
  替换 splice 触及。

### 字数统计与页码导航

`MoWriteTextStats` 在 adapter `make_document` 时由已构建的 paragraphs、
tables 与 pages 计算并缓存在 `MoDoc` 内；每次编辑/替换/undo/redo 后
重新 load，因此统计与当前 DTO 同步。规则固定为：

- `characters == unicode_scalars`：按 Unicode 标量计数，CJK/emoji 各按
  一个标量计；不使用 UTF-16 code unit 或 UTF-8 byte。
- CJK Han 统计范围是 `U+3400–U+4DBF`、`U+4E00–U+9FFF`、
  `U+F900–U+FAFF`、`U+20000–U+2EBEF`；每个汉字同时计一个 word unit。
- 连续 ASCII 字母/数字/下划线计一个 word；其他标点/空格分隔 word。
  `words` 是上述 CJK 汉字单位与 ASCII word run 的总和。
- `paragraphs` 是正文 + 表格 cell 段落数，`tables` 是真实表格数，
  `pages` 是 `pagelayout` 当前页数。页眉页脚、furniture、不可见 XML
  字段不进入统计，因此不会把页眉文本重复计入正文。

状态栏在宽屏显示完整统计，720×480 使用 `字/汉/页` 紧凑摘要；完整
字符/汉字/词/标量/段落/表格/页数放在可展开的字数面板。页码输入和
上一页/下一页使用现有页面选择命令，跨页查找自动同步页索引、段落/cell
选择与滚动偏移；跳转本身不写文档、不入 undo。

### UI、fixture 与 wasm-gc 边界

- 工具栏“查找”“字数”均在 `Msg`/`update` 路径上，默认关闭，`Ctrl/Cmd+F`
  打开查找。面板是画布上的浮层/自身 `ScrollView`，不挤压纸张；窄窗口
  不把正文区压到不可用。输入框、选项、按钮、命中高亮、disabled 与
  错误态复用 `app/ui_theme.mbt` tokens；命中高亮读取真实页面
  `text_rect`，按 run 范围绘制，不从文本长度推算假坐标。
- `fixtures/mooffice-mowrite-m5.docx` 是检查入真实 DOCX：3 页，含中英文/
  CJK、大小写/整词/子串/emoji、正文与表格同一词、跨段落重复词、M3 六条
  header/footer story、A4 portrait、两个显式 page break 与保留的 4×4
  表格。fixture 统计固定为 445 characters / 220 Han / 245 words /
  25 paragraphs / 1 table / 3 pages。
- `tools/screenshot_mowrite_m5/` 只经公开 `Msg`/`update` 加载 fixture 并
  生成 find/replace/stats/narrow 四张真实 Skia 截图；原始 JSON、尺寸、
  SHA-256、OCR/语义检查与 inspect-only 警告在
  `docs/evidence/mowrite-m5*.json` / `.txt` 中记录。
- `engines/docx_stub/` 为 wasm-gc 提供同形 find/stats DTO/API；搜索与
  统计可读，DOCX replacement/save 明确返回 native-only 错误，不伪装
  splice 成功。wasm-gc check 覆盖 DTO/app 外壳；native 八包测试覆盖真实
  DOCX round-trip。
- 已知限制：不做跨文档/正则搜索、公式/页眉页脚/文本框搜索、批注/修订/
  协作；高亮为 run 粒度，跨 run replacement 只保留
  首 run 格式；Unicode 大小写折叠仅保证 ASCII，CJK 整词按子串规则；
  wasm-gc 替换 native-only。所有降级均在 UI/README 可见且测试固定。

## MoWrite header/footer story 与 furniture 映射

M3 的页眉页脚读取同时使用 `docx2html` 的 mutation-safe 注解与
`pagelayout.docx` 的 document/furniture 模型：

1. `@pagelayout/docx::read_docx` 返回 `DocxDocument`，其中
   `furniture : PageFurniture`、`furniture_refs : FurnitureRefs`、
   `section : SectionProps` 与 `unsupported`。M3 读取默认、首页、偶数页
   六条 story：`header` / `footer` / `first_header` / `first_footer` /
   `even_header` / `even_footer`，同时读取 `title_page` 与
   `even_and_odd` 渲染开关。
2. 注解结果的 final `SectionProps` 给出 header/footer `SectionRef`
   （variant/default/first/even）；ref 的 `part` 索引进 `annotated.result()
   .headers` / `.footers`，得到真实 part 名与 `HeaderFooterPart`。
   引用存在但 part 缺失、part 损坏、只有表格/图片无段落、或定义了
   first/even story 却没有 `w:titlePg` / `w:evenAndOddHeaders` 时，
   `MoHeaderFooter.present` 与 `diagnostic` 分开表达，不把空 story 伪装成
   存在，也不让整份文档打开失败。
3. `story_plain_paragraphs` 只收集 story body 的直接段落，
   `MoHeaderFooter.paragraphs` 每项对应一个 story 段落；页眉页脚不进入
   正文 `MoDoc.paragraphs` 列表。没有引用时 `present=false`，UI 显示
   “当前文档无页眉/页脚”；存在但为空时保持 `present=true` 与空文本，
   两者语义不同。
4. `@pagelayout/docx::render_docx(Bytes)` 把每页 furniture 渲染进
   `PageModel` 的 page items。适配器原样把这些 items 放入
   `MoDocPage.items`，因此 header/footer 文本、表格与图片可与正文一起
   DTO-only 绘制，页眉页脚区域由 pagelayout 的 section 几何决定，不占用
   正文内容区。`MoDocPage` 不新增伪造的“header paragraph”；正文 text
   run 仍回映 `paragraph_index`/`run_index`，furniture run 不参与正文回映。
5. 某条 story part 损坏时，`MoDoc::load` 捕获上游 layout 错误，生成一份
   只把 `word/header*.xml` / `word/footer*.xml` 替换为空根节点的临时
   archive 重新 layout：正文仍分页/打开，`furniture_degraded=true`，
   对应 DTO 保留 `present` 与可读 diagnostic，编辑入口 disabled。原
   `source_bytes` 仍是未清理的源文件，保存不会静默丢弃原 header/footer
   part。

编辑写回走目标 story part 的 XML splice，而不是重建整份 DOCX：

- `edit_header_footer(kind, variant, paragraphs)` 要求提交的段数与现有
  story 段数一致（M3 只替换现有段落，不新增/删除 story 段落）。
- 对每个 `w:p`，收集其全部 `w:t`；第一个 text node 写入目标纯文本，后续
  text node 清空，保留第一个 run 的 `w:rPr`、段落 `w:pPr`、其他 run、
  表格、图片、关系和未知 part。没有 `w:t` 的段落会在段落内插入一个新的
  text run，或展开 self-closing `w:p`。
- 修改后立即 `MoDoc::load` 读回，逐段比对；不一致则报
  `EditFailed`，不返回半成功文档。输入空字符串表示清空该 story 文本；
  不存在的 story 明确拒绝，不从零新建 part。
- app 的 header/footer 编辑先提交 pending body edit，提交/保存/切页/
  undo/redo 前都会先提交 header/footer draft；一次提交只 push 一个 50 步
  有界历史快照。首页/偶数变体 M3 至少可读、可渲染；若存在且可编辑，
  与默认 story 使用同一 splice/round-trip 路径。

## MoWrite 显式分页符与自动分页边界

M3 把“用户插入/可删除的显式分页符”与“pagelayout 自动分页”严格分开：

1. `collect_page_breaks` 只在正文直接段落（非 table cell）的
   `paragraph_span` 内扫描真实的 `<w:br w:type="page"/>` 空元素。扫描器
   按完整属性解析 `w:type="page"`，并忽略不同名的
   `w:lastRenderedPageBreak`（Word 的渲染缓存，不是用户分页符）。
2. 每个匹配产生 `MoPageBreak { paragraph_index, anchor_address,
   ordinal, kind: Explicit }`；`ordinal` 是同一段内第几个显式 break。
   自动分页只影响 `MoDocPage` 数量和 glyph 坐标，不产生 `MoPageBreak`，
   因此 UI 不会提供删除自动分页的入口。
3. `insert_page_break_after(paragraph_index)` 通过
   `insert_page_break_before_paragraph_close` 在目标段落 `</w:p>` 前插入
   `<w:r><w:br w:type="page"/></w:r>`，立即重新 load/分页并读回 break
   数量；app 选中新 break，保存/重开仍是显式 break。
4. `delete_page_break(paragraph_index, ordinal)` 重新定位该段落内第
   ordinal 个显式 `<w:br w:type="page"/>` 字节区间并删除，不删除其他 run
   文本或 run 属性；删除后内容回流，页数/break 数重新计算。app 可选中
   rail 中的 break 后删除，未选中时删除当前段落末尾的 break。
5. break 不渲染为可见字符；pagelayout 在 break 后另起一页。M2 表格/
   图片/段落编辑共用同一 splice 与重新 load 路径；分页符在正文段落中插入，
   不改表格 XML，因此不切断既有表格行 pagination。

## MoWrite 单节 sectPr 写回与多节保留

页面设置读取 final body `w:sectPr` 对应的 `SectionProps`：

- page width/height 由 pt 读入，A4（595.3×841.9 pt，对应 11906×16838
  twip）与 Letter（612×792 pt，12240×15840 twip）在容差内识别，
  其他尺寸为 `Custom`；宽高关系决定 Portrait/Landscape。
- 四边 margin 与 header/footer distance 从 pt 暴露到 `MoPageSetup`。
  `pages`/`w:pgSz`/`w:pgMar` 的 twip 值只在 engine 内以
  `pt_to_twips` 安全换算（0.5 pt 容差/合法范围校验），app 不接触 twip
  或 XML。
- `annotated.result().sections.length()` > 1 时 `multi_section=true`、
  `section_count` 为真实节数、`editable=false`。UI 显示多节只读诊断，
  不静默只改第一节；保存仍是源字节，所有原 `w:sectPr` 保留。
- 只有单节且存在可直接写回的 final body `w:sectPr` 时
  `set_page_setup` 才执行：`patch_page_setup_bytes` 只更新该 sectPr 的
  `w:pgSz`（`w:w`/`w:h`/`w:orient`）与 `w:pgMar`
  （top/right/bottom/left/header/footer），其他子元素（columns、docGrid、
  header/footer refs、unknown children）和其余 package 字节原样保留。
  写回后立即 `MoDoc::load` 校验尺寸、方向、margin、header/footer
  全部读回一致；非法值/无 sectPr/多节明确拒绝或 disabled。
- app 的 paper/orientation 按钮和 pt 输入先更新 draft，应用时校验并对
  非法数字显示可读错误；一次应用只形成一个 undo 快照，保存/重开后
  DTO 数值逐项一致。页面设置修改立即重新分页，PDF 页尺寸随 `w:pgSz`
  变化。

## MoWrite PDF furniture 验证

`MoDoc::export_pdf` 的 native seam 继续是
`save() bytes → pagelayout render_docx → pagelayout.pdf.render_pdf`。
M3 fixture/证据用 `tools/mowrite_m3_pdf_export/` 先 load、save、reopen，
再从重开的 `MoDoc` 导出，确保 PDF 使用持久化后的 header/footer、break、
table 与 media 状态：

- 默认 A4 portrait 输出 `docs/evidence/mowrite-m3.pdf`。`pdfinfo` 为
  3 页、595.3×841.9 pts；`pdftotext` 每页分别出现
  `MoOffice 首页机密/首页内部文档`、
  `MoOffice 偶数页机密/偶数页内部文档`、`MoOffice 机密/内部文档`，
  proof titlePage/evenAndOdd/default 规则。
- `pdfimages -list` 在第 3 页列出真实 240×135 PNG（带 smask）与
  240×135 JPEG；`pdftoppm` 第 2/3 页 PNG 的像素检查确认表格边框与
  图片原始橙/蓝/绿色不是占位色块，header/footer 带独立墨迹区域。
- 同一工具再从重开文档应用 `Letter Landscape` + 54 pt margins +
  24 pt header/footer，导出
  `docs/evidence/mowrite-m3-letter-landscape.pdf`；`pdfinfo` 为
  792×612 pts，`pdftotext` 仍按页包含正确 furniture，证明页面设置写回
  与 PDF 页尺寸/reflow 一致。
- 若某页 furniture 缺失，fixture builder 在生成时逐页断言文本存在并
  以 `BuildFailed` 报告具体页/变体；证据工具若 layout/PDF 失败会打印
  可读错误且不写半截 PDF。wasm-gc 仍使用同形 `docx_stub`，PDF 明确
  native-only。

## MoSheet DTO、范围选择与虚拟网格

`engines/xlsx` 把 workbook 转成 sparse `Map[String, MoCell]`，以 A1 reference
为 key；`MoSheet` 使用 XLSX 最大范围 1,048,576 行 × 16,384 列，不为空 cell
创建对象。读取时通过 public `rows()` / `columns()` 遍历实际使用的行列，并用
`get_cell`、`get_cell_formula`、`get_cell_value_raw`、`get_cell_style` 与
`calc_cell_typed` 构造 DTO。`MoCell.value` 是 typed 值（空白/文本/数值/布尔/
公式），`raw` 保留用户输入，`formula` 保留不带前导 `=` 的公式文本；空白但有
显式样式的 cell 仍存在，因此 cut 不会把目标格式一起丢掉。

### 范围选择与命中模型

`SheetState` 同时保存 `anchor_row/anchor_col` 与 `selected_row/selected_col`。
anchor 是拖动/Shift 扩展的固定端，selected 是 active cell；两者顺序任意。
`range_bounds` 在每次绘制、状态栏更新和 clipboard capture 前规范化成
first/last row/column，所以 anchor 在右下角时地址仍是合法左上到右下，active
cell 仍是 selected 的坐标。`range_address` 单 cell 输出 `B2`，矩形输出
`B2:D6`；`range_size_label` 输出 `5×3`（行数×列数）。

`editors/mosheet` 的纯函数共同使用 `SheetMetrics`：

- `SheetMetrics` 从 DTO 的稀疏 row_heights/col_widths 构建按 index 排序的
  entries 与 delta prefix；`row_top` / `col_left` / `row_at` / `col_at` 用
  二分查找，默认尺寸路径保持 O(1)，不 materialize 百万行。
- `cell_rect_with` / `hit_test_cell_with` / `visible_range_with` /
  `ensure_visible_with` / `clamp_scroll_with` 使用同一套 metrics，所以命中、
  绘制、滚动与选中可见性不会因 resize 使用不同坐标系。
- 一个 `measured_canvas` 仍只循环可见 first..last row/column；选中范围是
  overlay，不写 workbook，也不为每个 cell 建长期 View。active cell 用明显边框
  与 handle 标出，范围内绘制半透明高亮，行/列头按范围边界高亮。
- pointer Down 在范围外命中 cell 时设置 anchor 和 active；Move 更新 active 形成
  拖动范围；Shift+click 保留 anchor 并移动 active；方向键移动 active，Shift+
  方向键扩展 active。开始编辑、切换 sheet/doc 或保存前提交 pending edit，
  范围变化本身不 push undo。

### 行列尺寸

mbtexcel 的行高单位是 **pt**，列宽单位是 **Excel 字符数**；适配器原样保存这两个
单位，不做“字符 = pt”的猜测。app 侧 clamp 为 12–375 pt 与 2.5–62.5 字符；
grid 换算为 `point * 4/3 * zoom` 与 `chars * 8 * zoom` 像素，再 clamp 到
16–500 px（行）与 20–500 px（列）。zoom 保持 0.5×–2.5×。列头/行头边界 5px
内有 resize hit，pointer Move 实时更新 workbook 和 metrics，pointer Up 才把
拖动开始时的字节快照 push 到有界 50 步历史；未改变尺寸不 push。

显式尺寸写入 worksheet dimension，保存后重新 load 时恢复为相同 pt/字符值；
未设置的行列继续使用 `SheetPropsOptions` 的默认行高/默认字符宽。app 的
`SheetSetRowHeight` / `SheetSetColWidth` 只改单行/单列，不做批量 resize。

### 剪贴板矩阵、TSV 与粘贴边界

`SheetClipboard` 是 app 的进程内矩阵：每一行都保留 `MoCellValue`，因此空值也
占位，字符串/数值/布尔/公式类型不经过显示文本再解析。copy 生成矩阵和同一矩阵
的 TSV 文本；Linux native entrypoint 通过 `ClipboardBridge` 写入系统剪贴板。
bridge 存在且 `available()` 为真时状态栏标示“系统 TSV + 应用内矩阵”；真实
write/read 失败会把可读错误附在状态/错误中，不伪装成功。bridge 缺失时显示
“仅应用内剪贴板”。macOS/Windows/wasm-gc 当前没有注入 bridge，offscreen 截图
也没有窗口剪贴板上文，均不声明跨应用能力。

cut 先 capture 矩阵，再在一个命令内清空源范围并 push 一次 undo snapshot；
之后的 paste 是另一个 undo 命令。paste 以 active cell 为左上角；若当前矩形
与矩阵尺寸完全相同，则从选择范围的左上角填满目标范围，否则从 active cell
展开。超过工作表最大行列的部分按边界裁剪，状态栏报告裁剪后的目标地址。
矩阵不复制样式；写入值和公式时沿用目标 cell 的 style id，所以粘贴不会意外
清掉目标格式。

公式以原始文本进入矩阵，例如 `=SUM(A1:A3)`，粘贴后仍是同样的公式字符串；
M1 **不做相对引用翻译**，状态栏在含公式的粘贴后明确提示。系统 TSV 路径会按
`=` 前缀、TRUE/FALSE、数字和普通文本重新构造 typed 值，但 TSV 本身无法表达
进程内矩阵的空值占位之外的样式信息；跨应用能力只承诺文本层。

### 样式 DTO 与上游 Style 映射

适配器读取原始 style id，`style_summary` 抽出 M1 可见子集：bold、italic、
font_size_pt、font_family、font_color_hex、fill_hex、horizontal align、
has_border、number_format 与 style_id。`set_style_range` 对范围内每个 cell 取
其当前 style id，用 `workbook.get_style(id)` 重建完整上游 `@xlsx.Style`，再只
替换目标属性：

- Bold/Italic/FontSize/FontColor 复制未修改的 Font 字段（strike、underline、
  charset、scheme、family、theme color 等）；
- FillColor 只替换 Fill；
- HorizontalAlign 只替换 Alignment.horizontal，保留 vertical、wrap、rotation
  等剩余字段。

同一原始 style id 在一个范围命令内通过 cache 复用新 id，避免每格重复 add_style。
工具栏比较 active cell 与范围内已知属性，混合时显示“混合（活动单元格：…）”，
但应用命令会把该属性统一写入全范围。边框、数字格式、字体族、垂直对齐等未编辑
组件依赖上述 struct-copy 与上游保存保留；M1 只承诺六个基础属性的保存回开。

### 保存、重开与历史

`set_cell` 先判断 `=` 前缀：公式通过 `Worksheet::set_cell_formula` 写入，普通值
按 bool / number / text 选择 mbtexcel setter；`set_range` 等价地逐格调用
`write_typed_value`，支持字符串、数值、布尔、公式与空白。公式网格值来自
`calc_cell_typed`，无法计算时显示 raw formula/value，不伪造结果。

每次 cell 编辑、paste/cut、格式命令、尺寸命令或 resize 结束前，app 都用当前
workbook `save()` 取得字节快照，成功后 push 到有界 50 步 undo 并清空 redo；
undo/redo 重新 `MoWorkbook::load(snapshot)`，保留 sheet 选择并 refresh 编辑
draft。保存走 mbtexcel `write`，CLI 文档写回来源路径，demo 写
`mosheet-demo-edited.xlsx`。round-trip 只保证 MoOffice DTO 显式建模的值、公式、
M1 样式子集、显式行列尺寸与 merged range 在 mbtexcel 能保留的范围内恢复；
未知 XLSX part 仍受上游 OOXML 模型限制，不声明完整 Excel fidelity。

## MoSheet M2 公式依赖、缓存与重算边界

### 打开、依赖与新鲜求值

`MoWorkbook::load` 仍只通过 public `rows()` / `columns()` 构造实际使用的 cell，
不会 materialize 1,048,576 × 16,384 的空格。公式 cell 同时保留 raw
`"=..."`、formula 文本、XLSX cached text 和可选的 `MoCalcError`；DTO 构造时
若 formula 未变则复用上一份 `display`，否则先用 cached text 作为临时回退，随后
`make_workbook` 调用 `recalculate_all()` 做统一新鲜求值。这样 load 不需要对
每个公式做一次无界预求值，重算预算集中在有上限的 recalc pass。

`recalculate_with_limit(limit)` 遍历每个 sheet 的 sparse cells，只对
`kind=Formula` 的 cell 调用 `evaluate_formula`：

1. `calc_cell_typed(sheet, reference)` 是值的来源。实测支持同表链式引用
   （`A3=SUM(A1:A2)`、`B1=A3*2`）、绝对引用（`$A$3`）与基础跨表引用
   （`'计算'!A3+1`、`'计算'!$A$3+2`）。跨表引用使用 mbtexcel 的 sheet name
   解析；中文表名按 OOXML 惯例加单引号。
2. `calc_cell_value(sheet, reference)` 只用于数值格式后的显示文本；当上游
   不返回格式化文本时回退到 typed value 的 `to_string`。
3. 上游 `CellValue::Error(code)` 通过 `calc_error_for_code` 映射为
   `MoCalcError { code, message, cycle }`。`#CALC!` 是 mbtexcel 的循环/计算
   信号，DTO 映射为可读 `#CYCLE!` 并设 `cycle=true`；`#DIV/0!`、`#REF!`、
   `#NAME?`、`#VALUE!`、`#NUM!`、`#N/A` 都带中文 message。结构/解析异常
   映射为 `#ERROR!`。错误 cell 仍是 `MoCellKind::Formula`，所以公式栏仍能
   显示和编辑原始公式。
4. 当前 M2 没有独立依赖图；任何内容/公式编辑走
   `refresh_sheet` + `recalculate_all()` 的**全工作簿、仅使用范围**重算。
   这是正确性优先实现：同表链式与跨表依赖都会立即更新，代价是每次编辑最多
   扫描已使用公式而不是整张表。M2 不承诺上游未验证函数、3D 引用或外部工作簿
   链接。

### cached value 与显示值

`MoCell` 把五类文本分开：

- `raw`：用户输入文本；公式 cell 为带 `=` 的原始公式。
- `formula`：去掉前导 `=` 的公式文本，供公式栏/编辑草稿使用。
- `display`：新鲜、未格式化的计算值或错误 code。
- `formatted_display`：应用 number format 后的网格文本；非公式数值来自
  `get_cell_value`，公式数值来自 `calc_cell_value`。
- `cached_display`：XLSX 中已有的 cached value，只作诊断与临时回退。

新鲜求值永远覆盖缓存：fixture `汇总!E2='计算'!A1+100` 的 cached 是 `999`，
load 后 `display/formatted_display` 是 `102`，而 `cached_display` 仍是
`Some("999")`。网格只读 `formatted_display`；公式栏、cell 编辑框和草稿只读
`raw`/`formula`，不会把“1,234.50”当成用户值再写回。

保存前 `sync_formula_caches` 对每个公式再做一次新鲜求值，并调用
`Worksheet::set_cell_formula(reference, formula, value=display_or_error)` 写回
cached value；随后 `@mbtexcel.write` 序列化。重新打开仍会 fresh recalc，因此
formula 与 cached value 同时 round-trip，旧缓存不会重新变成显示值。保存/重开
以及 undo/redo 都以完整 workbook bytes 快照为边界；undo 后的 load 会重新刷新
所有显示值，不会保留脏缓存。

### 数字格式映射

UI 只看到 `MoNumberFormat`，映射集中在 `engines/xlsx/style_with_number_format`：

| DTO | 上游写入 | 显示示例 |
| --- | --- | --- |
| `General` | custom code `General` | `1234.5` |
| `Fixed2` | builtin id `2` | `1234.50` |
| `Percent2` | builtin id `10` | `12.34%` |
| `CurrencyYen` | custom `"¥"#,##0.00` | `¥1,234.50` |
| `CurrencyDollar` | custom `"$"#,##0.00` | `$1,234.50` |
| `Builtin(id)` | builtin id passthrough | 上游定义 |
| `Custom(code)` | custom code passthrough | 上游定义 |

`set_number_format_range` 先对范围内每个 cell 读取当前 style id，用
`workbook.get_style(id)` 重建**完整** `@xlsx.Style`，再只替换 number format；
同一旧 style id 在一个 range 命令内通过 cache 复用新 style id。因此 M1 的
bold/italic/font_size/font_color/fill/align/border/font family 等未编辑组件
随 struct copy 保留。写入后用 `refresh_sheet` + `recalculate_all` 刷新
`formatted_display`。

格式只应用到普通数值 cell 和求值为数值的公式 cell；text、bool、空白和公式
错误值不会被格式化，错误 cell 继续显示 `#DIV/0!`/`#CYCLE!` 等原 code。空
cell 可以接收 number format（作为后续输入的格式），但不会因此变成可见文本。
工具栏比较范围内 `number_format_kind`（与 M1 一样最多检查 1024 个 cell），
混合时显示“混合”，应用后统一。每次应用是一个 undo snapshot；撤销恢复原
格式与显示文本，重做重新应用。

M2 的 UI 只承诺上述五类格式；`Builtin`/`Custom` DTO 为读取既有 XLSX 的
passthrough 保留，不提供任意 custom format 编辑器。公式栏与编辑框始终显示
原始值/公式，网格才显示格式化文本。

### 工作表生命周期与公式引用边界

`MoSheet` 带 workbook 顺序 `index` 与稀疏 `used_range`。所有生命周期命令都
先在 app 层 `workbook.save()` 取字节快照，成功后 push 一个 undo snapshot：

- **新增**：`add_sheet(name)` 校验空名、31 字符上限、非法字符
  `: \ / ? * [ ]` 与首尾单引号，再检查大小写精确重名；通过
  `Workbook::add_sheet` 插入，`set_active_sheet` 选中新表，最后
  `rebuild_workbook()` 重新构造全部 DTO 并重算。`add_sheet_default()` 从
  `Sheet{sheet_count+1}` 开始，冲突时递增，保证 `Sheet2`/`Sheet4` 等默认名
  唯一。
- **重命名**：同样校验名称；同名是 no-op。若
  `sheet_name_in_formulas(old_name)` 发现任何公式引用该表（扫描未加引号的
  `name!`、quoted `'name'!` 与公式字符串），命令**明确拒绝**并返回可读
  “仍有公式引用”错误。M2 没有公式引用重写 API，因此宁可不改，也不静默产生
  `#REF!`。未被引用的表通过 `Workbook::set_sheet_name` 更新并 rebuild。
- **删除**：只剩一个 sheet 时明确拒绝；否则 `Workbook::delete_sheet`。
  active index 规则为：删除 active 之前的表则前移一位；删除 active 本身则
  选择原位置的下一表（若已是最后一表则选前一表）；删除 active 之后的表保持
  不变。随后 `set_active_sheet` 并 rebuild。所有 DTO 与显示缓存随 rebuild +
  recalc 失效。
- **切换**：`SelectSheet` 调用 `workbook.set_active_sheet(index)` 以持久化
  active 表，只更新 selection/viewport，不 push undo。

保存/重开后名称、顺序、active sheet 和数据都由 mbtexcel 模型恢复。引用保护
是 M2 的明确边界：允许安全重命名；若被引用则拒绝而不是部分更新引用。

### 重算性能上限

`mo_recalc_formula_limit = 4096` 是每个 recalc pass 的硬上限。
`recalculate_with_limit(limit)` 逐 formula cell 计数，`evaluated_count`
达到上限后仍继续统计 `formula_count`，但不再求值，改把剩余公式写成
`#LIMIT!` 并设 `limit_hit=true`；返回的 `MoRecalcInfo` 同时记录
`cycle_count`/`error_count`。状态栏显示
`重算 evaluated/formula 个公式（达到上限 4096）`，失败公式不会静默为空。

性能边界：

- 只遍历 `MoSheet.cells` 的 sparse map 与实际使用的行列，不为空格建对象；
  `used_range` 也只从现有 cell 计算。
- load 与 refresh 不额外做无界公式预求值；新鲜求值集中在有上限的 recalc。
- 重算同步执行；4096 上限用于为异常/对抗性工作簿提供最坏情况边界，不声称
  对超大工作簿做后台或增量重算。
- 因 Map 遍历顺序不是公式依赖顺序，超过上限时具体哪些公式得到 `#LIMIT!`
  不保证；正常使用范围在上限内时结果完整。依赖图的细粒度失效是后续里程碑，
  不是 M2 已承诺能力。

## MoSheet M5 查找替换、矩形排序与视图筛选

### API spike、DTO 与唯一上游边界

M5 开工时用 native fixture 测试确认 `MoSheet.used_range`、`cell_at`、
`cell.edit_text()`、`get_cell_style`、`cell_at(..., row, col)` 以及
`Worksheet::set_cell_style` 可跨 public API 使用；`MoWorkbook::set_cell_value`
写回后仍保留目标 style id/数字格式，M2 的 `refresh_sheet` +
`recalculate_all` 能刷新公式显示。M5 没有把上游 cell/style/row 类型暴露给
app/editors；engine 新增的跨包形状是：

```text
MoFindOptions { query, replacement, match_case, whole_cell, scope, include_formulas }
MoFindResult  { address, match_text, display_text, formula_text, is_formula,
                replaceable, diagnostic }
MoReplaceSummary { matched_count, replaced_count, skipped_count, diagnostic }
MoSortSpec { range, key_col, ascending, has_header, type_ordering }
MoFilterValue { display_text, value_type, unique_count }
MoFilterState { header_row, column, allowed_values, matching_rows, hidden_rows,
                active, diagnostic }
```

`FindCurrentSheet` 使用 used range，`FindCurrentSelection(range)` 使用当前
规范化矩形选区；空 used range 或越界选区返回空结果/可读错误，不创建全表
长期 view。`engines/xlsx_stub` 同步相同 DTO/API 形状，命令明确返回
native-only。

### 查找命中与显示值/公式边界

默认 `find_all/find_next/find_previous` 搜索 `formatted_display`，所以用户
看到的是数字格式后的文本、布尔 `TRUE/FALSE` 或公式结果。启用
`include_formulas` 后同时搜索原始公式文本（`edit_text()`，通常带前导
`=`），但 `MoFindResult` 仍分开保存 `match_text`、`display_text` 和
`formula_text`；结果面板/状态栏据此标明“公式”而不是把公式源码塞进显示值。
查找从 active cell 按 row-major 严格向后；到末尾 wrap 到结果首项，上一处
对称处理。查找本身不写 workbook、不 dirty、不 push history，关闭面板只
改变 M5 UI 开合和提示。

公式 cell 的 `replaceable` 不是“只要显示值命中就为真”：必须启用
`include_formulas`、替换值是以 `=` 开头且非空的合法公式文本，并且原始公式
文本本身包含 query；显示值命中但源码不含 query 时明确标为不可替换并给出
“仅显示值匹配”诊断。这样不会把 `ALPHA` 的公式缓存值伪装成 `=ALPHA`。

### 替换、重算与历史

普通 cell 使用替换后的显示文本：原 cell 是数值且文本可解析为数字时保持
`MoValueNumber` 类型，否则写文本；布尔 cell 的 `TRUE/FALSE` 保持布尔，
其他文本写文本。公式 cell 只在上述合法公式路径下调用
`set_cell_value(MoValueFormula(...))` 并立即 refresh/recalculate；公式命中
但不可安全替换时返回 `skipped_count=1` 和中文诊断，原公式不变。

写回复用目标 cell 的原 style id/数字格式；M5 测试在 `B2` 上验证
`Fixed2`、批注/验证保留，保存/重开后数值、公式显示和结构仍一致。
`replace_at` 成功替换时 app push 修改前的 workbook bytes；`replace_all`
只 push 一个 snapshot，替换一个/全部各算一个 undo 命令，历史仍由
`push_bounded` 限制为 50 步。无匹配/全部跳过不增加历史。M5 替换全部是
同步命令，UI 以 matched/replaced/skipped 计数和诊断反馈结果，不提供逐格
进度条。

### 排序 range、header、stable compare 与拒绝

`sort_range(sheet, spec)` 先验证 range 在工作表内、至少 2 行 2 列、key_col
在 range 的列范围内；然后扫描范围内是否有公式、与 merge/validation 相交、
comment cell 落在范围内。任一结构命中都在任何写入前抛可读 `EditFailed`，
因此调用失败不会留下半排序数据。`has_header=true` 时首行固定，不参与
排序；`has_header=false` 时首行也按 key 排序。

每个待排序源行保存 `Array[MoCellValue]`、`Array[Int32?]` style id 和原始
row index。比较 rank 为数值 0、文本 1、布尔 2、空白 3（降序取反，所以空白
降序在最前）；同 rank 按数值/字符串/布尔比较，完全相同则比较原始 row
index，保证同值稳定。写回时逐格 `write_typed_value`（空值也写 empty）并
调用 `Worksheet::set_cell_style` 搬移目标行 style，随后 refresh/recalculate。
数字格式由 style id 搬移，不按显示文本重建；公式范围不做相对引用翻译，
也不会假装成功。排序成功由 app push 一个 50 步 snapshot，保存/重开后值、
style id、数字格式和行顺序保持。

### 筛选视图与文档/undo 隔离

表头筛选先由 engine `filter_values(sheet, header_row, column, first_data_row,
last_data_row)` 聚合显示值和出现次数，类型分为 text/number/bool/blank；
空白统一显示 `（空白）`。app 保存 allowed values，再由
`build_filter_state` 计算 `matching_rows`/`hidden_rows`。表头行始终不隐藏，
默认全部 allowed。应用筛选只把 hidden row 列表传给 DTO-only renderer，
renderer 跳过这些行的 cell/文本/标记，表头仍绘制；hidden row 不是 document
hidden 属性，不改变行高、cell value、dirty、undo 或 XLSX `autoFilter`。

`select_sheet_state_target`/方向键移动在 active row 命中 hidden row 时走
`sheet_m5_visible_row`，跳到最近的可见数据行；鼠标命中和编辑入口也经过
同一选择路径，因此 hidden row 不能被点击/编辑或成为 active row。查找命中
hidden row 时固定自动清除筛选、选中命中 cell 并提示；排序后若筛选仍活动会
重建 matching/hidden 行，替换后同理，避免陈旧视图留下不可见数据。
切换 sheet、切换文档、undo/redo、重新打开/关闭文件都会清除 M5 查找结果
和筛选视图；清除筛选只恢复行显示，不 push history、不 dirty、不改变文档
字节。README 明确 M5 是当前会话视图筛选，不持久化筛选条件。

### 保存/重开与 M4/M3 结构保留

M5 的替换和排序仍只调用既有 `MoWorkbook::save()`，不重建 workbook。保存
后重新 load，M2 的公式/数字格式、工作表管理，M3 的 chart/conditional-
format/freeze，M4 的 merge/validation/comment 都在同一 workbook 中保留；
M5 命令不会把 merge 展平、删除验证/批注或移动 chart anchor。筛选视图只
存在于 `SheetM5State.filter_state`，保存字节中没有它的痕迹。排序范围拒绝
公式/合并/验证/批注，替换公式只在合法公式文本时写回，避免相对引用静默
错位。M5 不新增 PDF 导出路径；隐藏行不会改变 XLSX 内容，所以其他应用/导出
看不到“视图筛选”而不是文档 hidden 行。

### UI 与 wasm-gc seam

MoSheet 顶部 M5 bar 提供“查找替换/排序/筛选”入口，右侧折叠面板显示查找
query/replacement、大小写/整格/含公式/范围选项、下一处/上一处、替换当前/
全部替换、排序表头/方向/key 列与筛选值复选。Ctrl/Cmd+F 打开查找替换；
状态栏包含查找/替换计数、排序 key/方向、筛选列/隐藏行数、dirty 和错误。
查找命中使用黄色高亮 (1.0,0.78,0.18,0.30)，筛选隐藏行在 DTO-only grid 的
cell/header/selection 绘制路径中跳过，不会创建长期全表 view。

`engines/xlsx_stub` 的 `find_all/find_next/find_previous/replace_at/
replace_all/sort_range/filter_values/build_filter_state` 为同形
native-only 错误；wasm-gc `moon check` 能编译 DTO 预览，但不伪装 XLSX
I/O。M5 的 native 引擎测试、app 测试和 324 项八包 headless native 门禁
覆盖查找/替换/排序/筛选、拒绝、保存重开、M2/M3/M4 回归与三标签默认
MoSlide。

### English summary

MoSheet M5 keeps XLSX I/O behind `engines/xlsx` and exposes only MoOffice
DTOs. Find searches formatted display text by default and raw formula text
only when enabled; next/previous wrap row-major from the active cell, and
display and formula matches stay distinct. Replace preserves number type when
possible and always preserves style id, number format, validation, and
comment; formula cells are skipped unless formula search is enabled and the
replacement is legal formula text. Replace current/all are bounded single-step
undo operations and recalculate through M2. Sort accepts only pure-value
rectangles, fixes the optional header, moves values plus style ids/formats,
orders blanks deterministically, keeps equal keys stable by original row
index, and rejects formulas/merges/validations/comments before mutation.
Filtering is a view-only state: unique values/counts cover text/number/bool/
blank, nonmatching rows are hidden without touching dirty/undo/XLSX, hidden
rows are not selectable or editable, hidden-row find hits clear the filter,
and sheet/document switches clear the view. Save/reopen preserves M2/M3/M4
structures and M5 replacements/sorts; wasm-gc uses the same DTO/API shape
with explicit native-only failures.

## MoSheet M4 merge / validation / comment 边界

M4 仍保持 `engines/xlsx` 为唯一上游边界。开工 spike 与随后的 native 测试
确认以下 API/字段可跨包使用：`Workbook::merge_cells`、
`Workbook::unmerge_cells`、`Workbook::get_merge_cells`、
`Workbook::get_merge_cells_info(..., without_values=false)` 及
`MergeCell::get_start_axis/get_end_axis/get_cell_value`；
`Workbook::add_data_validation_list`、`get_data_validations`、
`delete_data_validation` 与 `DataValidation::new/set_drop_list` 的
`sqref/validation_type/formula1/allow_blank/show_drop_down/prompt/error`；
以及 `Workbook::add_comment/get_comments/replace_comment/delete_comment`
和 `Comment` 的 `cell/author/text/width/height`。这些上游类型只在 engine
内出现，app/editors 只消费 MoOffice-owned DTO。

### Merge range 读取、DTO 与命中

`MoSheet.merged_cells` 与原始 `merged_ranges` 分开保存：

```text
MoMergedRange {
  sheet_index, sheet_name
  start_row, start_col, end_row, end_col
  origin_text: String?
  source_range: String
  diagnostic: String?
}
```

`merged_ranges` 保留 `mergeCell@ref` 原文，供诊断/round-trip；`merged_cells`
是 renderer/命中消费的矩形 DTO。engine 先从 `get_merge_cells(sheet)` 读取
原始列表，再以 `get_merge_cells_info(..., without_values=false)` 建立
canonical range → origin value 的映射；解析失败的范围保留原始字符串与
`diagnostic`，不丢弃。`origin_text` 优先取 info 值，其次回退到
`get_cell_value`。

`get_merge_cells_info` 会把重叠范围 union 成可见区域，因此 engine 另用原始
列表检测所有两两相交的 merge，并把双方标为
“重叠/嵌套，M4 仅支持非重叠矩形合并并保留只读”。这样已有 nested merge
不会被静默拍平；`is_read_only()` 使这些范围不能进入编辑，也不能被
unmerge。M4 不创建 nested/跨表 merge。

坐标 helpers 是 `merge_at(row,col)`、`merge_origin(row,col)` 与
`cell_is_covered(row,col)`。app 点击 merge 内任意 cell 时把选中范围规范化
到整个矩形，active cell 落到 origin；`StartCellEdit` 对 covered cell 明确
只读。这样命中框、名称框、公式栏和状态栏对同一 merge 使用同一 origin。

### Merge 绘制边界

`grid_m4.mbt` 只消费 `MoMergedRange` 与 M1/M3 的 frozen-aware metrics：

- `merged_cell_rect_frozen` 取 origin/end 两个 `cell_rect_frozen` 的
  min-left/top 与 max-right/bottom，合成一个矩形；冻结行列、滚动和 zoom
  仍由 `cell_rect_frozen` 负责，不在 renderer 里重新推导坐标。
- origin cell 存在时，M1 fill、M3 conditional format 与文本都只按 origin
  绘制；文本水平与垂直居中到整个 merged rect。origin cell DTO 缺席但
  `origin_text` 存在时，用 `m4_draw_merged_origin_text` 绘制保留文本。
- covered cell 在 `draw_sheet_cell_at` 中提前返回，因此不会重复画文本、
  验证/批注 marker、光标、selection handle 或内部 grid line；只在矩形
  右边/下边画外边界。这样合并区域内没有网格线穿过。
- 批注/验证 marker 只在 origin 绘制，避免 covered cell 重复。selection
  overlay、active-cell frame、headers 与 freeze line 仍在 cell 之后绘制，
  因此选中整个 merge 时边界仍可辨认。
- chart anchor 使用独立的 `chart_rect_local`/`cell_rect_frozen`，不因
  merge 移动；merge 是 worksheet metadata，不写 cell value 或 chart
  anchor。

### Merge 写入、冲突与不丢内容

app 的 `SheetMergeCells` / `SheetUnmergeCells` 先提交 pending
cell/formula draft，再用当前规范化矩形选区调用 engine；成功后把修改前
的 workbook bytes push 到有界 50 步历史并刷新 DTO。

`merge_range` 在写回前检查：

1. 选区在工作表边界内，且不是单个 cell；
2. 与已有 merge 不相交；相交时错误包含已有范围地址；
3. 除左上角 origin 外没有非空 cell；若有，错误包含该 cell 并提示先清空，
   避免静默丢数据；
4. 通过后调用 `Worksheet::merge_cells(range.address())`，再 refresh。

`unmerge_range` 只处理被选区完整包含的 merge；部分相交直接拒绝。它还会
拒绝：

- 带 `diagnostic` 的不支持/重叠 merge，保持只读；
- covered cell 仍有非空内容的 merge，因为取消会暴露隐藏数据。

通过后对每个目标调用 `Worksheet::unmerge_cells(source_range)`。origin 文本
保留，covered cell 为空；merge 本身不清除公式结果、条件格式、批注或
chart。测试覆盖在 chart anchor `E2` 上合并 `E2:G2` 后 3 个 chart/4 条 CF/
1×1 freeze 均不移动或丢失，以及仅含 comment 的 covered cell 在
merge/unmerge、保存重开后 comment 仍保留。unsupported merge 的 original
XML 始终保留，M4 不声称完整 Excel merge fidelity。

### Inline list validation 读取、写回与提交校验

`MoDataValidation` 的跨包形状为：

```text
MoDataValidation {
  sqref: String
  range: MoCellRange
  ranges: Array[MoCellRange]
  kind: List|Unsupported
  items: Array[String]
  allow_blank, show_drop_down: Bool
  prompt, error, diagnostic: String?
}
```

engine 用 `get_data_validations(sheet)` 读取 upstream 顺序，把 sqref 解析成
一个或多个 `MoCellRange`；多范围规则在每个范围内都生效。只有
`validation_type == "list"` 且 `formula1` 是 inline list 时才标记 `List`：
parser 接受 `"A,B,C"` 或等价 quoted list，去除首尾引号并还原 `""`；
包含 `:`/`!`/前导 `=` 的 range/named formula 保留为 `Unsupported`，并给出
诊断；未 quoted 的单个 token 可能是命名范围，也保持 Unsupported。inline
list 中的空项/重复项进入 diagnostic，但原规则仍保留。非 List 类型同样保留
原始 sqref/formula 并显示“不支持验证类型”。

renderer 对 `validation_at` 命中的 origin cell 在右下角画小三角 marker；
选中 cell 时 panel 显示 range、items 与 allow_blank。合并 cell 的 marker
只在 origin 绘制，covered cell 不重复显示；验证规则仍保留在 worksheet DTO，
绝不写进 cell value/style。

`apply_list_validation` 在 engine 内 trim/去空项/拒绝重复项，调用
`Worksheet::add_data_validation_list(range, items, allow_blank=...)`，refresh
后重新读取并验证同一 range 确有相同 items 与 allow_blank 的 inline list；
若上游读回失败则返回错误，而不是让 UI 报告成功。当前依赖版本的
`add_data_validation_list` 读回 `show_drop_down=false`，DTO 如实暴露该值。
同 range 新规则按上游行为追加，状态栏明确提示；其他 range 的规则不受
影响。

`clear_list_validations` 先检查与选区相交的其他规则：若遇到
`Unsupported` 则拒绝清除，以保留原始公式/range；否则调用
`delete_data_validation(sqrefs=[selection])`，refresh 后只更新目标规则。
测试用 `D4` 与 `D4:D5` 证明选定范围被移除、`D5` 的剩余项和
`B4:B6`/`E4:E5` 均保留。

cell 提交路径 `apply_cell_edit` 在写入目标 cell 后读取新
`formatted_display` 作为 display 值，再用 `MoDataValidation::accepts`
校验：

- 空文本按 `allow_blank` 接受或拒绝；
- 非空值必须精确在 items 中；
- 公式结果按新鲜 display 值校验，不把 `=...` 文本误判为结果。

若拒绝，app 从写前 snapshot 重新 load 原 workbook，保持编辑 draft 打开并
显示“值必须在列表中”或“不允许空值”，不 push undo。apply/clear 与合法
编辑各一个 snapshot；50 步历史、保存/重开后 items/range/allow_blank 与
marker 一致。M4 不做数值区间、日期、文本长度、自定义公式或跨表 list。

### Comment story、标记与 inspector

`MoCellComment` 保存可空 `cell`、保留 `cell_ref`、author、纯文本 text、
可空 width/height 与 diagnostic。`get_comments(sheet)` 的 classic comment
按 upstream 顺序转 DTO；cell 地址无法解析时保留原始 cell_ref 与诊断，
sheet 仍可打开。text 中的换行保留，panel preview 把换行折叠成空格。

merge 上的 comment 以 origin 为锚：`m4_comment_anchor` 先查
`merge_origin`；添加/更新/删除都使用该 address。已有 covered-cell comment
不被 merge 删除，`comment_for_cell` 在选中 merge origin 时也能展示它。
renderer 对 origin/普通 cell 在右上角绘制红色三角；panel 显示 author/text，
不遮挡 cell 文本、公式或条件格式。

`add_cell_comment` 拒绝空 text 和同一 cell 的重复 comment，author 空白时
使用 `wzzc-dev`，调用 `Worksheet::add_comment`；`replace_cell_comment`
要求已有 comment，并在替换时保留读取到的 VML width/height；
`delete_cell_comment` 只删当前 origin。三个操作各一个 50 步 snapshot，
保存/重开后 author/text 与数量一致，不影响其他 cell/M2/M3 内容。M4 不
支持回复/线程、富文本、图片、@提醒或作者管理。

### 与 M3 chart/CF/freeze 共存及状态隔离

M4 不把 merge/validation/comment 折进 cell/style：worksheet 上并列
`merged_cells`、`data_validations`、`comments`，M3 的 `charts`、
`conditional_formats`、`freeze_panes` 保持独立。merge 写回是 OOXML merge
metadata，不改 cell range、chart drawing anchor、CF sqref 或 pane split；
renderer 仍用 frozen-aware 坐标，所以合并不会移动 chart、破坏冻结线或
让 CF 越界。测试覆盖 M3 sheet 上新增 `A20:C20` merge 后 3 chart/4 CF/
1 行+1 列 freeze 的 round-trip，以及 merge 与 chart anchor `E2` 重叠的
`E2:G2` 用例。

`SheetState` 拥有 M4 panel 开合、validation draft/allow_blank、comment
author/text draft 与 merge/validation/comment 修改历史；MoSlide 的
table/animation 状态与 MoWrite 的页面/表格/header-footer 状态不共享。切换
doc kind 前提交当前 MoSheet pending cell/formula draft；切回时恢复
selection/panel/draft/history，默认启动仍为 MoSlide。

## MoSheet M3 chart / conditional-format / freeze 边界

### Chart part → XML inspect → c:f → cell values

`engines/xlsx` 是唯一允许 import `moonbitlang/mbtexcel`、
`moonbitlang/mbtexcel/inspect` 与上游 `@xlsx` 的包。chart 的读取 path 为：

1. `Worksheet::charts()` 返回该 worksheet 的 `Chart` 列表。engine 只读取
   `reference`、`xml`、`offset_x/y`、`width_emu/height_emu` 与
   `drawing_frame_is_canonical()`；上游 `Chart` 类型不离开 engine。
   `reference` 由 `inspect::parse_range` 解析成 1-based anchor row/col；
   `width_emu/height_emu / 9525` 换算为 96-DPI 像素，offset 叠加到 anchor
   上，`MoSheetChartFrame` 同时保存 `grid_left_px/grid_top_px` 作为诊断/
   初始定位。editor 不使用这些绝对值直接绘制，而是用当前 `SheetMetrics` +
   zoom 重新投影 anchor；保存/重开不依赖缓存像素坐标。
   `drawing_frame_is_canonical()` 在 spike 中确认可跨包调用；M3 的 DTO 只
   建模公开 frame 几何，不承诺保留自定义对象名/alt text/lock 等非规范
   drawing-frame 元数据。
2. `@mbtexcel/inspect::chart_kinds(xml)` 读取 plot 标签。`barChart` →
   Col 或 Bar（按 `barDir`），`lineChart` → Line，`pieChart` → Pie；其他
   （3D/散点/气泡/股票/chartEx 等）→ `MoSheetChartUnsupported(label)`，
   仍保留 anchor/frame。
3. `chart_series(xml)` 返回每个系列的 `c:f` categories/values 范围与 name；
   `chart_title(xml)` 返回标题 literal。`c:f` 只在 engine 内解析为
   sheet name + A1 range，允许同 workbook 内的跨 sheet 引用；缺失 sheet、
   命名范围或不可解析 range 不抛穿到 app，而是保留 chart 并合并可读
   diagnostic。裸 literal 不被误当成 cell range。
4. categories 按 range 逐 cell 读取，文本/数值都能显示；values 只接受
   数值（空值/文本/布尔/错误/非有限数保留为 `present=false`，绘制时跳过），
   最多 256 个点、32 个系列；超过上限或跳过点数会进入 diagnostic。
5. chart XML 损坏时 `inspect` 的失败被 engine 捕获；anchor/frame 仍进入
   DTO，其他 sheet/cell 不受影响。图表列表挂在 `MoSheet.charts`，绝不写入
   任何 cell 的 value/display。

图表写入使用同一边界：

- `add_chart_with_options(reference, ChartOptions)` 由
  `MoWorkbook::insert_chart_from_selection` 调用。选区第一行若含文本则作为
  series 标签；第一列若含文本则作为 categories；其余数值列成为 series。
  至少一个数值列，否则返回可读错误且 app 不 push history。anchor 由 app
  在选区右侧/下方寻找空位（不遮挡选区），engine 写入真实 chart part、
  embedded workbook、relationship 与 drawing anchor；新 chart 立即刷新 DTO
  并被选中。
- `delete_chart_at` 调用 `Worksheet::delete_chart(cell)`，只删对应
  chart/anchor；cell 数据、相邻 cell 与其他 chart 不变。删除/插入都走 app
  的 50 步 snapshot 历史。
- 图表类型写回只映射 Col/Bar/Line/Pie；Unsupported 不可插入。chart 样式、
  数据标签、趋势线等不进入 DTO，不承诺保真。

### MoOffice-owned DTO

`MoSheetChart` 是 chart 的唯一跨包表示：

```text
MoSheetChart {
  kind: MoSheetChartKind(Col|Bar|Line|Pie|Unsupported(label))
  title: String?
  categories: Array[String]
  series: Array[MoSheetChartSeries{ label, values, present }]
  frame: MoSheetChartFrame{ anchor, offset_x/y, width_px/height_px,
                            grid_left_px/grid_top_px }
  source_ranges: Array[String]
  diagnostic: String?
}
```

`MoConditionalFormat` 不携带 `dxfId`、`ConditionalFormatOptions` 或 style
对象；它已经包含 editor 需要的解析结果：

```text
MoConditionalFormat {
  range: String; ranges: Array[MoCellRange]
  kind: DataBar|ColorScale|IconSet|CellIs|Unsupported(label)
  thresholds: Array[MoConditionalThreshold{kind,value}>
  colors: Array[String]          // 6 位 RGB hex
  icon_style: String?
  operator: ConditionalGreaterThan|LessThan|Equal|Between|... 
  values: Array[String]
  fill_hex/font_color_hex: String?
  font_bold/font_italic/font_size_pt
  diagnostic: String?
}
```

`MoFreezePanes` 保存 `frozen_rows/frozen_cols/top_left_cell/active_pane/
selection`、`split_mode` 与 diagnostic。`MoPaneSelection` 保留上游
`sqref/active_cell/pane`。三个 DTO 都挂在 `MoSheet` 上：
`charts`、`conditional_formats`、`freeze_panes`；app 的 `SheetState` 只持有
`MoWorkbook`/这些 DTO 与 UI 状态，不接触 `@xlsx.Chart`、`Panes`、
`ConditionalFormatOptions` 或 XML 类型。

### DTO-only renderer 与绘制顺序

`editors/mosheet/grid_m3.mbt` 的输入只有 `MoSheet`/`MoSheetChart`/
`MoConditionalFormat`/`MoFreezePanes` 与 `SheetMetrics`/`GridViewport`：

- `chart_rect_local` 用 `cell_rect_frozen` 重新定位 anchor，再叠加
  `offset*zoom` 与 `width_px/height_px*zoom`；滚动与 zoom 不重新读取 XLSX。
  Col/Bar 按 series 分组、支持多 series 与负值基线；Line 画折线 + 数据点；
  Pie 用 series[0] values 画扇区并用 categories 画 legend。坐标轴/网格/
  legend/标题使用固定 palette，不出现空白占位图。
- 每个 chart 在绘制前 `push_clip` 到 frame 与可用区域的交集；anchor 在滚动区
  的 chart 裁到 `scroll_area`，不会画到冻结表头；anchor 在冻结带的 chart
  裁到 `content`。行列头最后绘制，因此始终覆盖 chart 的越界部分。
- 每个 cell 的绘制顺序为：cell 默认 fill（及 M1/M2 样式）→ conditional
  format fill/dataBar/colorScale/iconSet/cellIs fill → cell 文本（cellIs 的
  font color/bold 覆盖文本）→ grid line。selection overlay 与 active-cell
  frame 在 cell/chart 之后绘制，最后是 headers 与 freeze line；这样条件格式
  不会遮住文本，selection/freeze 仍可辨认。
- `MoSheetChart` 的 `present=false` 点不会画折线/柱子；Unsupported 显示
  “暂不支持此图表类型”可读卡片与 `!`/诊断，不崩溃、不丢 anchor。
  Pie legend 按 categories（不是 series label）；Line/Col/Bar legend 按
  series label。

### Conditional-format 读取、写回与不覆盖语义

engine 读取 `Worksheet::get_conditional_formats()` 的
`Map[String, Array[ConditionalFormatOptions]]`，按 upstream 顺序建立
`Array[MoConditionalFormat]`。dataBar/3-colorScale/iconSet/cellIs 被映射为
对应 kind；未知 type 保留 `Unsupported(label)` 与 diagnostic。range 在
engine 内解析为 `MoCellRange` 数组；cellIs 的 dxf style 用
`Workbook::new_conditional_style` + `get_style` 解析为实际 fill/font。

app 的 `条件格式` 面板只发 MoOffice request：
`MoApplyDataBar`、`MoApplyColorScale`、`MoApplyIconSet`、
`MoApplyCellIs`。engine 的 `set_conditional_format_range` 把它翻译为
`ConditionalFormatOptions`，调用 `Worksheet::set_conditional_format`；
该依赖版本是 append-only 写入，因此同 range 新规则按 upstream 顺序追加，
其他 range 规则不丢失。`clear_conditional_formats_range` 调用
`unset_conditional_format`，只移除与所选范围重叠的规则；不会整表重写样式。
每次 apply/clear 在 app 侧是一个 undo snapshot，保存后重新读取规则并重绘。

### Freeze 坐标与滚动模型

engine 读取 `Worksheet::get_panes()`：`freeze=true` 时
`x_split/y_split` 映射为 `MoFreezePanes.frozen_cols/frozen_rows`；
`top_left_cell/active_pane/selection` 原样保留。`split_mode`（非 freeze）
保留 DTO 并显示“仅支持冻结”诊断，M3 不编辑 split panes。
`set_freeze_panes` 用 `Panes::with_values(freeze=true, x_split=cols,
y_split=rows, top_left_cell, active_pane)` 写回；`clear_freeze_panes` 写
`Panes::new()`。

editor 的坐标模型使用：

- `cell_rect_frozen`：冻结列/行的 cell 固定在
  `header + metrics.col_left/row_top`，非冻结 cell 再减
  `viewport.scroll_x/scroll_y`；
- `visible_range_frozen`：从冻结宽度/高度之后的滚动区起点计算首个可见
  cell，保证冻结带不被重复绘制；
- `hit_test_cell_frozen`：先判断点击是否落在冻结带，再决定是否加回
  scroll offset；
- `clamp_scroll_frozen` / `ensure_visible_frozen`：滚动上限与
  selection/edit 的可见性使用同一 frozen offset，图表 anchor 的
  `chart_rect_local` 也复用 `cell_rect_frozen`。

因此滚动、点击、范围选择、编辑和 chart 定位都使用非冻结区可视坐标；冻结
行列保持固定，不重复绘制，也不会让编辑坐标错位。freeze 修改与 chart/CF
一样进入 50 步历史；保存/重开后 panes 与 top-left cell 一致。

### UI/状态隔离

app 的 `SheetState` 增加 chart/CF/freeze 的 panel、draft、selection 与
snapshot 状态，并承载 M4 merge/validation/comment panel、draft、允许空值
与 comment author/text 状态；MoSlide 的 `Model` 顶层 chart/transition/
notes 状态和 MoWrite 的 `WriteState` 页面/表格状态不共享。切换
MoSlide/MoSheet/MoWrite 只切当前 workspace，各编辑器的 DTO、dirty、save
path、selection 与 undo/redo 历史互不影响。M3/M4 工具栏与折叠面板只发
`Msg`，view 不直接修改 DTO；状态栏的 chart 数/诊断、条件格式数、冻结
行列数、merge/validation/comment 数与选区/dirty 同属 MoSheet 状态。

## wasm-gc seam

`moonbitlang/mbtexcel@0.4.1`、DOCX 依赖链与 `pagelayout/pdf` 都不提供本轮可
往返的 `wasm-gc` I/O。模块级依赖不能直接 cfg-gate 单个 import 解决，因此分别
增加同形 stub：

- native：`app` 与对应 editors 通过 `#cfg(target="native")` import
  `moui-mbt/mooffice_xlsx` / `moui-mbt/mooffice_docx` /
  `moui-mbt/mooffice_pdf_export`，使用真实引擎与 pagelayout。
- wasm-gc：同一个 alias 切换为 `moui-mbt/mooffice_xlsx_stub` /
  `moui-mbt/mooffice_docx_stub` / `moui-mbt/mooffice_pdf_export_stub`，
  public DTO/API 形状相同，demo 提供预览。
- stub 的 `load`/`save`/`set_cell`/`replace_paragraph_text` /
  `replace_run_text`/`format_run`/`set_paragraph_alignment` /
  `insert_paragraph_after`/`delete_paragraph`/`edit_header_footer`/
  `insert_page_break_after`/`delete_page_break`/`set_page_setup`/
  `export_pdf` 明确返回
  native-only 错误；不假装 I/O 或 PDF 成功。`xlsx_stub` 同步 M2 的
  `MoNumberFormat`/`MoCalcError`/`MoUsedRange`/`MoRecalcInfo` 形状、
  数字格式与工作表预览命令，并同步 M3/M4/M5 的
  `MoMergedRange`/`MoDataValidation`/`MoCellComment` 与
  `merge_range`/`unmerge_range`/`apply_list_validation`/
  `clear_list_validations`/`add_cell_comment`/`replace_cell_comment`/
  `delete_cell_comment` 形状，以及 M5 的 `MoFindOptions`/`MoFindResult`/
  `MoReplaceSummary`/`MoSortSpec`/`MoFilterValue`/`MoFilterState` 与
  `find_all`/`find_next`/`find_previous`/`replace_at`/`replace_all`/
  `sort_range`/`filter_values`/`build_filter_state`；这些 M4/M5 修改在 wasm-gc 下都明确报
  native-only，`recalculate_all` 不求值真实公式，`load`/`save` 仍报
  native-only。`docx_stub` 同步 M2 的
  `MoDocTable`/`MoDocTableCell`/`MoDocImageItem`/`MoDocTableItem`/
  `MoDocPdfResult`、M3 `MoHeaderFooter`/`MoPageSetup`/`MoPageBreak`
  与 `MoDocPageItem::Table` 形状，以及 M4 的
  `MoDocTableRow`/`MoDocCellRect`/`MoDocCellBorders`/`MoDocHeightRule`/
  `MoDocVerticalAlign`/`MoDocMergeContentPolicy`/`MoDocCellBorderUpdate`
  与 `grid_widths_pt`/merge/covered/format 字段；分页文本预览和
  `replace_cell_run_text`/`format_cell_run`/header-footer/break/setup
  命令之外，还提供同形的 insert/delete row/column、列宽/行高、merge/
  split、shading/borders/alignment 命令，但 `pdf_available()`
  返回 false，`export_pdf` 返回 `NativeOnly("PDF 导出仅 native...")`，
  `load`/`save`、cell 编辑与全部 M4 表格结构/格式命令仍报 native-only。
- web scaffold 因此继续 `moon check --target wasm-gc` 编译，但 Web 不具备
  XLSX/DOCX 往返与 PDF 导出能力，README 明确记录。

## MoSlide M5 presentation 状态机

### DTO-only 状态与文档/undo 隔离

`editors/moslide/presentation.mbt` 只 import MoOffice DTO。`MoPresentationCue`
把一个 click/auto step 的 `Array[MoAnimation]`、start、delay/duration 聚合；
`MoPresentationState` 保存 active、start/current slide、current_step/
step_count、target/effect、transition kind/direction/progress、elapsed_ms、
notes_visible、black_screen、fullscreen_requested、last_tick_ms、
diagnostic，以及运行时只用于重绘的 cue 索引、running start/duration、
step_progress、transition from/to/start/duration 和 After Previous 自动
起始时间。app 的 `presentation` 字段、`presentation_return_slide`、
`presentation_return_shape` 与 `window_controls` 是 Model 的 workspace/UI
字段，不是 `PptxDocument`、`MoSlide` 或 `MoShape` 的一部分。

进入演示只发 app `Msg`：`StartPresentation(from_start)` 先
`commit_pending_edits()` 提交 pending 文本，再恢复进入前的 undo/redo
快照和 selected run/table cell，因此提交不会新增 undo 记录、不会丢 redo，
也不会让演示状态进入 dirty。`ExitPresentation` 清空 presentation，
恢复 `presentation_return_slide` 与 `presentation_return_shape`；文档
内容、dirty、undo/redo 与编辑选择均不变。presentation 的 tick、前进/
回退、黑屏、备注和 fullscreen 开关都不调用任何 `PptxDocument` mutation。

### 入场 step 排序

`presentation_cues(slide)` 顺序扫描 `slide.animations`（已按 step order
排序）：

- `OnClick`：新开一个 cue，保存该 animation；它是下一次用户前进才开始的
  step。
- `WithPrevious`：加入前一个 cue 的 animations，和前一 step 同组同时
  出现；若它是第一个 animation，则降级为新 click cue，仍需一次前进。
- `AfterPrevious`：新开一个 cue，并在上一 cue 完成后由时钟自动启动。

一个 cue 的 `duration_ms` 是组内每个 animation `delay_ms + duration_ms`
的最大值；单个 target 的可见进度按自己的 delay/duration 计算。因此同组
Fade/FlyIn/Wipe 可以有不同的真实时长，而 step 要等最长 target 完成。
`With Previous`/`After Previous` 的先后顺序不改变 z-order；未动画 shape
在第一次绘制 slide 时直接可见。

### 时钟驱动与 progress

平台入口把 `@services.TimerSource` 注入 `program_with_file`；只有
presentation active 时 `presentation_subscriptions` 注册 16 ms
`@core.Subscription::timer`/`animation_tick`，其 `Frame.delta_ms` 映射为
`PresentationTick`。`MoPresentationState::tick` 先把 delta clamp 到非负并
累加 `elapsed_ms`/`last_tick_ms`，再按以下顺序处理：

1. 若 transition_active，按
   `(elapsed - transition_start)/transition_duration` 计算 progress；
   未满时只更新 progress，满时完成 transition。
2. 若 running，按
   `(elapsed - running_start)/running_duration` 计算 step progress；
   未满时只更新 progress，满时完成当前 cue。
3. 若刚完成 cue 后面是 After Previous，记录 auto cue 与 auto start；
   `elapsed >= auto_start` 时启动该 cue。
4. 若新页第一个 cue 是 After Previous，可在无用户输入时自动开始；第一个
   On Click cue 继续等待用户。

`renderer.mbt` 的 `draw_present_slide` 只用这些 progress：
Fade `push_opacity`，FlyIn 方向位移 + opacity（`preview_offset` 使用
0.22×target frame 的位移），Wipe 方向 `push_clip`，Appear 在 step 完成/
可见后瞬时绘制。动画 target 的 frame 先按 slide DTO 与画布 scale 计算，
再被 slide clip 裁剪；不画到画布外。未知 `Unsupported` effect 在演示中
瞬时出现并保留诊断，不修改 XML，也不删除 timeline。

### 切换、先后顺序与快速连按

翻页时 `presentation_begin_transition` 读取目标 slide 的 typed
`MoTransition`：Fade 交叉淡化，Push 按 Left/Right/Up/Down 平移旧/新页，
Wipe 按方向裁剪进入；NoTransition/Unsupported 直接切换。duration 由
typed speed 映射为 Slow=900 ms、Medium=600 ms、Fast=300 ms；缺方向时
按 Left 播放并在 diagnostic 中记录。`advance` 在当前页最后 step 后开始
下一页 transition；`back` 在当前页 step 0 时以上一页最后状态开始反向
transition。进入演示本身**不播放** transition，只有翻页播放；transition
完成前新页的入场 cue 不启动，完成后新页第一个 On Click cue 等待下一次
输入，After Previous 才由时钟启动。此顺序在 app/editor 测试中固定。

快速连续输入采用确定性“立即完成旧过渡/旧 cue，再开始新动作”：
`advance` 遇到 transition_active 时立即 `presentation_finish_transition`；
遇到 running cue 时立即 `presentation_complete_cue`，不在同一次 keypress
里再启动下一 cue。`back` 同理。状态机保证任意时刻最多一个 transition
（最多两页在 transition 期间）或一个 running cue，不会留下两个 slide 同时
残留。快速连按、反向切换和 transition 后入场顺序均有测试覆盖。

### 文件服务与打开/另存为

`program_with_file` 接收可选
`environment~ : @services.AppEnvironment`，默认
`@services.AppEnvironment::new()`，并在 program 闭包中捕获
`environment.services()`。桌面 Linux/macOS/Windows 入口注入
`@platform_host.app_environment()`；Web 入口注入
`@web.app_environment()`。文件消息走 `FileServices::open_file` /
`save_file` 的 `ServiceTask`，通过 `.effect(map=...)` 转成
`@moui.Effect[Msg]`，再分别调用 `read_bytes` / `write_bytes`。

打开流程在对话框返回路径后读取字节，按 `.pptx`、`.xlsx`/`.xlsm`、
`.docx` 复用现有 PPTX/XLSX/DOCX loader，并同时设置 `source_path` 与
`save_path`。取消、服务不可用、读取失败、未知扩展名或解析失败均保留当前
文档，只在状态/错误字段显示可读诊断。另存为按当前工作区提供
`pptx`/`xlsx`/`docx` filter 和默认文件名；只有 `write_bytes` 成功后才
更新 `save_path`、清除 dirty 并显示成功状态，写入中或失败不会提前标记为
已保存。既有同步 `save~` 回调继续用于 CLI 初始文件、平台保存回调和测试。
Web 0.10.7 后端能打开浏览器选择器，但 `read_bytes`/`write_bytes` 返回
unavailable；该错误同样进入可见状态，不能声称 Web 已完成二进制文件读写。

### fullscreen 与窗口内降级

MoUI 0.10.7 提供真实 `@services.WindowControlSource`
（`set_capabilities`、`can_toggle_fullscreen`、`set_fullscreen`、`drain`），
Linux/macOS/Windows/Web 入口以 `window_controls` 注入。进入演示时若
`can_toggle_fullscreen()` 为 true，app 发 `set_fullscreen(true)` 并记录
`fullscreen_requested`；F 切换请求，Esc/退出时发 `set_fullscreen(false)`
恢复窗口状态。无宿主控制或能力不足时，app 不调用窗口 API，状态
`fullscreen_requested=false`，头部/按钮/README 显示“窗口内演示”并禁用 F，
不会伪造全屏。演示仍是全窗口无编辑器布局，核心播放不依赖 native
fullscreen。

### PDF、错误与 wasm-gc 隔离

`ExportPdf` 不读取 `MoPresentationState`，静态 PDF 仍从当前内存文档
序列化，因此动画/切换/黑屏/备注/计时不会改变页数、bytes 或文档 dirty。
空 deck 时 `MoPresentationState::start` 返回 active state + 可读
diagnostic，UI 显示“演示为空：没有可播放的幻灯片”，不崩溃；首/末页
边界返回可读“已在第一页/最后一页”诊断。wasm-gc 使用同形 presentation
状态、view 与 DTO renderer；`web_wasm` 接 `web_timer_source` 与 web
WindowControlSource，PDF 保持 native-only stub，不伪装 native I/O。

### 证据与限制

fixture `fixtures/mooffice-demo.pptx` 的第 2 页（index 1）有真实 On Click
Fade、With Previous FlyIn Right、With Previous Wipe Up、After Previous
Appear 和非空备注，第 3 页（index 2）无备注；第 1 页保留 table/chart/
Push 切换。`tools/screenshot_moslide_m5/` 只经公开 `Msg` 进入演示、tick
到 `01:05`、seek 到第 2 页 click cue 的 50% 和打开备注，生成
`docs/images/moslide-m5.png`；raw JSON、尺寸、SHA-256、OCR 与像素证据在
`docs/evidence/moslide-m5-*`。`presentation_test.mbt` 覆盖 cue 排序/auto、
真实毫秒进度、回退跨页、Home/End、seek、快速连按、黑屏/备注/空 deck/
unsupported；`presentation_renderer_test.mbt` 覆盖 letterbox、mid-cue
Fade/FlyIn/Wipe、无 chrome、Fade/Push/Wipe 和延迟 After Previous；
`app/moslide_m5_test.mbt` 覆盖进入/退出恢复、F5/Shift+F5、编辑器快捷键
隔离、计时、native fullscreen 请求/恢复与 PDF 隔离。

已知限制：不实现投影仪多屏/演示者窗口、视频/音频、路径动画、退出/强调/
动作触发器、SmartArt 动画或真实 PowerPoint 级缓动；
切换 duration 由 typed speed 映射，不支持自定义 timing/easing；未知
effect 保留原 XML、演示中瞬时出现并显示 diagnostic；无 native
fullscreen 时只做窗口内演示。上述降级在 UI/README 可见。

## MoSlide M3/M4 保留行为与边界

MoSlide M0/M1 的选择、移动/缩放、原位文本、格式、shape/slide 增删排序、50 步
undo/redo、真实缩略图和保存重开均保持不变。`editors/moslide` 按 z-order 逆序
命中 shape，绘制 1.5px selection 与 8 个 handle；交互渲染不使用 `pagelayout`。
M2 renderer 从 `MoImage` 绘制真实 PNG/JPEG、从 `MoRun` 逐 run 绘制文本；
M3 增加 `MoChart` bar/line/pie 绘制，M4 增加 `MoTable` grid/merge 绘制与
`MoAnimation` paint-only 预览。缩略图、主画布与截图使用同一 DTO 和同一
paint 路径。

M3 只承诺 bar/line/pie；其他 chart 类型保留 frame 与原始 part，显示可读
占位与诊断，不渲染假数据。图表数据编辑重建 chart shape 并重置样式；只保留
一个可见 chart，frame/z-order/数据可 round-trip。切换仅识别 None/Fade/
Push/Wipe 与方向/speed/auto-advance，不播放动画；未知切换保留原始 XML。
备注只支持纯文本段落。PDF 对 chart/table graphic frame 明确 `Unsupported`，
不生成半截文件；non-chart M2 deck 仍可 native 导出。

M4 的 merged cell 只读：covered cell 不能选择为编辑目标，已有 merge 的表格
拒绝增删行列/列宽结构编辑；M4 不提供合并/取消合并。表格样式/主题和未知
cell 样式不承诺完整保真，但读取到的 fill/border 会保留并尽量绘制。动画只
支持基础 Entrance Fade/FlyIn/Wipe/Appear，不支持路径/音效/触发器/曲线；
未知动画保留原始 XML 并在 UI 标注只读。复制 shape 不复制动画。所有上述
降级在表格/动画面板与 README 可见，不静默丢内容。

M2 仍是 **run 级富文本**：没有跨 run 的文字范围选择/格式化；Enter 新增段落，
Backspace 不跨段合并；图片缩放保留初始 aspect，但旋转 shape 的命中框仍是未旋转
frame 的近似；PDF 是静态导出，不支持打印对话框或 PDF 编辑。未知图片格式保留
bytes 但显示诊断，不渲染假图。所有这些降级在 UI/README 可见。

## 未来接缝

- `core/` 将承载跨应用 session、共享命令总线、undo/redo 与 autosave；当前
  MoSlide/MoSheet/MoWrite 三套字节快照历史是以后接入该层的临时实现。
- MoWrite M3/M4/M5 已在同一 adapter boundary 中交付页眉页脚、显式分页符、
  单节页面设置、真实表格结构/格式、文档查找替换、CJK/Unicode 统计与
  跨页命中导航；后续可增加正则/跨文档查找、跨 run 字符级格式重建、
  嵌套表格结构、非矩形 merge、完整边框/主题样式、首页/奇偶变体纯文本编辑、
  更多 run 属性写回与更精细的 OOXML fidelity。M5 只承诺 fixture 覆盖的
  正文/表格 cell 查找替换、run 格式保留边界、统计与跨页导航；DOCX 替换
  在 wasm-gc 下明确 native-only。
- MoSlide 后续可在同一 OPC chart/table/media 边界增加 chartEx/3D 图表、完整
  表格样式、merge/unmerge、路径动画与完整时间线；M4 的 `pagelayout` 只用于
  native PDF，MoSheet 保持自绘虚拟网格。
- 单一 MoUI 壳保持平台无关；平台差异只在 entrypoint 与文件 I/O 回调。

## English Summary

MoWrite M3 keeps `engines/docx` as the only package importing
docx2html/pagelayout. It exposes `MoHeaderFooter`, `MoPageSetup`, and
`MoPageBreak`, plus app/editor commands for the M3 workflows. The reader maps
the final section's default/first/even header/footer references to real
`word/headerN.xml` / `word/footerN.xml` parts, distinguishes a missing story
(`present=false`) from a present empty one, converts each story into paragraph
text while retaining paragraph count, and exposes corrupt stories as readable
diagnostics while still rendering the body. `render_docx` furniture is carried
into the per-page DTO and painted with the body; first/even/default selection
follows titlePage/evenAndOdd. Default header/footer text editing splices only
the target story paragraph's `w:t` nodes, preserving other paragraphs, first-run
formatting, media, tables, relationships, and unknown parts. Page breaks are
detected only from explicit `<w:br w:type="page"/>` (not
`w:lastRenderedPageBreak`), can be inserted after a paragraph or deleted by
paragraph/ordinal, and survive save/reopen. `set_page_setup` patches only the
final `w:sectPr` `w:pgSz`/`w:pgMar`; A4/Letter, orientation, margins, and
header/footer distances round-trip, while multi-section documents report
`multi_section=true`, disable the UI, and preserve every sectPr. All edits use
50-step undo. Native PDF evidence after load/save/reopen reports 3 A4 pages,
first/even/default furniture text on pages 1/2/3, a real PNG/JPEG on page 3,
and a second Letter-landscape export at 792x612 pts with the same furniture.
Known limits are plain-text default header/footer editing only (first/even are
read/render parity), no footnotes/endnotes, columns, multi-section editing,
rich header/footer fields, or creating missing stories, explicit-break-only
detection, and native-only DOCX/PDF under wasm-gc.

MoWrite M4 keeps `engines/docx` as the only package importing
docx2html/pagelayout/XML and extends the table DTO with a stable id,
rows/columns, `grid_widths_pt`, row heights/rules/header flags, grid-span/
row-span/vMerge/covered/origin metadata, page-local cell rectangles, shading,
four-sided borders and horizontal/vertical alignment. Covered cells are never
selected or painted as duplicates; `origin_cell_at` normalizes selection to
the merge origin. `insert_table_row`/`insert_table_column`/
`delete_table_row`/`delete_table_column` splice only the target `w:tbl`,
keeping `w:tblGrid`, per-cell `w:tcW`, `w:tblW` and fixed `w:tblLayout`
consistent, extending vertical merges and promoting surviving origins when an
origin row is deleted. Column width (pt) and row height (atLeast/auto) read
back within 0.6 pt; `hRule=exact` is explicitly Unsupported because
pagelayout@0.8.5 ignores exact heights for layout. Rectangular merge/split
write real gridSpan/vMerge; `KeepOrigin` and `AppendText` policies are
explicit, and split keeps origin text at top-left and clears covered cells.
Shading (`w:shd`), single-line four-sided borders (`w:tcBorders`), and cell
horizontal/vertical alignment (`w:jc`/`w:vAlign`) round-trip; complex theme
borders remain read-only with readable diagnostics. Every command uses one
50-step undo snapshot and commits pending run text before table/cell/page/save
transitions. Save/reopen preserves other tables, images/media/rels, M3
furniture, page breaks, A4 sectPr and an injected unknown part byte-for-byte;
a second save is stable. Bad, nested, or non-rectangular tables keep readable
diagnostics and renderable pages while structural edits are refused. Native
PDF evidence after merge/shading/width/height edits is 3 A4 pages, with
pdftotext table text, pdfimages PNG/JPEG, and a pdftoppm page showing the
updated borders, merged shading and dimensions. Wasm-gc keeps the same M4
DTO/API shape and reports native-only for DOCX edits/PDF.

MoWrite M5 keeps `engines/docx` as the only package importing
docx2html/pagelayout/OOXML. New MoOffice-owned DTOs are
`MoWriteFindScope`, `MoWriteFindOptions`, `MoWriteFindHit`,
`MoWriteFindSummary`, and `MoWriteTextStats`. Find is read-only over body
paragraphs plus table cells by default, ordered by annotated paragraph/run/
table-row/cell order, starts after the current selection, wraps, supports
explicit table exclusion, code-point case matching, ASCII whole-word
boundaries, and documented CJK substring matching. Hits carry stable
paragraph/cell addresses, run ranges, Unicode-scalar offsets, page indexes,
replaceability, and diagnostics; page indexes use the actual rendered
`MoDocTextItem` for the first affected run and fall back to the paragraph's
first page. Next/previous synchronizes page, selection, scroll offset, and a
real run-level highlight without dirtying the document or adding history.

Replacement splices only affected run text. A cross-run hit writes the
replacement into the first affected run with its formatting and clears later
covered run text while retaining their containers; this explicit boundary is
shown in the UI. Current/all replacements each use one 50-step-bounded undo
snapshot, and the app publishes a new `MoDoc` only after every splice
succeeds, so failures cannot leave a half-edited document. Stats cover body
and table-cell paragraphs, exclude header/footer and invisible XML fields,
count Unicode scalars, CJK Han characters in the documented ranges, and one
ASCII word unit per contiguous letter/digit/underscore run plus one unit per
Han character. The checked-in three-page fixture fixes stats at 445
characters, 220 Han, 245 words, 25 paragraphs, one table, and three pages
while preserving real furniture, A4 setup, explicit breaks, and a 4x4 table.
The four offscreen Skia captures reproduce `renderer=skia` with capture
`diagnostics=[]`; `moui agent inspect` separately reports a Skia text-layout
warning for the stats/narrow states, documented in the checks file. Known
limits are no regex/cross-document search, header/footer/formula/text-box
body search, comments/revisions/collaboration,
run-granularity highlighting, first-run-only formatting for cross-run
replacement, and native-only DOCX replacement/save under wasm-gc.

MoSlide M3 keeps `engines/pptx` as the only package importing `@pptx`,
`@chart`, `@notes`, or `pagelayout`. A chart is resolved from the owning
slide's `GraphicFrameContent::ChartContent(rid)` relationship, parsed into a
MoOffice-owned `MoChart` (kind/title/categories/series/frame/diagnostic), and
rendered by `editors/moslide` bar/line/pie paint code that never reopens the
PPTX. Inline literals and `strRef`/`numRef` caches are sorted by `idx`;
unsupported/corrupt charts keep their frame and a readable diagnostic.
Insertion uses `add_chart_mut(..., embed_data=data)` and produces real chart
parts, relationships, content types and graphic frames. Data edits rebuild the
chart shape at the same frame/z-order, remove the old part only when
unreferenced, and explicitly reset chart styles. Transitions map to
`MoTransition` (None/Fade/Push/Wipe, direction, speed, auto-advance) and notes
map to plain-text `MoNotes` through `rt_notes_slide`; both round-trip through
save/reopen with 50-step undo. PDF export detects chart/table graphic frames
before layout and returns a precise `Unsupported` without writing a partial
PDF, while the preserved non-chart M2 deck still exports natively. Animation
XML is preserved by M3; M4 adds typed table/animation editing.

MoSlide M4 keeps `engines/pptx` as the only package importing `@pptx` (with
`@pagelayout_pptx`/`@pagelayout_pdf` confined to the native PDF seam), and
exposes `MoTable`/`MoTableCell`/`MoAnimation` DTOs. A real table is mapped only
from `Shape::GraphicFrame` +
`GraphicFrameContent::TableContent`; rows, grid widths, row heights, cell
text/paragraphs, spans/merges, fill/border and frame are retained, while
charts/chartEx stay on the M3 path. The DTO-only table renderer draws the
scaled grid, styles, clipped CJK text, and only the merged origin's text;
covered cells never duplicate text. Insertion builds a real
`Table::of_grid` + `GraphicFrame::of_table`; cell editing rewrites only the
target text body, and row/column/width edits keep grid and frame geometry
consistent with at least 1x1. Existing merges are read-only in M4 (covered
cells and structural edits are refused). Table edits use 50-step undo and
save/reopen round-trip.

Animations map typed `Slide.timing.steps` when available, otherwise the engine
parses preserved `<p:timing>` XML into ordered `MoAnimation` entries. Entrance
Fade/FlyIn/Wipe/Appear and OnClick/WithPrevious/AfterPrevious round-trip
through a typed `Timeline` rebuilt with `Timeline::new` and
`Slide::with_animations`; unknown effects are read-only and keep their original
XML. Deleting a shape removes its animation references; duplicated shapes do
not copy animations. Preview is paint-only: Fade/FlyIn/Wipe/Appear use
opacity/translate/clip, step buttons expose the requested order, and exit
restores the static DTO drawing without undo or document mutation. PDF detects
table/chart graphic frames before layout and returns precise `Unsupported`
without a partial file; animations and preview state never change the static
PDF. Wasm-gc keeps the same DTO/API shapes with native-only I/O. Known limits:
merged-cell structural edits and merge/unmerge are out of scope, table
style/theme fidelity is approximate, animation is basic entrance only (no
paths/audio/triggers/curve editing), and copied shapes do not copy animations.

MoSheet M4 keeps `engines/xlsx` as the only package importing `@mbtexcel` and
`@mbtexcel/inspect`, and exposes MoOffice-owned `MoMergedRange`,
`MoDataValidation`, and `MoCellComment` DTOs. `merged_cells` is built from
`get_merge_cells` plus `get_merge_cells_info` origin values; raw refs and
unsupported nested/overlap diagnostics are retained, so the upstream union
helper cannot silently flatten unsupported source geometry. `merge_range`
rejects single cells, conflicts, and non-empty covered cells before calling
`merge_cells`; `unmerge_range` requires a full rectangle, refuses read-only
diagnosed merges and hidden covered data, and calls `unmerge_cells` only after
the checks. DTO-only painting uses frozen-aware origin/end coordinates, draws
the origin fill/CF/text once and centered, skips covered text/markers/internal
grid lines, and normalizes clicks inside a merge to the whole rectangle.
Merge metadata never moves chart anchors or changes CF/freeze state; comments
in covered cells survive merge/unmerge and save/reopen.

`MoDataValidation` parses sqref into one or more rectangles and accepts only
inline `List` formulas as enforceable items; range/named lists and all other
types remain `Unsupported` with their source formula/diagnostic.
`add_data_validation_list` is followed by a readback check of items and
allow_blank, clear operations target overlapping list rules while preserving
other ranges and refusing to delete unsupported rules, and cell commits check
the fresh display value against items/allow_blank, restoring the original
workbook and keeping the draft on rejection. `MoCellComment` maps classic
comments with cell/author/text/optional width/height, marks cells at the
top-right, resolves merged anchors to the origin, and add/replace/delete each
use one 50-step snapshot. Known limits are rectangular non-overlapping merge
only, inline-list validation only (the dependency reads `show_drop_down` back
as false), and classic plain-text comments only, with no nested/cross-sheet
merge, replies/threads/rich text/images/author management, or complete Excel
fidelity.

MoSlide M5 adds a DTO-only `MoPresentationState` in `editors/moslide` and
reuses the existing slide/shape/text/image/table/chart renderer for a
full-window, chrome-free presentation. Public app `Msg`s enter from the first
or current slide, forward F5/Shift+F5, and route every presentation key away
from editor commands. Entry commits pending text but restores the prior
undo/redo snapshot, so it creates no undo record; exit restores the original
slide/shape selection and leaves document bytes, dirty, and history unchanged.
`presentation_cues` groups On Click, With Previous, and After Previous into
real cue order, `@services.TimerSource` drives 16 ms ticks, and per-target
progress uses each `MoAnimation` delay/duration for Fade, directional FlyIn,
directional Wipe, and Appear. Slide changes use typed Fade/Push/Wipe with
speed-mapped durations; a slide transition completes before new-page entrance
cues start. Rapid input deterministically finalizes the old transition/cue
before starting the next, so no two slides remain after a transition. The
presentation header shows page/total, elapsed time, step, notes and
fullscreen state; N shows real `MoNotes` text or “本页无备注”, B toggles a
black screen, and Esc exits. `WindowControlSource` requests real native
fullscreen when the host supports it and otherwise reports windowed
presentation with the F control disabled. Presentation state never reaches
PDF, dirty, undo, or OOXML. Known limits are basic entrance/transition effects
only (no path/audio/video/trigger/exit-emphasis/SmartArt or PowerPoint easing),
speed-mapped transition durations, instant fallback for unsupported effects
with a diagnostic, and windowed fallback when native fullscreen is absent.

MoSheet M3 keeps `engines/xlsx` as the only package importing `@mbtexcel`,
`@mbtexcel/inspect`, or upstream `@xlsx` types. Charts stay in
`MoSheet.charts`, never in cell values. `Worksheet::charts()` supplies the
anchor, XML and drawing frame; `chart_kinds`/`chart_series`/`chart_title`
extract Col/Bar/Line/Pie, series labels and `c:f` ranges; each range is
resolved inside the same workbook and read cell-by-cell, with text/numeric
categories and numeric values only (`present=false` for missing/non-numeric
points). Unsupported chart types and corrupt XML keep their anchor/frame and a
readable diagnostic. `add_chart_with_options`/`delete_chart` back
selection-based insert/delete, producing real chart parts and embedded
workbooks while leaving cell data untouched.

`MoConditionalFormat` carries range/kind/thresholds/colors/icon style/operator/
values and dxf-resolved fill/font, never an upstream conditional-format or
style object; `MoFreezePanes` carries frozen rows/cols, top-left cell, active
pane, selection and the split diagnostic. The DTO-only renderer in
`editors/mosheet/grid_m3.mbt` draws charts, dataBars/colorScales/iconSets/
cellIs, clipping charts to the scroll area and painting them above cells but
below headers. Conditional fills are applied after the normal cell fill and
before cell text; selection/freeze lines and headers are last. Freeze-aware
`cell_rect_frozen`, `visible_range_frozen`, `hit_test_cell_frozen`,
`clamp_scroll_frozen` and `ensure_visible_frozen` keep scroll/click/edit/chart
coordinates consistent without duplicating frozen bands. Conditional-format
writes are append-only per range, clear only overlapping coverage, and insert/
delete/apply/clear/freeze changes all use 50-step undo and save/reopen
round-trips. Known limits are chart types limited to Col/Bar/Line/Pie, no chart
style/data-label/trendline fidelity, no drag/resize, the conditional-format
subset above, unsupported split panes, native-only XLSX I/O under wasm-gc, and
no print or PDF export.

MoSheet M2 keeps `engines/xlsx` as the only package importing
`@mbtexcel`/`@xlsx`; app/editors consume MoOffice DTOs only. Sparse cell maps
mean load and recalc visit actual used cells rather than the 1M×16K sheet.
Formula cells separate raw/formula text, fresh unformatted display, formatted
display, XLSX cached value, and `MoCalcError`. Loading seeds displays from the
previous DTO or cache, then a bounded 4096-formula recalc pass evaluates
chained, absolute, and basic quoted cross-sheet references with mbtexcel.
Fresh evaluation always wins over cached values; errors map to readable
codes/messages, upstream `#CALC!` becomes `#CYCLE!` with `cycle=true`, and
formulas beyond the cap display `#LIMIT!`. Saving writes fresh cached values
beside the original formulas, so save/reopen round-trips both.

Number formats are a DTO enum mapped to builtin 2/10 or `"¥"#,##0.00` /
`"$"#,##0.00`; the engine rebuilds the complete upstream style and changes
only the number format, preserving M1 font/fill/alignment/border properties.
Only numeric values and numeric formula results are formatted; the grid reads
`formatted_display` while the formula bar and edit drafts read raw input.
Sheet add/rename/delete/switch commands validate names, keep unique defaults,
preserve one undo snapshot per mutation, select an adjacent sheet on delete,
protect the last sheet, persist the active sheet, and round-trip names/order/
data. Renaming a sheet still referenced by a formula is rejected rather than
silently breaking references. Sheet switching is not undoable. Known limits
are no relative-reference translation on formula copy, no 3D/external links
or 300+ function expansion, a five-format numeric-only subset, rename
protection for referenced sheets, the 4096-formula cap, and native-only XLSX
I/O under wasm-gc.

MoWrite M2 keeps `engines/docx` as the only package importing
docx2html/pagelayout and exposes MoOffice-owned table/image/PDF DTOs.
`read_docx_annotated` supplies paragraph/run/table addresses; a table cell has
a stable `tbl[i]/tr[j]/tc[k]` address, row/column, border/shading/merge
metadata, page-local rectangle from `layout_table`, and paragraph indexes.
`MoDocPageItem` now has `Table` and real `Image` variants beside the M1
`Text`/`Rect`/`LineBreak`; `hit_test_cell` resolves cells from page DTO
rectangles and the renderer draws real borders, CJK text, and PNG/JPEG pixels.
`replace_cell_run_text`/`format_cell_run` validate cell editability, then
delegate to the M1 run splice and format plan; structural table operations are
rejected. Save/reopen preserves the 3x3 structure, neighboring cells, media
parts, `document.xml.rels`, and an injected unknown archive part byte-for-byte.
`export_pdf` serializes in-memory DOCX bytes, calls `render_docx` and
`render_pdf`, and returns a `%PDF-` artifact with page count and bytes; native
export is verified by `pdfinfo`, `pdfimages`, `pdftotext`, and `pdftoppm`,
while the wasm-gc stub reports native-only. The M2 baseline kept merged-cell
geometry read-only and had no row/column/merge/width editing; M4 supersedes
those limits for the fixture-covered rectangular paths while image editing and
full DOCX/PDF fidelity stay out of scope. MoSlide M0/M1/M2/M3/M4/M5,
MoSheet M0/M1/M2/M3/M4/M5, and MoWrite M0/M1/M2/M3/M4/M5 remain
regression-covered by the eight-package native gate (324/324 in this
branch); MoWrite M5 adds engine-backed find/replace, CJK/Unicode stats, and
cross-page hit navigation.
