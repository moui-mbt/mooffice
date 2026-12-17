# MoOffice 里程碑

MoOffice 的产品顺序是 MoSlide → MoSheet → MoWrite。当前 `main` 上
MoSlide M0–M5、MoSheet M0–M5 与 MoWrite M0–M5 均已合并。MoWrite M5
由 PR #19 合并到 `f56c5342`；UI v4 由 PR #23 合并到 `7abcd294`，原生
文件对话框由 PR #22 合并到 `2261986e`，README 截图刷新由 PR #24 合并到
`9950d2b9`。不带参数启动仍默认进入 MoSlide。

以下小节按里程碑记录当时交付的能力、验证边界与证据。后续里程碑可能扩展
其中已有能力；当前产品能力以根目录 README 和最新里程碑为准。

## 总览

| 应用 | M0 | M1 | M2 | M3 | M4 | M5 |
| --- | --- | --- | --- | --- | --- | --- |
| MoSlide | PPTX 打开/渲染/标题编辑/保存重开 | 选择、移动缩放、原位文本、幻灯片管理、undo/redo | PNG/JPEG、多 run 富文本、native PDF | 真实图表、切换、演讲者备注 | 真实表格、typed 入场动画、预览 | 全窗口演示、键盘/计时/备注/黑屏、native fullscreen |
| MoSheet | XLSX 打开、虚拟网格、单元格/公式栏编辑 | 范围选择、复制粘贴、行列尺寸、基础格式 | 公式重算、数字格式、工作表管理 | 图表、条件格式、冻结窗格 | 合并、inline list 验证、纯文本批注 | 查找替换、纯值矩形排序、视图筛选 |
| MoWrite | DOCX 打开、真实页面、段落编辑、splice 保存 | 全篇分页、多 run 富文本、段落操作 | 表格、内嵌图片、cell 编辑、native PDF | 页眉页脚、显式分页符、单节页面设置 | 表格结构/格式、合并拆分、列宽行高 | 查找替换、CJK/Unicode 统计、跨页导航 |

MoOffice 是单个 MoUI 壳应用。标题栏的平面工作区 tab 在 MoSlide、MoSheet
与 MoWrite 之间切换，每个工作区各自保留文档、选择、dirty、保存路径与
历史；这不是完整的多文档 `DocumentSession` 重构。

## 合并记录

以下记录保留各里程碑与外壳迭代的 PR 和合并提交，便于追溯历史；根目录
README 只保留当前能力概述。

| 合并 | 里程碑 | 提交 |
| --- | --- | --- |
| PR #1 | MoSlide M0：PPTX 打开、真实渲染、标题编辑、保存重开 | `070f533` |
| PR #2 | MoSlide M1：选择/handle、移动缩放、原位文本、幻灯片管理、undo/redo | `7a86b80` |
| PR #3 | MoSheet M0：XLSX 打开、虚拟网格、单元格/公式栏编辑、保存重开 | `fbf938b` |
| PR #4 | MoWrite M0：DOCX 打开、真实页面、段落编辑、splice 保存重开 | `483df70` |
| PR #5 | MoSlide M2：真实 PNG/JPEG、多 run 富文本、native PDF | `64dbbf2` |
| PR #6 | MoSheet M1：范围选择、复制粘贴、行列尺寸、基础格式 | `cd1bc2d` |
| PR #7 | MoWrite M1：全篇分页、多 run 富文本、段落编辑、round-trip | `95a8ea0` |
| PR #8 | MoSheet M2：公式重算/错误、数字格式、工作表管理、round-trip | `df03fae` |
| PR #9 | MoWrite M2：3×3 表格、cell 编辑、真实 PNG/JPEG、native PDF | `6103c91` |
| PR #10 | MoSlide M3：真实 bar/line/pie 图表、插入/数据编辑、切换、演讲者备注 | `1d9842f` |
| PR #11 | MoSheet M3：真实 chart 读取/渲染/插入/删除、条件格式、冻结窗格 | `5a479ba` |
| PR #12 | MoWrite M3：页眉页脚、显式分页符、单节页面设置、PDF furniture 回归 | `bb9e0df` |
| PR #13 | MoSlide M4：真实 table graphic frame、cell/行列编辑、typed 入场动画、预览、PDF Unsupported | `ea0d201` |
| PR #14 | MoSheet M4：合并单元格、inline list 验证、纯文本批注 | `86bde25` |
| PR #15 | MoWrite M4：表格增删行列/合并拆分、列宽行高、底纹边框对齐、splice round-trip、PDF | `8c6da1d` |
| PR #16 | MoSlide M5：全窗口演示、typed 入场/切换、键盘/计时/备注/黑屏、native fullscreen | `6b48d54` |
| PR #17 | MoSheet M5：查找替换、纯值矩形排序、表头视图筛选、Skia 证据 | `316664a` |
| PR #18 | 统一 MoUI 外壳与工作区体验 | `3420797` |
| PR #19 | MoWrite M5：文档查找替换、CJK/Unicode 统计、跨页命中导航、真实 DOCX round-trip、Skia 证据 | `f56c534` |
| PR #20 | UI v2：Ribbon、画布层次与卡片式检查器 | `7db718d` |
| PR #21 | UI v3：视觉细化 | `1848d6f` |
| PR #22 | 原生打开与另存为文件流程 | `2261986` |
| PR #23 | UI v4：Office/WPS 式桌面化重构 | `7abcd29` |
| PR #24 | README 截图刷新到 UI v4 | `9950d2b` |

## MoSlide

### M5 演示模式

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
  “窗口内演示”，F 按钮 disabled；UI 不把窗口内演示说成原生全屏。
- **wasm-gc**：app/editor 的 presentation 状态、view、DTO 渲染保持同形；
  wasm 平台接 `web_timer_source` 与 web window controls，静态 PDF 仍是
  native-only stub，演示状态不泄漏到 PDF。
- **测试与证据**：`presentation_test.mbt` 覆盖 cue 顺序/auto、真实毫秒
  进度、跨页回退、Home/End、快速连按、seek、黑屏/备注/空 deck 和
  unsupported 诊断；`presentation_renderer_test.mbt` 覆盖 letterbox、
  mid-cue Fade/FlyIn/Wipe、无 chrome、三种 transition 与延迟 Appear；
  `app/moslide_m5_test.mbt` 覆盖进入/退出恢复、F5/Shift+F5、快捷键隔离、
  pending 文本提交不新增 undo、计时、native fullscreen 请求与 PDF 隔离。
  fixture 的第 2 页有真实 On Click Fade + With Previous FlyIn/Wipe +
  After Previous Appear 与非空备注，第 3 页无备注；截图和像素/OCR/哈希
  证据见 `images/moslide-m5.png` 与 `evidence/moslide-m5-*`。
- **已知限制**：不实现投影仪多屏/演示者窗口、视频/音频、路径动画、退出/
  强调/动作触发器、SmartArt 动画或真实 PowerPoint 级缓动；动画/切换只
  覆盖 DTO 中的基础子集，未识别 effect 保留原 XML 并显示诊断。无原生
  fullscreen 的宿主只做窗口内演示，不伪造“已全屏”。

![MoSlide M5](images/moslide-m5.png)

上图为真实 offscreen Skia 渲染的 MoSlide M5（2160×1440）：无编辑器
toolbar/缩略图/检查器/标尺/选择框，只有演示头部、4:3 letterbox 画布、
真实第 2 页内容、右侧演讲者备注和底部控制提示。截图通过公开
`Msg`/`update` 进入演示、把真实 clock 推进到 `01:05`、seek 到第 2 页
Fade/FlyIn/Wipe 同组动画的中段并打开备注；标题处于 500 ms Fade 的
80% 透明态，正文处于 800 ms FlyIn Right 的 50% 位移/透明态，卡片处于
700 ms Wipe Up 的 57% 揭示态，After Previous 的 Appear target 尚未出现。
头部显示 `第 2 / 5 页`、`Step 1/2`、`备注开 · 窗口内演示`；native
fullscreen 不可用时明确标注窗口内演示，不伪造全屏。原始 JSON 见
[`evidence/moslide-m5-screenshot-skia.json`](evidence/moslide-m5-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`evidence/moslide-m5-screenshot-checks.txt`](evidence/moslide-m5-screenshot-checks.txt)。

M5 本地门禁：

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

### M4 真实表格与入场动画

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
  frame。

![MoSlide M4](images/moslide-m4.png)

上图为真实 offscreen Skia 渲染的 MoSlide M4（2160×1440）：画布显示从
`../fixtures/mooffice-demo.pptx` 真实 `<p:graphicFrame>`/`<a:tbl>` 解析出的
3×3 CJK 表格，含一个跨两列的合并 cell；选中表格与合并 origin cell 后，
右侧同时展开“表格”和“动画”面板。动画面板显示 step 1/2/3 的
Fade、FlyIn Right、Wipe Up，状态栏显示 `动画预览 2/3 · 100%`。表格检查器
显示真实行列/grid、选中 cell 坐标与合并只读限制。截图由
`../tools/screenshot_moslide_m4/` 通过公开 `Msg`/`update` 路径构造，renderer
只消费 `MoTable`/`MoAnimation` DTO，不使用图片占位或假动画。原始 JSON 见
[`evidence/moslide-m4-screenshot-skia.json`](evidence/moslide-m4-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`evidence/moslide-m4-screenshot-checks.txt`](evidence/moslide-m4-screenshot-checks.txt)。

M4 本地验证命令：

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

### M3 图表、切换与备注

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

![MoSlide M3](images/moslide-m3.png)

上图为真实 offscreen Skia 渲染的 MoSlide M3（2160×1440）：中间画布显示从
`../fixtures/mooffice-demo.pptx` 真实 chart part 解析出的 bar 图表（2 categories
× 2 series），带选中 frame 与 8 个 handle；右侧同时显示可折叠“图表数据”、
“切换”与“备注”区域，其中切换为 `Fade / Medium / 5s`，备注为真实 2 段。
这是 MoSlide M3 的历史截图；MoSlide M5 为演示 fixture 将 2 段演讲者备注
移到第 2 页，并把第 3 页改为空备注以验证“本页无备注”状态，M3 的
chart/transition/notes 能力本身不变。
底部状态栏显示图表类型/诊断、切换摘要、备注段数、dirty 与 undo/redo。
截图由 `../tools/screenshot_moslide_m3/` 通过公开 `Msg`/`update` 路径构造，
渲染器只消费 `MoChart` DTO，不使用占位图。原始 JSON 见
[`evidence/moslide-m3-screenshot-skia.json`](evidence/moslide-m3-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`evidence/moslide-m3-screenshot-checks.txt`](evidence/moslide-m3-screenshot-checks.txt)。

### M2 图片、富文本与 native PDF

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

![MoSlide M2](images/moslide-m2.png)

上图为真实 offscreen Skia 渲染的 MoSlide M2：左侧为真实内容缩略图，中间同时
显示真实 PNG 图片与三 run 混合格式 CJK 文本（粗体海军蓝 / 斜体青绿 / 下划线
橙色），右侧为可折叠“文字”检查器中的段落与 run 列表，底部状态栏显示当前
`run p1/r2` 以及真实 PDF 导出的 `moslide-demo.pdf · 2 页 · 148400 字节`。
截图由 `../tools/screenshot_moslide_m2/` 通过公开 `Msg`/`update` 路径构造，不使用
占位图或假导出状态。

### M2 后的 M1/M0 回归

MoSlide M0/M1 基础行为保持可用：demo 与 CLI `.pptx` 打开、真实内容缩略图、自绘
slide canvas、shape 选择与 8 handles、拖动/缩放、复制/层级、任意文本 shape 原位
编辑、格式命令、shape/slide 管理、有界 undo/redo 和保存重开均未回退。M2 在此
基础上增加真实 PNG/JPEG、multi-run 富文本和 native PDF；M3 保留这些路径并新增
图表、切换与备注。历史截图见 [`images/moslide-m1.png`](images/moslide-m1.png)
与 [`images/moslide-m0.png`](images/moslide-m0.png)。

## MoWrite

### M5 查找、替换、统计与跨页导航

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
- **Fixture 与证据**：`../fixtures/mooffice-mowrite-m5.docx` 是检查入的真实
  DOCX，3 页，含中英文/CJK、大小写/整词/子串场景、emoji、正文与表格
  同一搜索词、跨段落重复词、M3 六条页眉页脚 story、A4 portrait、两个
  显式分页符与保留的 4×4 表格结构。fixture 统计固定为
  `字符 445 / 汉字 220 / 词 245 / 段落 25 / 表格 1 / 页 3`。
  四张真实 offscreen Skia 截图（`renderer=skia`、截图工具
  `diagnostics=[]`）分别覆盖查找/跨页表格命中、替换计数、完整统计与
  720×480 紧凑状态，尺寸与 SHA-256 见
  `evidence/mowrite-m5.json` 与
  `evidence/mowrite-m5-screenshot-checks.txt`。`moui agent inspect`
  在 stats/narrow 状态另有一条 Skia text-layout warning，检查记录中如实
  标注，不把它伪报成无诊断。
- **测试与限制**：M5 引擎/app 测试覆盖下一处/上一处/wrap、大小写/整词/
  CJK 规则、正文与表格顺序、跨页页映射、替换当前/全部计数、重复/未匹配、
  save/reopen 与 run 格式保留、失败无半截文档、50 步边界、CJK/emoji
  字符边界、表格/页眉页脚/页面设置不回归、统计更新与重开、页码跳转与
  滚动可见区。M5 交付时完整八包 native 门禁为 **324 passed / 0 failed**；
  当前含 UI v4 的门禁为 **339 passed / 0 failed**。
  已知限制：不做正则/跨文档搜索、公式/页眉页脚/文本框正文搜索、批注/
  修订/协作；wasm-gc 下搜索/统计保持同形只读 stub，DOCX
  替换与保存明确 native-only；跨 run 替换只保留首 run 格式，高亮为 run
  粒度。M5 不修改 MoSlide/MoSheet DTO 或引擎。

![MoWrite M5 查找](images/mowrite-m5-find-1440x900.png)

上图为真实 offscreen Skia 渲染的 MoWrite M5 查找状态（2880×1800，
1440×900 logical @2x）：加载检查入的 `../fixtures/mooffice-mowrite-m5.docx`，
在工具栏打开“查找 ▲”，搜索 `MoOffice` 并从当前选区前进到第 7/10 个命中；
命中位于第 2 页真实表格 cell `tbl[1]/tr[2]/tc[1]`，画布显示蓝色 run 级
高亮，浮层显示“位置 7 / 10”“命中 7/10 · 第 2 页”、cell/段落地址与
可读范围说明。查找/替换/统计浮层不挤压纸张，右侧文本检查器仍显示真实
cell 段落/run。其他证据：
[替换与计数（2560×1600）](images/mowrite-m5-replace-1280x800.png) ·
[完整 CJK 统计（2560×1600）](images/mowrite-m5-stats-1280x800.png) ·
[720×480 窄窗口（1440×960）](images/mowrite-m5-narrow-720x480.png)。
原始 JSON、尺寸/SHA-256/OCR/语义检查与已知 inspect-only 文本布局告警见
[`evidence/mowrite-m5-screenshot-skia.json`](evidence/mowrite-m5-screenshot-skia.json)、
[`evidence/mowrite-m5-screenshot-checks.txt`](evidence/mowrite-m5-screenshot-checks.txt)
与 [`evidence/mowrite-m5.json`](evidence/mowrite-m5.json)。

M5 本地门禁：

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

### M4 表格结构与格式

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
  `../tools/mowrite_m4_pdf_export/` 对检查入 fixture 执行真实 append 合并、
  绿色底纹、128 pt 列宽与 48 pt atLeast 行高，保存/重开两次后导出
  `evidence/mowrite-m4.pdf`：`pdfinfo` 为 3 页 A4
  595.3×841.9 pts，`pdftotext` 可见合并后的 `项目 A`/`负责人：张伟` 与
  表头文本，`pdfimages` 列出真实 240×135 PNG/JPEG，`pdftoppm` 第 3 页
  像素包含更新后的表格边框、合并 cell 底纹与列宽/行高几何。
  `../fixtures/mooffice-mowrite-m4.docx` 是 4×4 CJK 表格（已有 2 列表头
  合并、2 行竖合并、122/108/122/108 pt 列宽、30 pt 表头行、底纹/边框/
  对齐）、M2 PNG/JPEG、M3 三种 header/footer、两个显式分页符与 A4
  portrait 的多页 fixture；生成器在 `../tools/docx_fixture/`，产物为真实
  检入 DOCX，不是 DTO-only 假数据。
- **UI 与截图**：MoWrite 顶部有“表格结构”“单元格格式”两个入口，右侧
  304 pt 折叠面板不挤压页面；结构面板显示表格 `4×4`、合并数、cell 行列/
  跨度、当前列宽/行高与 pt/cm 输入，格式面板显示底纹、四边边框和水平/
  垂直对齐。不可用按钮 disabled 并显示只读/native-only 原因；状态栏显示
  当前页/总页数、dirty、表格/cell、`4x4`、`merged N`、诊断与 PDF 状态。
  `../tools/screenshot_mowrite_m4/` 通过公开 `Msg`/`update` 加载 fixture、
  选中 `tbl[1]/tr[3]/tc[3]` 并展开两个面板，生成 2160×1440
  `images/mowrite-m4.png`：renderer=`skia`、diagnostics=`[]`、
  SHA-256 `ffb44e922ed786672b93d332762cf9e2fcf8660560979316ef14778d8056027b`。
- **不做的范围**：M4 不编辑嵌套表格结构、非矩形 merge、复杂/主题边框、
  斜线、单元格内图表/公式/表单域、图片插入/替换/裁剪、脚注/尾注、分栏、
  多节页面设置、复杂页眉页脚域或跨文档复制；遇到上述内容保留原 XML、
  可读诊断与 disabled UI，不伪装成功。

![MoWrite M4](images/mowrite-m4.png)

上图为真实 offscreen Skia 渲染的 MoWrite M4（2160×1440）：加载检查入的
`../fixtures/mooffice-mowrite-m4.docx` 后切到第 3 页，画布显示真实 4×4 CJK
表格的已有 2 列表头合并、跨 2 行竖合并、四边边框、蓝/黄底纹和
122/108/122/108 pt 列宽；选中合并 origin `tbl[1]/tr[3]/tc[3]`（1×2 跨度）
并同时展开“表格结构”和“单元格格式”面板，面板显示当前列宽 `122 pt`、
行高 `40pt`、`128`/`36` 输入草稿、插删行列、矩形合并/拆分、底纹、四边
单线边框和水平/垂直对齐。底部状态栏显示 MoWrite、`第 3/3 页`、dirty、
`tbl[1]`、`4x4`、`merged 2`、诊断、PDF 状态与 undo/redo。截图由
`../tools/screenshot_mowrite_m4/` 只经公开 `Msg`/`update` 构造，只消费
MoOffice DTO；原始 JSON 为
[`evidence/mowrite-m4-screenshot-skia.json`](evidence/mowrite-m4-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`evidence/mowrite-m4-screenshot-checks.txt`](evidence/mowrite-m4-screenshot-checks.txt)。

### M3 页眉页脚、分页符与页面设置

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
  save、reopen，再导出 `evidence/mowrite-m3.pdf`：`pdfinfo` 为
  3 页、595.3×841.9 pts A4 portrait；`pdftotext` 每页分别包含首页/
  偶数页/默认 header+footer；`pdfimages`/`pdftoppm` 证明第 3 页真实
  PNG/JPEG 与表格仍渲染。同一工具再应用 Letter Landscape + 54 pt
  margins + 24 pt header/footer，导出
  `evidence/mowrite-m3-letter-landscape.pdf`，`pdfinfo` 为
  792×612 pts 且 header/footer 文本仍在。wasm-gc 保持同形
  `docx_stub`，PDF 明确 native-only。
- **不做的范围**：M3 不承诺脚注/尾注、分栏、多节页面设置/分节符编辑、
  页眉页脚富文本/页码域/目录域/表格编辑，也不从不存在的 story 新建
  part；不提供打印、协作或实时预览。`pagelayout` README
  明确的 footnotes/endnotes、columns 与多节 paragraph section geometry
  限制继续存在。

![MoWrite M3](images/mowrite-m3.png)

上图为真实 offscreen Skia 渲染的 MoWrite M3（2160×1440）：加载检查入的
`../fixtures/mooffice-mowrite-m3.docx` 后切到第 2 页（状态栏
`第 2/3 页`），画布显示 evenAndOdd 规则下的 `MoOffice 偶数页机密` 页眉与
`偶数页内部文档` 页脚，页眉/页脚与正文内容区分离。右侧同时展开“页面设置”
面板，显示 A4、纵向、`595×841 pt`、非对称页边距 72/54/63/81 pt 与
30/27 pt header/footer distance；底部状态栏显示 dirty、页眉页脚状态、
A4·纵向、显式分页符 2、选中段落/run 与撤销/重做。截图由
`../tools/screenshot_mowrite_m3/` 通过公开 `Msg`/`update` 路径构造，只消费
MoOffice DTO，不使用占位页或假数据。

### M2 表格、图片与 native PDF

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

![MoWrite M2](images/mowrite-m2.png)

上图为真实 offscreen Skia 渲染的 MoWrite M2（2160×1440）：加载程序化 3 页
fixture 后切到第 3 页（状态栏 `第 3/3 页`），画布显示 `pagelayout` 生成的真实
3×3 表格边框/列宽/行高与 CJK 表头/数据 cell，以及内嵌 PNG 与 JPEG 的真实像素
内容（不是占位框）。已通过公开 `Msg`/`update` 点击选中
`tbl[1]/tr[2]/tc[2]`，把数据 cell 编辑为 `单元格2-2 已编辑 · M2 Skia` 并应用
粗体；右侧“文本”检查器显示单元格地址、行列、cell 内段落/run 与格式。底部状态
栏显示 `PDF fixtures/mowrite-demo.pdf · 3 页 · 215421 字节`，该 PDF 由当前内存
DOCX 经 native `render_docx` + `render_pdf` 生成。截图由
`../tools/screenshot_mowrite_m2/` 通过公开 `Msg`/`update` 路径构造，不使用占位图。

### M1 全篇分页与多 run 编辑

![MoWrite M1](images/mowrite-m1.png)

上图为真实 offscreen Skia 渲染的 MoWrite M1：加载程序化 3 页 fixture，左侧页面
栏从 `1..N` 列出页面并高亮当前页，中间显示第 2 页真实 `pagelayout` 排版纸张，
页内三 run 混合格式 CJK 文本（粗体海军蓝 / 斜体青绿 / 下划线橙色）逐 run
绘制；已通过公开 `Msg`/`update` 编辑中间 run 为
`多 run 已编辑 · CJK 截图` 并应用粗体、下划线、18pt、橙色和居中。右侧“文本”
检查器显示 `p[9]` 与 `run p[9]/r[2]` 的选中态和格式，底部状态栏显示
`第 2/3 页`、`未保存`、`撤销6/重做0`、`缩放100%` 和当前段落/run 地址。截图由
`../tools/screenshot_mowrite_m1/` 通过公开 `Msg`/`update` 路径构造，不使用占位图。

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
  工具栏的 B/I/U、字号和颜色只作用于当前 run；段落左/中/右对齐只作用于当前段落。
  文本编辑即时预览，切换段落/页面/文档或保存前提交；编辑一个 run 不会重写其他 run。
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

### M0 DOCX 打开、编辑与 splice 保存

![MoWrite M0](images/mowrite-m0.png)

上图为 MoWrite M0 的历史截图（真实 offscreen Skia 渲染）：显示首页纸张、
`pagelayout` 生成的 CJK 排版文字、左侧页码列表、已提交的 CJK 段落修改、
选中的正文段落、底部段落编辑框、dirty 状态、段落地址与 zoom/undo 状态。
截图由 `../tools/screenshot_mowrite_m0/` 通过公开 `Msg`/`update` 路径构造。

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

## MoSheet

### M5 查找、替换、排序与视图筛选

![MoSheet M5](images/mosheet-m5.png)

上图为真实 offscreen Skia 渲染的 MoSheet M5（2160×1440）：加载
`../fixtures/mooffice-sheet-m5.xlsx` 的第 6 个工作表，先对真实 `A1:D5` CJK
纯值表按 B 列升序排序，再查找 `苹果派` 并在 F6 命中，随后按 A 列保持
`华东`、隐藏其余 3 行并展开筛选下拉。截图同时显示查找替换与替换目标、
排序 key/方向、筛选列/活动状态/隐藏行数、真实 CJK 表格、公式 `ALPHA`
和完整状态栏。原始 JSON 见
[`evidence/mosheet-m5-screenshot-skia.json`](evidence/mosheet-m5-screenshot-skia.json)，
尺寸/SHA-256/像素/OCR/命令检查见
[`evidence/mosheet-m5-screenshot-checks.txt`](evidence/mosheet-m5-screenshot-checks.txt)，
交付证据见 [`evidence/mosheet-m5.json`](evidence/mosheet-m5.json)。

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
- **Fixture 与证据**：`../fixtures/mooffice-sheet-m5.xlsx` 有 6 个 sheet，
  当前活动 sheet 为 `M5 查找排序筛选`。`A1:D5` 为 CJK/数字/布尔/空白混合
  纯值表；`F1:H6` 含 `Alpha`/`alpha`/`Apple pie`/`苹果派` 和 `H6`
  `=UPPER(F2)` 公式；同一 workbook 保留 M3 chart/CF/freeze 与 M4
  merge/validation/comment。`../tools/screenshot_mosheet_m5/` 通过公开
  `Msg`/`update` 构造截图状态，不使用占位图。M5 测试覆盖查找大小写/
  整格/范围/公式、替换类型公式跳过与合法公式重算、排序升/降序/CJK/
  布尔/空白稳定、结构拒绝、筛选隐藏行隔离、保存重开、50 步历史和
  M2/M3/M4 回归；M5 交付时 native 门禁为 324/324，当前为 339/339。
- **wasm-gc**：`engines/xlsx_stub/` 同步 M5 DTO/API 形状；
  `find_all`/`find_next`/`find_previous`/`replace_at`/`replace_all`/
  `sort_range`/`filter_values`/`build_filter_state` 在 wasm-gc 下明确
  返回 native-only，不伪装 XLSX I/O。

M5 已知限制：筛选为当前会话视图，不写回 `autoFilter`/hidden 行，
关闭后不会持久化；排序只接受纯值矩形范围，不翻译相对公式引用，也不
支持合并/验证/批注结构排序；替换公式只接受合法公式文本，普通文本替换
不会把公式缓存值伪装成公式；不提供打印、协作、实时预览
或逐格替换进度条。无匹配、范围/公式/合并/验证/批注拒绝和 wasm-gc
边界都在 UI 中显示可读中文诊断。

### M4 合并、验证与批注

![MoSheet M4](images/mosheet-m4.png)

上图为真实 offscreen Skia 渲染的 MoSheet M4（2160×1440）：加载
`../fixtures/mooffice-sheet-m4.xlsx` 的第 5 个工作表，显示 `A1:C1` 真实合并标题
（CJK origin 文本只绘制一次、跨三列居中）、`A4:B4` 选中范围、真实
`B4:B6` inline list 验证标记、`A4` 与 `C4` 两个批注（C4 右上角红色三角）、
右侧同时展开的数据验证与批注面板，以及底部状态栏的
`合并1 验证3 批注2`、选区、dirty、选中 cell 验证/批注、M3 chart/CF/freeze
与撤销/重做。截图由 `../tools/screenshot_sheet_m4/` 通过公开 `Msg`/`update`
路径构造，renderer 只消费 MoOffice DTO，不使用占位图或假数据。原始 JSON 见
[`evidence/mosheet-m4-screenshot-skia.json`](evidence/mosheet-m4-screenshot-skia.json)，
尺寸/SHA-256/OCR/像素检查见
[`evidence/mosheet-m4-screenshot-checks.txt`](evidence/mosheet-m4-screenshot-checks.txt)。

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
  `../fixtures/mooffice-sheet-m4.xlsx` 含 5 个 sheet：`A1:C1` 三列 CJK 合并
  标题、`B4:B6` 三项 inline list（allow_blank）、`D4:D5` 两项 list
  （不允许空值）、`E4:E5` Unsupported range list、`A4`/`C4` 两个真实批注，
  并保留 M3 的 chart/CF/freeze 与 M0-M2 的 CJK、公式、数字格式、样式和
  多 sheet。测试覆盖 merge 与 chart anchor 重叠、CF/freeze 共存、
  在 covered cell 有批注时 merge/unmerge、保存重开、列表清除不丢其他
  range、非法提交保留草稿、批注损坏诊断，以及每个 M4 修改各一个快照和
  50 步历史上限。

M4 已知限制：只支持非重叠的单个矩形合并，不支持嵌套/跨表 merge；
已存在的 unsupported merge 保留只读并显示诊断。数据验证只支持
inline-list List，不支持数值区间、日期、文本长度、自定义公式、跨表 list
或 range-based list。批注只支持 classic 纯文本，不支持回复/线程、富文本、
图片、@提醒或作者权限。本依赖版本的 `add_data_validation_list` 读回
`show_drop_down=false`，DTO 如实暴露该上游行为，不会伪造成 true。

### M3 图表、条件格式与冻结

![MoSheet M3](images/mosheet-m3.png)

上图为真实 offscreen Skia 渲染的 MoSheet M3（2160×1440）：加载程序化 fixture
`../fixtures/mooffice-sheet-m3.xlsx`，显示真实 chart part 解析出的
`双系列柱状图`（2 categories × 2 series，anchored E2）、条件格式面板与
`B2:C3` 选中范围（dataBar + 三色 colorScale）、图标集和 cellIs 填充/字体、
冻结 1 行 + 1 列的冻结线/冻结表头，以及底部状态栏的选区、dirty、
`图表 3 · 条件格式 4 · 冻结 1 行 / 1 列`、撤销/重做与缩放。截图由
`../tools/screenshot_sheet_m3/` 通过公开 `Msg`/`update` 路径构造，renderer 只消费
`MoSheetChart`/`MoConditionalFormat`/`MoFreezePanes` DTO，不使用占位图。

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

M3 的证据 fixture 为 `../fixtures/mooffice-sheet-m3.xlsx`（`../tools/xlsx_fixture/`
生成）：真实 Col chart（2 categories × 2 series，`A2:A3`/`B2:C3`）、Line
chart（3×1，`A6:A8`/`B6:B8`）、Pie chart（4 categories，`A11:A14`/
`B11:B14`）、dataBar/colorScale/iconSet/cellIs 各一条规则、冻结 1 行+1 列，
并保留 M0/M1/M2 的 CJK、公式、数字格式、样式与多 sheet。native 测试覆盖
chart kind/series range/跨表/损坏 range 诊断、四种 DTO 渲染非空像素、
按选区插入/删除 chart、undo/redo、保存重开、CF 读/渲染/应用/清除/重开、
多规则与 unsupported 保留、freeze 读取/设置/取消/重开/滚动与编辑坐标，以及
三编辑器切换与默认 MoSlide 回归。

### M2 公式重算、数字格式与工作表管理

![MoSheet M2](images/mosheet-m2.png)

上图为真实 offscreen Skia 渲染的 MoSheet M2：加载程序化 fixture
`../fixtures/mooffice-sheet.xlsx`，切到 `计算` sheet（`2/3`），在 `D5` anchor
后用 Shift+方向键扩展到 `A3:D5`（`3×4`），活动单元格落回公式格 `A3`。
公式栏显示原始公式 `=SUM(A1:A2)`，网格同时显示新鲜计算值 `5`；`B1=A3*2`
与跨表 `汇总!B2='计算'!A3+1` 参与同一重算。网格可见 General、`1234.50`、
`12.34%`、`¥1,234.50`、`$1,234.50` 等数字格式结果，底部 3 个工作表标签
`M1 证据 / 计算 / 汇总` 与当前表状态、`重算 16/16 个公式 · 循环 1`、
`使用范围 A1:E7`、范围选择和 M1 的粗体/`#E2EFDA` 填充同时可见。截图由
`../tools/screenshot_sheet_m2/` 通过公开 `Msg`/`update` 路径构造，不使用占位图。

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
  重命名。该限制在 UI 中可见。
- **不做的范围**：M2 本身不扩展 mbtexcel 的 300+ 函数集合、不做公式复制时的
  相对引用平移、不实现 3D/外部引用、透视表、数据验证、图片/批注或打印；
  图表、条件格式与冻结窗格已在后续 M3 交付。上述限制不会用
  静态缓存或空白静默伪装。

### M1 范围、剪贴板、行列尺寸与基础格式

![MoSheet M1](images/mosheet-m1.png)

上图为真实 offscreen Skia 渲染的 MoSheet M1：加载程序化 fixture
`../fixtures/mooffice-sheet.xlsx`，显示规范化范围 `B2:D6`（`5×3`）、活动单元格
`B2` 边框、范围半透明高亮与行列头选中态；粗体/深蓝填充/居中中文表头、公式
列、30/24/28/34 pt 行高和 18/11/13/15 字符列宽均来自真实 XLSX。底部同时显示
格式工具栏、名称框/状态栏范围与“剪贴板 仅应用内”（offscreen 无窗口剪贴板上
下文）。截图由 `../tools/screenshot_sheet_m1/` 通过公开 `Msg`/`update` 路径构造，
不使用占位图。

- 可从 CLI 参数打开 `.xlsx` / `.xlsm`，也可加载内置演示或程序化 fixture
  `../fixtures/mooffice-sheet.xlsx`；原生平台入口读取文件字节并注入 app，app 按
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
  **不做相对引用翻译**，状态栏明确这一点。剪贴板矩阵不复制样式；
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

### M0 基线截图

MoSheet M0 建立 CLI `.xlsx` 打开、虚拟网格、单元格/公式栏编辑与保存重开。
历史截图见 [`images/mosheet-m0.png`](images/mosheet-m0.png)；后续 M1-M5
继续沿用同一 sparse workbook、grid viewport 与 workspace 状态隔离。

## 回归

MoSlide M0/M1、MoSheet M0/M1/M2/M3/M4 与 MoWrite M0/M1/M2/M3/M4 在后续
里程碑中持续作为回归门禁。最近一次八包 native 门禁为 **339 passed /
0 failed**，覆盖三个工作区的文档、selection、dirty 与历史隔离，以及
MoSlide→MoSheet→MoWrite→MoSlide 的切换回归。根 README 的
[开发与验证](../README.md#开发与验证) 与
[development.md](development.md) 记录当前可运行命令；完整证据索引见
[evidence/ui-v4.md](evidence/ui-v4.md)。
