# MoOffice

MoOffice 是面向 MoonBit/MoUI 开发者的开发预览办公套件：在一个原生 Skia 壳中提供 **MoSlide**、**MoSheet** 与 **MoWrite**。

[![CI](https://github.com/moui-mbt/mooffice/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/moui-mbt/mooffice/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache--2.0-blue.svg)](LICENSE)

> **状态：开发预览（developer preview）。** 这不是成熟办公套件；API、格式支持和交互仍会变化。

## 当前界面

当前 v4 主界面（真实 offscreen Skia，1440×900）：

<table>
  <tr>
    <td align="center"><img src="docs/images/ui-v4-moslide-1440x900.png" alt="MoSlide v4"><br><sub>MoSlide</sub></td>
    <td align="center"><img src="docs/images/ui-v4-mosheet-1440x900.png" alt="MoSheet v4"><br><sub>MoSheet</sub></td>
    <td align="center"><img src="docs/images/ui-v4-mowrite-1440x900.png" alt="MoWrite v4"><br><sub>MoWrite</sub></td>
  </tr>
</table>

[v3 → v4 1440×900](docs/images/ui-v4-before-after-1440x900.png) · [v3 → v4 720×480](docs/images/ui-v4-before-after-720x480.png) · [MoSlide 720](docs/images/ui-v4-moslide-720x480.png) · [MoSheet 720](docs/images/ui-v4-mosheet-720x480.png) · [MoWrite 720](docs/images/ui-v4-mowrite-720x480.png)

v4 使用 Office 式平面工作区 tab、单一 Ribbon 与任务窗格属性区，画布保持克制的桌面办公 chrome。1440/1280/720 三档响应式布局，720 宽把低频命令收入真实“更多”展开带。所有按钮绑定真实 `Msg`，没有占位命令；完整设计系统与尺寸/token 说明见 [`docs/development.md`](docs/development.md#ui-v4-设计系统)。

## 项目概览

MoOffice 构建在 [MoUI](https://github.com/wzzc-dev/MoUI) 与 MoonBit 之上，采用 TEA 风格的 `Msg`/`update`，由原生 Skia 绘制界面；`engines/` 负责 PPTX、XLSX、DOCX 与 PDF 的 OOXML 适配，应用层只消费 MoOffice-owned DTO。

三个工作区共享同一个壳、Ribbon 与平台入口，但各自保留文档、选择、dirty、保存路径和 undo/redo 历史。切换工作区不会覆盖另一个文档的状态；这不是完整的多文档 `DocumentSession` 实现。

## 应用与能力

| 应用 | 格式 | 核心能力 |
| --- | --- | --- |
| **MoSlide** | PPTX | 演示文稿编辑、图表/表格、动画、演示模式与 native PDF |
| **MoSheet** | XLSX | 表格、公式、图表、数据工具与查找排序筛选 |
| **MoWrite** | DOCX | 分页文档、富文本、表格、页眉页脚与查找统计 |

### MoSlide

- 打开、编辑、保存 PPTX；支持 CLI 参数与桌面原生打开/另存为。
- 多 run 文本原位编辑、粗体/斜体/下划线/字号/颜色/对齐；shape 选择、8 handles、移动缩放、复制与层级。
- 真实 PNG/JPEG 图片渲染与插入，保留 crop、旋转、翻转和媒体 bytes。
- 真实 table graphic frame 读取、插入、行列增删与 cell 文本编辑；合并 cell 只读。
- Bar/Line/Pie 图表读取、插入、数据编辑与删除；图表数据重建会重置 PowerPoint 自定义样式。
- Typed 入场动画与过渡，支持 Fade/FlyIn/Wipe/Appear 与 Fade/Push/Wipe；演讲者备注为纯文本。
- 全窗口演示、键盘翻页、计时、黑屏、备注面板；宿主支持时请求 native fullscreen，否则明确窗口内演示。
- Native PDF 仅用于不含 chart/table graphic frame 的 deck；含图表或表格的 deck 明确返回 `Unsupported`。

### MoSheet

- 打开、编辑、保存 XLSX；CLI 可识别 `.xlsm` 打开，虚拟网格覆盖 1,048,576 × 16,384。
- 打开即重算公式，支持同表/基础跨表引用、循环与错误显示；最多重算 4096 个公式。
- General、`0.00`、`0.00%`、`¥`、`$` 数字格式；范围选择、应用内 typed 剪贴板、行列尺寸与基础格式。
- 工作表新增/改名/删除/切换；有公式引用时安全拒绝重命名。
- Col/Bar/Line/Pie 图表读取、按选区插入与删除；条件格式、冻结窗格。
- 矩形合并、inline-list 数据验证与 classic 纯文本批注。
- 查找到下一处/上一处，支持显示文本或公式；替换当前/全部并保留样式、格式、验证与批注。
- 纯值矩形排序、固定表头；表头视图筛选不持久化到 XLSX，隐藏行在查找/替换时跳过。

### MoWrite

- 打开、编辑、保存 DOCX；真实 native DOCX splice 与保存重开。
- 全篇分页与页面导航，画布来自 `pagelayout` 真实页面坐标。
- 多 run 富文本、逐 run 编辑、段落插入/删除与对齐；工具栏命令作用于当前 run/段落。
- 真实表格结构、行列增删、列宽/行高、矩形合并/拆分、底纹、四边边框与水平/垂直对齐。
- 页眉页脚纯文本编辑、显式分页符、单节 A4/Letter 页面设置与 PDF furniture。
- 文档查找替换、跨页命中导航与 run 级高亮；替换当前/全部为原子命令。
- CJK/Unicode 字数统计：字符、汉字、词、段落、表格与页数。
- Native 静态 PDF 导出，保留正文、表格、图片与页眉页脚。

### 通用能力

- 桌面原生打开/保存/另存为；三个工作区共用同一文件服务流程。
- 所有文档修改经 `Msg`/`update`，undo/redo 上限 50 步。
- 同一 MoUI 壳内切换 MoSlide/MoSheet/MoWrite，文档状态互相隔离。
- 1440/1280/720 响应式桌面 UI；命令均有真实绑定，不放置空按钮。
- Web 仅提供 wasm-gc 预览；二进制读写与 native PDF 不可用。

## 快速开始

前置：MoonBit 工具链（版本见 `.moonbit-toolchain`）、MoUI CLI 0.10.7、对应平台的 native Skia/Vulkan 依赖。

```sh
moon install wzzc-dev/moui_cli/cmd/moui
moui --version --json
moon update
```

Linux：

```sh
moon run linux_skia --target native -- fixtures/mooffice-demo.pptx
moon run linux_skia --target native
```

macOS / Windows：

```sh
moon run macos_skia --target native -- fixtures/mooffice-demo.pptx
moon run windows_skia --target native -- fixtures/mooffice-demo.pptx
```

CLI 按扩展名进入三个工作区：

```sh
moon run linux_skia --target native -- fixtures/mooffice-demo.pptx
moon run linux_skia --target native -- fixtures/mooffice-demo.xlsx
moon run linux_skia --target native -- fixtures/mooffice-demo.docx
```

不带参数启动默认进入 MoSlide 内置演示；顶部工作区 tab 可切换并加载对应演示。Linux 原生窗口需安装 Skia/Vulkan 链接依赖，`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` 只用于 headless check/test，不用于打开窗口。

Web 入口在 `web_wasm/`，保留 wasm-gc scaffold 与网格预览；XLSX/DOCX 二进制读写和 PDF 导出需要 native target，Web 不可作为可往返交付。更多运行细节见 [`docs/development.md`](docs/development.md#环境与运行)。

## 项目结构

```text
app/                  共享 TEA shell、工作区/文件命令与状态
editors/moslide/      幻灯片画布、命中、表格/图表、演示状态机
editors/mosheet/      虚拟网格、范围、冻结、合并与数据工具
editors/mowrite/      DOCX 页面、文本/表格命中与绘制
engines/pptx/         PPTX/chart/notes 适配与 MoOffice DTO
engines/xlsx/         XLSX 公式、图表、验证、批注与保存
engines/docx/         DOCX 分页、查找统计、表格与 splice
engines/pdf_export/    native PPTX→PDF seam
linux_skia/            Linux 平台入口
macos_skia/            macOS 平台入口
windows_skia/          Windows 平台入口
web_wasm/              wasm-gc 预览入口
fixtures/              检入的 PPTX/XLSX/DOCX 证据文件
tools/                 fixture、截图与 PDF 证据工具
docs/                  architecture、milestones、development、evidence
```

依赖方向：平台入口 → `app` → `editors` → `engines` → 上游 OOXML/PDF 库；`app`、`editors` 与平台入口不接触上游文档类型。详细分层见 [`docs/architecture.md`](docs/architecture.md)。

## 开发与验证

CI 与本机 headless 使用同一组命令：

```sh
export MOUI_SKIA_DISABLE_PREBUILD_SKIA=1
moon check --deny-warn
moon check --target wasm-gc --deny-warn
moon fmt --check
moon test \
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

GitHub Actions 安装 pinned MoonBit 工具链，依次运行 native/wasm-gc check、8 包 native 测试与格式检查；CI 不打开原生窗口，也不生成 Skia 截图。fixture 生成、截图复现、round-trip 细节与完整测试覆盖见 [`docs/development.md`](docs/development.md)。

## 当前限制

- **开发预览**：API、OOXML 覆盖和交互仍会变化，不应按生产办公套件评估。
- **Web 限制**：XLSX/DOCX 二进制读写与 PDF 导出不可用，只提供预览或明确报错。
- **PPTX→PDF**：含 chart/table graphic frame 的 deck 明确返回 `Unsupported`，不会生成半截 PDF。
- **剪贴板**：承诺仅应用内 typed 矩阵；Linux 系统 TSV bridge 不是跨平台保证，offscreen/Web/当前 macOS/Windows 上下文显示仅应用内。
- **MoSheet 格式边界**：当前没有单元格边框编辑命令；筛选不持久化；排序只承诺纯值矩形范围。
- **原生窗口验证**：原生文件对话框已接入，但 CI 未自动点击 macOS/Windows 原生窗口。
- **截图证据**：所有截图是 offscreen Skia 渲染，不是原生窗口/fullscreen 截图；macOS/Windows 原生窗口未在 CI 启动。
- **MoSlide 演示**：只回放基础 typed 入场/切换，不含路径/音效/视频/触发器；native fullscreen 不可用时只做窗口内演示。
- **MoSlide 格式**：只支持 bar/line/pie；图表数据重建会重置样式；富文本为 run 级，图片仅 PNG/JPEG。
- **MoWrite 边界**：全文格式为 run 级，不做跨 run 范围选择；图片只读；脚注/分栏/多节页面设置/复杂页眉页脚域不编辑，表格固定行高 `Unsupported`。
- **MoSheet 边界**：验证仅 inline list，批注仅 classic 纯文本，条件格式/chart 仅基础子集；无打印/PDF；公式最多重算 4096 个。
- **OOXML fidelity**：依赖上游能保留的字段与 ZIP part，不声明完整 round-trip；未建模属性只做尽力保留。

## 里程碑

| 应用 | 已完成 | 交付轨迹 |
| --- | --- | --- |
| MoSlide | M0–M5 | PPTX 打开/编辑 → 图片/富文本/PDF → 图表/切换/备注 → 表格/动画/演示 |
| MoSheet | M0–M5 | 网格/编辑 → 范围/格式 → 重算/工作表 → 图表/冻结 → 合并/验证/批注 → 查找排序筛选 |
| MoWrite | M0–M5 | DOCX splice → 分页/富文本 → 表格/图片/PDF → 页眉页脚 → 表格格式 → 查找统计 |

MoWrite M5 由 PR #19 → `f56c5342` 合并；UI v4 由 PR #23 → `7abcd294` 合并。完整 SHA/PR/证据与历史截图见 [`docs/milestones.md`](docs/milestones.md)。

## 文档索引

- [架构与分层](docs/architecture.md)
- [里程碑与历史证据](docs/milestones.md)
- [开发、fixture、截图与验证](docs/development.md)
- [截图与渲染证据](docs/evidence/screenshot.md)
- [UI v4 证据](docs/evidence/ui-v4.md) · [原生文件对话框证据](docs/evidence/file-dialogs.md)
- [English summary](docs/english.md)

## English

MoOffice is a developer-preview office suite for MoonBit and MoUI, not a production-ready replacement for desktop office suites.
It combines MoSlide (PPTX), MoSheet (XLSX), and MoWrite (DOCX) in one native Skia shell, with a shared TEA `Msg`/`update` architecture and isolated per-workspace document state.
Core coverage includes native open/save flows, 50-step undo/redo, real OOXML-backed editing, charts, tables, pagination, find/replace, presentation mode, and native static PDF export where supported.
Important limits: Web is preview-only; chart/table PPTX decks are not supported by native PDF export; clipboard, formatting, and OOXML fidelity are intentionally bounded as documented above.
See [architecture](docs/architecture.md), [milestones](docs/milestones.md), [development](docs/development.md), and the [English reference](docs/english.md).

## License

Apache-2.0. See [LICENSE](LICENSE).
