# MoOffice

MoOffice 是建立在 [MoUI](https://github.com/wzzc-dev/MoUI) 上的 MoonBit 办公套件。
工作名为 **MoOffice**，应用包括 **MoSlide**（pptx）、**MoSheet**（xlsx）与
**MoWrite**（docx）。

## 中文说明

### 路线与当前状态

产品顺序由 owner 决定：**MoSlide 先行**，随后 MoSheet，最后 MoWrite。
MoSlide M0/M1 与 MoSheet M0 已合并到 `main`，当前工作基线为 `fbf938b`
（`feat: MoSheet M0 xlsx grid and cell editing (#3)`）；本分支在单一 MoUI 壳中
新增 **MoWrite M0 垂直切片**，同时保留 MoSlide M0/M1 与 MoSheet M0 行为。
启动默认仍是 MoSlide。

```text
MoSlide M0  已合并：PPTX 打开、真实渲染、标题编辑、保存重开
MoSlide M1  已合并：选择/handle、移动缩放、原位文本、幻灯片管理、undo/redo
MoSheet M0  已合并：XLSX 打开、虚拟网格、单元格/公式栏编辑、保存重开
MoWrite M0  当前分支：DOCX 打开、真实首页、段落编辑、splice 保存重开
```

MoOffice 仍是单个 MoUI 壳应用。标题栏的 segmented control 在 MoSlide、MoSheet
与 MoWrite 三个工作区之间切换，每个工作区各自保留文档、选择、dirty、保存路径
与历史；这不是完整的多文档 `DocumentSession` 重构，M0 只建立后续可扩展的
文档类型接缝。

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

### MoSlide 回归

MoSlide M0/M1 保持可用：demo 与 CLI `.pptx` 打开、真实内容缩略图、自绘 slide
canvas、shape 选择与 8 handles、拖动/缩放、复制/层级、任意文本 shape 原位编辑、
格式命令、shape/slide 管理、有界 undo/redo 和保存重开均未回退。M1 截图与详细
说明见 [`docs/images/moslide-m1.png`](docs/images/moslide-m1.png) 与
[`docs/architecture.md`](docs/architecture.md)。

### 架构

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx
                    -> editors/mosheet -> engines/xlsx  -> moonbitlang/mbtexcel
                    -> editors/mowrite -> engines/docx  -> docx2html/pagelayout
```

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
标准 Linux 原生窗口需安装 Skia/Vulkan 链接依赖；
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` 只用于快速 check/test，不用于打开窗口。
M0 不提供原生文件对话框；打开文件依赖 CLI 参数、内置演示与顶部工作区切换。

### Fixtures

三个 fixture 都由本地程序生成，不依赖网络下载：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/fixture --target native
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/xlsx_fixture --target native
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/docx_fixture --target native
```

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
  -p moui-mbt/mooffice_xlsx \
  -p moui-mbt/mooffice_docx \
  -p moui-mbt/mooffice/editors/moslide \
  -p moui-mbt/mooffice/editors/mosheet \
  -p moui-mbt/mooffice/editors/mowrite \
  -p moui-mbt/mooffice/app \
  --target native
```

native 测试门禁结果为 **68 passed / 0 failed**。MoWrite 新增覆盖包括 DOCX load、
真实页面模型至少一页、正文段落列表、单 run 地址 `p[2]/r[1]`、CJK 段落替换、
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
- `wasm-gc` 构建对 XLSX 与 DOCX 都使用 stub，只提供预览 DTO；XLSX/DOCX 打开、
  保存、编辑均明确报 native-only，Web 不是本轮可往返的交付目标。
- 不提供原生文件对话框；M0 只支持 CLI path、内置 demo 与工作区切换。
- 未知 XLSX part 只在上游 mbtexcel 保存能保留的范围内保留；不是完整 OOXML
  round-trip 保证。
- 本机实际验证的是 Linux headless 包、wasm-gc check 与 Linux offscreen Skia
  截图；macOS/Windows 原生窗口未实际启动，仍需对应平台显示、Skia/Vulkan 与
  文件系统依赖。
- MoSlide 的已知简化继续有效：single selection、plain-text overlay、简化文本
  layout、图片/媒体占位、transform 命中测试近似等，详见
  [`docs/architecture.md`](docs/architecture.md)。

### CI

GitHub Actions 在 push/PR 上安装 pinned MoonBit 工具链，设置
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`，依次运行 native `moon check --deny-warn`、
wasm-gc check、七个 headless 包的 native `moon test` 与 `moon fmt --check`。
工作流沿用 M0/M1 的既有 CI 并扩展测试包；CI 不打开原生窗口、不运行 offscreen
Skia 截图。Linux runner 会安装 Wayland/X11/headless window build 依赖；真实
Skia 链接包可能因 runner 而异，因此 headless engine/renderer/app 测试是主要
门禁。

## English Summary

MoOffice is a MoonBit office suite built on MoUI. MoSlide M0/M1 and MoSheet M0
are merged at baseline `fbf938b`; this branch adds the MoWrite M0 vertical
slice: DOCX/demo loading, real `pagelayout` page rendering, direct
single-run paragraph selection and plain-text editing, source-pinned
`docx2html` splice save, and reopen round-trip. MoOffice DTOs keep the engine
types behind `engines/docx`; every mutation goes through `Msg`/`update`, and
the existing MoSlide and MoSheet behavior and tests remain green. The
checked-in offscreen Skia screenshot shows the real first page, page rail,
selected CJK paragraph, paragraph editor, dirty status, and paragraph
addresses. Native DOCX I/O uses `docx2html@0.8.1` + `pagelayout@0.8.5`; a
target-matched `engines/docx_stub` keeps the wasm-gc scaffold compiling while
reporting DOCX I/O as native-only. M0 boundaries, unsupported content, and
fidelity limits are documented above. The PR is ready for owner review and
must not be merged by the worker.
