///|
fn m4_test_table(model : @app.Model) -> @engine.MoTable raise {
  let shape = match model.selected_shape() {
    Some(shape) => shape
    None => fail("no shape selected")
  }
  match shape.table {
    Some(table) => table
    None => fail("selected shape is not a table")
  }
}

///|
fn m4_test_table_at(
  slide : @engine.MoSlide,
  shape_id : Int32,
) -> @engine.MoTable raise {
  let shape = match shape_by_id(slide, shape_id) {
    Some(shape) => shape
    None => fail("table shape missing: " + shape_id.to_string())
  }
  match shape.table {
    Some(table) => table
    None => fail("table DTO missing: " + shape_id.to_string())
  }
}

///|
fn m4_test_reopen(model : @app.Model) -> @engine.PptxDocument raise {
  let (_, bytes) = save_model_bytes(model)
  @engine.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
}

///|
fn m4_test_table_only_bytes() -> FixedArray[Byte] raise {
  let base = @engine.demo_non_chart_bytes() catch {
    error => fail("non-chart demo failed: " + error.to_string())
  }
  let document = @engine.PptxDocument::load(base) catch {
    error => fail("load failed: " + error.to_string())
  }
  let frame : @engine.MoFrame = {
    x_emu: 1000000L,
    y_emu: 1200000L,
    cx_emu: 3000000L,
    cy_emu: 1200000L,
    rotation_deg: 0.0,
    flip_h: false,
    flip_v: false,
  }
  let (with_table, _table_id) = document.insert_table(0, 2, 2, frame) catch {
    error => fail("insert table failed: " + error.to_string())
  }
  with_table.save() catch {
    error => fail("save failed: " + error.to_string())
  }
}

///|
test "M4 insert table is real centered selected undoable and round-trips" {
  let model = @app.Model::new()
  let before = match model.current_slide() {
    Some(slide) => slide
    None => fail("demo slide missing")
  }
  let inserted = @app.update(model, @app.InsertTable)
  let table_id = match inserted.selected_shape_id() {
    Some(id) => id
    None => fail("inserted table was not selected")
  }
  inspect(table_id == 9, content="false")
  inspect(inserted.table_inspector_open_value(), content="true")
  inspect(inserted.selected_table_cell_value() == Some((0, 0)), content="true")
  inspect(inserted.undo_length(), content="1")
  inspect(inserted.is_dirty(), content="true")
  let slide = match inserted.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after insert")
  }
  inspect(
    slide.shapes.length(),
    content=(before.shapes.length() + 1).to_string(),
  )
  let shape = match shape_by_id(slide, table_id) {
    Some(shape) => shape
    None => fail("inserted table shape missing")
  }
  inspect(shape.kind == @engine.Table, content="true")
  let table = match shape.table {
    Some(table) => table
    None => fail("inserted table DTO missing")
  }
  inspect(table.rows, content="3")
  inspect(table.cols, content="3")
  inspect(table.cells.length(), content="9")
  inspect(table.row_heights_emu.length(), content="3")
  inspect(table.col_widths_emu.length(), content="3")
  inspect(table.has_merges(), content="false")
  let document = match inserted.document_opt() {
    Some(document) => document
    None => fail("document missing after insert")
  }
  inspect(
    shape.frame.x_emu + shape.frame.cx_emu / 2L,
    content=(document.slide_width_emu() / 2L).to_string(),
  )
  inspect(
    shape.frame.y_emu + shape.frame.cy_emu / 2L,
    content=(document.slide_height_emu() / 2L).to_string(),
  )

  let undone = @app.update(inserted, @app.Undo)
  let undone_slide = match undone.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after undo")
  }
  inspect(
    undone_slide.shapes.length(),
    content=before.shapes.length().to_string(),
  )
  inspect(shape_by_id(undone_slide, table_id) is None, content="true")
  let redone = @app.update(undone, @app.Redo)
  let redone_slide = match redone.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after redo")
  }
  let redone_table = m4_test_table_at(redone_slide, table_id)
  inspect(redone_table.rows, content="3")
  inspect(redone_table.cols, content="3")

  let reopened = m4_test_reopen(redone)
  let reopened_slide = reopened.slide_at(0) catch {
    error => fail(error.to_string())
  }
  let reopened_table = m4_test_table_at(reopened_slide, table_id)
  let reopened_shape = match shape_by_id(reopened_slide, table_id) {
    Some(shape) => shape
    None => fail("reopened table shape missing")
  }
  inspect(reopened_table.rows, content="3")
  inspect(reopened_table.cols, content="3")
  inspect(reopened_table.cells.length(), content="9")
  inspect(reopened_table.row_heights_emu.length(), content="3")
  inspect(reopened_table.col_widths_emu.length(), content="3")
  inspect(reopened_shape.frame.x_emu == shape.frame.x_emu, content="true")
  inspect(reopened_shape.frame.y_emu == shape.frame.y_emu, content="true")
  inspect(reopened_shape.frame.cx_emu == shape.frame.cx_emu, content="true")
  inspect(reopened_shape.frame.cy_emu == shape.frame.cy_emu, content="true")
}

///|
test "M4 cell edit keeps CJK paragraphs, commits before save, and clears" {
  let inserted = @app.update(@app.Model::new(), @app.InsertTable)
  let table_id = match inserted.selected_shape_id() {
    Some(id) => id
    None => fail("table not selected")
  }
  let selected = @app.update(inserted, @app.SelectTableCell(1, 1))
  inspect(selected.selected_table_cell_value() == Some((1, 1)), content="true")
  let editing = @app.update(selected, @app.StartTableCellEdit)
  inspect(editing.table_cell_edit_open(), content="true")
  inspect(editing.table_cell_draft_value(), content="")
  let typed = @app.update(editing, @app.TableCellDraftChanged("你好\n世界"))
  let committed = @app.update(typed, @app.CommitTableCell)
  inspect(committed.table_cell_edit_open(), content="false")
  let table = m4_test_table(committed)
  let cell = match table.cell_at(1, 1) {
    Some(cell) => cell
    None => fail("edited cell missing")
  }
  inspect(cell.text, content="你好\n世界")
  inspect(cell.paragraphs.length(), content="2")
  inspect(cell.paragraphs[0].plain_text(), content="你好")
  inspect(cell.paragraphs[1].plain_text(), content="世界")

  let undone = @app.update(committed, @app.Undo)
  let undone_table = m4_test_table(undone)
  let undone_cell = match undone_table.cell_at(1, 1) {
    Some(cell) => cell
    None => fail("undone cell missing")
  }
  inspect(undone_cell.text, content="")
  let redone = @app.update(undone, @app.Redo)
  let redone_table = m4_test_table(redone)
  let redone_cell = match redone_table.cell_at(1, 1) {
    Some(cell) => cell
    None => fail("redone cell missing")
  }
  inspect(redone_cell.text, content="你好\n世界")

  let reopened = m4_test_reopen(redone)
  let slide = reopened.slide_at(0) catch { error => fail(error.to_string()) }
  let reopened_table = m4_test_table_at(slide, table_id)
  let reopened_cell = match reopened_table.cell_at(1, 1) {
    Some(cell) => cell
    None => fail("reopened cell missing")
  }
  inspect(reopened_cell.text, content="你好\n世界")
  inspect(reopened_cell.paragraphs.length(), content="2")

  let selecting = @app.update(redone, @app.SelectTableCell(0, 0))
  let saving = @app.update(selecting, @app.StartTableCellEdit)
  let draft = @app.update(saving, @app.TableCellDraftChanged("保存前提交"))
  let (saved_model, bytes) = save_model_bytes(draft)
  inspect(saved_model.table_cell_edit_open(), content="false")
  let saved = @engine.PptxDocument::load(bytes) catch {
    error => fail("saved reopen failed: " + error.to_string())
  }
  let saved_slide = saved.slide_at(0) catch { error => fail(error.to_string()) }
  let saved_table = m4_test_table_at(saved_slide, table_id)
  let saved_cell = match saved_table.cell_at(0, 0) {
    Some(cell) => cell
    None => fail("saved cell missing")
  }
  inspect(saved_cell.text, content="保存前提交")

  let clearing_select = @app.update(saved_model, @app.SelectTableCell(0, 0))
  let clearing_edit = @app.update(clearing_select, @app.StartTableCellEdit)
  let cleared_draft = @app.update(clearing_edit, @app.TableCellDraftChanged(""))
  let cleared = @app.update(cleared_draft, @app.CommitTableCell)
  let cleared_table = m4_test_table(cleared)
  let cleared_cell = match cleared_table.cell_at(0, 0) {
    Some(cell) => cell
    None => fail("cleared cell missing")
  }
  inspect(cleared_cell.text, content="")
  let cleared_reopen = m4_test_reopen(cleared)
  let cleared_slide = cleared_reopen.slide_at(0) catch {
    error => fail(error.to_string())
  }
  let cleared_reopened_table = m4_test_table_at(cleared_slide, table_id)
  let cleared_reopened_cell = match cleared_reopened_table.cell_at(0, 0) {
    Some(cell) => cell
    None => fail("cleared reopened cell missing")
  }
  inspect(cleared_reopened_cell.text, content="")
}

///|
test "M4 covered cells are read-only and merged tables reject row edits" {
  let model = @app.Model::new()
  let selected = click_shape(model, 0, 9)
  inspect(selected.selected_shape_id() == Some(9), content="true")
  let previous_cell = selected.selected_table_cell_value()
  let covered = @app.update(selected, @app.SelectTableCell(1, 2))
  inspect(covered.selected_table_cell_value() == previous_cell, content="true")
  match covered.error_value() {
    Some(_) =>
      inspect(covered.status_value().contains("只读"), content="true")
    None => fail("covered cell selection should report a diagnostic")
  }
  let origin = @app.update(selected, @app.SelectTableCell(1, 1))
  inspect(origin.selected_table_cell_value() == Some((1, 1)), content="true")
  let before_undo = origin.undo_length()
  let refused = @app.update(origin, @app.InsertTableRow)
  let refused_table = m4_test_table(refused)
  inspect(refused_table.rows, content="3")
  inspect(refused.undo_length() == before_undo, content="true")
  match refused.error_value() {
    Some(message) => inspect(message.contains("合并"), content="true")
    None => fail("merged table structural edit should report a diagnostic")
  }
}

///|
test "M4 row column and width edits update grid, undo redo, and round-trip" {
  let inserted = @app.update(@app.Model::new(), @app.InsertTable)
  let table_id = match inserted.selected_shape_id() {
    Some(id) => id
    None => fail("table not selected")
  }
  let selected = @app.update(inserted, @app.SelectTableCell(1, 1))
  let row_added = @app.update(selected, @app.InsertTableRow)
  let row_table = m4_test_table(row_added)
  inspect(row_table.rows, content="4")
  inspect(row_table.row_heights_emu.length(), content="4")
  inspect(row_table.cells.length(), content="12")
  inspect(row_added.selected_table_cell_value() == Some((2, 1)), content="true")
  let col_added = @app.update(row_added, @app.InsertTableColumn)
  let col_table = m4_test_table(col_added)
  inspect(col_table.cols, content="4")
  inspect(col_table.col_widths_emu.length(), content="4")
  inspect(col_table.cells.length(), content="16")
  inspect(col_added.selected_table_cell_value() == Some((2, 2)), content="true")
  for row in col_table.cells {
    inspect(row.row < 4, content="true")
  }
  let row_deleted = @app.update(col_added, @app.DeleteTableRow)
  let row_deleted_table = m4_test_table(row_deleted)
  inspect(row_deleted_table.rows, content="3")
  inspect(row_deleted_table.cells.length(), content="12")
  let col_deleted = @app.update(row_deleted, @app.DeleteTableColumn)
  let col_deleted_table = m4_test_table(col_deleted)
  inspect(col_deleted_table.cols, content="3")
  inspect(col_deleted_table.cells.length(), content="9")
  let undone = @app.update(col_deleted, @app.Undo)
  let undone_table = m4_test_table(undone)
  inspect(undone_table.cols, content="4")
  let redone = @app.update(undone, @app.Redo)
  let redone_table = m4_test_table(redone)
  inspect(redone_table.cols, content="3")
  let reselected = @app.update(redone, @app.SelectTableCell(1, 2))
  inspect(
    reselected.selected_table_cell_value() == Some((1, 2)),
    content="true",
  )

  let original_width = m4_test_table(reselected).col_widths_emu[2]
  let width_draft = @app.update(
    reselected,
    @app.TableColumnWidthDraftChanged("1234567"),
  )
  let width_applied = @app.update(width_draft, @app.ApplyTableColumnWidth)
  let width_table = m4_test_table(width_applied)
  inspect(width_table.col_widths_emu[2], content="1234567")
  let width_undone = @app.update(width_applied, @app.Undo)
  let width_undone_table = m4_test_table(width_undone)
  inspect(
    width_undone_table.col_widths_emu[2] == original_width,
    content="true",
  )
  let width_redone = @app.update(width_undone, @app.Redo)
  let width_redone_table = m4_test_table(width_redone)
  inspect(width_redone_table.col_widths_emu[2], content="1234567")
  let width_reselected = @app.update(width_redone, @app.SelectTableCell(1, 2))
  inspect(
    width_reselected.selected_table_cell_value() == Some((1, 2)),
    content="true",
  )
  let before_invalid = width_reselected.undo_length()
  let invalid_text = @app.update(
    width_reselected,
    @app.TableColumnWidthDraftChanged("abc"),
  )
  let invalid = @app.update(invalid_text, @app.ApplyTableColumnWidth)
  inspect(invalid.undo_length() == before_invalid, content="true")
  match invalid.error_value() {
    Some(_) => ()
    None => fail("invalid column width should be rejected")
  }

  let saved = m4_test_reopen(width_reselected)
  let slide = saved.slide_at(0) catch { error => fail(error.to_string()) }
  let saved_table = m4_test_table_at(slide, table_id)
  inspect(saved_table.rows, content="3")
  inspect(saved_table.cols, content="3")
  inspect(saved_table.col_widths_emu[2], content="1234567")
}

///|
test "M4 table refuses deleting the last row and column" {
  let inserted = @app.update(@app.Model::new(), @app.InsertTable)
  let selected = @app.update(inserted, @app.SelectTableCell(0, 0))
  let mut model = selected
  for _ in 0..<2 {
    model = @app.update(model, @app.DeleteTableRow)
  }
  let one_row = m4_test_table(model)
  inspect(one_row.rows, content="1")
  let before_row_refusal = model.undo_length()
  let row_refused = @app.update(model, @app.DeleteTableRow)
  let row_refused_table = m4_test_table(row_refused)
  inspect(row_refused_table.rows, content="1")
  inspect(row_refused.undo_length() == before_row_refusal, content="true")
  let mut model = row_refused
  for _ in 0..<2 {
    model = @app.update(model, @app.DeleteTableColumn)
  }
  let one_cell = m4_test_table(model)
  inspect(one_cell.cols, content="1")
  inspect(one_cell.rows, content="1")
  let before_col_refusal = model.undo_length()
  let col_refused = @app.update(model, @app.DeleteTableColumn)
  let col_refused_table = m4_test_table(col_refused)
  inspect(col_refused_table.cols, content="1")
  inspect(col_refused.undo_length() == before_col_refusal, content="true")
}

///|
test "M4 delete table removes animations, undo restores, duplicate keeps none" {
  let model = @app.Model::new()
  let selected = click_shape(model, 0, 9)
  let slide = match selected.current_slide() {
    Some(slide) => slide
    None => fail("slide missing")
  }
  inspect(slide.animations.length(), content="3")
  let deleted = @app.update(selected, @app.DeleteSelected)
  let deleted_slide = match deleted.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after delete")
  }
  inspect(shape_by_id(deleted_slide, 9) is None, content="true")
  inspect(deleted_slide.animations.length(), content="2")
  for animation in deleted_slide.animations {
    inspect(animation.target_shape_id == 9, content="false")
  }
  let restored = @app.update(deleted, @app.Undo)
  let restored_slide = match restored.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after undo")
  }
  let restored_table = m4_test_table_at(restored_slide, 9)
  inspect(restored_table.rows, content="3")
  inspect(restored_slide.animations.length(), content="3")
  let mut restored_target = false
  for animation in restored_slide.animations {
    if animation.target_shape_id == 9 {
      restored_target = true
    }
  }
  inspect(restored_target, content="true")

  let duplicate_source = click_shape(@app.Model::new(), 0, 9)
  let duplicated = @app.update(duplicate_source, @app.DuplicateShape)
  inspect(duplicated.error_value() is None, content="true")
  let duplicate_id = match duplicated.selected_shape_id() {
    Some(id) => id
    None => fail("duplicate table not selected")
  }
  inspect(duplicate_id == 9, content="false")
  let duplicate_slide = match duplicated.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after duplicate")
  }
  let duplicate_table = m4_test_table_at(duplicate_slide, duplicate_id)
  inspect(duplicate_table.rows, content="3")
  inspect(duplicate_table.cols, content="3")
  inspect(duplicate_slide.animations.length(), content="3")
  for animation in duplicate_slide.animations {
    inspect(animation.target_shape_id == duplicate_id, content="false")
  }
}

///|
test "M4 animation add remove order duration and save reopen stay typed" {
  let model = @app.Model::new()
  let selected = click_shape(model, 0, 4)
  let effect = @app.update(
    selected,
    @app.AnimationEffectChanged(
      @engine.MoAnimEffect::FlyIn(@engine.MoTransitionDirection::Left),
    ),
  )
  let start = @app.update(
    effect,
    @app.AnimationStartChanged(@engine.MoAnimStart::AfterPrevious),
  )
  let duration = @app.update(start, @app.AnimationDurationDraftChanged("1200"))
  let added = @app.update(duration, @app.AddAnimation)
  let slide = match added.current_slide() {
    Some(slide) => slide
    None => fail("slide missing")
  }
  inspect(slide.animations.length(), content="4")
  let added_animation = slide.animations[3]
  inspect(added_animation.step, content="3")
  inspect(added_animation.target_shape_id, content="4")
  inspect(
    added_animation.effect
    is @engine.MoAnimEffect::FlyIn(@engine.MoTransitionDirection::Left),
    content="true",
  )
  inspect(
    added_animation.start is @engine.MoAnimStart::AfterPrevious,
    content="true",
  )
  inspect(added_animation.duration_ms, content="1200")
  inspect(added.undo_length(), content="1")
  inspect(added.is_dirty(), content="true")

  let reopened = m4_test_reopen(added)
  let reopened_slide = reopened.slide_at(0) catch {
    error => fail(error.to_string())
  }
  inspect(reopened_slide.animations.length(), content="4")
  let reopened_ids = reopened_slide.animations
    .map(animation => animation.target_shape_id.to_string())
    .join(",")
  inspect(reopened_ids, content="2,9,3,4")
  inspect(reopened_slide.animations[0].target_shape_id, content="2")
  inspect(reopened_slide.animations[1].target_shape_id, content="9")
  inspect(reopened_slide.animations[2].target_shape_id, content="3")
  let reopened_added = reopened_slide.animations[3]
  inspect(reopened_added.step, content="3")
  inspect(reopened_added.target_shape_id, content="4")
  inspect(
    reopened_added.effect
    is @engine.MoAnimEffect::FlyIn(@engine.MoTransitionDirection::Left),
    content="true",
  )
  inspect(
    reopened_added.start is @engine.MoAnimStart::AfterPrevious,
    content="true",
  )
  inspect(reopened_added.duration_ms, content="1200")

  let invalid_duration = @app.update(
    start,
    @app.AnimationDurationDraftChanged("100"),
  )
  let invalid = @app.update(invalid_duration, @app.AddAnimation)
  let invalid_slide = match invalid.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after invalid duration")
  }
  inspect(invalid_slide.animations.length(), content="3")
  inspect(invalid.undo_length(), content="0")
  match invalid.error_value() {
    Some(_) => ()
    None => fail("invalid duration should be rejected")
  }

  let removed = @app.update(added, @app.RemoveShapeAnimations)
  let removed_slide = match removed.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after remove")
  }
  inspect(removed_slide.animations.length(), content="3")
  for animation in removed_slide.animations {
    inspect(animation.target_shape_id == 4, content="false")
  }
  let remove_undone = @app.update(removed, @app.Undo)
  let remove_undone_slide = match remove_undone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after remove undo")
  }
  inspect(remove_undone_slide.animations.length(), content="4")
  let remove_redone = @app.update(remove_undone, @app.Redo)
  let remove_redone_slide = match remove_redone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after remove redo")
  }
  inspect(remove_redone_slide.animations.length(), content="3")
}

///|
test "M4 animation write preserves M3 transition and notes in the same slide" {
  let model = @app.update(@app.Model::new(), @app.SelectSlide(1))
  let selected = click_shape(model, 1, 2)
  let added = @app.update(selected, @app.AddAnimation)
  let slide = match added.current_slide() {
    Some(slide) => slide
    None => fail("animated slide missing")
  }
  inspect(slide.animations.length(), content="5")
  inspect(slide.transition is Some(_), content="true")
  inspect(slide.notes.paragraphs.length(), content="2")
  let reopened = m4_test_reopen(added)
  let reopened_slide = reopened.slide_at(1) catch {
    error => fail(error.to_string())
  }
  inspect(reopened_slide.animations.length(), content="5")
  inspect(reopened_slide.transition is Some(_), content="true")
  inspect(reopened_slide.notes.paragraphs.length(), content="2")
  inspect(reopened_slide.animations[4].target_shape_id == 2, content="true")
}

///|
test "M4 animation preview advances steps, does not touch undo, and exits" {
  let model = @app.Model::new()
  let before = match model.current_slide() {
    Some(slide) => slide
    None => fail("slide missing")
  }
  let before_undo = model.undo_length()
  let started = @app.update(model, @app.StartAnimationPreview)
  inspect(started.animation_preview_active(), content="true")
  inspect(started.animation_preview_step(), content="0")
  inspect(started.animation_preview_progress(), content="0")
  inspect(started.undo_length() == before_undo, content="true")
  let first = @app.update(started, @app.AnimationPreviewAdvance)
  inspect(first.animation_preview_step(), content="0")
  inspect(first.animation_preview_progress() > 0.0, content="true")
  let second = @app.update(first, @app.AnimationPreviewAdvance)
  let third = @app.update(second, @app.AnimationPreviewAdvance)
  inspect(third.animation_preview_step(), content="1")
  inspect(third.animation_preview_progress(), content="0")
  let fourth = @app.update(third, @app.AnimationPreviewAdvance)
  let fifth = @app.update(fourth, @app.AnimationPreviewAdvance)
  let sixth = @app.update(fifth, @app.AnimationPreviewAdvance)
  inspect(sixth.animation_preview_step(), content="2")
  inspect(sixth.animation_preview_progress(), content="0")
  let seventh = @app.update(sixth, @app.AnimationPreviewAdvance)
  let eighth = @app.update(seventh, @app.AnimationPreviewAdvance)
  let ninth = @app.update(eighth, @app.AnimationPreviewAdvance)
  inspect(ninth.animation_preview_step(), content="2")
  inspect(ninth.animation_preview_progress(), content="1")
  let back = @app.update(ninth, @app.AnimationPreviewBack)
  inspect(back.animation_preview_progress() < 1.0, content="true")
  let restarted = @app.update(back, @app.AnimationPreviewRestart)
  inspect(restarted.animation_preview_step(), content="0")
  inspect(restarted.animation_preview_progress(), content="0")
  let exited = @app.update(restarted, @app.ExitAnimationPreview)
  inspect(exited.animation_preview_active(), content="false")
  inspect(exited.animation_preview_step(), content="0")
  inspect(exited.animation_preview_progress(), content="0")
  inspect(exited.undo_length() == before_undo, content="true")
  let after = match exited.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after preview")
  }
  inspect(
    after.animations.length(),
    content=before.animations.length().to_string(),
  )

  let second_slide = @app.update(model, @app.SelectSlide(3))
  let no_animation = @app.update(second_slide, @app.StartAnimationPreview)
  inspect(no_animation.animation_preview_active(), content="false")
  match no_animation.error_value() {
    Some(_) => ()
    None => fail("slide without animation should not start preview")
  }
}

///|
test "M4 table deck PDF export is Unsupported and writes no file" {
  let bytes = m4_test_table_only_bytes()
  let model = @app.Model::new(
    initial_path="fixtures/m4-table-only.pptx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  let pdfs : Array[(String, FixedArray[Byte])] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    pdfs.push((path, bytes))
    Ok(())
  }
  let exported = @app.update_with_save(model, @app.ExportPdf, save)
  inspect(exported.pdf_available_value(), content="true")
  inspect(exported.pdf_path_value(), content="")
  inspect(exported.pdf_pages_value(), content="0")
  inspect(exported.pdf_bytes_value(), content="0")
  let error = match exported.pdf_error_value() {
    Some(value) => value
    None => fail("table PDF export should report Unsupported")
  }
  inspect(error.contains("表格"), content="true")
  inspect(error.contains("graphicFrame"), content="true")
  inspect(pdfs.length(), content="0")
}

///|
test "M4 active preview does not leak into static PDF export" {
  let base = @engine.demo_non_chart_bytes() catch {
    error => fail("non-chart demo failed: " + error.to_string())
  }
  let document = @engine.PptxDocument::load(base) catch {
    error => fail("load failed: " + error.to_string())
  }
  let animated = document.add_animation(
    0,
    2,
    @engine.MoAnimEffect::Fade,
    @engine.MoAnimStart::OnClick,
    600,
    None,
  ) catch {
    error => fail("add animation failed: " + error.to_string())
  }
  let bytes = animated.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let model = @app.Model::new(
    initial_path="fixtures/m4-animated-nonchart.pptx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  let preview = @app.update(model, @app.StartAnimationPreview)
  inspect(preview.animation_preview_active(), content="true")
  let pdfs : Array[(String, FixedArray[Byte])] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    pdfs.push((path, bytes))
    Ok(())
  }
  let exported = @app.update_with_save(preview, @app.ExportPdf, save)
  inspect(exported.pdf_error_value() is None, content="true")
  inspect(exported.pdf_pages_value(), content="2")
  inspect(exported.pdf_bytes_value() > 10000, content="true")
  inspect(pdfs.length(), content="1")
  let (_, pdf) = pdfs[0]
  inspect(pdf[0] == b'%', content="true")
  inspect(pdf[1] == b'P', content="true")
  inspect(pdf[2] == b'D', content="true")
  inspect(pdf[3] == b'F', content="true")
  inspect(pdf[4] == b'-', content="true")
}
