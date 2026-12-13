///|
let demo_page_break_marker : String = "MOOFFICE_PAGE_BREAK_MARKER"

///|
fn demo_title_run_properties() -> @document.RunProperties {
  @docx2html.run_properties(
    is_bold=true,
    font_size=Some(22.0),
    font=Some("Noto Sans SC"),
    color=Some("1F4E79"),
  )
}

///|
fn demo_page_title(text : String) -> @document.DocumentElement {
  @docx2html.paragraph(
    [
      @docx2html.run(
        [@docx2html.text(text)],
        properties=@document.run_properties(
          is_bold=true,
          font_size=Some(18.0),
          color=Some("1F4E79"),
        ),
      ),
    ],
    properties=@document.paragraph_properties(alignment=Some("center")),
  )
}

///|
fn demo_body(text : String) -> @document.DocumentElement {
  @docx2html.paragraph(
    [@docx2html.run([@docx2html.text(text)])],
    properties=@document.paragraph_properties(alignment=Some("left")),
  )
}

///|
fn demo_page_break() -> @document.DocumentElement {
  @docx2html.paragraph([
    @docx2html.run([@docx2html.text(demo_page_break_marker)]),
  ])
}

///|
fn replace_all(text : String, old : String, replacement : String) -> String {
  let builder = StringBuilder()
  let mut remaining = text
  while true {
    match remaining.find(old) {
      Some(index) => {
        builder.write_string(remaining[0:index].to_owned())
        builder.write_string(replacement)
        remaining = remaining[index + old.length():].to_owned()
      }
      None => {
        builder.write_string(remaining)
        break
      }
    }
  }
  builder.to_string()
}

///|
/// The document model can describe a page break, but docx2html@0.8.1's run
/// writer only serializes line breaks. The fixture therefore writes a unique
/// text marker and replaces the complete text node with a real OOXML
/// `<w:br w:type="page"/>` while preserving the rest of the package.
fn inject_real_page_breaks(
  bytes : FixedArray[Byte],
) -> FixedArray[Byte] raise MoDocxError {
  let archive = @zip.read_all(Bytes::from_array(bytes[:]).exact_view()) catch {
    error => raise BuildFailed("fixture zip read failed: " + error.to_string())
  }
  let part = "word/document.xml"
  let data = match archive.get(part) {
    Some(value) => value
    None => raise BuildFailed("fixture word/document.xml is missing")
  }
  let source = @utf8.decode(data) catch {
    _ => raise BuildFailed("fixture document.xml is not UTF-8")
  }
  let marker_node = "<w:t>" + demo_page_break_marker + "</w:t>"
  let break_node = "<w:br w:type=\"page\"/>"
  let patched = replace_all(source, marker_node, break_node)
  if patched == source {
    raise BuildFailed("fixture page break marker was not found")
  }
  ignore(archive.replace(part, @utf8.encode(patched).exact_view()))
  let output = @zip.write(archive, preserve=true) catch {
    error => raise BuildFailed("fixture zip write failed: " + error.to_string())
  }
  output.to_fixedarray()
}

///|
pub fn demo_bytes() -> FixedArray[Byte] raise MoDocxError {
  let paragraphs : Array[@document.DocumentElement] = [
    @docx2html.paragraph(
      [
        @docx2html.run(
          [@docx2html.text("MoOffice MoWrite M1 · 多页富文本文档")],
          properties=demo_title_run_properties(),
        ),
      ],
      properties=@document.paragraph_properties(alignment=Some("center")),
    ),
    @docx2html.paragraph([
      @docx2html.run(
        [@docx2html.text("粗体纪要")],
        properties=@document.run_properties(
          is_bold=true,
          font_size=Some(16.0),
          color=Some("1F4E79"),
        ),
      ),
      @docx2html.run(
        [@docx2html.text(" · 斜体说明")],
        properties=@document.run_properties(
          is_italic=true,
          font_size=Some(14.0),
          color=Some("008080"),
        ),
      ),
      @docx2html.run(
        [@docx2html.text(" · 下划线强调")],
        properties=@document.run_properties(
          is_underline=true,
          font_size=Some(12.0),
          color=Some("C55A11"),
        ),
      ),
    ]),
    demo_body(
      "本段用于验证多 run 保留：粗体、斜体、下划线与颜色来自真实 OOXML run 属性。",
    ),
    demo_body(
      "MoWrite M1 使用 pagelayout 生成全篇页面，并在每页保留真实文本坐标、矩形和换行信息。",
    ),
    demo_body(
      "点击段落选择整段，点击 run 可编辑其文本；切换页面或段落前会先提交 pending edit。",
    ),
    demo_page_break(),
    demo_page_title("第二页 · 页面导航与段落操作"),
    demo_body(
      "左侧页面栏显示 1..N。PageUp/PageDown 或页面按钮可切换当前页，状态栏同步显示页码。",
    ),
    @docx2html.paragraph(
      [
        @docx2html.run(
          [@docx2html.text("第二页正文 ")],
          properties=@document.run_properties(
            is_bold=true,
            font_size=Some(16.0),
            color=Some("1F4E79"),
          ),
        ),
        @docx2html.run(
          [@docx2html.text("多 run 已编辑 ")],
          properties=@document.run_properties(
            is_italic=true,
            font_size=Some(14.0),
            color=Some("008080"),
          ),
        ),
        @docx2html.run(
          [@docx2html.text("下划线强调")],
          properties=@document.run_properties(
            is_underline=true,
            font_size=Some(12.0),
            color=Some("C55A11"),
          ),
        ),
      ],
      properties=@document.paragraph_properties(alignment=Some("left")),
    ),
    demo_body(
      "插入段落会继承当前段落首个 run 的粗体、斜体和下划线，并创建一个可编辑 CJK run。",
    ),
    demo_page_break(),
    demo_page_title("第三页 · 保存与往返"),
    demo_body(
      "保存前会提交待编辑 run，随后通过 source-pinned splice 写回主文档 part。",
    ),
    demo_body(
      "未修改的 OOXML part 与未知 run 属性保持原有字节；M1 的写回边界见 README。",
    ),
  ]
  let initial = @docx2html.write_docx(paragraphs) catch {
    error => raise BuildFailed(@debug.to_string(error))
  }
  let bytes = inject_real_page_breaks(initial.to_fixedarray())
  let rendered = @pagelayout_docx.render_docx(Bytes::from_array(bytes[:])) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  if rendered.pages.length() != 3 {
    raise BuildFailed(
      "demo DOCX must paginate to exactly three pages, got \{rendered.pages.length()}",
    )
  }
  bytes
}

///|
pub fn MoDoc::demo() -> MoDoc raise MoDocxError {
  MoDoc::load(demo_bytes())
}
