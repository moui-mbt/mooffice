///|
#cfg(target="native")
fn mowrite_m5_fixture() -> Bytes {
  @app.write_m5_fixture_bytes()
}

///|
#cfg(target="native")
fn mowrite_m5_model() -> @app.Model {
  @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m5.docx",
    initial_bytes=Some(mowrite_m5_fixture()),
  )
}

///|
#cfg(target="native")
fn mowrite_m5_save(model : @app.Model) -> (@app.Model, FixedArray[Byte]) raise {
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(model, @app.Save, save)
  let bytes = match payloads.get(0) {
    Some(bytes) => bytes
    None => fail("M5 save payload missing")
  }
  (saved, bytes)
}

///|
#cfg(target="native")
fn mowrite_m5_reopen(bytes : FixedArray[Byte]) -> @app.Model {
  @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m5.docx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
fn mowrite_m5_key(
  key : String,
  control : Bool,
  meta : Bool,
) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift: false,
    control,
    alt: false,
    meta,
  }
}

///|
#cfg(target="native")
fn mowrite_m5_open_find(query : String, replacement : String) -> @app.Model {
  let opened = @app.update(mowrite_m5_model(), @app.ToggleWriteFindPanel)
  let typed = @app.update(opened, @app.WriteFindQueryChanged(query))
  @app.update(typed, @app.WriteFindReplacementChanged(replacement))
}

///|
#cfg(target="native")
test "MoWrite M5 find panel is default-off and Ctrl or Cmd+F opens it" {
  let model = mowrite_m5_model()
  inspect(model.write_m5_find_open(), content="false")
  inspect(model.write_m5_stats_open(), content="false")
  let control = @app.update(
    model,
    @app.WriteKey(mowrite_m5_key("f", true, false)),
  )
  inspect(control.write_m5_find_open(), content="true")
  let meta = @app.update(model, @app.WriteKey(mowrite_m5_key("F", false, true)))
  inspect(meta.write_m5_find_open(), content="true")
  let closed = @app.update(control, @app.ToggleWriteFindPanel)
  inspect(closed.write_m5_find_open(), content="false")
  inspect(model.undo_length(), content="0")
}

///|
#cfg(target="native")
test "MoWrite M5 find next previous wrap table and cross-page selection" {
  let model = mowrite_m5_open_find("MoOffice", "OfficeM5")
  let count = model.write_m5_find_hit_count()
  inspect(count >= 8, content="true")
  inspect(model.undo_length(), content="0")
  let first = @app.update(model, @app.WriteFindNext)
  inspect(first.write_m5_find_current_index(), content="0")
  let hits = first.write_m5_find_hits()
  inspect(
    first.write_selected_paragraph() == Some(hits[0].paragraph_index),
    content="true",
  )
  match hits[0].page_index {
    Some(page) => inspect(first.write_page_index(), content=page.to_string())
    None => fail("first find hit should have a mapped page")
  }
  let mut seen_second_page = false
  let mut seen_third_page = false
  for hit in hits {
    match hit.page_index {
      Some(page) => {
        if page >= 1 {
          seen_second_page = true
        }
        if page >= 2 {
          seen_third_page = true
        }
      }
      _ => ()
    }
  }
  inspect(seen_second_page, content="true")
  inspect(seen_third_page, content="true")
  let mut current = first
  let mut step = 1
  while step < count {
    current = @app.update(current, @app.WriteFindNext)
    step = step + 1
  }
  inspect(
    current.write_m5_find_current_index(),
    content=(count - 1).to_string(),
  )
  let wrapped = @app.update(current, @app.WriteFindNext)
  inspect(wrapped.write_m5_find_current_index(), content="0")
  let previous = @app.update(wrapped, @app.WriteFindPrevious)
  inspect(
    previous.write_m5_find_current_index(),
    content=(count - 1).to_string(),
  )
  inspect(previous.undo_length(), content="0")

  let table = @app.update(
    @app.update(
      mowrite_m5_open_find("项目 A", "项目 M5"),
      @app.WriteFindNext,
    ),
    @app.WriteFindNext,
  )
  inspect(table.write_selected_cell_address() is Some(_), content="true")
  match table.write_selected_cell_address() {
    Some(address) => inspect(address, content="tbl[1]/tr[2]/tc[1]")
    None => fail("table hit did not select its cell")
  }
  inspect(table.write_m5_find_status().contains("表格"), content="false")
  inspect(table.write_m5_find_status().contains("tbl[1]"), content="true")
  let (_, scroll_y) = table.write_scroll_offset()
  inspect(scroll_y >= 0.0, content="true")
}

///|
#cfg(target="native")
test "MoWrite M5 find next previous start from the selected run" {
  let model = mowrite_m5_open_find("MoOffice", "")
  let forward_base = @app.update(model, @app.SelectWriteRun(1, 2))
  let forward = @app.update(forward_base, @app.WriteFindNext)
  let forward_hit = match forward.write_m5_find_current_hit() {
    Some(hit) => hit
    None => fail("selected-run find next should produce a hit")
  }
  inspect(forward_hit.paragraph_index > 1, content="true")

  let backward_base = @app.update(model, @app.SelectWriteRun(1, 1))
  let backward = @app.update(backward_base, @app.WriteFindPrevious)
  let backward_hit = match backward.write_m5_find_current_hit() {
    Some(hit) => hit
    None => fail("selected-run find previous should produce a hit")
  }
  let mut last_paragraph_hit = -1
  for hit in model.write_m5_find_hits() {
    if hit.paragraph_index == 1 {
      last_paragraph_hit = hit.start_char
    }
  }
  inspect(backward_hit.paragraph_index, content="1")
  inspect(backward_hit.start_char < last_paragraph_hit, content="true")
}

///|
#cfg(target="native")
test "MoWrite M5 find options case whole word CJK tables and no-match" {
  let insensitive = mowrite_m5_open_find("mooffice", "")
  let insensitive_count = insensitive.write_m5_find_hit_count()
  let sensitive = @app.update(insensitive, @app.WriteToggleFindMatchCase)
  inspect(sensitive.write_m5_find_match_case(), content="true")
  inspect(sensitive.write_m5_find_hit_count(), content="2")
  inspect(
    insensitive_count > sensitive.write_m5_find_hit_count(),
    content="true",
  )

  let cat = mowrite_m5_open_find("cat", "")
  inspect(cat.write_m5_find_hit_count(), content="4")
  let whole = @app.update(cat, @app.WriteToggleFindWholeWord)
  inspect(whole.write_m5_find_hit_count(), content="2")

  let cjk = mowrite_m5_open_find("跨页检索", "")
  let cjk_substring = cjk.write_m5_find_hit_count()
  let cjk_whole = @app.update(cjk, @app.WriteToggleFindWholeWord)
  inspect(
    cjk_whole.write_m5_find_hit_count(),
    content=cjk_substring.to_string(),
  )
  inspect(cjk_substring >= 4, content="true")

  let tables = mowrite_m5_open_find("项目 A", "")
  inspect(tables.write_m5_find_hit_count(), content="1")
  let body_only = @app.update(tables, @app.WriteToggleFindIncludeTables)
  inspect(body_only.write_m5_find_include_tables(), content="false")
  inspect(body_only.write_m5_find_hit_count(), content="0")

  let scoped = @app.update(
    @app.update(
      mowrite_m5_open_find("MoOffice", ""),
      @app.SelectWriteParagraph(0),
    ),
    @app.WriteToggleFindScopeSelection,
  )
  inspect(scoped.write_m5_find_hit_count(), content="1")

  let missing = mowrite_m5_open_find("M5 不存在的词", "")
  let searched = @app.update(missing, @app.WriteFindNext)
  inspect(searched.write_m5_find_hit_count(), content="0")
  inspect(searched.write_m5_find_status(), content="未找到匹配内容")
  inspect(searched.write_m5_find_error() is None, content="true")
  inspect(searched.undo_length(), content="0")
}

///|
#cfg(target="native")
test "MoWrite M5 replace current preserves mixed run format and round-trips" {
  let model = @app.update(
    @app.update(
      mowrite_m5_open_find("MoOffice · 大小写", "M5 替换"),
      @app.WriteFindNext,
    ),
    @app.WriteFindNext,
  )
  let before = @app.update(mowrite_m5_model(), @app.SelectWriteParagraph(1))
  let before_paragraph = match before.write_paragraphs().get(1) {
    Some(paragraph) => paragraph
    None => fail("M5 mixed-run paragraph missing")
  }
  inspect(before_paragraph.runs.length() >= 3, content="true")
  let before_bold = before_paragraph.runs[0].format.bold
  let before_italic = before_paragraph.runs[1].format.italic
  let before_stats = before.write_m5_text_stats()
  let replaced = @app.update(model, @app.WriteReplaceCurrent)
  inspect(replaced.write_m5_replace_count(), content="1")
  inspect(replaced.undo_length(), content="1")
  inspect(replaced.write_m5_find_hit_count(), content="0")
  let after_stats = replaced.write_m5_text_stats()
  inspect(after_stats.characters != before_stats.characters, content="true")
  let paragraph = match replaced.write_selected_paragraph() {
    Some(index) =>
      match replaced.write_paragraphs().get(index) {
        Some(paragraph) => paragraph
        None => fail("replaced paragraph missing")
      }
    None => fail("replaced paragraph selection missing")
  }
  inspect(paragraph.plain_text.contains("M5 替换"), content="true")
  inspect(paragraph.plain_text.contains("mooffice"), content="true")
  inspect(paragraph.runs[0].format.bold == before_bold, content="true")
  inspect(paragraph.runs[1].format.italic == before_italic, content="true")
  let (saved, bytes) = mowrite_m5_save(replaced)
  inspect(saved.is_dirty(), content="false")
  let reopened = mowrite_m5_reopen(bytes)
  let reopened_paragraph = match reopened.write_paragraphs().get(1) {
    Some(paragraph) => paragraph
    None => fail("reopened paragraph missing")
  }
  inspect(reopened_paragraph.plain_text.contains("M5 替换"), content="true")
  inspect(reopened_paragraph.runs[0].format.bold == before_bold, content="true")
  inspect(
    reopened_paragraph.runs[1].format.italic == before_italic,
    content="true",
  )
  let found = @app.update(
    @app.update(replaced, @app.WriteFindQueryChanged("M5 替换")),
    @app.WriteFindNext,
  )
  inspect(found.write_m5_find_hit_count(), content="1")
}

///|
#cfg(target="native")
test "MoWrite M5 replacement advances using the new text length" {
  let model = @app.update(
    mowrite_m5_open_find("mooffice", "X"),
    @app.SelectWriteParagraph(1),
  )
  let current = @app.update(model, @app.WriteFindNext)
  let original_hit = match current.write_m5_find_current_hit() {
    Some(hit) => hit
    None => fail("mixed-case paragraph should contain a hit")
  }
  inspect(original_hit.paragraph_index, content="1")
  let replaced = @app.update(current, @app.WriteReplaceCurrent)
  inspect(replaced.write_m5_replace_count(), content="1")
  let next_hit = match replaced.write_m5_find_current_hit() {
    Some(hit) => hit
    None =>
      fail("a shorter replacement should keep the next same-paragraph hit")
  }
  inspect(next_hit.paragraph_index, content="1")
  inspect(
    next_hit.start_char,
    content=(original_hit.start_char + original_hit.length_chars).to_string(),
  )
}

///|
#cfg(target="native")
test "MoWrite M5 replace all is one undo step and preserves furniture" {
  let model = mowrite_m5_open_find("MoOffice", "OfficeM5")
  let count = model.write_m5_find_hit_count()
  inspect(count >= 8, content="true")
  let before_pages = model.write_page_count()
  let before_breaks = model.write_page_break_count()
  let before_table = match model.write_tables().get(0) {
    Some(table) => table
    None => fail("M5 table missing before replace")
  }
  let before_setup = model.write_page_setup()
  let before_header = match
    model.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(story) => story.plain_text()
    None => fail("M5 default header missing")
  }
  let replaced = @app.update(model, @app.WriteReplaceAll)
  inspect(replaced.write_m5_replace_count(), content=count.to_string())
  inspect(replaced.undo_length(), content="1")
  inspect(replaced.write_m5_find_hit_count(), content="0")
  inspect(replaced.write_m5_find_status().contains("已替换"), content="true")
  inspect(replaced.write_page_count(), content=before_pages.to_string())
  inspect(replaced.write_page_break_count(), content=before_breaks.to_string())
  inspect(
    replaced.write_page_setup().paper == before_setup.paper,
    content="true",
  )
  let after_table = match replaced.write_tables().get(0) {
    Some(table) => table
    None => fail("M5 table missing after replace")
  }
  inspect(after_table.rows, content=before_table.rows.to_string())
  inspect(after_table.columns, content=before_table.columns.to_string())
  inspect(
    after_table.merged_cell_count,
    content=before_table.merged_cell_count.to_string(),
  )
  let after_header = match
    replaced.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(story) => story.plain_text()
    None => fail("M5 default header missing after replace")
  }
  inspect(after_header, content=before_header)
  let found = @app.update(
    @app.update(replaced, @app.WriteFindQueryChanged("OfficeM5")),
    @app.WriteFindNext,
  )
  inspect(found.write_m5_find_hit_count(), content=count.to_string())
  let (saved, bytes) = mowrite_m5_save(found)
  inspect(saved.is_dirty(), content="false")
  let reopened = mowrite_m5_reopen(bytes)
  let reopened_found = @app.update(
    @app.update(reopened, @app.WriteFindQueryChanged("OfficeM5")),
    @app.WriteFindNext,
  )
  inspect(reopened_found.write_m5_find_hit_count(), content=count.to_string())
  let undone = @app.update(replaced, @app.Undo)
  let original_back = @app.update(
    @app.update(undone, @app.WriteFindQueryChanged("MoOffice")),
    @app.WriteFindNext,
  )
  inspect(original_back.write_m5_find_hit_count(), content=count.to_string())
  let redone = @app.update(undone, @app.Redo)
  let replacement_back = @app.update(
    @app.update(redone, @app.WriteFindQueryChanged("OfficeM5")),
    @app.WriteFindNext,
  )
  inspect(replacement_back.write_m5_find_hit_count(), content=count.to_string())
}

///|
#cfg(target="native")
test "MoWrite M5 repeated and no-op replacements do not grow history" {
  let same = @app.update(
    @app.update(
      mowrite_m5_open_find("MoOffice", "MoOffice"),
      @app.WriteToggleFindMatchCase,
    ),
    @app.WriteReplaceAll,
  )
  inspect(same.write_m5_replace_count(), content="0")
  inspect(same.undo_length(), content="0")
  inspect(same.write_m5_find_hit_count(), content="8")

  let replaced = @app.update(
    mowrite_m5_open_find("旧文案", "更新后的文案"),
    @app.WriteReplaceAll,
  )
  inspect(replaced.write_m5_replace_count(), content="1")
  inspect(replaced.undo_length(), content="1")
  let repeated = @app.update(replaced, @app.WriteReplaceAll)
  inspect(repeated.write_m5_replace_count(), content="0")
  inspect(repeated.undo_length(), content="1")
  inspect(repeated.write_m5_find_hit_count(), content="0")
}

///|
#cfg(target="native")
test "MoWrite M5 replacement rejected during pending edit leaves document intact" {
  let model = mowrite_m5_open_find("旧文案", "更新后的文案")
  let selected = @app.update(model, @app.SelectWriteParagraph(10))
  let editing = @app.update(selected, @app.StartWriteParagraphEdit)
  let before = selected.write_paragraph_text(10)
  let attempted = @app.update(editing, @app.WriteReplaceCurrent)
  inspect(attempted.write_m5_replace_count(), content="0")
  inspect(attempted.undo_length(), content="0")
  inspect(attempted.write_is_editing(), content="true")
  match (before, attempted.write_paragraph_text(10)) {
    (Some(before), Some(after)) => inspect(after, content=before)
    _ => fail("pending-edit replacement must keep the original paragraph")
  }
  match attempted.write_m5_find_error() {
    Some(message) =>
      inspect(message.contains("提交当前 run 编辑"), content="true")
    None => fail("pending-edit replacement must report a diagnostic")
  }
}

///|
#cfg(target="native")
test "MoWrite M5 replacement history stays bounded at fifty steps" {
  let mut current = mowrite_m5_open_find("旧文案", "M5 往返")
  let mut step = 0
  while step < 55 {
    let target = if step % 2 == 0 { "旧文案" } else { "M5 往返" }
    let replacement = if step % 2 == 0 { "M5 往返" } else { "旧文案" }
    current = @app.update(current, @app.WriteFindQueryChanged(target))
    current = @app.update(
      current,
      @app.WriteFindReplacementChanged(replacement),
    )
    current = @app.update(current, @app.WriteReplaceCurrent)
    step = step + 1
  }
  inspect(current.undo_length(), content="50")
  let undone = @app.update(current, @app.Undo)
  inspect(undone.undo_length(), content="49")
  inspect(undone.redo_length(), content="1")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.undo_length(), content="50")
}

///|
#cfg(target="native")
test "MoWrite M5 text stats update after edit and save reopen" {
  let model = mowrite_m5_model()
  let stats = model.write_m5_text_stats()
  inspect(stats.unicode_scalars == stats.characters, content="true")
  inspect(stats.characters > 0, content="true")
  inspect(stats.cjk_characters > 0, content="true")
  inspect(stats.words > 0, content="true")
  inspect(stats.paragraphs, content=model.write_paragraph_count().to_string())
  inspect(stats.tables, content="1")
  inspect(stats.pages, content=model.write_page_count().to_string())
  let mut body_characters = 0
  for paragraph in model.write_paragraphs() {
    body_characters = body_characters + paragraph.plain_text.to_array().length()
  }
  inspect(stats.characters, content=body_characters.to_string())
  let header = match
    model.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(story) => story.plain_text()
    None => fail("M5 header missing")
  }
  inspect(header.contains("MoOffice"), content="true")
  inspect(stats.characters > header.to_array().length(), content="true")
  let edited = @app.update(
    @app.update(
      mowrite_m5_open_find("旧文案", "更新后的文案与新增汉字"),
      @app.WriteReplaceCurrent,
    ),
    @app.WriteFindNext,
  )
  let after = edited.write_m5_text_stats()
  inspect(after.characters > stats.characters, content="true")
  inspect(after.cjk_characters > stats.cjk_characters, content="true")
  let (_, bytes) = mowrite_m5_save(edited)
  let reopened = mowrite_m5_reopen(bytes)
  let reopened_stats = reopened.write_m5_text_stats()
  inspect(reopened_stats.characters, content=after.characters.to_string())
  inspect(
    reopened_stats.cjk_characters,
    content=after.cjk_characters.to_string(),
  )
  inspect(reopened_stats.paragraphs, content=after.paragraphs.to_string())
  inspect(reopened_stats.pages, content=after.pages.to_string())
}

///|
#cfg(target="native")
test "MoWrite M5 page jump and cross-page find synchronize page without undo" {
  let model = @app.update(mowrite_m5_model(), @app.ToggleWriteStatsPanel)
  inspect(model.write_m5_stats_open(), content="true")
  let jumped = @app.update(
    @app.update(model, @app.WritePageJumpDraftChanged("2")),
    @app.WriteJumpPage,
  )
  inspect(jumped.write_page_index(), content="1")
  inspect(jumped.undo_length(), content="0")
  let invalid = @app.update(
    @app.update(jumped, @app.WritePageJumpDraftChanged("99")),
    @app.WriteJumpPage,
  )
  inspect(invalid.write_page_index(), content="1")
  match invalid.write_m5_find_error() {
    Some(message) => inspect(message.contains("out of range"), content="true")
    None => fail("out-of-range page jump must report an error")
  }
  let found = @app.update(
    @app.update(mowrite_m5_open_find("第三页", ""), @app.WriteFindNext),
    @app.WriteFindNext,
  )
  let hit_page = match found.write_m5_find_current_hit() {
    Some(hit) =>
      match hit.page_index {
        Some(page) => page
        None => fail("third-page hit should have a page")
      }
    None => fail("third-page hit missing")
  }
  inspect(found.write_page_index(), content=hit_page.to_string())
}
