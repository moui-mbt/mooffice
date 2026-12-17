# MoOffice UI v4 图标与文本裁切修复证据

基线：`main@d81638d011812da89862278ca0ec3ffc2ad58b5e`。分支：
`wzzc-dev/mooffice-icon-text-fix`。MoUI：`0.10.7`。

本 PR 只修复既有 v4 外壳中的呈现缺陷，不改 `Model`/`Msg`/`update` 结构、
业务命令绑定、DTO、文档模型、renderer 坐标、hit test、undo/redo、公式、
分页或 PDF 行为。

## 根因与修复

### Lucide 图标路径

`app/ui_theme.mbt` 原先直接调用 `@views.lucide_icon`。vendored
`.mooncakes/wzzc-dev/moui/views/icon/lucide.generated.mbt` 把多个 SVG
`<path>` 的 `d` 数据拼成一个字符串，却未在元素之间重置当前点；后续以
小写 `m` 开头的子路径被当作相对上一个点移动，导致图形越出 24×24
viewBox。依赖目录未修改。

在 `app/` 内新增 override 表，`ui_icon` 命中时改用
`@views.icon_svg("<svg viewBox=\"0 0 24 24\"><path d=\"...\"/></svg>")`，
未命中时保持原有 `@views.lucide_icon` 调用。修正了 MoOffice 实际使用的
九个坏图标：

`upload`、`download`、`arrow-right`、`pencil`、`image`、
`line-chart`、`compass`、`move`、`x`。

每个后续子路径都恢复为绝对 `M` 起点；单测逐字符拒绝小写 `m`，并检查
每个 override 的绝对 `M` 子路径数量。

### Ribbon 组标题

原 desktop band 76 DIP，文件组三个 22 DIP 小命令占 66 DIP，加上
15.9 DIP Overline 标题与 8 DIP 上下 padding 需要 89.9 DIP，故 `文件`
在 1440/1280 的 MoSlide/MoWrite 中被裁切。

修复保持 Office 布局（命令在上、组标题在下）：

- 小命令高度 `22 -> 20`，标签高度 `20 -> 18`，三命令占用 60 DIP。
- band 高度改为 compact 64 DIP、desktop 84 DIP。
- `ui_ribbon_band` 的内层 row 使用 `height - 8.0`，`ui_ribbon` 使用同一
  band 高度；toolbar/canvas 高度随宽度统一计算。

### 状态文本与段落预览

- `ui_status_text_item` 增加 `ellipsis~` 参数，默认仍为 `true`，错误/诊断
  文本维持原截断行为。
- MoWrite 字数项删除 26 字符硬截断，使用完整 stats、330 DIP 宽、
  `ellipsis=false`。
- MoSheet M5 摘要删除 32 字符硬截断，使用 260 DIP 宽、
  `ellipsis=false`。
- MoWrite 段落预览卡高度 `34 -> 56` DIP；两行预览文本完整落在卡片内。

## 文件改动

- `app/ui_theme.mbt`
- `app/app.mbt`
- `app/ui_theme_wbtest.mbt`
- `docs/images/ui-v4-*`（README 引用的真实 Skia 截图与两个 montage）
- `docs/evidence/ui-v4/*.json`（重新生成的 capture/audit 数据）
- `docs/evidence/ui-v4-icon-text-fix-before/*.png`
- `docs/evidence/ui-v4-icon-text-fix.md`

## Before / after 截图

所有 PNG 均由真实 offscreen Skia capture 生成，2× surface；before 图为
修复前同一 commit 基线、同一 fixture 与尺寸的 capture。

| 工作区 | Before | After | Before SHA-256 | After SHA-256 |
| --- | --- | --- | --- | --- |
| MoSlide 1440×900 | `docs/evidence/ui-v4-icon-text-fix-before/moslide-1440x900.png` | `docs/images/ui-v4-moslide-1440x900.png` | `313df8b42dc24852435ab2ef47a31f06e272838128b23fb850e63644f576026e` | `c6d226b35cda66da7eb69509bbaf7487121674bb4234a1e4f4bdc400c93d5800` |
| MoSheet 1440×900 | `docs/evidence/ui-v4-icon-text-fix-before/mosheet-1440x900.png` | `docs/images/ui-v4-mosheet-1440x900.png` | `16afbd0110588eb1cde94ebfda158637ccd365a2c3cf36541e0be5871206de74` | `03421827b166830fb122f3be79579ab2948840008b8e484618d341bd02a9ea50` |
| MoWrite 1440×900 | `docs/evidence/ui-v4-icon-text-fix-before/mowrite-1440x900.png` | `docs/images/ui-v4-mowrite-1440x900.png` | `7e696f2a618c10a630f62ec50a86bf959adc295b6032460d4f5f1541bea9fede` | `04b3d6a367783dcdcf8e8e630cebe4b223369f4decf4c760c645eb811ea4a350` |
| MoSlide 720×480 | `docs/evidence/ui-v4-icon-text-fix-before/moslide-720x480.png` | `docs/images/ui-v4-moslide-720x480.png` | `04a02b5ca34d45af755f02d2e38c391f6821746fb0a45ee6b772d81f97c694a3` | `ed5e02824ab7fe6a00a4d5c4ca161127d0aa27a274579d8adb72f973f3bf128c` |
| MoWrite 720×480 | `docs/evidence/ui-v4-icon-text-fix-before/mowrite-720x480.png` | `docs/images/ui-v4-mowrite-720x480.png` | `1d3bd7e49169493b1792bd1592a254aa88876dd602a1a1b11e249d0f12b7b82b` | `7c859c917a34447aaa6566bb024b4adac88437b1219d5bce93030e7bf8273e91` |

README 内嵌的 1440×900 三张主图与 720×480 三张图已由
`tools/screenshot_ui_v4/capture.sh` 覆盖。两个 README montage 已由
`tools/screenshot_ui_v4/make_montage.sh` 重新生成：

| Montage | 尺寸 | SHA-256 |
| --- | --- | --- |
| `docs/images/ui-v4-before-after-1440x900.png` | 2928×2919 | `443a008e791a5299e25ff50523521c5e36eca5ea46d414e50466d259f3a690d7` |
| `docs/images/ui-v4-before-after-720x480.png` | 1488×1626 | `183fc54feb030664edc297a35a066adbb394d771f23d74b4786b01032b188e3e` |

## 像素检查

对 2× MoSlide capture 的 16×16 DIP 图标 frame 做深色 ink 计数：

| 图标 | Frame (DIP) | Before ink | After ink | 结论 |
| --- | --- | --- | --- | --- |
| upload 上半部 | `x=140,y=98.036,16×16` | 24 px | 102 px | 箭头/顶部笔画恢复，仍有 tray/底部 162 px |
| download 下半部 | `x=140,y=118.036,16×16` | 72 px | 188 px | 下方箭头与 chevron 笔画清晰可见 |

该计数直接来自修复前后同尺寸 PNG；before upload 几乎只剩 tray/边缘，
after 顶部笔画出现；before download 下半箭头残缺，after 下箭头完整。

## 语义与布局检查

使用 `moui agent inspect --only semantics,view_tree,layout`，生成文件在
`docs/evidence/ui-v4/inspect-*.json` 与 `audit-*.json`。

- 11 份 capture 均为 `ok:true`、`renderer:"skia"`、`diagnostics:[]`。
- 1440×900：MoSlide `edges=0,non_scroll_out_of_root=0`；
  MoSheet `edges=0,non_scroll_out_of_root=0`；
  MoWrite `edges=0,non_scroll_out_of_root=0`。仅滚动内容存在允许的
  scroll descendant out-of-root 节点。
- 720×480 三工作区同样 `edges=0,non_scroll_out_of_root=0`。
- `文件` 标题 frame：MoSlide `y=136.036,h=15.928,bottom=151.964`；
  MoSheet `bottom=148.964`；MoWrite `bottom=151.964`。desktop band 底部
  为 156 DIP，标题不再越界。
- 720 compact：三个 `文件` 标题 bottom 均为 `128.964`，compact band
  底部为 136 DIP，无裁切。
- MoWrite 状态文本为完整
  `字符 452 · 汉字 244 · 词 282 · 段落 23 · 表格 1 · 页 3`；
  MoSheet 为 `查找 0 · 替换 0 · 排序 未执行 · 筛选 未应用`；
  正常状态项无 `…`，仅段落列表预览保留有意的 `…`。
- MoWrite 段落卡为 272×56 DIP；两行预览文本 frame 最大
  `262×32.4`，位于卡片内容区 `268×38.4` 内，未再切片。

## 验证

全部在 `MOUI_SKIA_DISABLE_PREBUILD_SKIA=1` 下完成：

| Gate | 结果 |
| --- | --- |
| `moon check --deny-warn` | passed |
| `moon check --target wasm-gc --deny-warn` | passed |
| `moon fmt --check` | passed |
| 八包 native tests（pptx/pdf_export/xlsx/docx/moslide/mosheet/mowrite/app） | 340 passed, 0 failed |

未修改 `.mooncakes`、`engines/`、DTO、文档模型、renderer 坐标、hit test、
undo/redo、公式、分页或 PDF 行为；所有既有真实 `Msg` 绑定保留。剩余限制
仅是 vendored MoUI 0.10.7 的原始坏路径仍存在，但 MoOffice 用 app 内
override 覆盖了当前实际使用的九个图标，未触碰依赖目录。
