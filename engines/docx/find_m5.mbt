///|
/// Document-level M5 search, replacement, and text statistics. All offsets are
/// Unicode scalar indexes derived from the MoOffice paragraph DTO, so CJK and
/// emoji never split a UTF-8 code unit.

///|
fn chars_to_string(chars : ArrayView[Char]) -> String {
  String::from_array(chars.to_owned())
}

///|
fn is_cjk_han(code : Int32) -> Bool {
  (code >= 0x3400 && code <= 0x4DBF) ||
  (code >= 0x4E00 && code <= 0x9FFF) ||
  (code >= 0xF900 && code <= 0xFAFF) ||
  (code >= 0x20000 && code <= 0x2EBEF)
}

///|
fn is_ascii_word_char(ch : Char) -> Bool {
  ch.is_ascii_alphabetic() || ch.is_ascii_digit() || ch == '_'
}

///|
fn chars_equal_for_search(left : Char, right : Char, match_case : Bool) -> Bool {
  if match_case {
    left == right
  } else {
    left.to_ascii_lowercase() == right.to_ascii_lowercase()
  }
}

///|
fn whole_word_boundaries_apply(query : Array[Char]) -> Bool {
  if query.length() == 0 {
    return false
  }
  for ch in query {
    if !is_ascii_word_char(ch) {
      return false
    }
  }
  true
}

///|
fn matches_at(
  source : Array[Char],
  query : Array[Char],
  start : Int32,
  match_case : Bool,
  ascii_boundaries : Bool,
) -> Bool {
  if start < 0 || start + query.length() > source.length() {
    return false
  }
  if ascii_boundaries {
    if start > 0 && is_ascii_word_char(source[start - 1]) {
      return false
    }
    let after = start + query.length()
    if after < source.length() && is_ascii_word_char(source[after]) {
      return false
    }
  }
  let mut cursor = 0
  while cursor < query.length() {
    if !chars_equal_for_search(
        source[start + cursor],
        query[cursor],
        match_case,
      ) {
      return false
    }
    cursor = cursor + 1
  }
  true
}

///|
fn find_char_offsets(
  source : Array[Char],
  query : Array[Char],
  match_case : Bool,
  whole_word : Bool,
) -> Array[Int32] {
  let offsets : Array[Int32] = []
  if query.length() == 0 || source.length() < query.length() {
    return offsets
  }
  let ascii_boundaries = whole_word && whole_word_boundaries_apply(query)
  let last = source.length() - query.length()
  let mut cursor = 0
  while cursor <= last {
    if matches_at(source, query, cursor, match_case, ascii_boundaries) {
      offsets.push(cursor)
      cursor = cursor + query.length()
    } else {
      cursor = cursor + 1
    }
  }
  offsets
}

///|
fn run_indexes_for_range(
  paragraph : MoDocParagraph,
  start_char : Int32,
  length_chars : Int32,
) -> (Int32, Int32)? {
  let mut offset = 0
  let mut first : Int32? = None
  let mut last : Int32? = None
  let end_char = start_char + length_chars
  for run in paragraph.runs {
    let run_length = run.text.to_array().length()
    let run_end = offset + run_length
    let overlaps = start_char < run_end && end_char > offset
    if overlaps {
      if first is None {
        first = Some(run.index)
      }
      last = Some(run.index)
    }
    offset = run_end
  }
  match (first, last) {
    (Some(first), Some(last)) => Some((first, last))
    _ => None
  }
}

///|
/// The paragraph DTO only knows its first page. A run can be laid out later
/// when the paragraph spans a page boundary, so map the hit's first run before
/// falling back to the paragraph page.
fn hit_page_for_run(
  doc : MoDoc,
  paragraph_index : Int32,
  run_index : Int32?,
) -> Int32? {
  match run_index {
    Some(target_run) => {
      let mut page_index = 0
      while page_index < doc.pages_data.length() {
        for item in doc.pages_data[page_index].items {
          match item {
            MoDocPageItem::Text(text) =>
              if text.paragraph_index == Some(paragraph_index) &&
                text.run_index == Some(target_run) {
                return Some(page_index)
              }
            _ => ()
          }
        }
        page_index = page_index + 1
      }
      doc.page_for_paragraph(paragraph_index)
    }
    None => doc.page_for_paragraph(paragraph_index)
  }
}

///|
fn find_hit_diagnostic(
  doc : MoDoc,
  paragraph : MoDocParagraph,
  replaceable : Bool,
) -> String? {
  if replaceable {
    return None
  }
  match doc.cell_for_paragraph(paragraph.index) {
    Some(cell) if !cell.editable =>
      match cell.unsupported_reason {
        Some(reason) => Some("表格单元格不可替换：" + reason)
        None => Some("表格单元格不可替换")
      }
    _ =>
      match paragraph.unsupported_reason {
        Some(reason) => Some("段落不可替换：" + reason)
        None => Some("命中存在，但目标 run 无法安全写回")
      }
  }
}

///|
fn find_hits(
  doc : MoDoc,
  options : MoWriteFindOptions,
) -> Array[MoWriteFindHit] {
  let hits : Array[MoWriteFindHit] = []
  let query = options.query.to_array()
  if query.length() == 0 {
    return hits
  }
  for paragraph in doc.paragraphs_data {
    let cell = doc.cell_for_paragraph(paragraph.index)
    if !options.include_tables && cell is Some(_) {
      continue
    }
    if options.scope == Selection &&
      options.scope_paragraph != Some(paragraph.index) {
      continue
    }
    let source = paragraph.plain_text.to_array()
    let offsets = find_char_offsets(
      source,
      query,
      options.match_case,
      options.whole_word,
    )
    for offset in offsets {
      let start_char = offset.to_int()
      let length_chars = query.length()
      let matched = chars_to_string(
        source[start_char:start_char + length_chars],
      )
      let run_range = run_indexes_for_range(paragraph, start_char, length_chars)
      let replaceable = paragraph.editable &&
        (match cell {
          Some(value) => value.editable
          None => true
        }) &&
        run_range is Some(_)
      let (run_start, run_end) = match run_range {
        Some(value) => value
        None => (-1, -1)
      }
      let diagnostic = find_hit_diagnostic(doc, paragraph, replaceable)
      let special = !paragraph.editable
      let index = hits.length()
      hits.push({
        index,
        paragraph_index: paragraph.index,
        paragraph_address: paragraph.address,
        run_start,
        run_end,
        start_char,
        length_chars,
        text: matched,
        page_index: hit_page_for_run(
          doc,
          paragraph.index,
          if run_start >= 0 {
            Some(run_start)
          } else {
            None
          },
        ),
        table_index: match cell {
          Some(value) => Some(value.table_index)
          None => None
        },
        table_address: match cell {
          Some(value) => Some("tbl[\{(value.table_index + 1)}]")
          None => None
        },
        cell_address: match cell {
          Some(value) => Some(value.address)
          None => None
        },
        row: match cell {
          Some(value) => Some(value.row)
          None => None
        },
        column: match cell {
          Some(value) => Some(value.column)
          None => None
        },
        replaceable,
        special,
        diagnostic,
      })
    }
  }
  hits
}

///|
pub fn MoDoc::find_text(
  self : MoDoc,
  options : MoWriteFindOptions,
) -> MoWriteFindSummary {
  let hits = find_hits(self, options)
  let unmatched_reason = if options.query == "" {
    Some("请输入查找内容")
  } else if hits.length() == 0 {
    if options.scope == Selection && options.scope_paragraph is None {
      Some("选区范围需要先选择段落或表格单元格")
    } else {
      Some("未找到匹配内容")
    }
  } else {
    None
  }
  {
    hits,
    hit_count: hits.length(),
    current_index: if hits.length() == 0 {
      -1
    } else {
      0
    },
    replacement_count: 0,
    unmatched_reason,
  }
}

///|
fn validate_replace_range(
  paragraph : MoDocParagraph,
  start_char : Int32,
  length_chars : Int32,
) -> Unit raise MoDocxError {
  let total = paragraph.plain_text.to_array().length()
  if start_char < 0 || length_chars < 0 || start_char + length_chars > total {
    raise EditFailed(
      "replacement range is outside paragraph " + paragraph.address,
    )
  }
}

///|
/// Replace one Unicode-scalar range. A range spanning several runs keeps the
/// first run's formatting for the inserted text and preserves the remaining run
/// containers (subsequent covered text is cleared rather than deleting runs).
pub fn MoDoc::replace_text_range(
  self : MoDoc,
  paragraph_index : Int32,
  start_char : Int32,
  length_chars : Int32,
  replacement : String,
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
  match self.cell_for_paragraph(paragraph_index) {
    Some(cell) if !cell.editable => {
      let reason = match cell.unsupported_reason {
        Some(message) => message
        None => "cell is not editable"
      }
      raise Unsupported(cell.address + "： " + reason)
    }
    _ => ()
  }
  let start = start_char.to_int()
  let length = length_chars.to_int()
  validate_replace_range(paragraph, start, length)
  let original = paragraph.plain_text.to_array()
  let old_text = chars_to_string(original[start:start + length])
  if old_text == replacement {
    return self
  }
  let run_range = match run_indexes_for_range(paragraph, start, length) {
    None =>
      raise Unsupported(
        paragraph.address + "： 命中无法映射到可写回的直接 run",
      )
    Some(value) => value
  }
  let (first_run, last_run) = run_range
  let mut offset = 0
  let replacements : Array[(Int32, String)] = []
  for run in paragraph.runs {
    let run_chars = run.text.to_array()
    let run_length = run_chars.length()
    let run_end = offset + run_length
    let overlaps = start < run_end && start + length > offset
    if overlaps {
      let local_start = (start - offset).clamp(min=0, max=run_length)
      let local_end = (start + length - offset).clamp(min=0, max=run_length)
      let prefix = chars_to_string(run_chars[0:local_start])
      let suffix = chars_to_string(run_chars[local_end:run_length])
      let text = if run.index == first_run && run.index == last_run {
        prefix + replacement + suffix
      } else if run.index == first_run {
        prefix + replacement
      } else if run.index == last_run {
        suffix
      } else {
        ""
      }
      replacements.push((run.index, text))
    }
    offset = run_end
  }
  let mut updated = self
  let mut cursor = replacements.length() - 1
  while cursor >= 0 {
    let (run_index, text) = replacements[cursor]
    updated = updated.replace_run_text(paragraph_index, run_index, text)
    cursor = cursor - 1
  }
  updated
}

///|
pub fn MoDoc::replace_find_hit(
  self : MoDoc,
  hit : MoWriteFindHit,
  replacement : String,
) -> MoDoc raise MoDocxError {
  let paragraph = match self.paragraph_at(hit.paragraph_index) {
    None =>
      raise EditFailed("hit paragraph \{hit.paragraph_index} is out of range")
    Some(value) => value
  }
  if hit.start_char < 0 ||
    hit.length_chars < 0 ||
    hit.start_char + hit.length_chars > paragraph.plain_text.to_array().length() {
    raise EditFailed("hit range no longer matches the current paragraph")
  }
  let start = hit.start_char.to_int()
  let length = hit.length_chars.to_int()
  let current = paragraph.plain_text.to_array()
  if chars_to_string(current[start:start + length]) != hit.text {
    raise EditFailed("hit text changed; refresh the search before replacing")
  }
  self.replace_text_range(
    hit.paragraph_index,
    hit.start_char,
    hit.length_chars,
    replacement,
  )
}

///|
/// Replace a precomputed hit list atomically from this document's perspective:
/// the caller only receives the final document after every splice succeeds.
pub fn MoDoc::replace_find_hits(
  self : MoDoc,
  hits : Array[MoWriteFindHit],
  replacement : String,
) -> (MoDoc, Int32) raise MoDocxError {
  let ordered = hits.copy()
  let mut cursor = 1
  while cursor < ordered.length() {
    let current = ordered[cursor]
    let mut position = cursor - 1
    while position >= 0 && hit_before(current, ordered[position]) {
      ordered[position + 1] = ordered[position]
      position = position - 1
    }
    ordered[position + 1] = current
    cursor = cursor + 1
  }
  let mut updated = self
  let mut replace_cursor = ordered.length() - 1
  let mut count = 0
  while replace_cursor >= 0 {
    let hit = ordered[replace_cursor]
    if hit.text != replacement {
      updated = updated.replace_find_hit(hit, replacement)
      count = count + 1
    }
    replace_cursor = replace_cursor - 1
  }
  (updated, count)
}

///|
fn hit_before(left : MoWriteFindHit, right : MoWriteFindHit) -> Bool {
  if left.paragraph_index != right.paragraph_index {
    left.paragraph_index < right.paragraph_index
  } else {
    left.start_char < right.start_char
  }
}

///|
fn count_stats(text : String) -> (Int32, Int32, Int32) {
  let chars = text.to_array()
  let mut cjk = 0
  let mut words = 0
  let mut in_ascii_word = false
  for ch in chars {
    let code = ch.to_int()
    if is_cjk_han(code) {
      cjk = cjk + 1
      words = words + 1
      in_ascii_word = false
    } else if is_ascii_word_char(ch) {
      if !in_ascii_word {
        words = words + 1
      }
      in_ascii_word = true
    } else {
      in_ascii_word = false
    }
  }
  (chars.length(), cjk, words)
}

///|
pub fn MoWriteTextStats::compute(
  paragraphs : Array[MoDocParagraph],
  tables : Int32,
  pages : Int32,
) -> MoWriteTextStats {
  let mut characters = 0
  let mut cjk = 0
  let mut words = 0
  for paragraph in paragraphs {
    let (chars, paragraph_cjk, paragraph_words) = count_stats(
      paragraph.plain_text,
    )
    characters = characters + chars
    cjk = cjk + paragraph_cjk
    words = words + paragraph_words
  }
  {
    characters,
    cjk_characters: cjk,
    unicode_scalars: characters,
    words,
    paragraphs: paragraphs.length(),
    tables,
    pages,
  }
}
