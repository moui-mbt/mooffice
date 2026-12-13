///|
fn bytes_view(bytes : FixedArray[Byte]) -> BytesView {
  Bytes::from_array(bytes[:]).exact_view()
}

///|
fn color_of(color : @pagelayout.Color) -> MoDocColor {
  MoDocColor::new(color.r, color.g, color.b)
}

///|
fn run_format_of(properties : @document.RunProperties) -> MoDocRunFormat {
  {
    bold: properties.is_bold,
    italic: properties.is_italic,
    underline: properties.is_underline,
    font_size_pt: properties.font_size,
    font_family: properties.font,
    color: match properties.color {
      Some(value) =>
        if value == "auto" {
          None
        } else {
          MoDocColor::from_hex(value)
        }
      None => None
    },
  }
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
  } else if run_count == 0 {
    Some("段落没有可直接编辑的 run")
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
      @document.Paragraph(children=contents, properties~) => {
        let runs : Array[MoDocRun] = []
        let mut non_text_run = false
        let mut non_run_child = false
        for content in contents {
          match content {
            @document.Run(children=run_children, properties=run_properties) => {
              let (text, text_only) = run_text(run_children)
              if !text_only {
                non_text_run = true
              }
              let run_index = runs.length()
              runs.push({
                index: run_index,
                address: "p[\{(paragraph_index + 1)}]/r[\{(run_index + 1)}]",
                text,
                format: run_format_of(run_properties),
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
          alignment: MoDocAlign::from_ooxml(properties.alignment),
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
          "正文含表格；M1 绘制分页几何占位，不编辑表格",
        )
      @document.Hyperlink(..) =>
        unsupported.push("正文含段落级超链接；M1 不编辑该内容")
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
fn run_source_indexes(
  paragraphs : Array[MoDocParagraph],
  model : @pagelayout.PageModel,
) -> (Array[Int32?], Array[Int32?], Array[String]) {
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
  let run_result : Array[Int32?] = Array::make(runs.length(), None)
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
        let relative = start - paragraph_start
        let mut run_cursor = 0
        for source_run in paragraph.runs {
          let run_end = run_cursor + source_run.text.length()
          if source_run.text != "" &&
            relative >= run_cursor &&
            relative < run_end {
            run_result[run_index] = Some(source_run.index)
            break
          }
          run_cursor = run_end
        }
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
  (result, run_result, notes)
}

///|
fn text_item(
  model : @pagelayout.PageModel,
  run : @pagelayout.GlyphRun,
  paragraph_index : Int32?,
  run_index : Int32?,
) -> MoDocTextItem {
  let font = font_of(model, run.font)
  {
    paragraph_index,
    run_index,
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
  let (paragraph_indexes, run_indexes, mapping_notes) = run_source_indexes(
    paragraphs, model,
  )
  let pages : Array[MoDocPage] = []
  let notes : Array[String] = mapping_notes
  let mut text_run_index = 0
  let mut image_note = false
  let mut graphic_note = false
  for page_index, page in model.pages {
    let items : Array[MoDocPageItem] = []
    for item in page.items {
      match item {
        @pagelayout.PageItem::Text(run) => {
          let paragraph_index = if text_run_index < paragraph_indexes.length() {
            paragraph_indexes[text_run_index]
          } else {
            None
          }
          let run_index = if text_run_index < run_indexes.length() {
            run_indexes[text_run_index]
          } else {
            None
          }
          items.push(Text(text_item(model, run, paragraph_index, run_index)))
          if run.text.contains("\n") {
            items.push(
              LineBreak({
                x_pt: run.x_pt,
                baseline_pt: run.baseline_pt,
                width_pt: run.width_pt(),
              }),
            )
          }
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
              "页面含图片；M1 仅绘制真实几何占位框，不编辑图片",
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
              "页面含矢量图形；M1 绘制占位框，不编辑图形",
            )
            graphic_note = true
          }
          items.push(
            Unsupported({
              x_pt: graphic.x_pt,
              y_pt: graphic.y_pt,
              w_pt: 140.0,
              h_pt: 24.0,
              label: "矢量图形（M1 占位）",
            }),
          )
        }
        @pagelayout.PageItem::Link(_) | @pagelayout.PageItem::Anchor(_) => ()
      }
    }
    pages.push({
      number: page_index + 1,
      width_pt: page.width_pt,
      height_pt: page.height_pt,
      items,
    })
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
      "DOCX has no direct body paragraphs; MoWrite needs a paragraph to edit",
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
        paragraph.address +
        "： replace_paragraph_text only replaces a single-run paragraph",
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

///|
pub fn MoDoc::replace_run_text(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let (paragraph, run) = self.require_editable_run(paragraph_index, run_index)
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
  let _ = paragraph
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}

///|
fn MoDoc::require_editable_run(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
) -> (MoDocParagraph, MoDocRun) raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    raise Unsupported(paragraph.address + "： " + reason)
  }
  let run = match paragraph.run_at(run_index) {
    Some(value) => value
    None =>
      raise EditFailed(
        paragraph.address + " run index \{run_index} is out of range",
      )
  }
  (paragraph, run)
}

///|
pub fn MoDoc::format_run(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  bold? : Bool,
  italic? : Bool,
  underline? : Bool,
  font_size_pt? : Double,
  color? : MoDocColor,
) -> MoDoc raise MoDocxError {
  let _ = self.require_editable_run(paragraph_index, run_index)
  let mut updated = self
  match bold {
    Some(value) => {
      let format = @docx.docx_direct_format(bold=value) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  match italic {
    Some(value) => {
      let format = @docx.docx_direct_format(italic=value) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  match underline {
    Some(value) => {
      let format = @docx.docx_direct_format(underline=value) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  match color {
    Some(value) => {
      let format = @docx.docx_direct_format(color=value.to_hex()) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  if font_size_pt is Some(_) {
    let _ = match updated.paragraph_at(paragraph_index) {
      Some(paragraph) =>
        match paragraph.run_at(run_index) {
          Some(run) => run
          None => raise EditFailed("run disappeared during run formatting")
        }
      None => raise EditFailed("paragraph disappeared during run formatting")
    }
  }
  match font_size_pt {
    Some(size_pt) => {
      let clamped = size_pt.clamp(min=6.0, max=96.0)
      let paragraph_after = match updated.paragraph_at(paragraph_index) {
        Some(value) => value
        None => raise EditFailed("paragraph disappeared during run formatting")
      }
      let run_after = match paragraph_after.run_at(run_index) {
        Some(value) => value
        None => raise EditFailed("run disappeared during run formatting")
      }
      if !paragraph_after.editable {
        raise Unsupported(
          paragraph_after.address + "： 段落格式写回后不可编辑",
        )
      }
      let (part, data) = main_story_bytes(
        updated.annotated,
        updated.source_bytes,
      )
      let span = match updated.annotated.body_run_span(run_after.address) {
        Some(value) => value
        None => raise EditFailed("run byte span is missing")
      }
      let plan = patch_run_font_size_bytes(data, part, span, clamped)
      let patched = apply_main_part_patch(
        updated.source_bytes,
        part,
        data,
        plan,
      )
      updated = MoDoc::load(patched)
    }
    None => ()
  }
  updated
}

///|
fn MoDoc::apply_direct_run_format(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  format : @docx.DocxDirectFormat,
) -> MoDoc raise MoDocxError {
  let (paragraph, run) = self.require_editable_run(paragraph_index, run_index)
  let mut run_start = 0
  for source_run in paragraph.runs {
    if source_run.index == run.index {
      break
    }
    run_start = run_start + source_run.text.length()
  }
  let run_end = run_start + run.text.length()
  if run_end <= run_start {
    raise Unsupported(
      run.address +
      "： 空 run 不支持范围格式写回，请先编辑文本",
    )
  }
  let (plan, _receipt) = @docx.plan_docx_format(
    self.annotated,
    self.story,
    format~,
    range=(run_start, run_end),
    within=paragraph.address,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}

///|
pub fn MoDoc::set_paragraph_alignment(
  self : MoDoc,
  paragraph_index : Int32,
  align : MoDocAlign,
) -> MoDoc raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    raise Unsupported(paragraph.address + "： " + reason)
  }
  let align_value = match align.to_ooxml() {
    Some(value) => value
    None => raise Unsupported("unknown paragraph alignment is not writable")
  }
  if paragraph.alignment == align {
    return self
  }
  let (part, data) = main_story_bytes(self.annotated, self.source_bytes)
  let span = match self.annotated.body_paragraph_span(paragraph.address) {
    Some(value) => value
    None => raise EditFailed("paragraph byte span is missing")
  }
  let plan = patch_paragraph_alignment_bytes(data, part, span, align_value)
  let patched = apply_main_part_patch(self.source_bytes, part, data, plan)
  MoDoc::load(patched)
}

///|
pub fn MoDoc::insert_paragraph_after(
  self : MoDoc,
  paragraph_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  if text == "" {
    raise Unsupported("新段落需要一个可编辑的非空 run")
  }
  let inherited = match paragraph.runs {
    [run, ..] => run.format
    [] => MoDocRunFormat::empty()
  }
  let content : @docx.DocxInsertContent = {
    style: None,
    runs: [
      {
        text,
        bold: inherited.bold,
        italic: inherited.italic,
        underline: inherited.underline,
      },
    ],
  }
  let (part, _data) = main_story_bytes(self.annotated, self.source_bytes)
  let used_para_ids = archive_para_id_values(self.source_bytes)
  let (plan, _receipt) = @docx.plan_docx_paragraph_insertion(
    self.annotated,
    at=paragraph.address,
    before=false,
    content~,
    used_para_ids~,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let _ = part
  MoDoc::load(spliced.to_fixedarray())
}

///|
pub fn MoDoc::delete_paragraph(
  self : MoDoc,
  paragraph_index : Int32,
) -> MoDoc raise MoDocxError {
  if self.paragraph_count() <= 1 {
    raise Unsupported(
      "不能删除最后一个段落：文档至少需要一个正文段落",
    )
  }
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  let (plan, _receipt) = @docx.plan_docx_paragraph_deletion(
    self.annotated,
    at=paragraph.address,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}
