///|
#cfg(target="native")
fn sheet_m5_test_model() -> @app.Model {
  let bytes = @xlsx_engine.sheet_m5_fixture_bytes() catch {
    error => abort("M5 fixture bytes failed: " + error.to_string())
  }
  @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m5.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
fn sheet_m5_reopen(bytes : FixedArray[Byte]) -> @app.Model {
  @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m5.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
fn sheet_m5_key(
  key : String,
  shift : Bool,
  control : Bool,
) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift,
    control,
    alt: false,
    meta: false,
  }
}

///|
#cfg(target="native")
fn sheet_m5_cell(
  model : @app.Model,
  row : Int32,
  col : Int32,
) -> @xlsx_engine.MoCell {
  match model.sheet_cell(model.active_sheet_index(), row, col) {
    Some(cell) => cell
    None =>
      abort("M5 cell missing at " + row.to_string() + "," + col.to_string())
  }
}

///|
#cfg(target="native")
fn sheet_m5_select_rect(
  model : @app.Model,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> @app.Model {
  let mut current = @app.update(model, @app.SelectCell(last_row, last_col))
  let mut up = last_row
  while up > first_row {
    current = @app.update(
      current,
      @app.SheetKey(sheet_m5_key("ArrowUp", true, false)),
    )
    up = up - 1
  }
  let mut left = last_col
  while left > first_col {
    current = @app.update(
      current,
      @app.SheetKey(sheet_m5_key("ArrowLeft", true, false)),
    )
    left = left - 1
  }
  current
}

///|
#cfg(target="native")
fn sheet_m5_find_query(
  model : @app.Model,
  query : String,
  replacement : String,
) -> @app.Model {
  let model = @app.update(model, @app.SheetFindQueryChanged(query))
  @app.update(model, @app.SheetReplaceDraftChanged(replacement))
}

///|
#cfg(target="native")
test "M5 app fixture opens active M5 sheet and default controls are closed" {
  let model = sheet_m5_test_model()
  inspect(model.document_kind() == @app.MoSheet, content="true")
  inspect(model.sheet_count(), content="6")
  inspect(model.active_sheet_index(), content="5")
  inspect(model.sheet_names()[5], content="M5 查找排序筛选")
  inspect(model.sheet_m5_find_open(), content="false")
  inspect(model.sheet_m5_sort_open(), content="false")
  inspect(model.sheet_m5_filter_open(), content="false")
  inspect(model.sheet_m5_filter_state().active, content="false")
  inspect(model.sheet_m5_find_count(), content="0")
  inspect(model.sheet_m5_replace_count(), content="0")
  inspect(model.sheet_m5_row_hidden(2), content="false")
}

///|
#cfg(target="native")
test "M5 app find next previous wrap case whole and formula text" {
  let model = sheet_m5_test_model()
  let opened = @app.update(model, @app.SheetToggleFindPanel(true))
  inspect(opened.sheet_m5_find_open(), content="true")
  let cjk = sheet_m5_find_query(opened, "苹果派", "")
  let first = @app.update(cjk, @app.SheetFindNext)
  inspect(first.selected_cell().ref_name(), content="F5")
  inspect(first.sheet_m5_find_count(), content="2")
  let second = @app.update(first, @app.SheetFindNext)
  inspect(second.selected_cell().ref_name(), content="F6")
  let wrapped = @app.update(second, @app.SheetFindNext)
  inspect(wrapped.selected_cell().ref_name(), content="F5")
  let previous = @app.update(wrapped, @app.SheetFindPrevious)
  inspect(previous.selected_cell().ref_name(), content="F6")

  let insensitive = @app.update(
    @app.update(cjk, @app.SheetToggleFindMatchCase),
    @app.SheetFindQueryChanged("APPLE"),
  )
  let first_apple = @app.update(insensitive, @app.SheetFindNext)
  inspect(first_apple.selected_cell().ref_name(), content="F4")
  inspect(first_apple.sheet_m5_find_count(), content="2")
  let second_apple = @app.update(first_apple, @app.SheetFindNext)
  inspect(second_apple.selected_cell().ref_name(), content="G4")

  let whole = @app.update(
    @app.update(cjk, @app.SheetToggleFindWholeCell),
    @app.SheetFindQueryChanged("苹果派"),
  )
  let whole_hit = @app.update(whole, @app.SheetFindNext)
  inspect(whole_hit.selected_cell().ref_name(), content="F5")
  inspect(whole_hit.sheet_m5_find_count(), content="2")

  let formula = @app.update(
    @app.update(cjk, @app.SheetToggleFindIncludeFormulas),
    @app.SheetFindQueryChanged("UPPER"),
  )
  let formula_hit = @app.update(formula, @app.SheetFindNext)
  inspect(formula_hit.selected_cell().ref_name(), content="H6")
  inspect(formula_hit.sheet_m5_find_count(), content="1")
  inspect(formula_hit.sheet_m5_find_status().contains("公式"), content="true")
  inspect(formula_hit.sheet_m5_find_results()[0].is_formula, content="true")

  let closed = @app.update(formula_hit, @app.SheetToggleFindPanel(false))
  inspect(closed.sheet_m5_find_open(), content="false")
  let shortcut = @app.update(
    closed,
    @app.SheetKey(sheet_m5_key("f", false, true)),
  )
  inspect(shortcut.sheet_m5_find_open(), content="true")
}

///|
#cfg(target="native")
test "M5 app find scope uses selection or current sheet" {
  let model = @app.update(sheet_m5_test_model(), @app.SheetToggleFindMatchCase)
  let selected = sheet_m5_select_rect(model, 1, 6, 2, 6)
  let scoped = @app.update(selected, @app.SheetToggleFindScope)
  let query = sheet_m5_find_query(scoped, "Alpha", "")
  let hit = @app.update(query, @app.SheetFindNext)
  inspect(hit.selected_cell().ref_name(), content="F2")
  inspect(hit.sheet_m5_find_count(), content="1")

  let unscoped = @app.update(hit, @app.SheetToggleFindScope)
  let next = @app.update(unscoped, @app.SheetFindNext)
  inspect(next.sheet_m5_find_count(), content="3")
  inspect(next.selected_cell().ref_name(), content="F3")
}

///|
#cfg(target="native")
test "M5 app replace current all numeric formula and undo redo" {
  let model = sheet_m5_test_model()
  let cjk = sheet_m5_find_query(model, "苹果派", "橘子")
  let replaced = @app.update(cjk, @app.SheetReplaceAll)
  inspect(replaced.sheet_m5_replace_count(), content="2")
  inspect(replaced.history_length(), content="1")
  inspect(replaced.is_dirty(), content="true")
  inspect(sheet_m5_cell(replaced, 5, 6).formatted_display, content="橘子")
  inspect(sheet_m5_cell(replaced, 6, 6).formatted_display, content="橘子")
  let undone = @app.update(replaced, @app.Undo)
  inspect(sheet_m5_cell(undone, 5, 6).formatted_display, content="苹果派")
  inspect(undone.history_length(), content="0")
  let redone = @app.update(undone, @app.Redo)
  inspect(sheet_m5_cell(redone, 5, 6).formatted_display, content="橘子")

  let no_match = sheet_m5_find_query(redone, "不存在", "无关")
  let no_op = @app.update(no_match, @app.SheetReplaceAll)
  inspect(no_op.history_length() == redone.history_length(), content="true")

  let b2 = @app.update(redone, @app.SelectCell(2, 2))
  let before_style = b2.sheet_cell_style(2, 2).unwrap()
  let numeric_query = @app.update(
    @app.update(
      @app.update(
        sheet_m5_find_query(b2, "30.00", "45.5"),
        @app.SheetToggleFindWholeCell,
      ),
      @app.SheetFindQueryChanged("30.00"),
    ),
    @app.SheetReplaceCurrent,
  )
  inspect(numeric_query.history_length(), content="2")
  let b2_cell = sheet_m5_cell(numeric_query, 2, 2)
  inspect(b2_cell.kind == @xlsx_engine.Number, content="true")
  inspect(b2_cell.formatted_display, content="45.50")
  inspect(b2_cell.style.style_id == before_style.style_id, content="true")
  inspect(
    b2_cell.style.number_format_kind == before_style.number_format_kind,
    content="true",
  )

  let h6 = @app.update(numeric_query, @app.SelectCell(6, 8))
  let formula_mode = @app.update(h6, @app.SheetToggleFindIncludeFormulas)
  let bad_formula = @app.update(
    @app.update(
      @app.update(
        sheet_m5_find_query(formula_mode, "=UPPER(F2)", "LOWER(F2)"),
        @app.SheetToggleFindWholeCell,
      ),
      @app.SheetFindQueryChanged("=UPPER(F2)"),
    ),
    @app.SheetReplaceCurrent,
  )
  inspect(
    sheet_m5_cell(bad_formula, 6, 8).formula == Some("UPPER(F2)"),
    content="true",
  )
  inspect(h6.history_length(), content="2")
  inspect(formula_mode.history_length(), content="2")
  inspect(
    bad_formula.sheet_m5_find_status().contains("未执行"),
    content="true",
  )
  inspect(bad_formula.history_length(), content="2")
  inspect(bad_formula.sheet_error_contains("公式"), content="true")

  let good_formula = @app.update(
    @app.update(
      @app.update(bad_formula, @app.SheetReplaceDraftChanged("=LOWER(F2)")),
      @app.SheetReplaceCurrent,
    ),
    @app.Undo,
  )
  inspect(good_formula.sheet_error_contains("公式"), content="false")
  let formula_cell = sheet_m5_cell(good_formula, 6, 8)
  inspect(formula_cell.formula == Some("UPPER(F2)"), content="true")

  let final_model = @app.update(
    @app.update(good_formula, @app.SheetReplaceDraftChanged("=LOWER(F2)")),
    @app.SheetReplaceCurrent,
  )
  let final_formula = sheet_m5_cell(final_model, 6, 8)
  inspect(final_formula.formula == Some("LOWER(F2)"), content="true")
  inspect(final_formula.formatted_display, content="alpha")
}

///|
#cfg(target="native")
test "M5 app sort ascending descending styles rejection and undo" {
  let model = sheet_m5_test_model()
  let selected = sheet_m5_select_rect(model, 1, 1, 5, 4)
  inspect(selected.sheet_selection_address(), content="A1:D5")
  inspect(selected.sheet_selection_size(), content="5×4")
  let opened = @app.update(selected, @app.SheetToggleSortPanel(true))
  let keyed = @app.update(opened, @app.SheetSortKeyChanged(2))
  let sorted = @app.update(keyed, @app.SheetApplySort)
  inspect(sorted.sheet_m5_sort_open(), content="true")
  inspect(sorted.history_length(), content="1")
  inspect(sorted.is_dirty(), content="true")
  inspect(sheet_m5_cell(sorted, 1, 2).formatted_display, content="数量")
  inspect(sheet_m5_cell(sorted, 2, 1).formatted_display, content="华南")
  inspect(sheet_m5_cell(sorted, 2, 2).formatted_display, content="10.00")
  inspect(sheet_m5_cell(sorted, 3, 2).formatted_display, content="10.00")
  inspect(sheet_m5_cell(sorted, 4, 2).formatted_display, content="30.00")
  inspect(
    sheet_m5_cell(sorted, 5, 2).value == @xlsx_engine.MoValueEmpty,
    content="true",
  )
  inspect(sheet_m5_cell(sorted, 2, 4).formatted_display, content="低")
  inspect(sheet_m5_cell(sorted, 5, 4).formatted_display, content="中")
  inspect(
    sheet_m5_cell(sorted, 5, 2).style.number_format_kind == @xlsx_engine.Fixed2,
    content="true",
  )
  inspect(sorted.sheet_m5_sort_key_col(), content="2")
  inspect(sorted.sheet_m5_sort_status().contains("升序"), content="true")
  let undone = @app.update(sorted, @app.Undo)
  inspect(sheet_m5_cell(undone, 2, 2).formatted_display, content="30.00")
  let redone = @app.update(undone, @app.Redo)
  inspect(sheet_m5_cell(redone, 2, 2).formatted_display, content="10.00")

  let desc_selected = sheet_m5_select_rect(redone, 1, 1, 5, 4)
  let descending = @app.update(
    @app.update(desc_selected, @app.SheetSortKeyChanged(2)),
    @app.SheetSortDescending,
  )
  let desc_sorted = @app.update(descending, @app.SheetApplySort)
  inspect(desc_sorted.sheet_selection_address(), content="A1:D5")
  inspect(desc_sorted.sheet_m5_sort_status().contains("降序"), content="true")
  inspect(sheet_m5_cell(desc_sorted, 2, 2).formatted_display, content="")
  inspect(sheet_m5_cell(desc_sorted, 3, 2).formatted_display, content="30.00")
  inspect(sheet_m5_cell(desc_sorted, 4, 2).formatted_display, content="10.00")
  inspect(sheet_m5_cell(desc_sorted, 5, 2).formatted_display, content="10.00")
  inspect(desc_sorted.history_length(), content="2")

  let formula_range = sheet_m5_select_rect(desc_sorted, 1, 7, 6, 8)
  let formula_rejected = @app.update(
    @app.update(formula_range, @app.SheetSortKeyChanged(7)),
    @app.SheetApplySort,
  )
  inspect(formula_rejected.sheet_error_contains("公式"), content="true")
  inspect(
    formula_rejected.history_length() == desc_sorted.history_length(),
    content="true",
  )
  inspect(
    sheet_m5_cell(formula_rejected, 6, 8).formula == Some("UPPER(F2)"),
    content="true",
  )

  let single_column = sheet_m5_select_rect(formula_rejected, 1, 1, 5, 1)
  let bad_range = @app.update(
    @app.update(single_column, @app.SheetSortKeyChanged(1)),
    @app.SheetApplySort,
  )
  inspect(bad_range.sheet_error_contains("2 行 2 列"), content="true")

  let m4 = @app.update(bad_range, @app.SelectSheet(4))
  let merged = sheet_m5_select_rect(m4, 1, 1, 3, 3)
  let merge_rejected = @app.update(
    @app.update(merged, @app.SheetSortKeyChanged(1)),
    @app.SheetApplySort,
  )
  inspect(merge_rejected.sheet_error_contains("合并"), content="true")
}

///|
#cfg(target="native")
test "M5 app sort history is bounded at 50 snapshots" {
  let model = sheet_m5_test_model()
  let selected = sheet_m5_select_rect(model, 1, 1, 5, 4)
  let keyed = @app.update(
    @app.update(selected, @app.SheetToggleSortPanel(true)),
    @app.SheetSortKeyChanged(2),
  )
  let mut current = keyed
  let mut index = 0
  while index < 55 {
    current = @app.update(
      current,
      if index % 2 == 0 {
        @app.SheetSortAscending
      } else {
        @app.SheetSortDescending
      },
    )
    current = @app.update(current, @app.SheetApplySort)
    index = index + 1
  }
  inspect(current.undo_length(), content="50")
  inspect(current.history_length(), content="50")
  inspect(sheet_m5_cell(current, 1, 2).formatted_display, content="数量")
}

///|
#cfg(target="native")
test "M5 app filter is view only hides rows and isolates selection" {
  let model = sheet_m5_test_model()
  let selected = sheet_m5_select_rect(model, 1, 1, 5, 4)
  let opened = @app.update(selected, @app.SheetToggleFilterPanel(true))
  inspect(opened.sheet_m5_filter_open(), content="true")
  inspect(opened.sheet_m5_filter_values().length(), content="4")
  inspect(opened.sheet_m5_filter_allowed().length(), content="4")
  let all_applied = @app.update(opened, @app.SheetApplyFilter)
  inspect(all_applied.sheet_m5_filter_state().active, content="true")
  inspect(all_applied.sheet_m5_filter_state().hidden_rows.length(), content="0")
  inspect(all_applied.history_length(), content="0")
  inspect(all_applied.is_dirty(), content="false")

  let only_south = @app.update(
    @app.update(
      @app.update(all_applied, @app.SheetToggleFilterValue("华东")),
      @app.SheetToggleFilterValue("华北"),
    ),
    @app.SheetToggleFilterValue("西南"),
  )
  inspect(only_south.sheet_m5_filter_allowed() == ["华南"], content="true")
  let filtered = @app.update(only_south, @app.SheetApplyFilter)
  inspect(filtered.sheet_m5_filter_state().matching_rows == [3], content="true")
  inspect(
    filtered.sheet_m5_filter_state().hidden_rows == [2, 4, 5],
    content="true",
  )
  inspect(filtered.sheet_m5_row_hidden(2), content="true")
  inspect(filtered.sheet_m5_row_hidden(3), content="false")
  inspect(filtered.sheet_m5_row_hidden(1), content="false")
  inspect(
    filtered.sheet_m5_filter_status().contains("隐藏 3 行"),
    content="true",
  )
  inspect(
    filtered.sheet_m5_summary().contains("筛选 进行中 · 隐藏 3 行"),
    content="true",
  )
  inspect(filtered.history_length(), content="0")
  inspect(filtered.is_dirty(), content="false")

  let hidden_selected = @app.update(filtered, @app.SelectCell(2, 1))
  inspect(hidden_selected.selected_cell().ref_name(), content="A3")
  let down = @app.update(
    hidden_selected,
    @app.SheetKey(sheet_m5_key("ArrowDown", false, false)),
  )
  inspect(down.selected_cell().ref_name(), content="A6")
  let header = @app.update(filtered, @app.SelectCell(1, 1))
  let header_down = @app.update(
    header,
    @app.SheetKey(sheet_m5_key("ArrowDown", false, false)),
  )
  inspect(header_down.selected_cell().ref_name(), content="A3")

  let hidden_hit = @app.update(
    @app.update(filtered, @app.SheetFindQueryChanged("华东")),
    @app.SheetFindNext,
  )
  inspect(hidden_hit.selected_cell().ref_name(), content="A2")
  inspect(hidden_hit.sheet_m5_filter_state().active, content="false")
  inspect(
    hidden_hit.sheet_m5_filter_status().contains("清除"),
    content="true",
  )
  inspect(hidden_hit.history_length(), content="0")

  let cleared = @app.update(filtered, @app.SheetClearFilter)
  inspect(cleared.sheet_m5_filter_state().active, content="false")
  inspect(cleared.sheet_m5_filter_state().hidden_rows.length(), content="0")
  inspect(cleared.history_length(), content="0")
  inspect(cleared.is_dirty(), content="false")
}

///|
#cfg(target="native")
test "M5 app replace refreshes active filter without stale hidden rows" {
  let selected = sheet_m5_select_rect(sheet_m5_test_model(), 1, 1, 5, 4)
  let filtered = @app.update(
    @app.update(
      @app.update(
        @app.update(
          @app.update(
            @app.update(selected, @app.SheetToggleFilterPanel(true)),
            @app.SheetFilterColumnChanged(1),
          ),
          @app.SheetToggleFilterValue("华东"),
        ),
        @app.SheetToggleFilterValue("华北"),
      ),
      @app.SheetToggleFilterValue("西南"),
    ),
    @app.SheetApplyFilter,
  )
  inspect(filtered.sheet_m5_filter_state().matching_rows == [3], content="true")
  inspect(
    filtered.sheet_m5_filter_state().hidden_rows == [2, 4, 5],
    content="true",
  )
  inspect(filtered.history_length(), content="0")

  let target = @app.update(filtered, @app.SelectCell(3, 1))
  let replaced = @app.update(
    sheet_m5_find_query(target, "华南", "南方"),
    @app.SheetReplaceCurrent,
  )
  inspect(replaced.history_length(), content="1")
  inspect(replaced.is_dirty(), content="true")
  inspect(replaced.sheet_m5_filter_state().matching_rows.length(), content="0")
  inspect(
    replaced.sheet_m5_filter_state().hidden_rows == [2, 3, 4, 5],
    content="true",
  )
  inspect(replaced.selected_cell().ref_name(), content="A1")
  inspect(
    replaced.sheet_m5_filter_status().contains("隐藏 4 行"),
    content="true",
  )
  inspect(sheet_m5_cell(replaced, 3, 1).formatted_display, content="南方")
}

///|
#cfg(target="native")
test "M5 app sort and find still work while filtered and sheet switch clears" {
  let model = sheet_m5_test_model()
  let selected = sheet_m5_select_rect(model, 1, 1, 5, 4)
  let filtered = @app.update(
    @app.update(
      @app.update(
        @app.update(selected, @app.SheetToggleFilterPanel(true)),
        @app.SheetFilterColumnChanged(2),
      ),
      @app.SheetToggleFilterValue("30.00"),
    ),
    @app.SheetToggleFilterValue("（空白）"),
  )
  let filtered = @app.update(filtered, @app.SheetApplyFilter)
  inspect(
    filtered.sheet_m5_filter_state().hidden_rows == [2, 4],
    content="true",
  )
  let sorted = @app.update(
    @app.update(
      @app.update(filtered, @app.SheetToggleSortPanel(true)),
      @app.SheetSortKeyChanged(2),
    ),
    @app.SheetApplySort,
  )
  inspect(sorted.history_length(), content="1")
  inspect(sorted.sheet_m5_filter_state().active, content="true")
  inspect(sorted.sheet_m5_filter_state().hidden_rows.length(), content="2")
  let clear_after_sort = @app.update(sorted, @app.SheetClearFilter)
  inspect(clear_after_sort.history_length(), content="1")
  inspect(clear_after_sort.is_dirty(), content="true")

  let refiltered = @app.update(
    @app.update(selected, @app.SheetToggleFilterPanel(true)),
    @app.SheetApplyFilter,
  )
  inspect(refiltered.sheet_m5_filter_state().active, content="true")
  let switched = @app.update(refiltered, @app.SelectSheet(0))
  inspect(switched.sheet_m5_filter_state().active, content="false")
  inspect(switched.sheet_m5_filter_state().hidden_rows.length(), content="0")
}

///|
#cfg(target="native")
test "M5 app sort replace save reopen and M3 M4 regression" {
  let model = sheet_m5_test_model()
  let replaced = @app.update(
    sheet_m5_find_query(model, "苹果派", "橘子"),
    @app.SheetReplaceAll,
  )
  let range = sheet_m5_select_rect(replaced, 1, 1, 5, 4)
  let sorted = @app.update(
    @app.update(
      @app.update(range, @app.SheetToggleSortPanel(true)),
      @app.SheetSortKeyChanged(2),
    ),
    @app.SheetApplySort,
  )
  inspect(sorted.history_length(), content="2")
  inspect(sheet_m5_cell(sorted, 5, 6).formatted_display, content="橘子")
  inspect(sheet_m5_cell(sorted, 2, 1).formatted_display, content="华南")
  inspect(sheet_m5_cell(sorted, 2, 2).formatted_display, content="10.00")
  let filter_selection = sheet_m5_select_rect(sorted, 1, 1, 5, 4)
  let filtered = @app.update(
    @app.update(
      @app.update(
        @app.update(filter_selection, @app.SheetToggleFilterPanel(true)),
        @app.SheetFilterColumnChanged(2),
      ),
      @app.SheetToggleFilterValue("10.00"),
    ),
    @app.SheetApplyFilter,
  )
  inspect(filtered.sheet_m5_filter_state().active, content="true")
  inspect(filtered.history_length(), content="2")
  let (saved, bytes) = save_model_bytes(filtered)
  inspect(saved.is_dirty(), content="false")
  let reopened = sheet_m5_reopen(bytes)
  inspect(reopened.active_sheet_index(), content="5")
  inspect(reopened.sheet_m5_filter_state().active, content="false")
  inspect(sheet_m5_cell(reopened, 5, 6).formatted_display, content="橘子")
  inspect(sheet_m5_cell(reopened, 2, 2).formatted_display, content="10.00")
  inspect(
    sheet_m5_cell(reopened, 2, 2).style.number_format_kind ==
    @xlsx_engine.Fixed2,
    content="true",
  )
  inspect(reopened.sheet_merge_count(), content="0")
  let m4 = @app.update(reopened, @app.SelectSheet(4))
  inspect(m4.sheet_merge_count(), content="1")
  inspect(m4.sheet_validation_count(), content="3")
  inspect(m4.sheet_comment_count(), content="2")
  let m3 = @app.update(m4, @app.SelectSheet(3))
  inspect(m3.sheet_charts().length(), content="3")
  inspect(m3.sheet_conditional_formats().length(), content="4")
  inspect(m3.sheet_freeze_panes().frozen_rows, content="1")
  inspect(m3.sheet_freeze_panes().frozen_cols, content="1")
}

///|
#cfg(target="native")
test "M5 app preserves MoSlide default and three tab switching" {
  let model = @app.Model::new()
  inspect(model.document_kind() == @app.MoSlide, content="true")
  let sheet = @app.update(model, @app.SwitchDocument(@app.MoSheet))
  inspect(sheet.document_kind() == @app.MoSheet, content="true")
  let write = @app.update(sheet, @app.SwitchDocument(@app.MoWrite))
  inspect(write.document_kind() == @app.MoWrite, content="true")
  let slide = @app.update(write, @app.SwitchDocument(@app.MoSlide))
  inspect(slide.document_kind() == @app.MoSlide, content="true")
  inspect(slide.slide_count() > 0, content="true")
}
