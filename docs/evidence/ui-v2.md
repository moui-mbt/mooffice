# MoOffice UI v2 视觉重构证据

基线：`origin/main@f56c534`（本轮开工时最新 `main`）。
分支：`wzzc-dev/mooffice-ui-v2`。
MoUI：`0.10.7`（workspace 锁定的真实版本，不假设新版 API）。

本 PR 只改 UI 呈现与 UI 局部状态。Model/Msg/update 中新增的
`SelectRibbonTab(Int32)` 与 `RibbonHover(String, Bool)` 只改变 Ribbon
选中/悬停，不触碰文档内容、dirty、revision、undo、DTO、engines、解析保存、
renderer 坐标或命中测试。每个 Ribbon/格式条按钮都连接到现有真实 `Msg`。

## v2 视觉策略

v1 的统一 tokens 已解决颜色和基础间距，但截图仍以文字按钮墙为主。v2 的
结构性改造是：

- **三段层级**：38 DIP 浅色标题栏、90 DIP Ribbon、正文画布/纸张/网格；
  Ribbon 与画布之间只在需要时出现格式条，不再叠回多排同级工具按钮。
- **真实 Ribbon**：每个工作区 4 个真实 tab（`SelectRibbonTab`），当前 tab
  有浅色底、强调文字和 2 DIP 下划线；tab 下按“文件/编辑/插入/数据/页面”等
  2–4 个组组织，组间用留白和 1 DIP 竖线，不再给每个命令套独立卡片。
- **统一图标**：使用 MoUI 0.10.7 真实 `@views.lucide_icon` primitive；
  高频 Ribbon 图标 18 px、格式/折叠控件 14–16 px，线宽与颜色由共享 helper
  统一。没有 emoji、混合 Unicode 拼图或空按钮。
- **控件分级**：保存是实心强调按钮；普通命令无边框、悬停浅底、选中浅蓝；
  disabled 降低对比度；格式条按钮/颜色块与 Ribbon 命令使用同一命中样式。
- **景深与内容面**：MoSlide 浅灰工作区 + 白色 16:9 页面 + 柔和阴影；
  MoSheet 白色网格面 + 灰列头/行头 + 蓝色选区；MoWrite 浅灰桌面 + 居中
  白色纸张 + renderer 真实页阴影。未改页面比例、缩放或画布坐标。
- **卡片化属性面板**：标题行 + 折叠动作 + 分组内容；文本/表格/图表/动画/
  切换/备注、条件格式/冻结/验证/批注/查找排序筛选、文本/表格结构/表格格式/
  页面/页眉页脚分别成为可折叠卡片。
- **低噪声状态栏**：28 DIP；页码/工作表/幻灯片、选区、保存、缩放与关键状态
  保留短摘要，长诊断进入对应面板。
- **响应式**：宽屏显示完整组标题；低于 900 DIP 时 Ribbon 命令收为 36 DIP
  图标位并减少组标签占用；720 DIP 时面板收窄、左侧栏收窄、高级区进入真实
  `ScrollView`，中心画布保持至少 280 DIP 宽、150–160 DIP 高。

## Before / after 同尺寸 montage

以下 montage 由提交内的 `tools/screenshot_ui_v2/make_montage.sh` 从同一组
真实 offscreen Skia 截图生成。v1 与 v2 都先按 2× 渲染，再在 montage 中等比例
缩到 1× 逻辑尺寸并加标签；两列左右并排，三个工作区各占一行。720×480 的
MoSheet 使用 v1/v2 都存在的“高级面板”截图，其余使用主界面截图。

```sh
tools/screenshot_ui_v2/make_montage.sh 1440x900
tools/screenshot_ui_v2/make_montage.sh 1280x800
tools/screenshot_ui_v2/make_montage.sh 720x480
```

- 1440×900：`docs/images/ui-v2-before-after-1440x900.png`
  （SHA-256 `eaa7701390e914993b646666657bed1988301110142542f60553664ea7a86e4f`）
- 1280×800：`docs/images/ui-v2-before-after-1280x800.png`
  （SHA-256 `f27002b5d8743e84e063363fd1f1e4ba52d25bbef6fc73b8c3251ce4505059c2`）
- 720×480：`docs/images/ui-v2-before-after-720x480.png`
  （SHA-256 `8057785e11994cc11486e7a7ad346409a0080a6f27d6d64e1faee667f2d8d866`）

可直接看到的 v1→v2 结构差异：

- 顶部从“品牌 + 普通文字切换 + 一排大按钮”变成 38 DIP 三段式标题栏、
  真实 segmented workspace control、Ribbon tabs、组标题和细竖线。
- 命令从同尺寸文字块墙变成 18 px 线性图标 + 12/13 px 标签；高频命令直接
  展示，低频命令进入真实“更多”折叠带。
- 画布从“工具面板中的一块内容”变成视觉中心：浅灰 desk、白色页面/网格、
  阴影/边界、缩略图卡片和右侧分组面板形成明确前后层级。
- 属性区从连续字段流变成标题可折叠、带间距和边界的分组卡片。

## Screenshot evidence

全部 PNG 由提交内的 `tools/screenshot_ui_v2/` 生成。fixture 来自仓库真实
`fixtures/*.pptx|xlsx|docx`；状态通过公开 `@app.Msg`/`update` 构造；没有
截图专用假状态、占位图或原生窗口冒充。每次 capture JSON 均为
`ok:true`、`renderer:"skia"`、`diagnostics:[]`、`scale:2.0`。JSON 与 PNG
同名，位于 `docs/evidence/ui-v2/`。

### 1440×900（PNG 2880×1800）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 主界面 | `docs/images/ui-v2-moslide-1440x900.png` | `f337d977bf0f11ffc52747b9f9d23155487e455c129ec9221c9c52ed29edf6e7` |
| MoSlide 文本属性 | `docs/images/ui-v2-moslide-inspector.png` | `181236de4e64ba5c9e33b8d85deb0aadea7b1d361e4f1fa2bd7f8747eb8f6305` |
| MoSlide 动画面板 | `docs/images/ui-v2-moslide-animation.png` | `e1eb6e67c1c9ff5cca542228262d697f9bae02109e264210f3d5a1f1214a8ccf` |
| MoSheet 主表格 | `docs/images/ui-v2-mosheet-1440x900.png` | `f8b5e71e229b255a9c8bd5f38f4952589c8523d59b14ab54b4ddc794ca32be80` |
| MoSheet Data tab | `docs/images/ui-v2-mosheet-data.png` | `5ff7458146af44c0d4800b8b2f9fbfcb151304eb4bb4c5a6e291c4232c44e25e` |
| MoSheet 高级面板 | `docs/images/ui-v2-mosheet-advanced.png` | `db3a2214215d6dfa04636d64b09004347def2697d385c6f51f94055090d44941` |
| MoSheet M5 面板 | `docs/images/ui-v2-mosheet-m5.png` | `e1d0cfdc4484ae6748d81e86af1747d5d557931deba5bcffe5af9437a91b69bc` |
| MoSheet M5 Data tab | `docs/images/ui-v2-mosheet-m5-data.png` | `f00a252b02ab7f9d2532db62896edc2e70007b85c1eade9c2f555c9700bdb6ae` |
| MoWrite 主文档 | `docs/images/ui-v2-mowrite-1440x900.png` | `be977c5a88e320ea54a1350d813f6614047021e9e97e3e98d93381fee682c80b` |
| MoWrite 表格 | `docs/images/ui-v2-mowrite-tables.png` | `586ad4b058213c24eefb08613d1c05b4de9f563735fb10cdedbde701b39056cf` |
| MoWrite 页面设置 | `docs/images/ui-v2-mowrite-page.png` | `bef0c224155070525014125f00eed88177ad54d7f3801f02bfe0273ba7dc2a37` |
| MoWrite 页眉页脚 | `docs/images/ui-v2-mowrite-header-footer.png` | `3892ed8af0ab1810dbd0066b3dedb950db5a8d3d1886c2022df5c90b7d9313e2` |
| MoWrite 查找 | `docs/images/ui-v2-mowrite-find.png` | `17f90bd37b56f7a1f8d49940bbb73618c5e2061bc88a05334a99d7799440142d` |
| MoWrite 字数统计 | `docs/images/ui-v2-mowrite-stats.png` | `50f9d80093f8f43688e4151d70268bb79ce0ca4dc8d356c9178038bda2bedf3d` |

### 1280×800（PNG 2560×1600）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide | `docs/images/ui-v2-moslide-1280x800.png` | `ef68c7bf030484b90ee919f0a150bb6731487e376ee5c742c2061d29cd0c2da9` |
| MoSheet | `docs/images/ui-v2-mosheet-1280x800.png` | `fda6b74906f52e5a21fe1179d8bff351faf4d056acbf85fa43d05b64cbc2bbfe` |
| MoSheet 高级面板 | `docs/images/ui-v2-mosheet-advanced-1280x800.png` | `2456874c737e56910daebb548f4ab3618c6d7703d122b9edf1c89f299dfde70e` |
| MoSheet M5 | `docs/images/ui-v2-mosheet-m5-1280x800.png` | `529242247fc0967c921b6310fe04ec571d0e0fefeac5b77578f1dc675f62b107` |
| MoWrite | `docs/images/ui-v2-mowrite-1280x800.png` | `ea3a872f8f707e536f7848130b0748a3d066768d5a28c47dba24131ada42f083` |
| MoWrite 表格 | `docs/images/ui-v2-mowrite-tables-1280x800.png` | `b27f07ce2b7b2145e1b1dd65b52b21326c9c1281af5511ea2aa9ffb4bd1eb965` |

### 720×480（PNG 1440×960）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 紧凑 | `docs/images/ui-v2-moslide-720x480.png` | `47a51b4e07a3ccd24ce4201248709a29c942a27e4f9ea1681e4baa57adcba8af` |
| MoSheet 紧凑 | `docs/images/ui-v2-mosheet-720x480.png` | `a0a9d145b859d4b3a1142812a764f90d149236a1a909dffc4a1a5bb8fe8b27f5` |
| MoSheet 高级面板 | `docs/images/ui-v2-mosheet-advanced-720x480.png` | `afa84a004fd5b9a378fc31e033a8882f752c3816faf4032d25b31aa1a3f23ce6` |
| MoWrite 紧凑 | `docs/images/ui-v2-mowrite-720x480.png` | `dea98d13b2009988328d023934341fadbb02d448d4913c30366814da516522cb` |
| MoWrite 表格 | `docs/images/ui-v2-mowrite-tables-720x480.png` | `5e60b16951e8ac328bf936f764043646b5311e802871e9b72890870a2f7701f5` |
| MoWrite 详情 | `docs/images/ui-v2-mowrite-details-720x480.png` | `dee21b53473b1570781bca5ba3deab3d38415b64ae7c63e1ff56b83720cb1a18` |

### 1920×1080（PNG 3840×2160）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide | `docs/images/ui-v2-moslide-1920x1080.png` | `2383b3ef6ac9ae9ff7bdda694706eeabd75c4caad0c94d23cd87ec248f7bd641` |
| MoSheet | `docs/images/ui-v2-mosheet-1920x1080.png` | `574a15aa06ddeda52f03346f2a8c89eebf941083b4ad4e0d159ea9fa12e7247b` |
| MoWrite | `docs/images/ui-v2-mowrite-1920x1080.png` | `3e0948c704d48ba17687adcdf18a77659a6d5d4d67db60cf9d88687a60540004` |

可复现 capture 模板（Skia include/lib/stub 指向 workspace 内的 pinned
0.10.7 cache；渲染时 unset 快速检查用的 `MOUI_SKIA_DISABLE_PREBUILD_SKIA`）：

```sh
unset MOUI_SKIA_DISABLE_PREBUILD_SKIA
ROOT="$PWD"
CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
export LIBRARY_PATH=/tmp/moui-libs   # libvulkan.so -> libvulkan.so.1
export MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package"
export MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64"
export MOUI_SKIA_STUB_LIB="$CACHE/stub-build/linux-skia-392403-10-294/libmoui_skia_stub.a"
MOOFFICE_UI_SHOT=slide \
  moui agent screenshot "$ROOT" --app tools/screenshot_ui_v2 \
  --out "$ROOT/docs/images/ui-v2-moslide-1440x900.png" \
  --width 1440 --height 900 --scale 2.0 --json \
  > "$ROOT/docs/evidence/ui-v2/moslide-1440x900.json"
```

非空/标签 spot check 使用 ImageMagick 与 tesseract：

```text
ui-v2-moslide-1440x900.png          mean=0.955537 std=0.137848  OCR: MoOffice / MoSlide / MoSheet / MoWrite
ui-v2-mosheet-1440x900.png          mean=0.977163 std=0.0943837 OCR: MoOffice / MoSlide / MoSheet / MoWrite
ui-v2-mowrite-1440x900.png          mean=0.946405 std=0.117041 OCR: MoOffice / MoWrite
ui-v2-moslide-720x480.png           mean=0.952886 std=0.139125  OCR: MoOffice
ui-v2-mosheet-advanced-720x480.png  mean=0.905470 std=0.218162  OCR: MoOffice / MoSheet
ui-v2-mowrite-720x480.png           mean=0.943382 std=0.138969  OCR: MoOffice / MoWrite
```

## 语义 / 边界审计

每个代表模式都用真实 `moui agent inspect --only semantics` 重新 capture。
下表“越界”只统计不在真实 MoUI `ScrollView` 子树内、且 frame 超出根
viewport 的非滚动节点；滚动内容允许在自己的 viewport 内延伸。所有报告的
根 frame 都等于请求的逻辑尺寸，`diagnostics` 全部为 `[]`。

| Inspect | 逻辑尺寸 | 节点 | 可聚焦 | 动作 | ScrollView | 非滚动越界 | Diagnostics |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `inspect-slide-1920x1080.json` | 1920×1080 | 117 | 48 | 96 | 2 | 0 | 0 |
| `inspect-sheet-1920x1080.json` | 1920×1080 | 97 | 40 | 82 | 1 | 0 | 0 |
| `inspect-write-1920x1080.json` | 1920×1080 | 123 | 61 | 123 | 2 | 0 | 0 |
| `inspect-slide-animation-1440x900.json` | 1440×900 | 151 | 68 | 138 | 2 | 0 | 0 |
| `inspect-sheet-advanced-1440x900.json` | 1440×900 | 171 | 83 | 176 | 2 | 0 | 0 |
| `inspect-sheet-m5-data-1440x900.json` | 1440×900 | 125 | 66 | 136 | 1 | 0 | 0 |
| `inspect-write-tables-1440x900.json` | 1440×900 | 181 | 100 | 205 | 2 | 0 | 0 |
| `inspect-write-details-1440x900.json` | 1440×900 | 134 | 70 | 141 | 2 | 0 | 0 |
| `inspect-slide-1280x800.json` | 1280×800 | 117 | 48 | 96 | 2 | 0 | 0 |
| `inspect-sheet-advanced-1280x800.json` | 1280×800 | 171 | 83 | 176 | 2 | 0 | 0 |
| `inspect-write-tables-1280x800.json` | 1280×800 | 181 | 100 | 205 | 2 | 0 | 0 |
| `inspect-slide-720x480.json` | 720×480 | 103 | 48 | 96 | 2 | 0 | 0 |
| `inspect-sheet-advanced-720x480.json` | 720×480 | 147 | 78 | 168 | 4 | 0 | 0 |
| `inspect-write-tables-720x480.json` | 720×480 | 167 | 98 | 201 | 2 | 0 | 0 |

复现模板：

```sh
MOOFFICE_UI_SHOT=slide \
  moui agent inspect --project "$PWD" --app tools/screenshot_ui_v2 \
  --width 720 --height 480 --scale 2.0 --only semantics --json \
  > docs/evidence/ui-v2/inspect-slide-720x480.json
```

14 份 inspect JSON 均包含真实节点树；本次重建时清除了旧脚本被 zsh 转义
破坏的 `\\x`/`\\0` 文件名，并逐份校验 `ok:true`、根尺寸与 diagnostics。

## 三工作区变化摘要

### MoSlide

- 标题栏：品牌 + MoSlide/MoSheet/MoWrite segmented control + 真实文档名/
  工作区副标题 + 保存状态 pill + 实心保存按钮；窄窗口品牌收成 “M” 方块，
  工作区标签收成 `Slide/Sheet/Write`。
- Ribbon：`开始`（文件/编辑 6 命令）、`插入`（插入/形状/图表 9 命令）、
  `切换动画`（文字/表格/图表/动画/切换/备注 6 面板）、`演示`（播放/页面/
  排列 8 命令）；“更多”折叠真实添加形状和页面上下移。
- 画布：浅灰 desk、白色 16:9 slide、柔和阴影；左侧缩略图卡有选中边条/
  浅色底和页号标题；原有 handle 坐标与命中测试未改。
- 面板：文本、表格、图表、动画、切换、备注均为独立可折叠卡片，展开时才
  显示字段和操作。
- 状态栏：保留页号/当前对象/保存/缩放等摘要。

### MoSheet

- Ribbon：`开始`（文件/剪贴板/编辑 8 命令）、`插入`（图表/表格 7 命令）、
  `数据`（分析/查找视图 7 命令）、`视图`（缩放/工作表 6 命令）；
  条件格式、冻结、验证、批注、M5 查找/排序/筛选都有真实 `数据` tab 入口。
- 第二层公式栏、第三层格式条各自独立，不再和 Ribbon 混成一大排按钮。
- 网格是主视觉：白色数据面、灰列头/行头、蓝色当前单元格/范围；冻结线、
  批注/图表/合并状态沿用 renderer 真实绘制。
- 高级面板按条件格式/冻结/验证/批注/查找排序筛选分组；720 宽高级区域
  使用真实 `ScrollView`，网格保留可用高度。
- 工作表切换/新增/改名/删除仍在真实 `视图` tab 与左侧紧凑列表。

### MoWrite

- Ribbon：`开始`（文件/编辑 6 命令）、`插入`（表格/分页/页眉页脚 5 命令）、
  `布局`（页面/文档 5 命令）、`视图`（查找/字数/缩放 5 命令）。
- 紧凑格式条独立承载 B/I/U、字号、文字色、对齐、插入/删除段落；表格工具
  通过真实选区/面板打开，不伪造上下文菜单。
- 画布：浅灰桌面 + 居中白色纸张 + renderer 真实页阴影；左侧页面/分页符
  rail、右侧文本/表格结构/表格格式/页面/页眉页脚卡片化。
- 查找命中、run 高亮、分页、PDF、M5 统计与跨页导航保留现有 Msg 行为。

## 真实按钮 / 图标绑定

共享控件：

| 控件 | 绑定 |
| --- | --- |
| 标题栏 MoSlide/MoSheet/MoWrite segmented control | `SwitchDocument(MoSlide/MoSheet/MoWrite)` |
| 标题栏保存 | `Save` |
| Ribbon tab | `SelectRibbonTab(index)`（只改呈现，unit test 断言 revision/dirty/title 不变） |
| Ribbon hover | `RibbonHover(id, hovered)`（只改悬停呈现） |
| Ribbon “更多” | `ToggleUiDetails`（真实展开带，不是假 menu/popover） |
| 属性卡片标题/收起 | 现有 `Toggle*Inspector` / `ToggleWrite*Panel` |
| MoSlide 缩略图 | `SelectSlide(index)` |
| MoSheet 工作表列表 | `SelectSheet(index)` |
| MoWrite 页面/分页符 rail | `SelectWritePage(index)` / `SelectWritePageBreak(index)` |

### MoSlide Ribbon

| Tab | 命令 | 图标 | 绑定 Msg |
| --- | --- | --- | --- |
| 开始 | `加载示例` | `upload` | `LoadDemo` |
| 开始 | `保存` | `save` | `Save` |
| 开始 | `导出 PDF` | `download` | `ExportPdf` |
| 开始 | `撤销` | `arrow-left` | `Undo` |
| 开始 | `重做` | `arrow-right` | `Redo` |
| 开始 | `编辑文本` | `pencil` | `StartTextEditSelected` |
| 插入 | `文本框` | `file-text` | `InsertShape(@engine.InsertTextBox)` |
| 插入 | `表格` | `table` | `InsertTable` |
| 插入 | `图片` | `image` | `InsertPicture` |
| 插入 | `矩形` | `square` | `InsertShape(@engine.InsertRectangle)` |
| 插入 | `椭圆` | `compass` | `InsertShape(@engine.InsertEllipse)` |
| 插入 | `线条` | `minus` | `InsertShape(@engine.InsertLine)` |
| 插入 | `柱图` | `bar-chart-3` | `InsertChart(@engine.MoChartKind::Bar)` |
| 插入 | `折线` | `line-chart` | `InsertChart(@engine.MoChartKind::Line)` |
| 插入 | `饼图` | `pie-chart` | `InsertChart(@engine.MoChartKind::Pie)` |
| 切换动画 | `文字` | `pencil` | `ToggleTextInspector` |
| 切换动画 | `表格` | `table` | `ToggleTableInspector` |
| 切换动画 | `图表` | `pie-chart` | `ToggleChartInspector` |
| 切换动画 | `动画` | `zap` | `ToggleAnimationInspector` |
| 切换动画 | `切换` | `refresh-cw` | `ToggleTransitionInspector` |
| 切换动画 | `备注` | `file-text` | `ToggleNotesInspector` |
| 演示 | `从头播放` | `play` | `StartPresentation(true)` |
| 演示 | `当前页` | `maximize` | `StartPresentation(false)` |
| 演示 | `加页` | `plus` | `AddSlide` |
| 演示 | `复页` | `copy` | `DuplicateSlide` |
| 演示 | `删页` | `trash-2` | `DeleteSlide` |
| 演示 | `前移` | `arrow-right` | `BringForward` |
| 演示 | `后移` | `arrow-left` | `SendBackward` |
| 演示 | `复制` | `copy` | `DuplicateShape` |
| 更多 | `矩形` | `square` | `InsertShape(@engine.InsertRectangle)` |
| 更多 | `椭圆` | `compass` | `InsertShape(@engine.InsertEllipse)` |
| 更多 | `线条` | `minus` | `InsertShape(@engine.InsertLine)` |
| 更多 | `上移` | `arrow-left` | `MoveSlideUp` |
| 更多 | `下移` | `arrow-right` | `MoveSlideDown` |
| 更多 | `复制` | `copy` | `DuplicateShape` |
| 更多 | `前移` | `arrow-right` | `BringForward` |
| 更多 | `后移` | `arrow-left` | `SendBackward` |

MoSlide 格式条：`B/I/U` → `ToggleBold/ToggleItalic/ToggleUnderline`；
`A−/A+` → `ChangeFontSize(-2/+2)`；四个文字色块 → `SetTextColor(0..3)`；
`左/中/右` → `SetAlignment(Left/Center/Right)`。

### MoSheet Ribbon

| Tab | 命令 | 图标 | 绑定 Msg |
| --- | --- | --- | --- |
| 开始 | `加载示例` | `upload` | `LoadSheetDemo` |
| 开始 | `保存` | `save` | `Save` |
| 开始 | `复制` | `copy` | `SheetCopy` |
| 开始 | `剪切` | `move` | `SheetCut` |
| 开始 | `粘贴` | `clipboard` | `SheetPaste` |
| 开始 | `编辑` | `pencil` | `StartCellEdit` |
| 开始 | `撤销` | `arrow-left` | `Undo` |
| 开始 | `重做` | `arrow-right` | `Redo` |
| 插入 | `柱状` | `bar-chart-3` | `SheetInsertChart(@xlsx_engine.MoSheetChartCol)` |
| 插入 | `条形` | `list` | `SheetInsertChart(@xlsx_engine.MoSheetChartBar)` |
| 插入 | `折线` | `line-chart` | `SheetInsertChart(@xlsx_engine.MoSheetChartLine)` |
| 插入 | `饼图` | `pie-chart` | `SheetInsertChart(@xlsx_engine.MoSheetChartPie)` |
| 插入 | `删图表` | `trash-2` | `SheetDeleteChart` |
| 插入 | `合并` | `grid-3x3` | `SheetMergeCells` |
| 插入 | `取消合并` | `columns-3` | `SheetUnmergeCells` |
| 数据 | `条件格式` | `percent` | `SheetToggleCfPanel(!model.sheet_cf_panel_open())` |
| 数据 | `冻结` | `lock` | `SheetToggleFreezePanel(!model.sheet_freeze_panel_open())` |
| 数据 | `验证` | `check` | `SheetToggleValidationPanel(!model.sheet_validation_panel_open())` |
| 数据 | `批注` | `message-circle` | `SheetToggleCommentPanel(!model.sheet_comment_panel_open())` |
| 数据 | `查找` | `search` | `SheetToggleFindPanel(!model.sheet_m5_find_open())` |
| 数据 | `排序` | `list` | `SheetToggleSortPanel(!model.sheet_m5_sort_open())` |
| 数据 | `筛选` | `filter` | `SheetToggleFilterPanel(!model.sheet_m5_filter_open())` |
| 视图 | `缩小` | `minus` | `SheetZoomBy(-0.1)` |
| 视图 | `放大` | `plus` | `SheetZoomBy(0.1)` |
| 视图 | 当前缩放 % | `percent` | `SheetZoomBy(1.0 - zoom)` |
| 视图 | `新增` | `plus` | `SheetAddSheet` |
| 视图 | `改名` | `pencil` | `StartSheetRename` |
| 视图 | `删除` | `trash-2` | `SheetDeleteSheet` |

MoSheet 格式条：数字格式 picker → `SheetSetNumberFormat`，展开状态 →
`SheetNumberFormatExpanded`；`B/I` → `SheetFormat(Bold/Italic)`；字号
`10/12/14/16` → `SheetFormat(FontSize(n))`；字色/填充 swatches →
`SheetFormat(FontColor/FillColor)`；`左/中/右` →
`SheetFormat(HorizontalAlign(...))`。

### MoWrite Ribbon

| Tab | 命令 | 图标 | 绑定 Msg |
| --- | --- | --- | --- |
| 开始 | `加载示例` | `upload` | `LoadWriteDemo` |
| 开始 | `保存` | `save` | `Save` |
| 开始 | `导出 PDF` | `download` | `ExportPdf` |
| 开始 | `撤销` | `arrow-left` | `Undo` |
| 开始 | `重做` | `arrow-right` | `Redo` |
| 开始 | `编辑段落` | `pencil` | `StartWriteParagraphEdit` |
| 插入 | `表格结构` | `table` | `ToggleWriteStructurePanel` |
| 插入 | `单元格格式` | `grid-3x3` | `ToggleWriteFormatPanel` |
| 插入 | `插入分页符` | `plus` | `InsertWritePageBreak` |
| 插入 | `删除分页符` | `trash-2` | `DeleteWritePageBreak` |
| 插入 | `页眉页脚` | `file-text` | `ToggleWriteHeaderFooter` |
| 布局 | `页面设置` | `settings` | `ToggleWritePageSetup` |
| 布局 | `页眉页脚` | `file-text` | `ToggleWriteHeaderFooter` |
| 布局 | `M3 示例` | `file` | `LoadWriteM3Demo` |
| 布局 | `M4 示例` | `table` | `LoadWriteM4Demo` |
| 布局 | `M5 示例` | `file-text` | `LoadWriteM5Demo` |
| 视图 | `查找` | `search` | `ToggleWriteFindPanel` |
| 视图 | `字数` | `file-text` | `ToggleWriteStatsPanel` |
| 视图 | `缩小` | `minus` | `WriteZoomBy(-0.1)` |
| 视图 | `放大` | `plus` | `WriteZoomBy(0.1)` |
| 视图 | 当前缩放 % | `percent` | `WriteZoomBy(1.0 - zoom)` |

MoWrite 格式条：`B/I/U` → `WriteToggleBold` / `WriteToggleItalic` /
`WriteToggleUnderline`；字号 `12/14/16` → `WriteSetFontSize`；文字色 →
`WriteSetColor`；对齐 → `WriteSetAlignment`；插入/删除段落 →
`InsertWriteParagraph` / `DeleteWriteParagraph`。

## 验证

```sh
export MOUI_SKIA_DISABLE_PREBUILD_SKIA=1
moon check --deny-warn                                  # exit 0
moon check --target wasm-gc --deny-warn                 # exit 0
moon fmt --check                                        # exit 0
moon test -p moui-mbt/mooffice_pptx -p moui-mbt/mooffice_pdf_export \
  -p moui-mbt/mooffice_xlsx -p moui-mbt/mooffice_docx \
  -p moui-mbt/mooffice/editors/moslide -p moui-mbt/mooffice/editors/mosheet \
  -p moui-mbt/mooffice/editors/mowrite -p moui-mbt/mooffice/app \
  --target native                                       # 329/329 passed
```

Ribbon 白盒测试覆盖：

- `SelectRibbonTab` 只改 `ui_ribbon_tab`，revision、dirty 与当前 slide 标题
  不变；越界值 clamp 到 `0..3`。
- `RibbonHover` enter/leave 只改 hover id；切换工作区会重置 tab 和 hover。
- `ui_compact_ribbon` 在 720/899 为 compact、900 起完整；标题/工具/状态
  高度契约分别为 38/90/28 DIP。

## 已知限制 / 真实降级

- 本 v2 证据早于 FileServices 接线：当时标题栏“加载示例”明确表示加载
  内置 fixture，保存仍走真实 `Save`，没有伪造文件选择器或原生窗口。当前
  桌面构建已通过 MoUI 0.10.7 `AppEnvironment` / `FileServices` 提供真实
  原生打开/另存为；Web 二进制读写限制见 README。
- MoUI 0.10.7 没有可验证的菜单/popover API；“更多”使用真实的 Ribbon 展开带
  `ToggleUiDetails`，不是假菜单。低频命令因此最多是一次展开导航。
- 图标不是自绘 sprite 或 Unicode：使用 0.10.7 的 `@views.lucide_icon` 与
  `@views.IconName::Save`；统一由 `ui_icon`/`ui_ribbon_command` 控制尺寸、
  颜色、线宽、悬停和 disabled。
- MoSheet M5 筛选 picker 在证据截图中保持收起；展开 offscreen picker 可能
  产生 renderer scope diagnostics。这是截图工具限制，交互与业务状态未改。
- 长 M5/诊断文本在状态栏按宽度截断；完整文本仍在对应面板/详情中。状态栏
  不展示完整错误或技术诊断。
- MoSheet 筛选仍是 M5 的 session view，不写回 `autoFilter`/隐藏行；这是既有
  业务契约，不是本轮 UI 退化。
- 截图均为 2× offscreen Skia 表面，不声称原生窗口/fullscreen 截图；MoUI
  0.10.7 的 `sun` renderer 未用于本证据。

## 改动文件

- `app/app.mbt`、`app/ui_theme.mbt`：三段式 shell、Ribbon、图标/控件 helper、
  画布/纸张/网格景深、卡片化面板、响应式布局与状态栏。
- `app/ui_theme_wbtest.mbt`、`app/pkg.generated.mbti`：Ribbon 局部状态与
  helper 契约测试、公开 Msg 接口。
- `tools/screenshot_ui_v2/`：真实 fixture + 公开 Msg/update 的 screenshot app、
  mode 矩阵和可复现 montage 脚本。
- `docs/evidence/ui-v2/`、`docs/evidence/ui-v2.md`、`docs/images/ui-v2-*.png`：
  本证据。
