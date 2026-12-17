# MoOffice

MoOffice 是建立在 [MoUI](https://github.com/wzzc-dev/MoUI) 上的 MoonBit 办公套件。
工作名为 **MoOffice**，应用包括 **MoSlide**（pptx）、**MoSheet**（xlsx）与
**MoWrite**（docx）。

## 中文说明

### 路线与当前状态

产品顺序由 owner 决定：**MoSlide 先行**，随后 MoSheet，最后 MoWrite。
MoSlide M0-M5、MoSheet M0-M5 与 MoWrite M0-M4 已合并到 `main`，MoWrite M5
由当前 PR 交付：
MoSheet M5 由 PR #17 合并到 `316664a1`（查找替换、纯值矩形排序、表头视图筛选），
MoSlide M5 由 PR #16 合并到 `6b48d54a00e8881ffbdfb0eaf8e84f392ea75893`，
MoWrite M4 由 PR #15 合并到 `8c6da1de4171310c2a698e21734568daff221d99`，
MoSheet M4 由 PR #14 合并到 `86bde2592346da9e69c868804798ba07fcdc1a55`，
MoSlide M4 由 PR #13 合并到 `ea0d20113da4bfa6303729ff744cec73da9d7575`，
MoWrite M3 由 PR #12 合并到 `bb9e0df85ed00df87f365a4d04c56859bd7c6385`；
统一 UI/UX 外壳由 PR #18 合并到 `3420797e`。当前基线为 `main@3420797e`。
本 PR 的分支 **`wzzc-dev/mooffice-mowrite-m5`** 在该统一外壳上交付
**MoWrite M5**：文档级查找替换、CJK/Unicode 字数统计与跨页命中导航，
并以真实 native DOCX round-trip、50 步有界历史和 offscreen Skia 截图作为
门禁。MoSlide M0-M5、MoSheet M0-M5 与 MoWrite M0-M4 的
Model/Msg/update、DTO、引擎、坐标与命中测试保持不变。不带参数启动仍
默认 MoSlide。

```text
MoSlide M0  已合并：PPTX 打开、真实渲染、标题编辑、保存重开
MoSlide M1  已合并：选择/handle、移动缩放、原位文本、幻灯片管理、undo/redo
MoSlide M2  已合并（PR #5）：真实 PNG/JPEG、多 run 富文本、run 检查器、native PDF
MoSheet M0  已合并：XLSX 打开、虚拟网格、单元格/公式栏编辑、保存重开
MoSheet M1  已合并（PR #6）：范围选择、复制粘贴、行列尺寸、基础格式、保存重开
MoWrite M0  已合并（PR #4）：DOCX 打开、真实页面、段落编辑、splice 保存重开
MoWrite M1  已合并（PR #7，95a8ea09）：全篇分页、多 run 富文本、段落编辑、round-trip
MoSheet M2  已合并（PR #8，df03fae9）：公式重算/错误、数字格式、工作表管理、round-trip
MoWrite M2  已合并（PR #9，6103c919）：3×3 表格、cell 编辑、真实 PNG/JPEG、native PDF
MoSlide M3  已合并（PR #10，1d9842f2）：真实 bar/line/pie 图表、插入/数据编辑、切换、演讲者备注
MoSheet M3  已合并（PR #11，5a479bad）：真实 chart 读取/渲染/插入/删除、条件格式、冻结窗格
MoWrite M3  已合并（PR #12，bb9e0df8）：页眉页脚、显式分页符、单节页面设置、PDF furniture 回归
MoSlide M4  已合并（PR #13，ea0d2011）：真实 table graphic frame、cell/行列编辑、typed 入场动画、预览、PDF Unsupported
MoSheet M4  已合并（PR #14，86bde259）：合并单元格、inline list 验证、纯文本批注
MoWrite M4  已合并（PR #15，8c6da1de）：真实表格增删行列/合并拆分、列宽行高、底纹边框对齐、splice round-trip、PDF
MoSlide M5  已合并（PR #16，6b48d54a）：全窗口演示、typed 入场/切换、键盘/计时/备注/黑屏、native fullscreen
MoSheet M5  已合并（PR #17，316664a1）：查找替换、纯值矩形排序、表头视图筛选、Skia 证据
MoWrite M5  当前 PR（wzzc-dev/mooffice-mowrite-m5）：文档查找替换、CJK/Unicode 统计、跨页命中导航、真实 DOCX round-trip、Skia 证据
```

MoOffice 仍是单个 MoUI 壳应用。标题栏的 Office 式平面工作区 tab 在 MoSlide、
MoSheet 与 MoWrite 三个工作区之间切换，每个工作区各自保留文档、选择、dirty、
保存路径与历史；这不是完整的多文档 `DocumentSession` 重构，后续里程碑继续
沿用同一壳与状态隔离。

### UI/UX v4 Office/WPS 桌面化重构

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
`Msg`。MoUI 0.10.7 的 `@views.lucide_icon`、picker、wrap、scroll view 和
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
按钮都绑定现有真实 `Msg`，没有空按钮。v4 证据包含 11 张真实 offscreen Skia
capture（1440×900、1280×800 与 720×480）和 11 份语义/边界 audit；关键布局均
`non_scroll_out_of_root=0`、`diagnostics=[]`，无根视口外非滚动节点。完整
路径/尺寸/SHA-256/逐按钮绑定/限制见
[`docs/evidence/ui-v4.md`](docs/evidence/ui-v4.md)；v3 证据保留在
[`docs/evidence/ui-v3.md`](docs/evidence/ui-v3.md)，v2 证据保留在
[`docs/evidence/ui-v2.md`](docs/evidence/ui-v2.md)，v1 证据保留在
[`docs/evidence/ui-overhaul.md`](docs/evidence/ui-overhaul.md)。

当前 v4 主界面（真实 offscreen Skia，1440×900）：

<table>
  <tr>
    <td align="center"><img src="docs/images/ui-v4-moslide-1440x900.png" alt="MoSlide v4"><br><sub>MoSlide</sub></td>
    <td align="center"><img src="docs/images/ui-v4-mosheet-1440x900.png" alt="MoSheet v4"><br><sub>MoSheet</sub></td>
    <td align="center"><img src="docs/images/ui-v4-mowrite-1440x900.png" alt="MoWrite v4"><br><sub>MoWrite</sub></td>
  </tr>
</table>

v3 → v4 同尺寸对比见
[`ui-v4-before-after-1440x900.png`](docs/images/ui-v4-before-after-1440x900.png)
与 [`ui-v4-before-after-720x480.png`](docs/images/ui-v4-before-after-720x480.png)
（左列 v3、右列 v4）。720 紧凑主界面、MoSlide 属性、MoSheet 数据工具、
MoWrite 表格/页面设置截图见 `docs/images/ui-v4-*.png`，原始 MoUI JSON 与
compact semantics/audit 在 `docs/evidence/ui-v4/`。
真实打开/保存/另存为的接线、测试和截图见
[`docs/evidence/file-dialogs.md`](docs/evidence/file-dialogs.md)。

当前已接入 MoUI 0.10.7 `AppEnvironment` / `FileServices`：桌面 Linux、
macOS、Windows 入口提供真实原生打开/另存为对话框，三个工作区共用同一套
打开、保存和另存为流程；“加载示例”仍是独立的内置 fixture 入口，但不再是
唯一入口。Web 后端能打开浏览器文件选择器，但 0.10.7 的 Web
`read_bytes`/`write_bytes` 二进制能力不可用，实际服务错误会显示在状态栏/
属性区，不能把 Web 视为已完成原生文件读写。没有可验证的 menu/popover，
因此低频命令使用真实 Ribbon 展开带而不是假菜单；MoSheet M5 筛选 picker
在证据中保持收起，避免 offscreen renderer scope diagnostics。截图是真实
offscreen Skia 渲染，不冒充原生窗口/fullscreen。

![MoSlide M5](docs/images/moslide-m5.png)

上图为真实 offscreen Skia 渲染的 MoSlide M5（2160×1440）：无编辑器
toolbar/缩略图/检查器/标尺/选择框，只有演示头部、4:3 letterbox 画布、
真实第 2 页内容、右侧演讲者备注和底部控制提示。截图通过公开
`Msg`/`update` 进入演示、把真实 clock 推进到 `01:05`、seek 到第 2 页
Fade/FlyIn/Wipe 同组动画的中段并打开备注；标题处于 500 ms Fade 的
80% 透明态，正文处于 800 ms FlyIn Right 的 50% 位移/透明态，卡片处于
700 ms Wipe Up 的 57% 揭示态，After Previous 的 Appear target 尚未出现。
头部显示 `第 2 / 5 页`、`Step 1/2`、`备注开 · 窗口内演示`；native
fullscreen 不可用时明确标注窗口内演示，不伪造全屏。原始 JSON 见
[`docs/evidence/moslide-m5-screenshot-skia.json`](docs/evidence/moslide-m5-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`docs/evidence/moslide-m5-screenshot-checks.txt`](docs/evidence/moslide-m5-screenshot-checks.txt)。

![MoSlide M4](docs/images/moslide-m4.png)

上图为真实 offscreen Skia 渲染的 MoSlide M4（2160×1440）：画布显示从
`fixtures/mooffice-demo.pptx` 真实 `<p:graphicFrame>`/`<a:tbl>` 解析出的
3×3 CJK 表格，含一个跨两列的合并 cell；选中表格与合并 origin cell 后，
右侧同时展开“表格”和“动画”面板。动画面板显示 step 1/2/3 的
Fade、FlyIn Right、Wipe Up，状态栏显示 `动画预览 2/3 · 100%`。表格检查器
显示真实行列/grid、选中 cell 坐标与合并只读限制。截图由
`tools/screenshot_moslide_m4/` 通过公开 `Msg`/`update` 路径构造，renderer
只消费 `MoTable`/`MoAnimation` DTO，不使用图片占位或假动画。原始 JSON 见
[`docs/evidence/moslide-m4-screenshot-skia.json`](docs/evidence/moslide-m4-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`docs/evidence/moslide-m4-screenshot-checks.txt`](docs/evidence/moslide-m4-screenshot-checks.txt)。

### MoSlide M5

- **MoUI 0.10.7 API spike**：`View::on_key` / `on_keyboard_input` 可收到
  `ArrowLeft/ArrowRight/ArrowUp/ArrowDown`、Space、PageUp/PageDown、Home/
  End、Escape、B/N/F 等键并保留 shift/control/alt/meta；演示根视图
  `focus_trap()`，激活时按键先进入 `presentation_keyboard`，不会落到编辑器
  文本、删除、撤销或保存快捷键。`@services.TimerSource` +
  `@core.Subscription::timer/animation_tick` 提供真实 16 ms tick，平台入口
  使用 `linux_timer_source` / `macos_timer_source` / `windows_timer_source` /
  `web_timer_source`，用 `Frame.delta_ms` 驱动真实毫秒进度。native 入口同时
  接入 `@services.WindowControlSource`（`can_toggle_fullscreen` /
  `set_fullscreen`）；无宿主控制时明确降级为窗口内演示。
- **DTO-only 状态机**：`editors/moslide/presentation.mbt` 新增
  `MoPresentationState`（active、start/current slide、current_step/
  step_count、target/effect、transition kind/direction/progress、
  elapsed_ms、notes_visible、black_screen、fullscreen_requested、
  last_tick_ms、diagnostic）与 `MoPresentationCue`。状态只在 app/editor
  的 paint/UI 层；不进入文档 DTO、undo/redo、dirty、保存或 PDF。
  `MoAnimation.delay_ms` 与 typed/XML timing 读取已补齐，app/editors 仍不
  import `@pptx`/`@pagelayout`。
- **进入与退出**：工具栏“从头播放”“从当前页播放”、状态栏入口与
  F5/Shift+F5 进入；进入前先提交 pending 文本，但快照/恢复 undo/redo，
  不产生额外 undo 记录，也不丢已有 redo。Esc 退出回到进入前的页与 shape
  选区，文档内容、dirty、undo 和编辑选择保持不变。空 deck 显示可读错误
  并可直接 Esc 退出。
- **全窗口布局**：演示时隐藏编辑器 toolbar、缩略图、检查器、标尺、光标和
  8-handle；只显示当前 slide。画布按真实 slide 宽高比 fit 到窗口，剩余
  区域 letterbox 黑边，不拉伸；文本、图片、表格、合并 cell、chart 和动画
  target 都复用编辑器同一 DTO renderer 与同一坐标缩放。窗口内有演示头部、
  页码/计时/step 状态、底部快捷键提示和可选备注面板，它们不覆盖 slide。
- **键盘**：Space/→/↓/PageDown 前进当前页下一个 step，最后 step 后进入
  下一页；←/↑/PageUp 回退一个 step，在 step 0 回上一页最后状态；
  Home/End 首/末页第一状态，Shift+Home/Shift+End 首/末页最后 step；
  B 黑屏切换、N 备注面板、Esc 退出、F 请求/退出原生全屏（不可用时按钮
  disabled 并显示原因）。鼠标左右点击可选前进/回退不要求手势。
- **typed 入场**：`presentation_cues` 从当前 slide 的真实 `MoAnimation`
  生成 step：On Click 单独成组，With Previous 合并到前一 step 同时出现，
  After Previous 在本组完成后自动开始；首个 With Previous 仍作为 click
  step 等待用户。Fade 使用透明度，FlyIn Left/Right/Up/Down 使用方向位移
  +透明度，Wipe 使用方向裁剪，Appear 按 step 顺序瞬时出现；每个效果至少
  覆盖 DTO duration，未识别 effect 保留原 XML、演示中瞬时出现并记录
  diagnostic，不崩溃、不删除时间线。无动画 shape 第一次即显示。
- **typed 切换**：切页读取新 slide 的真实 `MoTransition`：Fade 交叉淡化，
  Push 按 Left/Right/Up/Down 平移旧/新两页，Wipe 按方向裁剪进入，无
  transition/instant 直接切换。duration 由 typed speed 映射
  Slow=900ms/Medium=600ms/Fast=300ms；缺方向时按 Left 播放并记录诊断。
  进入演示本身不播放 transition；只有翻页才播放。先完成 slide transition
  再开放新页第一个 On Click 入场 step，After Previous 由时钟自动推进。
- **快速连按策略**：过渡中再次前进/回退会立即完成旧过渡并开始确定的新
  动作；入场动画运行中前进会立即完成当前 cue。任何时刻最多只有一个
  slide/transition 在画布上，测试断言不会残留两页；行为固定、可复现。
- **页码/计时/备注**：头部显示当前页/总页数、从进入演示开始的
  mm:ss/hh:mm:ss elapsed、当前 step/step_count、备注开关与 native
  fullscreen 可用性；计时来自真实 clock，不伪造自动播放。N 打开右侧备注
  面板，内容来自当前 slide 的真实 `MoNotes.plain_text()`；无备注显示
  “本页无备注”，不伪造内容，也不遮挡 slide 主画布。
- **fullscreen 边界**：Linux/macOS/Windows/Web 入口均传入真实
  `WindowControlSource`；可请求时进入演示先 `set_fullscreen(true)`，Esc/
  退出时恢复 `false`。offscreen screenshot 与没有窗口控制的宿主明确显示
  “窗口内演示”，F 按钮 disabled；README/UI 不把窗口内演示说成原生全屏。
- **wasm-gc**：app/editor 的 presentation 状态、view、DTO 渲染保持同形；
  wasm 平台接 `web_timer_source` 与 web window controls，静态 PDF 仍是
  native-only stub，演示状态不泄漏到 PDF。
- **测试与证据**：`presentation_test.mbt` 覆盖 cue 顺序/auto、真实毫秒
  进度、跨页回退、Home/End、快速连按、seek、黑屏/备注/空 deck 和
  unsupported 诊断；`presentation_renderer_test.mbt` 覆盖 letterbox、
  mid-cue Fade/FlyIn/Wipe、无 chrome、三种 transition 与延迟 Appear；
  `app/moslide_m5_test.mbt` 覆盖进入/退出恢复、F5/Shift+F5、快捷键隔离、
  pending 文本提交不新增 undo、计时、native fullscreen 请求与 PDF 隔离。
  fixture 的第 2 页有真实
  On Click Fade + With Previous FlyIn/Wipe + After Previous Appear 与
  非空备注，第 3 页无备注；截图和像素/OCR/哈希证据见
  `docs/images/moslide-m5.png` 与 `docs/evidence/moslide-m5-*`。
- **已知限制**：不实现投影仪多屏/演示者窗口、视频/音频、路径动画、退出/
  强调/动作触发器、SmartArt 动画或真实 PowerPoint 级缓动；动画/切换只
  覆盖 DTO 中的基础子集，未识别 effect 保留原 XML 并显示诊断。无原生
  fullscreen 的宿主只做窗口内演示，不伪造“已全屏”。
- **M5 本地门禁**：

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

### MoSlide M4

- **真实表格 DTO**：`engines/pptx/` 从 `Shape::GraphicFrame` 与
  `GraphicFrameContent::TableContent` 提取 `MoTable`；rows/cols、每行高度、
  每列 grid 宽度、cell 文本/段数、`grid_span`/`row_span`/h/v merge/covered、
  fill/border 与 `MoFrame` 都是 MoOffice-owned。表格作为
  `MoShapeKind::Table` 的 shape，不把 cell 塞进普通文本 shape；其他
  chart/chartEx/other graphic frame 继续按 M3 处理。损坏或 grid/row
  不一致时保留 shape frame 并给出诊断，不影响整份 deck 打开。
- **DTO-only 表格渲染**：`editors/moslide/table_renderer.mbt` 按 grid 列宽/
  行高绘制真实边框、fill、CJK 文本与合并 region；只绘制 origin 文本，
  covered cell 不重复绘制。主画布、缩略图与截图共用同一套 DTO 路径；表格随
  frame 缩放并被裁剪在 slide 内。选中表格复用 M1 的 frame、8 handles、移动/
  缩放/删除/复制/z-order/undo；选中 cell 显示 cell 边框并支持 in-place 编辑。
- **插入与编辑**：工具栏“插入表格”通过 `Table::of_grid` +
  `GraphicFrame::of_table` 创建 PowerPoint 可编辑的 3×3 table graphic frame，
  居中、立即选中并进入 undo/redo。检查器支持增删行/列、数值列宽、cell 文本
  编辑（CJK/回车分段/清空）；行列操作同步更新 grid 与每行 cell 数并保持至少
  1×1。保存/重开后 rows/cols/grid 宽度/cell 文本/frame 逐项一致。
- **动画 DTO**：从 `<p:timing>` 读取 `MoAnimation` 列表（order、target shape
  id、effect、start、duration、paragraph）。支持 Entrance Fade / FlyIn /
  Wipe / Appear；其他 effect 映射为 `Unsupported`，UI 显示“未识别动画”，
  保存时保留原始 XML/step，不静默删除。timing 损坏时保留 slide 并显示诊断。
- **动画写入与预览**：对当前选中 shape 添加入场动画（触发 On Click /
  With Previous / After Previous，时长 200–2000ms，可移除）；写回 typed
  `Timeline` 与 `Slide::with_animations`，保存/重开后顺序/target/effect/
  start/duration 一致。删除 shape 同步清理其动画；复制 shape 不复制动画。
  “预览动画”从无动画状态按 step 显示，Fade/FlyIn/Wipe 有可辨认过渡，
  状态栏/面板显示当前 step/总数/target/effect；预览只 paint，不修改文档、
  不进入 undo，退出恢复静态视图。
- **PDF 边界**：不含 graphic frame 的 deck 继续导出真实 PDF；含表格或图表
  的 deck 在写出前返回精确 `Unsupported`，UI 显示
  “PDF 导出不支持表格/图表”，不会生成半截/空 PDF。动画与预览状态不改变
  静态 PDF；wasm-gc 保持同形 stub，不伪造 native 文件 I/O。
- **已验证的保存/重开**：`app/moslide_m4_test.mbt` 覆盖插入表格、CJK
  cell 编辑/清空、covered cell 只读、合并结构拒绝、增删行列、列宽、最小
  1×1、删除/复制表格与动画清理、动画添加/移除/顺序/时长、M3 transition+
  notes 共存、预览 step 与静态恢复、PDF Unsupported/预览不泄漏以及 50 步
  undo/redo。fixture 的程序化 demo 表格 frame 位于 slide 内
  （`x=3200000, y=4389120, cx=5400000, cy=1650000`），截图中的第三列不再
  被 slide 边界裁剪。
- **已知限制**：merged cell 仅读取/渲染，covered cell 只读；M4 不提供合并/
  取消合并。表格样式/主题不承诺完整保真；动画仅基础入场，不含路径/音效/
  触发器/时间线曲线；复制形状不复制动画；PDF 不支持 table/chart graphic
  frame。上述限制在表格/动画面板与本文档中可见。

MoSlide M4 的本地验证命令：

```sh
MOUI_SKIA_STUB_MODE=build moon check --deny-warn
MOUI_SKIA_STUB_MODE=build moon check --target wasm-gc --deny-warn
moon fmt --check
MOUI_SKIA_STUB_MODE=build moon test \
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

![MoSlide M3](docs/images/moslide-m3.png)

上图为真实 offscreen Skia 渲染的 MoSlide M3（2160×1440）：中间画布显示从
`fixtures/mooffice-demo.pptx` 真实 chart part 解析出的 bar 图表（2 categories
× 2 series），带选中 frame 与 8 个 handle；右侧同时显示可折叠“图表数据”、
“切换”与“备注”区域，其中切换为 `Fade / Medium / 5s`，备注为真实 2 段。
这是 MoSlide M3 的历史截图；MoSlide M5 为演示 fixture 将 2 段演讲者备注
移到第 2 页，并把第 3 页改为空备注以验证“本页无备注”状态，M3 的
chart/transition/notes 能力本身不变。
底部状态栏显示图表类型/诊断、切换摘要、备注段数、dirty 与 undo/redo。
截图由 `tools/screenshot_moslide_m3/` 通过公开 `Msg`/`update` 路径构造，
渲染器只消费 `MoChart` DTO，不使用占位图。原始 JSON 见
[`docs/evidence/moslide-m3-screenshot-skia.json`](docs/evidence/moslide-m3-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`docs/evidence/moslide-m3-screenshot-checks.txt`](docs/evidence/moslide-m3-screenshot-checks.txt)。

![MoSlide M2](docs/images/moslide-m2.png)

上图为真实 offscreen Skia 渲染的 MoSlide M2：左侧为真实内容缩略图，中间同时
显示真实 PNG 图片与三 run 混合格式 CJK 文本（粗体海军蓝 / 斜体青绿 / 下划线
橙色），右侧为可折叠“文字”检查器中的段落与 run 列表，底部状态栏显示当前
`run p1/r2` 以及真实 PDF 导出的 `moslide-demo.pdf · 2 页 · 148400 字节`。
截图由 `tools/screenshot_moslide_m2/` 通过公开 `Msg`/`update` 路径构造，不使用
占位图或假导出状态。

![MoWrite M0](docs/images/mowrite-m0.png)

上图为 MoWrite M0 的历史截图（真实 offscreen Skia 渲染）：显示首页纸张、
`pagelayout` 生成的 CJK 排版文字、左侧页码列表、已提交的 CJK 段落修改、
选中的正文段落、底部段落编辑框、dirty 状态、段落地址与 zoom/undo 状态。
截图由 `tools/screenshot_mowrite_m0/` 通过公开 `Msg`/`update` 路径构造。

![MoWrite M1](docs/images/mowrite-m1.png)

上图为真实 offscreen Skia 渲染的 MoWrite M1：加载程序化 3 页 fixture，左侧页面
栏从 `1..N` 列出页面并高亮当前页，中间显示第 2 页真实 `pagelayout` 排版纸张，
页内三 run 混合格式 CJK 文本（粗体海军蓝 / 斜体青绿 / 下划线橙色）逐 run
绘制；已通过公开 `Msg`/`update` 编辑中间 run 为
`多 run 已编辑 · CJK 截图` 并应用粗体、下划线、18pt、橙色和居中。右侧“文本”
检查器显示 `p[9]` 与 `run p[9]/r[2]` 的选中态和格式，底部状态栏显示
`第 2/3 页`、`未保存`、`撤销6/重做0`、`缩放100%` 和当前段落/run 地址。截图由
`tools/screenshot_mowrite_m1/` 通过公开 `Msg`/`update` 路径构造，不使用占位图。

![MoWrite M2](docs/images/mowrite-m2.png)

上图为真实 offscreen Skia 渲染的 MoWrite M2（2160×1440）：加载程序化 3 页
fixture 后切到第 3 页（状态栏 `第 3/3 页`），画布显示 `pagelayout` 生成的真实
3×3 表格边框/列宽/行高与 CJK 表头/数据 cell，以及内嵌 PNG 与 JPEG 的真实像素
内容（不是占位框）。已通过公开 `Msg`/`update` 点击选中
`tbl[1]/tr[2]/tc[2]`，把数据 cell 编辑为 `单元格2-2 已编辑 · M2 Skia` 并应用
粗体；右侧“文本”检查器显示单元格地址、行列、cell 内段落/run 与格式。底部状态
栏显示 `PDF fixtures/mowrite-demo.pdf · 3 页 · 215421 字节`，该 PDF 由当前内存
DOCX 经 native `render_docx` + `render_pdf` 生成。截图由
`tools/screenshot_mowrite_m2/` 通过公开 `Msg`/`update` 路径构造，不使用占位图。

![MoWrite M3](docs/images/mowrite-m3.png)

上图为真实 offscreen Skia 渲染的 MoWrite M3（2160×1440）：加载检查入的
`fixtures/mooffice-mowrite-m3.docx` 后切到第 2 页（状态栏
`第 2/3 页`），画布显示 evenAndOdd 规则下的 `MoOffice 偶数页机密` 页眉与
`偶数页内部文档` 页脚，页眉/页脚与正文内容区分离。右侧同时展开“页面设置”
面板，显示 A4、纵向、`595×841 pt`、非对称页边距 72/54/63/81 pt 与
30/27 pt header/footer distance；底部状态栏显示 dirty、页眉页脚状态、
A4·纵向、显式分页符 2、选中段落/run 与撤销/重做。截图由
`tools/screenshot_mowrite_m3/` 通过公开 `Msg`/`update` 路径构造，只消费
MoOffice DTO，不使用占位页或假数据。

![MoWrite M4](docs/images/mowrite-m4.png)

上图为真实 offscreen Skia 渲染的 MoWrite M4（2160×1440）：加载检查入的
`fixtures/mooffice-mowrite-m4.docx` 后切到第 3 页，画布显示真实 4×4 CJK
表格的已有 2 列表头合并、跨 2 行竖合并、四边边框、蓝/黄底纹和
122/108/122/108 pt 列宽；选中合并 origin `tbl[1]/tr[3]/tc[3]`（1×2 跨度）
并同时展开“表格结构”和“单元格格式”面板，面板显示当前列宽 `122 pt`、
行高 `40pt`、`128`/`36` 输入草稿、插删行列、矩形合并/拆分、底纹、四边
单线边框和水平/垂直对齐。底部状态栏显示 MoWrite、`第 3/3 页`、dirty、
`tbl[1]`、`4x4`、`merged 2`、诊断、PDF 状态与 undo/redo。截图由
`tools/screenshot_mowrite_m4/` 只经公开 `Msg`/`update` 构造，只消费
MoOffice DTO；原始 JSON 为
[`docs/evidence/mowrite-m4-screenshot-skia.json`](docs/evidence/mowrite-m4-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`docs/evidence/mowrite-m4-screenshot-checks.txt`](docs/evidence/mowrite-m4-screenshot-checks.txt)。

![MoWrite M5](docs/images/mowrite-m5-find-1440x900.png)

上图为真实 offscreen Skia 渲染的 MoWrite M5 查找状态（2880×1800，
1440×900 logical @2x）：加载检查入的 `fixtures/mooffice-mowrite-m5.docx`，
在工具栏打开“查找 ▲”，搜索 `MoOffice` 并从当前选区前进到第 7/10 个命中；
命中位于第 2 页真实表格 cell `tbl[1]/tr[2]/tc[1]`，画布显示蓝色 run 级
高亮，浮层显示“位置 7 / 10”“命中 7/10 · 第 2 页”、cell/段落地址与
可读范围说明。查找/替换/统计浮层不挤压纸张，右侧文本检查器仍显示真实
cell 段落/run。其他证据：
[替换与计数（2560×1600）](docs/images/mowrite-m5-replace-1280x800.png) ·
[完整 CJK 统计（2560×1600）](docs/images/mowrite-m5-stats-1280x800.png) ·
[720×480 窄窗口（1440×960）](docs/images/mowrite-m5-narrow-720x480.png)。
原始 JSON、尺寸/SHA-256/OCR/语义检查与已知 inspect-only 文本布局告警见
[`docs/evidence/mowrite-m5-screenshot-skia.json`](docs/evidence/mowrite-m5-screenshot-skia.json)、
[`docs/evidence/mowrite-m5-screenshot-checks.txt`](docs/evidence/mowrite-m5-screenshot-checks.txt)
与 [`docs/evidence/mowrite-m5.json`](docs/evidence/mowrite-m5.json)。

![MoSheet M1](docs/images/mosheet-m1.png)

上图为真实 offscreen Skia 渲染的 MoSheet M1：加载程序化 fixture
`fixtures/mooffice-sheet.xlsx`，显示规范化范围 `B2:D6`（`5×3`）、活动单元格
`B2` 边框、范围半透明高亮与行列头选中态；粗体/深蓝填充/居中中文表头、公式
列、30/24/28/34 pt 行高和 18/11/13/15 字符列宽均来自真实 XLSX。底部同时显示
格式工具栏、名称框/状态栏范围与“剪贴板 仅应用内”（offscreen 无窗口剪贴板上
下文）。截图由 `tools/screenshot_sheet_m1/` 通过公开 `Msg`/`update` 路径构造，
不使用占位图。

![MoSheet M2](docs/images/mosheet-m2.png)

上图为真实 offscreen Skia 渲染的 MoSheet M2：加载程序化 fixture
`fixtures/mooffice-sheet.xlsx`，切到 `计算` sheet（`2/3`），在 `D5` anchor
后用 Shift+方向键扩展到 `A3:D5`（`3×4`），活动单元格落回公式格 `A3`。
公式栏显示原始公式 `=SUM(A1:A2)`，网格同时显示新鲜计算值 `5`；`B1=A3*2`
与跨表 `汇总!B2='计算'!A3+1` 参与同一重算。网格可见 General、`1234.50`、
`12.34%`、`¥1,234.50`、`$1,234.50` 等数字格式结果，底部 3 个工作表标签
`M1 证据 / 计算 / 汇总` 与当前表状态、`重算 16/16 个公式 · 循环 1`、
`使用范围 A1:E7`、范围选择和 M1 的粗体/`#E2EFDA` 填充同时可见。截图由
`tools/screenshot_sheet_m2/` 通过公开 `Msg`/`update` 路径构造，不使用占位图。

![MoSheet M3](docs/images/mosheet-m3.png)

上图为真实 offscreen Skia 渲染的 MoSheet M3（2160×1440）：加载程序化 fixture
`fixtures/mooffice-sheet-m3.xlsx`，显示真实 chart part 解析出的
`双系列柱状图`（2 categories × 2 series，anchored E2）、条件格式面板与
`B2:C3` 选中范围（dataBar + 三色 colorScale）、图标集和 cellIs 填充/字体、
冻结 1 行 + 1 列的冻结线/冻结表头，以及底部状态栏的选区、dirty、
`图表 3 · 条件格式 4 · 冻结 1 行 / 1 列`、撤销/重做与缩放。截图由
`tools/screenshot_sheet_m3/` 通过公开 `Msg`/`update` 路径构造，renderer 只消费
`MoSheetChart`/`MoConditionalFormat`/`MoFreezePanes` DTO，不使用占位图。

### MoSlide M3

- **图表 DTO 与关系解析**：`engines/pptx/` 是唯一 import
  `moonbitlang/pptx`、`moonbitlang/chart`、`moonbitlang/notes` 与
  `pagelayout` 的包。打开 deck 时先由 slide shape 找到
  `GraphicFrameContent::ChartContent(rid)`，再通过该 slide part 的
  relationships 解析到 `ppt/charts/chartN.xml`，最后把 chart part 转成
  MoOffice-owned `MoChart`：`kind`（`Bar` / `Line` / `Pie` /
  `Unsupported`）、标题、categories、series（label + values）、shape frame、
  bar 方向、诊断与 part 名。app/editor/renderer 不接触 `Chart` 或
  `XmlElement`。
- **真实数据提取**：categories 与 values 同时支持 `<c:strLit>` /
  `<c:strCache>` / `<c:numLit>` / `<c:numCache>` 的 `<c:pt><c:v>`；
  `<c:strRef>` / `<c:numRef>` 优先读 cache。点按显式 `idx` 排序，稀疏 cache
  不会错位。只承诺 bar/line/pie；其他 chart 类型保留 shape frame 与原始
  part，显示“暂不支持此图表类型”的可读占位。chart part 缺失、关系断裂或
  XML 损坏时仍保留 frame 并在 DTO/状态栏显示诊断，不会让整份 deck 打开失败。
- **DTO-only 渲染**：`editors/moslide/chart_renderer.mbt` 只消费 `MoChart`。
  Bar 按 max value 归一化并支持多 series；Line 绘制折线 + 数据点；Pie 使用
  series[0] 的 values 绘制扇区；包含标题、坐标轴、网格、legend 与类别/数值
  文本。图表内容超出 frame 时 `push_clip`/`pop_clip` 裁剪，不画到幻灯片外。
  主画布、左侧缩略图与截图使用同一套 DTO 绘制路径；选中图表时复用普通
  shape 的 frame、8 个 handle、拖动/缩放/删除/复制/z-order 与 50 步 undo。
- **插入图表**：工具栏提供“插入柱图 / 插入折线 / 插入饼图”，分别使用内置
  bar/line/pie 示例数据。插入调用
  `Presentation::add_chart_mut(... embed_data=data)`，生成真实 chart part、
  关系、content type 与 `<p:graphicFrame>`，并附带与 DTO 一致的 embedded
  workbook；frame 默认居中、尺寸合理，插入后立即选中，可 undo/redo。
- **图表数据检查器**：右侧可折叠“图表数据”可编辑标题、categories、每个
  series 的 label/values，并支持增加/删除 category 与 series。非法数字和
  “至少一个系列”等错误在 UI 中可读地阻止提交，不修改文档；取消恢复原
  draft。提交后按当前 kind 重建真实 chart：
  删除旧 chart shape，在相同 frame 与 z-order 插入新 chart，并删除不再被
  引用的旧 chart part。重建会**重置图表样式**（PowerPoint 自定义样式/主题
  颜色不保留），这一限制在 UI 与本文档中明确显示；测试断言只存在一个可见
  图表，保存/重开后 categories、series label、values 与 frame 一致。
- **切换 DTO**：读取已有 `<p:transition>` 为 `MoTransition`，支持
  `NoTransition` / `Fade` / `Push` / `Wipe`、方向（Left/Right/Up/Down）、
  speed（Slow/Medium/Fast）与 auto-advance 秒数。其他 typed/unknown
  切换进入 `Unsupported(label)`，UI 显示“未识别切换”，不设置时不破坏原始
  XML。检查器只作用于 current slide，设置可 undo/redo，保存/重开后 typed
  transition 仍可读。M3 不播放动画。
- **演讲者备注 DTO**：通过 slide relationships 的
  `rt_notes_slide` 找到 notesSlide，读取 body 占位符的纯文本段落为
  `MoNotes`，不塞进 shape。右侧“备注”文本区支持多行输入、Enter 分段；
  `set_notes_mut` 写回并正确创建 notes master、notesSlide 与关系。切换
  slide/shape、保存前提交 pending 文本；备注编辑可 undo/redo，保存/重开后
  段落逐段一致。M3 只承诺纯文本，不承诺 notes 富文本/项目符号。
- **PDF 边界**：不含 graphic frame 的 deck 继续走 native
  `pagelayout` PDF 路径；检测到 chart 或 table 时在写出前返回精确
  `Unsupported`，状态栏显示“PDF 导出不支持图表/表格”，不会生成半截或空
  PDF。wasm-gc 保持同形 stub 与“PDF 导出仅 native”提示。
- **动画边界**：M3 未实现动画播放或完整时间线编辑；typed timeline 写出留到
  M4。回开既有 `<p:timing>` 只保留在 `Slide.extension`，不承诺再次编辑。

### MoSlide M2（回归保留）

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

### MoWrite M1

- **全篇分页**：`engines/docx/` 调用 `docx2html.read_docx_annotated` 读取
  mutation-safe 文档后，再调用 `pagelayout.docx.render_docx` 生成**全部**页面，
  不再只保留首页。`MoDocPage` 现在带有一基页码 `number`、页面宽高（pt）和
  `MoDocPageItem::{Text, Rect, Image, LineBreak, Unsupported}`；文本项同时保留
  页面坐标、字号、字体、粗/斜体、颜色以及回映到源段落/run 的
  `paragraph_index` / `run_index`。`MoDoc` 公开页数、当前页、段落数与
  `editable` 标记；段落地址仍是稳定的 `p[i]`，run 地址是 `p[i]/r[j]`。
- **页面导航与缓存失效**：左侧页面栏显示真实 `1..N` 页码并高亮当前页，点击
  页码切换；工具栏有上一页/下一页，画布支持 `PageUp`/`PageDown` 与滚轮滚动，
  `Ctrl/Cmd+滚轮` 缩放。页面切换、段落切换、格式命令和保存前都会先提交 pending
  run 编辑。页面模型按文档当前状态由 `pagelayout` 全篇生成；任何文本、格式、
  对齐、插入或删除命令都会通过 splice 重新 load 并重新分页，因此不存在编辑后
  仍使用旧页面的 stale cache，页面切换本身不重建文档或丢失编辑。
- **多 run 读取**：每个段落保留完整 run 序列、文本和格式子集（粗体、斜体、
  下划线、字号、字体族、颜色）以及段落左/中/右对齐。renderer 逐 run 使用自己的
  `MoDocTextItem` 样式绘制，混合字号、CJK、换行、段落间距和对齐来自真实
  `pagelayout` 坐标，不会把多个 run 静默合并成一个。
- **run 检查器与编辑**：点击画布段落/run 会选中具体 `p[i]/r[j]`；右侧可折叠
  “文本”检查器逐段列出段落与 run，显示地址、文本和格式，选中 run 后可编辑
  文本并应用 B/I/U、12/14/16 pt、三种颜色（字号命令本身接受 6–96 pt 并 clamp）。
  工具栏的 B/I/U、字号和颜色只作用于当前 run；段落左/中/右对齐只作用于当前段落。文本编辑即时预览，
  切换段落/页面/文档或保存前提交；编辑一个 run 不会重写其他 run。
- **格式写回边界**：粗体、斜体、下划线、颜色走上游
  `plan_docx_format` + `splice_docx`；上游 plan 不覆盖的 run 字号
  (`w:sz`/`w:szCs`) 和段落对齐 (`w:jc`) 由 `engines/docx/xml_patch.mbt` 做
  最小字节级 patch，只改目标标签，其他 XML 与 ZIP part 保持原字节。已知属性
  之外未知的 run/paragraph 属性尽量随 struct/字节保留；M1 只承诺 bold、italic、
  underline、font_size_pt、color 与 align 的保存回开，不声明完整 OOXML
  fidelity。字体族目前只读展示，不提供写回 UI。
- **段落操作**：`plan_docx_paragraph_insertion` 在当前段之后插入新段落，
  新段落有至少一个可编辑 CJK run，并继承当前段首个 run 的粗体/斜体/下划线；
  `plan_docx_paragraph_deletion` 删除当前段后选择原位置的下一个段落，若是最后
  一段则选择上一段；文档只剩一个段落时删除命令明确拒绝，不会变成零段落。
- **保存/重开**：所有编辑都经 splice 写回源 DOCX，保存前提交 pending edit，
  然后重新 `read_docx_annotated` + `render_docx`。adapter 与 app 测试覆盖
  3 页、3 run 中间 run 文本与格式、段落顺序、对齐、插入/删除后页数与 CJK
  文本保持；fixture 的两个真实 `<w:br w:type="page"/>` 保证页数不是由占位
  文本伪造。
- **历史**：文本、格式、对齐、插入和删除各自是一条命令；一次用户操作只 push
  一个字节快照，undo/redo 上限 50 步。切换页面/段落/文档、格式操作、插入/
  删除、保存、undo/redo 前均先安全提交 pending 编辑。
- **不做的范围**：M1 仍是 **run 级富文本**，不做跨 run 文本范围选择/格式化、
  段落合并、自动编号/项目符号、表格/图片/页眉页脚/脚注/评论/公式编辑；遇到
  `pagelayout` 不支持的页面项只绘制真实几何占位框或可读诊断，不伪造内容。

### MoWrite M5

- **API spike 结论**：现有 `MoDocParagraph.plain_text` 与逐 run 文本可稳定
  组成段落搜索源，`p[i]/r[j]`、`tbl[i]/tr[j]/tc[k]/p[k]/r[k]` 地址来自
  mutation-safe annotated DTO；`replace_run_text` 的 source-pinned splice
  能保留未编辑 run 属性、表格结构、分页、页眉页脚页面设置与其他 ZIP
  part。`MoDocParagraph` 只直接知道首所在页，因此跨页命中需要查
  `MoDocPage.items` 中真实 `MoDocTextItem` 的段落/run 回映；若页面上尚未
  出现该 run，则退回段落首页。文本偏移全部使用 Unicode 标量索引，不在
  UTF-8 byte 上切片。
- **MoOffice-owned DTO**：`engines/docx/types.mbt` 新增
  `MoWriteFindScope`、`MoWriteFindOptions`、`MoWriteFindHit`、
  `MoWriteFindSummary` 与 `MoWriteTextStats`。hit 同时包含稳定段落/cell
  地址、run 范围、Unicode 标量起止、页索引、表格/行列、可否替换与诊断；
  app/editors 不接触 `docx2html`/`pagelayout`/OOXML 类型。
- **查找**：默认只读搜索正文段落与表格 cell，不触碰页眉页脚；表格默认
  包含，可显式排除。顺序固定为 annotated 文档顺序（正文段落顺序、段落内
  run 顺序、表格行优先 cell 顺序），从当前选区开始下一处/上一处，末尾
  wrap。匹配大小写开关在开启时按 code point 精确比较，关闭时做 ASCII
  大小写折叠；整词对纯 ASCII 字母/数字/下划线使用 ASCII 词边界，CJK
  无空格边界明确按子串规则，测试固定该行为。公式、页眉页脚、文本框不在
  正文查找范围，UI 中直接说明。
- **命中导航与高亮**：命中页取首受影响 run 的实际渲染页，无法定位时退回
  段落首页；下一处/上一处会同步 `page_index`、段落/cell 选择、滚动偏移与
  可见高亮。高亮按命中覆盖的 run 范围绘制，位置来自真实页面 `text_rect`，
  不是按字符伪造 overlay。没有命中时显示“未找到匹配内容”；选区范围为
  空时显示可恢复的中文提示。`Ctrl/Cmd+F` 打开查找面板，查找、跳转、
  高亮和字数统计都不修改文档、dirty 或 undo。
- **替换**：替换当前与替换全部都只写命中段落/cell 的真实 run 文本；
  未命中段落、表格结构、分页、页眉页脚、页面设置与其他 ZIP part 保持
  不变。跨 run 命中保留首个受影响 run 的格式，后续被覆盖 run 的容器保留
  但文本清空，这是明确的可保留/丢失边界；UI/README 不宣称跨 run 字符级
  格式重建。替换全部在 app 边界是原子的：只有所有 splice 成功后才发布
  新 `MoDoc`，失败保留原文档并显示错误；替换当前/全部各 push 一个 50 步
  有界 undo 快照，重复/空操作不增长历史。
- **字数统计与页码导航**：`MoWriteTextStats` 由引擎在实际 load/reflow 时
  计算，覆盖正文与表格 cell，排除页眉页脚、不可见 XML 字段与 furniture；
  `characters == unicode_scalars`，CJK 汉字范围为 `3400-4DBF`、
  `4E00-9FFF`、`F900-FAFF`、`20000-2EBEF`；每个汉字计一个 word unit，
  连续 ASCII 字母/数字/下划线计一个 word。状态栏在 720 宽显示
  `字/汉/页` 紧凑摘要，完整统计在可展开面板中显示字符、汉字、词/标量、
  段落、表格、页数。页码输入与上一页/下一页使用现有页面选择命令，跨页
  查找自动同步当前页与选中段落/cell；编辑/替换后 DTO 重新 load，统计实时
  刷新，保存/重开一致。
- **UI 与历史**：工具栏“查找”“字数”打开浮层/滚动面板，默认关闭；面板
  不挤压纸张，窄窗口在自身滚动区内收纳。按钮绑定真实 `Msg`，禁用状态与
  诊断复用统一 tokens/控件高度；状态栏保持页/选区/保存/缩放与 M5 摘要。
  MoWrite M5 状态只存在 `WriteState`，不进入 MoSlide/MoSheet；切换页面、
  cell 或文档仍按既有 pending-edit 规则提交。
- **Fixture 与证据**：`fixtures/mooffice-mowrite-m5.docx` 是检查入的真实
  DOCX，3 页，含中英文/CJK、大小写/整词/子串场景、emoji、正文与表格
  同一搜索词、跨段落重复词、M3 六条页眉页脚 story、A4 portrait、两个
  显式分页符与保留的 4×4 表格结构。fixture 统计固定为
  `字符 445 / 汉字 220 / 词 245 / 段落 25 / 表格 1 / 页 3`。
  四张真实 offscreen Skia 截图（`renderer=skia`、截图工具
  `diagnostics=[]`）分别覆盖查找/跨页表格命中、替换计数、完整统计与
  720×480 紧凑状态，尺寸与 SHA-256 见
  `docs/evidence/mowrite-m5.json` 与
  `docs/evidence/mowrite-m5-screenshot-checks.txt`。`moui agent inspect`
  在 stats/narrow 状态另有一条 Skia text-layout warning，检查记录中如实
  标注，不把它伪报成无诊断。
- **测试与限制**：M5 引擎/app 测试覆盖下一处/上一处/wrap、大小写/整词/
  CJK 规则、正文与表格顺序、跨页页映射、替换当前/全部计数、重复/未匹配、
  save/reopen 与 run 格式保留、失败无半截文档、50 步边界、CJK/emoji
  字符边界、表格/页眉页脚/页面设置不回归、统计更新与重开、页码跳转与
  滚动可见区。完整八包 native 门禁为 **324 passed / 0 failed**。
  已知限制：不做正则/跨文档搜索、公式/页眉页脚/文本框正文搜索、批注/
  修订/协作；wasm-gc 下搜索/统计保持同形只读 stub，DOCX
  替换与保存明确 native-only；跨 run 替换只保留首 run 格式，高亮为 run
  粒度。M5 不修改 MoSlide/MoSheet DTO 或引擎。

MoWrite M5 本地门禁：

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

### MoWrite M4

- **真实表格 DTO 与寻址**：`engines/docx/` 在 M2 `Table`/`TableRow`/
  `TableCell` 注解基础上解析目标 `w:tbl` XML，公开 MoOffice-owned
  `MoDocTable`：稳定 `id`/`address`、rows/columns、`grid_widths_pt`、
  `row_items`、cells、`has_merged_cells`、`merged_cell_count`、
  `nested_table_count`、`editable` 与逐表诊断。每行带 `height_pt`/
  `height_rule`/`is_header`/cells/诊断；每个 cell 带 row/col、可编辑
  `tbl[i]/tr[j]/tc[k]` 地址、`grid_span`/`row_span`/`vmerge`、covered/
  origin、`merged`、边框、底纹、水平/垂直对齐、真实页面矩形、
  paragraph/run 地址与只读原因。列宽/行高来自 `w:tblGrid`/`w:trHeight`
  和 `pagelayout` 的 `Table`/`PlacedCell`，不使用等宽假网格。
- **covered cell 与坏表格**：竖合并 continuation 记为 covered 并回指
  origin；renderer 与命中只绘制/选择 origin，covered cell 不重复绘制
  文本或边框。选择 covered cell 时会解析到 origin。列数/gridSpan
  continuation 不一致、嵌套表格或非矩形合并保留可渲染部分与中文诊断，
  整份文档仍能打开；这类表格 `editable=false`，结构/格式编辑明确拒绝。
- **结构命令**：`insert_table_row`/`delete_table_row` 支持当前行上方/
  下方插入与删除，`insert_table_column`/`delete_table_column` 支持当前列
  左侧/右侧插入与删除；至少允许删除非最后一行/列，最后一行/列可读拒绝。
  新 cell 是合法空 `w:tc`（含默认空段落），插入/删除会同步更新
  `w:tblGrid`、每行 grid 跨度、`w:gridSpan`、`w:vMerge`、covered/origin
  和 cell 地址；插入行穿过竖合并会扩展 rowSpan，删除合并 origin 行会把
  下一行提升为合法 `vMerge restart`，删除列会收缩合并跨度，不留悬空网格。
- **列宽与行高**：`set_table_column_width` 同时更新
  `w:tblGrid/w:gridCol`、每行相关 `w:tcW`、`w:tblW` 与 fixed
  `w:tblLayout`；合并 cell 的 `tcW` 是其跨列宽度之和。
  `set_table_row_height` 写 `w:trHeight` 与 `w:hRule`，支持 Auto/AtLeast。
  非正/超大列宽、负/非有限/超大行高返回可读拒绝且不写 history。
  `pagelayout@0.8.5` 会忽略 `hRule=exact`，因此 Exact 明确返回
  `Unsupported`，UI 中“固定”按钮 disabled 并显示原因；fixture 使用
  AtLeast，round-trip 只承诺实际可排版的行高规则。
- **合并/拆分**：`merge_table_cells` 只接受矩形范围，非矩形选择、单 cell
  与与非矩形既有合并冲突均返回可读错误且不修改文档。合并写真实
  `w:gridSpan` + `w:vMerge restart`/continuation；内容策略显式可选
  `KeepOrigin`（仅保留左上文本）或 `AppendText`（保留左上并把其他非空
  cell 段落追加到 origin），UI 在合并前显示策略，避免无提示丢文本。
  `split_table_cell` 把合并 cell 还原为 1×1 网格，origin 文本留在左上，
  其余新 cell 为空，并清理 continuation 与 merge 标记。
  `replace_cell_run_text` 对 covered cell 明确拒绝，保证只写 origin。
- **单元格格式**：`set_table_cell_shading` 写 solid `w:shd` 并支持清除；
  `set_table_cell_borders` 对四边分别 Set/Clear/Keep，写单线
  `w:tcBorders`，支持四边清除；水平对齐写段落 `w:jc`，垂直对齐写
  `w:vAlign`，支持左/中/右与上/中/下。每次写回后立即重新 load 读回比对，
  不一致返回 `EditFailed`，不把未写入说成成功。复杂/主题边框与未知样式
  保留原 XML、UI 明确只读提示。
- **splice 保存与二次保存**：所有 M4 命令只替换目标 `w:tbl` 的字节区间，
  经 source-pinned `@splice.SplicePlan` 写回主文档 part。测试在编辑前
  注入未知 `customXml/...` part，再执行增删列/行、列宽、行高、合并、
  底纹、边框、对齐并保存/重开，断言除 `word/document.xml` 外所有 ZIP part
  逐字节一致、未知 part 内容保持、两张 M2 图片仍可渲染、六条 M3
  header/footer story、两个显式分页符与 A4 portrait 页面设置不变；第二次
  save/reopen 后结构、尺寸、格式、文本仍逐项一致。
- **undo/redo 与 pending edit**：行列增删、列宽、行高、合并、拆分、
  底纹、边框、对齐各为一条命令，进入与 M1-M3 共用的 50 步有界历史；
  55 次 M4 修改后只保留 50 个快照。切换表格/cell/页面、应用结构/格式
  命令与保存前都会先提交 pending CJK run 编辑；撤销/重做前也先提交。
- **native PDF 与 fixture**：`MoDoc::export_pdf` 继续从当前内存 DOCX 经
  `@pagelayout.docx.render_docx` + `@pagelayout.pdf.render_pdf` 导出。
  `tools/mowrite_m4_pdf_export/` 对检查入 fixture 执行真实 append 合并、
  绿色底纹、128 pt 列宽与 48 pt atLeast 行高，保存/重开两次后导出
  `docs/evidence/mowrite-m4.pdf`：`pdfinfo` 为 3 页 A4
  595.3×841.9 pts，`pdftotext` 可见合并后的 `项目 A`/`负责人：张伟` 与
  表头文本，`pdfimages` 列出真实 240×135 PNG/JPEG，`pdftoppm` 第 3 页
  像素包含更新后的表格边框、合并 cell 底纹与列宽/行高几何。
  `fixtures/mooffice-mowrite-m4.docx` 是 4×4 CJK 表格（已有 2 列表头
  合并、2 行竖合并、122/108/122/108 pt 列宽、30 pt 表头行、底纹/边框/
  对齐）、M2 PNG/JPEG、M3 三种 header/footer、两个显式分页符与 A4
  portrait 的多页 fixture；生成器在 `tools/docx_fixture/`，产物为真实
  检入 DOCX，不是 DTO-only 假数据。
- **UI 与截图**：MoWrite 顶部有“表格结构”“单元格格式”两个入口，右侧
  304 pt 折叠面板不挤压页面；结构面板显示表格 `4×4`、合并数、cell 行列/
  跨度、当前列宽/行高与 pt/cm 输入，格式面板显示底纹、四边边框和水平/
  垂直对齐。不可用按钮 disabled 并显示只读/native-only 原因；状态栏显示
  当前页/总页数、dirty、表格/cell、`4x4`、`merged N`、诊断与 PDF 状态。
  `tools/screenshot_mowrite_m4/` 通过公开 `Msg`/`update` 加载 fixture、
  选中 `tbl[1]/tr[3]/tc[3]` 并展开两个面板，生成 2160×1440
  `docs/images/mowrite-m4.png`：renderer=`skia`、diagnostics=`[]`、
  SHA-256 `ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`。
- **不做的范围**：M4 不编辑嵌套表格结构、非矩形 merge、复杂/主题边框、
  斜线、单元格内图表/公式/表单域、图片插入/替换/裁剪、脚注/尾注、分栏、
  多节页面设置、复杂页眉页脚域或跨文档复制；遇到上述内容保留原 XML、
  可读诊断与 disabled UI，不伪装成功。

### MoWrite M3

- **页眉页脚 DTO 与关系映射**：`engines/docx/` 同时读取
  `@pagelayout/docx::read_docx` 的 `DocxDocument.furniture`、
  `furniture_refs`、`section` 与 `unsupported`，以及 `docx2html` 注解结果
  的 final section refs。默认、首页、偶数页的 header/footer 共六条 story
  映射为 MoOffice-owned `MoHeaderFooter`：`kind`（Header/Footer）、
  `variant`（Default/First/Even）、逐段纯文本 `paragraphs`、`present` 与
  可空 `diagnostic`。页眉页脚不进入正文 paragraph 列表；没有引用时
  `present=false`，UI 显示“当前文档无页眉/页脚”，不以空字符串伪装存在。
  `titlePage`/`evenAndOdd` 来自 `PageFurniture`，first/even story 已定义
  但缺少对应开关时保留 `present=true` 与可读 diagnostic。
- **每页 furniture 渲染**：`@pagelayout/docx::render_docx(Bytes)` 把
  header/footer 渲染进 `PageModel` 每页 items；适配器把 furniture text/
  table/image 与正文一起放入 `MoDocPage.items`。默认页眉页脚每页显示；
  `titlePage` 时首页使用 first story；`evenAndOdd` 时偶数页使用 even
  story，其他页使用 default。页眉/页脚位于正文内容区之外，不与正文重叠；
  story 内图片/表格保留真实像素/几何但不要求 M3 编辑。fixture builder
  逐页断言 `MoOffice 首页机密`/`MoOffice 偶数页机密`/`MoOffice 机密`
  与对应 footer 存在于 page model，缺页会报具体页/变体。
- **编辑与写回**：右侧折叠“页眉页脚”面板可切换 Header/Footer 与
  Default/First/Even；默认 story 支持多行纯文本编辑，首页/偶数变体至少
  可读、可渲染，存在且可编辑时走同一 round-trip。输入空文本表示清空该
  story 文本；不存在的 story 编辑按钮 disabled 并显示原因。写回只修改
  对应 `word/header*.xml` / `word/footer*.xml` target 段落的 `w:t`：
  第一个 text node 写入目标文本，其余 text node 清空，保留其他段落、
  首 run 格式、图片、表格、关系和未知 part；M3 不删除/新增 story 段落，
  提交段数必须与现有 story 一致。修改后立即重新 load 并逐段读回校验，
  不一致返回 `EditFailed`。编辑可 undo/redo，保存/重开后文本逐段一致。
- **显式分页符 DTO**：`MoPageBreak` 暴露 `paragraph_index`、稳定
  `anchor_address`、同段内 `ordinal` 与 `kind: Explicit`。读取只扫描正文
  段落内真实的 `<w:br w:type="page"/>`，忽略不同名的
  `w:lastRenderedPageBreak` 渲染缓存；pagelayout 自动分页不产生可删除
  DTO，也不会伪装成空段落。工具栏“插入分页符”在当前段落后插入
  `<w:r><w:br w:type="page"/></w:r>`；“删除分页符”删除选中 break（或
  当前段末尾 break），内容回流到上一页。插入/删除各是一条 50 步有界
  undo/redo 命令，保存/重开后 break 数与页数一致；break 不渲染为可见
  字符，且不与 M2 表格/图片/段落 splice 路径冲突。
- **单节页面设置**：`MoPageSetup` 读取 final `w:sectPr` 为 paper
  （A4/Letter/Custom）、orientation（Portrait/Landscape）、page width/
  height、四边 margin 与 header/footer distance（pt）。A4/Letter 按
  twip/point 容差识别，portrait/landscape 由宽高关系判断。页面设置面板
  提供 A4/Letter、纵向/横向与上/下/左/右/header/footer pt 输入；非法值
  可读拒绝。写回通过 `patch_page_setup_bytes` 只更新目标 `w:pgSz` 与
  `w:pgMar`，保留 columns、docGrid、header/footer refs 等其他 sectPr
  子元素；修改立即重新 load/分页，可 undo/redo，保存/重开后数值与方向
  逐项一致。多 section 文档 `multi_section=true`、UI disabled、所有原
  `sectPr` 原样保留，不静默只改第一节。
- **损坏 story 降级**：header/footer part 损坏时，engine 用只清理
  `word/header*.xml` / `word/footer*.xml` 的临时 archive 重新 layout，
  正文仍正常渲染/打开；DTO 与状态栏显示可读 diagnostic，
  `furniture_degraded=true`，编辑入口 disabled，不把整份文档判为打开失败，
  也不在保存时丢原 part。
- **PDF furniture 回归**：`MoDoc::export_pdf` 继续从当前内存 DOCX 走
  native `render_docx` + `render_pdf`。M3 证据先 load 检查入的 fixture、
  save、reopen，再导出 `docs/evidence/mowrite-m3.pdf`：`pdfinfo` 为
  3 页、595.3×841.9 pts A4 portrait；`pdftotext` 每页分别包含首页/
  偶数页/默认 header+footer；`pdfimages`/`pdftoppm` 证明第 3 页真实
  PNG/JPEG 与表格仍渲染。同一工具再应用 Letter Landscape + 54 pt
  margins + 24 pt header/footer，导出
  `docs/evidence/mowrite-m3-letter-landscape.pdf`，`pdfinfo` 为
  792×612 pts 且 header/footer 文本仍在。wasm-gc 保持同形
  `docx_stub`，PDF 明确 native-only。
- **不做的范围**：M3 不承诺脚注/尾注、分栏、多节页面设置/分节符编辑、
  页眉页脚富文本/页码域/目录域/表格编辑，也不从不存在的 story 新建
  part；不提供打印、协作或实时预览。`pagelayout` README
  明确的 footnotes/endnotes、columns 与多节 paragraph section geometry
  限制继续存在。

### MoWrite M2

- **表格 DTO 与真实几何**：`engines/docx/` 现在从
  `read_docx_annotated` 读取 `Table`/`TableRow`/`TableCell`，为每个 cell 生成
  MoOffice-owned `MoDocTable`/`MoDocTableCell`：3×3 行列数、稳定地址
  `tbl[1]/tr[2]/tc[2]`、grid span/合并标记、边框、shading、cell 内段落/run
  地址（`.../p[1]/r[1]`）、是否可编辑与只读原因。cell 矩形/行高/列宽来自
  `@pagelayout.docx` 的 `Table`/`layout_table`（`TableLayoutResult` /
  `PlacedCell`），不是等宽假网格；页面模型新增
  `MoDocPageItem::Table`，表格可落在任意页（fixture 在第 3 页）。M1 的
  `Text`/`Rect`/`LineBreak` 变体保持兼容。
- **单元格命中/选择/编辑**：`editors/mowrite/` 的 `hit_test_cell` 用真实 cell
  矩形命中；点击 cell 选中其首个段落/run，右侧“文本”检查器显示 cell 地址、
  行列、只读/合并诊断和 cell 内 run 列表。文本编辑复用 M1 的 run splice：
  `plan_run_text_replacement` + `splice_docx`，保存只替换当前 cell 的 run 文本，
  保留表格结构、其他 cell、边框、列宽和未知 OOXML；格式复用 M1 的
  `format_run`/`plan_docx_format`。cell 文本编辑和格式各作为一条 undo/redo
  命令，50 步有界。`insert_paragraph_after`/`delete_paragraph` 对 `tbl[...]`
  地址明确返回 `Unsupported`，M2 不新增/删除行列或合并/拆分 cell。
- **内嵌 PNG/JPEG**：adapter 从 DOCX OPC `word/media/*` 与
  `word/_rels/document.xml.rels` 读取 media part 原始 bytes、MIME、关系 id、
  像素尺寸（PNG IHDR / JPEG SOF），并由 `pagelayout` page model 的
  `ImageItem` 提供显示 frame。DTO `MoDocImageItem` 暴露 bytes、MIME、
  pixel width/height、frame、relationship id、part name 与 `renderable`；
  renderer 直接以 data URI 绘制真实像素，未知格式保留 bytes 并显示可读诊断，
  不画假图。fixture 含一张真实 PNG 和一张真实 JPEG（各 240×135，
  6269/2982 bytes）。保存/重开未编辑图片时 media part 与 relationship
  逐字节保留；M2 不插入/替换/裁剪图片。
- **真实 PDF 导出**：`engines/docx/` 暴露 `MoDoc::export_pdf`：先取当前内存
  DOCX bytes（包含未保存的 run/cell 编辑），再
  `@pagelayout.docx.render_docx` + `@pagelayout.pdf.render_pdf`，返回
  `MoDocPdfResult{bytes, pages, font_substitutions}`。app 的“导出 PDF”默认写
  源文件旁的 `mowrite-demo.pdf`，demo 写当前目录；状态栏显示路径、页数、字节
  数，失败保留上游可读错误且不写半截文件。导出不改变 dirty 状态。
- **native-only seam**：docx native target 走真实 pagelayout PDF；
  `engines/docx_stub/` 为 wasm-gc 提供同形 DTO/API，`pdf_available()=false`，
  `export_pdf` 返回 `NativeOnly("PDF 导出仅 native...")`。wasm 预览的工具栏
  显示“PDF 仅 native”，状态栏明确“PDF 导出仅 native”，不会假装成功。
- **不做的范围**：M2 只承诺 fixture 覆盖的 3×3 表格、PNG/JPEG 与全篇 PDF；
  不做新增/删除行列、合并/拆分 cell、列宽/行高编辑、表格样式设计、图片
  插入/替换/裁剪/浮动定位、SVG/GIF、页眉页脚/脚注/批注/公式/图表编辑、
  连续多页滚动/跨页选择/打印/协作/实时预览；也不声明完整
  DOCX/PDF fidelity。合并 cell 只提供 `pagelayout` 只读几何并在 UI 标注，
  拒绝编辑。M2 范围内的页眉页脚限制已被 M3 的纯文本 story 读取/编辑与
  单节页面设置取代；脚注/批注/公式/图表仍不在范围内。

### MoWrite M0（回归保留）

- 可从 CLI 参数打开 `.docx`，也可加载内置演示或使用原生打开对话框；原生
  平台入口读取文件字节并注入 app，app 按扩展名选择 MoWrite。保存写回来源
  路径；内置演示写入当前目录的 `mowrite-demo-edited.docx`。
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

### MoSheet M5

![MoSheet M5](docs/images/mosheet-m5.png)

上图为真实 offscreen Skia 渲染的 MoSheet M5（2160×1440）：加载
`fixtures/mooffice-sheet-m5.xlsx` 的第 6 个工作表，先对真实 `A1:D5` CJK
纯值表按 B 列升序排序，再查找 `苹果派` 并在 F6 命中，随后按 A 列保持
`华东`、隐藏其余 3 行并展开筛选下拉。截图同时显示查找替换与替换目标、
排序 key/方向、筛选列/活动状态/隐藏行数、真实 CJK 表格、公式 `ALPHA`
和完整状态栏。原始 JSON 见
[`docs/evidence/mosheet-m5-screenshot-skia.json`](docs/evidence/mosheet-m5-screenshot-skia.json)，
尺寸/SHA-256/像素/OCR/命令检查见
[`docs/evidence/mosheet-m5-screenshot-checks.txt`](docs/evidence/mosheet-m5-screenshot-checks.txt)，
交付证据见 [`docs/evidence/mosheet-m5.json`](docs/evidence/mosheet-m5.json)。

- **API spike 与唯一上游边界**：`engines/xlsx/` 仍是唯一 import
  `moonbitlang/mbtexcel@0.4.1` 与 `@mbtexcel/inspect` 的包；M5 新增的
  `MoFindOptions`、`MoFindResult`、`MoReplaceSummary`、`MoSortSpec`、
  `MoFilterValue` 与 `MoFilterState` 全部是 MoOffice-owned DTO，app/editors
  不接触上游 cell/style/row 类型。已确认 `used_range`、`cell_at`、
  `cell.edit_text()`、`set_cell_value`、`get_cell_style` 与
  `Worksheet::set_cell_style` 可稳定读取/写回；替换后通过
  `refresh_sheet` + `recalculate_all` 刷新公式显示，不保留旧 cached value。
- **查找**：默认搜索显示文本（`formatted_display`），启用“含公式”后同时
  搜索原始公式文本；`MoFindResult` 分开保存 `match_text`、`display_text`
  与 `formula_text`。查找范围为当前表 used range 或当前矩形选区；从 active
  cell 起按行优先查找，末尾 wrap 到起点，“下一处/上一处”都有真实结果。
  支持大小写开关、整格匹配、选区/当前表范围；搜索本身不修改文档、dirty 或
  历史。Ctrl/Cmd+F 打开查找替换面板；无匹配显示中文提示。
- **替换**：普通文本/数值/布尔 cell 写回替换结果；原 cell 是数值且替换
  文本可解析为数值时保持数值类型，否则按文本写入。公式 cell 默认跳过；
  只有启用“含公式”、替换值为以 `=` 开头的合法公式且原始公式文本确实
  包含查找内容时才改公式，否则保留原公式并显示“公式单元格未修改”诊断。
  `set_cell_value` 写入后保留原 style id/数字格式/验证/批注，测试覆盖
  `B2` 的 `Fixed2`、批注和 `D4:E5` 验证；替换一个/全部各一个 undo 快照，
  面板和状态栏显示替换/跳过计数，保存/重开后结果保持。替换全部为同步
  命令，结果以计数/诊断返回；M5 不提供逐格进度条。
- **矩形排序**：工具栏“排序”面板对当前选区选择 key 列、升/降序与
  “有表头/无表头”；首行表头保持不动。排序搬移 typed value、style id 和
  数字格式（包括空白 cell），比较顺序是数值→文本→布尔→空白升序，降序
  反转；同值以原始行号 tie-break，稳定保持原顺序。M5 只承诺纯值矩形
  区域：范围含公式、合并单元格、数据验证或批注时在写入前可读拒绝，
  不静默搬错结构；单行/单列、越界和 key 列不在范围内也给出中文错误。
  一次排序一个 undo 快照，保存/重开后顺序、值、样式和数字格式保持。
- **表头视图筛选**：选中至少 2 行的矩形区域后打开“筛选”；首行作为
  表头，按当前列读取唯一显示值/出现次数（文本/数值/布尔/空白），默认
  全选。应用后只隐藏不匹配数据行，表头始终可见；点选、键盘上下移动、
  查找和替换都会跳过隐藏行。查找命中隐藏行时固定行为是“清除筛选并
  跳转”，状态栏明确提示。筛选只保存在 `SheetM5State` 视图字段，不进入
  文档、dirty、undo 或 XLSX hidden/autoFilter；清除、切换列/范围、切换
  sheet、切换文档/重新打开都会清除旧视图状态。
- **命令、历史与保存**：`Sheet*` M5 `Msg` 经 app 更新 workbook；替换和
  排序都使用 `push_bounded` 的 50 步历史，一次用户操作只生成一个快照。
  筛选应用/清除和查找本身不 push 历史；替换后若筛选仍活动会重建
  matching/hidden 行，避免旧视图留下已不匹配的可见行。保存仍由
  `MoWorkbook::save` 负责，不重建 workbook；M2/M3/M4 的公式、数字格式、
  工作表、图表、条件格式、冻结、合并、验证和批注回归保留。
- **Fixture 与证据**：`fixtures/mooffice-sheet-m5.xlsx` 有 6 个 sheet，
  当前活动 sheet 为 `M5 查找排序筛选`。`A1:D5` 为 CJK/数字/布尔/空白混合
  纯值表；`F1:H6` 含 `Alpha`/`alpha`/`Apple pie`/`苹果派` 和 `H6`
  `=UPPER(F2)` 公式；同一 workbook 保留 M3 chart/CF/freeze 与 M4
  merge/validation/comment。`tools/screenshot_mosheet_m5/` 通过公开
  `Msg`/`update` 构造截图状态，不使用占位图。M5 测试覆盖查找大小写/
  整格/范围/公式、替换类型公式跳过与合法公式重算、排序升/降序/CJK/
  布尔/空白稳定、结构拒绝、筛选隐藏行隔离、保存重开、50 步历史和
  M2/M3/M4 回归；native 门禁为 324/324。
- **wasm-gc**：`engines/xlsx_stub/` 同步 M5 DTO/API 形状；
  `find_all`/`find_next`/`find_previous`/`replace_at`/`replace_all`/
  `sort_range`/`filter_values`/`build_filter_state` 在 wasm-gc 下明确
  返回 native-only，不伪装 XLSX I/O。

MoSheet M5 已知限制：筛选为当前会话视图，不写回 `autoFilter`/hidden 行，
关闭后不会持久化；排序只接受纯值矩形范围，不翻译相对公式引用，也不
支持合并/验证/批注结构排序；替换公式只接受合法公式文本，普通文本替换
不会把公式缓存值伪装成公式；不提供打印、协作、实时预览
或逐格替换进度条。无匹配、范围/公式/合并/验证/批注拒绝和 wasm-gc
边界都在 UI/README 中显示可读中文诊断。

### MoSheet M4

![MoSheet M4](docs/images/mosheet-m4.png)

上图为真实 offscreen Skia 渲染的 MoSheet M4（2160×1440）：加载
`fixtures/mooffice-sheet-m4.xlsx` 的第 5 个工作表，显示 `A1:C1` 真实合并标题
（CJK origin 文本只绘制一次、跨三列居中）、`A4:B4` 选中范围、真实
`B4:B6` inline list 验证标记、`A4` 与 `C4` 两个批注（C4 右上角红色三角）、
右侧同时展开的数据验证与批注面板，以及底部状态栏的
`合并1 验证3 批注2`、选区、dirty、选中 cell 验证/批注、M3 chart/CF/freeze
与撤销/重做。截图由 `tools/screenshot_sheet_m4/` 通过公开 `Msg`/`update`
路径构造，renderer 只消费 MoOffice DTO，不使用占位图或假数据。原始 JSON 见
[`docs/evidence/mosheet-m4-screenshot-skia.json`](docs/evidence/mosheet-m4-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`docs/evidence/mosheet-m4-screenshot-checks.txt`](docs/evidence/mosheet-m4-screenshot-checks.txt)。

- **唯一上游边界**：`engines/xlsx/` 仍是唯一 import
  `moonbitlang/mbtexcel@0.4.1` 与 `@mbtexcel/inspect` 的包。M4 新增的
  `MoMergedRange`、`MoDataValidation`、`MoCellComment` 全部是
  MoOffice-owned DTO；app/editors 不接触上游 `MergeCell`、
  `DataValidation`、`Comment` 或 XML 类型。engine 暴露
  `merge_range` / `unmerge_range` / `apply_list_validation` /
  `clear_list_validations` / `add_cell_comment` /
  `replace_cell_comment` / `delete_cell_comment`；`engines/xlsx_stub/`
  保留同形 DTO/API，但 wasm-gc 下所有 M4 修改明确返回 native-only 错误。
- **合并读取**：每个 worksheet 从 `Worksheet::get_merge_cells()` 读取真实
  `mergeCell@ref` 列表，并用 `get_merge_cells_info(..., without_values=false)`
  读取 origin 值；解析为 `MoMergedRange`（sheet id/name、start/end
  row/col、可选 origin 文本、原始 `source_range`）。无法解析或与另一条
  merge 重叠/嵌套的源范围保留原始 XML 与可读 diagnostic，只读显示，不
  被 `get_merge_cells_info` 的 union 行为静默拍平。正常矩形 merge 的
  origin 文本同时参与渲染并作为保存/重开证据。
- **DTO-only 合并渲染**：`editors/mosheet/grid_m4.mbt` 只消费
  `MoMergedRange`；合并矩形由 `cell_rect_frozen` 的 origin/end 坐标合成，
  origin cell 的填充、条件格式与粗体文本绘制到整个矩形，文本水平/垂直
  居中。covered cell 提前返回，不重复画文本、批注/验证标记、光标或内部
  网格线；矩形只在右/下边画外边界。冻结列/行、滚动、zoom、选区 overlay
  与 M3 chart anchor 继续使用同一 frozen metrics，因此合并不会移动 chart、
  清除条件格式或改变冻结状态。
- **合并命中与编辑**：点击合并区域内任意 cell 会选中整个矩形，active cell
  规范化到 origin；开始编辑也落在 origin，covered cell 明确只读。合并只
  接受当前非单 cell 矩形选区；与已有 merge 相交时拒绝并报告冲突范围；若
  除左上角外覆盖 cell 有非空值则拒绝并提示先清空，避免静默丢数据。取消
  合并要求选区完整覆盖已有 merge（部分相交拒绝），并在隐藏 covered cell
  仍有内容时拒绝暴露。`merge_cells` / `unmerge_cells` 写回真实 worksheet；
  合并保留 origin 文本，取消后 covered 为空，公式结果、CF、图表与批注不被
  合并/取消静默删除。
- **列表验证读取**：`get_data_validations(sheet)` 的规则映射为
  `MoDataValidation`：sqref/range、`List`/`Unsupported`、inline items、
  allow_blank、show_drop_down、prompt/error 与 diagnostic。只有
  `formula1` 为 `"A,B,C"` 或等价 quoted inline list 时解析为 List；
  range/命名范围、非 List 类型与其他不可解析公式保留原始规则并标为
  Unsupported，不丢弃。多条 sqref 全部解析并只在各自范围内生效。
  有规则的 origin cell 在右下角画小型标记，选中时面板显示 items 与
  allow_blank；合并 cell 的验证只按 origin 显示，covered cell 不重复。
- **应用、清除与提交校验**：右侧“数据验证”面板接受逗号/中文逗号/换行
  分隔的逐项输入和 allow_blank。空项、重复项、空列表可读拒绝；应用前
  保存快照，`add_data_validation_list` 后 engine 会重新读取并验证该范围
  确有同 items/allow_blank 的 inline list，否则报告上游未保留而不是假成功。
  同 range 新规则按上游行为追加，状态栏明确提示；清除只删除与当前选中
  矩形重叠的列表规则，其他 range 保留；若选区与 Unsupported 规则重叠则
  拒绝清除以保留原始规则。cell 提交按 display 值校验：空值按
  allow_blank 接受/拒绝，非列表值拒绝并恢复原 cell、保留草稿并显示
  “值必须在列表中”；公式结果按新鲜 display 值校验，不误判公式文本。
- **批注读取与渲染**：`get_comments(sheet)` 的 classic comment 映射为
  `MoCellComment`（cell 地址、author、text、可空 width/height、
  diagnostic），多段文本保留换行。地址损坏的批注保留 raw cell_ref 并显示
  诊断，不影响整个 sheet。有批注的 cell 在右上角画红色三角；选中时右侧
  “批注”面板显示 author/text，且不遮挡 cell 文本/公式/条件格式。合并
  cell 上的批注按 origin 处理，已有 covered-cell 批注通过 origin inspector
  可见并在 merge/unmerge、保存/重开后保留。
- **添加、编辑与删除**：无批注的当前 origin 可添加，作者默认
  `wzzc-dev`，空文本拒绝；已有批注可更新 text（保留原 VML width/height）
  或删除；对已有批注再次添加会可读拒绝。分别调用
  `add_comment` / `replace_comment` / `delete_comment`，每次修改一个
  50 步 undo 快照；保存/重开后 author/text 与批注数量一致，其他 cell
  批注与 M2/M3 内容不变。M4 不支持回复/线程、富文本、图片、@提醒或
  作者管理。
- **共存、fixture 与历史**：merge ranges、data validations、comments 都
  挂在 worksheet DTO 上，不伪装成普通 cell value/style。M4 fixture
  `fixtures/mooffice-sheet-m4.xlsx` 含 5 个 sheet：`A1:C1` 三列 CJK 合并
  标题、`B4:B6` 三项 inline list（allow_blank）、`D4:D5` 两项 list
  （不允许空值）、`E4:E5` Unsupported range list、`A4`/`C4` 两个真实批注，
  并保留 M3 的 chart/CF/freeze 与 M0-M2 的 CJK、公式、数字格式、样式和
  多 sheet。测试覆盖 merge 与 chart anchor 重叠、CF/freeze 共存、
  在 covered cell 有批注时 merge/unmerge、保存重开、列表清除不丢其他
  range、非法提交保留草稿、批注损坏诊断，以及每个 M4 修改各一个快照和
  50 步历史上限。

MoSheet M4 已知限制：只支持非重叠的单个矩形合并，不支持嵌套/跨表 merge；
已存在的 unsupported merge 保留只读并显示诊断。数据验证只支持
inline-list List，不支持数值区间、日期、文本长度、自定义公式、跨表 list
或 range-based list。批注只支持 classic 纯文本，不支持回复/线程、富文本、
图片、@提醒或作者权限。本依赖版本的 `add_data_validation_list` 读回
`show_drop_down=false`，DTO 如实暴露该上游行为，不会伪造成 true。

### MoSheet M3

- **唯一上游边界**：`engines/xlsx/` 是唯一 import `moonbitlang/mbtexcel`、
  `@mbtexcel/inspect` 与上游 `@xlsx` 类型的包；app/editors 只消费
  MoOffice-owned DTO。图表 XML 只在 engine 内作为
  `chart_kinds`/`chart_series`/`chart_title` 的解析输入，不进入 editor 或
  app。`Worksheet::charts()` 的 `reference`/`xml`/offset/EMU 尺寸与
  `drawing_frame_is_canonical()` 在 mbtexcel 0.4.1 上可跨包访问；
  `MoSheetChartFrame` 把锚点与 EMU/offset 换算为网格像素，renderer 再按当前
  row/column metrics 与 zoom 重新投影。
- **真实图表读取**：每个 chart 通过 `inspect::chart_kinds` 识别
  Col/Bar/Line/Pie，其他 plot 类型保留 anchor/frame 并标为
  `MoSheetChartUnsupported`。`chart_series` 的 `c:f` 范围限定在同一
  workbook，解析 sheet 名 + A1 range 后逐 cell 读取真实 categories/values；
  文本/数值 categories 均支持，非数值 values 保留为 missing point 而不是
  造假数据。title 读 `chart_title`，无 title 为空。跨表/缺失 sheet/损坏
  range/损坏 chart XML 都保留 chart 与可读 diagnostic，不影响其他
  sheet/cell；图表的 source range 存在 `source_ranges` 供诊断/round-trip。
- **DTO-only 渲染**：`editors/mosheet/grid_m3.mbt` 只消费 `MoSheetChart`。
  Col/Bar 按 series 分组，支持多 series 与负值基线；Line 绘制折线 + 数据点；
  Pie 使用第一组 values 画扇区并按 categories 画图例；包含标题、坐标轴、
  网格、图例与 category/value 文本。颜色循环使用固定 6 色可区分调色板
  （`#2978D6`/`#ED6E2E`/`#2E9E45`/…）。图表画在单元格之上、行列头之下，
  超出 chart frame 的内容裁剪；随滚动按锚点移动，锚在滚动区的 chart 不会
  覆盖冻结表头，冻结带内的 chart 仍受 content clip。
- **按选区插入图表**：M3 工具栏提供 `插入柱状`/`条形`/`折线`/`饼图`。
  第一行文本作为 series 标签，第一列文本作为 categories，其余数值列组成
  series；至少要求一个数值列，无数值时显示可读错误且不 push history、不插入
  空图表。engine 用 `add_chart_with_options` 在选区右侧/下方寻找空位，
  生成真实 chart part 与 embedded workbook；插入后立即选中新 chart，
  anchor/frame 不遮挡选区，操作可 undo/redo，保存/重开后 categories、
  series/values 与 anchor 逐项一致。
- **图表删除与选中**：点击 chart frame 可选中（不参与 cell range 选择），
  `删除图表` 只删除对应 chart part/anchor，不改动任何 cell 数据；删除是
  一个 undo snapshot，undo/redo 与保存/重开均覆盖。M3 不承诺拖拽移动/缩放
  chart；未实现该交互，因此不存在未记录的 frame 变更路径。
- **条件格式读取与渲染**：engine 从每个 worksheet 的
  `get_conditional_formats()` 读取规则，支持 dataBar、3-colorScale、
  iconSet 与 cellIs；其他 type 保留为 `ConditionalUnsupported` 并显示
  `!`/诊断，不丢弃规则。range 解析成 `MoCellRange` 并只在范围内生效；
  dataBar 按 min/max 归一化画条；colorScale 在 min/mid/max 色之间插值；
  iconSet 按阈值分 3 档显示红/黄/绿离散符号；cellIs 支持
  greaterThan/lessThan/equal/between 等基础比较，并用
  `new_conditional_style`/`get_style` 解析 dxf 的真实填充/字体颜色/粗体/
  斜体/字号。绘制顺序为 cell 默认 fill → CF fill/bar/icon →
  cell 文本 → grid line，最后图表与表头；与选中框、冻结线不冲突。
- **条件格式面板**：`条件格式` 面板对当前选区提供 Data Bar（默认蓝条）、
  红-黄-绿 Color Scale、三级 Icon Set，以及 cellIs 的
  `大于/小于/等于/介于` + 阈值/上限/填充/字体输入。应用通过
  `set_conditional_format` 写回真实 XLSX，`清除` 用
  `unset_conditional_format`；同 range 新规则按上游顺序追加，不静默覆盖
  已有规则，清除只移除与所选范围重叠的规则而保留其他 range。应用/清除各
  一个 undo snapshot；保存/重开后规则仍可读并重新渲染，未编辑的普通样式
  与其他 range 规则不被整表重写。
- **冻结窗格**：engine 读取 `Worksheet::get_panes()`：freeze=true 时把
  x_split/y_split 映射为 `MoFreezePanes.frozen_cols/frozen_rows`，保留
  top_left_cell/active_pane/selection；split 模式保留但显示“仅支持冻结”
  诊断。`冻结窗格` 面板提供冻结当前行以上/当前列以左/冻结到当前单元格/
  取消冻结，使用 `Panes::with_values` + `Worksheet::set_panes` 写回真实
  panes。渲染、命中、范围选择、编辑与图表定位使用冻结感知的
  `cell_rect_frozen`/`visible_range_frozen`/`hit_test_cell_frozen`/
  `clamp_scroll_frozen`；冻结行列固定且不重复绘制。冻结/取消可 undo/redo，
  保存/重开后 top-left cell 与行列数一致，状态栏显示
  `冻结 R 行 / C 列`。
- **状态与历史**：worksheet DTO 上的 `charts` 是独立列表（不塞进 cell
  value），`conditional_formats` 与 `freeze_panes` 挂在 sheet 上。所有 M3
  修改走现有 app 命令，进入有界 50 步 undo/redo；保存/重开后
  chart/CF/freeze DTO 逐项一致。顶部 `插入图表`、`条件格式`、`冻结窗格`
  入口使用折叠面板，状态栏显示选区、dirty、chart 数量/诊断、条件格式数量、
  冻结行列数与其他 M1/M2 状态。

M3 的证据 fixture 为 `fixtures/mooffice-sheet-m3.xlsx`（`tools/xlsx_fixture/`
生成）：真实 Col chart（2 categories × 2 series，`A2:A3`/`B2:C3`）、Line
chart（3×1，`A6:A8`/`B6:B8`）、Pie chart（4 categories，`A11:A14`/
`B11:B14`）、dataBar/colorScale/iconSet/cellIs 各一条规则、冻结 1 行+1 列，
并保留 M0/M1/M2 的 CJK、公式、数字格式、样式与多 sheet。native 测试覆盖
chart kind/series range/跨表/损坏 range 诊断、四种 DTO 渲染非空像素、
按选区插入/删除 chart、undo/redo、保存重开、CF 读/渲染/应用/清除/重开、
多规则与 unsupported 保留、freeze 读取/设置/取消/重开/滚动与编辑坐标，以及
三编辑器切换与默认 MoSlide 回归。

### MoSheet M2

- **打开即重算**：`engines/xlsx/` 在 load 时遍历所有 sheet 的**实际使用
  cell**，对每个公式调用 mbtexcel 的新鲜求值并填充 `display` /
  `formatted_display`；sparse map 不会为 1,048,576 × 16,384 的空 cell 建
  对象。XLSX 里的 cached value 只保存在 `cached_display` 作诊断/回退，新结果
  可用时网格绝不继续显示旧缓存。fixture 的 `汇总!E2` cached `999`、fresh
  `102` 就是回归用例。
- **依赖与跨表**：实测支持同表链式引用（`A3=SUM(A1:A2)`、`B1=A3*2`）、绝对
  引用（`$A$3`）与基础跨表引用（含中文表名的 quoted 形式
  `'计算'!A3+1`、`'计算'!$A$3+2`）。编辑任一被依赖 cell 后，当前实现重算
  所有使用中的公式；跨表依赖因此立即更新。M2 不承诺 3D 引用、外部工作簿
  链接或上游未验证的函数。
- **错误与循环**：上游 typed 求值返回的 `#DIV/0!`、`#REF!`、`#NAME?`、
  `#VALUE!`、`#NUM!`、`#N/A` 会映射成 `MoCalcError` 的 code + 可读中文
  message；解析/结构错误映射为 `#ERROR!`。上游以 `#CALC!` 报告循环时，
  DTO 暴露 `cycle=true` 且网格显示 `#CYCLE!`，不会无限循环；fixture 的
  `D4=D4+1` 覆盖该路径。错误 cell 仍是公式 cell，公式栏仍可编辑原始公式。
- **重算上限**：`recalculate_all()` 只遍历 sparse 使用范围，并在
  **4096 个公式** 后停止；超出上限的公式显示 `#LIMIT!`，状态栏显示
  `重算 n/m 个公式（达到上限 4096）`。测试通过公开
  `recalculate_with_limit(limit)` 用 3 个公式/limit 2 验证只求值 2 个、剩余
  1 个 `#LIMIT!`，不伪造结果也不卡死。
- **保存缓存**：保存前 `sync_formula_caches` 把当前新鲜结果写回
  `set_cell_formula(..., value=...)`；重新打开仍会重新求值，同时 cached value
  与 formula 文本都能 round-trip。公式栏、编辑框和草稿始终使用 raw
  value/formula；网格只消费 `formatted_display`，不会把格式化文本当输入值。
- **数字格式**：工具栏下拉提供 General、`0.00` 两位小数、`0.00%` 百分比、
  `¥` 货币与 `$` 货币（`¥`/`$` 通过可用 custom code
  `"¥"#,##0.00` / `"$"#,##0.00` 实现，两位小数内置格式为 id 2、百分比为
  id 10）。命令作用于当前矩形范围；范围混合时显示“混合”，应用后统一。
- **格式语义**：`MoNumberFormat`、`number_format_kind`、
  `formatted_display` 与 `MoStyleEdit::NumberFormat` 都是 MoOffice-owned
  DTO，UI 不接触 `@xlsx.Style`。只格式化普通数值和数值型公式结果；文本、
  布尔、空白与公式错误值保持原显示。样式修改通过原始 style id 重建完整
  upstream `Style` 后只替换 number format，因此 M1 的粗体/斜体/字号/字体色/
  填充/对齐/边框等未编辑属性保留；保存/重开与 undo/redo 均覆盖。
- **工作表管理**：底部标签可切换工作表；`＋ 新增` 生成唯一的 `SheetN`
  默认名（如 `Sheet4`），也支持显式命名；`改名` 在当前表中打开内联输入，
  空名、重名、非法字符 `: \ / ? * [ ]`、首尾单引号或超过 31 字符都会被拒绝
  并显示可读错误。删除当前表后 active sheet 切到相邻表；只剩一个表时删除
  命令明确拒绝。新增、重命名、删除各 push 一个 undo 快照，标签切换本身不进
  history；active sheet 通过 `set_active_sheet` 持久化，保存/重开保持名称、
  顺序、活动表和数据。
- **引用边界**：若仍有公式引用待重命名的工作表，M2 **拒绝重命名**并在状态栏
  提示“仍有公式引用”，不会静默制造 `#REF!`。未被任何公式引用的表可以安全
  重命名。该限制在 UI 与 README 可见。
- **不做的范围**：M2 本身不扩展 mbtexcel 的 300+ 函数集合、不做公式复制时的
  相对引用平移、不实现 3D/外部引用、透视表、数据验证、图片/批注或打印；
  图表、条件格式与冻结窗格已在后续 M3 交付。上述限制不会用
  静态缓存或空白静默伪装。

### MoSheet M1（回归保留）

以下是 M1 已合并行为基线；M2 在其上把公式 raw fallback 替换为新鲜重算/可读
错误，并增加数字格式与工作表管理。M1 的范围、剪贴板、行列尺寸与基础格式
测试继续作为回归门禁。

- 可从 CLI 参数打开 `.xlsx` / `.xlsm`，也可加载内置演示或程序化 fixture
  `fixtures/mooffice-sheet.xlsx`；原生平台入口读取文件字节并注入 app，app 按
  扩展名选择 MoSheet。原生打开/另存为由应用级 FileServices 流程提供，与
  CLI 和内置示例入口并列。
- 左侧列出 sheet tabs，点击切换 active sheet；网格使用一个 MoUI canvas 自绘，
  只遍历可见行列并绘制 row/column headers、gridlines、文本、范围高亮、活动
  单元格边框和 resize hover。底层仍是稀疏 cell map 与 XLSX 最大范围
  （1,048,576 × 16,384），不为每个 cell 创建 View。
- **范围选择**：单击选一个 cell；按下拖动形成矩形范围；`Shift+click` 从当前
  anchor 扩展到目标。范围始终按左上/右下规范化，anchor 可在右下角，active cell
  仍用 2.5px 边框和 handle 标出，范围内用半透明填充，行列头同步高亮。名称框/
  公式栏与状态栏显示 `B2:D6` 和 `5×3`；单 cell 只显示 `B2`。
- **键盘**：方向键移动 active cell；`Shift+方向键` 扩展范围；`Ctrl/Cmd+C`、
  `Ctrl/Cmd+X`、`Ctrl/Cmd+V` 复制/剪切/粘贴；`Ctrl/Cmd+Z` 撤销，
  `Ctrl/Cmd+Shift+Z` 或 `Ctrl/Cmd+Y` 重做。点击其他 cell、开始编辑、切换 sheet
  或文档前会提交/清除旧范围；范围选择本身不进 undo。
- **复制/剪切/粘贴**：复制整个矩形矩阵，保留字符串、数值、布尔、公式和空值
  的位置；空 cell 也占用矩阵槽位。剪切在同一命令内先复制再清空源范围，源清空
  与后续粘贴分别可撤销。粘贴以 active cell 为左上角；若当前目标范围与矩阵同尺寸
  则填满该范围，否则从 active cell 展开。越过工作表边界时按边界裁剪并在状态栏
  提示，不崩溃。
- **公式与格式边界**：公式按原始文本复制/粘贴，例如 `=SUM(A1:A3)`；M1
  **不做相对引用翻译**，状态栏和 README 均明确这一点。剪贴板矩阵不复制样式；
  粘贴值/公式时保留目标 cell 的原有格式。系统 TSV 文本用于跨应用粘贴；进程内
  矩阵用于保真公式和类型。
- **系统剪贴板**：Linux native entrypoint 通过 MoUI 0.10.7 的
  `wzzc-dev/window/linux` 同步读写接口接线系统剪贴板；只有在活动窗口报告可用时
  UI 才显示“系统 TSV + 应用内矩阵”。macOS/Windows native 与 wasm-gc 当前没有
  注入 bridge，UI 显示“仅应用内剪贴板”，不伪造跨应用粘贴成功。headless/offscreen
  截图没有窗口剪贴板上文，因此也明确显示仅应用内。
- **行高/列宽**：在列头/行头边界 hover 显示 resize 光标；拖动只改单列宽或单行
  高。行高以 **pt** 存储，列宽以 **Excel 字符单位** 存储；app clamp 为
  12–375 pt 与 2.5–62.5 字符，网格换算后限制在 16–500 px。一次拖动只 push
  一个 undo 快照，不用每个 mousemove 污染历史。网格、表头、命中、滚动与可见区
  都实时使用新尺寸。
- **基础格式**：工具栏提供粗体、斜体、10/12/14/16 pt、黑/红/蓝字体色、
  白/黄/蓝填充色、左/中/右对齐。命令作用于整个当前范围；混合样式时工具栏显示
  “混合（活动单元格：…）”，应用属性时统一写入该属性。适配器从原始 style id
  重建完整 `@xlsx.Style`，只修改目标属性，因此边框、数字格式、字体族、垂直对齐
  等未编辑组件尽量保留；M1 只承诺 bold/italic/font_size/font_color/fill_color/
  horizontal_align 的保存回开。
- 公式栏显示 active cell 的 raw value/formula，并可直接编辑后提交。公式以 `=`
  开头；网格显示 mbtexcel 能计算出的值，无法计算时显示 raw formula，不伪造结果。
  文本、数字、布尔和公式都会写入 workbook；编辑后刷新 DTO，不需要重新打开文件。
- CLI 打开的文档保存回来源路径；内置演示保存为当前目录的
  `mosheet-demo-edited.xlsx`。行高/列宽持久化到 XLSX，保存后重开恢复
  36.5 pt/24.5 字符等显式值；未设置行列使用 workbook 默认值。
- 单元格编辑、范围粘贴、剪切、格式修改和行列 resize 都进入有界 50 步快照
  undo/redo。切换 cell/sheet/doc kind 或保存前会安全提交 pending edit。
- MoSheet 的 grid/viewport/范围数学在 `editors/mosheet/`，XLSX 适配在
  `engines/xlsx/`；app/view 不接触 mbtexcel 类型。

### MoSlide M3 后的 M2/M1/M0 回归

MoSlide M0/M1 基础行为保持可用：demo 与 CLI `.pptx` 打开、真实内容缩略图、自绘
slide canvas、shape 选择与 8 handles、拖动/缩放、复制/层级、任意文本 shape 原位
编辑、格式命令、shape/slide 管理、有界 undo/redo 和保存重开均未回退。M2 在此
基础上增加真实 PNG/JPEG、multi-run 富文本和 native PDF；M3 保留这些路径并新增
图表、切换与备注。M3 截图见
[`docs/images/moslide-m3.png`](docs/images/moslide-m3.png)，M2 截图见
[`docs/images/moslide-m2.png`](docs/images/moslide-m2.png)，M1 历史截图见
[`docs/images/moslide-m1.png`](docs/images/moslide-m1.png)。

### 架构

```text
platform entrypoint -> app -> editors/moslide -> engines/pptx -> moonbitlang/pptx + ooxml/opc
                    -> app -> engines/pdf_export -> pagelayout/pptx + pagelayout/pdf
                    -> editors/mosheet -> engines/xlsx  -> moonbitlang/mbtexcel
                    -> editors/mowrite -> engines/docx  -> docx2html/pagelayout
```

- `engines/pptx/` 是唯一 import `moonbitlang/pptx@0.2.1`、
  `moonbitlang/chart`、`moonbitlang/notes` 与 `pagelayout` 的 PPTX 包；公开
  `MoSlide`、`MoShape`、`MoParagraph`、`MoRun`、`MoImage`、`MoChart`、
  `MoTransition`、`MoNotes`、`MoFrame`、`PptxDocument` 等 DTO，以及
  `load` / `save` / `save_bytes` / `edit_run` / `format_run` /
  `insert_paragraph_after` / `insert_picture` / `insert_chart` /
  `replace_chart_data` / `set_transition` / `set_notes` 等操作。
  `MoImage` 携带 media bytes、MIME、part 名、像素尺寸、crop 与诊断；
  `MoChart` 携带 kind/title/categories/series/frame/诊断，renderer 不需要
  重新解析 PPTX 或 chart XML。
- `editors/moslide/presentation.mbt` 只消费 `MoSlide`/`MoAnimation`/
  `MoTransition`/`MoNotes` DTO，生成 `MoPresentationCue` 与
  `MoPresentationState`；`renderer.mbt` 的 `draw_presentation` 复用同一
  slide/shape/table/chart/text/image paint 路径，只改变 fit/letterbox、
  visibility 与动画进度。presentation 不进入文档、undo、dirty 或 PDF。
- `engines/pdf_export/` 是唯一 import `pagelayout/pptx` 与 `pagelayout/pdf`
  的 native PDF seam；只接收当前内存 PPTX bytes 并返回 `MoPdfResult`（bytes、
  pages、font substitutions）。layout 与 render 共用一个 `FontRegistry`；
  检测到 chart/table `graphicFrame` 时在调用 layout 前返回精确
  `Unsupported("pagelayout PPTX 不支持 graphicFrame（图表/表格）")`，不写
  半截 PDF。
- `engines/xlsx/` 是唯一 import `moonbitlang/mbtexcel@0.4.1` 的包，公开
  MoOffice-owned DTO：`MoWorkbook`、`MoSheet`、`MoCell`、`MoCellAddress`、
  `MoCellKind`、`MoCellStyle`、`MoNumberFormat`、`MoCalcError`、
  `MoUsedRange`、`MoRecalcInfo`、`MoMergedRange`、`MoDataValidation`、
  `MoCellComment`，以及 `load` / `save` / `set_cell` /
  `set_number_format_range` / `recalculate_all` / `add_sheet` /
  `rename_sheet` / `delete_sheet` / `merge_range` / `unmerge_range` /
  `apply_list_validation` / `clear_list_validations` /
  `add_cell_comment` / `replace_cell_comment` / `delete_cell_comment`
  等操作。公式的 raw、formula、新鲜 `display`、格式化
  `formatted_display` 与 `cached_display` 分开保存；merge/validation/
  comment 挂在 worksheet DTO 上，`@xlsx.Style`、`MergeCell`、
  `DataValidation`、`Comment` 与 XML 不越过 engine 边界。
- `editors/mosheet/` 只消费 DTO，实现虚拟网格 viewport、命中测试、可见范围、
  header/gridline/selection 绘制、merged rectangle/origin 文本、验证/批注
  标记与滚动/缩放数学；网格文本读取 `formatted_display`，公式栏/编辑草稿
  读取 raw formula/value。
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
切换。Web 的浏览器选择器与二进制限制见上文。

### Fixtures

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

### 测试与检查

本分支在 Linux 上实际运行并通过。CI 与本机 headless 均使用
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

native 测试门禁结果为 **324 passed / 0 failed**（含 MoSlide M5 演示/动画/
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

### 截图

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
[`docs/evidence/moslide-m3-screenshot-skia.json`](docs/evidence/moslide-m3-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`docs/evidence/moslide-m3-screenshot-checks.txt`](docs/evidence/moslide-m3-screenshot-checks.txt)。
截图通过公开 `Msg`/`update` 选中第 3 页真实 bar chart，打开切换与备注区；
像素检查确认两 series 颜色 `#2978D6` 79,596 px 与 `#ED6E2E` 50,820 px，
chart 内部 132,916 个饱和像素，且选中 frame 的 8 个 handle 均存在。
产物 SHA-256 为
`a8a8120a2739b3ba5a56fafa07ef4ced1db57c36572cde524d3b0e8c94b8ff09`。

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

MoWrite M1：

```sh
moui agent screenshot --project . --app tools/screenshot_mowrite_m1 \
  --out docs/images/mowrite-m1.png --json
```

本机复用已验证的 Skia release/stub、同工具链 Skia stub 与本地 `libvulkan.so`
链接别名，offscreen 路径成功生成 `docs/images/mowrite-m1.png`（2160×1440，
`renderer=skia`，`diagnostics=[]`）。原始 JSON 见
[`docs/evidence/mowrite-m1-screenshot-skia.json`](docs/evidence/mowrite-m1-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`docs/evidence/mowrite-m1-screenshot-checks.txt`](docs/evidence/mowrite-m1-screenshot-checks.txt)，
交付证据见 [`docs/evidence/mowrite-m1.json`](docs/evidence/mowrite-m1.json)。
截图 app 通过公开 `Msg`/`update` 加载 `fixtures/mooffice-demo.docx`，选中
`p[9]` 的第二个 run，编辑为 `多 run 已编辑 · CJK 截图`，再应用粗体、下划线、
18pt、`#C55A11` 和居中。OCR 确认 `第 2/3 页`、`未保存`、`撤销6/重做0`、
`缩放100%`、`段落 p[9] · run p[9]/r[2]`、三 run 混合 CJK 文本与格式工具栏；
像素检查确认 `#1F4E79` 2812 px、`#008080` 552 px、`#C55A11` 1855 px。
产物 SHA-256 为
`6b7109b3c618e295539831be8e840c6c6762e06da64ce171a75705cf5f5987a4`。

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
[`docs/evidence/mowrite-m3-screenshot-skia.json`](docs/evidence/mowrite-m3-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`docs/evidence/mowrite-m3-screenshot-checks.txt`](docs/evidence/mowrite-m3-screenshot-checks.txt)。
截图 app 通过公开 `Msg`/`update` 加载
`fixtures/mooffice-mowrite-m3.docx`，选中第 2 页并展开页面设置面板。OCR
确认 `第 2/3 页`、页眉 `MoOffice 偶数页机密`、页脚 `偶数页内部文档`、
`页眉 3/3 页脚 3/3`、`A4 · 纵向`、`显式分页符 2`、`595x841 pt`、
页眉距离 `30 pt` 与边距字段 72/54/63/81；像素检查确认页眉/页脚墨迹带与
正文分离（页眉/正文 gap 36 px）。产物 SHA-256 为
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
[`docs/evidence/mowrite-m4-screenshot-skia.json`](docs/evidence/mowrite-m4-screenshot-skia.json)，
尺寸/哈希/OCR/像素/PDF 检查见
[`docs/evidence/mowrite-m4-screenshot-checks.txt`](docs/evidence/mowrite-m4-screenshot-checks.txt)，
汇总证据见 [`docs/evidence/mowrite-m4.json`](docs/evidence/mowrite-m4.json)。
截图 app 通过公开 `Msg`/`update` 加载
`fixtures/mooffice-mowrite-m4.docx`，选中第 3 页合并 origin
`tbl[1]/tr[3]/tc[3]`，展开结构/格式面板并填入 `128`/`36` 草稿。OCR 确认
`M4`、`4x4`、`merged 2`、`1x2`、`122 pt`、`40pt`、`exact`、`36`、`128`
与表格/cell 检查器文本；产物 SHA-256 为
`ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`。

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
[`docs/evidence/mowrite-m2-screenshot-skia.json`](docs/evidence/mowrite-m2-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`docs/evidence/mowrite-m2-screenshot-checks.txt`](docs/evidence/mowrite-m2-screenshot-checks.txt)，
交付证据见 [`docs/evidence/mowrite-m2.json`](docs/evidence/mowrite-m2.json)。
截图 app 通过公开 `Msg`/`update` 加载 `fixtures/mooffice-demo.docx`，切到
第 3 页，点击数据 cell `tbl[1]/tr[2]/tc[2]`，把首个 run 编辑为
`单元格2-2 已编辑 · M2 Skia` 并应用粗体，再触发 `ExportPdf`。OCR 确认
`第 3/3 页`、cell/段落/run 地址、CJK 表头与编辑 cell 文本，以及状态栏
`PDF fixtures/mowrite-demo.pdf · 3 页 · 215421 字节`；像素检查确认真实
PNG/JPEG 橙色/蓝色/绿色内容（`#E05206` 8042 px、`#1F4E7A` 9110 px、
`#C1E375`/`#2F7D32` 分别 2554/1797 px）、表格外/内边框
`#1F4E79`/`#9DB3C8` 9116/3861 px 与选中 cell 高亮 `#FDE3A8` 1571 px。
产物 SHA-256 为
`f648e636cca90f426bf5b0bee174f02b8c7eac8faf80c7a96f0af3e5befe52cd`。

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

MoSheet M1：

```sh
moui agent screenshot --project . --app tools/screenshot_sheet_m1 \
  --out docs/images/mosheet-m1.png --json
```

本机同样复用已校验的 Skia release/stub 与本地 `libvulkan.so` 链接别名，offscreen
路径成功生成 `docs/images/mosheet-m1.png`（2160×1440，`renderer=skia`，
`diagnostics=[]`）。原始 JSON 见
[`docs/evidence/mosheet-m1-screenshot-skia.json`](docs/evidence/mosheet-m1-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`docs/evidence/mosheet-m1-screenshot-checks.txt`](docs/evidence/mosheet-m1-screenshot-checks.txt)，
交付证据见 [`docs/evidence/mosheet-m1.json`](docs/evidence/mosheet-m1.json)。
截图 app 通过公开 `Msg`/`update` 加载 `fixtures/mooffice-sheet.xlsx`，在 `D6`
下 anchor 后用四个 `Shift+ArrowUp` 和两个 `Shift+ArrowLeft` 扩展到 `B2:D6`
（`5×3`）。OCR 确认名称框/状态栏范围、中文表头、公式列与“剪贴板 仅应用内”；
像素检查确认 `#1F4E79` 表头填充 91797 px、`#FFF2CC` 合计行填充 20263 px。
产物 SHA-256 为
`38d7d56041d1907915f2f697d0147165a804c557044df69633e3e516e55dbcfb`。

MoSheet M2：

```sh
moui agent screenshot --project . --app tools/screenshot_sheet_m2 \
  --out docs/images/mosheet-m2.png --json
```

本机复用已校验的 Skia release/stub、同工具链 stub 与本地 `libvulkan.so` 链接
别名，offscreen 路径成功生成 `docs/images/mosheet-m2.png`（2160×1440，
`renderer=skia`，`diagnostics=[]`），重复运行 SHA-256 相同。截图 app 通过公开
`Msg`/`update` 加载 `fixtures/mooffice-sheet.xlsx`，切到 `计算`、在 `D5`
anchor 后用两个 `Shift+ArrowUp` 和三个 `Shift+ArrowLeft` 扩展到 `A3:D5`，
再缩放到 120%。OCR 确认 `fx A3:D5`、原始公式 `=SUM(A1:A2)`、显示值 `5`、
`1,234.50`、`12.34%`、`¥`/`$` 格式结果、三个工作表标签（`计算 2/3`）、
`重算 16/16 个公式 · 循环 1`、`使用范围 A1:E7` 与 `缩放 120%`；像素检查确认
`#E2EFDA` 11280 px 与 selection/range 蓝 `#CCE6FF` 44746 px /
`#DFECFC` 65952 px。原始 JSON 见
[`docs/evidence/mosheet-m2-screenshot-skia.json`](docs/evidence/mosheet-m2-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`docs/evidence/mosheet-m2-screenshot-checks.txt`](docs/evidence/mosheet-m2-screenshot-checks.txt)，
交付证据见 [`docs/evidence/mosheet-m2.json`](docs/evidence/mosheet-m2.json)。
产物 SHA-256 为
`3c8c9ef714b913e402cfa8a0a02cc8bbfce7bc93ad469334846d561b9e9ae27d`。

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
`diagnostics=[]`），重复运行 SHA-256 相同。截图 app 通过公开 `Msg`/`update`
加载 `fixtures/mooffice-sheet-m5.xlsx`，将真实 `A1:D5` 表按 B 列升序排序，
查找 `苹果派` 并命中 F6，再 reselect 后按 A 列保留 `华东`、隐藏 3 行并展开
筛选下拉；没有占位图或截图专用数据。Eng OCR 仅能稳定识别 `A1:D5` 与
`ALPHA`（容器无 chi_sim），CJK 可见性由真实 DTO/fixture 与像素检查共同
验证。像素检查确认 F6 命中黄 `(255,238,192)` 4280 px、
selection 蓝 `(223,236,252)` 67976 px、表头 `#1F5489`/`#1F4E79`
28347/29530 px，inspector 确认 `列 A ▾`…`列 D ▾` 下拉可见。原始 JSON 见
[`docs/evidence/mosheet-m5-screenshot-skia.json`](docs/evidence/mosheet-m5-screenshot-skia.json)，
尺寸/SHA-256/像素/OCR/命令检查见
[`docs/evidence/mosheet-m5-screenshot-checks.txt`](docs/evidence/mosheet-m5-screenshot-checks.txt)，
交付证据见 [`docs/evidence/mosheet-m5.json`](docs/evidence/mosheet-m5.json)。
产物 SHA-256 为
`2172b4b2840531668122496ac4595780ff0da42e865a04c540f2554c15305f14`。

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
`diagnostics=[]`），重复运行 SHA-256 相同。截图 app 通过公开 `Msg`/`update`
加载 `fixtures/mooffice-sheet-m4.xlsx`，选中 `B4` 验证 cell 后按
`Shift+ArrowLeft` 扩展到 `A4:B4`，再打开数据验证与批注面板；没有占位图或
截图专用数据。OCR 确认合并标题 `MoOffice MoSheet M4 合并标题 (CJK)`、
`B4:B6 - 列表 - 未开始/进行中/已完成`、`D4:D5 - 列表 - 是/否`、
`E4:E5 - 不支持`、`A4 - wzzc-dev`、`工作表批注 2 条` 与状态栏
`合并1 验证3 批注2`；像素检查确认 `#1F4E79` 合并标题连续
x=351..902、selection 蓝 `#DFECFC` 8771 px、C4 批注标记 `#DB2933`
55 px、验证标记 `#1F85D6` 42 px，右侧两个面板完整可见。原始 JSON 见
[`docs/evidence/mosheet-m4-screenshot-skia.json`](docs/evidence/mosheet-m4-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`docs/evidence/mosheet-m4-screenshot-checks.txt`](docs/evidence/mosheet-m4-screenshot-checks.txt)。
产物 SHA-256 为
`468df26beb3d307715786f68d5b433755b29fc12d3051c3f676adf0741612ea7`。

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
`renderer=skia`，`diagnostics=[]`），重复运行 SHA-256 相同。截图 app 通过公开
`Msg`/`update` 加载 `fixtures/mooffice-sheet-m3.xlsx`，选中 M3 sheet（`4/4`），
anchor `B2` 后扩展到 `C3`，打开条件格式面板并缩放到 90%。OCR 确认
`双系列柱状图`、图例 `一月/二月`、条件格式面板阈值/填充/字体、
`图表 3 · 条件格式 4 · 冻结 1 行 / 1 列` 与状态栏选区/dirty/撤销/缩放；
像素检查确认真实 Col series 蓝 `#2978D6` 72761 px、橙 `#ED6E2E` 61768 px、
cellIs 填充 `#FFC7CE` 5608 px、冻结线 `#81B6F2` 1587 px，以及
selection/range 蓝 `#CCE6FF` 24259 px / `#DFECFC` 3637 px。原始 JSON 见
[`docs/evidence/mosheet-m3-screenshot-skia.json`](docs/evidence/mosheet-m3-screenshot-skia.json)，
尺寸/哈希/OCR/像素检查见
[`docs/evidence/mosheet-m3-screenshot-checks.txt`](docs/evidence/mosheet-m3-screenshot-checks.txt)。
产物 SHA-256 为
`5f6cee1217b9f20a2a62c5e2127f9e5206b088fae1f39ef7103be19ab777ffef`。

### 往返验证

- MoWrite M4 fixture/app 测试加载
  [`fixtures/mooffice-mowrite-m4.docx`](fixtures/mooffice-mowrite-m4.docx)，断言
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
  [`tools/mowrite_m4_pdf_export/`](tools/mowrite_m4_pdf_export/) 对 fixture
  执行 append merge、绿色底纹、128 pt 列宽与 48 pt AtLeast 行高，两次
  save/reopen 后导出 [`docs/evidence/mowrite-m4.pdf`](docs/evidence/mowrite-m4.pdf)：
  3 页 A4、219579 bytes；`pdftotext` 含合并后的 `项目 A`/`负责人：张伟`；
  `pdfimages` 列出真实 240×135 PNG/JPEG；`pdftoppm` 第 3 页像素检查确认
  `#E2EFDA` 46780、`#FFF1B5` 17757、`#DBEEF8` 28374 与 `#1F4E79`
  34606 个像素。
- MoSheet M4 fixture 测试加载
  [`fixtures/mooffice-sheet-m4.xlsx`](fixtures/mooffice-sheet-m4.xlsx)，断言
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
  `export_pdf` 生成 [`docs/evidence/mowrite-m2.pdf`](docs/evidence/mowrite-m2.pdf)：
  `pdfinfo` 显示 3 页、215421 bytes，文件头 `%PDF-1.7`；`pdftotext` 可见 CJK
  表头、`表头一/二/三`、`单元格2-2 已编辑 · M2 Skia` 等表格文本；
  `pdftoppm` 生成第 3 页 1224×1584 PNG，像素检查确认图片区域非纯色占位。
  证据见
  [`docs/evidence/mowrite-m2-pdfinfo.txt`](docs/evidence/mowrite-m2-pdfinfo.txt)、
  [`docs/evidence/mowrite-m2-pdftoppm.txt`](docs/evidence/mowrite-m2-pdftoppm.txt)、
  [`docs/evidence/mowrite-m2-pdftext.txt`](docs/evidence/mowrite-m2-pdftext.txt)
  与 [`docs/evidence/mowrite-m2-page-3.png`](docs/evidence/mowrite-m2-page-3.png)。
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
  [`docs/evidence/mowrite-m3.pdf`](docs/evidence/mowrite-m3.pdf)：`pdfinfo`
  为 3 页、A4 595.3×841.9 pts、214793 bytes；`pdftotext` 第 1/2/3 页分别
  包含 first/even/default header+footer；`pdfimages` 第 3 页有 PNG+JPEG，
  `pdftoppm` 第 2/3 页像素检查确认 furniture/表格/图片。另一个
  [`docs/evidence/mowrite-m3-letter-landscape.pdf`](docs/evidence/mowrite-m3-letter-landscape.pdf)
  经 `set_page_setup(Letter, Landscape)` 导出，`pdfinfo` 为 792×612 pts
  且 per-page furniture 文本仍在。证据汇总见
  [`docs/evidence/mowrite-m3-screenshot-checks.txt`](docs/evidence/mowrite-m3-screenshot-checks.txt)。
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

### 已知限制

- MoSlide M3 只支持 bar/line/pie。chartEx、SmartArt、3D/散点/气泡/股票图及
  其他 plot 类型保留为 `Unsupported` shape 与原始 chart part，UI 显示可读占位
  与诊断，不崩溃、不丢 frame，但不渲染假数据。
- 图表数据编辑采用“同 frame 重建 chart shape”而不是原地 replace chart part；
  因此 **图表样式会被重置**，PowerPoint 自定义样式/主题颜色不保留。重建后
  只保留一个可见 chart，数据、frame 与 z-order 有测试断言；UI 与 README
  均明确该限制。
- M3 不承诺 chart 富格式编辑（坐标轴样式、数据标签、主题、3D 效果等）。
  图表标题只能编辑纯文本；unsupported 图表不可编辑数据。
- 切换只覆盖 None/Fade/Push/Wipe 与方向/speed/auto-advance；不播放切换动画。
  动画/timeline 留到 M4，回开既有 `<p:timing>` 只保留在
  `Slide.extension`，不承诺再次编辑。
- 演讲者备注只支持纯文本段落；不承诺 notes 富文本、项目符号、图片或
  notes master 版式编辑。读取按 slide relationships 映射到当前 slide。
- PDF 导出不支持 `pagelayout` 的 graphic frame（chart/table 等）：检测到
  chart/table 时在写出前返回精确 `Unsupported`，UI 显示“PDF 导出不支持
  图表/表格”，不会生成半截或空 PDF。不含 graphic frame 的 M2 deck 仍走
  native PDF 并保留 `pdfinfo`/`pdftoppm` 证据。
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
- MoSlide M5 演示只支持 typed Entrance Fade/FlyIn/Wipe/Appear 与
  Fade/Push/Wipe 切换；路径/音效/视频/触发器/退出/强调动画、SmartArt
  动画和真实 PowerPoint 级缓动不实现。未知 effect 保留原 XML、演示中按
  瞬时出现并显示诊断，不删除时间线。
- M5 的切换时长由 typed speed 映射（Fast/Medium/Slow = 300/600/900 ms），
  缺方向时按 Left 播放并记录；这不是 PowerPoint 自定义 timing/easing 的
  完整回放。快速连按固定为“立即完成旧过渡再开始新动作”，任何时候最多
  一个 transition 可见。
- 有 `WindowControlSource` 的宿主请求真实 native fullscreen；offscreen
  截图、无窗口控制或 fullscreen 不可用的宿主只做窗口内无编辑器演示，
  UI/README 均明确标注，不伪造“已全屏”。演示状态不写文档、不 dirty、
  不进 undo，也不影响静态 PDF。
- MoSlide 的 OOXML fidelity 只覆盖 M2 DTO 显式建模的段落/run 字段；break、
  math 等复杂内容不进入可编辑 run 列表，未编辑的 `RunProperties` 由 upstream
  struct update 尽量保留，不声明完整 PowerPoint round-trip。
- MoWrite M1 仍是 **run 级富文本**：不做跨 run 文本范围选择/格式化、段落合并、
  自动编号/项目符号；工具栏字号只提供 12/14/16 pt 按钮（命令接受 6–96 pt），
  不提供任意颜色选择器或字体族写回。M0 的单 run `replace_paragraph_text`
  API 保留用于回归，但 M1 UI 使用多 run 的 `replace_run_text`。
- MoWrite M1/M2 的格式写回只承诺 bold/italic/underline/font_size_pt/color/
  paragraph align；`w:sz`/`w:szCs` 与 `w:jc` 是 `engines/docx` 内的最小 XML
  patch，字体族目前只读展示。未编辑的 run/paragraph 属性尽量保留，但不声明
  完整 OOXML fidelity。M2 表格仅支持替换 cell 内 run 文本和上述 run 级格式；
  新增/删除行列、合并/拆分与列宽/行高已由 M4 提供，M4 未覆盖的内容见下一条。
  M3 已交付页眉页脚纯文本、分页符与
  单节页面设置；脚注/尾注、分栏、批注、公式、文本框、图表仍不编辑；图片
  只读渲染，不插入/替换/裁剪/浮动，未知格式保留 bytes 并显示可读诊断而不
  画假图。
- MoWrite M4 只编辑 fixture 覆盖的正文直接 `w:tbl`：嵌套表格结构、非矩形
  或跨表 merge、复杂/主题边框、斜线边框、单元格内嵌图表/公式/表单域、
  图片插入/替换/裁剪均不支持；这些内容保留原 XML、可读诊断与 disabled UI。
  合并只接受矩形范围，内容策略只有 `KeepOrigin`/`AppendText`，拆分只把
  merged origin 还原为矩形空 grid；不承诺任意 Word 表格样式主题的完整
  fidelity。`pagelayout@0.8.5` 忽略 `hRule=exact`，因此固定行高
  `Unsupported`，只承诺 Auto/AtLeast 的保存回开；列宽/行高修改会重新分页，
  但不编辑 `w:sectPr`、页眉页脚、脚注/尾注、分栏或多节结构。表格结构编辑
  只 splice 目标 `w:tbl`，其他 part 的未知 OOXML 尽量逐字节保留；未建模的
  表格属性不声明完整 OOXML round-trip。
- MoWrite M3 页眉页脚只支持默认变体多行纯文本编辑（首页/偶数变体至少可读、
  可渲染，若存在则可按同一路径编辑）；不承诺富文本、页码域、目录域、
  交叉引用域或 story 内表格编辑，也不从不存在 header/footer part 新建
  story。写回要求提交段数与现有 story 一致，只替换目标段落 text node，
  保留首 run 样式、其他段落、图片、表格、关系和未知 part；未编辑的复杂
  story 只承诺 fixture 覆盖的 round-trip，不声明完整 OOXML fidelity。
- MoWrite M3 显式分页符只识别正文段落中的
  `<w:br w:type="page"/>`，不把 `w:lastRenderedPageBreak` 或自动分页当成
  可删除 DTO；不识别/删除其他形式的旧式分页或节分页。删除/插入后重新分页
  才反映新页数，保存/重开保持显式 break。
- MoWrite M3 页面设置只支持单节 `w:sectPr`。多个 section 时
  `multiSection=true`、UI disabled 并保留全部原 sectPr，不提供分节符编辑、
  分栏或每节不同纸张；无 body sectPr 的文档页面设置只读。仅更新
  `w:pgSz`/`w:pgMar`，其他 sectPr 子元素原样保留；A4/Letter 之外的
  `Custom` 尺寸只读识别，纸张选择只提供 A4/Letter。
- `pagelayout@0.8.5` README 仍明确 footnotes/endnotes、分栏与多节
  paragraph section geometry 有限；M3 不承诺脚注/尾注布局或编辑、分栏、
  多节页面设置、页码/目录/交叉引用域编辑、header/footer 图片/表格编辑。
- MoWrite 页面一次显示一页，可通过页面栏、上一页/下一页、PageUp/PageDown 与
  滚轮切换；不支持连续多页滚动、跨页选区、打印对话框或实时预览。M2/M4
  提供 native-only 静态 PDF 导出（保存到源文件旁的
  `mowrite-demo.pdf`，demo 写入当前目录），支持 `pdfinfo`/`pdftoppm` 验页；
  不支持 PDF 编辑或交互打印，wasm-gc 明确报“PDF 导出仅 native”。任何内容/
  结构编辑都会重新分页，页面切换不重建文档；未映射回源段落的 glyph run 不
  高亮、不伪造归属。上游 `DocxError` 会转成可读状态栏错误，不吞掉；表格 cell/
  结构/格式编辑与未知 ZIP part 的保留有逐字节测试，但不声明完整 DOCX fidelity。
- MoSheet（M1/M2/M3/M4/M5）只支持单个矩形范围；不实现多范围选择、行列批量
  resize、行列插入删除、自动列宽、pivot table 或完整格式对话框。M3 已增加
  图表、条件格式与冻结窗格，M4 增加矩形合并、inline list 验证与纯文本批注，
  M5 增加查找替换、纯值矩形排序与表头视图筛选；
  `A10:C10` 等已有 merge 会按真实范围参与命中与绘制，不再伪装成普通 cell。
- MoSheet M5 筛选是当前会话的纯视图状态：不写 XLSX `autoFilter`/hidden
  行、不 dirty、不进 undo，清除/切换列/切换 sheet/切换文档后恢复所有行；
  不承诺持久化筛选条件。排序只承诺纯值矩形范围，范围含公式/合并/验证/
  批注时明确拒绝；不翻译相对公式引用，也不排序这些结构。替换公式默认
  跳过，只有“含公式”且替换值为合法公式文本时才写回；替换全部为同步
  命令并返回计数/诊断，不提供逐格进度条。不提供打印/PDF、协作或实时
  预览。
- MoSheet M4 合并只支持当前矩形选区且拒绝单 cell、嵌套/重叠与跨表 merge；
  合并前要求除 origin 外无 covered 非空 cell，取消合并要求选区完整覆盖已有
  merge，隐藏 covered cell 仍有内容时拒绝暴露。已存在的不支持 merge 保留
  原始 XML 与只读诊断；不声明完整 Excel merge fidelity。
- MoSheet M4 数据验证只支持 `List` + inline items（逗号/中文逗号/换行）；
  range/命名 list 与其他验证类型保留原规则但为 Unsupported；不支持数值区间、
  日期、文本长度、自定义公式或跨表 list。本依赖版本写回 inline list 后
  `show_drop_down` 读回为 false，DTO/证据如实记录。批注只支持 classic
  纯文本与 author/text/size，不支持回复/线程、富文本、图片、@提醒、作者权限；
  打印/PDF 不要求显示批注。
- MoSheet M3 图表只支持 Col/Bar/Line/Pie；chartEx、SmartArt、3D/散点/气泡/
  股票图、组合图及其他 plot 类型保留 anchor/frame 与原始 chart part，显示
  “暂不支持此图表类型”占位与诊断，不崩溃、不丢 chart、不渲染假数据。不支持
  图表样式、数据标签、趋势线的完整保真；不做拖拽移动/缩放 chart。图表数据
  来自真实 cell range，跨表 `c:f` 仅限同一 workbook；缺失 sheet/range 或
  损坏 XML 保留可读诊断，不影响其他 sheet/cell。
- MoSheet M3 条件格式只支持 dataBar、colorScale、iconSet 与基础 cellIs 比较
  （大于/小于/等于/介于等）；完整条件格式公式引擎、formula-based rule、
  top/bottom、above-average、日期/文本规则等不实现，遇到 unsupported type
  保留规则与诊断。本依赖版本的 `set_conditional_format` 为 append-only
  写入，同 range 新规则按上游顺序追加，不清空其他 range；面板明确显示
  “新规则按上游顺序追加；清除会移除所选范围覆盖的规则”。cellIs style id
  无法解析时退回内置强调色，并在诊断中可见。
- MoSheet M3 冻结窗格只支持 freeze panes；split panes（窗口分割）保留原始
  panes/DTO 并显示“仅支持冻结”诊断，不承诺可编辑。冻结行列数按真实
  x_split/y_split 写入；测试覆盖 fixture 的 1 行/1 列与 C5 的 4 行/2 列，
  并回归滚动/点击/范围选择/编辑坐标。不实现冻结窗格拖拽调整、打印区域或
  页面布局。不提供打印、PDF 导出或媒体/透视表/切片器编辑。
- 剪贴板公式按原始文本复制，**不做相对引用翻译**；不复制样式，粘贴保留目标
  cell 原有格式。系统 TSV 优先用于跨应用文本粘贴，进程内 typed 矩阵用于保真
  空值/数值/布尔/公式；仅 Linux native 入口接入了真实系统剪贴板，macOS、
  Windows、wasm-gc 与 offscreen 截图上下文明确显示“仅应用内剪贴板”。
- M1 的六个基础属性 bold/italic/font_size/font_color/fill_color/
  horizontal_align 继续保证保存回开；M2 额外承诺 General、`0.00`、`0.00%`、
  `¥`、`$` 五类 number format 的显示与保存回开，不提供任意自定义格式对话框。
  样式编辑通过原始 style id 重建完整上游 `@xlsx.Style`，尽量保留边框、数字
  格式、字体族、垂直对齐等未编辑字段；上游无法保留的未知部分不声明完整 Excel
  fidelity。
- 行高存 pt（app clamp 12–375 pt），列宽存 Excel 字符单位（app clamp
  2.5–62.5 字符）；网格换算为 `pt * 4/3 * zoom` 与 `chars * 8 * zoom` 像素，
  再 clamp 到 16–500 px / 20–500 px。单列/单行拖动各算一个 undo 步骤。
- M2 只使用 mbtexcel 已验证的公式函数；不支持函数、解析失败或非法参数会显示
  可读 `#ERROR!`/`#NAME?`/`#VALUE!` 等错误，不静默空白，也不实现独立公式引擎。
  重算只遍历 sparse 使用范围，并在 4096 个公式后显示 `#LIMIT!`；cached value
  仅作回退/诊断，fresh 求值优先。公式复制仍保持 M1 的**原样文本**，不做相对
  引用平移；也不支持 3D 引用、外部工作簿链接或 300+ 函数扩展。
- 若仍有公式引用待重命名的工作表，M2 明确拒绝重命名并提示“仍有公式引用”；
  不会自动改写公式，也不会静默产生 `#REF!`。未被公式引用的表可安全重命名。
- `wasm-gc` 构建对 XLSX、DOCX 与 PDF 都使用同形 stub；XLSX/DOCX 打开、保存、
  编辑及 PDF 导出均明确报 native-only，Web 不是本轮可往返的交付目标。
  `engines/xlsx_stub/` 同步 M2 DTO 形状和预览数据，但公式重算、数字格式与
  工作表命令在 wasm-gc 下不会伪装成真实 XLSX I/O。
- 原生打开/另存为由应用级 FileServices 流程提供；CLI path、内置 demo 与
  工作区切换仍可用。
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
`moui-mbt/mooffice_pdf_export`，本 PR 为 324 个测试）与
`moon fmt --check`。工作流沿用 M0/M1 的既有 CI 并扩展测试包；CI 不打开
原生窗口、不运行 offscreen Skia 截图。Linux runner 会安装
Wayland/X11/headless window build 依赖；真实
Skia 链接包可能因 runner 而异，因此 headless engine/renderer/app 测试是主要
门禁。

## English Summary

MoOffice is a MoonBit office suite built on MoUI. MoSlide M0-M5, MoSheet
M0-M5, and MoWrite M0-M4 are merged on `main`: MoSlide M5 by PR #16 at
`6b48d54a00e8881ffbdfb0eaf8e84f392ea75893`, MoWrite M4 by PR #15 at
`8c6da1de4171310c2a698e21734568daff221d99`, MoSheet M4 by PR #14 at
`86bde2592346da9e69c868804798ba07fcdc1a55`, MoSlide M4 by PR #13 at
`ea0d20113da4bfa6303729ff744cec73da9d7575`, and MoWrite M3 by PR #12 at
`bb9e0df85ed00df87f365a4d04c56859bd7c6385`. The current baseline is
`main@3420797e` after the unified shell merge, and the default startup
remains MoSlide. The `wzzc-dev/mooffice-mowrite-m5` PR delivers **MoWrite
M5** in that shell: engine-backed document find/replace, CJK/Unicode text
statistics, and cross-page hit navigation with real DOCX round-trip,
50-step bounded history, and Skia evidence.

MoSlide M5 consumes only MoOffice slide/animation/transition/notes DTOs.
On Click, With Previous, and After Previous are grouped into real cues;
Fade/FlyIn/Wipe/Appear progress is painted from per-target delay/duration on
16 ms timer ticks, and Fade/Push/Wipe slide changes complete before new-page
entrance cues start. Entry commits pending text but restores the prior
undo/redo snapshot, so it adds no undo record; exit restores the original
slide/shape selection with unchanged bytes, dirty, and history. Presentation
state never enters PDF, dirty, undo, or OOXML. Space/arrow/PageDown advance,
reverse keys back through steps and prior pages, Home/End and Shift+Home/End
jump first/last and first/last-step, B blacks out, N shows real `MoNotes` or
“本页无备注”, F toggles native fullscreen when available, and Esc exits.
Rapid input deterministically finishes the old transition/cue before starting
the next, so no two slides remain after a transition. Known limits are basic
entrance/transition effects only (no path/audio/video/trigger/exit-emphasis/
SmartArt or PowerPoint easing), speed-mapped durations, instant fallback plus
a diagnostic for unsupported effects, and windowed presentation when native
fullscreen is absent.

`engines/pptx` remains the only package importing `@pptx`, `@chart`, `@notes`,
or `pagelayout`; `MoChart` carries kind/title/categories/series/frame/
diagnostic, `MoTransition` carries kind/direction/speed/auto-advance, and
`MoNotes` carries plain-text paragraphs. The chart renderer, canvas, thumbnails
and screenshot consume `MoChart` only. Chart parts are resolved from each
slide's chart `GraphicFrameContent(rid)` relationship; inline literals and
`strRef`/`numRef` caches are extracted, and unsupported/corrupt charts keep
their frame with a readable diagnostic instead of crashing the deck. The
fixture has five slides including bar (2x2), line (3x1), pie (4x1) charts,
a Fade/Medium/5000 ms transition, and two notes paragraphs. Chart-data edits
rebuild the chart shape at the same frame/z-order (only one visible chart,
old part removed when unreferenced), but explicitly reset PowerPoint chart
styles. PDF export keeps the non-chart deck working and returns a precise
`Unsupported` graphic-frame error for chart/table decks without writing a
partial PDF. Animation XML is typed and editable since M4, and M5 plays the
typed timeline in presentation mode.

MoWrite M5 keeps `engines/docx` as the only package importing
docx2html/pagelayout/OOXML and adds MoOffice-owned `MoWriteFindScope`,
`MoWriteFindOptions`, `MoWriteFindHit`, `MoWriteFindSummary`, and
`MoWriteTextStats` DTOs. Find is read-only over body paragraphs and table
cells by default, follows the annotated document order (paragraph, run, then
table row/column), starts after the current selection, wraps at the end, and
supports explicit table exclusion, case matching, ASCII whole-word
boundaries, and documented CJK substring behavior. Hits carry stable
paragraph/cell addresses, run ranges, Unicode-scalar offsets, page indexes,
replaceability, and diagnostics; cross-page page indexes come from the
actual rendered `MoDocTextItem` run with paragraph-first-page fallback.
Next/previous synchronizes page, selection, scroll offset, and a real
run-level highlight without dirtying the document or adding history.

Replacement splices only the affected run text. A cross-run hit keeps the
first affected run's formatting and clears the remaining covered run text
while retaining their containers, and the UI says so explicitly. Current/all
replacements each push one 50-step-bounded undo snapshot; the app accepts a
new `MoDoc` only after every splice succeeds, so a failure cannot expose a
half-edited document. Stats cover body and table-cell text, exclude
header/footer and invisible XML fields, count Unicode scalars, CJK Han
characters in the documented ranges, and ASCII word runs plus one unit per
Han character. The checked-in three-page `fixtures/mooffice-mowrite-m5.docx`
fixes stats at 445 characters, 220 Han, 245 words, 25 paragraphs, one table,
and three pages while retaining real furniture, page setup, explicit breaks,
and a 4x4 table. The four offscreen Skia captures reproduce
`renderer=skia` with capture `diagnostics=[]`; `moui agent inspect` separately
reports a Skia text-layout warning for the stats/narrow states, documented
in the checks file. Known limits are no regex/cross-document search,
header/footer/formula/text-box body search, comments/revisions/collaboration,
run-granularity highlighting, first-run-only
formatting for cross-run replacement, and native-only DOCX replacement/save
under wasm-gc (read-only search/stats keep the same DTO shape).

MoSheet M5 keeps `engines/xlsx` as the only package importing `@mbtexcel` and
adds `MoFindOptions`/`MoFindResult`/`MoReplaceSummary`/`MoSortSpec`/
`MoFilterValue`/`MoFilterState` as MoOffice-owned DTOs. Find searches display
text by default and raw formula text only with `include_formulas`, starting
at the active cell in row-major order with wrap; next/previous, case,
whole-cell, selection/current-sheet scope, and clear display/formula
diagnostics are covered. Replace preserves number type when the replacement
is numeric, otherwise writes text, and keeps the target style id, number
format, validation, and comment. Formula cells are skipped unless formula
search is enabled and the replacement is legal `=` formula text; a
display-only formula hit is explicitly non-replaceable. Replace current/all
use one bounded snapshot each and recalculate through the real M2 engine.

Sort accepts a rectangular pure-value range with an optional fixed header.
It moves typed values, style ids, number formats, and blanks; ascending order
is numbers -> text -> booleans -> blanks, descending reverses it, and ties
use the original row index so equal keys stay stable. Formula, merge,
validation, and comment overlaps are rejected before mutation; single-row/
single-column, out-of-bounds, and out-of-range key errors are readable. A
successful sort is one 50-step-bounded undo snapshot and survives save/
reopen. Filtering is a view state: unique display values/counts cover text,
number, boolean, and blank; applying hides nonmatching data rows while
keeping the header, clearing restores all rows, and hidden rows are not
selectable/editable. Find on a hidden row clears the filter and jumps to the
visible hit; sheet/document switches clear the view. Filter never enters the
document, dirty, undo, XLSX `autoFilter`, or hidden-row properties.

The checked-in `fixtures/mooffice-sheet-m5.xlsx` has six sheets, activates
`M5 查找排序筛选`, and keeps the M3/M4 evidence beside the M5 `A1:D5` CJK
table, `F1:H6` find area, and `H6=UPPER(F2)` formula. The real 2160x1440
Skia capture has `renderer=skia`, `diagnostics=[]`, SHA-256
`2172b4b2840531668122496ac4595780ff0da42e865a04c540f2554c15305f14`, and
shows the F6 find highlight, sorted table, active filter with three hidden
rows, filter picker, CJK grid, and status line. The eight-package native gate
passes 324/324 tests; `moon check --deny-warn` for native/wasm-gc and
`moon fmt --check` pass. Known limits are view-only filters (not persisted),
pure-value rectangle sort only (no formula-reference translation or
structural sort), formula replacement only for legal formula text, no
per-cell progress UI for replace-all, and native-only XLSX I/O under
wasm-gc.

MoSheet M4 keeps `engines/xlsx` as the only package importing `@mbtexcel` and
exposes `MoMergedRange`, `MoDataValidation`, and `MoCellComment` beside the
existing cell/chart/CF/freeze DTOs. Merge ranges come from real
`get_merge_cells` plus `get_merge_cells_info` origin values; the engine
rejects single-cell, overlapping/nested, and non-empty-covered requests before
calling `merge_cells`, and `unmerge_range` requires the full existing
rectangle so partial selection cannot silently unmerge. The DTO-only grid
paints the origin fill/text once across a frozen-aware merged rectangle,
centers it, skips covered text/markers/internal grid lines, and normalizes a
click inside the merge to the whole range. Merging does not move chart
anchors or alter conditional formats/freeze panes; comments in covered cells
survive merge/unmerge and save/reopen. Data validation reads
`get_data_validations` into List/Unsupported DTOs: only inline comma/quoted
lists become enforceable `List` rules, while range/named and non-list rules
keep their source and diagnostic. `add_data_validation_list` is followed by a
readback verification, clear operations target the selected overlap while
preserving other ranges and unsupported rules, and cell commits validate the
fresh display value against items/allow_blank while keeping an invalid draft
and the original cell. Classic comments carry cell/author/text/optional
width/height, use merge origin, render a red corner marker and inspector, and
add/replace/delete with one 50-step snapshot each. The checked-in
`fixtures/mooffice-sheet-m4.xlsx` has a 3-column CJK merged title, two inline
list rules plus one unsupported range rule, two real comments, and retained
M3 chart/CF/freeze state; the 2160x1440 Skia capture has
`renderer=skia`, `diagnostics=[]`, and SHA-256
`468df26beb3d307715786f68d5b433755b29fc12d3051c3f676adf0741612ea7`.
Known limits are non-overlapping rectangular merge only, no nested/cross-sheet
merge, inline-list validation only (the dependency reads `show_drop_down`
back as false), and classic plain-text comments only, with no
replies/threads/rich text/images/author management. MoSlide M0-M5, MoSheet
M0-M5, and MoWrite M0-M5 remain regression-covered; this branch adds MoWrite
M5 find/replace/stats/navigation coverage.

MoSheet M3 keeps `engines/xlsx` as the only package importing `@mbtexcel`,
`@mbtexcel/inspect`, or upstream `@xlsx` types. `Worksheet::charts()` provides
each chart's anchor/XML/drawing frame; `chart_kinds`/`chart_series`/
`chart_title` identify Col/Bar/Line/Pie and the `c:f` categories/values
ranges, which the engine resolves within the same workbook and reads
cell-by-cell. Text/numeric categories and numeric values (missing points stay
`present=false`) become `MoSheetChart`; unsupported charts and corrupt XML
keep their frame with a readable diagnostic. Selection-based insertion uses
`add_chart_with_options` to produce real chart parts and embedded workbooks,
and deletion uses `delete_chart` without touching cell data.
`MoConditionalFormat` resolves dataBar/colorScale/iconSet/basic-cellIs rules
and dxf fill/font into MoOffice DTOs; `MoFreezePanes` keeps frozen rows/cols,
top-left cell and selection. The DTO-only renderer draws charts above cells
but below headers, uses freeze-aware coordinates for scroll/hit/edit, and
paints conditional fills before cell text. Apply/clear and freeze changes are
50-step undoable and save/reopen-stable; same-range CF rules append in
upstream order while other ranges are preserved. Known limits are
Col/Bar/Line/Pie only, no chart style/data-label/trendline fidelity or chart
drag/resize, the basic conditional-format subset, unsupported split panes,
native-only XLSX I/O under wasm-gc, and no print or PDF export.

`engines/docx` remains the only package importing docx2html/pagelayout and
exposes MoOffice-owned DOCX DTOs. M3 adds `MoHeaderFooter` (kind Default/
First/Even variants, per-paragraph plain text, `present`, diagnostic),
`MoPageSetup` (paper/orientation/page size/margins/header-footer distance/
multi-section state), and `MoPageBreak` (paragraph anchor/index, ordinal,
explicit kind). `header_footer_dtos` maps the final section's header/footer
refs to real `word/headerN.xml` / `word/footerN.xml` parts and keeps
`present=false` distinct from a present empty story. `render_docx` furniture
items stay in the per-page DTO and are drawn with the body; corrupt story
parts are sanitized only for the render copy so the body still opens with
`furniture_degraded=true` and a readable diagnostic.

Header/footer edits splice only the target story paragraph's `w:t` nodes:
the first text node receives the new text, later nodes are cleared, paragraph
count and first-run formatting are preserved, and media/tables/relationships/
unknown parts are untouched. `insert_page_break_after` inserts a real
`<w:r><w:br w:type="page"/></w:r>`; `delete_page_break(paragraph, ordinal)`
removes the matching explicit break. The reader ignores
`w:lastRenderedPageBreak`, so automatic pagination never becomes a deletable
DTO. `set_page_setup` patches only the final body `w:sectPr` `w:pgSz`/
`w:pgMar`; multi-section documents report `multi_section=true`, disable the
UI, and preserve every original `w:sectPr`.

`MoDoc::export_pdf` serializes the current in-memory DOCX (including unsaved
edits), runs `pagelayout.docx.render_docx` and `pagelayout.pdf.render_pdf`, and
returns PDF bytes/pages/font substitutions. M3 evidence exports the checked-in
fixture after load/save/reopen: `pdfinfo` reports 3 pages, A4
595.3x841.9 pts and 214793 bytes; `pdftotext` shows the first/even/default
header+footer variants on pages 1/2/3; `pdfimages` lists a real 240x135 PNG
and JPEG on page 3; `pdftoppm` pixel checks confirm furniture, table and image
ink. A second export after `set_page_setup(Letter, Landscape)` is 792x612 pts
with the same per-page furniture. The wasm-gc stub keeps the same M3 DTO/API
shape but reports "PDF 导出仅 native" instead of faking success.

MoWrite M4 keeps `engines/docx` as the only package importing
docx2html/pagelayout/@xml/@splice and parses each target `w:tbl` fragment into
MoOffice-owned `MoDocTable`/`MoDocTableRow`/`MoDocTableCell` DTOs. Tables
carry a stable `tbl[n]` id/address, rows/columns, grid widths, row heights/
rules/header flags, merge counts, diagnostics and editability; cells carry
row/column, grid/row span, vMerge state, covered/origin, page rectangle,
paragraph/run addresses, shading, four-sided borders, horizontal/vertical
alignment and an editable address. Covered cells reuse the origin rectangle
and are neither painted nor hit as separate cells; row/grid inconsistencies,
nested tables and non-rectangular merges keep a renderable table with a
readable Chinese diagnostic and disable structural edits.

Every M4 command rewrites only the selected table XML span through a
source-pinned `SplicePlan`: `insert_table_row`/`delete_table_row`,
`insert_table_column`/`delete_table_column`, `set_table_column_width`,
`set_table_row_height`, `merge_table_cells`, `split_table_cell`,
`set_table_cell_shading`, `set_table_cell_borders`,
`set_table_cell_horizontal_alignment` and
`set_table_cell_vertical_alignment`. Row/column edits update `w:tblGrid`,
grid spans, vMerge continuations and `w:tcW`; inserting through a vertical
merge extends rowSpan, deleting a merge-origin row promotes the next row, and
deleting a column shrinks spans without a dangling grid. Width edits update
the grid and every related `w:tcW`/`w:tblW` plus fixed layout; height edits
write `w:trHeight` with Auto/AtLeast. `pagelayout@0.8.5` ignores
`hRule=exact`, so exact height is explicitly `Unsupported` and the UI
disables it rather than claiming success.

Merge accepts only a rectangle and requires an origin at its left-top.
`KeepOrigin` keeps only the origin text; `AppendText` explicitly appends every
non-empty covered cell paragraph to the origin and the chosen policy is shown
before save. Split restores a 1x1 grid, keeps origin text in the left-top cell,
clears continuation cells and merge marks. Covered-cell run writes are
rejected. Shading writes solid `w:shd` and can be cleared; four-sided borders
write single-line `w:tcBorders` and can be cleared per side; horizontal
alignment writes `w:jc` and vertical alignment writes `w:vAlign`. Each edit is
read back immediately and compared, otherwise the command raises `EditFailed`.
Each command is one 50-step-bounded undo snapshot; pending CJK run edits are
committed before cell/table/page switches, structural/format commands, undo/
redo and save.

The checked-in `fixtures/mooffice-mowrite-m4.docx` is a real 4x4 CJK table
with an existing 2-column header merge, a 2-row vertical merge, 122/108/122/
108 pt grid widths, a 30 pt header row, shading, four-sided borders and
horizontal/vertical alignment, plus retained M2 PNG/JPEG media, six
first/even/default header/footer stories, two explicit page breaks and A4
portrait setup over at least three pages. Preservation tests inject an
unknown `customXml` part, perform column/row/width/height/merge/format edits,
save and reopen twice, and assert every non-`document.xml` ZIP part is
byte-identical, the unknown part and both images survive, all six stories,
both page breaks and A4 setup remain, and the 4x4 structure/dimensions/
formats/text are stable. Native PDF evidence exports after append-merge, green
shading, 128 pt width and 48 pt atLeast height: `pdfinfo` reports 3 A4
595.3x841.9 pts pages and 219579 bytes; `pdftotext` includes 项目 A /
负责人：张伟; `pdfimages` lists real 240x135 PNG/JPEG; `pdftoppm` page 3
contains the updated borders, merged-cell shading and grid geometry. The
2160x1440 Skia capture has `renderer=skia`, `diagnostics=[]`, and SHA-256
`ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`; it shows
the real table, selected merged origin `tbl[1]/tr[3]/tc[3]`, both inspectors
and the M4 status line. Known limits are no nested-table structural editing,
non-rectangular or cross-table merges, complex/theme/diagonal borders,
in-cell charts/formulas/form fields, image insertion/replacement/crop,
footnotes/endnotes, columns, multi-section editing, rich header/footer fields,
or exact row-height layout; unsupported content keeps its XML and a
readable disabled diagnostic. DOCX I/O and PDF remain native-only under
wasm-gc, with a same-shaped DTO stub.

MoWrite M2 remains regression-covered: real table DTOs and pagelayout
geometry, table-cell selection and run-level text/format editing with splice
save/reopen, real embedded PNG/JPEG rendering with byte-for-byte media and
relationship preservation, and native-only full-document PDF export.

The eight-package native headless gate passes 324/324 tests; native and
wasm-gc `moon check --deny-warn` and `moon fmt --check` pass. The real
2160x1440 MoSheet M3 offscreen Skia capture has `renderer=skia`,
`diagnostics=[]`, and SHA-256
`5f6cee1217b9f20a2a62c5e2127f9e5206b088fae1f39ef7103be19ab777ffef`.
The real 2160x1440 MoSheet M4 capture also has `renderer=skia`,
`diagnostics=[]`, and SHA-256
`468df26beb3d307715786f68d5b433755b29fc12d3051c3f676adf0741612ea7`;
it shows the CJK merged title, A4:B4 selection, validation/comment panels and
markers, and the M4 status line.
The real 2160x1440 MoWrite M3 offscreen Skia capture has `renderer=skia`,
`diagnostics=[]`, and SHA-256
`bfc8e54cab03671d146cc01f4691c5bf8d33df95b144165b637a4d333fd2e55c`;
it shows page 2's even header/footer, the explicit-break rail, the page-setup
panel and the status bar. Evidence is in
`docs/evidence/mowrite-m3-screenshot-skia.json` and
`docs/evidence/mowrite-m3-screenshot-checks.txt`. The real 2160x1440 MoWrite
M4 offscreen Skia capture also has `renderer=skia`, `diagnostics=[]`, and
SHA-256 `ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`;
it shows the real 4x4 table, merged origin `tbl[1]/tr[3]/tc[3]`, structure/
format inspectors and status bar. Evidence is in
`docs/evidence/mowrite-m4.json`,
`docs/evidence/mowrite-m4-screenshot-skia.json` and
`docs/evidence/mowrite-m4-screenshot-checks.txt`. Known limits are MoWrite M3
plain-text default header/footer editing only (first/even variants are
read/render parity), no footnotes/endnotes, columns, multi-section editing,
rich header/footer/fields or creating missing stories, `w:sectPr` page/
margin-only writeback, explicit `w:br type=page` detection only, and
native-only DOCX/PDF under wasm-gc; MoSheet
chart types limited to Col/Bar/Line/Pie, no chart style/data-label/trendline
fidelity or drag/resize, the basic conditional-format subset, unsupported
split panes, and no native XLSX I/O under wasm-gc, print or PDF; MoSheet M4
limits are rectangular non-overlapping merge only, no
nested/cross-sheet merge, inline-list validation only (with upstream
`show_drop_down=false` readback), and classic plain-text comments only with no
replies/threads/rich text/images/author management; MoSheet M5 limits are
view-only non-persisted filtering, pure-value rectangle sorting only (no
formula-reference translation or structural sort), formula replacement only
for legal formula text, and no per-cell progress UI for replace-all; MoSlide M3 limits remain
bar/line/pie, chart rebuild style reset,
graphic-frame PDF unsupported; M4 added typed, editable entrance animations
and M5 plays them in presentation; MoWrite M2
limits remain run-level text formatting, read-only images, PNG/JPEG only, and
no full DOCX/PDF fidelity; MoWrite M4 limits are no nested-table structural
editing, non-rectangular/cross-table merge, complex/theme/diagonal borders,
in-cell charts/formulas/form fields, image insertion/replacement/crop,
footnotes/endnotes, columns, multi-section editing, rich header/footer fields,
or exact row-height layout. MoSlide M0-M5, MoSheet M0-M5, and MoWrite M0-M5
remain regression-covered, and MoWrite M5 is covered by the same
324-test gate. The PR is open for owner review and must not be merged by
the worker.
