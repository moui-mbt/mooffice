# MoOffice

MoOffice 是建立在 [MoUI](https://github.com/wzzc-dev/MoUI) 上的 MoonBit 办公套件。
工作名为 **MoOffice**，应用包括 **MoSlide**（pptx）、**MoSheet**（xlsx）与
**MoWrite**（docx）。

## 中文说明

### 路线与当前状态

产品顺序由 owner 决定：**MoSlide 先行**，随后 MoSheet，最后 MoWrite。
MoSlide M0/M1、MoSheet M0 与 MoWrite M0 已合并到 `main`，当前工作基线为
`483df70513e67d4eb7b44877d1124471ce24f7ff`（`feat: add MoWrite M0 DOCX
editing slice (#4)`）。当前分支 **`wzzc-dev/mooffice-moslide-m2`** 在单一 MoUI
壳中新增 **MoSlide M2**：真实 PNG/JPEG、多 run 富文本与 native PDF 导出；
MoSlide M0/M1、MoSheet M0 与 MoWrite M0 行为保持不变。启动默认仍是 MoSlide。

```text
MoSlide M0  已合并：PPTX 打开、真实渲染、标题编辑、保存重开
MoSlide M1  已合并：选择/handle、移动缩放、原位文本、幻灯片管理、undo/redo
MoSheet M0  已合并：XLSX 打开、虚拟网格、单元格/公式栏编辑、保存重开
MoWrite M0  已合并：DOCX 打开、真实首页、段落编辑、splice 保存重开
MoSlide M2  当前分支：真实 PNG/JPEG、多 run 富文本、run 检查器、native PDF
```

MoOffice 仍是单个 MoUI 壳应用。标题栏的 segmented control 在 MoSlide、MoSheet
与 MoWrite 三个工作区之间切换，每个工作区各自保留文档、选择、dirty、保存路径
与历史；这不是完整的多文档 `DocumentSession` 重构，M0 只建立后续可扩展的
文档类型接缝，M2 继续沿用同一壳与状态隔离。

![MoSlide M2](docs/images/moslide-m2.png)

上图为真实 offscreen Skia 渲染的 MoSlide M2：左侧为真实内容缩略图，中间同时
显示真实 PNG 图片与三 run 混合格式 CJK 文本（粗体海军蓝 / 斜体青绿 / 下划线
橙色），右侧为可折叠“文字”检查器中的段落与 run 列表，底部状态栏显示当前
`run p1/r2` 以及真实 PDF 导出的 `moslide-demo.pdf · 2 页 · 148400 字节`。
截图由 `tools/screenshot_moslide_m2/` 通过公开 `Msg`/`update` 路径构造，不使用
占位图或假导出状态。

![MoWrite M0](docs/images/mowrite-m0.png)

上图为真实 offscreen Skia 渲染：显示 MoWrite 的首页纸张、`pagelayout` 生成的
CJK 排版文字、左侧页码列表、已提交的 CJK 段落修改、选中的正文段落、底部段落
编辑框、dirty 状态、段落地址与 zoom/undo 状态。截图由
`tools/screenshot_mowrite_m0/` 通过公开 `Msg`/`update` 路径构造。

![MoSheet M0](docs/images/mosheet-m0.png)

上图为真实 offscreen Skia 渲染：显示 `数据` 工作表、虚拟网格、选中单元格 `A4`、
已编辑的 CJK 内容 `CJK 已编辑 · MoSheet M0`、公式栏、左侧工作表 tabs、脏状态和
缩放/撤销状态栏。截图由 `tools/screenshot_sheet_m0/` 通过公开 `Msg`/`update`
路径构造，不使用占位图。

### MoSlide M2

- **真实图片**：`engines/pptx/` 读取 slide 的 relationships 与 OPC media part，
  把 PNG/JPEG 原始 bytes、MIME、part 名、像素尺寸和 `a:srcRect` crop 解析为
  MoOffice-owned `MoImage`，随 `MoShapeKind::Image` 放入 DTO。app 与
  `editors/moslide` 不重新解析 PPTX；renderer 直接解码 DTO bytes，按 crop 的
  source rect 绘制，并保留 frame、旋转和翻转。未知图片类型保留原始 bytes，
  在 UI 中显示可读诊断且不渲染为假图。
- **插入图片**：工具栏“插入图片”使用内置真实 PNG（非占位图）；插入后立即
  选中新 shape，可作为一次 undo/redo 操作。保存/重开后图片 bytes、关系、
  crop 与 frame 保留；新增媒体 part 不覆盖已有 PNG/JPEG media part。
- **多 run 富文本**：载入保留每个段落的 `MoParagraph`/`MoRun` 序列、文本、
  粗体、斜体、下划线、字号、颜色、字体族与段落对齐。renderer 逐 run 布局和
  绘制，支持混合字号、CJK、换行与左/中/右对齐；下划线用独立 paint overlay。
- **run 级编辑**：双击文本 shape 后光标落在具体 run；输入只替换当前 run 文本，
  其他 run 不变。工具栏的 B/I/U、字号与颜色作用于当前 run；右侧可折叠“文字”
  检查器列出段落和 run，选中 run 后可编辑文本与格式。这是逐 run 编辑的可靠
  路径；M2 为 **run 级富文本**，不承诺跨 run 范围选择/格式化。
- **Enter 分段**：原位编辑中按 Enter 先提交当前 run，再在段落后插入新段落，
  新段落继承当前段落属性和当前 run 格式；不会把段落静默压成单 run，也不会
  跨段合并。退格只在当前 run 内删除，不跨段落合并。
- **保存写回**：`edit_run` / `format_run` 只改目标 run 的文本/已知格式字段，
  通过 upstream struct update 保留未编辑的 `RunProperties` 与未知字段；
  `insert_paragraph_after` 继承原有段落/run 属性后写回 `TextBody`。保存失败
  会把适配器错误转成可读状态栏信息，不静默丢字。
- **PDF 导出**：`engines/pptx/` 的 `save_bytes()` 先序列化当前内存演示（包含
  pending 编辑），`engines/pdf_export/` 再调用
  `pagelayout_pptx.layout_presentation` 与 `pagelayout_pdf.render_pdf`，layout
  与 PDF 共用同一个 `FontRegistry`，启用 bundled CJK fallback。默认写到源文件
  旁的 `moslide-demo.pdf`；demo 写当前目录。状态栏显示路径、页数、字节数和
  字体替换数，上游错误直接显示为可读错误。
- **native-only seam**：`engines/pdf_export/` 只在 native target 接线；
  `engines/pdf_export_stub/` 为 wasm-gc 提供同形 API，`export_pdf` 明确返回
  `NativeOnly`，UI 显示“PDF 导出仅 native”，不会假装成功。
- 图片与文本命令都只通过 app `Msg` 修改 DTO，并进入有界 50 步 undo/redo；
  PDF 导出只读当前内存 DTO。切换 shape、slide、文档类型或保存前会提交
  pending run edit。

### MoWrite M0

- 可从 CLI 参数打开 `.docx`，也可加载内置演示；原生平台入口读取文件字节并注入
  app，app 按扩展名选择 MoWrite。保存写回 CLI 来源路径；内置演示写入当前目录
  的 `mowrite-demo-edited.docx`。
- `engines/docx/` 是唯一 import `moonbitlang/docx2html@0.8.1` 与
  `moonbitlang/pagelayout@0.8.5` 的包，公开 MoOffice-owned DTO：`MoDoc`、
  `MoDocParagraph`、`MoDocRun`、`MoDocPage`、`MoDocPageItem` 等，以及
  `load` / `save` / `replace_paragraph_text`。app 与 editors 不接触上游类型。
- 读取使用 `docx2html.read_docx_annotated` 的 mutation-safe 表示，保留
  `p[3]`、`p[3]/r[1]` 等源地址与原文；首页与后续页面由
  `pagelayout.docx.render_docx` 真正生成，不使用占位文本。
- M0 只允许编辑“直接正文、恰好一个 run、run 内全为纯文本”的段落。多 run、
  tab/换行/域、表格、页眉页脚、图片、评论、复杂分页会在 DTO/UI 中明确报告为
  暂不支持，不静默降级；表格/图片/矢量图形只绘制真实几何占位框。
- 保存优先使用 source-pinned splice：`plan_run_text_replacement` +
  `splice_docx` 把改动写回原 DOCX 字节，未修改的 ZIP part 随上游 splice
  保留；保存失败会把上游 `DocxError` 转成可读错误并显示在状态栏。
- 左侧显示真实页码列表，中间显示当前页纸张边框/阴影与排版文字，右侧（底部）
  段落编辑框支持选中后修改纯文本；支持滚动、缩放、页码切换和点击段落高亮。
- 切换文档类型、切换段落/页码或保存前会提交 pending edit。MoWrite 使用有界
  50 步字节快照 undo/redo；`Ctrl/Cmd+Z` 撤销，`Ctrl/Cmd+Shift+Z` 或
  `Ctrl/Cmd+Y` 重做。所有修改都经 `Msg`/`update`，view 不直接改 DTO。
- 段落/页面数学与 canvas paint 在 `editors/mowrite/`，DOCX 适配与 splice 在
  `engines/docx/`；`pagelayout` 的 glyph run 只用于绘制与命中映射，不伪造排版。

### MoSheet M0

- 可从 CLI 参数打开 `.xlsx` / `.xlsm`，也可加载内置演示；原生平台入口负责读取
  文件字节并注入 app，app 按扩展名选择 MoSheet。
- 左侧列出 sheet tabs，点击切换 active sheet；网格使用一个 MoUI canvas 自绘，
  只遍历可见行列并绘制 row/column headers、gridlines、文本和选择框。
- 虚拟网格支持水平和垂直滚动、`Ctrl/Cmd+wheel` 缩放；底层使用稀疏 cell map 与
  XLSX 最大行列范围（1,048,576 × 16,384），不为每个 cell 创建 View。
- 点击选中单元格；方向键移动（Shift 加速），双击、`Enter`/`F2` 或直接键入进入
  原位编辑。`Enter`/`Tab` 提交，`Esc` 取消；切换 cell/sheet/doc kind 或保存前会
  安全提交 pending edit。
- 公式栏显示 active cell 的 raw value/formula，并可直接编辑后提交。公式以 `=`
  开头；网格显示 mbtexcel 能计算出的值，无法计算时显示 raw formula，不伪造结果。
- 文本、数字、布尔和公式都会写入 workbook；编辑后刷新适配器 DTO，不需要重新打开
  文件才能看到新值。
- CLI 打开的文档保存回来源路径；内置演示保存为当前目录的
  `mosheet-demo-edited.xlsx`。
- 单元格编辑使用有界 50 步快照 undo/redo；`Ctrl/Cmd+Z` 撤销，
  `Ctrl/Cmd+Shift+Z` 或 `Ctrl/Cmd+Y` 重做。
- MoSheet 的 grid/viewport 数学在 `editors/mosheet/`，引擎适配在
  `engines/xlsx/`；app/view 不接触 mbtexcel 类型。

### MoSlide M2 与 M0/M1 回归

MoSlide M0/M1 基础行为保持可用：demo 与 CLI `.pptx` 打开、真实内容缩略图、自绘
slide canvas、shape 选择与 8 handles、拖动/缩放、复制/层级、任意文本 shape 原位
编辑、格式命令、shape/slide 管理、有界 undo/redo 和保存重开均未回退。M2 在此
基础上增加真实 PNG/JPEG、multi-run 富文本和 native PDF；M2 截图见
[`docs/images/moslide-m2.png`](docs/images/moslide-m2.png)，M1 历史截图见
[`docs/images/moslide-m1.png`](docs/images/moslide-m1.png)。

### 架构

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx + ooxml/opc
                    -> app -> engines/pdf_export -> pagelayout/pptx + pagelayout/pdf
                    -> editors/mosheet -> engines/xlsx  -> moonbitlang/mbtexcel
                    -> editors/mowrite -> engines/docx  -> docx2html/pagelayout
```

- `engines/pptx/` 是唯一 import `moonbitlang/pptx@0.2.1` 的 PPTX 包；公开
  `MoSlide`、`MoShape`、`MoParagraph`、`MoRun`、`MoImage`、`MoFrame`、
  `PptxDocument` 等 DTO，以及
  `load` / `save` / `save_bytes` / `edit_run` / `format_run` /
  `insert_paragraph_after` / `insert_picture` 等操作。`MoImage` 携带 media
  bytes、MIME、part 名、像素尺寸、crop 与诊断，renderer 不需要重新解析 PPTX。
- `engines/pdf_export/` 是唯一 import `pagelayout/pptx` 与 `pagelayout/pdf`
  的 native PDF seam；只接收当前内存 PPTX bytes 并返回 `MoPdfResult`（bytes、
  pages、font substitutions）。layout 与 render 共用一个 `FontRegistry`。
- `engines/xlsx/` 是唯一 import `moonbitlang/mbtexcel@0.4.1` 的包，公开
  MoOffice-owned DTO：`MoWorkbook`、`MoSheet`、`MoCell`、`MoCellAddress`、
  `MoCellKind`、`MoCellStyle`，以及 `load` / `save` / `set_cell` 操作。
- `editors/mosheet/` 只消费 DTO，实现虚拟网格 viewport、命中测试、可见范围、
  header/gridline/selection 绘制与滚动/缩放数学。
- `engines/docx/` 只消费 `docx2html` / `pagelayout`，公开 `MoDoc`、
  `MoDocParagraph`、`MoDocRun`、`MoDocPage`、`MoDocPageItem`、`MoDocxError`
  与 `load` / `save` / `replace_paragraph_text`；splice 只替换单 run 文本，
  未修改 part 由上游 `splice_docx` 保留。
- `editors/mowrite/` 只消费 DOCX DTO，实现页面 fit/zoom/scroll、文本矩形与
  段落命中测试，以及真实 glyph run、纸张边框/阴影、矩形和占位图片绘制。
- `app/` 持有 `DocKind::{MoSlide, MoSheet, MoWrite}`、各自的文档 DTO、
  selection、dirty、编辑状态与历史。所有文档修改都经显式 `Msg`/`update`，
  view 不直接改 DTO。
- `engines/` 按格式拆分，`editors/` 按应用拆分，`core/` 留作未来 session、
  共享命令总线、autosave 与更细粒度 undo。
- `mbtexcel@0.4.1` 的 `supported_targets` 不包含 `wasm-gc`。为了让既有 web
  scaffold 继续编译，`engines/xlsx_stub/` 提供同形 public DTO 与只含预览数据的
  demo；wasm-gc 的 `load`/`save`/`set_cell` 会明确返回 native-only 错误，不会假装
  完成 XLSX I/O。native 构建始终使用真实 `engines/xlsx/`。
- `docx2html@0.8.1` / `pagelayout@0.8.5` 没有可靠的 wasm-gc I/O 路径；
  `engines/docx_stub/` 提供同形 public DTO 与只含预览页的 demo。wasm-gc 的
  `load`/`save`/`replace_paragraph_text` 明确返回 native-only 错误，不会假装
  完成 DOCX 往返。native 构建始终使用真实 `engines/docx/`。
- `pagelayout/pdf` 的 native PDF seam 在 wasm-gc 下切换为
  `engines/pdf_export_stub/`；同形 `export_pdf` 明确返回 `NativeOnly`，UI
  显示“PDF 导出仅 native”，不生成占位 PDF。

更详细的分层、命令面和保存边界见 [`docs/architecture.md`](docs/architecture.md)。

### 运行

前置：MoonBit 工具链（见 `.moonbit-toolchain`）、MoUI CLI 0.10.7、原生 Skia
依赖。安装并确认 CLI：

```sh
moon install wzzc-dev/moui_cli/cmd/moui
moui --version --json
moon update
```

MoSlide：

```sh
moon run linux_skia --target native -- fixtures/mooffice-demo.pptx
moon run linux_skia --target native
```

MoSlide PDF 证据导出（也用于 CLI 的 `pdfinfo`/`pdftoppm` 验证）：

```sh
moon run tools/pdf_export_demo --target native
```

MoSheet：

```sh
moon run linux_skia --target native -- fixtures/mooffice-demo.xlsx
moon run linux_skia --target native
```

MoWrite：

```sh
moon run linux_skia --target native -- fixtures/mooffice-demo.docx
moon run linux_skia --target native
```

不带参数启动会先加载 MoSlide 内置演示（默认启动页保持不变）；在顶部切换到
**MoSheet** 或 **MoWrite** 会分别加载对应内置演示。CLI 传入 `.xlsx`/`.xlsm`
时直接打开 MoSheet，传入 `.docx` 时直接打开 MoWrite 工作区。

macOS、Windows 分别使用 `macos_skia`、`windows_skia` 包。Web 入口在
`web_wasm/`，保留 `wasm-gc` scaffold 与网格预览，但 XLSX 读写需要 native 目标。
MoWrite 在 wasm-gc 下使用同形 stub 预览，DOCX 打开、编辑与保存同样明确报
native-only，不是可往返的 Web 交付。
MoSlide 的 PDF 导出在 wasm-gc 下同样由同形 stub 明确报 native-only，UI
显示“PDF 导出仅 native”。
标准 Linux 原生窗口需安装 Skia/Vulkan 链接依赖；
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` 只用于快速 check/test，不用于打开窗口。
不提供原生文件对话框；打开文件依赖 CLI 参数、内置演示与顶部工作区切换。

### Fixtures

三个 fixture 都由本地程序生成，不依赖网络下载：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/fixture --target native
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/xlsx_fixture --target native
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/docx_fixture --target native
```

`fixtures/mooffice-demo.pptx` 由 `tools/fixture/` 通过 engine demo builder
生成：两页幻灯片，含真实 PNG（`ppt/media/image1.png`，带 6%/4% crop 与旋转）
和真实 JPEG（`ppt/media/image2.jpeg`，带旋转与水平翻转）、CJK 三 run 富文本、
段落对齐/字号/颜色差异，以及矩形/线条/旋转等回归 shape。
`fixtures/mooffice-demo.xlsx` 含两个 sheet、CJK 文本、数字、布尔、`=SUM(...)`
公式与带填充/粗体的 header row；生成器在 `tools/xlsx_fixture/`。
`fixtures/mooffice-demo.docx` 含 CJK 标题与 46 个 CJK 正文段落、单 run 段落
结构，并通过真实 `pagelayout` 断言至少两页；生成器在 `tools/docx_fixture/`，
底层使用 engine 的 `docx2html.write_docx` demo builder。

### 测试与检查

本分支在 Linux 上实际运行并通过：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon check --deny-warn
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon check --target wasm-gc --deny-warn
moon fmt
moon fmt --check
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon test \
  -p moui-mbt/mooffice_pptx \
  -p moui-mbt/mooffice_pdf_export \
  -p moui-mbt/mooffice_xlsx \
  -p moui-mbt/mooffice_docx \
  -p moui-mbt/mooffice/editors/moslide \
  -p moui-mbt/mooffice/editors/mosheet \
  -p moui-mbt/mooffice/editors/mowrite \
  -p moui-mbt/mooffice/app \
  --target native
```

native 测试门禁结果为 **79 passed / 0 failed**。MoSlide M2 新增覆盖包括：
PNG/JPEG media bytes、MIME、尺寸、crop 与 frame 解析；图片保存/重开后 bytes、
关系与 crop 保持；插入图片后的选中、undo/redo 与保存/重开；multi-run 段落载入
与逐 run 渲染样式；编辑中间 run 后保存/重开保留 run 数、文本、字号、粗体、
斜体、颜色；Enter 提交当前 run 并新增段落且不跨段合并；native PDF header、
页数、CJK、图片与状态栏路径/字节数。原有的 MoWrite 覆盖包括 DOCX load、真实
页面模型至少一页、正文段落列表、单 run 地址 `p[2]/r[1]`、CJK 段落替换、
splice 保存/重开、app 切换到 MoWrite、段落选择/编辑/提交、切段前提交 pending
edit、保存回 CLI 来源路径、保存失败可读错误、undo/redo、50 步历史上限，以及
MoWrite→MoSheet→MoSlide→MoWrite 的会话隔离回归。原有的 XLSX/PPTX 覆盖继续通过：
CLI-shaped XLSX bytes 打开、workbook load、sheet list、
CJK/number/bool/formula cell、grid hit test/visible range、非标题 cell 编辑、
公式栏提交、undo/redo、滚动/zoom、save/reopen、`=SUM(...)` round-trip，以及
MoSheet 会话后的 MoSlide 回归。

裸 `moon test` 在 Linux 上会连带编译 MoUI 依赖中的 macOS/Windows transient，
本机缺少 Objective-C 前端时可能以 `cannot execute 'cc1obj'` 失败；因此 CI 与本地
门禁使用上面的 headless native 包列表。

### 截图

MoSlide M2：

```sh
moui agent screenshot --project . --app tools/screenshot_moslide_m2 \
  --out docs/images/moslide-m2.png --json
```

本机用已缓存的 Skia release/stub 与 `libvulkan.so.1` 本地链接别名成功生成
`docs/images/moslide-m2.png`（2160×1440，`renderer=skia`，`diagnostics=[]`）。
原始 JSON 见
[`docs/evidence/moslide-m2-screenshot-skia.json`](docs/evidence/moslide-m2-screenshot-skia.json)，
检查记录见
[`docs/evidence/moslide-m2-screenshot-checks.txt`](docs/evidence/moslide-m2-screenshot-checks.txt)。
截图显示真实 PNG、三 run 混合格式 CJK 文本、run 检查器与
`run p1/r2`、`PDF moslide-demo.pdf · 2 页 · 148400 字节`；产物 SHA-256 为
`2306a207d5d636e697931fb143b5348d583ee6e8d96dd4efb303db99edb7a4af`。

MoWrite M0：

```sh
moui agent screenshot --project . --app tools/screenshot_mowrite_m0 \
  --out docs/images/mowrite-m0.png --json
```

本机标准命令缺少 Skia 开发名 `libvulkan.so`；复用已校验的 Skia release 与
同工具链 Skia stub cache，并给已安装的 `libvulkan.so.1` 建立本地链接别名后，
offscreen 路径成功生成 `docs/images/mowrite-m0.png`（2160×1440，
`renderer=skia`，`diagnostics=[]`）。完整命令、环境变量与原始 JSON 见
[`docs/evidence/screenshot.md`](docs/evidence/screenshot.md)、
[`docs/evidence/mowrite-m0-screenshot-skia.txt`](docs/evidence/mowrite-m0-screenshot-skia.txt)
与
[`docs/evidence/mowrite-m0-screenshot-checks.txt`](docs/evidence/mowrite-m0-screenshot-checks.txt)。
OCR 确认截图中出现 `MoWrite`、编辑后的 CJK 段落
`华南办公室季度纪要: CJK 段落已编辑 · MoWrite M0`、选中地址 `p[3]` /
`run p[3]/r[1]`、`第 1/3 页`、`未保存`、`撤销1/重做0` 与 `缩放100%`；
产物 SHA-256 为
`26419f0b486a024c805fdf48f909a055530b7ac02fd4eb52b463fee20afeacaa`。

MoSheet M0：

默认命令：

```sh
moui agent screenshot --project . --app tools/screenshot_sheet_m0 \
  --out docs/images/mosheet-m0.png --json
```

本机标准命令缺少 Skia 开发名 `libvulkan.so`；复用已缓存的 Skia release/stub，
并给已安装的 `libvulkan.so.1` 建立本地链接别名后，offscreen 路径成功生成
`docs/images/mosheet-m0.png`（2160×1440，`renderer=skia`，`diagnostics=[]`）。
完整命令、环境变量与原始 JSON 见
[`docs/evidence/screenshot.md`](docs/evidence/screenshot.md) 与
[`docs/evidence/mosheet-m0-screenshot-skia.txt`](docs/evidence/mosheet-m0-screenshot-skia.txt)。
OCR 和像素检查确认截图中出现 `A4`、编辑后的 CJK 文本、公式栏、两个 sheet tabs
与 `2/2` 状态；产物 SHA-256 为
`84d0bf6df4891e32fcdf1121dae47f41a1cf69ef3aa22abc01e3edf8eca85b2d`。

### 往返验证

- adapter/app 测试加载 checked-in demo，断言 slide 1 的 PNG 与 slide 2 的 JPEG
  DTO 都带真实 media bytes、`image/png`/`image/jpeg` MIME、像素尺寸、crop、
  rotation/flip；保存后重新 `PptxDocument::load`，断言 bytes、关系和 crop 不变。
- 插入内置 PNG 后断言新 shape 为 Image 且立即选中；undo 恢复原 shape 列表、
  redo 找回图片，保存/重开仍保留新 media part 与原 PNG，不破坏已有媒体。
- 富文本测试选中段落 p1/r2 的中间 run，只改该 run 文本并改为粗体/青绿色/24pt；
  保存后重新 load，断言 run 数仍为 3、相邻 run 文本与格式未变，目标 run 的
  文本、字号、粗体、斜体、颜色都保留。Enter 测试断言新增段落而不是压平已有 run。
- native PDF 导出测试由 app 的 `save_bytes()`（当前内存状态）生成
  [`docs/evidence/moslide-m2.pdf`](docs/evidence/moslide-m2.pdf)：`pdfinfo`
  显示 2 页、720×540 pts、148400 bytes，文件头为 `%PDF-1.7`；`pdftoppm`
  生成 1200×900 第一页 PNG，文本抽取可见 CJK，像素检查确认图片区域不是纯色
  占位。证据见
  [`docs/evidence/moslide-m2-pdfinfo.txt`](docs/evidence/moslide-m2-pdfinfo.txt)、
  [`docs/evidence/moslide-m2-pdftoppm.txt`](docs/evidence/moslide-m2-pdftoppm.txt)、
  [`docs/evidence/moslide-m2-pdftext.txt`](docs/evidence/moslide-m2-pdftext.txt)
  与 [`docs/evidence/moslide-m2-page-1.png`](docs/evidence/moslide-m2-page-1.png)。
- DOCX adapter 测试加载 demo，把 `p[2]/r[1]` 的 CJK 正文替换为
  `CJK 段落替换 · 保存后必须保留`，经 `splice_docx` 保存后重新
  `MoDoc::load`，断言 CJK 文本、`p[2]/r[1]` 地址与至少两页布局都仍在。
- app 测试把首页正文改为 `华南办公室季度纪要：CJK 已编辑 · MoWrite M0`，保存到
  回调 `mowrite-demo-edited.docx`，再用 `MoDoc::load` 重新打开并断言 CJK 文本
  保留；CLI-shaped bytes 测试断言保存路径仍是 `fixtures/mooffice-demo.docx`。
- DOCX 切段测试在编辑中直接选择下一段，断言 pending edit 先提交；undo/redo
  测试断言 splice 前后文本往返；55 次编辑后断言 undo 历史上限为 50。
- MoWrite→MoSheet→MoSlide→MoWrite 回归断言三个工作区的文档、selection、dirty
  与历史互不覆盖，MoSlide 在 MoWrite 会话后仍可编辑。
- adapter 测试把 `数据!A3` 从 `华南` 改为 `华南 已编辑`，保存后重新 load，断言新
  文本仍在。
- 公式测试把 `数据!B5` 改为 `=SUM(B2:B4)`，保存重开后断言 raw formula 保留且
  mbtexcel 计算显示为 `257.5`。
- app 测试把 `数据!A4` 改为 `CJK 保存往返`，把 `数据!D4` 改为
  `=SUM(B2:B4)`（显示 `257.5`），保存到回调 `mosheet-demo-edited.xlsx`，再用
  `MoWorkbook::load` 重新打开并断言 CJK 与公式都保留。
- undo/redo 测试先在非标题 CJK cell 上修改，再撤销回 `CJK 测试`、重做回
  `CJK 已编辑`；保存始终序列化当前回退/重做后的文档状态。
- MoSlide 回归测试在 MoSheet 会话后切回幻灯片，选择并编辑 shape，断言选择、
  文本命令与 dirty 状态仍正常。

保存走 `mbtexcel` workbook 模型；只有上游能保留的 OOXML 部分会被保留，不声明
full-fidelity XLSX 编辑。

### 已知限制

- MoSlide M2 是 **run 级富文本**：工具栏格式和输入只作用于当前选中的 run，
  不支持跨 run 的文字范围选择或范围格式化；每个 run 可通过右侧文字检查器编辑。
- MoSlide 的 Enter 生成新段落（继承当前段落/run 属性），退格不跨段落合并；
  undo/redo 以一次命令为粒度，支持 50 步而不是字符级历史。
- 图片只保证 PNG/JPEG 的矩形 `srcRect` crop、frame、旋转和翻转；不支持 SVG、
  蒙版、艺术效果、图片填充、动画或媒体播放。未知图片类型保留原始 bytes 并在
  UI 显示诊断，但不绘制。选择/拖动/缩放的命中框仍是未旋转 frame 的近似值。
- PDF 是当前内存演示的静态导出，不支持打印对话框、PDF 编辑或交互；若
  `pagelayout/pptx` 对某类 shape 报 `Unsupported`/`RenderError`，状态栏显示
  上游可读错误，不会把该页或整份文件伪装成导出成功。
- MoSlide 的 OOXML fidelity 只覆盖 M2 DTO 显式建模的段落/run 字段；break、
  math 等复杂内容不进入可编辑 run 列表，未编辑的 `RunProperties` 由 upstream
  struct update 尽量保留，不声明完整 PowerPoint round-trip。
- MoWrite M0 只编辑直接正文、恰好一个 run、run 内全为纯文本的段落。多 run、
  表格、页眉页脚、脚注、批注、公式、文本框、图片与复杂分页不编辑；相关段落/页面
  会在 DTO、左栏与状态栏明确报告，不静默降级。图片与矢量图形只画真实几何占位框。
- 页面一次显示一页，通过页码列表/上一页/下一页切换；不支持连续多页滚动、跨页
  选区、打印/PDF 导出、原生文件对话框或实时预览。可点击高亮的范围仅限已映射回
  源段落的 `pagelayout` glyph run。
- DOCX 保存只替换目标单 run 文本；未修改 part 的保留范围由上游
  `docx2html`/`splice_docx` 决定，不声明完整 OOXML fidelity。上游 `DocxError`
  会转成可读状态栏错误，不吞掉。
- MoSheet M0 不实现图表、pivot table、条件格式编辑、多范围选择、copy/paste、
  行/列插入删除或完整格式 UI；只读取/保留 mbtexcel 支持的样式摘要。
- 网格使用固定默认列宽/row height，不实现列宽行高拖拽、freeze panes、merged
  cells、自动列宽或复杂 number format。
- 公式显示依赖 mbtexcel 的 `calc_cell_typed`；不支持的公式显示 raw formula，
  不实现独立公式引擎。保存保留公式字符串，但计算缓存能力受上游限制。
- `wasm-gc` 构建对 XLSX、DOCX 与 PDF 都使用同形 stub；XLSX/DOCX 打开、保存、
  编辑及 PDF 导出均明确报 native-only，Web 不是本轮可往返的交付目标。
- 不提供原生文件对话框；只支持 CLI path、内置 demo 与工作区切换。
- 未知 XLSX part 只在上游 mbtexcel 保存能保留的范围内保留；不是完整 OOXML
  round-trip 保证。
- 本机实际验证的是 Linux headless 包、wasm-gc check 与 Linux offscreen Skia
  截图；macOS/Windows 原生窗口未实际启动，仍需对应平台显示、Skia/Vulkan 与
  文件系统依赖。
- MoSlide 的其余已知简化继续有效：single selection、简化文本 layout、
  transform 命中测试近似等，详见 [`docs/architecture.md`](docs/architecture.md)。

### CI

GitHub Actions 在 push/PR 上安装 pinned MoonBit 工具链，设置
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`，依次运行 native `moon check --deny-warn`、
wasm-gc check、八个 headless 包的 native `moon test`（含
`moui-mbt/mooffice_pdf_export`）与 `moon fmt --check`。
工作流沿用 M0/M1 的既有 CI 并扩展测试包；CI 不打开原生窗口、不运行 offscreen
Skia 截图。Linux runner 会安装 Wayland/X11/headless window build 依赖；真实
Skia 链接包可能因 runner 而异，因此 headless engine/renderer/app 测试是主要
门禁。

## English Summary

MoOffice is a MoonBit office suite built on MoUI. MoSlide M0/M1, MoSheet M0,
and MoWrite M0 are merged at baseline `483df70`; the current
`wzzc-dev/mooffice-moslide-m2` branch adds **MoSlide M2** in the same MoUI
shell. M2 loads real PNG/JPEG media through slide relationships and OPC media
parts into MoOffice-owned `MoImage` DTOs, renders crop/frame/rotation/flip
without re-parsing PPTX, preserves multi-run CJK text and per-run size /
bold / italic / underline / color, supports run-level editing and a run
inspector, and round-trips images and rich text through save/reopen.
`engines/pdf_export` is a native-only seam that serializes the current
in-memory presentation with `save_bytes()`, lays it out through
`pagelayout/pptx`, and renders a real PDF with `pagelayout/pdf`; the wasm-gc
stub reports PDF as native-only. The checked-in 2160×1440 offscreen Skia
screenshot shows the real PNG, the three-run CJK subtitle, the run inspector,
and a real PDF status (`2 pages`, `148400 bytes`); `pdfinfo`, `pdftoppm`, and
text extraction evidence are checked in under `docs/evidence/`. Native tests
pass 79/79 across the eight package gate. Remaining limits are run-level
rich text (no cross-run range formatting), Enter-creates-paragraph /
Backspace-does-not-merge, PNG/JPEG rectangular crop only, and static PDF
only. The PR is open for owner review and must not be merged by the worker.
