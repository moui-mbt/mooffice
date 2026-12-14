///|
/// MoSheet M5 app state. Find/replace and sort mutate the workbook through
/// engine commands with one bounded undo snapshot per user action. Filter is
/// view-only state: it never enters the document, dirty flag or history.
priv struct SheetM5State {
  find_open : Bool
  find_query : String
  find_replacement : String
  find_match_case : Bool
  find_whole_cell : Bool
  find_include_formulas : Bool
  find_scope_selection : Bool
  find_results : Array[@xlsx_engine.MoFindResult]
  find_index : Int32
  find_count : Int32
  replace_count : Int32
  find_status : String
  sort_open : Bool
  sort_picker_open : Bool
  sort_has_header : Bool
  sort_ascending : Bool
  sort_key_col : Int32
  sort_status : String
  filter_open : Bool
  filter_picker_open : Bool
  filter_column : Int32
  filter_first_row : Int32
  filter_first_col : Int32
  filter_last_row : Int32
  filter_last_col : Int32
  filter_values : Array[@xlsx_engine.MoFilterValue]
  filter_allowed : Array[String]
  filter_state : @xlsx_engine.MoFilterState
  filter_status : String
  diagnostic : String?
}

///|
fn empty_filter_state() -> @xlsx_engine.MoFilterState {
  {
    header_row: 0,
    column: 0,
    allowed_values: [],
    matching_rows: [],
    hidden_rows: [],
    active: false,
    diagnostic: None,
  }
}

///|
fn empty_sheet_m5_state() -> SheetM5State {
  {
    find_open: false,
    find_query: "",
    find_replacement: "",
    find_match_case: true,
    find_whole_cell: false,
    find_include_formulas: false,
    find_scope_selection: false,
    find_results: [],
    find_index: 0,
    find_count: 0,
    replace_count: 0,
    find_status: "查找未执行",
    sort_open: false,
    sort_picker_open: false,
    sort_has_header: true,
    sort_ascending: true,
    sort_key_col: 1,
    sort_status: "排序未执行",
    filter_open: false,
    filter_picker_open: false,
    filter_column: 1,
    filter_first_row: 1,
    filter_first_col: 1,
    filter_last_row: 1,
    filter_last_col: 1,
    filter_values: [],
    filter_allowed: [],
    filter_state: empty_filter_state(),
    filter_status: "筛选未应用",
    diagnostic: None,
  }
}

///|
fn sheet_m5_after_workbook_change(state : SheetM5State) -> SheetM5State {
  {
    ..state,
    find_results: [],
    find_index: 0,
    find_count: 0,
    filter_values: [],
    filter_allowed: [],
    filter_state: empty_filter_state(),
    filter_status: "工作表已变更，筛选/查找结果已清理",
  }
}

///|
fn sheet_m5_find_options(state : SheetState) -> @xlsx_engine.MoFindOptions {
  let m5 = state.m5
  let scope = if m5.find_scope_selection {
    let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(
      state,
    )
    @xlsx_engine.MoFindScope::FindCurrentSelection(
      @xlsx_engine.MoCellRange::new(first_row, first_col, last_row, last_col),
    )
  } else {
    @xlsx_engine.MoFindScope::FindCurrentSheet
  }
  {
    query: m5.find_query,
    replacement: m5.find_replacement,
    match_case: m5.find_match_case,
    whole_cell: m5.find_whole_cell,
    scope,
    include_formulas: m5.find_include_formulas,
  }
}

///|
fn sheet_m5_find_addresses(
  state : SheetM5State,
) -> Array[@xlsx_engine.MoCellAddress] {
  let addresses : Array[@xlsx_engine.MoCellAddress] = []
  for result in state.find_results {
    addresses.push(result.address)
  }
  addresses
}

///|
fn sheet_m5_row_hidden(state : SheetM5State, row : Int32) -> Bool {
  state.filter_state.active && state.filter_state.hidden_rows.contains(row)
}

///|
/// Returns the nearest visible row in the requested direction, wrapping once
/// when the filtered range ends. Header rows are always visible.
fn sheet_m5_visible_row(
  state : SheetM5State,
  row : Int32,
  row_count : Int32,
  direction : Int32,
) -> Int32 {
  if !state.filter_state.active || !state.filter_state.hidden_rows.contains(row) {
    return row
  }
  let header = state.filter_state.header_row.max(1)
  let step = if direction < 0 { -1 } else { 1 }
  let mut candidate = row
  while candidate >= 1 && candidate <= row_count {
    if !state.filter_state.hidden_rows.contains(candidate) {
      return candidate
    }
    candidate = candidate + step
  }
  let data_first = if state.filter_state.header_row > 0 {
    state.filter_state.header_row + 1
  } else {
    1
  }
  let data_last = row_count
  let mut fallback = if step < 0 { data_last } else { data_first }
  while fallback >= data_first && fallback <= data_last {
    if fallback != row &&
      fallback != header &&
      !state.filter_state.hidden_rows.contains(fallback) {
      return fallback
    }
    fallback = fallback + step
  }
  if header >= 1 && !state.filter_state.hidden_rows.contains(header) {
    header
  } else {
    row
  }
}

///|
fn refresh_sheet_m5_find_results(state : SheetState) -> SheetState {
  let workbook = match state.workbook {
    None => return state
    Some(workbook) => workbook
  }
  let options = sheet_m5_find_options(state)
  let results = workbook.find_all(state.active_sheet, options) catch {
    error => {
      let message = error.to_string()
      return {
        ..state,
        m5: {
          ..state.m5,
          find_results: [],
          find_index: 0,
          find_count: 0,
          find_status: "查找失败：" + message,
          diagnostic: Some(message),
        },
        status: "查找失败",
        error: Some(message),
      }
    }
  }
  {
    ..state,
    m5: {
      ..state.m5,
      find_results: results,
      find_count: results.length(),
      find_index: 0,
      find_status: if results.length() == 0 {
        "未找到匹配"
      } else {
        "找到 " + results.length().to_string() + " 处匹配"
      },
      diagnostic: None,
    },
    status: if results.length() == 0 {
      "查找：未找到匹配"
    } else {
      "查找：找到 " + results.length().to_string() + " 处匹配"
    },
    error: None,
  }
}

///|
fn Model::sheet_m5_toggle_find_panel(self : Model, open : Bool) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..state,
      m5: {
        ..state.m5,
        find_open: open,
        find_status: if open {
          "查找替换：Ctrl/Cmd+F 打开；公式默认跳过"
        } else {
          "查找面板已关闭；工作簿未修改"
        },
      },
      status: if open {
        "已打开查找替换面板"
      } else {
        "已关闭查找替换面板"
      },
      error: None,
    },
  }
}

///|
fn Model::sheet_m5_find_next(self : Model, forward : Bool) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "没有可查找的 XLSX", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let options = sheet_m5_find_options(state)
  let found = match forward {
    true =>
      workbook.find_next(
        state.active_sheet,
        options,
        state.selected_row,
        state.selected_col,
      ) catch {
        error =>
          return invalid_sheet_state(self, "查找失败", error.to_string())
      }
    false =>
      workbook.find_previous(
        state.active_sheet,
        options,
        state.selected_row,
        state.selected_col,
      ) catch {
        error =>
          return invalid_sheet_state(self, "查找失败", error.to_string())
      }
  }
  let all_results = workbook.find_all(state.active_sheet, options) catch {
    _ => []
  }
  match found {
    None =>
      {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          m5: {
            ..state.m5,
            find_results: [],
            find_count: 0,
            find_index: 0,
            find_status: "未找到匹配；未修改文档",
          },
          status: "查找：未找到匹配",
          error: None,
        },
      }
    Some(result) => {
      let was_hidden = sheet_m5_row_hidden(state.m5, result.address.row)
      let next : SheetState = {
        ..state,
        m5: {
          ..state.m5,
          find_results: all_results,
          find_count: all_results.length(),
          find_index: 0,
          find_status: if was_hidden {
            "命中 " +
            result.address.ref_name() +
            "（原被筛隐藏，已清除筛选）"
          } else {
            "命中 " +
            result.address.ref_name() +
            (if result.is_formula {
              " · 公式：" + result.match_text
            } else {
              " · " + result.match_text
            })
          },
          filter_values: if was_hidden {
            []
          } else {
            state.m5.filter_values
          },
          filter_allowed: if was_hidden {
            []
          } else {
            state.m5.filter_allowed
          },
          filter_state: if was_hidden {
            empty_filter_state()
          } else {
            state.m5.filter_state
          },
          filter_status: if was_hidden {
            "查找命中隐藏行，已清除筛选"
          } else {
            state.m5.filter_status
          },
        },
        status: if was_hidden {
          "查找命中被筛选行，已自动清除筛选并跳转"
        } else {
          "查找命中 " + result.address.ref_name()
        },
        error: None,
      }
      let selected = select_sheet_state_target(
        next,
        result.address.row,
        result.address.col,
        false,
      )
      {
        ..self,
        kind: MoSheet,
        sheet_state: { ..selected, status: next.status, error: None, },
      }
    }
  }
}

///|
fn Model::sheet_m5_replace_current(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "没有可替换的 XLSX", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let options = sheet_m5_find_options(state)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "撤销快照失败", error.to_string())
  }
  let summary = workbook.replace_at(
    state.active_sheet,
    options,
    state.selected_row,
    state.selected_col,
  ) catch {
    error => return invalid_sheet_state(self, "替换失败", error.to_string())
  }
  let next : SheetState = if summary.replaced_count > 0 {
    {
      ..state,
      dirty: true,
      undo: push_bounded(state.undo, snapshot),
      redo: [],
      status: "已替换当前单元格；替换 " +
      summary.replaced_count.to_string() +
      (if summary.skipped_count > 0 {
        " · 跳过 " + summary.skipped_count.to_string()
      } else {
        ""
      }),
      error: None,
      m5: {
        ..state.m5,
        replace_count: state.m5.replace_count + summary.replaced_count,
        find_status: "替换当前：成功 " +
        summary.replaced_count.to_string() +
        (match summary.diagnostic {
          Some(message) => " · " + message
          None => ""
        }),
      },
    }
  } else {
    {
      ..state,
      status: match summary.diagnostic {
        Some(message) => "替换当前未执行：" + message
        None => "替换当前：没有匹配"
      },
      error: summary.diagnostic,
      m5: {
        ..state.m5,
        find_status: match summary.diagnostic {
          Some(message) => "替换当前未执行：" + message
          None => "替换当前：没有匹配"
        },
        diagnostic: summary.diagnostic,
      },
    }
  }
  let refreshed = sheet_m5_keep_action_status(
    sheet_m5_refresh_after_mutation(next),
    next,
  )
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(refresh_formula_draft(refreshed)),
  }
}

///|
fn Model::sheet_m5_replace_all(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "没有可替换的 XLSX", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let options = sheet_m5_find_options(state)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "撤销快照失败", error.to_string())
  }
  let summary = workbook.replace_all(state.active_sheet, options) catch {
    error =>
      return invalid_sheet_state(self, "全部替换失败", error.to_string())
  }
  let next : SheetState = if summary.replaced_count > 0 {
    {
      ..state,
      dirty: true,
      undo: push_bounded(state.undo, snapshot),
      redo: [],
      status: "全部替换完成；替换 " +
      summary.replaced_count.to_string() +
      " · 跳过 " +
      summary.skipped_count.to_string(),
      error: None,
      m5: {
        ..state.m5,
        replace_count: state.m5.replace_count + summary.replaced_count,
        find_status: "全部替换：替换 " +
        summary.replaced_count.to_string() +
        " · 跳过 " +
        summary.skipped_count.to_string() +
        (match summary.diagnostic {
          Some(message) => " · " + message
          None => ""
        }),
        diagnostic: summary.diagnostic,
      },
    }
  } else {
    {
      ..state,
      status: if summary.matched_count == 0 {
        "全部替换：未找到匹配"
      } else {
        "全部替换未执行；跳过 " + summary.skipped_count.to_string()
      },
      error: summary.diagnostic,
      m5: {
        ..state.m5,
        find_status: if summary.matched_count == 0 {
          "全部替换：未找到匹配"
        } else {
          "全部替换：公式跳过 " +
          summary.skipped_count.to_string() +
          (match summary.diagnostic {
            Some(message) => " · " + message
            None => ""
          })
        },
        diagnostic: summary.diagnostic,
      },
    }
  }
  let refreshed = sheet_m5_keep_action_status(
    sheet_m5_refresh_after_mutation(next),
    next,
  )
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(refresh_formula_draft(refreshed)),
  }
}

///|
/// Keeps the user-visible replace status/diagnostic while refreshing the
/// match list and counts after a document mutation.
fn sheet_m5_keep_action_status(
  refreshed : SheetState,
  action : SheetState,
) -> SheetState {
  {
    ..refreshed,
    status: action.status,
    error: action.error,
    m5: {
      ..refreshed.m5,
      find_status: action.m5.find_status,
      diagnostic: action.m5.diagnostic,
    },
  }
}

///|
/// Refresh find hits after a document mutation and, when a view filter is
/// active, rebuild its matching/hidden rows from the stored allowed values so
/// a replacement cannot leave a stale visible row behind. If the edited cell
/// becomes hidden, move the active cell to the visible header.
fn sheet_m5_refresh_after_mutation(state : SheetState) -> SheetState {
  let refreshed = refresh_sheet_m5_find_results(state)
  if !refreshed.m5.filter_state.active {
    return refreshed
  }
  let filtered = refresh_formula_draft(sheet_m5_recompute_filter(refreshed))
  if filtered.m5.filter_state.active &&
    filtered.m5.filter_state.hidden_rows.contains(filtered.selected_row) {
    select_sheet_state_target(
      filtered,
      filtered.m5.filter_first_row,
      filtered.selected_col,
      false,
    )
  } else {
    filtered
  }
}

///|
fn Model::sheet_m5_toggle_sort_panel(self : Model, open : Bool) -> Model {
  let (_, first_col, _, last_col) = sheet_selection_bounds(self.sheet_state)
  let key_col = if open {
    @sheet_renderer.clamp_i32(
      self.sheet_state.selected_col,
      first_col,
      last_col,
    )
  } else {
    self.sheet_state.m5.sort_key_col
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..self.sheet_state,
      m5: {
        ..self.sheet_state.m5,
        sort_open: open,
        sort_picker_open: false,
        sort_key_col: key_col,
      },
      status: if open {
        "排序面板：键列 " +
        @xlsx_engine.MoCellAddress::new(1, key_col)
        .ref_name()
        .replace_all(old="1", new="") +
        "，可切换键列"
      } else {
        "排序面板已关闭"
      },
      error: None,
    },
  }
}

///|
fn Model::sheet_m5_select_sort_key(self : Model, column : Int32) -> Model {
  let (_, first_col, _, last_col) = sheet_selection_bounds(self.sheet_state)
  let key_col = @sheet_renderer.clamp_i32(column, first_col, last_col)
  let key_label = @xlsx_engine.MoCellAddress::new(1, key_col)
    .ref_name()
    .replace_all(old="1", new="")
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..self.sheet_state,
      m5: {
        ..self.sheet_state.m5,
        sort_key_col: key_col,
        sort_picker_open: false,
        sort_status: "键列 " + key_label + "；点击排序生效",
      },
      status: "排序键列：" + key_label,
      error: None,
    },
  }
}

///|
fn Model::sheet_m5_sort(self : Model, ascending : Bool) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "没有可排序的 XLSX", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let range = @xlsx_engine.MoCellRange::new(
    first_row, first_col, last_row, last_col,
  )
  let key_col = state.m5.sort_key_col
  let spec : @xlsx_engine.MoSortSpec = {
    range,
    key_col,
    ascending,
    has_header: state.m5.sort_has_header,
    type_ordering: @xlsx_engine.MoSortTypeOrder::SortNumbersTextBoolBlank,
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "撤销快照失败", error.to_string())
  }
  let sorted_rows = workbook.sort_range(state.active_sheet, spec) catch {
    error => {
      let message = error.to_string()
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          m5: {
            ..state.m5,
            sort_status: "排序拒绝：" + message,
            diagnostic: Some(message),
          },
          status: "排序拒绝：" + message,
          error: Some(message),
        },
      }
    }
  }
  let direction = if ascending { "升序" } else { "降序" }
  let key_label = @xlsx_engine.MoCellAddress::new(1, key_col)
    .ref_name()
    .replace_all(old="1", new="")
  let mut next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "排序完成：" +
    range.address() +
    " · 列 " +
    key_label +
    " · " +
    direction +
    " · " +
    sorted_rows.to_string() +
    " 行" +
    (if state.m5.sort_has_header { " · 表头保护" } else { "" }),
    error: None,
    m5: {
      ..state.m5,
      sort_key_col: key_col,
      sort_ascending: ascending,
      sort_status: range.address() +
      " · 列 " +
      key_label +
      " · " +
      direction +
      (if state.m5.sort_has_header {
        " · 表头保护"
      } else {
        " · 无表头"
      }),
      diagnostic: None,
    },
  }
  if next.m5.filter_state.active {
    next = sheet_m5_recompute_filter(next)
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(refresh_formula_draft(next)),
  }
}

///|
fn sheet_m5_filter_range_valid(state : SheetState) -> Bool {
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  if first_row >= last_row || first_col > last_col {
    false
  } else {
    let column = @sheet_renderer.clamp_i32(
      state.selected_col,
      first_col,
      last_col,
    )
    let _ = column
    true
  }
}

///|
fn Model::sheet_m5_toggle_filter_panel(self : Model, open : Bool) -> Model {
  if !open {
    return {
      ..self,
      kind: MoSheet,
      sheet_state: {
        ..self.sheet_state,
        m5: { ..self.sheet_state.m5, filter_open: false, },
        status: "筛选面板已折叠",
        error: None,
      },
    }
  }
  let state = commit_cell_edit(self.sheet_state)
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "没有可筛选的 XLSX", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  if !sheet_m5_filter_range_valid(state) {
    return {
      ..self,
      kind: MoSheet,
      sheet_state: {
        ..state,
        m5: {
          ..state.m5,
          filter_open: true,
          filter_status: "筛选需要包含表头和数据行的矩形选区",
        },
        status: "筛选：请选择包含表头和数据行的矩形区域",
        error: Some("筛选范围至少需要 2 行"),
      },
    }
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let column = @sheet_renderer.clamp_i32(
    state.selected_col,
    first_col,
    last_col,
  )
  let values = workbook.filter_values(
    state.active_sheet,
    first_row,
    column,
    first_row + 1,
    last_row,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          m5: {
            ..state.m5,
            filter_open: true,
            filter_status: "筛选唯一值读取失败：" + error.to_string(),
          },
          status: "筛选唯一值读取失败",
          error: Some(error.to_string()),
        },
      }
  }
  let allowed : Array[String] = []
  for value in values {
    allowed.push(value.display_text)
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..state,
      m5: {
        ..state.m5,
        filter_open: true,
        filter_column: column,
        filter_first_row: first_row,
        filter_first_col: first_col,
        filter_last_row: last_row,
        filter_last_col: last_col,
        filter_values: values,
        filter_allowed: allowed,
        filter_state: empty_filter_state(),
        filter_status: "筛选列已读取；默认全选，点击应用隐藏不匹配行",
      },
      status: "筛选：列 " +
      @xlsx_engine.MoCellAddress::new(1, column)
      .ref_name()
      .replace_all(old="1", new="") +
      " · " +
      values.length().to_string() +
      " 个唯一值",
      error: None,
    },
  }
}

///|
fn Model::sheet_m5_select_filter_column(self : Model, column : Int32) -> Model {
  let state = self.sheet_state
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "没有可筛选的 XLSX", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  if state.m5.filter_first_row < 1 ||
    state.m5.filter_last_row <= state.m5.filter_first_row {
    return {
      ..self,
      kind: MoSheet,
      sheet_state: {
        ..state,
        m5: {
          ..state.m5,
          filter_status: "请先选择包含表头和数据行的矩形区域",
        },
        status: "筛选范围无效",
        error: Some("filter range is invalid"),
      },
    }
  }
  let column = @sheet_renderer.clamp_i32(
    column,
    state.m5.filter_first_col,
    state.m5.filter_last_col,
  )
  let values = workbook.filter_values(
    state.active_sheet,
    state.m5.filter_first_row,
    column,
    state.m5.filter_first_row + 1,
    state.m5.filter_last_row,
  ) catch {
    error =>
      return invalid_sheet_state(
        self,
        "筛选唯一值读取失败",
        error.to_string(),
      )
  }
  let allowed : Array[String] = []
  for value in values {
    allowed.push(value.display_text)
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..state,
      m5: {
        ..state.m5,
        filter_column: column,
        filter_values: values,
        filter_allowed: allowed,
        filter_state: empty_filter_state(),
        filter_status: "切换筛选列后已清除旧筛选；默认全选",
      },
      status: "筛选列 " +
      @xlsx_engine.MoCellAddress::new(1, column)
      .ref_name()
      .replace_all(old="1", new="") +
      " · 默认全选",
      error: None,
    },
  }
}

///|
fn sheet_m5_recompute_filter(state : SheetState) -> SheetState {
  let workbook = match state.workbook {
    None => return state
    Some(workbook) => workbook
  }
  if !state.m5.filter_state.active {
    return state
  }
  let filter = workbook.build_filter_state(
    state.active_sheet,
    state.m5.filter_state.header_row,
    state.m5.filter_state.column,
    state.m5.filter_first_row + 1,
    state.m5.filter_last_row,
    state.m5.filter_allowed,
  ) catch {
    error =>
      return {
        ..state,
        m5: {
          ..state.m5,
          filter_state: empty_filter_state(),
          filter_status: "筛选视图已清除：" + error.to_string(),
        },
        status: "筛选视图已清除",
        error: Some(error.to_string()),
      }
  }
  {
    ..state,
    m5: {
      ..state.m5,
      filter_state: filter,
      filter_status: "筛选进行中 · 隐藏 " +
      filter.hidden_rows.length().to_string() +
      " 行",
    },
    status: "筛选：列 " +
    @xlsx_engine.MoCellAddress::new(1, filter.column)
    .ref_name()
    .replace_all(old="1", new="") +
    " · 隐藏 " +
    filter.hidden_rows.length().to_string() +
    " 行",
    error: None,
  }
}

///|
fn Model::sheet_m5_apply_filter(self : Model) -> Model {
  let state = self.sheet_state
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "没有可筛选的 XLSX", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  if state.m5.filter_last_row <= state.m5.filter_first_row {
    return invalid_sheet_state(
      self, "筛选范围无效", "filter range needs a header and at least one data row",
    )
  }
  let filter = workbook.build_filter_state(
    state.active_sheet,
    state.m5.filter_first_row,
    state.m5.filter_column,
    state.m5.filter_first_row + 1,
    state.m5.filter_last_row,
    state.m5.filter_allowed,
  ) catch {
    error =>
      return invalid_sheet_state(self, "应用筛选失败", error.to_string())
  }
  let mut next = state
  if filter.hidden_rows.contains(next.selected_row) {
    next = select_sheet_state_target(
      state,
      state.m5.filter_first_row,
      state.selected_col,
      false,
    )
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..next,
      m5: {
        ..next.m5,
        filter_state: filter,
        filter_status: "筛选进行中 · 隐藏 " +
        filter.hidden_rows.length().to_string() +
        " 行",
      },
      status: "筛选已应用：列 " +
      @xlsx_engine.MoCellAddress::new(1, filter.column)
      .ref_name()
      .replace_all(old="1", new="") +
      " · 隐藏 " +
      filter.hidden_rows.length().to_string() +
      " 行（视图状态，不写文档）",
      error: None,
    },
  }
}

///|
fn Model::sheet_m5_toggle_filter_value(self : Model, value : String) -> Model {
  let state = self.sheet_state
  let allowed = state.m5.filter_allowed.copy()
  let next_allowed : Array[String] = []
  let mut removed = false
  for item in allowed {
    if item == value {
      removed = true
    } else {
      next_allowed.push(item)
    }
  }
  if !removed {
    next_allowed.push(value)
  }
  let mut next : SheetState = {
    ..state,
    m5: { ..state.m5, filter_allowed: next_allowed, },
  }
  if state.m5.filter_state.active {
    next = sheet_m5_recompute_filter(next)
    if next.m5.filter_state.active &&
      next.m5.filter_state.hidden_rows.contains(next.selected_row) {
      next = select_sheet_state_target(
        next,
        next.m5.filter_first_row,
        next.selected_col,
        false,
      )
    }
  } else {
    next = {
      ..next,
      status: "筛选值已勾选/取消；点击应用生效",
      error: None,
    }
  }
  { ..self, kind: MoSheet, sheet_state: next, }
}

///|
fn Model::sheet_m5_select_all_filter_values(self : Model) -> Model {
  let state = self.sheet_state
  let allowed : Array[String] = []
  for value in state.m5.filter_values {
    allowed.push(value.display_text)
  }
  let mut next : SheetState = {
    ..state,
    m5: {
      ..state.m5,
      filter_allowed: allowed,
      filter_status: "已全选；应用后不隐藏数据行",
    },
    status: "筛选值已全选",
    error: None,
  }
  if state.m5.filter_state.active {
    next = sheet_m5_recompute_filter(next)
  }
  { ..self, kind: MoSheet, sheet_state: next, }
}

///|
fn Model::sheet_m5_clear_filter(self : Model) -> Model {
  let state = self.sheet_state
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..state,
      m5: {
        ..state.m5,
        filter_state: empty_filter_state(),
        filter_status: "筛选已清除；所有行恢复可见",
      },
      status: "筛选已清除，所有行恢复可见（文档、dirty、undo 未变）",
      error: None,
    },
  }
}

///|
pub fn Model::sheet_m5_find_open(self : Model) -> Bool {
  self.sheet_state.m5.find_open
}

///|
pub fn Model::sheet_m5_find_status(self : Model) -> String {
  self.sheet_state.m5.find_status
}

///|
pub fn Model::sheet_m5_find_count(self : Model) -> Int32 {
  self.sheet_state.m5.find_count
}

///|
pub fn Model::sheet_m5_find_results(
  self : Model,
) -> Array[@xlsx_engine.MoFindResult] {
  self.sheet_state.m5.find_results
}

///|
pub fn Model::sheet_m5_replace_count(self : Model) -> Int32 {
  self.sheet_state.m5.replace_count
}

///|
pub fn Model::sheet_m5_find_index(self : Model) -> Int32 {
  self.sheet_state.m5.find_index
}

///|
pub fn Model::sheet_m5_sort_status(self : Model) -> String {
  self.sheet_state.m5.sort_status
}

///|
pub fn Model::sheet_m5_sort_key_col(self : Model) -> Int32 {
  self.sheet_state.m5.sort_key_col
}

///|
pub fn Model::sheet_m5_diagnostic(self : Model) -> String? {
  self.sheet_state.m5.diagnostic
}

///|
pub fn Model::sheet_m5_sort_open(self : Model) -> Bool {
  self.sheet_state.m5.sort_open
}

///|
pub fn Model::sheet_m5_filter_open(self : Model) -> Bool {
  self.sheet_state.m5.filter_open
}

///|
pub fn Model::sheet_m5_filter_state(self : Model) -> @xlsx_engine.MoFilterState {
  self.sheet_state.m5.filter_state
}

///|
pub fn Model::sheet_m5_filter_values(
  self : Model,
) -> Array[@xlsx_engine.MoFilterValue] {
  self.sheet_state.m5.filter_values
}

///|
pub fn Model::sheet_m5_filter_allowed(self : Model) -> Array[String] {
  self.sheet_state.m5.filter_allowed
}

///|
pub fn Model::sheet_m5_filter_status(self : Model) -> String {
  self.sheet_state.m5.filter_status
}

///|
pub fn Model::sheet_m5_row_hidden(self : Model, row : Int32) -> Bool {
  sheet_m5_row_hidden(self.sheet_state.m5, row)
}

///|
pub fn Model::sheet_m5_summary(self : Model) -> String {
  let m5 = self.sheet_state.m5
  let find = if m5.find_count > 0 {
    "查找 " +
    m5.find_count.to_string() +
    " · 替换 " +
    m5.replace_count.to_string()
  } else {
    "查找 0 · 替换 " + m5.replace_count.to_string()
  }
  let sort = if m5.sort_status == "排序未执行" {
    "排序 未执行"
  } else {
    m5.sort_status
  }
  let filter = if m5.filter_state.active {
    "筛选 进行中 · 隐藏 " +
    m5.filter_state.hidden_rows.length().to_string() +
    " 行"
  } else {
    "筛选 未应用"
  }
  find + " · " + sort + " · " + filter
}

///|
fn sheet_m5_option_button(
  label : String,
  message : Msg,
  active : Bool,
  width : Double,
) -> @moui.View[Msg] {
  action_button(
    label,
    message,
    width,
    variant=if active {
      @views.ButtonVariant::Primary
    } else {
      @views.ButtonVariant::Outline
    },
  )
}

///|
fn sheet_m5_find_row(model : Model, width : Double) -> @moui.View[Msg] {
  let m5 = model.sheet_state.m5
  let find_width = 176.0
  @views.wrap(
    [
      @views.text(
        "查找",
        role=@views.TextRole::Overline,
        width=38.0,
        height=26.0,
        align=@core.TextAlign::TextStart,
      ).foreground(@core.Color::rgba(r=0.16, g=0.38, b=0.62)),
      @views.text_field(
        m5.find_query,
        on_input=text => SheetFindQueryChanged(text),
        key="mooffice-sheet-m5-find-query",
        placeholder="查找内容",
        variant=@views.TextFieldVariant::Outline,
        width=find_width,
        height=30.0,
      ),
      @views.text_field(
        m5.find_replacement,
        on_input=text => SheetReplaceDraftChanged(text),
        key="mooffice-sheet-m5-replace-query",
        placeholder="替换为",
        variant=@views.TextFieldVariant::Outline,
        width=find_width,
        height=30.0,
      ),
      sheet_m5_option_button(
        "Aa 大小写",
        SheetToggleFindMatchCase,
        m5.find_match_case,
        82.0,
      ),
      sheet_m5_option_button(
        "整格",
        SheetToggleFindWholeCell,
        m5.find_whole_cell,
        52.0,
      ),
      sheet_m5_option_button(
        "含公式",
        SheetToggleFindIncludeFormulas,
        m5.find_include_formulas,
        66.0,
      ),
      sheet_m5_option_button(
        if m5.find_scope_selection {
          "范围：选区"
        } else {
          "范围：当前表"
        },
        SheetToggleFindScope,
        m5.find_scope_selection,
        94.0,
      ),
      action_button("下一处", SheetFindNext, 58.0),
      action_button("上一处", SheetFindPrevious, 58.0),
      action_button("替换当前", SheetReplaceCurrent, 70.0),
      action_button("全部替换", SheetReplaceAll, 70.0),
      if width >= 1400.0 {
        @views.text(
          m5.find_status +
          (if m5.find_count > 0 {
            " · " + m5.find_count.to_string() + " 处"
          } else {
            ""
          }),
          role=@views.TextRole::Caption,
          width=330.0,
          height=26.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(ui_text_muted())
      } else {
        @views.text("", role=@views.TextRole::Caption, width=0.0, height=0.0)
      },
    ],
    spacing=4.0,
    row_spacing=4.0,
    width=(width - 16.0).max(200.0),
  )
}

///|
fn sheet_m5_sort_key_picker(model : Model) -> @moui.View[Msg] {
  let m5 = model.sheet_state.m5
  let (_, first_col, _, last_col) = sheet_selection_bounds(model.sheet_state)
  let items : Array[@views.PickerItem] = []
  let mut col = first_col
  while col <= last_col {
    let label = @xlsx_engine.MoCellAddress::new(1, col)
      .ref_name()
      .replace_all(old="1", new="")
    items.push(@views.picker_item(col.to_string(), "键列 " + label + " ▾"))
    col = col + 1
  }
  @views.container(
    @views.picker(
      items,
      selected=m5.sort_key_col.to_string(),
      on_select=fn(id) {
        let column = Some(@string.parse_int(id)) catch { _ => None }
        SheetSortKeyChanged(
          match column {
            Some(value) => value
            None => m5.sort_key_col
          },
        )
      },
      expanded=m5.sort_picker_open,
      on_expanded_change=fn(open) { SheetSortPickerExpanded(open) },
      placeholder="键列",
      disabled=!m5.sort_open || items.length() == 0,
      max_height=180.0,
    ),
    width=112.0,
    height=30.0,
  )
}

///|
fn sheet_m5_sort_row(model : Model, width : Double) -> @moui.View[Msg] {
  let m5 = model.sheet_state.m5
  let key_label = @xlsx_engine.MoCellAddress::new(1, m5.sort_key_col)
    .ref_name()
    .replace_all(old="1", new="")
  @views.wrap(
    [
      @views.text(
        "排序",
        role=@views.TextRole::Overline,
        width=38.0,
        height=26.0,
        align=@core.TextAlign::TextStart,
      ).foreground(@core.Color::rgba(r=0.46, g=0.30, b=0.12)),
      sheet_m5_option_button(
        if m5.sort_has_header {
          "有表头"
        } else {
          "无表头"
        },
        SheetToggleSortHeader,
        m5.sort_has_header,
        62.0,
      ),
      sheet_m5_option_button(
        "升序",
        SheetSortAscending,
        m5.sort_ascending,
        50.0,
      ),
      sheet_m5_option_button(
        "降序",
        SheetSortDescending,
        !m5.sort_ascending,
        50.0,
      ),
      sheet_m5_sort_key_picker(model),
      action_button("按列 " + key_label + " 排序", SheetApplySort, 104.0),
      if width >= 1400.0 {
        @views.text(
          m5.sort_status +
          " · 数值→文本→布尔→空白（升序），空白降序在前，同值保持原序",
          role=@views.TextRole::Caption,
          width=520.0,
          height=26.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(ui_text_muted())
      } else {
        @views.text("", role=@views.TextRole::Caption, width=0.0, height=0.0)
      },
    ],
    spacing=4.0,
    row_spacing=4.0,
    width=(width - 16.0).max(200.0),
  )
}

///|
fn sheet_m5_filter_picker(model : Model) -> @moui.View[Msg] {
  let m5 = model.sheet_state.m5
  let items : Array[@views.PickerItem] = []
  let mut col = m5.filter_first_col
  while col <= m5.filter_last_col {
    let label = @xlsx_engine.MoCellAddress::new(1, col)
      .ref_name()
      .replace_all(old="1", new="")
    items.push(@views.picker_item(col.to_string(), "列 " + label + " ▾"))
    col = col + 1
  }
  @views.container(
    @views.picker(
      items,
      selected=m5.filter_column.to_string(),
      on_select=fn(id) {
        let column = Some(@string.parse_int(id)) catch { _ => None }
        SheetFilterColumnChanged(
          match column {
            Some(value) => value
            None => 1
          },
        )
      },
      expanded=m5.filter_picker_open,
      on_expanded_change=fn(open) { SheetFilterPickerExpanded(open) },
      placeholder="筛选列",
      disabled=!m5.filter_open || items.length() == 0,
      max_height=180.0,
    ),
    width=118.0,
    height=30.0,
  )
}

///|
fn sheet_m5_filter_row(model : Model, width : Double) -> @moui.View[Msg] {
  let m5 = model.sheet_state.m5
  let children : Array[@moui.View[Msg]] = [
    @views.text(
      "筛选",
      role=@views.TextRole::Overline,
      width=38.0,
      height=26.0,
      align=@core.TextAlign::TextStart,
    ).foreground(@core.Color::rgba(r=0.18, g=0.48, b=0.42)),
    sheet_m5_filter_picker(model),
    action_button("全选", SheetSelectAllFilterValues, 48.0),
    action_button("应用", SheetApplyFilter, 48.0),
    action_button("清除筛选", SheetClearFilter, 72.0),
    if width >= 1000.0 {
      @views.text(
        m5.filter_status +
        (if m5.filter_state.active {
          " · 状态=进行中 · 隐藏 " +
          m5.filter_state.hidden_rows.length().to_string() +
          " 行"
        } else {
          " · 状态=未应用"
        }),
        role=@views.TextRole::Caption,
        width=250.0,
        height=26.0,
        align=@core.TextAlign::TextStart,
        ellipsis=true,
      ).foreground(ui_text_muted())
    } else {
      @views.text("", role=@views.TextRole::Caption, width=0.0, height=0.0)
    },
  ]
  for value in m5.filter_values {
    let allowed = m5.filter_allowed.contains(value.display_text)
    children.push(
      sheet_m5_option_button(
        value.display_text + " (" + value.unique_count.to_string() + ")",
        SheetToggleFilterValue(value.display_text),
        allowed,
        84.0,
      ),
    )
  }
  @views.wrap(
    children,
    spacing=4.0,
    row_spacing=4.0,
    width=(width - 16.0).max(200.0),
  )
}

///|
fn sheet_m5_bar(model : Model, width : Double) -> @moui.View[Msg] {
  let has_sheet = model.sheet_state.workbook is Some(_)
  let m5 = model.sheet_state.m5
  @views.container(
    @views.row(
      [
        @views.text(
          "查找视图",
          role=@views.TextRole::Overline,
          width=52.0,
          height=26.0,
          align=@core.TextAlign::TextStart,
        ).foreground(ui_text_muted()),
        action_button(
          if m5.find_open {
            "收起查找"
          } else {
            "查找替换"
          },
          SheetToggleFindPanel(!m5.find_open),
          76.0,
          enabled=has_sheet,
        ),
        action_button(
          if m5.sort_open {
            "收起排序"
          } else {
            "排序"
          },
          SheetToggleSortPanel(!m5.sort_open),
          68.0,
          enabled=has_sheet,
        ),
        action_button(
          if m5.filter_open {
            "收起筛选"
          } else {
            "筛选"
          },
          SheetToggleFilterPanel(!m5.filter_open),
          68.0,
          enabled=has_sheet,
        ),
        if width >= 1000.0 {
          @views.text(
            model.sheet_m5_summary(),
            role=@views.TextRole::Caption,
            width=(width - 560.0).max(160.0),
            height=26.0,
            align=@core.TextAlign::TextStart,
            ellipsis=true,
          ).foreground(ui_text_muted())
        } else {
          @views.text("", role=@views.TextRole::Caption, width=0.0, height=0.0)
        },
      ],
      spacing=4.0,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=ui_secondary_toolbar_height(),
    background=ui_surface_alt(),
    border=Some(ui_border_style()),
    padding=4.0,
  )
}

///|
fn sheet_m5_panel(model : Model, width : Double) -> @moui.View[Msg] {
  let m5 = model.sheet_state.m5
  let children : Array[@moui.View[Msg]] = []
  if m5.find_open {
    children.push(sheet_m5_find_row(model, width))
  }
  if m5.sort_open {
    children.push(sheet_m5_sort_row(model, width))
  }
  if m5.filter_open {
    children.push(sheet_m5_filter_row(model, width))
  }
  @views.container(
    @views.column(children, spacing=3.0, align=@views.CrossAlign::Stretch),
    width~,
    background=ui_surface(),
    border=Some(ui_border_style()),
    padding=4.0,
  )
}
