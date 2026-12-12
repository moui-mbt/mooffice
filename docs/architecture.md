# MoOffice 架构（M1）

MoOffice 的长期目标是单一 MoUI 壳承载多种文档类型，而不是为每个格式复制一套应用。
M1 只实现 MoSlide 编辑 MVP，但目录与依赖方向已经为 MoSheet、MoWrite 留出接缝。

## 分层

```text
app/                 共享 TEA model/update/view；只依赖 MoOffice DTO
editors/moslide/     幻灯片自绘 renderer、命中测试、handle 几何、缩略图
engines/pptx/        pptx 引擎适配器；拥有 MoOffice DTO 与编辑/保存操作
linux_skia/          平台入口：参数读取、文件注入、保存回调
macos_skia/          平台入口
windows_skia/        平台入口
web_wasm/            平台入口；本阶段使用内置演示
fixtures/            程序化生成的可复现 PPTX
tools/fixture/       fixture 生成器
tools/screenshot_m1/ 可复现 M1 截图状态（selection + in-place editor）
core/                （后续）session、共享命令总线、undo/autosave
```

依赖方向固定为：

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx
```

`@pptx` / `@presentation` / `@slide` 类型不会出现在 `app`、`editors` 或平台入口的
model/view 代码中。适配器公开 `PptxDocument`、`MoSlide`、`MoShape`、`MoFrame`、
`MoRun`、`MoRunFormat`、`MoInsertKind` 等 MoOffice-owned DTO。

## 命令与状态

所有文档修改都经 `app.Msg` 与 `update_with_save`。M1 的命令面：

- 加载与选择：`LoadDemo` / `LoadBytes` / `SelectSlide` / `ClearSelection`。
- 画布输入：`CanvasPointer`（Down/Move/Up/Cancel）与 `CanvasKey`；view 只发
  raw 输入，app 的 `update` 做命中测试和命令分发。
- shape 编辑：`DeleteSelected` / `NudgeSelected` / `DuplicateShape` /
  `BringForward` / `SendBackward` / `StartTextEditSelected` /
  `TextDraftChanged` / `CommitText` / `CancelTextEdit`。
- 格式：`ToggleBold` / `ToggleItalic` / `ChangeFontSize` / `SetTextColor` /
  `SetAlignment`。
- shape 插入：`InsertShape(InsertTextBox|InsertRectangle|InsertEllipse|InsertLine)`。
- 幻灯片管理：`AddSlide` / `DuplicateSlide` / `DeleteSlide` / `MoveSlideUp` /
  `MoveSlideDown`。
- 历史与保存：`Undo` / `Redo` / `Save`。M0 的标题编辑消息保留为兼容别名，
  实际走同一条文本编辑命令路径。

view 不直接编辑 DTO；按钮、键盘、pointer 事件都只产生消息。

## Selection、move/resize 与文本编辑

`editors/moslide` 按 z-order 逆序命中 shape，返回最上层 id；线条四周有 5px 容差。
选中 shape 后绘制 1.5px 边框和 8 个 9×9 handle，handle 按顺时针顺序暴露为
`MoHandle`。选择 overlay 是纯 paint，不进入文档模型，因此不会污染保存输出。

拖动开始时 app 从当前文档序列化一份 undo 快照，并保存初始 frame 和指针起点；
拖动过程中按画布 scale 把像素位移换算为 EMU，更新 `PptxDocument::set_shape_frame`。
一次拖动只推入一个 undo 快照，pointer up 后结束。移动 clamp 到 slide bounds；
缩放保持对边锚定、强制 127000 EMU 最小尺寸，图片按初始 aspect 缩放。

原位文本编辑器是一个覆盖在 selected text shape 上的 MoUI `text_field`。
`edit_text` 把新 plain text 写为单个 paragraph，但保留首个 run 的属性（字号、颜色、
粗体/斜体、font family）和首个 paragraph 的 alignment。格式命令通过
`format_shape` patch 该 shape 的全部 run/paragraph。

## Undo / redo

M1 使用文档级序列化快照：每次命令在变更前 `save()` 当前 `PptxDocument`，
undo 时重新 `load()`。`undo` 和 `redo` 各最多保留 50 个 `FixedArray[Byte]`，
超限时移除最旧快照；任何新命令会清空 redo。该实现有界且 command-level，
未来可以把同一命令流接到 `core/` 的共享命令总线和更细粒度历史。

拖动过程只在第一次实际 frame 变化时推入快照，避免每个 pointer move 产生历史项。
撤销/重做后会重新验证当前 shape id 和 slide index；保存始终序列化当前文档，
因此保存写入的是回退后的状态。

## 渲染

`editors/moslide/renderer.mbt` 只消费 DTO，将 EMU 几何按 canvas frame 等比缩放，
使用 MoUI `canvas` paint commands 绘制背景、填充、边框、椭圆/圆角矩形/线段、文本与
旋转/翻转。文本保持字号、颜色、首个 run 的粗体/斜体/font family 与段落 alignment；
图片和未知 shape 绘制占位标记，不假装支持。交互渲染不使用 `pagelayout`；
`pagelayout` 只保留给未来的只读/PDF 路径。

左侧缩略图调用同一个 slide renderer（更小 margin），绘制真实内容而不只是标题。
model 维护 `revision` 和 `thumbnail_revision`；文档每次变更后 revision 增加并刷新
`thumbnail_slides`，缩略图读取时校验 revision，达到 revision-based cache 的语义。

## 引擎编辑操作

`engines/pptx` 在 M1 增加：

- `set_shape_frame`：写 position/size/rotation/flip。
- `delete_shape`、`duplicate_shape`、`move_shape_to_index`：shape 生命周期与 z-order。
- `format_shape`：whole-shape run/paragraph patch。
- `insert_shape`：text box、rectangle、ellipse、line。
- `add_blank_slide`、`duplicate_slide`、`remove_slide`、`move_slide`。

这些操作只通过公开 builder 修改上游 `Presentation`。未知 OOXML 部分在上游保存能保留的
范围内保留；不是 full-fidelity OOXML 编辑器。

## 未来接缝

- `engines/xlsx`、`engines/docx` 与 `editors/mosheet`、`editors/mowrite` 可按相同边界加入。
- `core/` 将承载跨应用 session、命令总线、undo/redo 与 autosave；M1 的字节快照历史
  是以后接入该层的临时实现。
- 单一 MoUI 壳保持平台无关；平台差异只在 entrypoint。
