# MoOffice 真实文件打开 / 保存 / 另存为证据

基线：`origin/main@1848d6fb473dc507730c3982957b3ee6fb634cc6`。
分支：`wzzc-dev/mooffice-file-dialogs`。MoUI：`0.10.7`。

本变更只接 app/UI 与平台入口，不改 DTO、文档数据、renderer 坐标/命中
测试、undo/redo、公式、动画、分页、PDF 或任何 `engines/` 包。

## API 与程序接线

`program_with_file` 新增可选参数
`environment~ : @services.AppEnvironment = @services.AppEnvironment::new()`。
程序闭包捕获 `environment.services()`，文件消息统一交给
`update_with_services`；其他消息继续委托既有 `update_with_save`，因此
`update` / `update_with_save` 和同步 `save~` 回调保持兼容。

使用的 MoUI 0.10.7 接口：

```moonbit
@services.AppEnvironment::new(...)
@services.AppEnvironment::services()
@services.AppServices::files()
@services.FileDialogOptions::new(title~, filters~, default_name~)
@services.FileServices::open_file(options~)
@services.FileServices::save_file(options~)
@services.FileServices::read_bytes(path)
@services.FileServices::write_bytes(path, bytes)
```

`ServiceTask[T]` 通过 `.effect(map=...)` 转为 `@moui.Effect[Msg]`，并在
消息处理里显式匹配 `Success` / `Failure` / `Cancelled`。

新增消息：

- `OpenFileRequested`
- `SaveFileAsRequested`
- `FileOpenPicked(ServiceTaskResult[String])`
- `FileReadCompleted(String, ServiceTaskResult[Bytes])`
- `FileSavePicked(ServiceTaskResult[String])`
- `FileWriteCompleted(String, ServiceTaskResult[Unit])`

## 三条文件流程

### 打开文件

`OpenFileRequested` 调用 `open_file`，filter 为
`["pptx", "xlsx", "xlsm", "docx"]`。选中路径后调用 `read_bytes(path)`；
读取成功后按扩展名复用 PPTX/XLSX/DOCX loader，并同时设置
`source_path`、`save_path` 和“已打开路径”状态。

- `.pptx` 切到 MoSlide。
- `.xlsx` / `.xlsm` 切到 MoSheet。
- `.docx` 切到 MoWrite。
- 取消、服务不可用、读取失败、未知扩展名或解析失败都不清空当前文档，错误
  写入对应工作区的状态/错误字段。

### 保存

标题栏和 File Ribbon 的 `Save` 继续保存当前活动文档。已打开或已另存为的
文档使用更新后的 `save_path` 直接写回；同步 `save~` 回调继续支持 CLI 初始
文件、平台入口和测试。

### 另存为

`SaveFileAsRequested` 按当前 kind 调用 `save_file`：

| 工作区 | filter | 默认扩展名 | 写入前序列化 |
| --- | --- | --- | --- |
| MoSlide | `pptx` | `.pptx` | `PptxDocument::save` |
| MoSheet | `xlsx` | `.xlsx` | 提交 cell/formula 后 `MoWorkbook::save` |
| MoWrite | `docx` | `.docx` | 提交段落/页眉页脚后 `MoDoc::save` |

只有 `write_bytes` 成功才更新 `save_path`、清除 dirty 并显示“已另存为
路径”；写入中、取消或失败不会提前标记为已保存。pending path/kind 防止
过期写入结果修改另一份文档的保存状态。

## UI 与响应式

三个工作区 File Ribbon 均增加真实的“打开文件”“另存为”，并保留“加载
示例”“保存”“导出 PDF”等现有动作。空状态从只提“加载示例”改为“打开文件
或加载示例开始”。720 宽 compact Ribbon 使用同一 `ui_ribbon_command`
的图标 + 小标签变体，按钮高度仍为 34 DIP；四个必需动作在 720 截图中仍
可见文字，语义树也保留完整 label/description。

## 平台入口

| 入口 | 注入 | 结果 |
| --- | --- | --- |
| `linux_skia` | `@platform_host.app_environment()` | 桌面原生打开/另存为 |
| `macos_skia` | `@platform_host.app_environment()` | 桌面原生打开/另存为 |
| `windows_skia` | `@platform_host.app_environment()` | 桌面原生打开/另存为 |
| `web_wasm` | `@web.app_environment()` | 浏览器选择器可用；二进制读写不可用 |

Web 0.10.7 后端的 `read_bytes` / `write_bytes` 返回 unavailable；实际错误
显示在状态栏/属性区，不声称 Web 已完成原生文件读写。现有 timer、
window_controls、CLI 初始文件读取和同步保存回退均保留。

## 测试

新增 `app/file_dialogs_test.mbt` 共 10 个 native 测试，使用同步 fake
`FileServices` 走完整 service/effect 路径：

- `program_with_file` 捕获注入的 `AppEnvironment`。
- 打开真实 `fixtures/mooffice-demo.pptx`、`.xlsx`、`.docx`，验证 kind、
  路径、内容和 filter。
- 打开取消、读取失败、服务不可用、未知扩展名、解析失败均保留当前文档且
  错误可读。
- MoSlide/MoSheet/MoWrite 另存为：验证对话框参数、序列化字节、write 成功
  后的 `save_path`/dirty/状态，并重新加载写出字节验证内容与结构。
- 写入失败保持 dirty 和旧路径。
- 打开后保存、另存为后保存都写回当前 `save_path`。
- 另存为取消和写入取消保持 dirty、旧路径并显示错误。

CI 八包 native 测试总数：**339 passed / 0 failed**（基线 329，加上 10 个
文件服务测试）。

## Screenshot evidence

全部 PNG 来自真实仓库 fixture 与公开 `@app.Msg`/`update` 状态，2×
offscreen Skia surface。capture JSON 均为 `ok:true`、`renderer:"skia"`、
`diagnostics:[]`；inspect/audit 均 `dimensions_ok:true`、
`non_scroll_out_of_root=0`、`diagnostics=[]`。

### 1440×900（PNG 2880×1800）

| 工作区 | PNG | SHA-256 | Capture JSON |
| --- | --- | --- | --- |
| MoSlide | `docs/images/file-dialogs-slide-1440x900.png` | `6fdc65d2284419a8f5ca3b464e2ed3ba6053b3110ecb9b36177506183d2f3425` | `docs/evidence/file-dialogs/slide-1440x900.json` |
| MoSheet | `docs/images/file-dialogs-sheet-1440x900.png` | `659d26dd2a1101789bff005d92fdd078d478096ac8212151402710e4baf27d73` | `docs/evidence/file-dialogs/sheet-1440x900.json` |
| MoWrite | `docs/images/file-dialogs-write-1440x900.png` | `cef05009ed3d0e6a8b5651b624414172a63ec0ec4fd9c8176c7e5f10f324fb45` | `docs/evidence/file-dialogs/write-1440x900.json` |

### 720×480（PNG 1440×960）

| 工作区 | PNG | SHA-256 | Capture JSON |
| --- | --- | --- | --- |
| MoSlide | `docs/images/file-dialogs-slide-720x480.png` | `d3a0391df97f31357150f9eb269eacc807f6d7e9dd04e3ebdaf54905413b42f1` | `docs/evidence/file-dialogs/slide-720x480.json` |
| MoSheet | `docs/images/file-dialogs-sheet-720x480.png` | `5ee0e1a752ead20dd276fd41079c5473074006e8e9c68ca7207e93c0186ab211` | `docs/evidence/file-dialogs/sheet-720x480.json` |
| MoWrite | `docs/images/file-dialogs-write-720x480.png` | `606f85fecc7d03a2542f624bc81cf9c6d97a4363de092e343ee68684745fa0cf` | `docs/evidence/file-dialogs/write-720x480.json` |

每个尺寸的六份语义/边界证据：

| Capture | 语义节点 | 可聚焦 | 动作 | ScrollView | 滚动子树越界 | 非滚动越界 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| MoSlide 1440×900 | 135 | 50 | 100 | 2 | 0 | 0 |
| MoSlide 720×480 | 125 | 50 | 100 | 2 | 4 | 0 |
| MoSheet 1440×900 | 107 | 42 | 86 | 1 | 0 | 0 |
| MoSheet 720×480 | 85 | 37 | 76 | 1 | 0 | 0 |
| MoWrite 1440×900 | 142 | 63 | 127 | 2 | 11 | 0 |
| MoWrite 720×480 | 130 | 61 | 123 | 2 | 22 | 0 |

compact semantics 位于 `docs/evidence/file-dialogs/inspect-*.json`，
audit summary 位于 `docs/evidence/file-dialogs/audit-*.json`。六份
semantics 都包含“打开文件”“另存为”“加载示例”“保存”节点。

复现截图与审计：

```sh
tools/screenshot_ui_v3/capture_file_dialogs.sh
MOOFFICE_UI_V2_TMP=/tmp/mooffice-file-dialogs-inspect \
  tools/screenshot_ui_v3/inspect_file_dialogs.sh
```

## 未自动验证的边界

- CI 没有原生窗口/display，未自动点击 Linux/macOS/Windows 原生对话框；
  fake/synchronous `FileServices` 验证了选择、读取、序列化、写入、取消和
  错误的完整 effect 路径。
- macOS/Windows 原生窗口未在本机启动；只做入口编译/检查，不声称人工点击。
- Web 选择器可打开，但 0.10.7 的 `read_bytes` / `write_bytes` 二进制能力
  不可用；Web 不提供可往返的文件打开/保存。
- 截图是 offscreen Skia，不是原生窗口或 fullscreen 截图。
