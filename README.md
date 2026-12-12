# MoOffice

MoOffice 是建立在 [MoUI](https://github.com/wzzc-dev/MoUI) 上的 MoonBit 办公套件。
工作名为 **MoOffice**，应用包括 **MoSlide**（pptx）、**MoSheet**（xlsx）与
**MoWrite**（docx）。

## 中文说明

### 路线与 M0 状态

产品顺序由 owner 决定：**MoSlide 先行**，随后 MoSheet，最后 MoWrite。当前仓库是
MoSlide 的 **M0 垂直切片**：

- 一个 MoUI 单壳应用，打开 PPTX 后显示文档标题栏、左侧幻灯片列表、中央自绘 canvas、
  顶部工具栏与底部状态栏。
- 支持内置演示，也支持通过 CLI 参数打开 `.pptx`。
- 可编辑当前文本 shape 的标题，修改经显式 `Msg`/`update` 命令路径。
- 保存回 PPTX 后可重新打开并验证修改保留。
- MoSheet、MoWrite 只有路线占位，M0 不实现其文档逻辑。

```text
MoSlide M0  （已实现，本次里程碑）
MoSheet      （占位，后续）
MoWrite      （占位，后续）
```

### 架构

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx
```

- `engines/pptx/` 是唯一接触 `moonbitlang/pptx@0.2.1` 的包，公开 MoOffice-owned
  DTO：文档、幻灯片、shape、frame、fill/line、run、paragraph alignment 等。
- `editors/moslide/` 把 DTO 映射为 MoUI canvas 绘制命令，不使用 `pagelayout` 做交互渲染。
- `app/` 持有 DTO、selected/zoom/dirty 状态，所有文档变更走 `Msg` 与 `update`；
  平台入口注入文件字节和保存回调，因此 app 保持平台无关。
- 平台入口保留 macOS/Windows/Linux Skia 与 wasm-gc scaffold。

更详细的分层说明见 [`docs/architecture.md`](docs/architecture.md)。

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
`web_wasm/`，M0 的 Web 路径加载内置演示，不读取本地文件。

原生窗口运行需要真实 Skia；标准 Linux 需安装 `libvulkan-dev` 等链接依赖。
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` 只用于下方快速 check/test，不用于打开窗口。

保存规则：从 CLI 打开的文档保存回原路径；内置演示保存为当前目录的
`moslide-demo-edited.pptx`。M0 不提供原生文件对话框。

### 测试与检查

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon check --deny-warn
moon fmt
moon fmt --check
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon check --target wasm-gc --deny-warn
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon test \
  -p moui-mbt/mooffice_pptx \
  -p moui-mbt/mooffice/editors/moslide \
  -p moui-mbt/mooffice/app \
  --target native
```

裸 `moon test` 在 Linux 上会连带编译 MoUI 依赖里的 macOS/Windows C/Objective-C
transient，本机缺少 Objective-C 前端时会以 `cannot execute 'cc1obj'` 失败。M0
支持的 native 测试门禁是上面的三个 headless 包命令（engine、renderer、app）；
CI 也使用同一条命令，结果为 11 passed / 0 failed。

已提交的 fixture 由 `tools/fixture/` 程序化生成，不依赖网络：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/fixture --target native
```

截图（Skia offscreen）：

```sh
moui agent screenshot --project . --out docs/images/moslide-m0.png --json
```

本机生成了真实的 `docs/images/moslide-m0.png`（2160×1440，`renderer=skia`，
无 diagnostics）。标准 Linux 需要 `libvulkan-dev` 提供 `libvulkan.so`；本机
先补齐本地 Vulkan 链接名并使用已缓存的 Skia/stub 路径后成功，完整命令和原始
JSON 见 [`docs/evidence/screenshot.md`](docs/evidence/screenshot.md)。这不使用
假图；默认命令的 offscreen 失败原始记录也保留在 `docs/evidence/`。

![MoSlide M0](docs/images/moslide-m0.png)

### 往返验证

M0 的 fixture 标题 shape 是 slide 0 / shape id 2。测试把
`MoOffice M0` 改为 `MoOffice M0 已编辑`，保存字节后重新交给引擎加载，并断言
重开后的标题文本已更新；app 测试同时验证保存路径与 dirty 状态。当前实现保留上游
pptx model 能保留的未知部分，但不声明 full fidelity。

### 已知限制

- 图片/媒体不解码，canvas 只画占位框；M0 不解码视频、音频或嵌入对象。
- 组合、表格、图表、SmartArt、复杂自定义几何、主题色精确回退等未实现。
- 文本布局简化：每段拼接为一段文本，采用首个 run 的字号、颜色、粗体/斜体、
  font family 与段落 alignment；不实现 run 内混排、bullet、行距、autofit、
  竖排、艺术字等高级排版。
- 旋转与水平/垂直翻转按解析到的 transform 近似渲染；其他变换细节可能简化。
- 渐变、pattern、theme/preset 颜色的精确解析受限；无法解析时使用中性回退。
- `moonbitlang/pptx@0.2.1` 的 transform/颜色部分字段没有公开访问器，适配器通过其
  `Show`/`Debug` 文本表示解析；升级上游版本时需要回归 fixture 与 renderer 测试。
- 未知 OOXML 部分仅在上游 `moonbitlang/pptx` 能保留的范围内保留；不是完整保真编辑器。
- 原生文件对话框不在 M0；打开文件依赖 CLI 参数，保存路径自动跟随来源或使用默认文件名。
- 本机已验证 Linux headless 包、wasm-gc check 与 offscreen Skia 截图；Linux/macOS/
  Windows 原生窗口入口未实际启动，实际窗口还需对应显示/GPU 与 Skia/Vulkan 依赖。

### CI 说明

GitHub Actions 在 push/PR 上安装 pinned MoonBit 工具链，设置
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`，运行 `moon check --deny-warn`、wasm-gc check、
三个 headless 包的 native `moon test` 与 `moon fmt --check`。CI 不打开原生窗口；
runner 会安装 `pkg-config`、`wayland-protocols`、`libwayland-dev` 与 X11 头文件，
供 MoUI 的 native prebuild 生成 Wayland 协议。Linux 上真实 Skia 链接所需的系统包
可能因 runner 而异，因此 headless engine/app/renderer 测试是主要门禁。裸
`moon test` 不作为 CI 命令（原因见上）。
若后续需要真实窗口证据，应单独增加带 Skia 系统依赖的平台 job。

## English Summary

MoOffice is a MoonBit office suite built on MoUI. M0 is a MoSlide vertical spike:
one platform-neutral MoUI app opens a PPTX (CLI path or demo), renders the current
slide through a custom canvas, edits one text shape, saves through the
`moonbitlang/pptx` adapter, and reopens the result with the edit intact. MoSheet
and MoWrite remain roadmap placeholders. The engine adapter owns all DTOs, the
renderer consumes only those DTOs, and document mutations flow through explicit
messages. See `docs/architecture.md` for the layer boundaries and the sections
above for run/test commands and known limitations.
