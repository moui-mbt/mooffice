///|
/// Minimal byte-preserving OOXML edits for the two properties upstream does
/// not plan: paragraph `w:jc` and run `w:sz`/`w:szCs`. Everything outside the
/// touched tags stays byte-identical and the splice layer revalidates XML.

///|
priv struct XmlTagSpan {
  start : Int32
  end : Int32
  self_closing : Bool
}

///|
fn is_tag_name_delimiter(byte : Byte) -> Bool {
  byte is (b' ' | b'\t' | b'\r' | b'\n' | b'>' | b'/')
}

///|
fn find_bytes(
  data : BytesView,
  pattern : String,
  start : Int32,
  end : Int32,
) -> Int32? {
  let bounded_start = start.clamp(min=0, max=data.length())
  let bounded_end = end.clamp(min=bounded_start, max=data.length())
  if bounded_start == bounded_end {
    return None
  }
  let view = data.clamped_view(start=bounded_start, end=bounded_end)
  match view.find(@utf8.encode(pattern).exact_view()) {
    Some(offset) => Some(bounded_start + offset)
    None => None
  }
}

///|
fn find_open_tag(
  data : BytesView,
  name : String,
  start : Int32,
  end : Int32,
) -> XmlTagSpan? {
  let pattern = "<" + name
  let mut cursor = start
  while cursor < end {
    let found = match find_bytes(data, pattern, cursor, end) {
      Some(value) => value
      None => return None
    }
    let after_name = found + pattern.length()
    if after_name < data.length() && is_tag_name_delimiter(data.at(after_name)) {
      let close = match find_bytes(data, ">", after_name, end) {
        Some(value) => value
        None => return None
      }
      let tag_end = close + 1
      return Some({
        start: found,
        end: tag_end,
        self_closing: tag_end >= 2 && data.at(tag_end - 2) == b'/',
      })
    }
    cursor = found + 1
  }
  None
}

///|
fn find_close_tag(
  data : BytesView,
  name : String,
  start : Int32,
  end : Int32,
) -> Int32? {
  find_bytes(data, "</" + name + ">", start, end)
}

///|
fn is_xml_space_byte(byte : Byte) -> Bool {
  byte is (b' ' | b'\t' | b'\r' | b'\n')
}

///|
fn only_xml_space(data : BytesView, start : Int32, end : Int32) -> Bool {
  let mut cursor = start.clamp(min=0, max=data.length())
  let bounded_end = end.clamp(min=cursor, max=data.length())
  while cursor < bounded_end {
    if !is_xml_space_byte(data.at(cursor)) {
      return false
    }
    cursor = cursor + 1
  }
  true
}

///|
priv struct XmlToken {
  start : Int32
  end : Int32
  name : String
  closing : Bool
  self_closing : Bool
}

///|
fn xml_local_name(name : String) -> String {
  let units = name.code_units()
  let mut last = -1
  let mut index = 0
  while index < units.length() {
    let ch = units[index].to_int()
    if ch == ':'.to_int() || ch == '}'.to_int() {
      last = index
    }
    index = index + 1
  }
  if last >= 0 {
    name[last + 1:].to_owned()
  } else {
    name
  }
}

///|
fn skip_xml_comment(data : BytesView, cursor : Int32) -> Int32? {
  match find_bytes(data, "-->", cursor + 4, data.length()) {
    Some(end) => Some(end + 3)
    None => None
  }
}

///|
fn next_xml_token(data : BytesView, start : Int32) -> XmlToken? {
  let mut cursor = start.clamp(min=0, max=data.length())
  while cursor < data.length() {
    let byte = data.at(cursor)
    if byte != b'<' {
      cursor = cursor + 1
      continue
    }
    if cursor + 3 < data.length() &&
      data.at(cursor + 1) == b'!' &&
      data.at(cursor + 2) == b'-' &&
      data.at(cursor + 3) == b'-' {
      cursor = match skip_xml_comment(data, cursor) {
        Some(value) => value
        None => return None
      }
      continue
    }
    if cursor + 8 < data.length() &&
      data.at(cursor + 1) == b'!' &&
      data.at(cursor + 2) == b'[' {
      let close = match find_bytes(data, "]]>", cursor + 9, data.length()) {
        Some(value) => value
        None => return None
      }
      cursor = close + 3
      continue
    }
    if cursor + 1 < data.length() && data.at(cursor + 1) == b'?' {
      let close = match find_bytes(data, "?>", cursor + 2, data.length()) {
        Some(value) => value
        None => return None
      }
      cursor = close + 2
      continue
    }
    let mut end = cursor + 1
    let mut quote : Byte? = None
    while end < data.length() {
      let current = data.at(end)
      match quote {
        Some(expected) => if current == expected { quote = None }
        None =>
          if current == b'"' || current == b'\'' {
            quote = Some(current)
          } else if current == b'>' {
            break
          }
      }
      end = end + 1
    }
    if end >= data.length() {
      return None
    }
    let tag_end = end + 1
    let mut name_start = cursor + 1
    let closing = data.at(name_start) == b'/'
    if closing {
      name_start = name_start + 1
    }
    while name_start < end && is_xml_space_byte(data.at(name_start)) {
      name_start = name_start + 1
    }
    let mut name_end = name_start
    while name_end < end && !is_tag_name_delimiter(data.at(name_end)) {
      name_end = name_end + 1
    }
    let self_closing = !closing && tag_end >= 2 && data.at(tag_end - 2) == b'/'
    return Some({
      start: cursor,
      end: tag_end,
      name: @utf8.decode(data.clamped_view(start=name_start, end=name_end)) catch {
        _ => ""
      },
      closing,
      self_closing,
    })
  }
  None
}

///|
fn find_body_content_range(data : BytesView) -> (Int32, Int32)? {
  let mut cursor = 0
  while cursor < data.length() {
    let token = match next_xml_token(data, cursor) {
      Some(value) => value
      None => return None
    }
    if !token.closing && xml_local_name(token.name) == "body" {
      if token.self_closing {
        return Some((token.end, token.end))
      }
      let close = match find_bytes(data, "</", token.end, data.length()) {
        Some(value) => value
        None => return None
      }
      let mut scan = close
      while scan < data.length() {
        let candidate = match next_xml_token(data, scan) {
          Some(value) => value
          None => return None
        }
        if candidate.closing && xml_local_name(candidate.name) == "body" {
          return Some((token.end, candidate.start))
        }
        scan = candidate.end
      }
      return None
    }
    cursor = token.end
  }
  None
}

///|
/// Byte spans of direct `w:body` table children, in document order. Only the
/// target table bytes are ever replaced; nested tables never enter this list.
fn body_table_spans(data : BytesView) -> Array[(Int32, Int32)] {
  let spans : Array[(Int32, Int32)] = []
  let (content_start, content_end) = match find_body_content_range(data) {
    Some(value) => value
    None => return spans
  }
  let mut depth = 0
  let mut cursor = content_start
  let mut table_start : Int32? = None
  while cursor < content_end {
    let token = match next_xml_token(data, cursor) {
      Some(value) => value
      None => break
    }
    let name = xml_local_name(token.name)
    if !token.closing {
      if depth == 0 && name == "tbl" && !token.self_closing {
        table_start = Some(token.start)
      }
      if !token.self_closing {
        depth = depth + 1
      }
    } else if depth > 0 {
      depth = depth - 1
      if depth == 0 && name == "tbl" {
        match table_start {
          Some(start) => spans.push((start, token.end))
          None => ()
        }
        table_start = None
      }
    }
    cursor = token.end
  }
  spans
}

///|
fn root_namespace_map(data : BytesView) -> Map[String, String] {
  let namespaces : Map[String, String] = Map([])
  let mut cursor = 0
  let mut root : XmlToken? = None
  while cursor < data.length() {
    let token = match next_xml_token(data, cursor) {
      Some(value) => value
      None => break
    }
    if !token.closing {
      root = Some(token)
      break
    }
    cursor = token.end
  }
  match root {
    None => namespaces
    Some(token) => {
      let start = token.start
      let end = token.end
      let mut scan = start
      let bytes = data
      while scan < end {
        let needle = "xmlns"
        let found = match find_bytes(bytes, needle, scan, end) {
          Some(value) => value
          None => break
        }
        let after = found + needle.length()
        let mut prefix_end = after
        let mut prefix = ""
        if prefix_end < end && bytes.at(prefix_end) == b':' {
          prefix_end = prefix_end + 1
          let prefix_start = prefix_end
          while prefix_end < end && bytes.at(prefix_end) != b'=' {
            prefix_end = prefix_end + 1
          }
          prefix = @utf8.decode(
            bytes.clamped_view(start=prefix_start, end=prefix_end),
          ) catch {
            _ => ""
          }
        }
        if prefix_end < end && bytes.at(prefix_end) == b'=' {
          let mut value_start = prefix_end + 1
          if value_start < end &&
            (bytes.at(value_start) == b'"' || bytes.at(value_start) == b'\'') {
            let quote = bytes.at(value_start)
            value_start = value_start + 1
            let mut value_end = value_start
            while value_end < end && bytes.at(value_end) != quote {
              value_end = value_end + 1
            }
            let value = @utf8.decode(
              bytes.clamped_view(start=value_start, end=value_end),
            ) catch {
              _ => ""
            }
            namespaces[prefix] = value
            scan = value_end + 1
          } else {
            scan = after
          }
        } else {
          scan = after
        }
      }
      namespaces
    }
  }
}

///|
/// The final direct body-level `w:sectPr`, identified by proving that only
/// whitespace remains between its closing tag and `</w:body>`. A
/// paragraph-level sectPr always has `</w:p>` or other body markup after it,
/// so it can never be selected accidentally.
fn find_final_body_section(data : BytesView) -> (XmlTagSpan, Int32)? {
  let body = match find_open_tag(data, "w:body", 0, data.length()) {
    Some(value) => value
    None => return None
  }
  let body_close = match
    find_close_tag(data, "w:body", body.end, data.length()) {
    Some(value) => value
    None => return None
  }
  let mut cursor = body.end
  let mut found : (XmlTagSpan, Int32)? = None
  while cursor < body_close {
    let open = match find_open_tag(data, "w:sectPr", cursor, body_close) {
      Some(value) => value
      None => break
    }
    let close = match find_close_tag(data, "w:sectPr", open.end, body_close) {
      Some(value) => value
      None => break
    }
    let close_end = close + "</w:sectPr>".length()
    if only_xml_space(data, close_end, body_close) {
      found = Some((open, close))
      break
    }
    cursor = close_end
  }
  found
}

///|
fn has_final_body_section(data : BytesView) -> Bool {
  match find_final_body_section(data) {
    Some(_) => true
    None => false
  }
}

///|
fn xml_text_escape(text : String) -> String {
  let builder = StringBuilder()
  for char in text {
    match char {
      '&' => builder.write_string("&amp;")
      '<' => builder.write_string("&lt;")
      '>' => builder.write_string("&gt;")
      _ => builder.write_char(char)
    }
  }
  builder.to_string()
}

///|
/// Byte ranges of explicit `<w:br w:type="page"/>` elements inside a node.
/// `w:lastRenderedPageBreak` is a differently named element and is never
/// returned here.
fn explicit_page_break_spans(
  data : BytesView,
  start : Int32,
  end : Int32,
) -> Array[(Int32, Int32)] {
  let spans : Array[(Int32, Int32)] = []
  let mut cursor = start
  while cursor < end {
    let open = match find_open_tag(data, "w:br", cursor, end) {
      Some(value) => value
      None => break
    }
    let is_page = match
      find_bytes(data, "w:type=\"page\"", open.start, open.end) {
      Some(_) => true
      None =>
        match find_bytes(data, "w:type='page'", open.start, open.end) {
          Some(_) => true
          None => false
        }
    }
    if is_page {
      spans.push((open.start, open.end))
    }
    cursor = open.end
  }
  spans
}

///|
fn page_break_count_in_span(
  data : BytesView,
  start : Int32,
  end : Int32,
) -> Int32 {
  explicit_page_break_spans(data, start, end).length()
}

///|
fn text_node_spans(
  data : BytesView,
  start : Int32,
  end : Int32,
) -> Array[XmlTagSpan] {
  let spans : Array[XmlTagSpan] = []
  let mut cursor = start
  while cursor < end {
    let open = match find_open_tag(data, "w:t", cursor, end) {
      Some(value) => value
      None => break
    }
    spans.push(open)
    cursor = open.end
  }
  spans
}

///|
fn replace_text_node(
  plan : @splice.SplicePlan,
  part : String,
  data : BytesView,
  tag : XmlTagSpan,
  text : String,
) -> Unit raise MoDocxError {
  if tag.self_closing {
    let replacement = "<w:t xml:space=\"preserve\">" +
      xml_text_escape(text) +
      "</w:t>"
    add_xml_edit(plan, part, tag.start, tag.end, replacement)
  } else {
    let close = match find_close_tag(data, "w:t", tag.end, data.length()) {
      Some(value) => value
      None => raise EditFailed("w:t is missing its closing tag")
    }
    add_xml_edit(plan, part, tag.end, close, xml_text_escape(text))
  }
}

///|
fn insert_page_break_before_paragraph_close(
  part : String,
  paragraph : @docx.NodeSpan,
) -> @splice.SplicePlan raise MoDocxError {
  let close = match paragraph.close_tag_start() {
    Some(value) => value
    None =>
      raise Unsupported("self-closing paragraphs cannot receive a page break")
  }
  let plan = @splice.SplicePlan::new()
  add_xml_edit(plan, part, close, close, "<w:r><w:br w:type=\"page\"/></w:r>")
  plan
}

///|
fn remove_nth_page_break(
  data : BytesView,
  part : String,
  paragraph : @docx.NodeSpan,
  ordinal : Int32,
) -> @splice.SplicePlan raise MoDocxError {
  if ordinal < 0 {
    raise EditFailed("page break ordinal cannot be negative")
  }
  let end = paragraph.byte_end()
  let spans = explicit_page_break_spans(data, paragraph.byte_start(), end)
  let (start, tag_end) = match spans.get(ordinal.to_int()) {
    Some(value) => value
    None =>
      raise EditFailed(
        "paragraph has no explicit page break at ordinal \{ordinal}",
      )
  }
  let plan = @splice.SplicePlan::new()
  add_xml_edit(plan, part, start, tag_end, "")
  plan
}

///|
fn first_tag_start(
  data : BytesView,
  names : Array[String],
  start : Int32,
  end : Int32,
) -> Int32? {
  let mut best : Int32? = None
  for name in names {
    match find_open_tag(data, name, start, end) {
      Some(tag) =>
        match best {
          Some(current) => if tag.start < current { best = Some(tag.start) }
          None => best = Some(tag.start)
        }
      None => ()
    }
  }
  best
}

///|
fn patch_page_size(
  plan : @splice.SplicePlan,
  part : String,
  data : BytesView,
  sect_content_start : Int32,
  sect_close : Int32,
  width_twips : String,
  height_twips : String,
  orient : String?,
) -> Unit raise MoDocxError {
  match find_open_tag(data, "w:pgSz", sect_content_start, sect_close) {
    Some(tag) => {
      patch_attribute_value(plan, part, data, tag, "w:w", width_twips, "")
      patch_attribute_value(plan, part, data, tag, "w:h", height_twips, "")
      match orient {
        Some(value) =>
          patch_attribute_value(plan, part, data, tag, "w:orient", value, "")
        None =>
          if find_bytes(data, "w:orient=\"", tag.start, tag.end) is Some(_) {
            patch_attribute_value(
              plan, part, data, tag, "w:orient", "portrait", "",
            )
          }
      }
    }
    None => {
      let insertion = match
        first_tag_start(
          data,
          [
            "w:pgMar", "w:paperSrc", "w:pgBorders", "w:lnNumType", "w:pgNumType",
            "w:cols", "w:formProt", "w:vAlign", "w:noEndnote", "w:titlePg", "w:textDirection",
            "w:bidi", "w:rtlGutter", "w:docGrid", "w:printerSettings", "w:sectPrChange",
          ],
          sect_content_start,
          sect_close,
        ) {
        Some(value) => value
        None => sect_close
      }
      add_xml_edit(
        plan,
        part,
        insertion,
        insertion,
        "<w:pgSz w:w=\"" +
        width_twips +
        "\" w:h=\"" +
        height_twips +
        "\"" +
        (match orient {
          Some(value) => " w:orient=\"" + value + "\""
          None => ""
        }) +
        "/>",
      )
    }
  }
}

///|
fn patch_page_margins(
  plan : @splice.SplicePlan,
  part : String,
  data : BytesView,
  sect_content_start : Int32,
  sect_close : Int32,
  top : String,
  right : String,
  bottom : String,
  left : String,
  header : String,
  footer : String,
) -> Unit raise MoDocxError {
  match find_open_tag(data, "w:pgMar", sect_content_start, sect_close) {
    Some(tag) => {
      patch_attribute_value(plan, part, data, tag, "w:top", top, "")
      patch_attribute_value(plan, part, data, tag, "w:right", right, "")
      patch_attribute_value(plan, part, data, tag, "w:bottom", bottom, "")
      patch_attribute_value(plan, part, data, tag, "w:left", left, "")
      patch_attribute_value(plan, part, data, tag, "w:header", header, "")
      patch_attribute_value(plan, part, data, tag, "w:footer", footer, "")
    }
    None => {
      let insertion = match
        first_tag_start(
          data,
          [
            "w:paperSrc", "w:pgBorders", "w:lnNumType", "w:pgNumType", "w:cols",
            "w:formProt", "w:vAlign", "w:noEndnote", "w:titlePg", "w:textDirection",
            "w:bidi", "w:rtlGutter", "w:docGrid", "w:printerSettings", "w:sectPrChange",
          ],
          sect_content_start,
          sect_close,
        ) {
        Some(value) => value
        None => sect_close
      }
      add_xml_edit(
        plan,
        part,
        insertion,
        insertion,
        "<w:pgMar w:top=\"" +
        top +
        "\" w:right=\"" +
        right +
        "\" w:bottom=\"" +
        bottom +
        "\" w:left=\"" +
        left +
        "\" w:header=\"" +
        header +
        "\" w:footer=\"" +
        footer +
        "\"/>",
      )
    }
  }
}

///|
fn pt_to_twips(value : Double, label : String) -> String raise MoDocxError {
  if !value.is_finite() {
    raise Unsupported(label + " 不是有限数值")
  }
  let twips = (value * 20.0).round()
  if twips < 0.0 {
    raise Unsupported(label + " 不能为负数")
  }
  if twips > 1_000_000.0 {
    raise Unsupported(label + " 超出 DOCX twip 安全范围")
  }
  twips.to_int().to_string()
}

///|
fn patch_page_setup_bytes(
  data : BytesView,
  part : String,
  width_pt : Double,
  height_pt : Double,
  landscape : Bool,
  margin_top_pt : Double,
  margin_right_pt : Double,
  margin_bottom_pt : Double,
  margin_left_pt : Double,
  header_pt : Double,
  footer_pt : Double,
) -> @splice.SplicePlan raise MoDocxError {
  let (sect, close) = match find_final_body_section(data) {
    Some(value) => value
    None => raise Unsupported("文档没有可更新的正文 w:sectPr")
  }
  let content_start = match sect.self_closing {
    true =>
      raise Unsupported(
        "正文 w:sectPr 是自闭合元素，无法写入页面设置",
      )
    false => sect.end
  }
  let width_twips = pt_to_twips(width_pt, "页宽")
  let height_twips = pt_to_twips(height_pt, "页高")
  let top = pt_to_twips(margin_top_pt, "上边距")
  let right = pt_to_twips(margin_right_pt, "右边距")
  let bottom = pt_to_twips(margin_bottom_pt, "下边距")
  let left = pt_to_twips(margin_left_pt, "左边距")
  let header = pt_to_twips(header_pt, "页眉距离")
  let footer = pt_to_twips(footer_pt, "页脚距离")
  let plan = @splice.SplicePlan::new()
  patch_page_size(
    plan,
    part,
    data,
    content_start,
    close,
    width_twips,
    height_twips,
    match landscape {
      true => Some("landscape")
      false => None
    },
  )
  patch_page_margins(
    plan, part, data, content_start, close, top, right, bottom, left, header, footer,
  )
  plan
}

///|
fn add_xml_edit(
  plan : @splice.SplicePlan,
  part : String,
  start : Int32,
  end : Int32,
  replacement : String,
) -> Unit raise MoDocxError {
  let edit = @splice.span_edit(start~, end~, @utf8.encode(replacement)) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  plan.edit_part(part, edit) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
}

///|
fn patch_attribute_value(
  plan : @splice.SplicePlan,
  part : String,
  data : BytesView,
  tag : XmlTagSpan,
  attribute : String,
  value : String,
  property_suffix : String,
) -> Unit raise MoDocxError {
  let needle = attribute + "=\""
  match find_bytes(data, needle, tag.start, tag.end) {
    Some(value_start) => {
      let content_start = value_start + needle.length()
      let close = match find_bytes(data, "\"", content_start, tag.end) {
        Some(value) => value
        None => raise EditFailed("XML attribute is missing its closing quote")
      }
      add_xml_edit(plan, part, content_start, close, value)
    }
    None => {
      // Preserve every existing byte/attribute; add only the missing value.
      let insert_at = if tag.self_closing { tag.end - 2 } else { tag.end - 1 }
      add_xml_edit(
        plan,
        part,
        insert_at,
        insert_at,
        " " + attribute + "=\"" + value + "\"" + property_suffix,
      )
    }
  }
}

///|
fn open_self_closing_container(
  plan : @splice.SplicePlan,
  part : String,
  tag_name : String,
  tag : XmlTagSpan,
  children : String,
) -> Unit raise MoDocxError {
  let slash = tag.end - 2
  add_xml_edit(plan, part, slash, slash + 1, "")
  add_xml_edit(plan, part, tag.end, tag.end, children + "</" + tag_name + ">")
}

///|
fn patch_paragraph_alignment_bytes(
  data : BytesView,
  part : String,
  span : @docx.NodeSpan,
  align : String,
) -> @splice.SplicePlan raise MoDocxError {
  let content_start = match span.content_start() {
    Some(value) => value
    None =>
      raise Unsupported(
        "self-closing paragraphs without editable runs are not alignment targets",
      )
  }
  let plan = @splice.SplicePlan::new()
  let jc = "<w:jc w:val=\"" + align + "\"/>"
  match find_open_tag(data, "w:pPr", span.byte_start(), content_start) {
    Some(p_pr) =>
      if p_pr.self_closing {
        open_self_closing_container(plan, part, "w:pPr", p_pr, jc)
      } else {
        let close = match
          find_close_tag(data, "w:pPr", p_pr.end, content_start) {
          Some(value) => value
          None => raise EditFailed("paragraph has an unterminated w:pPr")
        }
        match find_open_tag(data, "w:jc", p_pr.end, close) {
          Some(existing) =>
            patch_attribute_value(
              plan, part, data, existing, "w:val", align, "",
            )
          None => add_xml_edit(plan, part, close, close, jc)
        }
      }
    None =>
      add_xml_edit(
        plan,
        part,
        content_start,
        content_start,
        "<w:pPr>" + jc + "</w:pPr>",
      )
  }
  plan
}

///|
fn patch_run_font_size_bytes(
  data : BytesView,
  part : String,
  span : @docx.NodeSpan,
  size_pt : Double,
) -> @splice.SplicePlan raise MoDocxError {
  let content_start = match span.content_start() {
    Some(value) => value
    None =>
      raise Unsupported(
        "self-closing runs without text are not font-size targets",
      )
  }
  let half_points = (size_pt * 2.0).round().to_int()
  let size_tag = "<w:sz w:val=\"" + half_points.to_string() + "\"/>"
  let size_cs_tag = "<w:szCs w:val=\"" + half_points.to_string() + "\"/>"
  let plan = @splice.SplicePlan::new()
  match find_open_tag(data, "w:rPr", span.byte_start(), content_start) {
    Some(r_pr) =>
      if r_pr.self_closing {
        open_self_closing_container(
          plan,
          part,
          "w:rPr",
          r_pr,
          size_tag + size_cs_tag,
        )
      } else {
        let close = match
          find_close_tag(data, "w:rPr", r_pr.end, content_start) {
          Some(value) => value
          None => raise EditFailed("run has an unterminated w:rPr")
        }
        let missing : Array[String] = []
        match find_open_tag(data, "w:sz", r_pr.end, close) {
          Some(tag) =>
            patch_attribute_value(
              plan,
              part,
              data,
              tag,
              "w:val",
              half_points.to_string(),
              "",
            )
          None => missing.push(size_tag)
        }
        match find_open_tag(data, "w:szCs", r_pr.end, close) {
          Some(tag) =>
            patch_attribute_value(
              plan,
              part,
              data,
              tag,
              "w:val",
              half_points.to_string(),
              "",
            )
          None => missing.push(size_cs_tag)
        }
        if missing.length() > 0 {
          let builder = StringBuilder()
          for fragment in missing {
            builder.write_string(fragment)
          }
          add_xml_edit(plan, part, close, close, builder.to_string())
        }
      }
    None =>
      add_xml_edit(
        plan,
        part,
        content_start,
        content_start,
        "<w:rPr>" + size_tag + size_cs_tag + "</w:rPr>",
      )
  }
  plan
}

///|
fn main_story_bytes(
  annotated : @docx.DocxAnnotatedResult,
  source_bytes : FixedArray[Byte],
) -> (String, BytesView) raise MoDocxError {
  let archive = @zip.read_all(bytes_view(source_bytes)) catch {
    error => raise EditFailed("DOCX zip read failed: " + error.to_string())
  }
  let part = annotated.main_story_part()
  let data = match archive.get(part) {
    Some(value) => value
    None => raise EditFailed("main story part '\{part}' is missing")
  }
  (part, data)
}

///|
fn archive_part_bytes(
  source_bytes : FixedArray[Byte],
  part : String,
) -> BytesView? {
  let archive = @zip.read_all(bytes_view(source_bytes)) catch {
    _ => return None
  }
  archive.get(part)
}

///|
fn fresh_para_id_budget() -> @xml.XmlReadBudget {
  @xml.xml_read_budget(
    max_source_units=16 * 1024 * 1024,
    max_tokens=4 * 1024 * 1024,
    max_materialized_chars=16 * 1024 * 1024,
    max_token_chars=4 * 1024 * 1024,
  )
}

///|
/// Use docx2html's package-global paraId sweep (quote/entity/prefix
/// normalized) instead of a lexical scan of the main story only, so an
/// inserted paragraph cannot accidentally reuse an identity from another
/// XML part.
fn archive_para_id_values(
  bytes : FixedArray[Byte],
) -> Array[String] raise MoDocxError {
  let archive = @zip.read_all(bytes_view(bytes)) catch {
    error => raise EditFailed("DOCX zip read failed: " + error.to_string())
  }
  @docx.sweep_archive_para_id_values(archive, fresh_budget=fn() {
    fresh_para_id_budget()
  }) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
}

///|
fn apply_main_part_patch(
  source_bytes : FixedArray[Byte],
  part : String,
  data : BytesView,
  plan : @splice.SplicePlan,
) -> FixedArray[Byte] raise MoDocxError {
  plan.pin_part(part, data) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  spliced.to_fixedarray()
}
