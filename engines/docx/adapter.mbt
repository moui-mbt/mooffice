///|
fn bytes_view(bytes : FixedArray[Byte]) -> BytesView {
  Bytes::from_array(bytes[:]).exact_view()
}

///|
fn color_of(color : @pagelayout.Color) -> MoDocColor {
  MoDocColor::new(color.r, color.g, color.b)
}

///|
fn font_of(
  model : @pagelayout.PageModel,
  index : Int32,
) -> @pagelayout.FontSpec {
  if index >= 0 && index < model.fonts.length() {
    model.fonts[index]
  } else {
    { family: "Noto Sans CJK SC", bold: false, italic: false, }
  }
}

///|
fn run_text(children : Array[@document.DocumentElement]) -> (String, Bool) {
  let builder = StringBuilder()
  let mut text_only = true
  for child in children {
    match child {
      @document.Text(value) => builder.write_string(value)
      _ => text_only = false
    }
  }
  (builder.to_string(), text_only)
}

///|
fn unsupported_paragraph_reason(
  run_count : Int32,
  non_text_run : Bool,
  non_run_child : Bool,
) -> String? {
  if non_run_child {
    Some("段落含超链接、域等非直接 run 内容")
  } else if run_count != 1 {
    Some("段落含 \{run_count} 个 run；M0 仅支持单 run 段落")
  } else if non_text_run {
    Some("run 含 tab、换行、字段或图片等非纯文本内容")
  } else {
    None
  }
}

///|
fn collect_paragraphs(
  document : @document.DocumentElement,
) -> (Array[MoDocParagraph], Array[String]) {
  let paragraphs : Array[MoDocParagraph] = []
  let unsupported : Array[String] = []
  let children = match document {
    @document.Document(children~, ..) => children
    _ => {
      unsupported.push("文档根不是 w:document，无法读取正文段落")
      return (paragraphs, unsupported)
    }
  }
  let mut paragraph_index = 0
  for child in children {
    match child {
      @document.Paragraph(children=contents, ..) => {
        let runs : Array[MoDocRun] = []
        let mut non_text_run = false
        let mut non_run_child = false
        for content in contents {
          match content {
            @document.Run(children=run_children, ..) => {
              let (text, text_only) = run_text(run_children)
              if !text_only {
                non_text_run = true
              }
              let run_index = runs.length()
              runs.push({
                index: run_index,
                address: "p[\{(paragraph_index + 1)}]/r[\{(run_index + 1)}]",
                text,
              })
            }
            _ => non_run_child = true
          }
        }
        let address = "p[\{(paragraph_index + 1)}]"
        let builder = StringBuilder()
        for run in runs {
          builder.write_string(run.text)
        }
        let reason = unsupported_paragraph_reason(
          runs.length(),
          non_text_run,
          non_run_child,
        )
        let editable = reason is None
        paragraphs.push({
          index: paragraph_index,
          address,
          plain_text: builder.to_string(),
          runs,
          editable,
          unsupported_reason: reason,
        })
        match reason {
          Some(message) => unsupported.push(address + "： " + message)
          None => ()
        }
        paragraph_index = paragraph_index + 1
      }
      @document.Table(..) =>
        unsupported.push(
          "正文含表格；M0 绘制分页占位，不编辑表格",
        )
      @document.Hyperlink(..) =>
        unsupported.push("正文含段落级超链接；M0 不编辑该内容")
      _ => ()
    }
  }
  (paragraphs, unsupported)
}

///|
fn page_text_runs(model : @pagelayout.PageModel) -> Array[@pagelayout.GlyphRun] {
  let runs : Array[@pagelayout.GlyphRun] = []
  for page in model.pages {
    for item in page.items {
      match item {
        @pagelayout.PageItem::Text(run) => runs.push(run)
        _ => ()
      }
    }
  }
  runs
}

///|
fn run_paragraph_index(
  paragraphs : Array[MoDocParagraph],
  model : @pagelayout.PageModel,
) -> (Array[Int32?], Array[String]) {
  let runs = page_text_runs(model)
  let run_starts : Array[Int32] = []
  let builder = StringBuilder()
  let mut cursor = 0
  for run in runs {
    run_starts.push(cursor)
    builder.write_string(run.text)
    cursor = cursor + run.text.length()
  }
  let stream = builder.to_string()
  let paragraph_starts : Array[Int32] = Array::make(paragraphs.length(), 0)
  let paragraph_ends : Array[Int32] = Array::make(paragraphs.length(), 0)
  let mut search_cursor = 0
  for paragraph in paragraphs {
    let text = paragraph.plain_text
    if text == "" {
      continue
    }
    let remaining = stream[search_cursor:]
    match remaining.find(text) {
      Some(relative) => {
        let start = search_cursor + relative
        let end = start + text.length()
        paragraph_starts[paragraph.index] = start
        paragraph_ends[paragraph.index] = end
        search_cursor = end
      }
      None => ()
    }
  }
  let result : Array[Int32?] = Array::make(runs.length(), None)
  let mut run_index = 0
  let mut unmapped = false
  for _ in runs {
    let start = run_starts[run_index]
    for paragraph in paragraphs {
      let paragraph_start = paragraph_starts[paragraph.index]
      let paragraph_end = paragraph_ends[paragraph.index]
      if paragraph_end > paragraph_start &&
        start >= paragraph_start &&
        start < paragraph_end {
        result[run_index] = Some(paragraph.index)
        break
      }
    }
    if result[run_index] is None {
      unmapped = true
    }
    run_index = run_index + 1
  }
  let notes : Array[String] = []
  if unmapped {
    notes.push(
      "部分分页文字无法回映到源段落；点击高亮仅覆盖已映射行",
    )
  }
  (result, notes)
}

///|
fn text_item(
  model : @pagelayout.PageModel,
  run : @pagelayout.GlyphRun,
  paragraph_index : Int32?,
) -> MoDocTextItem {
  let font = font_of(model, run.font)
  {
    paragraph_index,
    x_pt: run.x_pt,
    baseline_pt: run.baseline_pt,
    size_pt: run.size_pt,
    width_pt: run.width_pt(),
    text: run.text,
    font_family: font.family,
    bold: font.bold,
    italic: font.italic,
    color: color_of(run.color),
  }
}

///|
fn convert_pages(
  model : @pagelayout.PageModel,
  paragraphs : Array[MoDocParagraph],
) -> (Array[MoDocPage], Array[String]) {
  let (paragraph_indexes, mapping_notes) = run_paragraph_index(
    paragraphs, model,
  )
  let pages : Array[MoDocPage] = []
  let notes : Array[String] = mapping_notes
  let mut text_run_index = 0
  let mut image_note = false
  let mut graphic_note = false
  for page in model.pages {
    let items : Array[MoDocPageItem] = []
    for item in page.items {
      match item {
        @pagelayout.PageItem::Text(run) => {
          let paragraph_index = if text_run_index < paragraph_indexes.length() {
            paragraph_indexes[text_run_index]
          } else {
            None
          }
          items.push(Text(text_item(model, run, paragraph_index)))
          text_run_index = text_run_index + 1
        }
        @pagelayout.PageItem::Rect(rect) =>
          items.push(
            Rect({
              x_pt: rect.x_pt,
              y_pt: rect.y_pt,
              w_pt: rect.w_pt,
              h_pt: rect.h_pt,
              fill: match rect.fill {
                Some(color) => Some(color_of(color))
                None => None
              },
              stroke: match rect.stroke {
                Some(color) => Some(color_of(color))
                None => None
              },
              stroke_w_pt: rect.stroke_w_pt,
            }),
          )
        @pagelayout.PageItem::Image(image) => {
          if !image_note {
            notes.push(
              "页面含图片；M0 仅绘制真实几何占位框，不编辑图片",
            )
            image_note = true
          }
          items.push(
            Image({
              x_pt: image.x_pt,
              y_pt: image.y_pt,
              w_pt: image.w_pt,
              h_pt: image.h_pt,
              mime: image.mime,
            }),
          )
        }
        @pagelayout.PageItem::Graphic(graphic) => {
          if !graphic_note {
            notes.push(
              "页面含矢量图形；M0 绘制占位框，不编辑图形",
            )
            graphic_note = true
          }
          items.push(
            Unsupported({
              x_pt: graphic.x_pt,
              y_pt: graphic.y_pt,
              w_pt: 140.0,
              h_pt: 24.0,
              label: "矢量图形（M0 占位）",
            }),
          )
        }
        @pagelayout.PageItem::Link(_) | @pagelayout.PageItem::Anchor(_) => ()
      }
    }
    pages.push({ width_pt: page.width_pt, height_pt: page.height_pt, items, })
  }
  (pages, notes)
}

///|
fn make_document(
  bytes : FixedArray[Byte],
  annotated : @docx.DocxAnnotatedResult,
  rendered : @pagelayout.PageModel,
) -> MoDoc raise MoDocxError {
  if rendered.pages.length() == 0 {
    raise RenderFailed("pagelayout returned no pages for this DOCX")
  }
  let (paragraphs, paragraph_notes) = collect_paragraphs(
    annotated.result().document,
  )
  if paragraphs.length() == 0 {
    raise Unsupported(
      "DOCX has no direct body paragraphs; M0 needs a paragraph to edit",
    )
  }
  let (pages, page_notes) = convert_pages(rendered, paragraphs)
  let unsupported : Array[String] = []
  for note in paragraph_notes {
    unsupported.push(note)
  }
  for note in page_notes {
    unsupported.push(note)
  }
  {
    source_bytes: bytes,
    annotated,
    story: annotated.main_story_source(),
    paragraphs_data: paragraphs,
    pages_data: pages,
    unsupported_data: unsupported,
  }
}

///|
pub fn MoDoc::load(bytes : FixedArray[Byte]) -> MoDoc raise MoDocxError {
  if bytes.length() == 0 {
    raise LoadFailed("DOCX bytes are empty")
  }
  let view = bytes_view(bytes)
  let annotated = @docx.read_docx_annotated(view) catch {
    error => raise LoadFailed(@debug.to_string(error))
  }
  let rendered = @pagelayout_docx.render_docx(Bytes::from_array(bytes[:])) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  make_document(bytes, annotated, rendered)
}

///|
pub fn MoDoc::replace_paragraph_text(
  self : MoDoc,
  paragraph_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
    Some(value) => value
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    raise Unsupported(paragraph.address + "： " + reason)
  }
  let run = match paragraph.runs {
    [run] => run
    _ =>
      raise Unsupported(
        paragraph.address + "： M0 only replaces a single-run paragraph",
      )
  }
  if run.text == text {
    return self
  }
  let (plan, _receipt) = @docx.plan_run_text_replacement(
    self.annotated,
    self.story,
    at_relative=run.address,
    expect=run.text,
    text~,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}
