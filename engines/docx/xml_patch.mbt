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
