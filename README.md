# MoOffice

MoOffice 是建立在 [MoUI](https://github.com/wzzc-dev/MoUI) 上的 MoonBit 办公套件。
工作名为 **MoOffice**，应用包括 **MoSlide**（pptx）、**MoSheet**（xlsx）与
**MoWrite**（docx）。

## 中文说明

### 路线与当前状态

产品顺序由 owner 决定：**MoSlide 先行**，随后 MoSheet，最后 MoWrite。M0 垂直切片
已合并；当前分支是 MoSlide 的 **M1 编辑 MVP**：

- 一个 MoUI 单壳应用，打开 PPTX 后显示文档标题栏、真实内容缩略图侧栏、中央自绘
  canvas、工具栏/格式栏与底部状态栏。
- 支持内置演示，也支持通过 CLI 参数打开 `.pptx`；保存后自动回到来源路径，内置演示
  保存为当前目录的 `moslide-demo-edited.pptx`。
- 画布内可选择、移动、缩放、复制、删除 shape，并调整前后层级；支持插入文本框、
  矩形、椭圆和线条。
- 任意文本 shape 都可原位编辑，支持粗体、斜体、字号增减、颜色预设和段落对齐。
- 文本、几何、shape 增删/层级、幻灯片增删/排序均经显式 `Msg`/`update` 命令，
  并进入 50 步有界 undo/redo 历史。
- 保存回 PPTX 后可重新打开并验证文本、frame 与幻灯片修改保留。
- MoSheet、MoWrite 只有路线占位，M1 不实现其文档逻辑。

```text
MoSlide M0  （已合并：只读渲染 + 标题垂直切片）
MoSlide M1  （当前：编辑 MVP）
MoSheet      （占位，后续）
MoWrite      （占位，后续）
```

![MoSlide M1](docs/images/moslide-m1.png)

上图由真实 offscreen Skia 渲染：第 2 页正文文本框已选中，显示选择框与 8 个
缩放 handle，并叠加原位文本编辑框。截图命令与原始 JSON 见
[`docs/evidence/screenshot.md`](docs/evidence/screenshot.md)。

### M1 交互

- 点击 shape 选择；点击空白幻灯片区域清除选择。选择框与 8 个 handle 只绘制在
  canvas overlay 上，不写入保存内容。
- 拖动 shape 移动；拖动角/边 handle 缩放。移动 clamp 在幻灯片边界内；最小尺寸为
  127000 EMU（约 10 pt），线条高度可为 0；图片缩放保留初始宽高比。
- `Delete` 或 `Backspace` 删除选中 shape；方向键微调 127000 EMU，
  `Shift` + 方向键步进 635000 EMU（约 50 pt）。
- 双击文本 shape（或选中后按 `Enter`）原位编辑。`Enter` 或点击画布外提交，
  `Esc` 取消并恢复编辑前文本；编辑框是覆盖在 shape 上的 MoUI text field。
- 工具栏提供复制、前移/后移、文本框/矩形/椭圆/线条插入、加页/复页/删页、
  上移/下移，以及粗体、斜体、字号、颜色、左/中/右对齐。
- `Ctrl/Cmd+Z` 撤销，`Ctrl/Cmd+Shift+Z` 或 `Ctrl/Cmd+Y` 重做，
  `Ctrl/Cmd+D` 复制 shape。历史最多 50 个序列化快照。
- 左侧缩略图绘制真实幻灯片内容，并按 model revision 缓存；幻灯片修改后 revision
  更新，缩略图缓存同步失效。

### 架构

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx
```

- `engines/pptx/` 是唯一接触 `moonbitlang/pptx@0.2.1` 的包，公开 MoOffice-owned
  DTO：文档、幻灯片、shape、frame、fill/line、run、paragraph alignment，
  以及 M1 的 frame/text/format/shape/slide 编辑操作。
- `editors/moslide/` 只消费 DTO，把 EMU 几何映射为 MoUI canvas 绘制命令；实现
  命中测试、8 handle 几何、选择框绘制和真实缩略图。交互渲染不使用 `pagelayout`。
- `app/` 持有 DTO、single selection、dirty、zoom 与有界 undo/redo 状态；view
  只发 `Msg`，不直接改文档。
- 平台入口注入文件字节和保存回调，因此 app 保持平台无关；macOS/Windows/Linux
  Skia 与 wasm-gc scaffold 均保留。
- `engines/` 按格式拆分，`editors/` 按应用拆分，`core/` 留作未来 session、
  共享命令总线与 autosave 的接缝。

更详细的命令和渲染说明见 [`docs/architecture.md`](docs/architecture.md)。

### 运行

前置：MoonBit 工具链（见 `.moonbit-toolchain`）、MoUI CLI 0.10.7、原生 Skia
依赖。安装并确认 CLI：

```sh
moon install wzzc-dev/moui_cli/cmd/moui
moui --version --json
```

拉取依赖后运行 Linux 原生入口：

```sh
moon update
moon run linux_skia --target native -- fixtures/mooffice-demo.pptx
```

不带参数启动会加载内置演示：

```sh
moon run linux_skia --target native
```

macOS、Windows 分别使用 `macos_skia`、`windows_skia` 包；Web 入口在
`web_wasm/`，本阶段 Web 路径加载内置演示，不读取本地文件。原生窗口运行需要真实
Skia；标准 Linux 需安装 `libvulkan-dev` 等链接依赖。
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` 只用于快速 check/test，不用于打开窗口。

M1 不提供原生文件对话框；打开文件依赖 CLI 参数，保存路径自动跟随来源或使用默认
文件名。

### 测试与检查

本次 M1 在 Linux 上跑过并全部通过：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon check --deny-warn
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon check --target wasm-gc --deny-warn
moon fmt
moon fmt --check
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon test \
  -p moui-mbt/mooffice_pptx \
  -p moui-mbt/mooffice/editors/moslide \
  -p moui-mbt/mooffice/app \
  --target native
```

后一条 native 测试命令结果为 **33 passed / 0 failed**，覆盖 adapter 编辑与
save/reopen、非标题文本编辑、renderer 命中测试/handle、move/resize 数学、
选择/拖动/撤销、格式、shape 增删/层级、幻灯片增删/排序，以及保存后重开验证。

裸 `moon test` 在 Linux 上会连带编译 MoUI 依赖里的 macOS/Windows C/Objective-C
transient，本机缺少 Objective-C 前端时会以 `cannot execute 'cc1obj'` 失败。
因此 M1 的 native 测试门禁是上面的三个 headless 包命令；CI 使用同一条命令。

fixture 由 `tools/fixture/` 程序化生成，不依赖网络下载：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/fixture --target native
```

### 截图

默认截图命令：

```sh
moui agent screenshot --project . --app tools/screenshot_m1 \
  --out docs/images/moslide-m1.png --json
```

`tools/screenshot_m1` 通过公开 `Msg` 路径加载演示、选择第 2 页正文 shape 并打开原位
编辑框，因此截图中可看到选择与编辑状态。本机标准命令缺少开发名 `libvulkan.so`；
使用已缓存的 Skia release/stub 路径并给已安装的 `libvulkan.so.1` 建本地链接别名后，
offscreen 路径成功生成 `docs/images/moslide-m1.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`）。完整命令、环境变量和原始 JSON 见
[`docs/evidence/screenshot.md`](docs/evidence/screenshot.md) 与
[`docs/evidence/moslide-m1-screenshot-skia.txt`](docs/evidence/moslide-m1-screenshot-skia.txt)。
该图为真实渲染，不使用占位图。

### 往返验证

- adapter 测试把第 2 页正文 shape id 3 从 fixture 文本改为
  `正文已编辑 · CJK round-trip`，同时保留同页标题 shape 的 `M0 vertical spike`；
  `save()` 后重新 `load()`，断言新文本仍在。
- app 测试把第 2 页 shape id 3 改为 `M1 round-trip body`，拖动该 shape，添加第 3 页，
  保存到回调（默认路径 `moslide-demo-edited.pptx`），重新用 `Model(initial_bytes=...)`
  打开；断言 3 页、文本和新 frame 均保留。
- “保存后撤销”测试把标题改为临时文本、撤销并保存，重开后断言恢复为原
  `MoOffice M0`，证明保存写入的是回退后的状态。

引擎通过上游 `Presentation` 模型保存；未知 OOXML 部分只在上游能保留的范围内保留，
不声明 full fidelity。

### 已知限制

- M1 只做 single selection，没有 shift-click 多选、组合选择或选择框旋转。
- 移动会 clamp 到幻灯片边界；缩放最小 127000 EMU（线条高度除外）；图片只保留
  aspect，不解码像素。
- 文本编辑是 plain-text overlay；每段拼接为文本，采用首个 run 的字体属性；
  格式命令应用到整个 shape 的所有 run/paragraph，不支持 run 内混排。
- 文本布局简化，不实现 bullet、行距、autofit、竖排、艺术字、复杂段落样式。
- 旋转/翻转可渲染并可保存，但画布命中测试和选择框目前使用未旋转的轴对齐 frame；
  旋转 shape 的选择体验是近似的。
- 图片/媒体只画占位框；不解码图片、视频、音频或嵌入对象。组合、表格、图表、
  SmartArt、复杂自定义几何、主题色精确回退等未实现。
- 渐变、pattern、theme/preset 颜色的精确解析受限；无法解析时使用中性回退。
- `moonbitlang/pptx@0.2.1` 的 transform/颜色部分字段没有公开访问器，适配器使用其
  `Show`/`Debug` 文本表示解析；升级上游版本时需要回归 fixture 与 renderer 测试。
- 不是动画/过渡、chart 编辑、SmartArt、媒体或协作/云同步编辑器。
- 原生文件对话框不在 M1；打开文件依赖 CLI 参数。
- 本机已验证 Linux headless 包、wasm-gc check 与 offscreen Skia 截图；Linux/macOS/
  Windows 原生窗口入口未实际启动，实际窗口仍需对应显示/GPU 与 Skia/Vulkan 依赖。

### CI 说明

GitHub Actions 在 push/PR 上安装 pinned MoonBit 工具链，设置
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`，运行 native `moon check --deny-warn`、
wasm-gc check、三个 headless 包的 native `moon test` 与 `moon fmt --check`。
工作流沿用 M0 并自动覆盖 M1 新增的 22 个测试；CI 不打开原生窗口，也不运行
offscreen Skia 截图。runner 会安装 `pkg-config`、`wayland-protocols`、
`libwayland-dev` 与 X11 头文件，供 MoUI 的 native prebuild 生成 Wayland 协议。
Linux 上真实 Skia 链接所需的系统包可能因 runner 而异，因此 headless
engine/app/renderer 测试是主要门禁。裸 `moon test` 不作为 CI 命令（原因见上）。

## English Summary

MoOffice is a MoonBit office suite built on MoUI. M1 is a MoSlide editing MVP with
shape selection and eight resize handles, drag move/resize, duplicate and z-order
commands, editable text boxes with whole-shape formatting, real content
thumbnails, slide management, and a bounded 50-step undo/redo history. Every
mutation flows through an explicit `Msg`/`update` command; the engine adapter owns
all DTOs and preserves upstream-supported PPTX content on save/reopen. The checked-in
offscreen Skia screenshot shows a selected, in-place-edited body text box. MoSheet
and MoWrite remain roadmap placeholders. See `docs/architecture.md` for layer
boundaries and the sections above for exact commands, round-trip evidence, and
known limitations.
