# MoOffice 架构（MoSlide M1 + MoSheet M0）

MoOffice 的长期目标是单一 MoUI 壳承载多种文档类型，而不是为每个格式复制一套应用。
MoSlide M0/M1 已合并到 `main`（基线 `7a86b80`）；当前 MoSheet M0 增加第二条
vertical slice，同时保留原有 MoSlide 架构与行为。

## 分层

```text
app/                 共享 TEA model/update/view；只依赖 MoOffice DTO
editors/moslide/     幻灯片自绘 renderer、命中测试、handle 几何、缩略图
editors/mosheet/     虚拟表格 viewport、命中测试、grid paint、滚动/zoom 数学
engines/pptx/        pptx 适配器；拥有 MoOffice DTO 与编辑/保存操作
engines/xlsx/        xlsx 适配器；唯一接触 moonbitlang/mbtexcel 的 native 包
engines/xlsx_stub/   wasm-gc 同形 DTO 预览适配器，不执行 XLSX I/O
linux_skia/          平台入口：参数读取、文件注入、保存回调
macos_skia/          平台入口
windows_skia/        平台入口
web_wasm/            wasm-gc 平台入口；只提供网格预览
fixtures/            程序化生成的可复现 PPTX/XLSX
tools/fixture/       PPTX fixture 生成器
tools/xlsx_fixture/  XLSX fixture 生成器
tools/screenshot_m1/ MoSlide M1 截图状态
tools/screenshot_sheet_m0/ MoSheet M0 截图状态
core/                （后续）session、共享命令总线、undo/autosave
```

依赖方向固定为：

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx
                    -> editors/mosheet -> engines/xlsx  -> moonbitlang/mbtexcel
```

`@pptx` / `@presentation` / `@slide` 类型不会出现在 `app`、`editors` 或平台入口的
model/view 代码中。适配器公开 `PptxDocument`、`MoSlide`、`MoShape`、`MoFrame`、
`MoRun`、`MoRunFormat`、`MoInsertKind` 等 MoOffice-owned DTO。

`@xlsx` / `@mbtexcel` 类型同样只存在于 `engines/xlsx`。MoSheet 公开
`MoWorkbook`、`MoSheet`、`MoCell`、`MoCellAddress`、`MoCellKind`、
`MoCellStyle`、`MoXlsxError`，以及 `load` / `save` / `set_cell` / `cell_at`
等操作。app 的 `SheetState` 持有 DTO、active sheet、selected cell、zoom、dirty、
编辑草稿与历史。

## 文档切换

`app` 有最小 `DocKind::{MoSlide, MoSheet}` switch。标题栏 segmented control
只切换当前工作区；每边保留自己的 document、selection、dirty、save path 与历史。
M0 不尝试完整多文档 `DocumentSession` 重构。切回 MoSheet 时若已有 workbook 则
恢复其状态，没有则加载内置 XLSX demo。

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

view 不直接编辑 DTO；按钮、键盘、pointer 事件都只产生消息。切换
cell/sheet/doc kind 或保存前会提交 pending inline edit/formula draft。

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

## 单元格编辑、公式与保存

`set_cell` 先判断 `=` 前缀：公式通过 `Worksheet::set_cell_formula` 写入，普通值
按 bool / number / text 选择 mbtexcel setter。写入后立即重建该 sheet 的 DTO，
因此公式编辑在同一会话中可见。公式网格值来自 `calc_cell_typed`；无法计算时显示
raw formula/value，不伪造结果。

MoSheet M0 使用 workbook 字节快照实现 command-level undo/redo：每次实际 cell
变更前 `save()` 当前 workbook，undo/redo 时重新 `load()`。两个栈各最多 50 个
快照，任何新命令清空 redo。保存始终序列化当前 workbook，因此撤销后再保存会写入
回退后的状态。该实现与 MoSlide 的 snapshot history 同构，未来可迁入 `core/`
共享命令总线。

保存走 mbtexcel `write`；只在上游能保留的范围内保留未知 part 与样式，不声明
full-fidelity XLSX 编辑。CLI 打开的文档保存回来源路径，demo 保存为
`mosheet-demo-edited.xlsx`。

## wasm-gc seam

`moonbitlang/mbtexcel@0.4.1` 的 `supported_targets` 是 native/wasm/js，没有
`wasm-gc`。模块级依赖不能直接 cfg-gate 单个 import 解决，因此 M0 增加
`engines/xlsx_stub/`：

- native：`app` 与 `editors/mosheet` 通过 `#cfg(target="native")` import
  `moui-mbt/mooffice_xlsx`，使用真实引擎。
- wasm-gc：同一个 alias 切换为 `moui-mbt/mooffice_xlsx_stub`，public DTO 相同，
  demo 提供预览网格；`load`/`save`/`set_cell` 发出明确 native-only 错误。
- web scaffold 因此继续 `moon check --target wasm-gc` 编译，但 Web 不具备
  XLSX 往返能力，README 明确记录，不假装成功。

## MoSlide 保留行为

MoSlide M0/M1 的选择、移动/缩放、原位文本、格式、shape/slide 增删排序、50 步
undo/redo、真实缩略图和保存重开均保持不变。`editors/moslide` 按 z-order 逆序
命中 shape，绘制 1.5px selection 与 8 个 handle；交互渲染不使用 `pagelayout`。
文本 overlay 保留首个 run 的字体属性，移动 clamp 到 slide bounds，图片缩放保留
初始 aspect。M1 的已知简化（single selection、plain-text overlay、简化文本
layout、图片/媒体占位、transform 命中近似）继续有效。

## 未来接缝

- `engines/docx` 与 `editors/mowrite` 可按相同边界加入，先完成 MoWrite M0 再扩展。
- `core/` 将承载跨应用 session、共享命令总线、undo/redo 与 autosave；当前两套
  字节快照历史是以后接入该层的临时实现。
- MoSlide 的 `pagelayout` 只保留给未来只读/PDF 路径；MoSheet 保持自绘虚拟网格。
- 单一 MoUI 壳保持平台无关；平台差异只在 entrypoint 与文件 I/O 回调。
