# UI v4 二次文字裁切修复（round 2）

基线：`origin/main@7d0087b8ea31dda68f81c458d4fdd9253b6842fd`
（PR #26 squash 后）。本轮工作分支：
`wzzc-dev/mooffice-v4-text-round2`。

本文件只记录 Owner 第二次看到的文字裁切、真实复现、根因、修复和
before/after 证据。未把业务消息、DTO、文档模型、undo/redo、公式、
分页、PDF、renderer 坐标或 hit test 纳入本轮改动。

## Owner 截图与 viewer chrome

Owner 原话：

> 还是有问题吧 MoOffice MoUI 把应该是 后面的 MoUI M只显示了一半
> oUI 都没显示还有下面的 120 0少了一半 ，95 5后面也少了一部分

附件为 `1848×1370` PNG，SHA-256
`e76b2878c321ccd11de8951b43fed96e4427275fadb518f8a54512d66d74efc0`。
截图顶部是 Orca 图片查看器的 toolbar，不是 MoOffice 本体。用附件与
仓库内 2× offscreen capture 做 SIFT/RANSAC 匹配，1197 个 inlier 得到
viewer 内容区到 capture 的 homography：

```text
[0.631300, 0, 7.891]
[0.000016, 0.631127, 94.897]
[0, 0, 1]
```

因此 viewer 中 MoOffice 窗口边界约为
`(7.9, 94.9) – (1825.9, 1230.9)`，即约 `1818×1136` px，对应逻辑
`1440×900` 的 `≈1.262×` 显示；其外区域全部是查看器 chrome。
去掉 chrome 后的 Owner 标题/表格局部如下：

![Owner attachment closeups，含 viewer chrome 分离](ui-v4-text-round2/owner-closeups.png)

Owner 口中的 `MoUI` 并不是应用 chrome 中的真实字符串。语义树和
fixture 都表明该处真实文本是演示幻灯片标题 `MoOffice M0`；裁切后的
像素被 OCR 误读为 `MoOffice N`/`MoUI`。同样，`120` 与 `95` 是
第一页真实表格的第 3 行第 2/3 个单元格，不是状态栏或窗口标题。
应用 chrome 的 `MoOffice` 品牌文本在语义树中 frame 正常、未被裁切。

## 真实复现

`tools/screenshot_ui_v4/capture.sh` 在基线源码上生成的真实 Skia
capture 可复现：

- 1440×900 标题 OCR 为 `MoOffice` + 残缺 `N`/`Nl`；
- 表格同一行 OCR 为 `12¢`、`95`，其中 `120` 的末位被裁掉；
- 720×480 标题 OCR 为 `MoOffice IM`，仍缺少完整的 `M0`；
- 语义树中的 label 仍是完整的 `MoOffice M0`、`120`、`95`，
  `diagnostics=[]`，说明不是字符串丢失，而是绘制 frame 裁切。

![1440 标题 before/after](ui-v4-text-round2/moslide-title-1440-before-after.png)

![1440 表格 before/after](ui-v4-text-round2/moslide-table-1440-before-after.png)

![720 标题 before/after](ui-v4-text-round2/moslide-title-720-before-after.png)

![1280 标题与表格 before/after](ui-v4-text-round2/moslide-title-table-1280-before-after.png)

after 全尺寸文件：
[1440×900](../images/ui-v4-moslide-1440x900.png)、
[1280×800](../images/ui-v4-moslide-1280x800.png)、
[720×480](../images/ui-v4-moslide-720x480.png)。
before 全尺寸图只用于本地差异审计，未提交；上面的局部对照由
基线 capture 与 after capture 同坐标裁剪生成。

## Frame 审计与根因

MoSlide renderer 在 `editors/moslide/renderer.mbt` 中先用
`0.55em/字符`（空格 `0.30em`）的估算值做换行，再把每个 atom 的
`TextRun.frame.width` 设为 `估算宽度 + 1`。真实 Skia/DejaVu 的字形
advance 大于这个估算值时，Skia 会把字形裁在 `TextRun.frame` 内。
外层 `push_clip(rect)` 只应限制在形状/单元格内容框内，不能代替
文本自身的可用行宽。

用语义树中的真实 canvas frame（1440 窗口为 `938×717`，720 窗口为
`354×317`）测得：

| 文本 | canvas | 字号 px | 修复前 frame 宽 | 修复后 frame 宽 | 可用行宽 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `MoOffice M0` | 938×717 | 53.859 | 313.384 | 736.320 | 736.320 |
| `120` | 938×717 | 19.585 | 33.316 | 177.129 | 177.129 |
| `95` | 938×717 | 19.585 | 22.544 | 177.129 | 177.129 |
| `MoOffice M0` | 354×317 | 18.211 | 106.624 | 246.320 | 246.320 |
| `120` | 354×317 | 6.622 | 11.927 | 55.920 | 55.920 |
| `95` | 354×317 | 6.622 | 8.284 | 55.920 | 55.920 |

修复前 `120`/`95` 的 frame 只有估算 atom 宽度，远小于单元格内容
宽度；标题同样被限制在 `MoOffice` 后的估算边界。`120`、`95` 的
末位字形因此被 Skia 裁掉，标题的 `M0` 也只显示了部分笔画。

## 最小修复

- 单 run 行改为使用整行的 `max_width`，并按段落对齐设置
  `TextStart`/`TextCenter`/`TextEnd`；文本仍落在同一内容框内。
- 多 run 行的每个 atom 使用从当前 cursor 到行右边的剩余宽度，
  不再使用 `atom_width + 1` 裁掉后续字形。
- 现有形状/表格 `push_clip(rect)` 保留，未改变 renderer 的
  坐标、缩放、hit test、DTO 或业务 Msg。
- 未修改 MoWrite/MoSheet 的 renderer，也未新增空按钮或伪功能。

回归测试位于 `editors/moslide/renderer_test.mbt` 的
`single-run text frames use the available line box`，同时覆盖
`938×717` 和 `354×317` 两个真实 canvas frame，断言标题与
`120`/`95` 的 `TextRun.frame` 等于完整可用行宽。

## 真实 Skia 截图与审计

13 张 committed capture 均由真实 fixture 经 `@app.Msg`/`update`
构造，renderer 为 `skia`，2× offscreen surface。全部 13 次
`inspect` 均为 `edges=0`、`non_scroll_out_of_root=0`、`diagnostics=[]`，
`dimensions_ok=true`；代表性节点/滚动计数为
`718/0`、`740/0`、`659/0`、`982/5`、`784/19`、`726/25`、
`615/19`、`718/0`、`533/0`、`784/20`、`708/4`、`501/0`、`710/26`
（`nodes/scroll_out`）。720 的两个非零 scroll 计数都来自真实
属性/工具 `ScrollView`，不是根视口泄漏。

after OCR 结果（1440 与 1280）：标题为 `MoOffice MO`（OCR 仍可能把
`M0` 读成 `MO`），表格为 `120  95`；before 对应的 `12¢  95`
已消失，720 的标题也恢复为 `MoOffice MO`。
after 文件 SHA-256：

| 文件 | SHA-256 |
| --- | --- |
| `docs/images/ui-v4-moslide-1440x900.png` | `59d405b330aa749e626078aa6529f131f106f329715edaa568c6186d63cd494c` |
| `docs/images/ui-v4-moslide-1280x800.png` | `63b87de8d441a47c29cfbbdbd9ca2fbc10f6e351196488074d4744edeeec15ec` |
| `docs/images/ui-v4-moslide-inspector-1440x900.png` | `75e0b10285cc3425b893023814f1fc7a72b0dd7a1817ebc327099c399f88d558` |
| `docs/images/ui-v4-moslide-720x480.png` | `477bf7af74dbd4ad621a2992f9a05c52f8cb336f51c697fa454035a866e2bd1d` |
| `docs/images/ui-v4-before-after-1440x900.png` | `af1843e35b60062c521968ab38a02822a70fd3560a51bd8558d8188f726f9333` |
| `docs/images/ui-v4-before-after-720x480.png` | `6b270b17af7b338542e6769bf880fc323fc9479e3ec5f0dba4834d8209ede4e0` |
| `docs/evidence/ui-v4-text-round2/moslide-title-table-1280-before-after.png` | `7937bc4e8447baf9a013759a4e45c4d6fe97ae9487138aecec1b478e5f5a1961` |

完整 audit 详见 [`ui-v4.md`](ui-v4.md) 和
[`docs/evidence/ui-v4/`](ui-v4/)；本轮没有改动 audit schema 或 capture
工具。

## 验证

以下命令在仓库根目录执行并通过：

```sh
export MOUI_SKIA_DISABLE_PREBUILD_SKIA=1
moon check --deny-warn
moon check --target wasm-gc --deny-warn
moon fmt --check
```

真实 Skia native 测试（不含 `MOUI_SKIA_DISABLE_PREBUILD_SKIA`）：

```sh
moon test -p moui-mbt/mooffice_pptx -p moui-mbt/mooffice_pdf_export \
  -p moui-mbt/mooffice_xlsx -p moui-mbt/mooffice_docx \
  -p moui-mbt/mooffice/editors/moslide -p moui-mbt/mooffice/editors/mosheet \
  -p moui-mbt/mooffice/editors/mowrite -p moui-mbt/mooffice/app \
  --target native
```

结果：`moon check --deny-warn`、`moon check --target wasm-gc --deny-warn`、
`moon fmt --check` 均通过；native 测试
`Total tests: 341, passed: 341, failed: 0`。

## 限制

- 本轮只修 `TextRun.frame` 过窄导致的 Skia 裁切，不改
  `0.55em/字符` 的换行估算；极端超长、无断点的拉丁串仍可能按估算
  换行，若真实字形超出内容框，最终会由外层 clip 截断。
- 证据是 2× offscreen Skia surface，不是原生窗口或 fullscreen；
  不声称做过原生窗口截图验证。
- OCR 只用于辅助定位，完整字符串和布局 frame 以语义树为准；
  `MoUI` 是裁切后像素的误读，不是仓库中的真实 UI 字符串。
