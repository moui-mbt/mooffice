///|
#cfg(target="native")
fn mowrite_m4_model() -> @app.Model raise {
  let model = @app.update(@app.Model::new(), @app.LoadWriteM4Demo)
  if model.document_kind() != @app.MoWrite {
    fail("M4 demo did not load MoWrite")
  }
  model
}

///|
#cfg(target="native")
fn mowrite_m4_table(model : @app.Model) -> @docx_engine.MoDocTable raise {
  match model.write_tables().get(0) {
    Some(table) => table
    None => fail("M4 table missing")
  }
}

///|
#cfg(target="native")
fn mowrite_m4_origin(
  model : @app.Model,
  row : Int32,
  column : Int32,
) -> @docx_engine.MoDocTableCell raise {
  let table = mowrite_m4_table(model)
  match table.origin_cell_at(row, column) {
    Some(cell) => cell
    None => fail("M4 origin cell missing: \{row},\{column}")
  }
}

///|
#cfg(target="native")
fn mowrite_m4_save(model : @app.Model) -> (@app.Model, FixedArray[Byte]) raise {
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(model, @app.Save, save)
  let bytes = match payloads.get(0) {
    Some(bytes) => bytes
    None => fail("M4 save payload missing")
  }
  (saved, bytes)
}

///|
#cfg(target="native")
fn mowrite_m4_reopen(bytes : FixedArray[Byte]) -> @app.Model {
  @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m4.docx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
test "MoWrite M4 demo reads real 4x4 table, merges, formatting, and covered origin" {
  let model = mowrite_m4_model()
  inspect(model.write_page_count() >= 3, content="true")
  let table = mowrite_m4_table(model)
  inspect(table.rows, content="4")
  inspect(table.columns, content="4")
  inspect(table.grid_widths_pt.length(), content="4")
  inspect(table.merged_cell_count >= 2, content="true")
  inspect(table.row_items[0].is_header, content="true")
  inspect(table.editable, content="true")
  let header = mowrite_m4_origin(model, 0, 0)
  inspect(header.grid_span, content="2")
  inspect(header.merged, content="true")
  inspect(header.shading is Some(_), content="true")
  let merged = mowrite_m4_origin(model, 2, 2)
  inspect(merged.row_span, content="2")
  inspect(merged.shading is Some(_), content="true")
  inspect(merged.vertical_alignment == @docx_engine.Center, content="true")
  let selected = @app.update(model, @app.SelectWriteCell(0, 2, 2))
  inspect(selected.write_selected_origin_cell() is Some(_), content="true")
  let origin = mowrite_m4_origin(selected, 2, 2)
  inspect(origin.row, content="2")
  inspect(origin.column, content="2")
  let covered = @app.update(model, @app.SelectWriteCell(0, 3, 2))
  let covered_origin = match covered.write_selected_origin_cell() {
    Some(cell) => cell
    None => fail("covered cell did not resolve to origin")
  }
  inspect(covered_origin.row, content="2")
  inspect(covered_origin.column, content="2")
  inspect(covered_origin.row_span, content="2")
  let aligned = mowrite_m4_origin(model, 1, 2)
  inspect(aligned.horizontal_alignment == @docx_engine.Center, content="true")
  inspect(aligned.borders.top is Some(_), content="true")
  inspect(selected.write_structure_panel_open(), content="false")
  let structure = @app.update(selected, @app.ToggleWriteStructurePanel)
  inspect(structure.write_structure_panel_open(), content="true")
  let format = @app.update(structure, @app.ToggleWriteFormatPanel)
  inspect(format.write_format_panel_open(), content="true")
}

///|
#cfg(target="native")
test "MoWrite M4 insert delete rows and columns are single undo steps" {
  let model = mowrite_m4_model()
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  let above = @app.update(selected, @app.WriteInsertRowAbove)
  inspect(mowrite_m4_table(above).rows, content="5")
  inspect(above.undo_length(), content="1")
  let below = @app.update(above, @app.WriteInsertRowBelow)
  inspect(mowrite_m4_table(below).rows, content="6")
  inspect(below.undo_length(), content="2")
  let row_deleted = @app.update(below, @app.WriteDeleteRow)
  inspect(mowrite_m4_table(row_deleted).rows, content="5")
  let undone = @app.update(row_deleted, @app.Undo)
  inspect(mowrite_m4_table(undone).rows, content="6")
  let redone = @app.update(undone, @app.Redo)
  inspect(mowrite_m4_table(redone).rows, content="5")

  let left = @app.update(selected, @app.WriteInsertColumnLeft)
  inspect(mowrite_m4_table(left).columns, content="5")
  inspect(left.undo_length(), content="1")
  let right = @app.update(left, @app.WriteInsertColumnRight)
  inspect(mowrite_m4_table(right).columns, content="6")
  let column_deleted = @app.update(right, @app.WriteDeleteColumn)
  inspect(mowrite_m4_table(column_deleted).columns, content="5")
  let column_undone = @app.update(column_deleted, @app.Undo)
  inspect(mowrite_m4_table(column_undone).columns, content="6")
}

///|
#cfg(target="native")
test "MoWrite M4 column width row height pt/cm and invalid values" {
  let model = mowrite_m4_model()
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  let drafted = @app.update(selected, @app.WriteColumnWidthDraftChanged("150"))
  let width_applied = @app.update(drafted, @app.WriteApplyColumnWidth)
  let table = mowrite_m4_table(width_applied)
  let width = match table.grid_width_pt(1) {
    Some(value) => value
    None => fail("column width missing")
  }
  inspect((width - 150.0).abs() <= 0.6, content="true")
  inspect(width_applied.undo_length(), content="1")

  let cm_width = @app.update(
    @app.update(width_applied, @app.WriteColumnWidthDraftChanged("2cm")),
    @app.WriteApplyColumnWidth,
  )
  let cm_table = mowrite_m4_table(cm_width)
  let cm_value = match cm_table.grid_width_pt(1) {
    Some(value) => value
    None => fail("cm column width missing")
  }
  inspect((cm_value - 56.6929).abs() <= 0.6, content="true")
  inspect(cm_width.undo_length(), content="2")

  let invalid_width = @app.update(
    @app.update(cm_width, @app.WriteColumnWidthDraftChanged("-2")),
    @app.WriteApplyColumnWidth,
  )
  inspect(invalid_width.undo_length(), content="2")
  match invalid_width.write_error() {
    Some(message) => inspect(message.contains("非负"), content="true")
    None => fail("negative column width should be rejected")
  }

  let height_applied = @app.update(
    @app.update(cm_width, @app.WriteRowHeightDraftChanged("44")),
    @app.WriteApplyRowHeight,
  )
  let height = match mowrite_m4_table(height_applied).row_height_pt(1) {
    Some(value) => value
    None => fail("row height missing")
  }
  inspect((height - 44.0).abs() <= 0.6, content="true")
  let cm_height_applied = @app.update(
    @app.update(height_applied, @app.WriteRowHeightDraftChanged("1cm")),
    @app.WriteApplyRowHeight,
  )
  let cm_height = match mowrite_m4_table(cm_height_applied).row_height_pt(1) {
    Some(value) => value
    None => fail("cm row height missing")
  }
  inspect((cm_height - 28.3464567).abs() <= 0.6, content="true")
  let exact = @app.update(
    cm_height_applied,
    @app.WriteRowHeightRuleChanged(@docx_engine.Exact),
  )
  let exact_applied = @app.update(
    @app.update(exact, @app.WriteRowHeightDraftChanged("1cm")),
    @app.WriteApplyRowHeight,
  )
  inspect(exact_applied.undo_length(), content="4")
  match exact_applied.write_error() {
    Some(message) => inspect(message.contains("exact"), content="true")
    None => fail("exact row height should be rejected as unsupported")
  }
  let invalid_height = @app.update(
    @app.update(height_applied, @app.WriteRowHeightDraftChanged("0")),
    @app.WriteApplyRowHeight,
  )
  match invalid_height.write_error() {
    Some(message) => inspect(message.contains("正数"), content="true")
    None => fail("zero row height should be rejected")
  }
}

///|
#cfg(target="native")
test "MoWrite M4 merge split policy and non-rectangular rejection" {
  let model = mowrite_m4_model()
  let anchor = @app.update(model, @app.SelectWriteCell(0, 1, 0))
  let anchored = @app.update(anchor, @app.WriteSetMergeAnchor)
  let target = @app.update(anchored, @app.SelectWriteCell(0, 1, 1))
  let appended = @app.update(
    target,
    @app.WriteSetMergePolicy(@docx_engine.AppendText),
  )
  inspect(
    appended.write_merge_policy() == @docx_engine.AppendText,
    content="true",
  )
  let merged = @app.update(appended, @app.WriteMergeCells)
  let origin = mowrite_m4_origin(merged, 1, 0)
  inspect(origin.grid_span, content="2")
  inspect(origin.merged, content="true")
  inspect(origin.paragraph_indexes.length() >= 2, content="true")
  inspect(merged.undo_length(), content="1")
  let split = @app.update(merged, @app.WriteSplitCell)
  let split_origin = mowrite_m4_origin(split, 1, 0)
  inspect(split_origin.grid_span, content="1")
  inspect(split_origin.merged, content="false")
  inspect(split.undo_length(), content="2")
  let merge_undo = @app.update(split, @app.Undo)
  inspect(mowrite_m4_origin(merge_undo, 1, 0).grid_span, content="2")
  let merge_redo = @app.update(merge_undo, @app.Redo)
  inspect(mowrite_m4_origin(merge_redo, 1, 0).grid_span, content="1")

  let bad_anchor_selected = @app.update(model, @app.SelectWriteCell(0, 0, 0))
  let bad_anchor = @app.update(bad_anchor_selected, @app.WriteSetMergeAnchor)
  let bad_target = @app.update(bad_anchor, @app.SelectWriteCell(0, 2, 2))
  let rejected = @app.update(bad_target, @app.WriteMergeCells)
  match rejected.write_error() {
    Some(message) => inspect(message.contains("非矩形"), content="true")
    None => fail("non-rectangular merge should be rejected")
  }
  inspect(rejected.undo_length(), content="0")
}

///|
#cfg(target="native")
test "MoWrite M4 shading borders alignments are undoable and origin-only" {
  let model = mowrite_m4_model()
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 2))
  let shaded = @app.update(
    selected,
    @app.WriteSetCellShading(Some(@docx_engine.MoDocColor::new(255, 241, 181))),
  )
  let shaded_cell = mowrite_m4_origin(shaded, 1, 2)
  inspect(
    match shaded_cell.shading {
      Some(color) => color.to_hex() == "FFF1B5"
      None => false
    },
    content="true",
  )
  inspect(shaded.undo_length(), content="1")
  let cleared = @app.update(shaded, @app.WriteSetCellShading(None))
  inspect(mowrite_m4_origin(cleared, 1, 2).shading is None, content="true")
  inspect(cleared.undo_length(), content="2")

  let bordered = @app.update(
    cleared,
    @app.WriteSetCellBorderSide(@app.WriteBorderTop),
  )
  inspect(
    mowrite_m4_origin(bordered, 1, 2).borders.top is Some(_),
    content="true",
  )
  let borders_cleared = @app.update(bordered, @app.WriteClearCellBorders)
  let border_cell = mowrite_m4_origin(borders_cleared, 1, 2)
  inspect(
    border_cell.borders.top is None &&
    border_cell.borders.bottom is None &&
    border_cell.borders.left is None &&
    border_cell.borders.right is None,
    content="true",
  )
  let horizontal = @app.update(
    borders_cleared,
    @app.WriteSetCellHorizontalAlignment(@docx_engine.Right),
  )
  inspect(
    mowrite_m4_origin(horizontal, 1, 2).horizontal_alignment ==
    @docx_engine.Right,
    content="true",
  )
  let vertical = @app.update(
    horizontal,
    @app.WriteSetCellVerticalAlignment(@docx_engine.Bottom),
  )
  inspect(
    mowrite_m4_origin(vertical, 1, 2).vertical_alignment == @docx_engine.Bottom,
    content="true",
  )
  let undone = @app.update(vertical, @app.Undo)
  inspect(
    mowrite_m4_origin(undone, 1, 2).vertical_alignment == @docx_engine.Center,
    content="true",
  )

  let covered_selected = @app.update(model, @app.SelectWriteCell(0, 3, 2))
  let covered_shaded = @app.update(
    covered_selected,
    @app.WriteSetCellShading(Some(@docx_engine.MoDocColor::new(226, 239, 218))),
  )
  let covered_origin = match covered_shaded.write_selected_origin_cell() {
    Some(cell) => cell
    None => fail("covered origin missing")
  }
  inspect(covered_origin.row, content="2")
  inspect(covered_origin.column, content="2")
  inspect(
    match covered_origin.shading {
      Some(color) => color.to_hex() == "E2EFDA"
      None => false
    },
    content="true",
  )
}

///|
#cfg(target="native")
test "MoWrite M4 save reopen keeps structure formats M2 media and M3 furniture" {
  let model = mowrite_m4_model()
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  let inserted = @app.update(selected, @app.WriteInsertRowBelow)
  let width = @app.update(
    @app.update(inserted, @app.WriteColumnWidthDraftChanged("132")),
    @app.WriteApplyColumnWidth,
  )
  let height = @app.update(
    @app.update(width, @app.WriteRowHeightDraftChanged("1.6cm")),
    @app.WriteApplyRowHeight,
  )
  let shaded = @app.update(
    height,
    @app.WriteSetCellShading(Some(@docx_engine.MoDocColor::new(219, 238, 248))),
  )
  let border = @docx_engine.MoDocCellBorderUpdate::all(
    @docx_engine.MoDocBorderChoice::Set(
      @docx_engine.MoDocBorder::new(
        1.5,
        @docx_engine.MoDocColor::new(197, 90, 17),
      ),
    ),
  )
  let bordered = @app.update(shaded, @app.WriteSetCellBorders(border))
  let aligned = @app.update(
    bordered,
    @app.WriteSetCellHorizontalAlignment(@docx_engine.Right),
  )
  let aligned = @app.update(
    aligned,
    @app.WriteSetCellVerticalAlignment(@docx_engine.Top),
  )
  let (saved, bytes) = mowrite_m4_save(aligned)
  inspect(saved.is_dirty(), content="false")
  let reopened = mowrite_m4_reopen(bytes)
  inspect(reopened.write_page_count() >= 3, content="true")
  inspect(reopened.write_page_break_count(), content="2")
  inspect(reopened.write_page_setup().paper == @docx_engine.A4, content="true")
  inspect(reopened.write_image_count() >= 1, content="true")
  let table = mowrite_m4_table(reopened)
  inspect(table.rows, content="5")
  inspect(table.columns, content="4")
  inspect(table.merged_cell_count >= 2, content="true")
  let cell = mowrite_m4_origin(reopened, 1, 1)
  inspect(
    match cell.shading {
      Some(color) => color.to_hex() == "DBEEF8"
      None => false
    },
    content="true",
  )
  inspect(
    match cell.borders.top {
      Some(border) => (border.width_pt - 1.5).abs() <= 0.01
      None => false
    },
    content="true",
  )
  inspect(cell.horizontal_alignment == @docx_engine.Right, content="true")
  inspect(cell.vertical_alignment == @docx_engine.Top, content="true")
  let width_after = match table.grid_width_pt(1) {
    Some(value) => value
    None => fail("reopened column width missing")
  }
  inspect((width_after - 132.0).abs() <= 0.6, content="true")
  let height_after = match table.row_height_pt(1) {
    Some(value) => value
    None => fail("reopened row height missing")
  }
  inspect((height_after - 45.3543).abs() <= 0.6, content="true")
  let merged = mowrite_m4_origin(reopened, 3, 2)
  inspect(merged.row_span, content="2")
  inspect(merged.grid_span, content="1")
  let header = match
    reopened.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(story) => story
    None => fail("reopened header missing")
  }
  inspect(header.plain_text(), content="MoOffice 机密")
  let even_footer = match
    reopened.write_header_footer(@docx_engine.Footer, @docx_engine.Even) {
    Some(story) => story
    None => fail("reopened even footer missing")
  }
  inspect(even_footer.plain_text(), content="偶数页内部文档")

  let (_, second_bytes) = mowrite_m4_save(reopened)
  let reopened_again = mowrite_m4_reopen(second_bytes)
  let second_table = mowrite_m4_table(reopened_again)
  inspect(second_table.rows, content="5")
  inspect(second_table.columns, content="4")
  let second_cell = mowrite_m4_origin(reopened_again, 1, 1)
  inspect(
    match second_cell.shading {
      Some(color) => color.to_hex() == "DBEEF8"
      None => false
    },
    content="true",
  )
  inspect(
    second_cell.horizontal_alignment == @docx_engine.Right,
    content="true",
  )
}

///|
#cfg(target="native")
test "MoWrite M4 cell switch and save commit pending edit before mutation" {
  let model = mowrite_m4_model()
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  let editing = @app.update(selected, @app.StartWriteParagraphEdit)
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged("切换前提交 CJK"),
  )
  let switched = @app.update(typed, @app.SelectWriteCell(0, 1, 2))
  inspect(switched.write_is_editing(), content="false")
  let reopened_cell = mowrite_m4_origin(switched, 1, 1)
  let mut text = ""
  for paragraph_index in reopened_cell.paragraph_indexes {
    match switched.write_paragraph_text(paragraph_index) {
      Some(value) => text = value
      None => ()
    }
  }
  inspect(text, content="切换前提交 CJK")

  let second_edit = @app.update(
    @app.update(switched, @app.StartWriteParagraphEdit),
    @app.WriteDraftChanged("保存前提交 CJK"),
  )
  let (saved, bytes) = mowrite_m4_save(second_edit)
  inspect(saved.is_dirty(), content="false")
  let reopened = mowrite_m4_reopen(bytes)
  let cell = mowrite_m4_origin(reopened, 1, 2)
  let mut saved_text = ""
  for paragraph_index in cell.paragraph_indexes {
    match reopened.write_paragraph_text(paragraph_index) {
      Some(value) => saved_text = value
      None => ()
    }
  }
  inspect(saved_text, content="保存前提交 CJK")
}

///|
#cfg(target="native")
test "MoWrite M4 table edit history is bounded at 50 snapshots" {
  let model = mowrite_m4_model()
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  let mut current = selected
  for index in 0..<55 {
    let color = if index % 2 == 0 {
      @docx_engine.MoDocColor::new(219, 238, 248)
    } else {
      @docx_engine.MoDocColor::new(255, 241, 181)
    }
    current = @app.update(current, @app.WriteSetCellShading(Some(color)))
  }
  inspect(current.undo_length(), content="50")
  let undone = @app.update(current, @app.Undo)
  inspect(undone.redo_length(), content="1")
  let cell = mowrite_m4_origin(undone, 1, 1)
  inspect(
    match cell.shading {
      Some(color) => color.to_hex() == "FFF1B5"
      None => false
    },
    content="true",
  )
}
