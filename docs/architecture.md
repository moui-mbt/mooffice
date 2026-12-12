# MoOffice 架构（M0）

MoOffice 的长期目标是单一 MoUI 壳承载多种文档类型，而不是为每个格式复制一套应用。M0
只实现 MoSlide，但目录与依赖方向已经为 MoSheet、MoWrite 留出接缝。

## 分层

```text
app/                 共享 TEA model/update/view；只依赖 MoOffice DTO
editors/moslide/     幻灯片自绘 renderer；消费 DTO，不读取 OOXML
engines/pptx/        pptx 引擎适配器；拥有 MoOffice DTO 与 load/save/edit_text
linux_skia/          平台入口：参数读取、文件注入、保存回调
macos_skia/          平台入口
windows_skia/        平台入口
web_wasm/            平台入口；M0 使用内置演示
fixtures/            程序化生成的可复现 PPTX
tools/fixture/       fixture 生成器
core/                （后续）session、命令总线、undo/autosave
```

依赖方向固定为：

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx
```

`@pptx` / `@presentation` 类型不会出现在 `app`、`editors` 或平台入口的 model/view
代码中。适配器公开 `PptxDocument`、`MoSlide`、`MoShape`、`MoFrame`、`MoRun` 等
MoOffice-owned DTO。

## 命令与状态

所有文档修改都经 `app.Msg` 与 `update_with_save`：

- `LoadDemo` / `LoadBytes`：替换文档并清理编辑状态。
- `SelectSlide`：选择当前页。
- `StartTitleEdit` / `TitleDraftChanged` / `CommitTitle` / `CancelTitleEdit`：
  标题编辑的唯一入口。
- `Save`：通过注入的 `(path, bytes) -> Result` 回调写文件；app 本身不依赖文件系统。
- `Undo`：从保存前的序列化快照恢复，M0 仅保留最小可用历史。

平台入口负责读取 CLI 参数指定的 `.pptx`，把字节注入 model，并提供保存回调。这样同一份
app 逻辑可用于 native 与 wasm-gc。

## 渲染

`editors/moslide/renderer.mbt` 只消费 DTO，将 EMU 几何按 canvas frame 等比缩放，使用
MoUI `canvas` paint commands 绘制背景、填充、边框、椭圆/圆角矩形/线段、文本与旋转/翻转；
文本保留字号、颜色、首个 run 的粗体/斜体/font family 与段落 alignment。
交互渲染不使用 `pagelayout`；`pagelayout` 只保留给未来的只读/PDF 路径。

图片在 M0 明确绘制占位框，不解码媒体；未知 shape 绘制标记，不假装支持。

## 未来接缝

- `engines/xlsx`、`engines/docx` 与 `editors/mosheet`、`editors/mowrite` 可按相同边界加入。
- `core/` 将承载跨应用的 session、命令总线、undo/redo 与 autosave；M0 的字节快照历史
  是以后接入该层的临时实现。
- 单一 MoUI 壳保持平台无关；平台差异只在 entrypoint。
