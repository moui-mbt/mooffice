# MoOffice UI v3 视觉精修证据

基线：`origin/main@7db718dc418587676abca1dcc94fb6e3ae35bdec`
（UI v2 已合并）。分支：`wzzc-dev/mooffice-ui-v3`。
MoUI：`0.10.7`。

本 PR 只修改 `app/` 的 UI 呈现与截图工具，不触碰
`engines/`、DTO、解析/保存、文档数据、renderer 坐标、缩放、命中测试或导出
结果。MoSheet 高级工具仍由 Ribbon `数据` tab 的真实按钮打开，所有新增的
关闭/收起、紧凑 rail 行和面板动作都连接到既有真实 `Msg`。

## v2 → v3 视觉策略

v2 已完成 Ribbon、Lucide 图标、画布景深和卡片属性面板，功能与信息结构
正确。v3 不再增加功能，重点是把工具从“第二个全宽工具条”还原到侧边上下文
面板，并降低重复边框、同级按钮和状态栏噪声：

- **MoSheet 网格优先**：条件格式、冻结窗格、数据验证、批注、查找替换、
  排序、筛选统一收纳到右侧 `ScrollView`“数据工具”面板。面板宽度复用
  `ui_sheet_panel_width(width)`；高级面板打开时不再保留全宽 M3/M4/M5
  行。Ribbon `数据` tab 和原有按钮仍是入口，消息不变。
- **安静表面**：左右 rail、属性面板和工具区从“每块四面描边”改为单一
  surface、细分割线和留白。选中态统一为淡蓝底 + 2 DIP 左侧强调线；普通
  行低干扰；工具栏内部用 1 DIP 竖线而不是厚卡片分隔。
- **统一文字层级**：标题栏文档名使用 `Subtitle`（20 DIP 行高），工作区
  副标题使用 `Caption`（15 DIP 行高）；`ui_title_height() = 44`，两行
  总内高大于 35 DIP，避免上一版 17/14 DIP 行高裁切。Ribbon tab、组标题、
  格式条和状态栏分别使用明确的 Control/Caption/Overline 层级。
- **单一强调操作**：标题栏保存仍是唯一有节制的实心 `Primary` 按钮；
  Ribbon 中的 primary 命令改为浅强调底 + 强调文字，避免多个实心按钮
  争抢注意力。悬停、选中、禁用和圆角由共享 `ui_ribbon_command` /
  `ui_rail_row` / `ui_inspector_card` helper 统一。
- **画布仍是中心**：MoSlide 灰桌面 + 白色 16:9 幻灯片；MoSheet 白色网格
  主体、安静行头/列头；MoWrite 灰桌面 + 居中纸张和统一页边。v3 通过更细
  的 rail/canvas 分割、统一的页面边界和面板表面强化景深，不改 renderer
  真实页面尺寸、对象位置、缩放、hit test 或导出。
- **响应式**：720 DIP 时 Ribbon 进入 compact，低频命令通过真实“更多工具”
  展开；左右 rail/面板收窄但不裁字；MoSheet 数据工具仍在真实 ScrollView
  内滚动，网格保留至少 280 DIP 宽；状态栏按 5/6/8 项预算截断，避免互相
  挤压。

## Before / after 同尺寸 montage

下列 montage 由提交内 `tools/screenshot_ui_v3/make_montage.sh` 从同尺寸
v2/v3 真实 offscreen Skia 截图生成。1440/1280 每行左为 v2、右为 v3；
720 的 MoSheet 行使用 v2 高级面板和 v3 右侧数据工具。三行分别对应
MoSlide、MoSheet、MoWrite。

| 尺寸 | Montage | 尺寸 px | SHA-256 |
| --- | --- | --- | --- |
| 1440×900 | `docs/images/ui-v3-before-after-1440x900.png` | 2928×2919 | `33e3bbcdf4d2b41a70835cdcedb29b857679d0c45985408155076c5e91ae98d0` |
| 1280×800 | `docs/images/ui-v3-before-after-1280x800.png` | 2608×2616 | `3a9bb7913aab0983995235245fe8c4cefd211c1093f6bce9c1bee8e6ab156e25` |
| 720×480 | `docs/images/ui-v3-before-after-720x480.png` | 1488×1626 | `0e6c811964239b3e5f136d83ca3438b17f1a92c80413748de6b76c2ad9baf524` |

复现：

```sh
tools/screenshot_ui_v3/make_montage.sh 1440x900
tools/screenshot_ui_v3/make_montage.sh 1280x800
tools/screenshot_ui_v3/make_montage.sh 720x480
```

可直接看到的变化：

- MoSheet 打开全部高级工具时，v2 的全宽高级行不再挤压网格；v3 右侧
  “数据工具”按条件格式/冻结窗格/数据验证/批注/查找替换/排序/筛选分组，
  每组有标题、细线和真实“收起”动作，内容在自己的 ScrollView 内滚动。
- MoSlide/MoWrite 左侧 rail 从重复卡片/文字动作改为紧凑可点行；活动行
  使用 2 DIP 强调线和淡蓝底，未活动行降到辅助文字层级。
- 属性区从多张描边卡片改为单一 surface 上的 section；标题、细线、内容
  形成清晰层级，展开/收起仍连接既有 inspector/panel 消息。
- MoWrite 页面 rail 对分页符和诊断降权，只保留短摘要/最多两条可读诊断；
  右侧属性内容在自身 ScrollView 内换行/省略，不再横向溢出。
- 标题栏文档名比辅助信息更醒目；保存区和文档名有独立宽度预算，720 时
  仍不互相挤压。

## Screenshot evidence

全部 PNG 来自仓库真实 `fixtures/*.pptx|xlsx|docx`，状态通过公开
`@app.Msg`/`update` 构造；没有截图专用假数据、占位图或原生窗口冒充。
25 份 capture envelope 均为 `ok:true`、`renderer:"skia"`、
`diagnostics:[]`，使用 2× offscreen 表面，因此 PNG 尺寸是逻辑尺寸的两倍。
原始 JSON 与 PNG 同名，位于 `docs/evidence/ui-v3/`。

### 1440×900（PNG 2880×1800）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 主界面 | `docs/images/ui-v3-moslide-1440x900.png` | `ec5de626745dbceefe6a48f9f7d3b14e00fc07872f453933e75c1f0e32b61f48` |
| MoSlide 属性面板 | `docs/images/ui-v3-moslide-inspector-1440x900.png` | `fb0df74ea5f9f332b21f20f354afd7675598913792126a4ed9af74eaa21e61fb` |
| MoSheet 主表格 | `docs/images/ui-v3-mosheet-1440x900.png` | `b4163d19f2a1f23a61887f7ef46deddbcbcb782694a5e7d95df66535dc9a62ae` |
| MoSheet 数据工具 | `docs/images/ui-v3-mosheet-tools-1440x900.png` | `7ae72cdc0ed655f37a5337a6212e11df64018cce6ff379edba6698c6d2c9b2ad` |
| MoWrite 主文档 | `docs/images/ui-v3-mowrite-1440x900.png` | `943d0cbb435544d2eb1061c73a298b4b1127a899a6802144af8635ba2a0e5dd3` |
| MoWrite 表格 | `docs/images/ui-v3-mowrite-tables-1440x900.png` | `790a618e42ec92dc4a2e8841da2b11c07c6b419d2ac84ad357b8038a510c903a` |
| MoWrite 页面设置 | `docs/images/ui-v3-mowrite-page-1440x900.png` | `3822daf703c0be7d785d7ad1e641d5c67614e3c00e30042bebd59d0f4703ffdb` |
| MoWrite 页眉页脚 | `docs/images/ui-v3-mowrite-header-footer-1440x900.png` | `75e0866aabf1762521c4f33dc824d9e9c2fdf55cc20144fa7b34cc7b8353bfbc` |
| MoWrite 查找替换 | `docs/images/ui-v3-mowrite-find-1440x900.png` | `65200680c3d92fd28903c3fb03ac1542276366e8df9c4c5a5810263d2eab5669` |

### 1280×800（PNG 2560×1600）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 主界面 | `docs/images/ui-v3-moslide-1280x800.png` | `9488d63e04501cbea9afb5a690ac246a9d91d0fbd8cb9f1d3adbbba9f1b52420` |
| MoSlide 属性面板 | `docs/images/ui-v3-moslide-inspector-1280x800.png` | `1bd19335fb81cbe7ed7a8de63727b89b6084776445fc8eeb67879faa106148e3` |
| MoSheet 主表格 | `docs/images/ui-v3-mosheet-1280x800.png` | `168b2004803fa674574ee7b45e3e351beee2e72bae5bd05654a41e6780873f24` |
| MoSheet 数据工具 | `docs/images/ui-v3-mosheet-tools-1280x800.png` | `5349dc7104cb05c4d65119dc28086c1c3aee546eac7de7900ba05eb1344da78e` |
| MoWrite 主文档 | `docs/images/ui-v3-mowrite-1280x800.png` | `30929673a8e4fc4d4da37a0328fbcdd18f3baefbefcb4a5bb30dda40200b6716` |
| MoWrite 表格 | `docs/images/ui-v3-mowrite-tables-1280x800.png` | `8f8e9bab31a363db060024759c1a2cd84354b722770979497faa947f804b1e72` |
| MoWrite 页面设置 | `docs/images/ui-v3-mowrite-page-1280x800.png` | `01da90a88d9e8345067d72eb1739ca34cee75c474ba216ff51742e2e9d2e35b1` |
| MoWrite 页眉页脚 | `docs/images/ui-v3-mowrite-header-footer-1280x800.png` | `e02b92f91a8465ace82b33a7a0a3f17ded38237c8f4a98fb6fd6acb0787ec819` |

### 720×480（PNG 1440×960）

| Capture | PNG | SHA-256 |
| --- | --- | --- |
| MoSlide 紧凑主界面 | `docs/images/ui-v3-moslide-720x480.png` | `fd5644181572346c30209e525c452f136600df5f3334a0bd510d214d98bc02b6` |
| MoSlide 属性面板 | `docs/images/ui-v3-moslide-inspector-720x480.png` | `8eb512130731a9419038794ab690f25a02a08b3daa377242212483b1747bc055` |
| MoSheet 紧凑主表格 | `docs/images/ui-v3-mosheet-720x480.png` | `5ae1d8e4d2f0ea6787441570e239b643ccdbcf55e80acbaf9b1b4e4569ea483d` |
| MoSheet 数据工具 | `docs/images/ui-v3-mosheet-tools-720x480.png` | `851057bdd9096c5101b1a74d783b6e8e8a38d0646c18bb285e069fab90a8a18f` |
| MoWrite 紧凑主文档 | `docs/images/ui-v3-mowrite-720x480.png` | `5a965f15e979a1c391a73197afc9ed0b6919f639cd107915677e5fcdd7019db1` |
| MoWrite 表格 | `docs/images/ui-v3-mowrite-tables-720x480.png` | `627ed53d969f985ff473da71be3a91bedb2efda314e02125ce9389acbd133e03` |
| MoWrite 页面设置 | `docs/images/ui-v3-mowrite-page-720x480.png` | `bf80bf400ba222f58c499e90402678ff1b3fbc9ca2273e6232ec5ed61abe1813` |
| MoWrite 页眉页脚 | `docs/images/ui-v3-mowrite-header-footer-720x480.png` | `528589cbb935374a6b9eab126eaf0e68047d2451ec9ae7a657777ae9f7919169` |

## 语义 / 边界审计

每个代表状态都用真实 `moui agent inspect --only semantics,view_tree,layout`
重新 capture。`scroll_descendant_out_of_root` 只统计位于真实 MoUI `Scroll`
子树内、允许在自身 viewport 外延伸的滚动内容；
`non_scroll_out_of_root` 统计所有其他越界节点。17 份 audit 全部
`ok:true`、`dimensions_ok:true`、`diagnostics:[]`、非滚动越界为 0。

| Audit | 逻辑尺寸 | view nodes | 可聚焦 | 动作 | ScrollView | 滚动子树越界 | 非滚动越界 | Diagnostics |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | --- |
| `audit-moslide-1440x900` | 1440×900 | 628 | 48 | 96 | 2 | 0 | 0 | `[]` |
| `audit-moslide-1280x800` | 1280×800 | 628 | 48 | 96 | 2 | 0 | 0 | `[]` |
| `audit-moslide-720x480` | 720×480 | 622 | 48 | 96 | 2 | 4 | 0 | `[]` |
| `audit-moslide-inspector-1440x900` | 1440×900 | 650 | 51 | 102 | 2 | 0 | 0 | `[]` |
| `audit-moslide-inspector-720x480` | 720×480 | 644 | 51 | 102 | 2 | 5 | 0 | `[]` |
| `audit-mosheet-1440x900` | 1440×900 | 542 | 40 | 82 | 1 | 0 | 0 | `[]` |
| `audit-mosheet-720x480` | 720×480 | 474 | 35 | 72 | 1 | 0 | 0 | `[]` |
| `audit-mosheet-tools-1440x900` | 1440×900 | 804 | 94 | 200 | 2 | 5 | 0 | `[]` |
| `audit-mosheet-tools-1280x800` | 1280×800 | 804 | 94 | 200 | 2 | 5 | 0 | `[]` |
| `audit-mosheet-tools-720x480` | 720×480 | 736 | 89 | 190 | 2 | 6 | 0 | `[]` |
| `audit-mowrite-1440x900` | 1440×900 | 686 | 61 | 123 | 2 | 11 | 0 | `[]` |
| `audit-mowrite-720x480` | 720×480 | 658 | 59 | 119 | 2 | 22 | 0 | `[]` |
| `audit-mowrite-tables-1440x900` | 1440×900 | 834 | 100 | 205 | 2 | 18 | 0 | `[]` |
| `audit-mowrite-tables-1280x800` | 1280×800 | 834 | 100 | 205 | 2 | 21 | 0 | `[]` |
| `audit-mowrite-tables-720x480` | 720×480 | 806 | 98 | 201 | 2 | 41 | 0 | `[]` |
| `audit-mowrite-page-1440x900` | 1440×900 | 723 | 72 | 157 | 2 | 11 | 0 | `[]` |
| `audit-mowrite-page-720x480` | 720×480 | 695 | 70 | 153 | 2 | 22 | 0 | `[]` |

720×480 MoSheet 数据工具的关键语义证据（真实 capture，不是合成）：

- 根 frame 为 `720×480`；view tree 736 个节点、89 个可聚焦节点、190 个
  动作、2 个真实 `ScrollView`。
- 语义树可见“数据工具”标题，以及条件格式、冻结窗格、数据验证、批注、
  查找替换、排序、筛选 7 个分组；每组都有可聚焦的真实“收起”按钮。
- 状态栏保留“错误：筛选范围至少需要 2 行”，错误位于统计/冻结等低优先
  信息之前，720 紧凑状态栏仍可见；完整诊断留在对应面板。
- 三个工作区 720 capture 均存在真实“更多工具”按钮（frame
  `x≈684, width=34`），不是假菜单或空外观按钮。

审计摘要文件是可机器读取的 `audit-*.json`，compact semantics 文件是
`inspect-*.json`；两套都由 `tools/screenshot_ui_v3/inspect.sh` 生成。

## 真实按钮绑定

没有新增只有外观、无 `Msg` 的按钮。v3 截图模式只通过公开
`@app.update` 设置现有状态。

### MoSheet 数据工具面板

| 位置 | 动作 | 绑定 Msg |
| --- | --- | --- |
| 条件格式分组 | 收起 | `SheetToggleCfPanel(false)` |
| 冻结窗格分组 | 收起 | `SheetToggleFreezePanel(false)` |
| 数据验证分组 | 收起 | `SheetToggleValidationPanel(false)` |
| 批注分组 | 收起 | `SheetToggleCommentPanel(false)` |
| 查找替换分组 | 收起 | `SheetToggleFindPanel(false)` |
| 排序分组 | 收起 | `SheetToggleSortPanel(false)` |
| 筛选分组 | 收起 | `SheetToggleFilterPanel(false)` |

这些分组的打开入口仍是 Ribbon `数据` tab 中既有的
`SheetToggle*Panel(true)` 按钮；面板内各工具动作继续调用原有的
条件格式、冻结、验证、批注、查找、排序、筛选 Msg。

### MoSheet 工作表 rail

| 控件 | 绑定 Msg |
| --- | --- |
| 新增工作表 | `SheetAddSheet` |
| 重命名 | `StartSheetRename` |
| 确认/取消重命名 | `CommitSheetRename` / `CancelSheetRename` |
| 删除工作表 | `SheetDeleteSheet` |
| 紧凑工作表行 | `SelectSheet(index)` |

### MoSlide

| 控件 | 绑定 Msg |
| --- | --- |
| 紧凑缩略图/编号行 | `SelectSlide(index)` |
| 新增/复制/删除幻灯片 | `AddSlide` / `DuplicateSlide` / `DeleteSlide` |
| 属性 section 标题/收起 | 既有 `ToggleTextInspector`、`ToggleTableInspector`、`ToggleChartInspector`、`ToggleAnimationInspector`、`ToggleTransitionInspector`、`ToggleNotesInspector` |

### MoWrite

| 控件 | 绑定 Msg |
| --- | --- |
| 页面 rail 行 | `SelectWritePage(index)` |
| 分页符 rail 行 | `SelectWritePageBreak(index)` |
| 文本属性 section | `ToggleWriteTextInspector` |
| 表格结构/单元格格式 | `ToggleWriteStructurePanel` / `ToggleWriteFormatPanel` |
| 页面设置/页眉页脚 | `ToggleWritePageSetup` / `ToggleWriteHeaderFooter` |

### 全局

| 控件 | 绑定 Msg |
| --- | --- |
| 标题栏 MoSlide/MoSheet/MoWrite | `SwitchDocument(...)` |
| 保存 | `Save` |
| Ribbon tab | `SelectRibbonTab(index)` |
| “更多工具” | `ToggleUiDetails`（真实展开带，不是假菜单） |

## 错误状态保留

状态栏降噪没有静默丢弃错误：

- MoSlide `status_line` 优先读取 `model.error`；没有结构化 error 时保留
  `status` 中含“失败/错误”的短文本，并置于低优先对象/预览信息之前。
- MoSheet `sheet_status_line` 优先读取 `sheet_state.error`；同样保留
  “失败/错误”状态。720 数据工具 capture 的真实语义中可见
  `错误：筛选范围至少需要 2 行`。
- MoWrite `write_status_line` 同时读取 `write_state.error` 与
  `write_pdf_error()`；PDF 失败和操作失败都存在时合并为单条截断提示，
  不存在时仍显示普通页码/选区/保存/缩放摘要。
- 错误文本只做紧凑截断，完整错误仍在对应面板/状态字段中；成功和普通
  状态继续降噪，不把技术诊断铺满状态栏。

## 复现命令与 Skia 环境

截图必须使用真实 Skia，不能设置快速检查用的
`MOUI_SKIA_DISABLE_PREBUILD_SKIA=1`；该变量会让截图程序链接 stub 并出现
`undefined reference SkPath...`。下面是本证据实际使用的环境：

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

`/tmp/moui-libs/libvulkan.so` 指向系统 `libvulkan.so.1`。capture 与
inspect 的 mode 由 `MOOFFICE_UI_SHOT` 选择；`tools/screenshot_ui_v3/program.mbt`
复用 `tools/screenshot_ui_v2` 的真实 fixture builder，并增加
`sheet-tools-all`/`sheet-tools-data` 状态。

```sh
tools/screenshot_ui_v3/capture.sh
MOOFFICE_UI_V3_TMP=/tmp/mooffice-ui-v3-inspect \
  tools/screenshot_ui_v3/inspect.sh
tools/screenshot_ui_v3/make_montage.sh 1440x900
tools/screenshot_ui_v3/make_montage.sh 1280x800
tools/screenshot_ui_v3/make_montage.sh 720x480
```

单次 capture 的等价命令：

```sh
MOOFFICE_UI_SHOT=sheet-tools-all \
  moui agent screenshot "$PWD" --app tools/screenshot_ui_v3 \
  --out docs/images/ui-v3-mosheet-tools-1440x900.png \
  --width 1440 --height 900 --scale 2.0 --json \
  > docs/evidence/ui-v3/mosheet-tools-1440x900.json
```

## 验证

以下门禁在 v3 源码上执行：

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

最近一次结果：`moon check` 与 `wasm-gc` check exit 0；`moon fmt --check`
exit 0；文件服务接线后的 native 测试 339/339 passed（含 10 个文件服务
测试）。`app/pkg.generated.mbti` 重新用 `moon info` 同步，无 diff。UI
白盒测试覆盖 `ui_title_height() == 44`、Ribbon tab/hover 局部状态和
compact 阈值。

## MoUI 0.10.7 限制与真实降级

- 文件服务已在后续 `wzzc-dev/mooffice-file-dialogs` 接线中接入。桌面
  Linux/macOS/Windows 使用 `@platform_host.app_environment()` 提供真实原生
  打开/另存为对话框；Web 使用 `@web.app_environment()`，浏览器选择器可用，
  但 0.10.7 Web 后端的 `read_bytes`/`write_bytes` 二进制能力不可用，错误
  会显示在状态栏/属性区。“加载示例”仍是独立内置 fixture 入口，但不再是
  唯一入口。详见 [`docs/evidence/file-dialogs.md`](file-dialogs.md)。
- MoUI 0.10.7 没有可验证的 menu/popover API；“更多工具”是真实的
  `ToggleUiDetails` 展开带，不是假菜单。
- 截图是 2× offscreen Skia surface，不是原生窗口/fullscreen；不声称做过
  原生窗口截图或演示全屏验证。
- 环境没有中文 `tesseract` 语言包，因此没有做 CJK OCR 断言；证据使用
  真实 capture envelope、semantic node labels、layout bounds 和文件尺寸/
  SHA-256，不把 OCR 当作语义审计。
- MoSheet 数据工具内容位于真实 `ScrollView`；审计中的“滚动子树越界”
  是滚动内容自身的正常延伸，非滚动节点越界为 0。没有根 viewport 外的
  非滚动节点。
- 720 宽状态栏会截断错误/诊断文本以维持五项预算；完整错误保留在面板或
  状态字段中。不是丢弃错误，也不是把技术细节重新塞满状态栏。
- 长 MoWrite 诊断/页眉页脚文本在 rail 或属性面板内换行/省略；内容宽度
  受 `ScrollView` 视口约束，避免横向溢出。
- 未新增 MoUI 0.10.7 不存在的 View/TextRole/shadow/container API，未用
  CSS/HTML 或新版 API 替代 UI。
- MoSheet 高级工具仍是现有 session 工具状态；没有改变 DTO、engines、
  解析/保存、renderer 坐标或 hit test。没有新增空按钮或截图专用假交互。

## 改动文件

- `app/app.mbt`：v3 标题层级、MoSheet 右侧数据工具面板、紧凑 rail、
  单一 surface 属性 section、状态栏错误保留、画布/工作区分割。
- `app/sheet_m5.mbt`：M5 行内标签去除全宽条式装饰，宽度约束适配右侧
  面板。
- `app/ui_theme.mbt`：44 DIP 标题栏、统一 rail/section/divider/status
  helper，删除旧全宽工具条和未使用的 `ui_accent_hover`/`ui_panel_card`。
- `app/ui_theme_wbtest.mbt`：标题高度契约同步为 44。
- `tools/screenshot_ui_v3/`：真实 fixture/公开 Msg 的 screenshot app、
  25-mode capture 脚本、inspect/audit 脚本和 montage 脚本。
- `docs/evidence/ui-v3/`、`docs/evidence/ui-v3.md`、
  `docs/images/ui-v3-*.png`：本证据。
