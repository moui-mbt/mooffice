///|
#cfg(target="native")
fn sheet_m4_fixture_model() -> @app.Model {
  let bytes = @xlsx_engine.sheet_m4_fixture_bytes() catch {
    error => abort("M4 fixture bytes failed: " + error.to_string())
  }
  @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m4.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
fn sheet_m4_reopen(bytes : FixedArray[Byte]) -> @app.Model {
  @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m4.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
fn sheet_m4_cell(
  model : @app.Model,
  row : Int32,
  col : Int32,
) -> @xlsx_engine.MoCell {
  match model.sheet_cell(4, row, col) {
    Some(cell) => cell
    None =>
      abort("M4 cell missing at " + row.to_string() + "," + col.to_string())
  }
}

///|
#cfg(target="native")
fn sheet_m4_key(key : String, shift : Bool) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift,
    control: false,
    alt: false,
    meta: false,
  }
}

///|
#cfg(target="native")
fn sheet_m4_pointer(
  x : Double,
  y : Double,
  phase : @core.PointerPhase,
) -> @app.SheetPointerInput {
  {
    x,
    y,
    width: 900.0,
    height: 520.0,
    phase,
    wheel_x: 0.0,
    wheel_y: 0.0,
    control: false,
    shift: false,
  }
}

///|
#cfg(target="native")
fn sheet_m4_click(model : @app.Model, x : Double, y : Double) -> @app.Model {
  let down = @app.update(
    model,
    @app.SheetPointer(sheet_m4_pointer(x, y, @core.Down)),
  )
  @app.update(down, @app.SheetPointer(sheet_m4_pointer(x, y, @core.Up)))
}

///|
#cfg(target="native")
fn sheet_m4_select_range(
  model : @app.Model,
  row : Int32,
  col : Int32,
  right_steps : Int32,
  down_steps : Int32,
) -> @app.Model {
  let mut current = @app.update(model, @app.SelectCell(row, col))
  for _ in 0..<right_steps {
    current = @app.update(
      current,
      @app.SheetKey(sheet_m4_key("ArrowRight", true)),
    )
  }
  for _ in 0..<down_steps {
    current = @app.update(
      current,
      @app.SheetKey(sheet_m4_key("ArrowDown", true)),
    )
  }
  current
}

///|
#cfg(target="native")
fn sheet_m4_set_text(model : @app.Model, text : String) -> @app.Model {
  let editing = @app.update(model, @app.StartCellEdit)
  let typed = @app.update(editing, @app.CellDraftChanged(text))
  @app.update(typed, @app.CommitCell)
}

///|
#cfg(target="native")
fn sheet_m4_merged(model : @app.Model, address : String) -> Bool {
  for range in model.sheet_merged_cells() {
    if range.address() == address {
      return true
    }
  }
  false
}

///|
#cfg(target="native")
fn sheet_m4_merged_origin(model : @app.Model, address : String) -> String? {
  for range in model.sheet_merged_cells() {
    if range.address() == address {
      return range.origin_text
    }
  }
  None
}

///|
#cfg(target="native")
test "MoSheet M4 fixture exposes merges validations comments and M3 state" {
  let model = sheet_m4_fixture_model()
  inspect(model.document_kind() == @app.MoSheet, content="true")
  inspect(model.sheet_count(), content="5")
  inspect(model.active_sheet_index(), content="4")
  inspect(model.sheet_names()[4], content="M4 合并验证批注")
  inspect(model.sheet_merge_count(), content="1")
  let merged = model.sheet_merged_cells()[0]
  inspect(merged.address(), content="A1:C1")
  inspect(
    merged.origin_text == Some("MoOffice MoSheet M4 合并标题（CJK）"),
    content="true",
  )
  inspect(model.sheet_validation_count(), content="3")
  inspect(model.sheet_comment_count(), content="2")
  inspect(model.sheet_m4_diagnostics().length(), content="0")

  let b4 = @app.update(model, @app.SelectCell(4, 2))
  let status = b4.sheet_selected_validation().unwrap()
  inspect(status.is_list(), content="true")
  inspect(
    status.items == ["未开始", "进行中", "已完成"],
    content="true",
  )
  inspect(status.allow_blank, content="true")
  let e4 = @app.update(model, @app.SelectCell(4, 5))
  let unsupported = e4.sheet_selected_validation().unwrap()
  inspect(
    unsupported.kind == @xlsx_engine.DataValidationUnsupported,
    content="true",
  )
  inspect(unsupported.has_diagnostic(), content="true")

  let a4 = @app.update(model, @app.SelectCell(4, 1))
  let east = a4.sheet_selected_comment().unwrap()
  inspect(east.author, content="wzzc-dev")
  inspect(east.text.contains("下周复核库存"), content="true")
  let c4 = @app.update(model, @app.SelectCell(4, 3))
  let reviewer = c4.sheet_selected_comment().unwrap()
  inspect(reviewer.author, content="reviewer")
  inspect(reviewer.text.contains("round-trip"), content="true")

  let m3 = @app.update(model, @app.SelectSheet(3))
  inspect(m3.sheet_names()[3], content="M3 图表与条件格式")
  inspect(m3.sheet_charts().length(), content="3")
  inspect(m3.sheet_conditional_formats().length(), content="4")
  let freeze = m3.sheet_freeze_panes()
  inspect(freeze.frozen_rows, content="1")
  inspect(freeze.frozen_cols, content="1")
  inspect(m3.sheet_merge_count(), content="0")
}

///|
#cfg(target="native")
test "MoSheet M4 pointer hit maps to the covered merge cell" {
  let bytes = @xlsx_engine.sheet_m4_fixture_bytes() catch {
    error => abort(error.to_string())
  }
  let workbook = @xlsx_engine.MoWorkbook::load(bytes) catch {
    error => abort(error.to_string())
  }
  let sheet = workbook.sheet_at(4) catch { error => abort(error.to_string()) }
  let metrics = @sheet_renderer.SheetMetrics::new(sheet, 1.0)
  let viewport = @sheet_renderer.GridViewport::new(900.0, 520.0)
  let hit = @sheet_renderer.hit_test_cell_frozen(
    metrics, viewport, sheet, 366.0, 48.0,
  )
  inspect(hit.unwrap().ref_name(), content="C1")
  let model = sheet_m4_fixture_model()
  let down = @app.update(
    model,
    @app.SheetPointer(sheet_m4_pointer(366.0, 48.0, @core.Down)),
  )
  inspect(down.sheet_selection_address(), content="A1:C1")
}

///|
#cfg(target="native")
test "MoSheet M4 click inside merge selects the rectangle and edits origin" {
  let model = sheet_m4_fixture_model()
  // C1 is a covered cell inside A1:C1. A single click selects the whole merge.
  let clicked = sheet_m4_click(model, 366.0, 48.0)
  inspect(clicked.selected_cell().ref_name(), content="A1")
  inspect(clicked.sheet_selection_address(), content="A1:C1")
  inspect(clicked.sheet_selection_size(), content="1×3")
  let editing = @app.update(clicked, @app.StartCellEdit)
  inspect(editing.sheet_is_editing(), content="true")
  inspect(editing.sheet_state_status_contains("A1"), content="true")
  let canceled = @app.update(editing, @app.CancelCellEdit)
  inspect(canceled.sheet_is_editing(), content="false")
  inspect(canceled.sheet_selection_address(), content="A1")
}

///|
#cfg(target="native")
test "MoSheet M4 merge rejects single cell conflict and non-empty covered data" {
  let model = sheet_m4_fixture_model()
  let single = @app.update(model, @app.SelectCell(2, 2))
  let rejected_single = @app.update(single, @app.SheetMergeCells)
  inspect(rejected_single.sheet_merge_count(), content="1")
  inspect(rejected_single.history_length(), content="0")
  inspect(
    rejected_single.sheet_error_contains("单个单元格"),
    content="true",
  )

  let conflict = @app.update(model, @app.SelectCell(1, 1))
  inspect(conflict.sheet_selection_address(), content="A1:C1")
  let rejected_conflict = @app.update(conflict, @app.SheetMergeCells)
  inspect(rejected_conflict.sheet_merge_count(), content="1")
  inspect(rejected_conflict.history_length(), content="0")
  inspect(rejected_conflict.sheet_error_contains("A1:C1"), content="true")
  inspect(
    rejected_conflict.sheet_error_contains("嵌套合并"),
    content="true",
  )

  let nonempty = sheet_m4_select_range(model, 3, 1, 2, 1)
  inspect(nonempty.sheet_selection_address(), content="A3:C4")
  let rejected_nonempty = @app.update(nonempty, @app.SheetMergeCells)
  inspect(rejected_nonempty.sheet_merge_count(), content="1")
  inspect(rejected_nonempty.history_length(), content="0")
  inspect(
    rejected_nonempty.sheet_error_contains("请先清空"),
    content="true",
  )
}

///|
#cfg(target="native")
test "MoSheet M4 merge unmerge undo redo and save reopen retain origin text" {
  let model = sheet_m4_fixture_model()
  let at_a11 = @app.update(model, @app.SelectCell(11, 1))
  let typed = sheet_m4_set_text(at_a11, "M4 新合并标题")
  inspect(typed.history_length(), content="1")
  let range = sheet_m4_select_range(typed, 11, 1, 2, 0)
  inspect(range.sheet_selection_address(), content="A11:C11")
  let merged = @app.update(range, @app.SheetMergeCells)
  inspect(merged.sheet_merge_count(), content="2")
  inspect(merged.history_length(), content="2")
  inspect(merged.is_dirty(), content="true")
  inspect(sheet_m4_merged(merged, "A11:C11"), content="true")
  inspect(
    sheet_m4_merged_origin(merged, "A11:C11") == Some("M4 新合并标题"),
    content="true",
  )
  inspect(merged.sheet_cell(4, 11, 2) is None, content="true")

  let undone_merge = @app.update(merged, @app.Undo)
  inspect(undone_merge.sheet_merge_count(), content="1")
  inspect(sheet_m4_merged(undone_merge, "A11:C11"), content="false")
  inspect(
    sheet_m4_cell(undone_merge, 11, 1).display,
    content="M4 新合并标题",
  )
  let undone_text = @app.update(undone_merge, @app.Undo)
  inspect(undone_text.sheet_cell(4, 11, 1) is None, content="true")
  let redone_text = @app.update(undone_text, @app.Redo)
  inspect(
    sheet_m4_cell(redone_text, 11, 1).display,
    content="M4 新合并标题",
  )
  let redone_merge = @app.update(redone_text, @app.Redo)
  inspect(redone_merge.sheet_merge_count(), content="2")

  let (saved, bytes) = save_model_bytes(redone_merge)
  inspect(saved.is_dirty(), content="false")
  let reopened = sheet_m4_reopen(bytes)
  inspect(reopened.sheet_merge_count(), content="2")
  inspect(sheet_m4_merged(reopened, "A11:C11"), content="true")
  inspect(
    sheet_m4_merged_origin(reopened, "A11:C11") == Some("M4 新合并标题"),
    content="true",
  )
  inspect(reopened.sheet_cell(4, 11, 2) is None, content="true")

  let unmerged = @app.update(reopened, @app.SelectCell(11, 2))
  inspect(unmerged.sheet_selection_address(), content="A11:C11")
  let cleared = @app.update(unmerged, @app.SheetUnmergeCells)
  inspect(cleared.sheet_merge_count(), content="1")
  inspect(sheet_m4_merged(cleared, "A11:C11"), content="false")
  inspect(cleared.history_length(), content="1")
  let undo_unmerge = @app.update(cleared, @app.Undo)
  inspect(undo_unmerge.sheet_merge_count(), content="2")
  let redo_unmerge = @app.update(undo_unmerge, @app.Redo)
  inspect(redo_unmerge.sheet_merge_count(), content="1")
}

///|
#cfg(target="native")
test "MoSheet M4 merge preserves M3 chart CF and freeze through round-trip" {
  let model = @app.update(sheet_m4_fixture_model(), @app.SelectSheet(3))
  let chart_count = model.sheet_charts().length()
  let anchors : Array[String] = []
  for chart in model.sheet_charts() {
    anchors.push(chart.anchor_ref())
  }
  let cf_count = model.sheet_conditional_formats().length()
  let freeze = model.sheet_freeze_panes()
  let at_a20 = @app.update(model, @app.SelectCell(20, 1))
  let typed = sheet_m4_set_text(at_a20, "M3 合并共存")
  let range = sheet_m4_select_range(typed, 20, 1, 2, 0)
  let merged = @app.update(range, @app.SheetMergeCells)
  inspect(merged.sheet_merge_count(), content="1")
  inspect(merged.history_length(), content="2")
  inspect(merged.sheet_charts().length(), content=chart_count.to_string())
  inspect(
    merged.sheet_conditional_formats().length(),
    content=cf_count.to_string(),
  )
  inspect(merged.sheet_freeze_panes().frozen_rows, content="1")
  inspect(merged.sheet_freeze_panes().frozen_cols, content="1")

  let (saved, bytes) = save_model_bytes(merged)
  inspect(saved.is_dirty(), content="false")
  let reopened = sheet_m4_reopen(bytes)
  inspect(reopened.active_sheet_index(), content="3")
  inspect(sheet_m4_merged(reopened, "A20:C20"), content="true")
  inspect(
    sheet_m4_merged_origin(reopened, "A20:C20") == Some("M3 合并共存"),
    content="true",
  )
  inspect(reopened.sheet_charts().length(), content=chart_count.to_string())
  for chart_index, chart in reopened.sheet_charts() {
    inspect(chart.anchor_ref(), content=anchors[chart_index])
  }
  inspect(
    reopened.sheet_conditional_formats().length(),
    content=cf_count.to_string(),
  )
  let reopened_freeze = reopened.sheet_freeze_panes()
  inspect(reopened_freeze.frozen_rows, content=freeze.frozen_rows.to_string())
  inspect(reopened_freeze.frozen_cols, content=freeze.frozen_cols.to_string())
}

///|
#cfg(target="native")
test "MoSheet M4 list validation apply parse clear and unsupported preservation" {
  let model = sheet_m4_fixture_model()
  let target = @app.update(model, @app.SelectCell(9, 4))
  let drafted = @app.update(
    target,
    @app.SheetValidationItemsDraftChanged("甲, 乙，丙"),
  )
  let toggled = @app.update(drafted, @app.SheetToggleValidationAllowBlank)
  inspect(toggled.sheet_validation_allow_blank(), content="false")
  let applied = @app.update(toggled, @app.SheetApplyListValidation)
  inspect(applied.sheet_validation_count(), content="4")
  inspect(applied.history_length(), content="1")
  let applied_rule = applied.sheet_selected_validation().unwrap()
  inspect(applied_rule.is_list(), content="true")
  inspect(applied_rule.items == ["甲", "乙", "丙"], content="true")
  inspect(applied_rule.allow_blank, content="false")
  inspect(applied_rule.show_drop_down, content="false")
  inspect(applied_rule.range_address(), content="D9")

  let history_before_duplicate = applied.history_length()
  let duplicate = @app.update(
    @app.update(applied, @app.SheetValidationItemsDraftChanged("甲, 甲")),
    @app.SheetApplyListValidation,
  )
  inspect(
    duplicate.history_length(),
    content=history_before_duplicate.to_string(),
  )
  inspect(duplicate.sheet_error_contains("重复"), content="true")
  let empty = @app.update(
    @app.update(applied, @app.SheetValidationItemsDraftChanged("")),
    @app.SheetApplyListValidation,
  )
  inspect(empty.sheet_validation_count(), content="4")
  inspect(empty.sheet_state_status_contains("不能为空"), content="true")

  let fresh_clear = sheet_m4_fixture_model()
  let b4_range = sheet_m4_select_range(fresh_clear, 4, 2, 0, 2)
  inspect(b4_range.sheet_selection_address(), content="B4:B6")
  let cleared = @app.update(b4_range, @app.SheetClearListValidation)
  inspect(cleared.sheet_validation_count(), content="2")
  inspect(cleared.sheet_selected_validation() is None, content="true")
  inspect(cleared.history_length(), content="1")
  let b4 = @app.update(cleared, @app.SelectCell(4, 2))
  inspect(b4.sheet_selected_validation() is None, content="true")
  let d4 = @app.update(cleared, @app.SelectCell(4, 4))
  inspect(
    d4.sheet_selected_validation().unwrap().items == ["是", "否"],
    content="true",
  )
  let e4 = @app.update(cleared, @app.SelectCell(4, 5))
  inspect(
    e4.sheet_selected_validation().unwrap().kind ==
    @xlsx_engine.DataValidationUnsupported,
    content="true",
  )

  let unsupported_clear = @app.update(e4, @app.SheetClearListValidation)
  inspect(unsupported_clear.sheet_validation_count(), content="2")
  inspect(unsupported_clear.history_length(), content="1")
  inspect(
    unsupported_clear.sheet_error_contains("为保留原始规则"),
    content="true",
  )
}

///|
#cfg(target="native")
test "MoSheet M4 cell commit rejects non-list values and honors allow_blank" {
  let model = sheet_m4_fixture_model()
  let b4 = @app.update(model, @app.SelectCell(4, 2))
  let editing = @app.update(b4, @app.StartCellEdit)
  let invalid = @app.update(
    @app.update(editing, @app.CellDraftChanged("未知状态")),
    @app.CommitCell,
  )
  inspect(invalid.sheet_is_editing(), content="true")
  inspect(invalid.history_length(), content="0")
  inspect(sheet_m4_cell(invalid, 4, 2).display, content="进行中")
  inspect(invalid.sheet_error_contains("值必须在列表中"), content="true")
  let accepted = @app.update(
    @app.update(invalid, @app.CellDraftChanged("未开始")),
    @app.CommitCell,
  )
  inspect(accepted.sheet_is_editing(), content="false")
  inspect(sheet_m4_cell(accepted, 4, 2).display, content="未开始")
  inspect(accepted.history_length(), content="1")

  let d9 = @app.update(model, @app.SelectCell(9, 4))
  let strict = @app.update(
    @app.update(
      @app.update(d9, @app.SheetValidationItemsDraftChanged("是, 否")),
      @app.SheetToggleValidationAllowBlank,
    ),
    @app.SheetApplyListValidation,
  )
  inspect(strict.sheet_validation_allow_blank(), content="false")
  let empty_rejected = @app.update(
    @app.update(strict, @app.StartCellEdit),
    @app.CommitCell,
  )
  inspect(empty_rejected.history_length(), content="1")
  inspect(empty_rejected.sheet_is_editing(), content="true")
  inspect(
    empty_rejected.sheet_error_contains("不允许空值"),
    content="true",
  )

  let d10 = @app.update(model, @app.SelectCell(10, 4))
  let relaxed = @app.update(
    @app.update(d10, @app.SheetValidationItemsDraftChanged("是, 否")),
    @app.SheetApplyListValidation,
  )
  inspect(relaxed.sheet_validation_allow_blank(), content="true")
  let empty_accepted = @app.update(
    @app.update(relaxed, @app.StartCellEdit),
    @app.CommitCell,
  )
  inspect(empty_accepted.history_length(), content="2")
  inspect(empty_accepted.sheet_is_editing(), content="false")

  let j1 = @app.update(model, @app.SelectCell(1, 10))
  let formula_target = @app.update(
    @app.update(
      j1,
      @app.SheetValidationItemsDraftChanged("进行中, 未开始"),
    ),
    @app.SheetApplyListValidation,
  )
  let formula_cell = @app.update(
    @app.update(
      @app.update(formula_target, @app.StartCellEdit),
      @app.CellDraftChanged("=\"进行中\""),
    ),
    @app.CommitCell,
  )
  let displayed = sheet_m4_cell(formula_cell, 1, 10)
  inspect(displayed.display, content="进行中")
  inspect(displayed.formatted_display, content="进行中")
  inspect(formula_cell.history_length(), content="2")
}

///|
#cfg(target="native")
test "MoSheet M4 comments read add edit delete covered origin and round-trip" {
  let model = sheet_m4_fixture_model()
  let at_g7 = @app.update(model, @app.SelectCell(7, 7))
  let added = @app.update(
    @app.update(
      at_g7,
      @app.SheetCommentTextDraftChanged("新批注\n第二段"),
    ),
    @app.SheetAddComment,
  )
  inspect(added.sheet_comment_count(), content="3")
  inspect(added.history_length(), content="1")
  inspect(added.sheet_comment_author_draft(), content="wzzc-dev")
  inspect(
    added.sheet_selected_comment().unwrap().text.contains("第二段"),
    content="true",
  )
  let edited = @app.update(
    @app.update(added, @app.SheetCommentTextDraftChanged("已更新批注")),
    @app.SheetReplaceComment,
  )
  inspect(edited.sheet_comment_count(), content="3")
  inspect(edited.history_length(), content="2")
  inspect(
    edited.sheet_selected_comment().unwrap().text,
    content="已更新批注",
  )

  let (saved, bytes) = save_model_bytes(edited)
  inspect(saved.is_dirty(), content="false")
  let reopened = sheet_m4_reopen(bytes)
  let reopened_g7 = @app.update(reopened, @app.SelectCell(7, 7))
  let comment = reopened_g7.sheet_selected_comment().unwrap()
  inspect(comment.author, content="wzzc-dev")
  inspect(comment.text, content="已更新批注")
  inspect(reopened_g7.sheet_comment_count(), content="3")

  let deleted = @app.update(reopened_g7, @app.SheetDeleteComment)
  inspect(deleted.sheet_comment_count(), content="2")
  inspect(deleted.sheet_selected_comment() is None, content="true")
  inspect(deleted.history_length(), content="1")

  let at_g8 = @app.update(deleted, @app.SelectCell(8, 7))
  let empty = @app.update(
    @app.update(at_g8, @app.SheetCommentTextDraftChanged("   ")),
    @app.SheetAddComment,
  )
  inspect(empty.sheet_comment_count(), content="2")
  inspect(empty.history_length(), content="1")
  inspect(empty.sheet_error_contains("不能为空"), content="true")

  let at_a4 = @app.update(deleted, @app.SelectCell(4, 1))
  let duplicate = @app.update(
    @app.update(at_a4, @app.SheetCommentTextDraftChanged("重复批注")),
    @app.SheetAddComment,
  )
  inspect(duplicate.sheet_comment_count(), content="2")
  inspect(duplicate.history_length(), content="1")
  inspect(duplicate.sheet_error_contains("已有批注"), content="true")

  let fresh_cover = sheet_m4_fixture_model()
  let at_b1 = @app.update(fresh_cover, @app.SelectCell(1, 2))
  inspect(at_b1.sheet_selection_address(), content="A1:C1")
  let covered_added = @app.update(
    @app.update(at_b1, @app.SheetCommentTextDraftChanged("合并区域批注")),
    @app.SheetAddComment,
  )
  inspect(covered_added.sheet_comment_count(), content="3")
  inspect(
    covered_added.sheet_selected_comment().unwrap().anchor_ref(),
    content="A1",
  )
  let at_c1 = @app.update(covered_added, @app.SelectCell(1, 3))
  inspect(
    at_c1.sheet_selected_comment().unwrap().text,
    content="合并区域批注",
  )
  let covered_deleted = @app.update(at_c1, @app.SheetDeleteComment)
  inspect(covered_deleted.sheet_comment_count(), content="2")
}

///|
#cfg(target="native")
test "MoSheet M4 mutations each use one snapshot and history is bounded at 50" {
  let model = sheet_m4_fixture_model()
  let merge_range = sheet_m4_select_range(model, 12, 1, 2, 0)
  let merge_once = @app.update(merge_range, @app.SheetMergeCells)
  inspect(merge_once.history_length(), content="1")
  let unmerge_once = @app.update(
    @app.update(merge_once, @app.SelectCell(12, 2)),
    @app.SheetUnmergeCells,
  )
  inspect(unmerge_once.history_length(), content="2")

  let validation_target = @app.update(unmerge_once, @app.SelectCell(12, 5))
  let validation_once = @app.update(
    @app.update(
      validation_target,
      @app.SheetValidationItemsDraftChanged("甲, 乙"),
    ),
    @app.SheetApplyListValidation,
  )
  inspect(validation_once.history_length(), content="3")
  let comment_once = @app.update(
    @app.update(
      @app.update(validation_once, @app.SelectCell(12, 7)),
      @app.SheetCommentTextDraftChanged("一步批注"),
    ),
    @app.SheetAddComment,
  )
  inspect(comment_once.history_length(), content="4")

  let mut current = sheet_m4_fixture_model()
  for index in 0..<55 {
    let selected = @app.update(current, @app.SelectCell(30 + index, 6))
    let drafted = @app.update(
      selected,
      @app.SheetValidationItemsDraftChanged("值" + index.to_string()),
    )
    current = @app.update(drafted, @app.SheetApplyListValidation)
  }
  inspect(current.undo_length(), content="50")
  inspect(current.redo_length(), content="0")
  let undo_one = @app.update(current, @app.Undo)
  inspect(undo_one.sheet_validation_count(), content="57")
  inspect(undo_one.redo_length(), content="1")
  let redo_one = @app.update(undo_one, @app.Redo)
  inspect(redo_one.sheet_validation_count(), content="58")
}
