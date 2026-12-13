///|
fn demo_title_run_properties() -> @document.RunProperties {
  @docx2html.run_properties(
    is_bold=true,
    font_size=Some(22.0),
    font=Some("Noto Sans SC"),
  )
}

///|
fn demo_body_text(index : Int32) -> String {
  match index {
    0 =>
      "华南办公室季度纪要：CJK 正文用于真实分页、段落选择与保存往返验证。"
    1 =>
      "本段包含可编辑的纯文本，保存时通过 docx2html 的 source-pinned splice 写回。"
    2 =>
      "第二页内容：翻页后仍可点击段落并编辑，页码与段落地址保持可见。"
    3 =>
      "未支持的表格、页眉页脚、批注、图片与多 run 段落会明确报告，不会静默降级。"
    _ =>
      "第 \{(index + 1).to_string()} 段：MoOffice MoWrite M0 使用 pagelayout 生成首页，正文保留 CJK 字形与原始布局坐标。"
  }
}

///|
pub fn demo_bytes() -> FixedArray[Byte] raise MoDocxError {
  let paragraphs : Array[@document.DocumentElement] = []
  paragraphs.push(
    @docx2html.paragraph([
      @docx2html.run(
        [@docx2html.text("MoOffice MoWrite M0 · DOCX 文档")],
        properties=demo_title_run_properties(),
      ),
    ]),
  )
  for index in 0..<46 {
    paragraphs.push(
      @docx2html.paragraph([
        @docx2html.run([@docx2html.text(demo_body_text(index))]),
      ]),
    )
  }
  let bytes = @docx2html.write_docx(paragraphs) catch {
    error => raise BuildFailed(@debug.to_string(error))
  }
  let rendered = @pagelayout_docx.render_docx(bytes) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  if rendered.pages.length() < 2 {
    raise BuildFailed(
      "demo DOCX must paginate to at least two pages, got \{rendered.pages.length()}",
    )
  }
  bytes.to_fixedarray()
}

///|
pub fn MoDoc::demo() -> MoDoc raise MoDocxError {
  MoDoc::load(demo_bytes())
}
