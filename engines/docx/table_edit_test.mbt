///|
test "M4 table structure and cell format commands round-trip" {
  let base = @mooffice_docx.MoDoc::demo_m3() catch {
    error => fail("M3 demo load failed: " + error.to_string())
  }
  let table = match base.table_at(0) {
    Some(value) => value
    None => fail("demo table missing")
  }
  let table_id = table.id
  let with_col = base.insert_table_column(table_id, 2, false) catch {
    error => fail("insert column failed: " + error.to_string())
  }
  let with_row = with_col.insert_table_row(table_id, 2, false) catch {
    error => fail("insert row failed: " + error.to_string())
  }
  let sized = with_row.set_table_column_width(table_id, 1, 100.0) catch {
    error => fail("set column width failed: " + error.to_string())
  }
  let height = sized.set_table_row_height(
    table_id,
    1,
    38.0,
    @mooffice_docx.MoDocHeightRule::AtLeast,
  ) catch {
    error => fail("set row height failed: " + error.to_string())
  }
  let merged = height.merge_table_cells(
    table_id,
    1,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let shaded = merged.set_table_cell_shading(
    table_id,
    1,
    0,
    Some(@mooffice_docx.MoDocColor::new(242, 201, 76)),
  ) catch {
    error => fail("shading failed: " + error.to_string())
  }
  let borders = shaded.set_table_cell_borders(table_id, 1, 0, {
    top: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        1.0,
        @mooffice_docx.MoDocColor::new(31, 78, 121),
      ),
    ),
    bottom: @mooffice_docx.MoDocBorderChoice::Clear,
    left: @mooffice_docx.MoDocBorderChoice::Keep,
    right: @mooffice_docx.MoDocBorderChoice::Keep,
  }) catch {
    error => fail("borders failed: " + error.to_string())
  }
  let aligned = borders.set_table_cell_horizontal_alignment(
    table_id,
    1,
    0,
    @mooffice_docx.MoDocAlign::Center,
  ) catch {
    error => fail("h align failed: " + error.to_string())
  }
  let valigned = aligned.set_table_cell_vertical_alignment(
    table_id,
    1,
    0,
    @mooffice_docx.MoDocVerticalAlign::Center,
  ) catch {
    error => fail("v align failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(
    valigned.save() catch {
      error => fail("save failed: " + error.to_string())
    },
  ) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let table = match reopened.table_by_id(table_id) {
    Some(value) => value
    None => fail("reopened table missing")
  }
  inspect(table.rows, content="4")
  inspect(table.columns, content="4")
  inspect(table.has_merged_cells, content="true")
  inspect(table.merged_cell_count, content="1")
  let cell = match table.origin_cell_at(1, 0) {
    Some(value) => value
    None => fail("merged origin missing")
  }
  inspect(cell.grid_span, content="2")
  inspect(cell.row_span, content="2")
  inspect(cell.covered, content="false")
  inspect(
    cell.vertical_alignment == @mooffice_docx.MoDocVerticalAlign::Center,
    content="true",
  )
  inspect(
    cell.horizontal_alignment == @mooffice_docx.MoDocAlign::Center,
    content="true",
  )
  inspect(
    cell.shading == Some(@mooffice_docx.MoDocColor::new(242, 201, 76)),
    content="true",
  )
  inspect(cell.borders.top is Some(_), content="true")
  inspect(cell.borders.bottom is None, content="true")
  let mut covered_cell : @mooffice_docx.MoDocTableCell? = None
  for cell in table.cells {
    if cell.row == 2 && cell.column == 0 {
      covered_cell = Some(cell)
    }
  }
  let covered = match covered_cell {
    Some(value) => value
    None => fail("covered cell missing")
  }
  inspect(covered.covered, content="true")
  inspect(covered.origin_row, content="1")
  inspect(covered.origin_col, content="0")
  let split = reopened.split_table_cell(table_id, 1, 0) catch {
    error => fail("split failed: " + error.to_string())
  }
  let table = match split.table_by_id(table_id) {
    Some(value) => value
    None => fail("split table missing")
  }
  inspect(table.has_merged_cells, content="false")
  inspect(table.merged_cell_count, content="0")
}
