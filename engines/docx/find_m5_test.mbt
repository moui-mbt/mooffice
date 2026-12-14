///|
fn find_m5_doc() -> @mooffice_docx.MoDoc {
  @mooffice_docx.MoDoc::demo_m5() catch {
    error => abort("M5 demo load failed: " + error.to_string())
  }
}

///|
test "M5 search orders body and table hits with cross-page pages" {
  let doc = find_m5_doc()
  let summary = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("MoOffice"),
  )
  if summary.hit_count < 8 {
    abort("M5 fixture should repeat MoOffice across body and table")
  }
  if summary.current_index != 0 {
    abort("search summary should start at the first hit")
  }
  let mut previous_paragraph = -1
  let mut previous_char = -1
  let mut previous_page = -1
  let mut saw_body = false
  let mut saw_table = false
  for hit in summary.hits {
    if hit.index != summary.hits[hit.index].index {
      abort("hit index must be stable")
    }
    if hit.paragraph_index < previous_paragraph ||
      (
        hit.paragraph_index == previous_paragraph &&
        hit.start_char <= previous_char
      ) {
      abort("hits must follow paragraph and character order")
    }
    previous_paragraph = hit.paragraph_index
    previous_char = hit.start_char
    match hit.page_index {
      Some(page) =>
        if page < previous_page {
          abort("mapped hit pages must not move backwards")
        } else {
          previous_page = page
        }
      None => ()
    }
    match hit.table_index {
      Some(_) => saw_table = true
      None => saw_body = true
    }
  }
  if !saw_body || !saw_table {
    abort("M5 search must cover body paragraphs and table cells")
  }
  let table_hits = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("项目 A"),
  )
  if table_hits.hit_count != 1 {
    abort("table-only query should have exactly one hit")
  }
  let table_hit = table_hits.hits[0]
  if table_hit.table_index != Some(0) ||
    table_hit.cell_address != Some("tbl[1]/tr[2]/tc[1]") ||
    table_hit.paragraph_address != "tbl[1]/tr[2]/tc[1]/p[1]" ||
    table_hit.row != Some(1) ||
    table_hit.column != Some(0) {
    abort("table hit must carry a stable cell address and row/column")
  }
}

///|
test "M5 search case whole-word CJK and emoji boundaries" {
  let doc = find_m5_doc()
  let insensitive = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("mooffice"),
  )
  let sensitive = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("mooffice", match_case=true),
  )
  if insensitive.hit_count <= sensitive.hit_count {
    abort("case-insensitive search must include MoOffice and mooffice")
  }
  if sensitive.hit_count != 2 {
    abort("case-sensitive mooffice should hit the two lowercase occurrences")
  }
  let substring_cat = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("cat"),
  )
  let whole_cat = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("cat", whole_word=true),
  )
  if substring_cat.hit_count != 4 || whole_cat.hit_count != 2 {
    abort("ASCII whole-word search must exclude catalog but keep cat")
  }
  let cjk_substring = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("跨页检索"),
  )
  let cjk_whole = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("跨页检索", whole_word=true),
  )
  if cjk_substring.hit_count != cjk_whole.hit_count ||
    cjk_substring.hit_count < 4 {
    abort("CJK whole-word falls back to documented substring matching")
  }
  let emoji = doc.find_text(@mooffice_docx.MoWriteFindOptions::new("📄"))
  if emoji.hit_count != 1 || emoji.hits[0].length_chars != 1 {
    abort("emoji must be one Unicode scalar hit")
  }
  let paragraph = match doc.paragraph_at(emoji.hits[0].paragraph_index) {
    Some(value) => value
    None => abort("emoji hit paragraph missing")
  }
  let chars = paragraph.plain_text.to_array()
  let start = emoji.hits[0].start_char.to_int()
  if start + emoji.hits[0].length_chars.to_int() > chars.length() ||
    chars[start].to_int() != "📄".to_array()[0].to_int() {
    abort("emoji hit offsets must be Unicode scalar indexes")
  }
}

///|
test "M5 scoped table exclusion and no-match diagnostics" {
  let doc = find_m5_doc()
  let no_tables = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("项目 A", include_tables=false),
  )
  if no_tables.hit_count != 0 ||
    no_tables.unmatched_reason != Some("未找到匹配内容") {
    abort("include_tables=false must exclude table cells with a reason")
  }
  let selected = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new(
      "MoOffice",
      scope=@mooffice_docx.Selection,
      scope_paragraph=Some(0),
    ),
  )
  if selected.hit_count != 1 || selected.hits[0].paragraph_index != 0 {
    abort("selection scope must only return the selected paragraph")
  }
  let missing_scope = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new(
      "MoOffice",
      scope=@mooffice_docx.Selection,
    ),
  )
  if missing_scope.unmatched_reason !=
    Some("选区范围需要先选择段落或表格单元格") {
    abort("missing selection scope must be diagnosed")
  }
  let empty = doc.find_text(@mooffice_docx.MoWriteFindOptions::new(""))
  if empty.hit_count != 0 ||
    empty.unmatched_reason != Some("请输入查找内容") {
    abort("empty query must be diagnosed")
  }
}

///|
test "M5 replace current keeps run format and save reopen" {
  let doc = find_m5_doc()
  let hits = doc.find_text(
      @mooffice_docx.MoWriteFindOptions::new("MoOffice · 大小写"),
    ).hits
  let hit = hits[0]
  let before = match doc.paragraph_at(hit.paragraph_index) {
    Some(value) => value
    None => abort("hit paragraph missing")
  }
  if before.runs.length() < 3 {
    abort("M5 mixed-run paragraph must have at least three runs")
  }
  let first_bold = before.runs[0].format.bold
  let second_italic = before.runs[1].format.italic
  let replaced = doc.replace_find_hit(hit, "MoOffice · 大小写 已替换")
  let paragraph = match replaced.paragraph_at(hit.paragraph_index) {
    Some(value) => value
    None => abort("replaced paragraph missing")
  }
  if !paragraph.plain_text.contains("已替换") {
    abort("replacement text missing")
  }
  if paragraph.runs[0].format.bold != first_bold ||
    paragraph.runs[1].format.italic != second_italic {
    abort("multi-run replacement must keep retained run styles")
  }
  let bytes = replaced.save() catch {
    error => abort("replacement save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(bytes) catch {
    error => abort("replacement reopen failed: " + error.to_string())
  }
  let reopened_paragraph = match reopened.paragraph_at(hit.paragraph_index) {
    Some(value) => value
    None => abort("reopened paragraph missing")
  }
  if !reopened_paragraph.plain_text.contains("已替换") ||
    reopened_paragraph.runs[0].format.bold != first_bold ||
    reopened_paragraph.runs[1].format.italic != second_italic {
    abort("save/reopen must keep replacement text and retained run styles")
  }
}

///|
test "M5 replace all is caller-atomic saveable and searchable" {
  let doc = find_m5_doc()
  let summary = doc.find_text(
    @mooffice_docx.MoWriteFindOptions::new("MoOffice"),
  )
  let (replaced, count) = doc.replace_find_hits(summary.hits, "OfficeM5") catch {
    error => abort("replace all failed: " + error.to_string())
  }
  if count != summary.hit_count {
    abort("replace all count must match the hit count")
  }
  let old_hits = replaced.find_text(
    @mooffice_docx.MoWriteFindOptions::new("MoOffice"),
  )
  let new_hits = replaced.find_text(
    @mooffice_docx.MoWriteFindOptions::new("OfficeM5"),
  )
  if old_hits.hit_count != 0 || new_hits.hit_count != count {
    abort("replace all must remove old matches and expose replacement text")
  }
  let bytes = replaced.save() catch {
    error => abort("replace-all save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(bytes) catch {
    error => abort("replace-all reopen failed: " + error.to_string())
  }
  if reopened.find_text(@mooffice_docx.MoWriteFindOptions::new("OfficeM5")).hit_count !=
    count {
    abort("replace-all result must survive save/reopen")
  }
  if reopened.text_stats().tables != 1 || reopened.page_count() < 3 {
    abort("replace all must preserve table and pagination")
  }
}

///|
test "M5 stale or failed replacement leaves the original document intact" {
  let doc = find_m5_doc()
  let hit = doc.find_text(@mooffice_docx.MoWriteFindOptions::new("MoOffice")).hits[0]
  let stale = { ..hit, text: "not-the-current-hit", }
  let mut failed = false
  let _ = doc.replace_find_hit(stale, "X") catch {
    _ => {
      failed = true
      doc
    }
  }
  if !failed {
    abort("stale hit must be rejected")
  }
  let (unchanged, count) = doc.replace_find_hits([stale], "X") catch {
    _ => (doc, 0)
  }
  if count != 0 ||
    unchanged.paragraph_at(hit.paragraph_index) !=
    doc.paragraph_at(hit.paragraph_index) {
    abort("failed replace-all must not expose a partially modified document")
  }
  let emoji_hit = doc.find_text(@mooffice_docx.MoWriteFindOptions::new("📄")).hits[0]
  let emoji_replaced = doc.replace_find_hit(emoji_hit, "📄📄") catch {
    error => abort("emoji replacement failed: " + error.to_string())
  }
  let emoji_hits = emoji_replaced.find_text(
    @mooffice_docx.MoWriteFindOptions::new("📄"),
  )
  if emoji_hits.hit_count != 2 {
    abort("emoji replacement must keep whole Unicode scalars")
  }
}

///|
test "M5 text stats cover CJK body and table but exclude furniture" {
  let doc = find_m5_doc()
  let stats = doc.text_stats()
  if stats.characters <= 0 ||
    stats.unicode_scalars != stats.characters ||
    stats.cjk_characters <= 0 ||
    stats.words <= 0 {
    abort("text stats must count Unicode scalars, CJK and words")
  }
  if stats.paragraphs != doc.paragraph_count() ||
    stats.tables != doc.table_count() ||
    stats.pages != doc.page_count() {
    abort("stats paragraph/table/page counts must match the DTO")
  }
  let header = match
    doc.header_footer(@mooffice_docx.Header, @mooffice_docx.Default) {
    Some(story) => story.plain_text()
    None => abort("header missing")
  }
  if header.contains("MoOffice") &&
    stats.characters == header.to_array().length() {
    abort("header text must not be the whole body count")
  }
  let replaced = doc.replace_find_hit(
    doc.find_text(@mooffice_docx.MoWriteFindOptions::new("旧文案")).hits[0],
    "更新后的文案",
  ) catch {
    error => abort("stats replacement failed: " + error.to_string())
  }
  let after = replaced.text_stats()
  if after.characters == stats.characters ||
    after.cjk_characters <= stats.cjk_characters {
    abort("stats must update after replacement")
  }
}
