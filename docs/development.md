# MoOffice 开发与验证

本文档承接 README 中不适合作为项目门面的长内容：UI v4 设计系统、环境与
运行说明、fixture 生成、测试与 CI、截图复现、往返验证和完整已知限制。
快速开始仍以根目录 [README](../README.md) 为准。

## UI v4 设计系统

v4 不增加业务能力，集中修正 v3 遗留的结构性视觉问题：删除 slide/sheet/write
视图中的额外 `*_format_bar_v2` 全宽格式条，把原有真实格式命令并入唯一 Ribbon；
标题栏改用 Office 式平面 tab；Ribbon 建立大/小命令层级；画布恢复桌面办公软件
的克制 chrome 与白色工作区。集中 tokens/helper 仍在 `app/ui_theme.mbt`：
`#F3F3F3` chrome、`#FFFFFF` work surface、`#FAFAFA` secondary surface、
`#E6E6E6` canvas desk、`#D9D9D9` border、`#201F1E`/`#605E5C` 文字层级、
`#0F6CBD` 单一 accent、`#EAF3FB` selected。间距只使用 4/8/12/16/20/24；
控件 28 DIP 高、4 DIP 圆角；标题栏 40 DIP、Ribbon tab 32 DIP + command band
76 DIP、公式栏 36 DIP、状态栏 26 DIP。

标题栏是白色三段式：左侧 MoOffice 品牌与 MoSlide/MoSheet/MoWrite 平面工作区
tab（文字 + 底部 2 DIP accent 线），中间单行文档名和轻量上下文，右侧图标 +
文本保存状态和唯一 Primary 保存动作；不使用 segmented control 或彩色胶囊。
Ribbon 每个工作区只有一条：32 DIP 平面 tab、选中 2 DIP accent 下划线；
高频打开/保存/播放/粘贴使用约 64×54 的大命令，次级动作使用 104×22 小命令
堆叠，字体/字号/颜色等使用统一细边框控件。组标题是底部 muted 小字，组间
只有 1 DIP、40 DIP 高的浅色竖线；所有命令使用 Lucide 线性图标并绑定真实
`Msg`。MoUI 0.11.3 的 `@views.lucide_icon`、picker、wrap、scroll view 和
text field 是实际使用的 primitive，没有 emoji/Unicode 图标或假 menu/popover。

- **MoSlide**：单 Ribbon `开始/插入/切换动画/演示`；`开始` 合并 B/I/U、
  字号、文字颜色和对齐。左侧 office 缩略图 rail 使用 2 DIP 选中边框和左侧
  强调线；灰色桌面上的白色 16:9 幻灯片保留自然阴影；右侧属性区改为任务窗格
  式 section。原有 handle 坐标、缩放与命中测试未改。
- **MoSheet**：只保留 Ribbon `开始/插入/数据/视图` + Excel 式公式栏 + 网格
  主体；公式栏含 80 DIP name box、`fx` 和主宽度输入框。`开始` 保留数字格式、
  字体/字号、粗斜体、字体颜色、填充和对齐；1440 宽在 Ribbon 内展开，
  1280/720 宽把字色/填充/对齐收进真实“更多”展开带。条件格式/冻结/验证/
  批注/查找排序筛选仍在右侧可滚动“数据工具”面板。表头、网格、活动单元格和
  工作表 tab 采用 Excel 式层级；新增/改名/删除/切换保持真实 Msg。
- **MoWrite**：只保留 Ribbon `开始/插入/布局/视图`；字体、字号、B/I/U、
  文字颜色、对齐、段落操作并入 `开始`。浅灰桌面、居中白色纸张/阴影与紧凑
  页码 rail；文本、表格结构、表格格式、页面设置、页眉页脚改为任务窗方式
  section。720 宽时文字颜色、另存为和字号 16 进入真实“更多”展开带。
- **状态栏**：26 DIP，左侧页码/工作表/幻灯片、选区与保存状态，右侧缩放或
  视图信息；错误/PDF 失败保留单条可读入口，完整诊断留在对应面板。

`SelectRibbonTab(Int32)`、`RibbonHover(String, Bool)` 与
`ToggleUiDetails` 只影响呈现；所有 Ribbon、属性、工作表、页面和“更多”
按钮都绑定现有真实 `Msg`，没有空按钮。v4 证据包含 13 张真实 offscreen Skia
capture（1440×900、1280×800 与 720×480）和 13 份语义/边界 audit；关键布局均
`non_scroll_out_of_root=0`、`diagnostics=[]`，无根视口外非滚动节点。完整
路径/尺寸/SHA-256/逐按钮绑定/限制见
[`evidence/ui-v4.md`](evidence/ui-v4.md)；v3 证据保留在
[`evidence/ui-v3.md`](evidence/ui-v3.md)，v2 证据保留在
[`evidence/ui-v2.md`](evidence/ui-v2.md)，v1 证据保留在
[`evidence/ui-overhaul.md`](evidence/ui-overhaul.md)。

当前 v4 主界面截图位于 `images/ui-v4-*.png`。v3 → v4 同尺寸对比见
[`images/ui-v4-before-after-1440x900.png`](images/ui-v4-before-after-1440x900.png)
与 [`images/ui-v4-before-after-720x480.png`](images/ui-v4-before-after-720x480.png)
（左列 v3、右列 v4）。真实打开/保存/另存为的接线、测试和截图见
[`evidence/file-dialogs.md`](evidence/file-dialogs.md)。

## 环境与运行

前置：MoonBit 工具链（见 `.moonbit-toolchain`）、MoUI CLI 0.11.3、原生 Skia
依赖。安装并确认 CLI：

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

macOS/Windows 使用对应包：

```sh
moon run macos_skia --target native -- fixtures/mooffice-demo.pptx
moon run windows_skia --target native -- fixtures/mooffice-demo.pptx
```

MoSlide M2 非图表 PDF 回归证据（也用于 CLI 的 `pdfinfo`/`pdftoppm`
验证；M3 含图表/表格 deck 会明确返回 `Unsupported`）：

```sh
moon run tools/pdf_export_demo --target native
pdfinfo docs/evidence/moslide-m2.pdf
pdftoppm -f 1 -l 1 -png -r 144 docs/evidence/moslide-m2.pdf docs/evidence/moslide-m2-page
```

MoWrite M2 PDF 证据导出（含一条已编辑的表格 cell）：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/mowrite_pdf_export --target native
pdfinfo docs/evidence/mowrite-m2.pdf
pdftoppm -f 3 -l 3 -png -r 144 docs/evidence/mowrite-m2.pdf docs/evidence/mowrite-m2-page
pdftotext docs/evidence/mowrite-m2.pdf -
```

MoWrite M3 fixture 与 PDF furniture 证据（先 load/save/reopen，再导出 A4
portrait 与 Letter landscape 两个 PDF）：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/docx_fixture --target native
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/mowrite_m3_pdf_export --target native
pdfinfo docs/evidence/mowrite-m3.pdf
pdfinfo docs/evidence/mowrite-m3-letter-landscape.pdf
pdftotext -layout docs/evidence/mowrite-m3.pdf -
pdfimages -list docs/evidence/mowrite-m3.pdf
pdftoppm -f 2 -l 3 -png -r 150 docs/evidence/mowrite-m3.pdf docs/evidence/mowrite-m3-page
```

MoSheet：

```sh
moon run linux_skia --target native -- fixtures/mooffice-demo.xlsx
moon run linux_skia --target native -- fixtures/mooffice-sheet-m4.xlsx
moon run linux_skia --target native -- fixtures/mooffice-sheet-m5.xlsx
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
桌面入口支持原生文件服务；打开文件也可使用 CLI 参数、内置演示与顶部工作区
切换。Web 的浏览器选择器与二进制限制见上。

当前已接入 MoUI 0.11.3 `AppEnvironment` / `FileServices`：桌面 Linux、
macOS、Windows 入口提供真实原生打开/另存为对话框，三个工作区共用同一套
打开、保存和另存为流程；“加载示例”仍是独立的内置 fixture 入口，但不再是
唯一入口。Web 后端能打开浏览器文件选择器，但 0.11.3 的 Web
`read_bytes`/`write_bytes` 二进制能力不可用，实际服务错误会显示在状态栏/
属性区，不能把 Web 视为已完成原生文件读写。没有可验证的 menu/popover，
因此低频命令使用真实 Ribbon 展开带而不是假菜单；MoSheet M5 筛选 picker
在证据中保持收起，避免 offscreen renderer scope diagnostics。截图是真实
offscreen Skia 渲染，不冒充原生窗口/fullscreen。

原生文件对话框接线、测试和截图见
[`evidence/file-dialogs.md`](evidence/file-dialogs.md)。

## Fixtures

三个 fixture 都由本地程序生成，不依赖网络下载：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/fixture --target native
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/xlsx_fixture --target native
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon run tools/docx_fixture --target native
```

`fixtures/mooffice-demo.pptx` 由 `tools/fixture/` 通过 engine demo builder
生成：五页幻灯片。前两页保留 M2 的真实 PNG（`ppt/media/image1.png`，带
6%/4% crop 与旋转）和真实 JPEG（`ppt/media/image2.jpeg`，带旋转与水平翻转）、
CJK 三 run 富文本、段落对齐/字号/颜色差异，以及矩形/线条/旋转等回归 shape；
后三页分别内嵌真实 bar chart（2 categories × 2 series）、line chart
（3 categories × 1 series）与 pie chart（4 categories），每个 chart 都有
`ppt/charts/chartN.xml`、slide relationship、`<p:graphicFrame>` 和真实
embedded workbook。bar 页带 `Fade / Medium / 5000 ms` 切换，bar 页 notes
part 有 2 段演讲者备注。
`fixtures/mooffice-demo.xlsx` 含两个 sheet、CJK 文本、数字、布尔、`=SUM(...)`
公式与带填充/粗体的 header row；生成器在 `tools/xlsx_fixture/`。
`fixtures/mooffice-sheet.xlsx` 同时覆盖 MoSheet M1 与 M2：`M1 证据` sheet
保留粗体/深蓝填充/居中中文表头、数值列、`=SUM(...)` 公式列、文本/布尔混合区、
30/24/28/34 pt 行高、18/11/13/15 字符列宽、`A10:C10` 合并标题和含空值的
2×3 复制源 `B7:D8`；`计算` sheet 有同表链式 `A3=SUM(A1:A2)`、`B1=A3*2`、
绝对引用 `C1=$A$3+10`，General/`0.00`/`0.00%`/`¥`/`$` 五类数字格式，以及
`E2EFDA` 填充+粗体 style；`汇总` sheet 有 quoted 跨表公式
`B2='计算'!A3+1`、绝对跨表 `B3='计算'!$A$3+2`、除零 `B4=1/0`、非法引用
`B5='不存在'!A1`、循环 `D4=D4+1`，以及 cached `999`/fresh `102` 的
`E2='计算'!A1+100`。同一生成器在 `tools/xlsx_fixture/`，fixture 不是
截图占位数据。
`fixtures/mooffice-sheet-m3.xlsx` 保留上述内容并增加真实 Col/Line/Pie
chart、dataBar/colorScale/iconSet/cellIs 条件格式与 freeze 1 行/1 列。
`fixtures/mooffice-sheet-m4.xlsx` 在 M3 基础上增加第 5 个 sheet
`M4 合并验证批注`：`A1:C1` 三列 CJK 合并标题、`B4:B6` 三项 inline list
（allow_blank=true）、`D4:D5` 两项 list（allow_blank=false）、`E4:E5`
Unsupported range list，以及 `A4`（`wzzc-dev`）与 `C4`（`reviewer`）两个
真实 classic comments；M3 的 chart/CF/freeze sheet 与 M0-M2 内容仍在同一
workbook。生成器在 `tools/xlsx_fixture/`，fixture 是真实检入 XLSX，测试
通过 load/save/reopen 验证，不接受 DTO-only 假数据。
`fixtures/mooffice-sheet-m5.xlsx` 在 M4 基础上增加第 6 个 sheet
`M5 查找排序筛选`：`A1:D5` 是可排序的 5×4 纯值 CJK 表，含数字/布尔/
空白、`Fixed2` 数字格式和真实表头；`F1:H6` 是查找替换区，含
`Alpha`/`alpha`/`Apple pie`/`苹果派`，以及 `H6` 的
`=UPPER(F2)` 公式（cached/display `ALPHA`）；同一 workbook 保留 M3
chart/conditional-format/freeze 与 M4 merge/validation/comment。M5
fixture 打开时活动第 6 个 sheet，生成器仍在 `tools/xlsx_fixture/`，
产物是真实检入 XLSX，不依赖截图专用数据。
`fixtures/mooffice-demo.docx` 是 MoWrite M2 fixture：含 CJK 标题、14 个直接
正文段落、一个 3×3 表格（`tbl[1]`，9 个 cell，CJK 表头 `表头一/二/三` 与
可编辑数据 cell `单元格2-1..3-3`）、一张真实 PNG 与一张真实 JPEG，以及两个
真实 OOXML `<w:br w:type="page"/>`；`pagelayout` 断言精确生成 3 页，表格/
图片落在第 3 页。一个正文段含粗体/斜体/下划线三个不同格式 run（字号
16/14/12 pt，颜色 `#1F4E79`/`#008080`/`#C55A11`），并含居中/左对齐段落与
可插入/删除的正文区域。表格 OOXML 注入 `w:tblW=9360 dxa`、深蓝/浅蓝
`w:tblBorders`、fixed layout 与 3×3120 twips 的 `w:tblGrid`。生成器在
`tools/docx_fixture/`，底层使用 engine 的 `docx2html.write_docx` demo builder；
生成时只替换页 break 标记文本节点与表格属性，保留其余 package 字节；图片
bytes 来自内置 assets，不依赖网络。
`fixtures/mooffice-mowrite-m3.docx` 是 MoWrite M3 fixture：在 M2 3×3 CJK
表格、真实 PNG/JPEG、多 run CJK 正文和两个真实
`<w:br w:type="page"/>` 的基础上，增加默认页眉 `MoOffice 机密`/页脚
`内部文档`、`w:titlePg` 首页页眉 `MoOffice 首页机密`/页脚 `首页内部文档`、
`w:evenAndOddHeaders` 偶数页页眉 `MoOffice 偶数页机密`/页脚
`偶数页内部文档`；A4 portrait，非对称 margin top/right/bottom/left =
72/54/63/81 pt，header/footer distance = 30/27 pt。fixture builder 用
`header_footer_spec` 生成真实 header/footer parts/关系，并逐页断言三种
变体文本存在；生成器在 `tools/docx_fixture/`，产物
`fixtures/mooffice-mowrite-m3.docx` 已检入。
`fixtures/mooffice-mowrite-m4.docx` 是 MoWrite M4 fixture：在 M3 单节
A4/三种 header/footer/两个显式分页符与 M2 PNG/JPEG 基础上，提供真实
4×4 CJK 表格 `tbl[1]`：表头 `表头：项目与负责人` 跨 2 列、`阶段：验收
（跨行）` 跨 2 行，保留一个既有竖合并、四边单线边框、蓝/黄底纹、
水平/垂直居中、122/108/122/108 pt 列宽与 30 pt 表头行高；其余 cell 文本
可编辑。fixture builder 通过 M4 公共命令应用列宽/行高/底纹/边框/对齐，
再 save/reopen 断言 4×4、两处 merge、grid 宽度、行高、格式、media、
六条 header/footer、两个 break、A4 portrait 与至少 3 页；生成器在
`tools/docx_fixture/`，产物已检入，不是截图占位。

## 测试与检查

本仓库在 Linux 上实际运行并通过。CI 与本机 headless 均使用
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`，不打开原生窗口：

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

当前 native 测试门禁结果为 **339 passed / 0 failed**（M5 交付时为 324；
含 MoSlide M5 演示/动画/
切换与 MoSheet M5 查找/排序/筛选覆盖）。MoWrite M4 新增覆盖包括：
4×4 fixture DTO、grid 宽度/行高/两处 merge/covered 映射、既有底纹/边框/
对齐与 M2/M3 内容共存；坏表格列数不一致时保留诊断/可渲染文档并拒绝结构
编辑；增删行列（含穿过竖合并、删除合并 origin 行、删除列收缩跨度）、
列宽/行高（pt/cm、非法值拒绝、exact Unsupported）、矩形合并 KeepOrigin/
AppendText、非矩形拒绝、拆分、covered cell 只读；底纹/四边边框/水平/垂直
对齐的 set/clear/save-reopen；注入未知 part 后所有非 document.xml ZIP part
逐字节保持、两张 media、六条 header/footer、两个显式 break、A4 页面设置
保持与二次 save/reopen 稳定；app 侧 cell/table 选择、pending CJK 编辑提交、
结构/格式命令 undo/redo 与 55 次修改后 50 步上限；native PDF 3 页 A4、
合并/底纹/列宽/行高后的表格文本与真实 PNG/JPEG 证据。MoSheet M5 新增覆盖包括：
find next/previous 的行优先顺序与 wrap、大小写/整格/选区范围/公式文本
区分、替换当前与全部、数值类型/style/数字格式/验证/批注保留、公式跳过
与合法公式替换后的重算/保存重开、排序升/降序、数字/文本/CJK/布尔/空白
稳定顺序、表头保护、style id/数字格式搬移、公式/合并/验证/批注范围拒绝且
原数据不变、单行/单列/key 越界错误、筛选唯一值与出现次数、筛选不 dirty/
不进 undo、隐藏行选择/编辑隔离、查找命中隐藏行自动清除筛选、切换 sheet
清理视图状态、筛选后排序/替换、保存重开后 M3/M4 结构保留、50 步历史上限、
app 三标签与默认 MoSlide 回归。MoSheet M4 新增覆盖包括：
merge range 读取/origin 文本/covered 命中与只读、单 cell/冲突/非空拒绝、
merge/unmerge/undo/redo/save-reopen、merge 与 chart anchor 重叠时 chart/
CF/freeze 保持、covered-cell 批注跨 merge/unmerge 保留、inline list 解析
（含 quoted 与 range 区分）、apply/readback/clear 不丢其他 range、
Unsupported 规则保留与清除拒绝、非列表值与 allow_blank 提交校验、
公式 display 值校验、comment 读取/添加/编辑/删除/损坏诊断/重开、
每个 M4 修改一个快照与 50 步历史上限。MoSheet M3 新增覆盖包括：
`Worksheet::charts()` 的 anchor/XML/EMU frame 与
`chart_kinds`/`chart_series`/`chart_title` 跨包读取、同表/跨表 `c:f` →
cell range 的 categories/values 映射、非数值/空值/超限点与 unsupported
chart/损坏 XML 的诊断保留、Col/Bar（多系列/负值）/Line（折线+点）/Pie
（扇区+category legend）DTO-only 渲染命令非空、chart frame 的滚动/冻结
裁剪；按选区插入 Col/Bar/Line/Pie、插入无数值拒绝且不写 history、插入/
删除 chart 的 undo/redo、保存/重开 categories/series/anchor 一致、删除
不影响相邻 cell；dataBar/colorScale/iconSet/cellIs 的读取/阈值/颜色/
填充/字体渲染、按选区应用/清除/undo/redo/重开、同 range 追加不覆盖
其他 range、unsupported 规则保留诊断；freeze 1×1 与 C5 4×2 的读取/
设置/取消/重开、top-left/行列数、滚动/点击/编辑坐标与状态栏；50 步历史
上限；以及 app 三编辑器切换与默认 MoSlide、MoSlide M3/MoWrite M2/M0/M1
回归。MoSlide M3 覆盖包括：
chart slide relationship → chart part 映射、bar/line/pie 的 plot kind 与
literal/cache/ref 数据提取、idx 排序、unsupported 图表保留 frame 与可读诊断、
损坏 chart part 不导致整份 deck 打开失败；bar/line/pie DTO-only 渲染产生
非空像素/多色 fill/path/扇区与裁剪命令；插入 bar chart 后立即选中、undo/redo、
保存重开后 categories/series/frame 一致；编辑标题/categories/values、增加
category/series 后只保留一个可见 chart，frame/z-order 保持，保存重开数据一致；
非法数字阻止提交/保存且不修改原数据；Fade 读取、Push/Wipe 与方向/speed/
auto-advance 设置、undo/redo、保存重开与清除；notes 2 段读取、编辑为 3 段、
undo/redo、切换 slide 前提交、保存重开逐段一致；非图表 deck native PDF 仍成功
（2 页/%PDF-），含 chart deck 返回可读 `Unsupported` 且不写 PDF。MoSheet M2
回归覆盖包括：
三 sheet fixture、同表链式/绝对/quoted 跨表公式、cached `999` 被 fresh `102`
替换、编辑依赖 cell 后链式与跨表结果立即更新、undo/redo 恢复公式与显示值、
除零/非法引用/解析错误、`D4=D4+1` 循环检测与 `cycle=true`、4096 公式重算
上限（3 公式/limit 2 只求值 2 个并显示 `#LIMIT!`；4100 公式 load 只求值
4096 个并将其余 4 个标记为 `#LIMIT!`）、保存写回 fresh cached
value 且重开后 formula/cached 一致、General/两位小数/百分比/`¥`/`$` 格式及
混合范围、只格式化数值/数值公式而不碰文本/布尔/错误、完整 style 重建保留 M1
粗体与填充、格式保存/重开与 undo/redo、工作表唯一默认名与重名/空名/非法字符/
31 字符校验、新增/重命名/删除各一快照、切换不进历史、删除后相邻 active sheet、
最后一页保护、名称/顺序/活动表保存重开、以及被公式引用的表拒绝重命名。
MoWrite M2 新增覆盖包括：3×3 表格 DTO（行列数、9 个 cell、稳定
`tbl[1]/tr[2]/tc[2]` 地址、cell 内段落/run 地址、`pagelayout` 矩形/行高/
边框/shading）、页面 3 cell 命中/选择、表格 CJK 文本渲染、cell 文本与
粗体/下划线/颜色编辑后保存重开结构/文本/邻接 cell 保持、cell 结构操作
`Unsupported`、PNG/JPEG bytes/MIME/240×135 像素/frame/relationship id/
part/renderable、保存重开后 media part 与 `document.xml.rels` 逐字节保持、
注入未知 part 后 cell 编辑仍逐字节保留未知 part、native PDF header、
3 页、`pdfinfo`/`pdfimages`/`pdftotext`/`pdftoppm` 表格与图片证据，以及
导出不改 dirty、失败不写半截文件。MoWrite M3 新增覆盖包括：
header/footer part 的 default/first/even 关系映射、`present=false` 与
有 part 但空文本的语义区分、titlePage/evenAndOdd 开关诊断、逐页
furniture 文本存在（page model 断言）、默认 header 文本编辑 + undo/redo +
save/reopen 逐段一致、空文本清空、corrupt header part 仍打开正文且编辑
`Unsupported`；显式 `<w:br w:type="page"/>` 读取/插入/删除（含同段
ordinal 与 `w:lastRenderedPageBreak` 忽略）、保存/重开后 break 数与页数
一致、删除后内容回流；A4/Letter、portrait/landscape、margin/header/footer
distance 写回与 reflow、非法值拒绝、undo/redo、保存/重开数值一致；
多 section 检测、页面设置 `Unsupported`/disabled 且原 sectPr 数保持；
M3 PDF 3 页、A4 595.3×841.9 pts、每页三种 header/footer 文本、PNG/JPEG
与表格渲染，以及 Letter landscape 792×612 pts 证据。MoWrite M1 新增覆盖包括：
DOCX load 精确 3 页且每页非空、页码/页面尺寸/文本/矩形/换行、页面切换与
PageUp/PageDown、画布段落+run 命中、多 run 逐 run 渲染（16/14/12 pt）、
中间 run 编辑+格式+对齐保存/重开后 run 数与格式保持、段落插入/删除（首段/
末段/唯一段边界）、单步 undo/redo、CJK 文本与段落顺序 round-trip，以及 50 步
历史上限。MoSheet M1 回归覆盖包括：
范围拖动/Shift 扩展/地址规范化、active cell、2×3 含空值/字符串/数值/布尔/
公式的复制剪切粘贴、同尺寸目标填满与越界裁剪、系统 TSV bridge 的往返、
bold/italic/字号/字体色/填充色/对齐及混合范围、行列尺寸拖拽/clamp/单步
undo、保存重开后的值/公式/样式子集/尺寸、合并区与未编辑样式组件保留、
50 步历史上限，以及 app 三标签切换与默认启动 MoSlide。MoSlide M2 覆盖包括：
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

## CI

GitHub Actions 在 push/PR 上安装 pinned MoonBit 工具链，设置
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`，依次运行 native `moon check --deny-warn`、
wasm-gc check、八个 headless 包的 native `moon test`（含
`moui-mbt/mooffice_pdf_export`，当前为 339 个测试）与
`moon fmt --check`。工作流沿用 M0/M1 的既有 CI 并扩展测试包；CI 不打开
原生窗口、不运行 offscreen Skia 截图。Linux runner 会安装
Wayland/X11/headless window build 依赖；真实
Skia 链接包可能因 runner 而异，因此 headless engine/renderer/app 测试是主要
门禁。工作流见 [`.github/workflows/ci.yml`](../.github/workflows/ci.yml)。

## 截图复现

以下命令保留各里程碑实际使用的 offscreen Skia 截图路径与参数。带本地绝对
路径的 Skia cache/stub 是当时生成证据的环境，复现时需按本机安装位置调整；
原始 JSON、尺寸/SHA-256/OCR/像素检查均随仓库检入 `docs/evidence/`。截图是
真实 offscreen Skia 渲染，不是原生窗口或 fullscreen 截图。

MoSlide M3：

```sh
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
MOUI_SKIA_STUB_MODE=build LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
  moui agent screenshot --project "$PWD" --app tools/screenshot_moslide_m3 \
    --out docs/images/moslide-m3.png --width 1080 --height 720 --json
```

本机用 `MOUI_SKIA_STUB_MODE=build` 与已安装 `libvulkan.so.1` 的本地链接别名，
offscreen 路径成功生成 `docs/images/moslide-m3.png`（2160×1440，
`renderer=skia`，`diagnostics=[]`）。原始 JSON 见
[`evidence/moslide-m3-screenshot-skia.json`](evidence/moslide-m3-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`evidence/moslide-m3-screenshot-checks.txt`](evidence/moslide-m3-screenshot-checks.txt)。
截图通过公开 `Msg`/`update` 选中第 3 页真实 bar chart，打开切换与备注区；
像素检查确认两 series 颜色 `#2978D6` 与 `#ED6E2E`、chart 内部饱和像素以
及选中 frame 的 8 个 handle。产物 SHA-256 为
`a8a8120a2739b3ba5a56fafa07ef4ced1db57c36572cde524d3b0e8c94b8ff09`。

MoSlide M2：

```sh
moui agent screenshot --project . --app tools/screenshot_moslide_m2 \
  --out docs/images/moslide-m2.png --json
```

本机用已缓存的 Skia release/stub 与 `libvulkan.so.1` 本地链接别名成功生成
`docs/images/moslide-m2.png`（2160×1440，`renderer=skia`，`diagnostics=[]`）。
原始 JSON 见
[`evidence/moslide-m2-screenshot-skia.json`](evidence/moslide-m2-screenshot-skia.json)，
检查记录见
[`evidence/moslide-m2-screenshot-checks.txt`](evidence/moslide-m2-screenshot-checks.txt)。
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
[`evidence/screenshot.md`](evidence/screenshot.md)、
[`evidence/mowrite-m0-screenshot-skia.txt`](evidence/mowrite-m0-screenshot-skia.txt)
与
[`evidence/mowrite-m0-screenshot-checks.txt`](evidence/mowrite-m0-screenshot-checks.txt)。
OCR 确认截图中出现 `MoWrite`、编辑后的 CJK 段落、选中地址 `p[3]` /
`run p[3]/r[1]`、`第 1/3 页`、`未保存`、`撤销1/重做0` 与 `缩放100%`；
产物 SHA-256 为
`26419f0b486a024c805fdf48f909a055530b7ac02fd4eb52b463fee20afeacaa`。

MoWrite M1：

```sh
moui agent screenshot --project . --app tools/screenshot_mowrite_m1 \
  --out docs/images/mowrite-m1.png --json
```

本机复用已验证的 Skia release/stub、同工具链 Skia stub 与本地 `libvulkan.so`
链接别名，offscreen 路径成功生成 `docs/images/mowrite-m1.png`（2160×1440，
`renderer=skia`，`diagnostics=[]`）。原始 JSON 见
[`evidence/mowrite-m1-screenshot-skia.json`](evidence/mowrite-m1-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`evidence/mowrite-m1-screenshot-checks.txt`](evidence/mowrite-m1-screenshot-checks.txt)，
交付证据见 [`evidence/mowrite-m1.json`](evidence/mowrite-m1.json)。
截图 app 通过公开 `Msg`/`update` 加载 `fixtures/mooffice-demo.docx`，选中
`p[9]` 的第二个 run，编辑为 `多 run 已编辑 · CJK 截图`，再应用粗体、下划线、
18pt、`#C55A11` 和居中。OCR 确认 `第 2/3 页`、`未保存`、`撤销6/重做0`、
`缩放100%`、`段落 p[9] · run p[9]/r[2]`、三 run 混合 CJK 文本与格式工具栏。
产物 SHA-256 为
`6b7109b3c618e295539831be8e840c6c6762e06da64ce171a75705cf5f5987a4`。

MoWrite M2：

```sh
ROOT="$PWD"
CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$CACHE/stub-build/linux-skia-392403-10-299/libmoui_skia_stub.a" \
MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0 \
MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm' \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_mowrite_m2 \
  --out "$ROOT/docs/images/mowrite-m2.png" --width 1080 --height 720 \
  --scale 2.0 --json
```

本机复用已验证的 Skia release/stub 与本地 `libvulkan.so` 链接别名，offscreen
路径成功生成 `docs/images/mowrite-m2.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`），重复运行 SHA-256 相同。原始 JSON 见
[`evidence/mowrite-m2-screenshot-skia.json`](evidence/mowrite-m2-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`evidence/mowrite-m2-screenshot-checks.txt`](evidence/mowrite-m2-screenshot-checks.txt)，
交付证据见 [`evidence/mowrite-m2.json`](evidence/mowrite-m2.json)。
截图 app 加载 `fixtures/mooffice-demo.docx`，切到第 3 页，点击数据 cell
`tbl[1]/tr[2]/tc[2]`，编辑首个 run 并应用粗体，再触发 `ExportPdf`。
产物 SHA-256 为
`f648e636cca90f426bf5b0bee174f02b8c7eac8faf80c7a96f0af3e5befe52cd`。

MoWrite M3：

```sh
ROOT="$PWD"
CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package" \
MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$CACHE/stub-build/linux-skia-392403-10-299/libmoui_skia_stub.a" \
MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0 \
MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm' \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_mowrite_m3 \
  --out "$ROOT/docs/images/mowrite-m3.png" --width 1080 --height 720 \
  --scale 2.0 --json
```

本机复用已验证的 Skia release/stub 与本地 `libvulkan.so` 链接别名，offscreen
路径成功生成 `docs/images/mowrite-m3.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`），重复运行 SHA-256 相同。原始 JSON 见
[`evidence/mowrite-m3-screenshot-skia.json`](evidence/mowrite-m3-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`evidence/mowrite-m3-screenshot-checks.txt`](evidence/mowrite-m3-screenshot-checks.txt)。
截图 app 加载 `fixtures/mooffice-mowrite-m3.docx`，选中第 2 页并展开页面设置
面板；OCR 确认 `第 2/3 页`、页眉 `MoOffice 偶数页机密`、页脚
`偶数页内部文档`、`页眉 3/3 页脚 3/3`、`A4 · 纵向`、`显式分页符 2`、
`595x841 pt`、页眉距离 `30 pt` 与边距字段 72/54/63/81；像素检查确认
页眉/页脚墨迹带与正文分离。产物 SHA-256 为
`bfc8e54cab03671d146cc01f4691c5bf8d33df95b144165b637a4d333fd2e55c`。

MoWrite M4：

```sh
ROOT="$PWD"
CACHE="/home/chuang/orca/workspaces/MoUI/moui-font-features/moui_skia/.skia-cache/release/dev-6d73578a36/linux-Release-x64-static/package"
STUB="/home/chuang/orca/workspaces/MoUI/complete-hot-reload-phase2b/moui_skia/.skia-cache/stub-build/linux-skia-392403-10-283/libmoui_skia_stub.a"
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
MOUI_SKIA_SKIA_INCLUDE="$CACHE" \
MOUI_SKIA_SKIA_LIB_DIR="$CACHE/out/Release-linux-x64" \
MOUI_SKIA_STUB_LIB="$STUB" \
MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0 \
MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm' \
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
moui agent screenshot --project "$ROOT" --app tools/screenshot_mowrite_m4 \
  --out "$ROOT/docs/images/mowrite-m4.png" --width 1728 --height 1152 \
  --scale 1.25 --json
```

本机复用已验证的 Skia release/stub 与本地 `libvulkan.so` 链接别名，offscreen
路径成功生成 `docs/images/mowrite-m4.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`），重复运行 SHA-256 相同。原始 JSON 见
[`evidence/mowrite-m4-screenshot-skia.json`](evidence/mowrite-m4-screenshot-skia.json)，
尺寸/哈希/OCR/像素/PDF 检查见
[`evidence/mowrite-m4-screenshot-checks.txt`](evidence/mowrite-m4-screenshot-checks.txt)，
汇总证据见 [`evidence/mowrite-m4.json`](evidence/mowrite-m4.json)。
产物 SHA-256 为
`ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`。

MoWrite M5 的四张截图状态由
`tools/screenshot_mowrite_m5/` 通过公开 `Msg`/`update` 构造；原始 JSON、
尺寸/SHA-256/OCR/语义检查见
[`evidence/mowrite-m5-screenshot-skia.json`](evidence/mowrite-m5-screenshot-skia.json)、
[`evidence/mowrite-m5-screenshot-checks.txt`](evidence/mowrite-m5-screenshot-checks.txt)
与 [`evidence/mowrite-m5.json`](evidence/mowrite-m5.json)。截图分别是查找命中、
替换计数、完整统计与 720×480 紧凑布局，均记录 capture `diagnostics=[]`；
另有一条 inspect-only Skia text-layout warning 在检查文件中如实保留。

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
[`evidence/screenshot.md`](evidence/screenshot.md) 与
[`evidence/mosheet-m0-screenshot-skia.txt`](evidence/mosheet-m0-screenshot-skia.txt)。
产物 SHA-256 为
`84d0bf6df4891e32fcdf1121dae47f41a1cf69ef3aa22abc01e3edf8eca85b2d`。

MoSheet M1：

```sh
moui agent screenshot --project . --app tools/screenshot_sheet_m1 \
  --out docs/images/mosheet-m1.png --json
```

本机同样复用已校验的 Skia release/stub 与本地 `libvulkan.so` 链接别名，offscreen
路径成功生成 `docs/images/mosheet-m1.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`）。原始 JSON 见
[`evidence/mosheet-m1-screenshot-skia.json`](evidence/mosheet-m1-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`evidence/mosheet-m1-screenshot-checks.txt`](evidence/mosheet-m1-screenshot-checks.txt)，
交付证据见 [`evidence/mosheet-m1.json`](evidence/mosheet-m1.json)。
产物 SHA-256 为
`38d7d56041d1907915f2f697d0147165a804c557044df69633e3e516e55dbcfb`。

MoSheet M2：

```sh
moui agent screenshot --project . --app tools/screenshot_sheet_m2 \
  --out docs/images/mosheet-m2.png --json
```

本机复用已校验的 Skia release/stub、同工具链 stub 与本地 `libvulkan.so` 链接
别名，offscreen 路径成功生成 `docs/images/mosheet-m2.png`（2160×1440，
`renderer=skia`，`diagnostics=[]`），重复运行 SHA-256 相同。原始 JSON 见
[`evidence/mosheet-m2-screenshot-skia.json`](evidence/mosheet-m2-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`evidence/mosheet-m2-screenshot-checks.txt`](evidence/mosheet-m2-screenshot-checks.txt)，
交付证据见 [`evidence/mosheet-m2.json`](evidence/mosheet-m2.json)。
产物 SHA-256 为
`3c8c9ef714b913e402cfa8a0a02cc8bbfce7bc93ad469334846d561b9e9ae27d`。

MoSheet M3：

```sh
ROOT="$PWD"
CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
export MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package"
export MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64"
export MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0
export MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm'
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
LIBRARY_PATH=/tmp/mooffice-vulkan-dev \
  moui agent screenshot --project "$ROOT" --app tools/screenshot_sheet_m3 \
    --out docs/images/mosheet-m3.png --width 1080 --height 720 --scale 2.0 --json
```

本机复用已校验的 Skia release/stub、同工具链 stub 与本地 `libvulkan.so` 链接
别名，offscreen 路径成功生成 `docs/images/mosheet-m3.png`（2160×1440，
`renderer=skia`，`diagnostics=[]`），重复运行 SHA-256 相同。原始 JSON 见
[`evidence/mosheet-m3-screenshot-skia.json`](evidence/mosheet-m3-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`evidence/mosheet-m3-screenshot-checks.txt`](evidence/mosheet-m3-screenshot-checks.txt)。
产物 SHA-256 为
`5f6cee1217b9f20a2a62c5e2127f9e5206b088fae1f39ef7103be19ab777ffef`。

MoSheet M4：

```sh
ROOT="$PWD"
CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
export MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package"
export MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64"
export MOUI_SKIA_STUB_LIB="$CACHE/stub-build/linux-skia-392403-10-297/libmoui_skia_stub.a"
export MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0
export MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm'
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
export LIBRARY_PATH=/tmp/mooffice-vulkan-dev
moui agent screenshot --project "$ROOT" --app tools/screenshot_sheet_m4 \
  --out "$ROOT/docs/images/mosheet-m4.png" \
  --width 1440 --height 960 --scale 1.5 --json
```

本机复用已校验的 Skia release/stub 与本地 `libvulkan.so` 链接别名，offscreen
路径成功生成 `docs/images/mosheet-m4.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`），重复运行 SHA-256 相同。原始 JSON 见
[`evidence/mosheet-m4-screenshot-skia.json`](evidence/mosheet-m4-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`evidence/mosheet-m4-screenshot-checks.txt`](evidence/mosheet-m4-screenshot-checks.txt)。
产物 SHA-256 为
`468df26beb3d307715786f68d5b433755b29fc12d3051c3f676adf0741612ea7`。

MoSheet M5：

```sh
ROOT="$PWD"
CACHE="$ROOT/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
M4CACHE="/home/chuang/orca/workspaces/mooffice/mooffice-sheet-m4/.mooncakes/wzzc-dev/moui_skia/.skia-cache"
export MOUI_SKIA_SKIA_INCLUDE="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package"
export MOUI_SKIA_SKIA_LIB_DIR="$CACHE/release/dev-6d73578a36/linux-Release-x64-static/package/out/Release-linux-x64"
export MOUI_SKIA_STUB_LIB="$M4CACHE/stub-build/linux-skia-392403-10-297/libmoui_skia_stub.a"
export MOUI_SKIA_EXTRA_CC_FLAGS=-D_GLIBCXX_USE_CXX11_ABI=0
export MOUI_SKIA_EXTRA_LINK_FLAGS='-lfontconfig -lfreetype -lharfbuzz -lpthread -ldl -lm'
mkdir -p /tmp/mooffice-vulkan-dev
ln -sfn /usr/lib/x86_64-linux-gnu/libvulkan.so.1 /tmp/mooffice-vulkan-dev/libvulkan.so
export LIBRARY_PATH=/tmp/mooffice-vulkan-dev
unset MOUI_SKIA_DISABLE_PREBUILD_SKIA
moui agent screenshot --project "$ROOT" --app tools/screenshot_mosheet_m5 \
  --out "$ROOT/docs/images/mosheet-m5.png" \
  --width 1440 --height 960 --scale 1.5 --json
```

本机复用已校验的 Skia release/stub 与本地 `libvulkan.so` 链接别名，offscreen
路径成功生成 `docs/images/mosheet-m5.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`），重复运行 SHA-256 相同。原始 JSON 见
[`evidence/mosheet-m5-screenshot-skia.json`](evidence/mosheet-m5-screenshot-skia.json)，
尺寸/SHA-256/像素/OCR/命令检查见
[`evidence/mosheet-m5-screenshot-checks.txt`](evidence/mosheet-m5-screenshot-checks.txt)，
交付证据见 [`evidence/mosheet-m5.json`](evidence/mosheet-m5.json)。
产物 SHA-256 为
`2172b4b2840531668122496ac4595780ff0da42e865a04c540f2554c15305f14`。

UI v2/v3/v4 的批量截图状态位于 `tools/screenshot_ui_v2/`、
`tools/screenshot_ui_v3/` 与 `tools/screenshot_ui_v4/`；证据与逐状态尺寸/
audit 见对应 `docs/evidence/ui-v*.md`。

## 往返验证

- MoWrite M4 fixture/app 测试加载
  [`../fixtures/mooffice-mowrite-m4.docx`](../fixtures/mooffice-mowrite-m4.docx)，断言
  `tbl[1]` 为真实 4×4 CJK 表格、4 个 grid 宽度、两处 merge、header 行、
  蓝/黄底纹、四边边框、水平/垂直对齐与 covered cell 回指 origin；`(0,0)`
  header origin 跨 2 列、`(2,2)` origin 跨 2 行，`(3,2)` covered 选择解析到
  `(2,2)`。测试同时断言 M2 PNG/JPEG、M3 六条 header/footer、两个显式
  分页符、A4 portrait、至少 3 页与结构/格式面板打开。
- MoWrite M4 engine 测试依次插入列/行、设置列宽 108 pt、行高 40 pt AtLeast、
  合并 `(1,0)..(2,1)` AppendText、设置底纹/四边边框/水平垂直居中，保存并重新
  `MoDoc::load` 后断言 4×4、grid 跨度一致、merge span `2×2`、origin 文本
  含 `单元格2-2`、shading/borders/alignment/宽度/高度逐项一致，二次
  save/reopen 仍稳定。
- MoWrite M4 保留测试在编辑前注入未知 `customXml/mowrite-m4-unknown.bin`
  part；执行结构/格式修改后保存/重开，断言除 `word/document.xml` 外所有
  ZIP part 逐字节不变、未知 part 内容保留、两张 media、六条 header/footer、
  两个 break、A4 portrait 与页数仍正确，证明 splice 不重建整份文档。
- MoWrite M4 合并测试覆盖 `KeepOrigin` 与 `AppendText`：AppendText 后 origin
  保留 `单元格3-1/单元格3-2` 全部非空段落；非矩形选择、单 cell、无 origin
  的 vMerge、covered cell 文本写入均被拒绝且不修改文档；split 后 origin
  文本留在左上、其余 cell 为空、merge 标记清除。
- MoWrite M4 历史/app 测试断言增删行列、列宽/行高、合并/拆分、底纹/边框/
  对齐各只 push 一个快照；55 次底纹修改后历史上限为 50；切换 cell、切换
  页面与保存前都会提交 pending CJK run 编辑；`exact` 行高返回
  `Unsupported` 且不写 history。
- MoWrite M4 PDF 测试由
  [`../tools/mowrite_m4_pdf_export/`](../tools/mowrite_m4_pdf_export/) 对 fixture
  执行 append merge、绿色底纹、128 pt 列宽与 48 pt AtLeast 行高，两次
  save/reopen 后导出 [`evidence/mowrite-m4.pdf`](evidence/mowrite-m4.pdf)：
  3 页 A4、219579 bytes；`pdftotext` 含合并后的 `项目 A`/`负责人：张伟`；
  `pdfimages` 列出真实 240×135 PNG/JPEG；`pdftoppm` 第 3 页像素检查确认
  `#E2EFDA`、`#FFF1B5`、`#DBEEF8` 与 `#1F4E79` 的真实表格/底纹墨迹。
- MoSheet M4 fixture 测试加载
  [`../fixtures/mooffice-sheet-m4.xlsx`](../fixtures/mooffice-sheet-m4.xlsx)，断言
  5 个 sheet、`A1:C1` merge 与 CJK origin 文本、`B4:B6`/`D4:D5` 两条
  inline list、`E4:E5` Unsupported 规则、`A4`/`C4` 两条 comment，以及 M3
  sheet 的 3 chart/4 CF/1×1 freeze 仍在。unmerge 后在 `A11:C11` 合并
  `合并标题 CJK`，在 `E7:E8` 应用 `甲/乙/丙` list，再在 `E7` 添加带换行
  comment；保存并 `MoWorkbook::load` 重开后，merge range/origin 文本、
  items/allow_blank、comment author/text 与批注总数逐项一致。
- MoSheet M4 merge 测试断言单 cell、已有 merge 冲突（含 `A1:C1` 地址提示）、
  非空 covered cell（提示先清空）与部分 unmerge 均被拒绝且不写 history；
  空矩形 merge/unmerge、隐藏非空 cell 拒绝、undo/redo 与保存重开后 origin
  文本和 merge 数一致。merge 在 M3 sheet 上与 chart anchor 重叠时，chart
  数量/anchor、4 条 CF 与 1 行+1 列 freeze 保存重开后均不变；merge 覆盖
  仅含 comment 的 covered cell 时，comment 在 unmerge 与重开后仍保留。
- MoSheet M4 validation 测试断言 quoted inline list 与 range/命名公式区分、
  `apply_list_validation` 读回同 items/allow_blank（上游读回
  `show_drop_down=false`）、清除 `D4` 后 `D5` 与 `B4:B6`/Unsupported 规则
  仍在、选择 Unsupported 时清除被拒绝；app 测试覆盖重复/空 list 拒绝、
  apply/clear 各一快照、非列表值拒绝且保持编辑草稿与原 cell、allow_blank
  接受/拒绝空值，以及 `="进行中"` 按 display 值通过 list 校验。
- MoSheet M4 comment 测试断言损坏地址保留 raw cell_ref 与 diagnostic、
  空文本/重复添加拒绝、covered cell 添加定位到 merge origin、编辑保留
  author/text 与 size、删除只影响目标 cell、保存重开后 author/text 一致；
  每个添加/更新/删除各一个 undo 快照，55 次 M4 修改后历史上限仍为 50。
- MoSlide M3 adapter 测试逐张解析 checked-in demo 的第 3/4/5 页，断言 chart
  `GraphicFrameContent.ChartContent(rid)` 经 slide relationships 找到真实
  `ppt/charts/chartN.xml`；bar/line/pie plot kind、categories、series label 与
  values 都来自 inline literal/cache（测试另有 `strRef`/`numRef` cache
  用例），且 idx 排序后 categories/values 对齐。unsupported 图表与损坏 chart
  part 保留 frame、part 名与可读 diagnostic，不丢 shape。
- 插入图表测试使用工具栏等价消息插入 bar chart，断言新 shape 为 Chart 且立即
  选中、DTO 数据与 embedded workbook 一致；undo 后 chart 消失、redo 后恢复；
  保存并重新 `PptxDocument::load`，断言 categories、series label/values 与
  frame 全部一致。
- 数据编辑测试把标题改为 `M3 编辑图表`，增加 category 与 series，修改
  categories/values 后提交；断言 slide 上只有一个可见 chart、frame/z-order
  保持、保存重开后 categories/series label/values/frame 一致。非法数字输入
  被拒绝且不提交，取消恢复原 categories。重建 chart 的样式重置在 UI 与本文
  明确记录。
- 切换测试读取 demo bar 页的 `Fade / Medium / 5000 ms / on-click=false`；设置
  `Push / Left / Fast / 3s` 与 click，undo/redo 后保存重开仍可读；再清除为
  `NoTransition` 并保存重开。未知 typed 切换只显示“未识别切换”，不主动
  重写原始 XML。
- 备注测试读取 bar 页 notes part 的 2 段纯文本，编辑为 3 段并提交；undo/redo、
  切换 slide 前提交 pending 文本、保存重开后逐段一致；首次写 notes 时
  notes master/notesSlide/关系由 `set_notes_mut` 创建。
- adapter/app 测试加载 checked-in demo，断言 slide 1 的 PNG 与 slide 2 的 JPEG
  DTO 都带真实 media bytes、`image/png`/`image/jpeg` MIME、像素尺寸、crop、
  rotation/flip；保存后重新 `PptxDocument::load`，断言 bytes、关系和 crop 不变。
- 插入内置 PNG 后断言新 shape 为 Image 且立即选中；undo 恢复原 shape 列表、
  redo 找回图片，保存/重开仍保留新 media part 与原 PNG，不破坏已有媒体。
- 富文本测试选中段落 p1/r2 的中间 run，只改该 run 文本并改为粗体/青绿色/24pt；
  保存后重新 load，断言 run 数仍为 3、相邻 run 文本与格式未变，目标 run 的
  文本、字号、粗体、斜体、颜色都保留。Enter 测试断言新增段落而不是压平已有 run。
- native PDF 导出测试由 app 的 `save_bytes()`（当前内存状态）生成
  [`evidence/moslide-m2.pdf`](evidence/moslide-m2.pdf)：`pdfinfo`
  显示 2 页、720×540 pts、148400 bytes，文件头为 `%PDF-1.7`；`pdftoppm`
  生成 1200×900 第一页 PNG，文本抽取可见 CJK，像素检查确认图片区域不是纯色
  占位。证据见
  [`evidence/moslide-m2-pdfinfo.txt`](evidence/moslide-m2-pdfinfo.txt)、
  [`evidence/moslide-m2-pdftoppm.txt`](evidence/moslide-m2-pdftoppm.txt)、
  [`evidence/moslide-m2-pdftext.txt`](evidence/moslide-m2-pdftext.txt)
  与 [`evidence/moslide-m2-page-1.png`](evidence/moslide-m2-page-1.png)。
- DOCX adapter 测试加载 demo，把 `p[2]/r[1]` 的 CJK 正文替换为
  `CJK 段落替换 · 保存后必须保留`，经 `splice_docx` 保存后重新
  `MoDoc::load`，断言 CJK 文本、`p[2]/r[1]` 地址与至少两页布局都仍在。
- app 测试把首页正文改为 `华南办公室季度纪要：CJK 已编辑 · MoWrite M0`，保存到
  回调 `mowrite-demo-edited.docx`，再用 `MoDoc::load` 重新打开并断言 CJK 文本
  保留；CLI-shaped bytes 测试断言保存路径仍是 `fixtures/mooffice-demo.docx`。
- MoWrite M1 adapter/app 测试加载 checked-in demo，断言精确 3 页、每页页码递增、
  页面尺寸非零、每页至少一个真实文本项且文本项能回映 `paragraph_index` /
  `run_index`；两个真实 page break 不被当作占位分页。
- 混合 run 测试选中 `p[9]` 的中间 run，编辑为 `多 run 已编辑 · CJK`，再应用
  bold/underline/20pt/`#C55A11` 与居中；保存后重新 load，断言仍为 3 页、run
  数仍为 3、目标 run 的文本/字号/粗体/斜体/下划线/颜色与段落对齐保持，首尾
  run 文本和格式未被改写。
- 插入/删除测试断言新段落有可编辑 run 且继承当前段首个 run 的
  bold/italic/underline；删除后选择下一段、末段删除选择上一段、唯一段删除
  明确拒绝；插入/删除/对齐各只 push 一个 undo 快照，保存重开后段落顺序、
  CJK 文本、页数和右对齐保持。
- 页面导航测试在编辑 pending run 时直接切到另一页，断言 draft 先提交、dirty
  与历史更新、选中段落和 run 文本仍保留；PageUp/PageDown、页码越界 clamp 与
  app 三标签切换均覆盖。
- MoWrite M2 adapter/app 测试加载 checked-in demo，断言 `table_count=1`、3×3、
  9 个 cell、`tbl[1]/tr[2]/tc[2]` 地址、`page_index=3`、`pagelayout` 矩形/
  行高/边框非零、cell 内 `.../p[1]/r[1]` 可寻址；替换 cell 文本并应用粗体/
  下划线/颜色后保存重开，断言文本、格式、表格结构、其他 cell 文本与 3 页保持。
  页面模型断言 `MoDocPageItem::Table` 与 `Text` 共存，`hit_test_cell` 命中真实
  cell 矩形；`insert_paragraph_after`/`delete_paragraph` 对 cell 地址明确
  `Unsupported`。
- MoWrite M2 图片测试断言 PNG/JPEG 各一张、bytes 非空、MIME、240×135 像素、
  非零 frame、`rId` relationship 与 `word/media/*` part、`renderable=true`；
  编辑 cell 后保存，断言 `word/media/*` 每个 part 逐字节不变，重开后图片仍可
  渲染且页数不变。
- native PDF 测试由当前内存 DOCX（含一条 cell 编辑）经
  `export_pdf` 生成 [`evidence/mowrite-m2.pdf`](evidence/mowrite-m2.pdf)：
  `pdfinfo` 显示 3 页、215421 bytes，文件头 `%PDF-1.7`；`pdftotext` 可见 CJK
  表头、`表头一/二/三`、`单元格2-2 已编辑 · M2 Skia` 等表格文本；
  `pdftoppm` 生成第 3 页 1224×1584 PNG，像素检查确认图片区域非纯色占位。
  证据见
  [`evidence/mowrite-m2-pdfinfo.txt`](evidence/mowrite-m2-pdfinfo.txt)、
  [`evidence/mowrite-m2-pdftoppm.txt`](evidence/mowrite-m2-pdftoppm.txt)、
  [`evidence/mowrite-m2-pdftext.txt`](evidence/mowrite-m2-pdftext.txt)
  与 [`evidence/mowrite-m2-page-3.png`](evidence/mowrite-m2-page-3.png)。
- MoWrite M3 fixture 测试断言默认/首页/偶数页 header/footer 六条 DTO：
  default `MoOffice 机密`/`内部文档`、first `MoOffice 首页机密`/
  `首页内部文档`、even `MoOffice 偶数页机密`/`偶数页内部文档`，`present`
  与 `titlePage`/`evenAndOdd` 开关一致；fixture builder 逐页断言三种变体
  文本进入 page model，缺页会报具体页。默认 header 编辑为
  `MoOffice 机密 · M3 已编辑` 后 undo 恢复、redo 再应用，保存/重开后逐段
  一致且 first/even 文本与段数未变；空文本提交清空 story。
- M3 分页符测试读取 fixture 的 2 个显式 break（段落 anchor + ordinal），
  插入第 3 个 break 后页数不回退、undo/redo 与保存/重开后 break 数一致；
  选中并删除 break 后内容回流、页数下降；`w:lastRenderedPageBreak` 不进入
  DTO，自动分页不产生可删除 break。
- M3 页面设置测试把 A4 portrait 改为 Letter landscape：
  `page_width_pt/page_height_pt` 变为 792/612，margin 与 header/footer
  distance 写回后读回一致；非法 pt 输入被拒绝且不写 history；undo/redo、
  保存/重开数值逐项一致。多 section 文档 `multi_section=true`、
  `editable=false`，`set_page_setup` 返回 `Unsupported`，保存后
  `document.xml` 仍有两个 `w:sectPr`，没有只改第一节。
- M3 PDF 证据工具 `tools/mowrite_m3_pdf_export/` 从检查入 fixture
  load/save/reopen 后导出
  [`evidence/mowrite-m3.pdf`](evidence/mowrite-m3.pdf)：`pdfinfo`
  为 3 页、A4 595.3×841.9 pts、214793 bytes；`pdftotext` 第 1/2/3 页分别
  包含 first/even/default header+footer；`pdfimages` 第 3 页有 PNG+JPEG，
  `pdftoppm` 第 2/3 页像素检查确认 furniture/表格/图片。另一个
  [`evidence/mowrite-m3-letter-landscape.pdf`](evidence/mowrite-m3-letter-landscape.pdf)
  经 `set_page_setup(Letter, Landscape)` 导出，`pdfinfo` 为 792×612 pts
  且 per-page furniture 文本仍在。证据汇总见
  [`evidence/mowrite-m3-screenshot-checks.txt`](evidence/mowrite-m3-screenshot-checks.txt)。
- splice 未知 part 测试向 DOCX archive 注入 `customXml/mowrite-m1-unknown.bin`，
  编辑 run 后保存并重新读取，断言该 part 的内容逐字节不变；未修改的
  `word/styles.xml` / rels 也保持可读。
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
- MoSheet M1 adapter 测试把 `B13:D14` 写成 2×3 typed 矩阵（字符串、数值、布尔、
  公式、空值），保存重开后断言每个位置的值/类型/公式保持，未触碰的 `A11`
  注释与 `A10:C10` 合并区仍在。
- 样式测试从 fixture 的原始 style id 重建样式，只改 `bold`、填充与居中；保存
  重开后断言合计行原有边框和 `builtin:2` 数字格式没有被清空，表头字体族与
  垂直对齐也保持不变。
- 尺寸测试把第 2 行改为 36.5 pt、第 2 列改为 24.5 字符，保存重开后精确恢复；
  未设置的行仍使用 workbook 的 15 pt 默认值。app 级 paste + 格式 + 行高/列宽
  保存重开后断言 `B13:D14` 的值、公式、样式和尺寸同时保持。
- app 测试用真实 cut 清空源范围，确认带样式空白 cell 仍保留格式；后续粘贴在
  同一 50 步历史内可见，且不会悄悄清掉目标 cell 的已有样式。
- undo/redo 测试先在非标题 CJK cell 上修改，再撤销回 `CJK 测试`、重做回
  `CJK 已编辑`；保存始终序列化当前回退/重做后的文档状态。
- MoSheet M2 fixture 测试断言三个 sheet 与使用范围，`计算!A3=SUM(A1:A2)`、
  `B1=A3*2`、`C1=$A$3+10`、`汇总!B2='计算'!A3+1` 与
  `C2='计算'!$A$3+2` 分别显示 5/10/15/6/7；`汇总!E2` 的 cached `999`
  被 fresh `102` 替换，`cached_display` 仍保留 999 仅作诊断。
- 编辑 `计算!A1` 2→7 后 A3/B1/跨表 B2 变为 10/20/11；undo 恢复 2/5/10/6，
  redo 恢复 7/10/20/11；保存写回 fresh cached value，重开后 formula 文本
  `'计算'!A3+1` 与 cached `11` 同时保留。循环 `D4=D4+1` 显示 `#CYCLE!`，
  除零/非法引用显示可读错误；3 公式/limit 2 的公开重算测试断言 2 个求值、
  1 个 `#LIMIT!`。
- 数字格式测试断言 `0.00`→`1234.50`、`0.00%`→`12.34%`、
  `¥`/`$`→带千分位货币、文本/布尔/错误不被格式化；D1:E2 混合范围显示
  “混合”，应用后统一。格式修改通过原 style id 重建完整 upstream style，
  M1 粗体与 `E2EFDA` 填充保存/重开后仍在，undo/redo 恢复混合/统一状态。
- 工作表生命周期测试断言新增 `Sheet4`、重命名 `归档`、重名/空名/`a/b`/
  32 字符拒绝、切换不进历史、删除后 active 切到相邻表、最后一页删除拒绝；
  保存重开后名称/顺序/活动表保持。引用 `计算` 的跨表公式存在时重命名被拒绝，
  公式仍显示 6，不静默改写成 `#REF!`。
- MoSlide 回归测试在 MoSheet 会话后切回幻灯片，选择并编辑 shape，断言选择、
  文本命令与 dirty 状态仍正常。

保存走 `mbtexcel` workbook 模型；只有上游能保留的 OOXML 部分会被保留，不声明
full-fidelity XLSX 编辑。

## 已知限制

MoOffice 是开发预览。以下是按能力归并的完整限制；README 只列会影响首次
评估的 12 条，详细诊断与不可用边界仍以 UI 和证据文件为准。

### MoSlide

- 只支持 bar/line/pie。chartEx、SmartArt、3D/散点/气泡/股票图及其他 plot
  类型保留为 `Unsupported` shape 与原始 chart part，UI 显示可读占位与诊断，
  不崩溃、不丢 frame，但不渲染假数据。
- 图表数据编辑采用“同 frame 重建 chart shape”而不是原地 replace chart part；
  因此 **图表样式会被重置**，PowerPoint 自定义样式/主题颜色不保留。重建后
  只保留一个可见 chart，数据、frame 与 z-order 有测试断言。
- 不承诺 chart 富格式编辑（坐标轴样式、数据标签、主题、3D 效果等）。图表标题
  只能编辑纯文本；unsupported 图表不可编辑数据。M3 不播放动画；M4/M5 的
  typed 入场/切换是后续能力，不改变这里对 chart 格式的限制。
- 演讲者备注只支持纯文本段落；不承诺 notes 富文本、项目符号、图片或 notes
  master 版式编辑。读取按 slide relationships 映射到当前 slide。
- PDF 导出不支持 `pagelayout` 的 graphic frame（chart/table 等）：检测到
  chart/table 时在写出前返回精确 `Unsupported`，UI 显示“PDF 导出不支持
  图表/表格”，不会生成半截或空 PDF。不含 graphic frame 的 deck 仍走 native
  PDF 并保留 `pdfinfo`/`pdftoppm` 证据。
- MoSlide 是 **run 级富文本**：工具栏格式和输入只作用于当前选中的 run，
  不支持跨 run 的文字范围选择或范围格式化；每个 run 可通过右侧文字检查器编辑。
- Enter 生成新段落（继承当前段落/run 属性），退格不跨段落合并；undo/redo
  以一次命令为粒度，支持 50 步而不是字符级历史。
- 图片只保证 PNG/JPEG 的矩形 `srcRect` crop、frame、旋转和翻转；不支持 SVG、
  蒙版、艺术效果、图片填充、动画或媒体播放。未知图片类型保留原始 bytes 并在
  UI 显示诊断，但不绘制。选择/拖动/缩放的命中框仍是未旋转 frame 的近似值。
- PDF 是当前内存演示的静态导出，不支持打印对话框、PDF 编辑或交互；若
  `pagelayout/pptx` 对某类 shape 报 `Unsupported`/`RenderError`，状态栏显示
  上游可读错误，不会把该页或整份文件伪装成导出成功。
- 演示只支持 typed Entrance Fade/FlyIn/Wipe/Appear 与 Fade/Push/Wipe 切换；
  路径/音效/视频/触发器/退出/强调动画、SmartArt 动画和真实 PowerPoint 级
  缓动不实现。未知 effect 保留原 XML、演示中按瞬时出现并显示诊断，不删除
  时间线。切换时长由 typed speed 映射（Fast/Medium/Slow = 300/600/900 ms），
  缺方向时按 Left 播放并记录；这不是 PowerPoint 自定义 timing/easing 的完整
  回放。快速连按固定为“立即完成旧过渡再开始新动作”，任何时候最多一个
  transition 可见。
- 有 `WindowControlSource` 的宿主请求真实 native fullscreen；offscreen
  截图、无窗口控制或 fullscreen 不可用的宿主只做窗口内无编辑器演示，
  UI 明确标注，不伪造“已全屏”。演示状态不写文档、不 dirty、不进 undo，
  也不影响静态 PDF。
- OOXML fidelity 只覆盖 M2 DTO 显式建模的段落/run 字段；break、math 等复杂
  内容不进入可编辑 run 列表，未编辑的 `RunProperties` 由 upstream struct
  update 尽量保留，不声明完整 PowerPoint round-trip。
- 其余已知简化继续有效：single selection、简化文本 layout、transform 命中
  测试近似等，详见 [`architecture.md`](architecture.md)。

### MoWrite

- 仍是 **run 级富文本**：不做跨 run 文本范围选择/格式化、段落合并、自动编号/
  项目符号；工具栏字号只提供 12/14/16 pt 按钮（命令接受 6–96 pt），不提供
  任意颜色选择器或字体族写回。M0 的单 run `replace_paragraph_text` API 保留
  用于回归，但当前 UI 使用多 run 的 `replace_run_text`。
- 格式写回只承诺 bold/italic/underline/font_size_pt/color/paragraph align；
  `w:sz`/`w:szCs` 与 `w:jc` 是 `engines/docx` 内的最小 XML patch，字体族
  目前只读展示。未编辑的 run/paragraph 属性尽量保留，但不声明完整 OOXML
  fidelity。
- 表格只编辑正文直接 `w:tbl`：嵌套表格结构、非矩形或跨表 merge、复杂/主题
  边框、斜线边框、单元格内嵌图表/公式/表单域、图片插入/替换/裁剪均不支持；
  这些内容保留原 XML、可读诊断与 disabled UI。合并只接受矩形范围，内容策略
  只有 `KeepOrigin`/`AppendText`，拆分只把 merged origin 还原为矩形空 grid；
  不承诺任意 Word 表格样式主题的完整 fidelity。`pagelayout@0.8.5` 忽略
  `hRule=exact`，因此固定行高 `Unsupported`，只承诺 Auto/AtLeast 的保存回开。
- 页眉页脚只支持默认变体多行纯文本编辑；首页/偶数变体可读、可渲染，存在时
  按同一路径编辑。不承诺富文本、页码域、目录域、交叉引用域或 story 内表格
  编辑，也不从不存在 header/footer part 新建 story。写回要求提交段数与现有
  story 一致，只替换目标段落 text node，保留首 run 样式、其他段落、图片、
  表格、关系和未知 part。
- 显式分页符只识别正文段落中的 `<w:br w:type="page"/>`，不把
  `w:lastRenderedPageBreak` 或自动分页当成可删除 DTO；不识别/删除其他形式的
  旧式分页或节分页。删除/插入后重新分页才反映新页数。
- 页面设置只支持单节 `w:sectPr`。多个 section 时 `multiSection=true`、
  UI disabled 并保留全部原 sectPr，不提供分节符编辑、分栏或每节不同纸张；
  无 body sectPr 的文档页面设置只读。仅更新 `w:pgSz`/`w:pgMar`，其他 sectPr
  子元素原样保留；A4/Letter 之外的 `Custom` 尺寸只读识别。
- `pagelayout@0.8.5` 对 footnotes/endnotes、分栏与多节 paragraph section
  geometry 有明确限制；本项目不承诺脚注/尾注布局或编辑、分栏、多节页面设置、
  页码/目录/交叉引用域编辑、header/footer 图片/表格编辑。
- 页面一次显示一页，可通过页面栏、上一页/下一页、PageUp/PageDown 与滚轮
  切换；不支持连续多页滚动、跨页选区、打印对话框或实时预览。native PDF 是
  静态导出，不支持 PDF 编辑或交互打印；wasm-gc 明确报“PDF 导出仅 native”。
- 公式、页眉页脚、文本框不在查找替换范围；不做正则、跨文档搜索、批注、
  修订或协作。跨 run 替换只保留首个受影响 run 的格式，高亮为 run 粒度；
  DOCX 替换与保存 native-only。
- 任何内容/结构编辑都会重新分页；未映射回源段落的 glyph run 不高亮、不伪造
  归属。上游 `DocxError` 转成可读状态栏错误，不吞掉；表格 cell/结构/格式
  编辑与未知 ZIP part 的保留有逐字节测试，但不声明完整 DOCX fidelity。

### MoSheet

- 只支持单个矩形范围；不实现多范围选择、行列批量 resize、行列插入删除、
  自动列宽、pivot table 或完整格式对话框。已有 merge 按真实范围参与命中与
  绘制，不伪装成普通 cell。
- 当前没有单元格边框编辑命令。基础格式承诺 bold/italic/font_size/
  font_color/fill_color/horizontal_align 与 General、`0.00`、`0.00%`、`¥`、
  `$` 五类 number format；样式编辑通过原始 style id 重建完整上游
  `@xlsx.Style`，尽量保留边框、数字格式、字体族、垂直对齐等未编辑字段，
  上游无法保留的未知部分不声明完整 Excel fidelity。
- 筛选是当前会话的纯视图状态：不写 XLSX `autoFilter`/hidden 行、不 dirty、
  不进 undo，清除/切换列/切换 sheet/切换文档后恢复所有行；不承诺持久化
  筛选条件。排序只承诺纯值矩形范围，范围含公式/合并/验证/批注时明确拒绝；
  不翻译相对公式引用，也不排序这些结构。
- 替换公式默认跳过，只有“含公式”且替换值为合法公式文本时才写回；替换全部
  为同步命令并返回计数/诊断，不提供逐格进度条。
- 合并只支持当前矩形选区且拒绝单 cell、嵌套/重叠与跨表 merge；合并前要求
  除 origin 外无 covered 非空 cell，取消合并要求选区完整覆盖已有 merge，
  隐藏 covered cell 仍有内容时拒绝暴露。不支持嵌套表格、非矩形 merge、
  复杂/主题边框、斜线、单元格内图表/公式/表单域、图片插入/替换/裁剪。
- 数据验证只支持 `List` + inline items（逗号/中文逗号/换行）；range/命名 list
  与其他验证类型保留原规则但为 Unsupported；不支持数值区间、日期、文本长度、
  自定义公式或跨表 list。本依赖版本写回 inline list 后 `show_drop_down`
  读回为 false，DTO/证据如实记录。
- 批注只支持 classic 纯文本与 author/text/size，不支持回复/线程、富文本、
  图片、@提醒、作者权限；打印/PDF 不要求显示批注。
- 图表只支持 Col/Bar/Line/Pie；chartEx、SmartArt、3D/散点/气泡/股票图、
  组合图及其他 plot 类型保留 anchor/frame 与原始 chart part，显示“暂不支持
  此图表类型”占位与诊断。不支持图表样式、数据标签、趋势线的完整保真；不做
  拖拽移动/缩放 chart。图表数据来自真实 cell range，跨表 `c:f` 仅限同一
  workbook；缺失 sheet/range 或损坏 XML 保留可读诊断。
- 条件格式只支持 dataBar、colorScale、iconSet 与基础 cellIs 比较；完整条件
  格式公式引擎、formula-based rule、top/bottom、above-average、日期/文本
  规则等不实现，遇到 unsupported type 保留规则与诊断。本依赖版本的
  `set_conditional_format` 为 append-only 写入，同 range 新规则按上游顺序
  追加，不清空其他 range；cellIs style id 无法解析时退回内置强调色并记录
  诊断。
- 冻结窗格只支持 freeze panes；split panes 保留原始 panes/DTO 并显示
  “仅支持冻结”诊断，不承诺可编辑。不实现冻结窗格拖拽调整、打印区域或
  页面布局；不提供打印、PDF 导出或媒体/透视表/切片器编辑。
- 剪贴板公式按原始文本复制，**不做相对引用翻译**；不复制样式，粘贴保留目标
  cell 原有格式。系统 TSV 优先用于跨应用文本粘贴，进程内 typed 矩阵用于
  保真空值/数值/布尔/公式；跨应用剪贴板不是跨平台保证，offscreen 与当前
  macOS/Windows/wasm 上下文明确显示“仅应用内剪贴板”。
- 行高存 pt（app clamp 12–375 pt），列宽存 Excel 字符单位（app clamp
  2.5–62.5 字符）；网格换算为 `pt * 4/3 * zoom` 与 `chars * 8 * zoom` 像素，
  再 clamp 到 16–500 px / 20–500 px。单列/单行拖动各算一个 undo 步骤。
- 只使用 mbtexcel 已验证的公式函数；不支持函数、解析失败或非法参数会显示
  可读 `#ERROR!`/`#NAME?`/`#VALUE!` 等错误，不静默空白，也不实现独立公式
  引擎。重算只遍历 sparse 使用范围，并在 4096 个公式后显示 `#LIMIT!`；
  cached value 仅作回退/诊断，fresh 求值优先。公式复制仍保持原样文本，不做
  相对引用平移；也不支持 3D 引用、外部工作簿链接或 300+ 函数扩展。
- 若仍有公式引用待重命名的工作表，明确拒绝重命名并提示“仍有公式引用”；
  不会自动改写公式，也不会静默产生 `#REF!`。未被公式引用的表可安全重命名。

### 平台与证据

- `wasm-gc` 构建对 XLSX、DOCX 与 PDF 都使用同形 stub；XLSX/DOCX 打开、保存、
  编辑及 PDF 导出均明确报 native-only，Web 不是可往返的交付目标。
  `engines/xlsx_stub/` 同步 DTO 形状和预览数据，但公式重算、数字格式与工作表
  命令在 wasm-gc 下不会伪装成真实 XLSX I/O。
- 原生打开/另存为已接入应用级 FileServices；CLI path、内置 demo 与工作区
  切换仍可用。CI 不自动点击 macOS/Windows 原生窗口，原生文件对话框行为
  仍取决于对应平台显示、Skia/Vulkan 与文件系统依赖。
- 本机实际验证的是 Linux headless 包、wasm-gc check 与 Linux offscreen Skia
  截图；macOS/Windows 原生窗口未实际启动。截图是 offscreen Skia 渲染，
  不是原生窗口或 fullscreen 截图。
- 未知 XLSX part 只在上游 mbtexcel 保存能保留的范围内保留；不是完整 OOXML
  round-trip 保证。
