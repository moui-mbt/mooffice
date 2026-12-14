///|
/// MoWrite M5 document find/replace, text statistics, and page navigation.
/// Search and jump are read-only; replacement snapshots the document once per
/// user command and only publishes the edited DTO after every splice succeeds.

///|
/// Native tests and the screenshot fixture tool share the checked-in M5 DOCX
/// sample. Keeping the read here also keeps test-only file I/O out of the
/// editor packages.
#cfg(target="native")
pub fn write_m5_fixture_bytes() -> Bytes {
  @fs.read_file_to_bytes("fixtures/mooffice-mowrite-m5.docx") catch {
    @fs.IOError(message) => abort("MoWrite M5 fixture read failed: " + message)
  }
}

///|
priv enum WriteFindOption {
  WriteFindMatchCase
  WriteFindWholeWord
  WriteFindScopeSelection
  WriteFindIncludeTables
}

///|
fn write_find_options(state : WriteState) -> @docx_engine.MoWriteFindOptions {
  @docx_engine.MoWriteFindOptions::new(
    state.m5_find_query,
    replacement=state.m5_find_replacement,
    match_case=state.m5_find_match_case,
    whole_word=state.m5_find_whole_word,
    scope=if state.m5_find_scope_selection {
      @docx_engine.Selection
    } else {
      @docx_engine.Document
    },
    scope_paragraph=state.selected_paragraph,
    include_tables=state.m5_find_include_tables,
  )
}

///|
fn write_find_summary_for_state(
  state : WriteState,
) -> @docx_engine.MoWriteFindSummary? {
  match state.doc {
    Some(doc) => Some(doc.find_text(write_find_options(state)))
    None => None
  }
}

///|
fn write_find_table_hit_count(
  hits : Array[@docx_engine.MoWriteFindHit],
) -> Int32 {
  let mut count = 0
  for hit in hits {
    if hit.table_index is Some(_) {
      count = count + 1
    }
  }
  count
}

///|
fn write_find_status_for_summary(
  summary : @docx_engine.MoWriteFindSummary,
) -> String {
  match summary.unmatched_reason {
    Some(reason) => reason
    None => {
      let table_hits = write_find_table_hit_count(summary.hits)
      let body_hits = summary.hit_count - table_hits
      "命中 " +
      summary.hit_count.to_string() +
      " 处 · 正文 " +
      body_hits.to_string() +
      " · 表格 " +
      table_hits.to_string()
    }
  }
}

///|
fn write_find_refresh_state(state : WriteState) -> WriteState {
  match write_find_summary_for_state(state) {
    None =>
      {
        ..state,
        m5_find_hits: [],
        m5_find_current: -1,
        m5_find_status: "没有可查找的 DOCX 文档",
        m5_find_error: Some("document is not loaded"),
      }
    Some(summary) =>
      {
        ..state,
        m5_find_hits: summary.hits,
        m5_find_current: -1,
        m5_find_status: write_find_status_for_summary(summary),
        m5_find_error: None,
      }
  }
}

///|
fn write_find_reset_count(state : WriteState) -> WriteState {
  { ..state, m5_replace_count: 0, }
}

///|
fn write_find_select_hit_state(
  state : WriteState,
  hit_index : Int32,
) -> WriteState {
  if hit_index < 0 || hit_index >= state.m5_find_hits.length() {
    return {
      ..state,
      m5_find_current: -1,
      m5_find_status: "查找命中索引超出范围，请重新查找",
      m5_find_error: Some("find hit index is out of range"),
    }
  }
  let hit = state.m5_find_hits[hit_index]
  let run_index = if hit.run_start >= 0 { Some(hit.run_start) } else { None }
  let selected = select_write_text_state(
    state,
    hit.paragraph_index,
    run_index,
    "已定位 ",
  )
  let page_index = match hit.page_index {
    Some(index) =>
      if index >= 0 &&
        (match state.doc {
          Some(doc) => index < doc.page_count()
          None => false
        }) {
        index
      } else {
        selected.page_index
      }
    None => selected.page_index
  }
  let scrolled = write_scroll_to_hit_state({ ..selected, page_index, }, hit)
  let page = page_index + 1
  let target = match hit.cell_address {
    Some(address) => address + " · " + hit.paragraph_address
    None => hit.paragraph_address
  }
  let special_note = if hit.replaceable {
    ""
  } else {
    match hit.diagnostic {
      Some(reason) => " · 不可替换：" + reason
      None => " · 不可替换"
    }
  }
  {
    ..scrolled,
    m5_find_current: hit_index,
    m5_find_status: "命中 " +
    (hit_index + 1).to_string() +
    "/" +
    state.m5_find_hits.length().to_string() +
    " · 第 " +
    page.to_string() +
    " 页 · " +
    target +
    special_note,
    m5_find_error: None,
  }
}

///|
fn write_scroll_to_hit_state(
  state : WriteState,
  hit : @docx_engine.MoWriteFindHit,
) -> WriteState {
  let doc = match state.doc {
    None => return state
    Some(doc) => doc
  }
  let page = match doc.page_at(state.page_index) {
    None => return state
    Some(page) => page
  }
  let viewport = @write_renderer.WritePageViewport::new(
    state.canvas_width.max(1.0),
    state.canvas_height.max(1.0),
    scroll_x=0.0,
    scroll_y=0.0,
    zoom=state.zoom,
  )
  let scale = @write_renderer.page_scale(
    page.width_pt,
    page.height_pt,
    viewport,
  )
  let mut found = false
  let mut target_x = 0.0
  let mut target_y = 0.0
  for item in page.items {
    match item {
      @docx_engine.MoDocPageItem::Text(text) => {
        let run_matches = match text.run_index {
          Some(run) =>
            hit.run_start < 0 || (run >= hit.run_start && run <= hit.run_end)
          None => hit.run_start < 0
        }
        if !found &&
          text.paragraph_index == Some(hit.paragraph_index) &&
          run_matches {
          found = true
          target_x = text.x_pt * scale
          target_y = (text.baseline_pt - text.size_pt) * scale
        }
      }
      _ => ()
    }
  }
  if !found {
    for item in page.items {
      match item {
        @docx_engine.MoDocPageItem::Text(text) =>
          if !found && text.paragraph_index == Some(hit.paragraph_index) {
            found = true
            target_x = text.x_pt * scale
            target_y = (text.baseline_pt - text.size_pt) * scale
          }
        _ => ()
      }
    }
  }
  if !found {
    return state
  }
  let desired_scroll_y = (target_y +
  @write_renderer.page_margin_px -
  state.canvas_height * 0.32).max(0.0)
  let desired_scroll_x = (target_x +
  @write_renderer.page_margin_px -
  state.canvas_width * 0.42).max(0.0)
  let (scroll_x, scroll_y) = @write_renderer.clamp_scroll(
    page.width_pt,
    page.height_pt,
    @write_renderer.WritePageViewport::new(
      state.canvas_width.max(1.0),
      state.canvas_height.max(1.0),
      scroll_x=desired_scroll_x,
      scroll_y=desired_scroll_y,
      zoom=state.zoom,
    ),
  )
  { ..state, scroll_x, scroll_y, }
}

///|
fn write_find_index_from_selection(
  hits : Array[@docx_engine.MoWriteFindHit],
  selected_paragraph : Int32?,
  selected_run_start : Int32?,
  forward : Bool,
) -> Int32 {
  if hits.length() == 0 {
    return -1
  }
  let selected = match selected_paragraph {
    None => return if forward { 0 } else { hits.length() - 1 }
    Some(index) => index
  }
  let run_start = match selected_run_start {
    Some(index) => index
    None => 0
  }
  if forward {
    let mut index = 0
    while index < hits.length() {
      if hits[index].paragraph_index > selected ||
        (
          hits[index].paragraph_index == selected &&
          hits[index].start_char >= run_start
        ) {
        return index
      }
      index = index + 1
    }
    0
  } else {
    let mut index = hits.length() - 1
    while index >= 0 {
      if hits[index].paragraph_index < selected ||
        (
          hits[index].paragraph_index == selected &&
          hits[index].start_char < run_start
        ) {
        return index
      }
      index = index - 1
    }
    hits.length() - 1
  }
}

///|
fn write_find_selected_run_start(state : WriteState) -> Int32? {
  let (doc, paragraph_index, run_index) = match
    (state.doc, state.selected_paragraph, state.selected_run) {
    (Some(doc), Some(paragraph_index), Some(run_index)) =>
      (doc, paragraph_index, run_index)
    _ => return None
  }
  let paragraph = match doc.paragraph_at(paragraph_index) {
    Some(value) => value
    None => return None
  }
  let mut offset = 0
  for run in paragraph.runs {
    if run.index == run_index {
      return Some(offset)
    }
    offset = offset + run.text.to_array().length()
  }
  None
}

///|
fn write_find_index_after_location(
  hits : Array[@docx_engine.MoWriteFindHit],
  paragraph_index : Int32,
  start_char : Int32,
) -> Int32 {
  for index, hit in hits {
    if hit.paragraph_index > paragraph_index ||
      (hit.paragraph_index == paragraph_index && hit.start_char > start_char) {
      return index
    }
  }
  if hits.length() > 0 {
    0
  } else {
    -1
  }
}

///|
fn write_find_ready_error(state : WriteState) -> String? {
  if state.edit_open {
    Some("请先提交当前 run 编辑，再查找/替换")
  } else if state.hf_editing {
    Some("请先提交或取消页眉页脚编辑")
  } else {
    None
  }
}

///|
fn write_set_find_panel_open_state(
  state : WriteState,
  open : Bool,
) -> WriteState {
  let next = {
    ..state,
    m5_find_open: open,
    m5_find_current: if open {
      state.m5_find_current
    } else {
      -1
    },
    m5_find_status: if open {
      "查找面板已打开"
    } else {
      "查找面板已关闭"
    },
    m5_find_error: None,
  }
  if open {
    write_find_refresh_state(next)
  } else {
    next
  }
}

///|
fn toggle_write_find_panel_state(state : WriteState) -> WriteState {
  write_set_find_panel_open_state(state, !state.m5_find_open)
}

///|
fn toggle_write_stats_panel_state(state : WriteState) -> WriteState {
  let open = !state.m5_stats_open
  {
    ..state,
    m5_stats_open: open,
    m5_page_jump_draft: if open {
      (state.page_index + 1).to_string()
    } else {
      state.m5_page_jump_draft
    },
    m5_find_status: if open {
      "字数统计已展开"
    } else {
      "字数统计已收起"
    },
    m5_find_error: None,
  }
}

///|
fn write_find_query_changed_state(
  state : WriteState,
  query : String,
) -> WriteState {
  let next = { ..state, m5_find_query: query, m5_find_current: -1, }
  write_find_reset_count(write_find_refresh_state(next))
}

///|
fn write_find_option_label(option : WriteFindOption) -> String {
  match option {
    WriteFindMatchCase => "匹配大小写"
    WriteFindWholeWord => "整词匹配"
    WriteFindScopeSelection => "查找范围：当前段落/cell"
    WriteFindIncludeTables => "包含表格 cell"
  }
}

///|
fn write_find_option_toggle_state(
  state : WriteState,
  option : WriteFindOption,
) -> WriteState {
  let next = match option {
    WriteFindMatchCase =>
      { ..state, m5_find_match_case: !state.m5_find_match_case, }
    WriteFindWholeWord =>
      { ..state, m5_find_whole_word: !state.m5_find_whole_word, }
    WriteFindScopeSelection =>
      { ..state, m5_find_scope_selection: !state.m5_find_scope_selection, }
    WriteFindIncludeTables =>
      { ..state, m5_find_include_tables: !state.m5_find_include_tables, }
  }
  let refreshed = write_find_reset_count(write_find_refresh_state(next))
  {
    ..refreshed,
    m5_find_status: write_find_option_label(option) +
    " → " +
    refreshed.m5_find_status,
  }
}

///|
fn write_find_move_state(state : WriteState, forward : Bool) -> WriteState {
  if write_find_ready_error(state) is Some(reason) {
    return { ..state, m5_find_status: reason, m5_find_error: Some(reason), }
  }
  let summary = match write_find_summary_for_state(state) {
    None =>
      return {
        ..state,
        m5_find_hits: [],
        m5_find_current: -1,
        m5_find_status: "没有可查找的 DOCX 文档",
        m5_find_error: Some("document is not loaded"),
      }
    Some(summary) => summary
  }
  let refreshed = {
    ..state,
    m5_find_hits: summary.hits,
    m5_find_status: write_find_status_for_summary(summary),
    m5_find_error: None,
  }
  if summary.hit_count == 0 {
    return { ..refreshed, m5_find_current: -1, }
  }
  let index = if state.m5_find_current >= 0 &&
    state.m5_find_current < summary.hit_count {
    let offset = if forward { 1 } else { summary.hit_count - 1 }
    (state.m5_find_current + offset) % summary.hit_count
  } else {
    write_find_index_from_selection(
      summary.hits,
      state.selected_paragraph,
      write_find_selected_run_start(state),
      forward,
    )
  }
  write_find_select_hit_state(refreshed, index)
}

///|
fn write_find_after_replacement_state(
  state : WriteState,
  updated : @docx_engine.MoDoc,
  hit : @docx_engine.MoWriteFindHit,
) -> WriteState {
  let provisional = { ..state, doc: Some(updated), dirty: true, }
  let summary = updated.find_text(write_find_options(provisional))
  let refreshed = {
    ..provisional,
    m5_find_hits: summary.hits,
    m5_find_current: -1,
    m5_find_status: write_find_status_for_summary(summary),
    m5_find_error: None,
  }
  if summary.hit_count == 0 {
    let selected = select_write_text_state(
      refreshed,
      hit.paragraph_index,
      if hit.run_start >= 0 {
        Some(hit.run_start)
      } else {
        None
      },
      "已替换 ",
    )
    {
      ..selected,
      m5_replace_count: 1,
      m5_find_status: "已替换 1 处 · 当前文档无更多匹配",
    }
  } else {
    let index = write_find_index_after_location(
      summary.hits,
      hit.paragraph_index,
      hit.start_char + state.m5_find_replacement.to_array().length(),
    )
    let selected = write_find_select_hit_state(refreshed, index)
    {
      ..selected,
      m5_replace_count: 1,
      m5_find_status: "已替换 1 处 · " + selected.m5_find_status,
    }
  }
}

///|
fn write_replace_current_state(state : WriteState) -> WriteState {
  if write_find_ready_error(state) is Some(reason) {
    return {
      ..state,
      m5_replace_count: 0,
      m5_find_status: reason,
      m5_find_error: Some(reason),
    }
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        m5_replace_count: 0,
        m5_find_status: "没有可替换的 DOCX 文档",
        m5_find_error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let summary = doc.find_text(write_find_options(state))
  if summary.hit_count == 0 {
    return {
      ..state,
      m5_find_hits: summary.hits,
      m5_find_current: -1,
      m5_replace_count: 0,
      m5_find_status: write_find_status_for_summary(summary),
      m5_find_error: None,
    }
  }
  let index = if state.m5_find_current >= 0 &&
    state.m5_find_current < summary.hit_count {
    state.m5_find_current
  } else {
    write_find_index_from_selection(
      summary.hits,
      state.selected_paragraph,
      write_find_selected_run_start(state),
      true,
    )
  }
  let hit = summary.hits[index]
  let replacement = state.m5_find_replacement
  let provisional = {
    ..state,
    m5_find_hits: summary.hits,
    m5_find_current: index,
    m5_find_error: None,
  }
  if hit.text == replacement {
    let selected = select_write_text_state(
      provisional,
      hit.paragraph_index,
      if hit.run_start >= 0 {
        Some(hit.run_start)
      } else {
        None
      },
      "已定位 ",
    )
    return {
      ..selected,
      m5_replace_count: 0,
      m5_find_status: "替换内容与当前命中相同，未写入",
    }
  }
  if !hit.replaceable {
    let reason = match hit.diagnostic {
      Some(message) => message
      None => "目标不可安全写回"
    }
    return {
      ..provisional,
      m5_replace_count: 0,
      m5_find_status: "当前命中不可替换：" + reason,
      m5_find_error: Some(reason),
    }
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..provisional,
        m5_replace_count: 0,
        m5_find_status: "替换撤销快照失败",
        m5_find_error: Some(error.to_string()),
      }
  }
  let updated = doc.replace_find_hit(hit, replacement) catch {
    error =>
      return {
        ..provisional,
        m5_replace_count: 0,
        m5_find_status: "替换当前命中失败",
        m5_find_error: Some(error.to_string()),
      }
  }
  let next = write_find_after_replacement_state(
    { ..provisional, undo: push_bounded(state.undo, snapshot), redo: [], },
    updated,
    hit,
  )
  next
}

///|
fn write_replace_all_matches(
  hits : Array[@docx_engine.MoWriteFindHit],
) -> Array[@docx_engine.MoWriteFindHit] {
  let targets : Array[@docx_engine.MoWriteFindHit] = []
  for hit in hits {
    if hit.replaceable {
      targets.push(hit)
    }
  }
  targets
}

///|
fn write_replace_all_state(state : WriteState) -> WriteState {
  if write_find_ready_error(state) is Some(reason) {
    return {
      ..state,
      m5_replace_count: 0,
      m5_find_status: reason,
      m5_find_error: Some(reason),
    }
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        m5_replace_count: 0,
        m5_find_status: "没有可替换的 DOCX 文档",
        m5_find_error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let summary = doc.find_text(write_find_options(state))
  let targets = write_replace_all_matches(summary.hits)
  let skipped = summary.hit_count - targets.length()
  let provisional = {
    ..state,
    m5_find_hits: summary.hits,
    m5_find_error: None,
  }
  if targets.length() == 0 {
    return {
      ..provisional,
      m5_find_current: -1,
      m5_replace_count: 0,
      m5_find_status: if summary.hit_count == 0 {
        write_find_status_for_summary(summary)
      } else {
        "没有可安全替换的命中（跳过 " +
        skipped.to_string() +
        " 处）"
      },
    }
  }
  let mut same_text = true
  for hit in targets {
    if hit.text != state.m5_find_replacement {
      same_text = false
    }
  }
  if same_text {
    return {
      ..provisional,
      m5_replace_count: 0,
      m5_find_status: "替换内容与命中相同，未写入",
    }
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..provisional,
        m5_replace_count: 0,
        m5_find_status: "替换全部撤销快照失败",
        m5_find_error: Some(error.to_string()),
      }
  }
  let (updated, count) = doc.replace_find_hits(
    targets,
    state.m5_find_replacement,
  ) catch {
    error =>
      return {
        ..provisional,
        m5_replace_count: 0,
        m5_find_status: "替换全部失败，文档未修改",
        m5_find_error: Some(error.to_string()),
      }
  }
  let after_summary = updated.find_text(write_find_options(provisional))
  let after = {
    ..provisional,
    doc: Some(updated),
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    m5_find_hits: after_summary.hits,
    m5_find_current: -1,
    m5_replace_count: count,
    m5_find_status: "已替换 " +
    count.to_string() +
    " 处" +
    (if skipped > 0 {
      " · 跳过不可替换 " + skipped.to_string() + " 处"
    } else {
      ""
    }) +
    " · 剩余 " +
    after_summary.hit_count.to_string() +
    " 处",
    m5_find_error: None,
  }
  if after_summary.hit_count == 0 {
    after
  } else {
    let selected = write_find_select_hit_state(after, 0)
    {
      ..selected,
      m5_replace_count: count,
      m5_find_status: "已替换 " +
      count.to_string() +
      " 处" +
      (if skipped > 0 {
        " · 跳过不可替换 " + skipped.to_string() + " 处"
      } else {
        ""
      }) +
      " · 剩余 " +
      after_summary.hit_count.to_string() +
      " 处",
    }
  }
}

///|
fn Model::write_find_move(self : Model, forward : Bool) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: write_find_move_state(self.write_state, forward),
  }
}

///|
fn Model::write_replace_current(self : Model) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: write_replace_current_state(self.write_state),
  }
}

///|
fn Model::write_replace_all(self : Model) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: write_replace_all_state(self.write_state),
  }
}

///|
fn Model::write_jump_page(self : Model) -> Model {
  let state = self.write_state
  if state.edit_open || state.hf_editing {
    let reason = if state.edit_open {
      "请先提交当前 run 编辑，再跳转页码"
    } else {
      "请先提交或取消页眉页脚编辑"
    }
    return {
      ..self,
      kind: MoWrite,
      write_state: {
        ..state,
        m5_find_status: reason,
        m5_find_error: Some(reason),
      },
    }
  }
  let parsed = @string.parse_int(state.m5_page_jump_draft.trim()) catch {
    _ =>
      return {
        ..self,
        kind: MoWrite,
        write_state: {
          ..state,
          m5_find_status: "页码不是合法整数",
          m5_find_error: Some("not an integer page number"),
        },
      }
  }
  let page_count = model_page_count(self)
  if parsed < 1 || parsed > page_count.to_int() {
    return {
      ..self,
      kind: MoWrite,
      write_state: {
        ..state,
        m5_find_status: "页码超出范围：1.." + page_count.to_string(),
        m5_find_error: Some("page number is out of range"),
      },
    }
  }
  let next = select_write_page_state(state, (parsed - 1).to_int())
  {
    ..self,
    kind: MoWrite,
    write_state: {
      ..next,
      m5_find_status: "已跳转到第 " + parsed.to_string() + " 页",
      m5_find_error: None,
    },
  }
}

///|
fn model_page_count(model : Model) -> Int32 {
  match model.write_state.doc {
    Some(doc) => doc.page_count()
    None => 0
  }
}

///|
fn write_m5_sync_find_state(state : WriteState) -> WriteState {
  if state.m5_find_open || state.m5_find_query != "" {
    let count = state.m5_replace_count
    let refreshed = write_find_refresh_state(state)
    { ..refreshed, m5_replace_count: count, }
  } else {
    state
  }
}

///|
pub fn Model::write_m5_find_open(self : Model) -> Bool {
  self.write_state.m5_find_open
}

///|
pub fn Model::write_m5_stats_open(self : Model) -> Bool {
  self.write_state.m5_stats_open
}

///|
pub fn Model::write_m5_find_query(self : Model) -> String {
  self.write_state.m5_find_query
}

///|
pub fn Model::write_m5_find_replacement(self : Model) -> String {
  self.write_state.m5_find_replacement
}

///|
pub fn Model::write_m5_find_match_case(self : Model) -> Bool {
  self.write_state.m5_find_match_case
}

///|
pub fn Model::write_m5_find_whole_word(self : Model) -> Bool {
  self.write_state.m5_find_whole_word
}

///|
pub fn Model::write_m5_find_scope_selection(self : Model) -> Bool {
  self.write_state.m5_find_scope_selection
}

///|
pub fn Model::write_m5_find_include_tables(self : Model) -> Bool {
  self.write_state.m5_find_include_tables
}

///|
pub fn Model::write_m5_find_hits(
  self : Model,
) -> Array[@docx_engine.MoWriteFindHit] {
  self.write_state.m5_find_hits.copy()
}

///|
pub fn Model::write_m5_find_hit_count(self : Model) -> Int32 {
  self.write_state.m5_find_hits.length()
}

///|
pub fn Model::write_m5_find_current_index(self : Model) -> Int32 {
  self.write_state.m5_find_current
}

///|
pub fn Model::write_m5_find_current_hit(
  self : Model,
) -> @docx_engine.MoWriteFindHit? {
  let index = self.write_state.m5_find_current
  if index < 0 || index >= self.write_state.m5_find_hits.length() {
    None
  } else {
    Some(self.write_state.m5_find_hits[index])
  }
}

///|
pub fn Model::write_m5_find_status(self : Model) -> String {
  self.write_state.m5_find_status
}

///|
pub fn Model::write_m5_find_error(self : Model) -> String? {
  self.write_state.m5_find_error
}

///|
pub fn Model::write_m5_replace_count(self : Model) -> Int32 {
  self.write_state.m5_replace_count
}

///|
pub fn Model::write_m5_text_stats(
  self : Model,
) -> @docx_engine.MoWriteTextStats {
  match self.write_state.doc {
    Some(doc) => doc.text_stats()
    None =>
      {
        characters: 0,
        cjk_characters: 0,
        unicode_scalars: 0,
        words: 0,
        paragraphs: 0,
        tables: 0,
        pages: 0,
      }
  }
}

///|
pub fn Model::write_m5_page_jump_draft(self : Model) -> String {
  self.write_state.m5_page_jump_draft
}

///|
pub fn Model::write_scroll_offset(self : Model) -> (Double, Double) {
  (self.write_state.scroll_x, self.write_state.scroll_y)
}
