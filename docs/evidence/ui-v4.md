# MoOffice UI v4：Office/WPS 桌面化重构证据

基线：`main@2261986e2e20d8746902c30ba5722bf6eb9359ea`。分支：
`wzzc-dev/mooffice-ui-v4`。MoUI：`0.10.7`。

> 2026-12-17 二次文字裁切（`MoOffice M0`、表格 `120`/`95`）的复现、
> frame 审计和 before/after 见
> [`ui-v4-text-round2.md`](ui-v4-text-round2.md)。
>
> 最新 `origin/main@8b65ab7`（MoUI `0.11.2`）上的 MoSheet 单元格文字
> 纵向裁切复现、修复和 before/after 见
> [`ui-v4-mosheet-cell-clip.md`](ui-v4-mosheet-cell-clip.md)。本页的
> MoSheet capture、montage 哈希和 MoSheet audit 摘要已随该基线更新；
> 其余 v4 设计说明按原始 PR 基线保留。

本 PR 只修改 `app/` 的 UI 呈现、主题 token、测试与
`tools/screenshot_ui_v4/` 截图工具；不触碰 `engines/`、DTO、解析/保存、
文档数据、renderer 坐标、缩放、hit test、undo/redo、公式、动画、分页或
PDF 逻辑。三个工作区的业务命令都继续调用既有真实 `Msg`。

## 结构改动

- **统一窗口外壳**：标题栏 40 DIP，白色表面 + 1 DIP `#D9D9D9` 分隔线；
  左侧 MoOffice 品牌与三个平面工作区 tab，中间单行文档名 + 轻量上下文，
  右侧图标 + 文本保存状态和唯一 Primary 保存动作。三个工作区共用同一套
  左右留白、40 DIP 高度和 1 DIP 分割线。
- **单 Ribbon**：删除 `slide_format_bar_v2`、`sheet_format_bar_v2`、
  `write_format_bar_v2` 及旧 M3/M4 全宽条。每个工作区只保留一条 Ribbon；
  原格式条中的真实命令并入 `开始` tab（MoSheet 保留 Excel 式公式栏）。
  Ribbon tab 32 DIP、command band 76 DIP；大命令约 64×54，小命令
  104×22 堆叠；字体/字号/颜色/数字格式使用 28 DIP 高、4 DIP 圆角的
  共享控件外观。组标题在命令区底部，组间为 1 DIP、40 DIP 高竖线。
- **颜色与间距**：`ui_bg #F3F3F3`、`ui_surface #FFFFFF`、
  `ui_surface_alt #FAFAFA`、`ui_canvas_desk #E6E6E6`、
  `ui_border #D9D9D9`、`ui_text #201F1E`、
  `ui_text_muted #605E5C`、`ui_accent #0F6CBD`、
  `ui_selected #EAF3FB`。统一使用 4/8/12/16/20/24 间距；
  hover、selected、disabled、focusable 与圆角由共享 helper 决定。
- **MoSlide**：左侧紧凑缩略图 rail，活动缩略图 2 DIP accent 边框 + 2 DIP
  左侧强调线；灰色桌面 + 居中白色 16:9 幻灯片 + UI 外层阴影；右侧属性区
  改为任务窗格 section，文字/表格/图表/动画/切换/备注可折叠。
- **MoSheet**：单 Ribbon + Excel 式公式栏（80 DIP name box、`fx`、
  主宽度输入框、1 DIP 边框）+ 网格主体；表头/网格/活动单元格/范围选择
  /冻结线/工作表 tab 采用 Excel 式层级。高级工具继续在右侧可滚动
  “数据工具”面板，不挤压网格。新增/改名/删除/切换工作表仍绑定真实 Msg。
- **MoWrite**：单 Ribbon，字体、字号、B/I/U、文字颜色、对齐、段落操作
  并入 `开始`；灰色桌面 + 居中白色纸张与 UI 外层阴影；文本、表格结构、
  表格格式、页面设置、页眉页脚为任务窗式 section。页面布局、分页、
  坐标、点击命中与 renderer 尺寸未改。
- **状态栏**：26 DIP，顶部 1 DIP 分隔线；左侧页码/工作表、选区、保存
  状态，右侧缩放或视图信息；错误/诊断保留单条可读入口，完整信息留在
  对应面板。三个工作区共用 `ui_status_bar_views` 结构。
- **响应式**：Ribbon 在 `< 1100 DIP` 进入 compact；MoSheet 在
  `< 1320 DIP` 将字色/填充/对齐放入真实 `ToggleUiDetails` 展开带；
  720 宽 MoWrite 的另存为、文字颜色与字号 16 也进入真实展开带。
  左右面板收窄但保留中央画布，不横向溢出，不裁切文字。

## 功能未回退

- MoSlide：打开/保存/另存为/加载示例/PDF、撤销/重做、编辑文本、B/I/U、
  字号、文字颜色、段落对齐、文本框/矩形/椭圆/线条/表格/图片/图表、
  页面新增/复制/删除、排列、动画属性、演示入口全部保留。
- MoSheet：打开/保存/另存为/加载示例、复制/剪切/粘贴、编辑、撤销/重做、
  数字格式、字体/字号、粗斜体、字体颜色、填充、对齐、图表、合并/取消
  合并、条件格式/冻结/验证/批注/查找/排序/筛选、缩放、工作表操作、
  公式栏提交全部保留。
- MoWrite：打开/保存/另存为/加载示例/PDF、撤销/重做、编辑段落、
  B/I/U、字号、文字颜色、对齐、插入/删除段落、表格结构/单元格格式、
  分页符、页面设置、页眉页脚、查找、字数、缩放全部保留。
- 没有新增只有外观、不绑定 `Msg` 的按钮。`SelectRibbonTab`、
  `RibbonHover`、`ToggleUiDetails` 只影响呈现；文件、格式、面板、
  工作表、页面和插入/删除动作都连接到既有真实 `Msg`。
- MoSheet 当前没有可用的单元格边框 `Msg`/DTO/保存路径，因此没有为
  “边框入口”新增空按钮或扩展业务范围；已有字体/字号/粗斜体/填充/
  字体颜色/对齐/数字格式均为真实命令。

## Before / after 同尺寸 montage

由 `tools/screenshot_ui_v4/make_montage.sh` 从提交内 v3/v4 同尺寸真实
offscreen Skia PNG 生成；每行左为 v3、右为 v4，三行依次为 MoSlide、
MoSheet、MoWrite。

| 尺寸 | Montage | 尺寸 px | SHA-256 |
| --- | --- | --- | --- |
| 1440×900 | `docs/images/ui-v4-before-after-1440x900.png` | 2928×2919 | `17f09550cf64bf4470d89f987cf301d77198c5a0e707e0ecdf55026ff0a608e5` |
| 720×480 | `docs/images/ui-v4-before-after-720x480.png` | 1488×1626 | `8c9a3c61f7f61afa29ebe089420bdfe7cda88abf1c7c9252ed8ee00b34c43457` |

可直接看到：旧格式条消失，顶部只保留一条 Ribbon；标题栏从
segmented control/彩色胶囊变为平面 tab + 图标文本状态；大/小命令层级
取代一排同尺寸图标按钮；MoSlide/MoWrite 画布获得桌面感和纸张/幻灯片
阴影；MoSheet 公式栏、表头、活动单元格与数据工具层级更接近 Excel。

## Screenshot evidence

全部 PNG 来自仓库真实 `fixtures/*.pptx|xlsx|docx`，状态通过公开
`@app.Msg`/`update` 构造；没有截图专用假数据、占位图或原生窗口冒充。
13 份 capture envelope 均为 `ok:true`、`renderer:"skia"`、
`diagnostics:[]`，使用 2× offscreen 表面，PNG 尺寸为逻辑尺寸的两倍。
原始 capture JSON 与 audit 文件均位于 `docs/evidence/ui-v4/`。

### 1440×900（PNG 2880×1800）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 主界面 | `docs/images/ui-v4-moslide-1440x900.png` | `59d405b330aa749e626078aa6529f131f106f329715edaa568c6186d63cd494c` |
| MoSlide 属性面板 | `docs/images/ui-v4-moslide-inspector-1440x900.png` | `75e0b10285cc3425b893023814f1fc7a72b0dd7a1817ebc327099c399f88d558` |
| MoSheet 主表格 | `docs/images/ui-v4-mosheet-1440x900.png` | `66e8bf203465062c2750646392000231bff847f0c8e9eb01eb3a2c86db90281b` |
| MoSheet 数据工具 | `docs/images/ui-v4-mosheet-tools-1440x900.png` | `69d87a4449fbbcbcdbe90aacf6b63ad2cbf0c80609e0d6a8eb971a6d34f42688` |
| MoWrite 主文档 | `docs/images/ui-v4-mowrite-1440x900.png` | `a021a9ac89dddb0160c6e9d6eabbdf58d916b00b0605c3fd7eb68dcb9a60d330` |
| MoWrite 表格 | `docs/images/ui-v4-mowrite-tables-1440x900.png` | `8966b9736c704d88e27d0799b1daf9c6ec7504999076092a0f17d459b5aaea84` |
| MoWrite 页面设置 | `docs/images/ui-v4-mowrite-page-1440x900.png` | `516d573a364a1adbb98d10a53a8abf141e1d48677ee72fa6ffa8e93b0b3fb5d8` |

### 1280×800（PNG 2560×1600）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 主界面 | `docs/images/ui-v4-moslide-1280x800.png` | `63b87de8d441a47c29cfbbdbd9ca2fbc10f6e351196488074d4744edeeec15ec` |
| MoSheet 主表格 | `docs/images/ui-v4-mosheet-1280x800.png` | `61cc42eed577c4295734094f1288776f45e057415badf2f335f3db1cb48fca9d` |
| MoWrite 主文档 | `docs/images/ui-v4-mowrite-1280x800.png` | `fa6bf3fb29de31eb5c43ccb0fab80eda4b55ea80abaa393ee1cf40d3c52c01cc` |

### 720×480（PNG 1440×960）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 紧凑主界面 | `docs/images/ui-v4-moslide-720x480.png` | `477bf7af74dbd4ad621a2992f9a05c52f8cb336f51c697fa454035a866e2bd1d` |
| MoSheet 紧凑主表格 | `docs/images/ui-v4-mosheet-720x480.png` | `20e315f7ac3b4ea96eb0cb2d40fa50dc38ab64bc9ef5a1218305a9b19fd2f350` |
| MoWrite 紧凑主文档 | `docs/images/ui-v4-mowrite-720x480.png` | `ba6e5c894219e4c9326279c5e21a31285f87f70fbbbc4e065feb67c932f0e7ec` |

## 语义 / 边界审计

每个代表状态都用真实
`moui agent inspect --only semantics,view_tree,layout` 重新 capture。
`tools/screenshot_ui_v4/audit.py` 中：

- `edges` 是跨越根视口边缘且不在真实 `Scroll` 子树内的节点数，与
  `non_scroll_out_of_root` 等价；要求 `edges=0`。
- `scroll_descendant_out_of_root` 只统计位于真实 MoUI `Scroll` 子树内、
  允许延伸到自身 viewport 外的滚动内容；720 紧凑布局的少量该计数
  来自属性/工具面板的 ScrollView，不是根视口泄漏。
- 所有 13 份 audit 摘要均 `ok:true`、`dimensions_ok:true`、
  `edges=0`、`non_scroll_out_of_root=0`。MoUI 0.11.2 下 4 份 MoSheet
  audit 各带一条 `severity:"Info"` 的
  `runtime.frame.full_damage`；`audit.py` 仍按严格规则把 compact
  `ok` 视为失败，本轮没有放宽工具。其余 9 份 audit 的 diagnostics
  仍为 `[]`。详见
  [`ui-v4-mosheet-cell-clip.md`](ui-v4-mosheet-cell-clip.md)。

| Audit | 逻辑尺寸 | view nodes | 可聚焦 | 动作 | ScrollView | 滚动子树越界 | edges / 非滚动越界 | Diagnostics |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `audit-moslide-1440x900` | 1440×900 | 718 | 50 | 100 | 2 | 0 | 0 | `[]` |
| `audit-moslide-inspector-1440x900` | 1440×900 | 740 | 53 | 106 | 2 | 0 | 0 | `[]` |
| `audit-mosheet-1440x900` | 1440×900 | 659 | 45 | 92 | 1 | 0 | 0 | 1 Info |
| `audit-mosheet-tools-1440x900` | 1440×900 | 982 | 103 | 218 | 2 | 5 | 0 | 1 Info |
| `audit-mowrite-1440x900` | 1440×900 | 784 | 66 | 133 | 2 | 11 | 0 | `[]` |
| `audit-mowrite-tables-1440x900` | 1440×900 | 726 | 89 | 183 | 2 | 18 | 0 | `[]` |
| `audit-mowrite-page-1440x900` | 1440×900 | 615 | 61 | 135 | 2 | 11 | 0 | `[]` |
| `audit-moslide-1280x800` | 1280×800 | 718 | 50 | 100 | 2 | 0 | 0 | `[]` |
| `audit-mosheet-1280x800` | 1280×800 | 533 | 36 | 74 | 1 | 0 | 0 | 1 Info |
| `audit-mowrite-1280x800` | 1280×800 | 784 | 66 | 133 | 2 | 20 | 0 | `[]` |
| `audit-moslide-720x480` | 720×480 | 708 | 50 | 100 | 2 | 4 | 0 | `[]` |
| `audit-mosheet-720x480` | 720×480 | 501 | 34 | 70 | 1 | 0 | 0 | 1 Info |
| `audit-mowrite-720x480` | 720×480 | 710 | 61 | 123 | 2 | 22 | 0 | `[]` |

720/1280 关键结论：

- MoSlide 1280×800：`nodes=718`、`edges=0`、`non_scroll_out=0`、
  `diagnostics=[]`；标题 `MoOffice M0` 与表格 `120`/`95` 完整可见。
- MoSheet 1280×800：`nodes=533`、`edges=0`、`non_scroll_out=0`、
  仅 `runtime.frame.full_damage` Info。字色/填充/对齐在真实“更多”
  展开带内，Ribbon 不挤压网格。
- MoWrite 1280×800：`nodes=784`、`edges=0`、`non_scroll_out=0`、
  `diagnostics=[]`；页面/属性 `ScrollView` 内 `scroll_out=20`。
- MoSheet 720×480：`nodes=501`、`edges=0`、`non_scroll_out=0`、
  仅 `runtime.frame.full_damage` Info；公式栏、工作表 tab 和网格仍可用。
- MoSlide 720×480：`nodes=708`、`scroll_out=4`（属性 ScrollView 内）、
  `edges=0`、`diagnostics=[]`。
- MoWrite 720×480：`nodes=710`、`scroll_out=22`（页面/属性 ScrollView
  内）、`edges=0`、`diagnostics=[]`。
- MoSheet 数据工具 1440×900：真实 `ScrollView` 内 `scroll_out=5`，
  `edges=0`，面板没有把网格挤出根视口。

审计摘要为可机器读取的 `audit-*.json`，compact semantics 为
`inspect-*.json`；两者都由 `tools/screenshot_ui_v4/inspect.sh` 生成。

## 真实按钮绑定

没有空按钮。截图模式只通过公开 `@app.update` 设置现有状态。

### 全局标题栏 / Ribbon

| 控件 | 绑定 Msg |
| --- | --- |
| MoSlide / MoSheet / MoWrite 工作区 tab | `SwitchDocument(kind)` |
| 保存 | `Save` |
| Ribbon tab | `SelectRibbonTab(index)` |
| “更多”展开/收起 | `ToggleUiDetails` |
| hover 反馈 | `RibbonHover(id, hovered)` |

### MoSlide

| 位置 | 绑定 Msg |
| --- | --- |
| 文件 | `OpenFileRequested` / `Save` / `SaveFileAsRequested` / `LoadDemo` / `ExportPdf` |
| 编辑 | `Undo` / `Redo` / `StartTextEditSelected` |
| 字体 | `ToggleBold` / `ToggleItalic` / `ToggleUnderline` / `ChangeFontSize(±2)` |
| 颜色 | `SetTextColor(0..3)` |
| 段落 | `SetAlignment(Left/Center/Right)` |
| 插入 | `InsertShape(...)` / `InsertTable` / `InsertPicture` / `InsertChart(...)` |
| 切换动画 | `ToggleTextInspector` / `ToggleTableInspector` / `ToggleChartInspector` / `ToggleAnimationInspector` / `ToggleTransitionInspector` / `ToggleNotesInspector` |
| 演示 | `StartPresentation(true/false)` / `AddSlide` / `DuplicateSlide` / `DeleteSlide` / `BringForward` / `SendBackward` / `DuplicateShape` |
| 缩略图 / 新增 / 复制 / 删除 | `SelectSlide(index)` / `AddSlide` / `DuplicateSlide` / `DeleteSlide` |
| 更多展开带 | `InsertShape(...)` / `MoveSlideUp` / `MoveSlideDown` / `DuplicateShape` / `BringForward` / `SendBackward` |

### MoSheet

| 位置 | 绑定 Msg |
| --- | --- |
| 文件 | `OpenFileRequested` / `Save` / `SaveFileAsRequested` / `LoadSheetDemo` |
| 剪贴板 / 编辑 | `SheetCopy` / `SheetCut` / `SheetPaste` / `StartCellEdit` / `Undo` / `Redo` |
| 数字格式 picker | `SheetSetNumberFormat(format)` / `SheetNumberFormatExpanded(open)` |
| 字体 / 字号 / 粗斜体 | `SheetFormat(Bold/Italic/FontSize(...))` |
| 字色 / 填充 / 对齐 | `SheetFormat(FontColor/FillColor/HorizontalAlign(...))` |
| 插入 | `SheetInsertChart(...)` / `SheetDeleteChart` / `SheetMergeCells` / `SheetUnmergeCells` |
| 数据 | `SheetToggleCfPanel` / `SheetToggleFreezePanel` / `SheetToggleValidationPanel` / `SheetToggleCommentPanel` / `SheetToggleFindPanel` / `SheetToggleSortPanel` / `SheetToggleFilterPanel` |
| 视图 | `SheetZoomBy(...)` / `SheetAddSheet` / `StartSheetRename` / `SheetDeleteSheet` / `SelectSheet(index)` |
| 公式栏 | `FormulaDraftChanged(text)` / `CommitFormula`；name box 只显示当前选区语义 |
| 展开带 | 条件格式/冻结/验证/批注/查找/排序/筛选及字色/填充/对齐的同组真实 Msg |

### MoWrite

| 位置 | 绑定 Msg |
| --- | --- |
| 文件 | `OpenFileRequested` / `Save` / `SaveFileAsRequested` / `LoadWriteDemo` / `ExportPdf` |
| 编辑 | `Undo` / `Redo` / `StartWriteParagraphEdit` |
| 字体 | `WriteToggleBold` / `WriteToggleItalic` / `WriteToggleUnderline` / `WriteSetFontSize(...)` |
| 字色 / 对齐 | `WriteSetColor(...)` / `WriteSetAlignment(...)` |
| 段落 | `InsertWriteParagraph` / `DeleteWriteParagraph` |
| 插入 | `ToggleWriteStructurePanel` / `ToggleWriteFormatPanel` / `InsertWritePageBreak` / `DeleteWritePageBreak` / `ToggleWriteHeaderFooter` |
| 布局 | `ToggleWritePageSetup` / `ToggleWriteHeaderFooter` / `LoadWriteM3Demo` / `LoadWriteM4Demo` / `LoadWriteM5Demo` |
| 视图 | `ToggleWriteFindPanel` / `ToggleWriteStatsPanel` / `WriteZoomBy(...)` |
| 页面 / 页眉页脚 section | `SelectWritePage` / `SelectWritePageBreak` / `SelectRibbonTab` / 既有面板 Msg |
| 720 展开带 | 另存为、文字颜色、字号 16、表格结构/格式、页面设置/页眉页脚、分页、示例、查找/字数、缩放的既有真实 Msg |

## 验证

以下门禁在 v4 源码上执行：

```sh
export MOUI_SKIA_DISABLE_PREBUILD_SKIA=1
moon check --deny-warn
moon check --target wasm-gc --deny-warn
moon fmt --check
moon test -p moui-mbt/mooffice_pptx -p moui-mbt/mooffice_pdf_export \
  -p moui-mbt/mooffice_xlsx -p moui-mbt/mooffice_docx \
  -p moui-mbt/mooffice/editors/moslide -p moui-mbt/mooffice/editors/mosheet \
  -p moui-mbt/mooffice/editors/mowrite -p moui-mbt/mooffice/app \
  --target native
```

结果：`moon check --deny-warn`、`moon check --target wasm-gc --deny-warn`、
`moon fmt --check` 均 exit 0；native 测试 `Total tests: 345,
passed: 345, failed: 0`。

## 复现命令与真实 Skia 环境

截图必须使用真实 Skia，不能设置
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`（该变量会让截图程序链接 stub）。
本证据实际使用：

```sh
unset MOUI_SKIA_DISABLE_PREBUILD_SKIA
CACHE=/home/chuang/orca/workspaces/MoUI-Sun/moui-sun-registry-0.11.0/.mooncakes/wzzc-dev/moui_skia/.skia-cache
export MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package"
export MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64"
export MOUI_SKIA_SKIA_LIB=skia
export MOUI_SKIA_STUB_LIB="$CACHE/release/dev-6d73578a36/linux-Release-x64-stub/package/libmoui_skia_stub.a"
export MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0
export MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm'
export LIBRARY_PATH=/tmp/moui-libs
export MOUI_SKIA_LINK_MODE=static
```

`/tmp/moui-libs/libvulkan.so` 指向系统 `libvulkan.so.1`。mode 由
`MOOFFICE_UI_SHOT` 选择；`tools/screenshot_ui_v4/program.mbt` 复用
`tools/screenshot_ui_v2` 的真实 fixture builder，并增加
`sheet-tools-all`/`sheet-tools-data` 状态。

```sh
tools/screenshot_ui_v4/capture.sh
tools/screenshot_ui_v4/inspect.sh
tools/screenshot_ui_v4/make_montage.sh 1440x900
tools/screenshot_ui_v4/make_montage.sh 720x480
```

单次 capture 等价命令：

```sh
MOOFFICE_UI_SHOT=sheet-tools-all \
  moui agent screenshot "$PWD" --app tools/screenshot_ui_v4 \
  --out docs/images/ui-v4-mosheet-tools-1440x900.png \
  --width 1440 --height 900 --scale 2.0 --json \
  > docs/evidence/ui-v4/mosheet-tools-1440x900.json
```

## MoUI 0.10.7 限制与已知降级

- MoSheet 现有 `MoStyleEdit` 没有可调用的边框编辑 Msg/DTO/保存路径；
  按 scope guard 不新增边框能力，也不做空边框按钮。已有字体/字号/
  粗斜体/填充/字体颜色/对齐/数字格式均保留。
- 公式栏 name box 是当前选区的显示与语义标签；MoUI 0.10.7 下没有既有的
  “按地址跳转”Msg，因此未新增导航行为。
- MoSlide 状态栏右侧显示视图/缩放信息；当前没有独立可点击的 zoom Msg
  时，不伪造缩放按钮。
- MoUI 0.10.7 没有可验证的 menu/popover API；“更多”是真实的
  `ToggleUiDetails` 展开带，不是假菜单或空外观按钮。
- 截图是 2× offscreen Skia surface，不是原生窗口/fullscreen；不声称
  做过原生窗口截图或演示全屏验证。
- 证据按 coordinator 的优先范围收敛为 13 张：1440×900 的 7 个代表状态、
  1280×800 的三个工作区主界面、720×480 的三个工作区主界面；
  montage 覆盖 1440×900 与 720×480，1280×800 保留三个工作区 capture。
