# MoOffice 架构（MoSlide M2 + MoSheet M2 + MoWrite M1）

MoOffice 的长期目标是单一 MoUI 壳承载多种文档类型，而不是为每个格式复制一套应用。
MoSlide M0/M1/M2、MoSheet M0/M1 与 MoWrite M0/M1 已合并到 `main`；MoSlide
M2 由 PR #5 合并，MoSheet M1 由 PR #6 合并，MoWrite M1 由 PR #7 合并到
`95a8ea093b12890d7a09af90917ebcec990853de`，因此不再有活跃的
`wzzc-dev/mooffice-mowrite-m1` 分支。当前工作基线为 `main@95a8ea09`。当前
分支 `wzzc-dev/mooffice-sheet-m2` 交付 **MoSheet M2**：公式依赖重算/错误、
数字格式与工作表生命周期。MoSlide M0/M1/M2、MoSheet M0/M1 与 MoWrite M0/M1
行为保持不变，且不带参数启动仍默认加载 MoSlide。

## 分层

```text
app/                       共享 TEA model/update/view；只依赖 MoOffice DTO
editors/moslide/           幻灯片自绘 renderer、命中测试、handle、缩略图
editors/mosheet/           虚拟表格 metrics/viewport、范围命中、grid paint、resize
editors/mowrite/           DOCX 页面 viewport、文本命中、纸张/文字/占位绘制
engines/pptx/              pptx 适配器；拥有 MoOffice DTO、媒体解析与编辑/保存
engines/pdf_export/        native-only PPTX→PDF seam，拥有 FontRegistry 接线
engines/pdf_export_stub/   wasm-gc 同形 PDF API，明确返回 native-only
engines/xlsx/              xlsx 适配器；唯一接触 moonbitlang/mbtexcel 的 native 包
engines/xlsx_stub/         wasm-gc 同形 DTO 预览适配器，不执行 XLSX I/O
engines/docx/              docx2html/pagelayout 的唯一 native 边界与 splice 操作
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
tools/screenshot_sheet_m0/ MoSheet M0 截图状态
tools/screenshot_sheet_m1/ MoSheet M1 截图状态
tools/screenshot_sheet_m2/ MoSheet M2 截图状态（公式/格式/工作表）
tools/screenshot_mowrite_m0/ MoWrite M0 截图状态
tools/screenshot_mowrite_m1/ MoWrite M1 截图状态
tools/pdf_export_demo/      native PDF 证据导出 CLI
core/                      （后续）session、共享命令总线、undo/autosave
```

依赖方向固定为：

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx + ooxml/opc
                    -> app -> engines/pdf_export -> pagelayout/pptx + pagelayout/pdf
                    -> editors/mosheet -> engines/xlsx  -> moonbitlang/mbtexcel
                    -> editors/mowrite -> engines/docx  -> docx2html/pagelayout
```

`@pptx` / `@presentation` / `@slide` 类型不会出现在 `app`、`editors` 或平台入口的
model/view 代码中。适配器公开 `PptxDocument`、`MoSlide`、`MoShape`、`MoFrame`、
`MoParagraph`、`MoRun`、`MoRunFormat`、`MoImage`、`MoInsertKind` 等
MoOffice-owned DTO。`MoImage` 同时携带原始 media bytes、MIME、OPC part 名、
像素尺寸、矩形 crop 和可读诊断；renderer 只消费这些字段，不重新打开 PPTX。

`@pagelayout_pptx` / `@pagelayout_pdf` 类型只存在于 `engines/pdf_export`。
该包只接收当前内存 PPTX bytes，返回 `MoPdfResult`（PDF bytes、页数、字体替换
列表）；app 不接触 `pagelayout` 的 model、font 或 renderer 类型。

`@xlsx` / `@mbtexcel` 类型同样只存在于 `engines/xlsx`。MoSheet 公开
`MoWorkbook`、`MoSheet`、`MoCell`、`MoCellAddress`、`MoCellKind`、
`MoCellValue`、`MoCellStyle`、`MoStyleEdit`、`MoNumberFormat`、
`MoCalcError`、`MoUsedRange`、`MoRecalcInfo`、`MoXlsxError`，以及
`load` / `save` / `set_cell_value` / `set_range` / `clear_range` /
`set_style_range` / `set_number_format_range` / `recalculate_all` /
`recalculate_with_limit` / `add_sheet` / `rename_sheet` / `delete_sheet` /
`set_row_height` / `set_col_width` 等操作。`MoCellValue`
显式区分空白、字符串、数值、布尔与公式；`MoCellStyle` 暴露 bold、italic、
font_size_pt、font_color_hex、fill_hex、align、font_family、has_border、
number_format、语义 `number_format_kind` 与原始 style_id。`MoCell` 分开保存
raw/formula、新鲜 `display`、格式化 `formatted_display`、XLSX cached
`cached_display` 与 `MoCalcError?`；`MoSheet` 用稀疏
`Map[String, MoCell]` 保存 cell，带 workbook 顺序 `index`、稀疏
`used_range`，并用以 1 为起点的 `Map[Int32, Double]` 保存显式行高（pt）与
列宽（Excel 字符单位），同时携带 workbook 默认真值与只读 merged_ranges。
app 的 `SheetState` 只持有这些 DTO、active sheet、anchor/active cell、
clipboard、zoom、dirty、编辑 drafts、resize 状态与历史，不接触
`@xlsx.Style`。

`@docx` / `@pagelayout` 类型只存在于 `engines/docx`。MoWrite 公开 `MoDoc`、
`MoDocParagraph`、`MoDocRun`、`MoDocRunFormat`、`MoDocAlign`、`MoDocPage`、
`MoDocPageItem`（含 `Text` / `Rect` / `Image` / `LineBreak` / `Unsupported`）、
`MoDocTextItem`、`MoDocColor` 与 `MoDocxError`；页面带一基页码、pt 尺寸和页面
项，文本项带 `paragraph_index` / `run_index` 回映。操作面为
`load` / `save` / `replace_paragraph_text`（M0 单 run 兼容路径）/
`replace_run_text` / `format_run` / `set_paragraph_alignment` /
`insert_paragraph_after` / `delete_paragraph`。app 的 `WriteState` 只持有这些
DTO、当前页、段落/run 选择、viewport、dirty、编辑草稿与历史。
MoSlide M2 的 PDF 输出路径、页数、字节数与错误仍放在 `Model` 顶层，和
MoSlide 文档状态绑定，不进入 MoSheet/MoWrite。

## 文档切换与状态隔离

`app` 的 `DocKind::{MoSlide, MoSheet, MoWrite}` 是最小 workspace switch。标题栏
segmented control 只切换当前工作区；每个工作区保留自己的 document/DTO、
selection、dirty、save path、编辑状态与 undo/redo 历史：

- `Model` 顶层字段继续承载 MoSlide 的 `document`、`selected`、run 选择、
  run/文本草稿、dirty、PDF 状态与历史。
- `SheetState` 承载 MoSheet workbook、sheet/cell 选择、滚动/zoom 与历史。
- `WriteState` 承载 `MoDoc`、当前页、段落选择、滚动/zoom、编辑草稿与历史。

切换前若当前工作区有 pending edit，会先提交：MoSlide 提交当前 run 或文本 overlay，
MoSheet 提交 cell/formula draft，MoWrite 提交段落 draft。切回已有工作区时恢复
其状态；尚无 DOCX 时加载内置 MoWrite demo。M2 不尝试完整多文档
`DocumentSession` 重构，默认启动页仍是 MoSlide。MoSlide 在切换 shape/slide、
格式命令、插入图片、保存、undo/redo、PDF 导出与幻灯片管理前都会提交 pending
run 草稿；切换 shape 时只有同一个 shape 保留 run 选择，否则清空。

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

文本 shape 的 `StartTextEditSelected` 优先进入 run 模式；没有 run 的旧 shape
仍使用 plain-text overlay。`CommitTextAndNewParagraph` 在一次 undo 快照内提交
当前 run 并插入新段落，`Backspace` 只在当前 run 内删除，不跨段合并。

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

MoWrite M1 的命令面：

- 加载：`LoadWriteDemo` / `LoadWriteBytes`；CLI 字节由 `Model::new` 按
  `.docx` 扩展名路由到 MoWrite。
- 页面/段落：`SelectWritePage` / `SelectWriteParagraph` /
  `SelectWriteRun` /
  `WritePointer`（点击命中、wheel 滚动、Ctrl/Cmd+wheel zoom）/
  `WriteKey`（PageUp/PageDown/Enter/F2/Escape/Ctrl/Cmd+Z/Y）/
  `WriteZoomBy`。
- 编辑：`StartWriteParagraphEdit` / `WriteDraftChanged` /
  `CommitWriteParagraph` / `CancelWriteParagraphEdit`。
- run/段落格式：`WriteToggleBold` / `WriteToggleItalic` /
  `WriteToggleUnderline` / `WriteSetFontSize` / `WriteSetColor` /
  `WriteSetAlignment`；`ToggleWriteTextInspector` 折叠/展开右侧检查器。
- 段落结构：`InsertWriteParagraph` / `DeleteWriteParagraph`。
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

## PDF export 边界与 native-only seam

`engines/pdf_export/export_pdf(Bytes)` 的顺序固定为：

1. `@pagelayout_pptx.layout_presentation(pptx_bytes, allow_bundled_fallbacks=true)`
   生成 layout model；layout 自带 `FontRegistry`，bundled CJK fallback 可覆盖
   demo 的 `Noto Sans SC` 文本。
2. `@pagelayout_pdf.render_pdf(layout.model, options=RenderOptions::new(
   fonts=layout.fonts))` 使用**同一个** FontRegistry 渲染 PDF；避免 layout 与
   PDF 字体选择不一致。
3. 返回 `MoPdfResult { bytes, pages, font_substitutions }`。layout/render
   的 upstream 错误被捕获成 `MoPdfError::PdfFailed`，app 把它显示为可读错误，
   不把部分/空 PDF 当成功。

app 的 `ExportPdf` 先提交 pending run 编辑，再调用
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
CJK，像素检查确认图片区域不是占位色块。

## DOCX 全篇页面 DTO、多 run 与编辑边界

`engines/docx` 的 reading path：

1. `docx2html.read_docx_annotated(BytesView)` 返回 mutation-safe annotated
   result；适配器保存 document、main story source 与源字节。
2. 只遍历 document 的直接正文段落，为每个段落保留稳定地址 `p[3]`、段落
   对齐和 `plain_text`，为每个 run 保留 `p[3]/r[2]`、原文及
   `MoDocRunFormat`（bold / italic / underline / font_size_pt / font_family /
   color）。M1 的可编辑集合是“至少一个 run，且每个 run 的子节点全为纯文本”；
   多 run 现在是正常路径。段落含 tab/换行/域、超链接/字段、表格、图片、页眉
   页脚、评论等复杂内容时会得到 `unsupported_reason`，不静默改写。
3. `pagelayout.docx.render_docx(Bytes)` 生成真实 **全篇** `PageModel`。适配器
   把每个 page 的 `GlyphRun` 转成 `MoDocTextItem`（位置、baseline、size、
   width、字体、bold/italic、颜色和源段落/run 回映），把 `Rect` 转成
   `MoDocRectItem`，把 `Image` 转成带真实几何的 `MoDocImageItem`；`Graphic`
   只保留真实几何占位框并标注 unsupported。glyph text 内含换行时额外生成
   `LineBreak` 页面项；真实 OOXML page break 由 `pagelayout` 分成独立页面，
   而不是伪造一条“换行文本”。`MoDocPage` 带一基页码 `number`、`width_pt`、
   `height_pt` 和 items；`MoDoc` 公开 `page_count`、`page_at`、
   `page_for_paragraph`、`paragraph_count` 与 `editable`。

页面 text run 到源段落/run 的映射按 `PageModel` 中 glyph run 的顺序拼接
文本流，再依次查找每个源段落的 `plain_text` 区间，并在段落内按各 run 的文本
长度定位源 run。CJK/空格可能被上游拆成多个 glyph run，但顺序保留，因此每个
页面文本项都能回映到 `p[i]` 和 `p[i]/r[j]`。若任何行无法映射，适配器会加入
UI 可见 note，点击高亮只覆盖已映射行，不伪造归属。表格、图片、页眉页脚或未知
page item 若 `pagelayout` 报 unsupported，DTO 保留可读 note/真实几何占位框，
不会伪造排版文字。

### 页面渲染、导航与缓存失效

`editors/mowrite` 只消费 DTO：

- `WritePageViewport` 提供 fit scale、0.5×–2.5× zoom、scroll clamp、
  `page_rect`、`text_rect` 与 `hit_test_text` / `hit_test_paragraph` 纯函数。
  `hit_test_text` 返回 `{ paragraph_index, run_index }`，命中来自实际
  `MoDocTextItem` 的页面矩形，而不是固定网格。
- 一个 `measured_canvas` 绘制当前页：纸张阴影/边框、真实 glyph text、矩形、
  图片/矢量占位、`LineBreak` 与选中段落/run 高亮。所有位置来自
  `pagelayout`，不使用伪造排版。
- 左栏列出所有真实页 `第 1 页..第 N 页` 并高亮当前页；点击页码、上一页/
  下一页按钮、`PageUp`/`PageDown` 和滚轮都只产生 `Msg`。页面切换只改
  `page_index`/滚动位置，不重建文档。
- 页面模型在 adapter 内由当前 DOCX 状态全篇生成；**任何**文本、run 格式、
  段落对齐、插入或删除命令都经 splice 后重新 `MoDoc::load`，重新分页并替换
  全部页面 DTO。因此页面缓存失效条件是“任何内容或结构编辑”；页面导航、缩放、
  滚动和选择不触发失效率。当前没有跨命令保留的 per-page cache，避免编辑后
  显示旧页。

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
  编辑一个 run 后保存并断言未知 part 逐字节保持。M1 不声明完整 OOXML
  fidelity，表格/图片/页眉页脚等未建模内容仍可能有上游限制。

app 在每次实际修改前用当前 `MoDoc::save()` 取得字节快照，成功后 push 到有界
50 步 undo stack 并清空 redo。undo/redo 重新 `MoDoc::load` 恢复文档；保存始终
序列化当前状态，因此撤销后保存会写入回退后的文本。切换段落、页面、文档或保存
前都会提交 pending run draft；格式、对齐、插入、删除、保存和 undo/redo 前也
先提交 pending 编辑。保存失败会把上游 `DocxError` 转成状态栏可读错误，不吞掉。

CLI 打开的 `.docx` 保存回来源路径；内置 demo 保存到当前目录的
`mowrite-demo-edited.docx`。M1 的 fixture 是 3 页、14 段、含真实 OOXML page
break 与三 run 混合格式；保存/重开断言页数、段落顺序、CJK 文本、run 数与格式
子集保持。证据见 `docs/evidence/mowrite-m1.json`、`docs/images/mowrite-m1.png`
与 `docs/evidence/screenshot.md`。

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
  `insert_paragraph_after`/`delete_paragraph`/`export_pdf` 明确返回
  native-only 错误；不假装 I/O 或 PDF 成功。`xlsx_stub` 同步 M2 的
  `MoNumberFormat`/`MoCalcError`/`MoUsedRange`/`MoRecalcInfo` 形状、
  数字格式与工作表预览命令，但 `recalculate_all` 不求值真实公式，
  `load`/`save` 仍报 native-only。
- web scaffold 因此继续 `moon check --target wasm-gc` 编译，但 Web 不具备
  XLSX/DOCX 往返与 PDF 导出能力，README 明确记录。

## MoSlide M2 保留行为与边界

MoSlide M0/M1 的选择、移动/缩放、原位文本、格式、shape/slide 增删排序、50 步
undo/redo、真实缩略图和保存重开均保持不变。`editors/moslide` 按 z-order 逆序
命中 shape，绘制 1.5px selection 与 8 个 handle；交互渲染不使用 `pagelayout`。
M2 renderer 从 `MoImage` 绘制真实 PNG/JPEG、从 `MoRun` 逐 run 绘制文本；缩略图
与主画布使用同一 DTO 和同一 paint 路径。

M2 仍是 **run 级富文本**：没有跨 run 的文字范围选择/格式化；Enter 新增段落，
Backspace 不跨段合并；图片缩放保留初始 aspect，但旋转 shape 的命中框仍是未旋转
frame 的近似；PDF 是静态导出，不支持打印对话框或 PDF 编辑。未知图片格式保留
bytes 但显示诊断，不渲染假图。所有这些降级在 UI/README 可见。

## 未来接缝

- `core/` 将承载跨应用 session、共享命令总线、undo/redo 与 autosave；当前
  MoSlide/MoSheet/MoWrite 三套字节快照历史是以后接入该层的临时实现。
- MoWrite 后续可在同一 adapter boundary 中增加跨 run 范围替换、表格/页眉页脚
  只读、更多 run 属性写回与更精细的 OOXML fidelity；M1 不承诺这些能力。
- MoSlide 后续可在同一 OPC media 边界增加更多 raster 格式、非矩形 crop 与
  SVG；当前 M2 的 `pagelayout` 只用于 native PDF，MoSheet 保持自绘虚拟网格。
- 单一 MoUI 壳保持平台无关；平台差异只在 entrypoint 与文件 I/O 回调。

## English Summary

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
I/O under wasm-gc. MoSlide M0/M1/M2, MoSheet M0/M1, and MoWrite M0/M1 behavior
remain regression-covered by the 125-test eight-package native gate.
