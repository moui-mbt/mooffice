# MoOffice 架构（MoSlide M1 + MoSheet M0 + MoWrite M0）

MoOffice 的长期目标是单一 MoUI 壳承载多种文档类型，而不是为每个格式复制一套应用。
MoSlide M0/M1 与 MoSheet M0 已合并到 `main`，当前工作基线为 `fbf938b`。本分支
增加第三条 vertical slice **MoWrite M0**：DOCX 打开、真实首页、正文段落选择/
纯文本编辑、source-pinned splice 保存与重开；MoSlide 与 MoSheet 行为保持不变，
且不带参数启动仍默认加载 MoSlide。

## 分层

```text
app/                       共享 TEA model/update/view；只依赖 MoOffice DTO
editors/moslide/           幻灯片自绘 renderer、命中测试、handle、缩略图
editors/mosheet/           虚拟表格 viewport、命中测试、grid paint、滚动/zoom
editors/mowrite/           DOCX 页面 viewport、文本命中、纸张/文字/占位绘制
engines/pptx/              pptx 适配器；拥有 MoOffice DTO 与编辑/保存操作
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
tools/screenshot_sheet_m0/ MoSheet M0 截图状态
tools/screenshot_mowrite_m0/ MoWrite M0 截图状态
core/                      （后续）session、共享命令总线、undo/autosave
```

依赖方向固定为：

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx
                    -> editors/mosheet -> engines/xlsx  -> moonbitlang/mbtexcel
                    -> editors/mowrite -> engines/docx  -> docx2html/pagelayout
```

`@pptx` / `@presentation` / `@slide` 类型不会出现在 `app`、`editors` 或平台入口的
model/view 代码中。适配器公开 `PptxDocument`、`MoSlide`、`MoShape`、`MoFrame`、
`MoRun`、`MoRunFormat`、`MoInsertKind` 等 MoOffice-owned DTO。

`@xlsx` / `@mbtexcel` 类型同样只存在于 `engines/xlsx`。MoSheet 公开
`MoWorkbook`、`MoSheet`、`MoCell`、`MoCellAddress`、`MoCellKind`、
`MoCellStyle`、`MoXlsxError`，以及 `load` / `save` / `set_cell` / `cell_at`
等操作。app 的 `SheetState` 持有 DTO、active sheet、selected cell、zoom、dirty、
编辑草稿与历史。

`@docx` / `@pagelayout` 类型只存在于 `engines/docx`。MoWrite 公开 `MoDoc`、
`MoDocParagraph`、`MoDocRun`、`MoDocPage`、`MoDocPageItem`、`MoDocColor`、
`MoDocxError`，以及 `load` / `save` / `replace_paragraph_text`。app 的
`WriteState` 只持有这些 DTO、页码、段落选择、viewport、dirty、编辑草稿与历史。

## 文档切换与状态隔离

`app` 的 `DocKind::{MoSlide, MoSheet, MoWrite}` 是最小 workspace switch。标题栏
segmented control 只切换当前工作区；每个工作区保留自己的 document/DTO、
selection、dirty、save path、编辑状态与 undo/redo 历史：

- `Model` 顶层字段继续承载 MoSlide 的 `document`、`selected`、dirty 与历史。
- `SheetState` 承载 MoSheet workbook、sheet/cell 选择、滚动/zoom 与历史。
- `WriteState` 承载 `MoDoc`、当前页、段落选择、滚动/zoom、编辑草稿与历史。

切换前若当前工作区有 pending edit，会先提交：MoSlide 提交文本 overlay，
MoSheet 提交 cell/formula draft，MoWrite 提交段落 draft。切回已有工作区时恢复
其状态；尚无 DOCX 时加载内置 MoWrite demo。M0 不尝试完整多文档
`DocumentSession` 重构，默认启动页仍是 MoSlide。

## 命令与状态

所有文档修改都经 `app.Msg` 与 `update_with_save`。MoSlide M1 的命令面保持：

- 加载与选择：`LoadDemo` / `LoadBytes` / `SelectSlide` / `ClearSelection`。
- 画布输入：`CanvasPointer`（Down/Move/Up/Cancel）与 `CanvasKey`。
- shape 编辑：`DeleteSelected` / `NudgeSelected` / `DuplicateShape` /
  `BringForward` / `SendBackward` / `StartTextEditSelected` /
  `TextDraftChanged` / `CommitText` / `CancelTextEdit`。
- 格式、插入与幻灯片管理：`ToggleBold` / `ToggleItalic` / `ChangeFontSize` /
  `SetTextColor` / `SetAlignment` / `InsertShape` / `AddSlide` /
  `DuplicateSlide` / `DeleteSlide` / `MoveSlideUp` / `MoveSlideDown`。
- 历史与保存：`Undo` / `Redo` / `Save`。

MoSheet M0 的命令面：

- 加载：`LoadSheetDemo` / `LoadSheetBytes`；CLI 字节由 `Model::new` 按
  `.xlsx` / `.xlsm` 扩展名路由到 MoSheet。
- sheet/cell：`SelectSheet` / `SelectCell` / `SheetPointer` / `SheetKey` /
  `SheetScroll` / `SheetZoomBy`。
- 编辑：`StartCellEdit` / `CellDraftChanged` / `CommitCell` /
  `CancelCellEdit` / `FormulaDraftChanged` / `CommitFormula`。
- 历史与保存：`Undo` / `Redo` / `Save`，均按当前 `DocKind` 分发。

MoWrite M0 的命令面：

- 加载：`LoadWriteDemo` / `LoadWriteBytes`；CLI 字节由 `Model::new` 按
  `.docx` 扩展名路由到 MoWrite。
- 页面/段落：`SelectWritePage` / `SelectWriteParagraph` /
  `WritePointer`（点击命中、wheel 滚动、Ctrl/Cmd+wheel zoom）/
  `WriteKey`（PageUp/PageDown/Enter/F2/Escape/Ctrl/Cmd+Z/Y）/
  `WriteZoomBy`。
- 编辑：`StartWriteParagraphEdit` / `WriteDraftChanged` /
  `CommitWriteParagraph` / `CancelWriteParagraphEdit`。
- 历史与保存：`Undo` / `Redo` / `Save`，均按当前 `DocKind` 分发。

view 不直接编辑 DTO；按钮、键盘、pointer 事件都只产生消息。切换段落/页码/
doc kind 或保存前会提交 pending edit。

## DOCX 适配器边界与页面模型

`engines/docx` 的 reading path：

1. `docx2html.read_docx_annotated(BytesView)` 返回 mutation-safe annotated
   result；适配器保存 document、main story source 与源字节。
2. 只遍历 document 的直接正文段落，为每个段落保留 `p[3]` 地址，为每个 run
   保留 `p[3]/r[2]` 地址与原文。M0 editable set 是“恰好一个 run，且 run 内
   全部是 `Text`”；多 run、tab/换行/域、超链接/字段等会得到明确的
   `unsupported_reason`，不静默改写。
3. `pagelayout.docx.render_docx(Bytes)` 生成真实 `PageModel`。适配器把
   `GlyphRun` 转成 `MoDocTextItem`（位置、baseline、size、宽度、字体、
   bold/italic、颜色），把 `Rect` 转成 `MoDocRectItem`，把 `Image` 转成
   `MoDocImageItem`；`Graphic` 只保留真实几何占位框并标注“M0 占位”。

页面 text run 到源段落的映射按 `PageModel` 中 glyph run 的顺序拼接文本流，再
依次查找每个源段落的 `plain_text` 区间。CJK/空格可能被上游拆成多个 run，但
顺序保留，因此同一段落内的 run 都能映射回段落地址。若任何行无法映射，适配器
会加入一条 UI 可见 note，且点击高亮只覆盖已映射行，不伪造段落归属。

`editors/mowrite` 只消费 DTO：

- `WritePageViewport` 提供 fit scale、0.5×–2.5× zoom、scroll clamp、
  `page_rect`、`text_rect` 与 `hit_test_paragraph` 纯函数。
- 一个 `measured_canvas` 绘制当前页：纸张阴影/边框、真实 glyph text、矩形、
  图片/矢量占位与选中段落高亮。所有位置来自 `pagelayout`，不使用伪造排版。
- 左栏只显示真实页数与当前页；上一页/下一页与页码点击只产生消息。编辑框位于
  底部，绑定 selected paragraph draft；提交后才进入 DTO。

## 段落编辑与 splice 保存边界

`MoDoc::replace_paragraph_text` 的执行边界：

1. 校验段落 index、`editable` 与单 run 地址，拒绝 unsupported 内容。
2. 使用 `plan_run_text_replacement(annotated, story, at_relative=run.address,
   expect=old_text, text=new_text)` 产生 plan；`expect` 保证源文本仍是读取时
   的 pinned 内容。
3. 使用 `splice_docx(source_bytes, plan)` 原位替换目标 run 文本，复制未修改的
   ZIP part，避免无条件重建整份 DOCX。
4. 对 spliced bytes 重新执行 `MoDoc::load`，刷新 paragraph/run 地址与
   `pagelayout` 页面模型，避免旧 plan/旧布局残留。

app 在每次实际段落修改前调用当前 `MoDoc::save()` 取得字节快照，成功 splice 后
push 到有界 50 步 undo stack 并清空 redo。undo/redo 通过重新 `MoDoc::load`
恢复文档；保存始终序列化当前状态，因此撤销后保存会写入回退后的文本。切换段落、
页码、doc kind 或保存前都会提交 pending draft。保存失败会把上游 `DocxError`
转成状态栏可读错误，不吞掉。

CLI 打开的 `.docx` 保存回来源路径；内置 demo 保存到当前目录的
`mowrite-demo-edited.docx`。M0 不支持表格、页眉页脚、脚注、批注、公式、文本框、
图片或多 run 段落编辑，也不声明完整 OOXML fidelity；未修改 part 的保留范围由
上游 splice 决定。

## MoSheet 模型与虚拟网格

`engines/xlsx` 把 workbook 转成 sparse `Map[String, MoCell]`，以 A1 reference
为 key；`MoSheet` 使用 XLSX 最大范围 1,048,576 行 × 16,384 列，不为空 cell
创建对象。读取时通过 public `rows()` / `columns()` 遍历实际使用的行列，并用
`get_cell`、`get_cell_formula`、`get_cell_value_raw`、`get_cell_style` 与
`calc_cell_typed` 构造 DTO。

`editors/mosheet` 只有一套 `GridViewport` 数学：

- `cell_rect` / `hit_test_cell` / `visible_range` / `move_address` /
  `ensure_visible` / `clamp_scroll` 都是纯函数。
- 一个 `measured_canvas` 绘制整个可见范围，只循环 first..last visible
  row/column；header 固定，cell 内容按 scroll 偏移。
- 选择框是 canvas overlay，不写入 workbook。默认列宽 104px、row height 24px，
  随 zoom（0.5×–2.5×）缩放；滚动与 zoom 更新 app state。
- 编辑 overlay 是覆盖在 selected cell 上的 MoUI `text_field`，公式栏是独立
  文本字段；两者都只发消息。

`set_cell` 先判断 `=` 前缀：公式通过 `Worksheet::set_cell_formula` 写入，普通值
按 bool / number / text 选择 mbtexcel setter。公式网格值来自 `calc_cell_typed`；
无法计算时显示 raw formula/value，不伪造结果。MoSheet 使用 workbook 字节快照
实现 50 步 command-level undo/redo；保存走 mbtexcel `write`，CLI 文档写回来源
路径，demo 写 `mosheet-demo-edited.xlsx`。

## wasm-gc seam

`moonbitlang/mbtexcel@0.4.1` 与 DOCX 依赖链都不提供可往返的 `wasm-gc` I/O。
模块级依赖不能直接 cfg-gate 单个 import 解决，因此分别增加同形 stub：

- native：`app` 与对应 editors 通过 `#cfg(target="native")` import
  `moui-mbt/mooffice_xlsx` / `moui-mbt/mooffice_docx`，使用真实引擎。
- wasm-gc：同一个 alias 切换为 `moui-mbt/mooffice_xlsx_stub` /
  `moui-mbt/mooffice_docx_stub`，public DTO 相同，demo 提供预览。
- stub 的 `load`/`save`/`set_cell`/`replace_paragraph_text` 明确返回
  native-only 错误；不假装 I/O 成功。
- web scaffold 因此继续 `moon check --target wasm-gc` 编译，但 Web 不具备
  XLSX/DOCX 往返能力，README 明确记录。

## MoSlide 保留行为

MoSlide M0/M1 的选择、移动/缩放、原位文本、格式、shape/slide 增删排序、50 步
undo/redo、真实缩略图和保存重开均保持不变。`editors/moslide` 按 z-order 逆序
命中 shape，绘制 1.5px selection 与 8 个 handle；交互渲染不使用 `pagelayout`。
文本 overlay 保留首个 run 的字体属性，移动 clamp 到 slide bounds，图片缩放保留
初始 aspect。M1 的已知简化（single selection、plain-text overlay、简化文本
layout、图片/媒体占位、transform 命中近似）继续有效。

## 未来接缝

- `core/` 将承载跨应用 session、共享命令总线、undo/redo 与 autosave；当前
  MoSlide/MoSheet/MoWrite 三套字节快照历史是以后接入该层的临时实现。
- MoWrite 后续可在同一 adapter boundary 中增加多 run 拼接替换、表格/页眉页脚
  只读与更精细的 OOXML fidelity；M0 不承诺这些能力。
- MoSlide 的 `pagelayout` 只保留给未来只读/PDF 路径；MoSheet 保持自绘虚拟网格。
- 单一 MoUI 壳保持平台无关；平台差异只在 entrypoint 与文件 I/O 回调。
