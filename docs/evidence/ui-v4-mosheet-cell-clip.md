# UI v4 MoSheet 单元格文字纵向裁切修复

基线：`origin/main@8b65ab7ef747d1be6078d19310ca52e274f74501`
（MoUI `0.11.2`）。工作分支：`fix/mosheet-cell-vertical-clip`。

本文件只记录 MoSheet 单元格文字下缘裁切的复现、根因、最小修复与
before/after 证据。未修改 DTO、文档模型、公式/校验、业务 `Msg`、
undo/redo、hit test 算法、列宽公式或网格坐标算法。

## Owner 截图与红框区域

Owner 原话：

> MoSheet 单元格中的文字下面有一部分没显示出来

附件为 `1398×886` PNG，SHA-256
`49e6fa558d458e18823baa3f77679429602510855a1d47de5f28873e362fdc72`。
附件中的红框像素范围为 `(76, 328)–(584, 656)`，覆盖 MoSheet 首屏的第
1–7 行；其局部裁切从附件 `(64, 316)` 起、尺寸 `532×352`，保存在
`docs/evidence/ui-v4-mosheet-cell-clip/owner-red-box.png`
（SHA-256 `81c3d59ce7444a6a5b6e4786e4f822521fb7db1e0d0dc8720b3c26632d74d643`）。

![Owner 红框局部](ui-v4-mosheet-cell-clip/owner-red-box.png)

红框中的真实文本由 fixture、模型和实际 `DrawText` 命令共同确认。打开
`fixtures/mooffice-demo.xlsx` 的 `数据` sheet、选中 `A4` 后，语义树显示
name box `A4` 和公式栏 `CJK 测试` 的完整 value，layout 则给出
`MeasuredCanvas` 的外层可绘制矩形；`TextRun.frame` 中的 text 同样是
完整字符串。截图只是字形下缘没有画出来，不是内容丢失、OCR 误读或
字体缺字。

## 真实复现与几何

基线 `8b65ab7` 用 `tools/screenshot_ui_v4/capture.sh` 重新生成真实
Skia 截图即可复现：在 1440×900、1280×800 和 720×480 下，第 1–7 行的
标题、中文、数字、布尔和公式文字均有下缘缺口。1440×900 基线图位于
`docs/evidence/ui-v4-0.11.2/mosheet-1440x900.png`；1280×800 与 720×480
的基线图及 capture JSON 位于 `docs/evidence/ui-v4-mosheet-cell-clip/`。

该首屏来自 `fixtures/mooffice-demo.xlsx` 的第二个 sheet `数据`，
viewport `zoom=1`。1440/1280/720 的 MoUI 语义树与 layout 显示网格
`MeasuredCanvas` 的外层可绘制区域分别为
`1439×643`（全局 origin `(0,193)`）、`1279×543`（`(0,193)`）和
`719×243`（`(0,173)`）。第 1–7 行都完整位于该 canvas 内，因此不是
外层 viewport 把第 7 行以下裁掉。

真实首屏几何如下（逻辑 DIP，zoom 1）：

| 项 | 基线 `8b65ab7` | 修复后 |
| --- | --- | --- |
| 行头宽 / 列头高 | 54 / 26 | 54 / 26 |
| 默认列宽 | 64 | 64 |
| 默认行高 | 20 | 24 |
| 第 1–7 行 y 起点 | 26, 46, 66, 86, 106, 126, 146 | 26, 50, 74, 98, 122, 146, 170 |
| A–D 单元格 rect（x） | 54–118、118–182、182–246、246–310 | 同左 |
| 现代 cell text frame | `x=rect.x+4`，`y=rect.y+3`，`height=row-4` | `x=rect.x+4`，`y=rect.y`，`height=row` |
| 旧版 renderer frame | `x=rect.x+5`，`y=rect.y+4`，`height=row-6` | `x=rect.x+5`，`y=rect.y`，`height=row` |

在 1440/1280/720 的基线图中，现代 renderer 对第 1–4、6–7 行生成的
`TextRun.frame` 为 `height=16`、`font.size=16`；第 5 行是 11 pt bold，
`font.size=14.667`。Skia 实测同一 Noto Sans CJK 字体的真实行度量：

| 字号 px | 测量宽高 / 行高 | baseline |
| ---: | ---: | ---: |
| 16.0 | high `23.168` | `18.560` |
| 14.667 | high `21.237` | `17.013` |
| 8.0（0.5 zoom cell/header floor） | high `11.584` | `9.280` |

`TextRun.frame` 被裁到 16 px 后，Skia 会把 descender 及中文字形下缘
裁进字符框外的像素；16 px 字形的 baseline `18.560` 和 14.667 px
字形的 baseline `17.013` 本身都已超出 16 px frame，基线后的下缘及
descender 因而被吃掉。字符本身已完整测量，问题不在字体渲染缺字。

基线实测：cell rect 是 20 px，但现代 frame 先被上下内缩 4 px
（旧版 renderer 为 6 px），只剩 16/14 px；真实字形需要约 21–23 px。
不是 DPI 不一致：2× offscreen 只放大物理 surface，逻辑 geometry、font
和 clip 都一致；不是 ScrollView 截断：第 1–7 行的 y 终点 166 仍在
643 px canvas 内；也不是 hit test 或列宽导致的纵向裁切。

## 根因与最小修复

根因是 MoOffice 的行高/文本 frame 预算小于 MoUI 0.11.2 Skia 的真实
字体度量。旧默认 15 pt = 20 px，加上 frame 上下 padding 后只剩
16 px；Noto Sans CJK 在 16 px 下的 measured line height 是 23.168 px。
同一路径还存在固定 26 px header frame、合并单元格、条件格式标记和
图表标签的估算高度不足。MoUI 0.11.2 的文本测量与 clip 行为本身正确，
因此本轮不需要另开 MoUI 上游 PR。

修改集中在 MoOffice renderer：

1. `editors/mosheet/grid.mbt` 把默认行高/最小行高从 16 px 设为 24 px，
   并让最小行高按 zoom 缩放；0.5 zoom 时为 12 px，避免缩放后网格
   比例失真，同时保证所有缩放档都有足够行高。旧版 cell font 取消
   9 px 强制下限；cell、row/column header 和合并单元格 frame 使用
   完整纵向 rect，而不是先吃掉 3–6 px padding。
2. 列头/行头字号在 2.5 zoom 时封顶 16 px，26 px chrome 足够容纳真实
   measured height；列头 frame 也改为完整 26 px。
3. `editors/mosheet/grid_m3.mbt` 与 `grid_m4.mbt` 为合并 cell、条件格式
   标记、图表 title/legend/category/badge/diagnostic 设置
   `font.size * 1.5` 的最小纵向预算并保持在既有矩形内，不把字体缩小
   来掩盖问题。
4. `app/app_test.mbt` 只更新因最小行高从 20 px 变为 24 px 而移动的
   测试输入 y 坐标；hit-test 实现、列宽、网格坐标算法和模型数据未改。

## Before / after 真实 Skia 证据

所有图都由 2× offscreen Skia PNG 生成，并裁到同一首屏第 1–7 行区域。
左侧是 `8b65ab7`，右侧是本修复。

![1440 第 1–7 行 before/after](ui-v4-mosheet-cell-clip/rows1-7-1440-before-after.png)

![1280 第 1–7 行 before/after](ui-v4-mosheet-cell-clip/rows1-7-1280-before-after.png)

![720 第 1–7 行 before/after](ui-v4-mosheet-cell-clip/rows1-7-720-before-after.png)

1440 对比的 2× 放大版：

![1440 第 1–7 行 2× 放大](ui-v4-mosheet-cell-clip/rows1-7-1440-before-after-2x.png)

after 后，第 4 行 `CJK 测试` 可见字形的下缘与
`项目/一月/二月/合计`、`华东/华南`、`120/95.5/104.5`、`42/58/100`、
`总计`、`257.5/242.5/500`、`布尔/TRUE`、`备注` 以及第 5 行蓝色公式
结果的下缘都完整可见。720 紧凑界面仍保留公式栏
`(124,142) 580×26`、工作表 tab、状态栏和缩放控件；网格高度 243 px
可显示 9 行，第 7 行以下仍可正常滚动。

| 状态 | 文件 | SHA-256 |
| --- | --- | --- |
| 1440×900 before | `docs/evidence/ui-v4-0.11.2/mosheet-1440x900.png` | `1be2d2db653b0605891838e2a2d29362aea332c9f4d2afa85f78dc9867d685e8` |
| 1440×900 after | `docs/images/ui-v4-mosheet-1440x900.png` | `66e8bf203465062c2750646392000231bff847f0c8e9eb01eb3a2c86db90281b` |
| 1280×800 after | `docs/images/ui-v4-mosheet-1280x800.png` | `61cc42eed577c4295734094f1288776f45e057415badf2f335f3db1cb48fca9d` |
| 720×480 after | `docs/images/ui-v4-mosheet-720x480.png` | `20e315f7ac3b4ea96eb0cb2d40fa50dc38ab64bc9ef5a1218305a9b19fd2f350` |
| 1440 数据工具 after | `docs/images/ui-v4-mosheet-tools-1440x900.png` | `69d87a4449fbbcbcdbe90aacf6b63ad2cbf0c80609e0d6a8eb971a6d34f42688` |
| 1280×800 before | `docs/evidence/ui-v4-mosheet-cell-clip/mosheet-1280x800-before.png` | `42df5c51080e2a8c7eeed0aa186870f524443ad8d02a8782f37a1a6282afbb1d` |
| 720×480 before | `docs/evidence/ui-v4-mosheet-cell-clip/mosheet-720x480-before.png` | `9fd68abef36241ca10f47209ce5fc6510470c359becd744efce82c9cf39c2fff` |
| 1440 对比 | `docs/evidence/ui-v4-mosheet-cell-clip/rows1-7-1440-before-after.png` | `33a644e133cb5eb2f87ad18264b0257939a976b0a9470e1b19074a9393d82ed3` |
| 1280 对比 | `docs/evidence/ui-v4-mosheet-cell-clip/rows1-7-1280-before-after.png` | `2363844edbe65b42ec5e33955190efc63cd83f1333d731eefcc19a73289fa7e6` |
| 720 对比 | `docs/evidence/ui-v4-mosheet-cell-clip/rows1-7-720-before-after.png` | `18b1f0f7c6c2f34c5ff1a7d508183c7629a0484fe903487f8e66a8609bbba758` |
| 1440 2× 对比 | `docs/evidence/ui-v4-mosheet-cell-clip/rows1-7-1440-before-after-2x.png` | `dff0ea7955f042914ca86cb13ad496875774fe6aa3b4e4bd726f025860ae92b1` |

## 语义 / 边界审计

对 1440、1280、720 和 1440 数据工具状态重新运行
`tools/screenshot_ui_v4/inspect.sh`。capture JSON 均为 `ok:true`、
`artifact.renderer:"skia"`、`toolVersion:"0.11.2"`、`diagnostics:[]`。

| 状态 | view nodes | semantics nodes / focusable / actions | scroll_out | edges | non-scroll out | dimensions_ok |
| --- | ---: | --- | ---: | ---: | ---: | --- |
| 1440×900 | 659 | 119 / 45 / 92 | 0 | 0 | 0 | true |
| 1280×800 | 533 | 104 / 36 / 74 | 0 | 0 | 0 | true |
| 720×480 | 501 | 87 / 34 / 70 | 0 | 0 | 0 | true |
| 1440 数据工具 | 982 | 235 / 103 / 218 | 5（ScrollView 内） | 0 | 0 | true |

**当前 MoUI 0.11.2 inspect envelope 的已知 caveat**：四个 MoSheet
`agent inspect` 状态都附带一条 `severity:"Info"` 的诊断
`runtime.frame.full_damage`（`build=1 paint_pass=2 damage=full`），属于
full-surface damage 的 runtime 信息，不是 Warning/Error。`audit.py`
按既有严格规则把 compact `ok` 视为失败并返回 exit 1；本轮没有放宽
该工具。机器可读的 `audit-mosheet-*.json` 结构字段仍显示
`ok:true`、`dimensions_ok:true`、`edges=0`、
`non_scroll_out_of_root=0`；capture envelope 则保持 `diagnostics:[]`。
这是当前工具等价结果，未发现新的裁切、溢出或 Warning/Error 诊断。

## 回归测试与验证

新增 `editors/mosheet/grid_text_frame_test.mbt` 的 4 组回归断言
（native）覆盖：

- 标题、中文、数字、布尔与公式文本在 `1439×643` desktop canvas、
  `719×243` compact canvas 的完整纵向 frame；并覆盖 zoom
  `0.5/1.0/2.0/2.5`。
- legacy renderer 与 modern renderer 的 x padding、宽度与完整行高。
- 显式小行高、窄/宽列、合并单元格、条件格式标记、行/列 header。
- 多系列柱状图、unsupported 图表诊断的 title/legend/category/badge
  在 0.5、1.0、2.5 zoom 下都满足 `font.size * 1.5` 且不离开 chart
  rect。

测试断言的是“可用内容高度足够容纳完整字形”的 frame 预算，不是像素
哈希或单张 PNG。

在仓库根目录运行并通过：

```sh
MOUI_SKIA_DISABLE_PREBUILD_SKIA=1 moon check --deny-warn
moon check --target wasm-gc --deny-warn
moon fmt --check
LIBRARY_PATH=/tmp/vulkan-lib moon test -p moui-mbt/mooffice_pptx \
  -p moui-mbt/mooffice_pdf_export -p moui-mbt/mooffice_xlsx \
  -p moui-mbt/mooffice_docx -p moui-mbt/mooffice/editors/moslide \
  -p moui-mbt/mooffice/editors/mosheet -p moui-mbt/mooffice/editors/mowrite \
  -p moui-mbt/mooffice/app --target native
```

结果：三个 required check 均 exit 0；完整 native 测试
`Total tests: 345, passed: 345, failed: 0`（MoSheet 包 20/20）。

## 限制

- 本轮只修复纵向裁切，不修改列宽。第 7 行 B 列公式
  `公式 =SUM(B2:B4) 在公式栏中可见` 的宽度 250 px 超过 64 px 列宽，
  单元格内仍按既有行为横向截到 `公式 =S`；第 4 行 A 列 `CJK 测试`
  也受同一 64 px 列宽限制。完整 raw 内容仍在公式栏、语义树与编辑
  路径中可见。这两处既有横向列宽限制不属于本轮纵向下缘裁切。
- after 证据来自真实 Skia 的 2× offscreen surface，不冒充原生窗口
  fullscreen 或所有系统 DPI/字体替换组合。
- MoUI 0.11.2 inspect 的 `runtime.frame.full_damage` Info 是当前工具
  诊断 caveat，不是本轮新增的视觉或布局错误。
