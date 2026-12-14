///|
fn table_m4_fixture() -> @mooffice_docx.MoDoc {
  @mooffice_docx.MoDoc::demo_m3() catch {
    error => abort("M3 demo load failed: " + error.to_string())
  }
}

///|
fn table_m4_id(doc : @mooffice_docx.MoDoc) -> String {
  match doc.table_at(0) {
    Some(table) => table.id
    None => abort("demo table missing")
  }
}

///|
fn table_m4_find_cell(
  table : @mooffice_docx.MoDocTable,
  row : Int32,
  column : Int32,
) -> @mooffice_docx.MoDocTableCell {
  let mut found : @mooffice_docx.MoDocTableCell? = None
  for cell in table.cells {
    if cell.row == row && cell.column == column {
      found = Some(cell)
      break
    }
  }
  match found {
    Some(cell) => cell
    None => abort("cell \{row},\{column} missing")
  }
}

///|
fn table_m4_row_widths_are_consistent(
  table : @mooffice_docx.MoDocTable,
) -> Bool {
  if table.grid_widths_pt.length() != table.columns.to_int() {
    return false
  }
  for row in table.row_items {
    let mut width = 0
    for cell in row.cells {
      width = width + cell.grid_span
    }
    if width != table.columns {
      return false
    }
  }
  true
}

///|
fn table_m4_text_of(
  doc : @mooffice_docx.MoDoc,
  cell : @mooffice_docx.MoDocTableCell,
) -> String {
  let builder = StringBuilder()
  for paragraph_index in cell.paragraph_indexes {
    match doc.paragraph_at(paragraph_index) {
      Some(paragraph) => {
        if builder.to_string() != "" {
          builder.write_string("\n")
        }
        builder.write_string(paragraph.plain_text)
      }
      None => ()
    }
  }
  builder.to_string()
}

///|
test "delete merged origin row promotes text and keeps a valid merge" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    1,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let deleted = merged.delete_table_row(id, 1) catch {
    error => fail("delete row failed: " + error.to_string())
  }
  let table = match deleted.table_by_id(id) {
    Some(value) => value
    None => fail("table missing after delete")
  }
  inspect(table.rows, content="2")
  inspect(table.columns, content="3")
  inspect(table_m4_row_widths_are_consistent(table), content="true")
  let origin = match table.origin_cell_at(1, 0) {
    Some(value) => value
    None => fail("promoted origin missing")
  }
  inspect(origin.covered, content="false")
  inspect(origin.grid_span, content="2")
  inspect(origin.row_span, content="1")
  inspect(
    origin.vmerge == @mooffice_docx.MoDocVMerge::MergeStart,
    content="true",
  )
  inspect(table_m4_text_of(deleted, origin), content="单元格2-1")
  let reopened = @mooffice_docx.MoDoc::load(
    deleted.save() catch {
      error => fail("save failed: " + error.to_string())
    },
  ) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_table = match reopened.table_by_id(id) {
    Some(value) => value
    None => fail("reopened table missing")
  }
  inspect(table_m4_row_widths_are_consistent(reopened_table), content="true")
  inspect(reopened_table.merged_cell_count, content="1")
  inspect(reopened_table.has_merged_cells, content="true")
}

///|
test "delete row above a merge keeps the merge rectangle" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    1,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let deleted = merged.delete_table_row(id, 0) catch {
    error => fail("delete row failed: " + error.to_string())
  }
  let table = match deleted.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  inspect(table.rows, content="2")
  let origin = match table.origin_cell_at(0, 0) {
    Some(value) => value
    None => fail("origin missing")
  }
  inspect(origin.grid_span, content="2")
  inspect(origin.row_span, content="2")
  inspect(table_m4_row_widths_are_consistent(table), content="true")
}

///|
test "insert row inside a vertical merge extends rowSpan and covered cells" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    0,
    0,
    1,
    0,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let inserted = merged.insert_table_row(id, 0, false) catch {
    error => fail("insert row failed: " + error.to_string())
  }
  let table = match inserted.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  inspect(table.rows, content="4")
  let origin = match table.origin_cell_at(0, 0) {
    Some(value) => value
    None => fail("origin missing")
  }
  inspect(origin.row_span, content="3")
  inspect(origin.grid_span, content="1")
  let middle = table_m4_find_cell(table, 1, 0)
  inspect(middle.covered, content="true")
  inspect(middle.origin_row, content="0")
  inspect(table_m4_row_widths_are_consistent(table), content="true")
}

///|
test "delete column through merged cells shrinks spans without dangling grid" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    1,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let deleted = merged.delete_table_column(id, 0) catch {
    error => fail("delete column failed: " + error.to_string())
  }
  let table = match deleted.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  inspect(table.rows, content="3")
  inspect(table.columns, content="2")
  inspect(table_m4_row_widths_are_consistent(table), content="true")
  let origin = match table.origin_cell_at(1, 0) {
    Some(value) => value
    None => fail("origin missing after column delete")
  }
  inspect(origin.grid_span, content="1")
  inspect(origin.row_span, content="2")
  for cell in table.cells {
    if cell.covered {
      inspect(cell.origin_col, content="0")
    }
  }
}

///|
test "insert column through a merge expands gridSpan and updates tcW" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    1,
    0,
    1,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let inserted = merged.insert_table_column(id, 1, true) catch {
    error => fail("insert column failed: " + error.to_string())
  }
  let table = match inserted.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  inspect(table.columns, content="4")
  let origin = match table.origin_cell_at(1, 0) {
    Some(value) => value
    None => fail("origin missing")
  }
  inspect(origin.grid_span, content="3")
  inspect(table_m4_row_widths_are_consistent(table), content="true")
  inspect(table.grid_widths_pt.length(), content="4")
  let total = table.total_width_pt()
  let mut grid_total = 0.0
  for width in table.grid_widths_pt {
    grid_total = grid_total + width
  }
  inspect((total - grid_total).abs() <= 0.01, content="true")
}

///|
test "invalid column width and row height are readable rejections" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let mut width_rejected = false
  let _ = doc.set_table_column_width(id, 0, -1.0) catch {
    error => {
      width_rejected = true
      inspect(error.to_string().contains("列宽"), content="true")
      doc
    }
  }
  inspect(width_rejected, content="true")
  let mut zero_width_rejected = false
  let _ = doc.set_table_column_width(id, 0, 0.0) catch {
    error => {
      zero_width_rejected = true
      inspect(error.to_string().contains("列宽"), content="true")
      doc
    }
  }
  inspect(zero_width_rejected, content="true")
  let mut huge_width_rejected = false
  let _ = doc.set_table_column_width(id, 0, 1_000_000.0) catch {
    error => {
      huge_width_rejected = true
      inspect(error.to_string().contains("列宽"), content="true")
      doc
    }
  }
  inspect(huge_width_rejected, content="true")
  let mut height_rejected = false
  let _ = doc.set_table_row_height(
    id,
    0,
    -2.0,
    @mooffice_docx.MoDocHeightRule::AtLeast,
  ) catch {
    error => {
      height_rejected = true
      inspect(error.to_string().contains("行高"), content="true")
      doc
    }
  }
  inspect(height_rejected, content="true")
  let two_row = doc.delete_table_row(id, 0) catch {
    error => fail("delete first row failed: " + error.to_string())
  }
  let one_row = two_row.delete_table_row(id, 0) catch {
    error => fail("delete second row failed: " + error.to_string())
  }
  let mut final_rejected = false
  let _ = one_row.delete_table_row(id, 0) catch {
    error => {
      final_rejected = true
      inspect(error.to_string().contains("最后一行"), content="true")
      one_row
    }
  }
  inspect(final_rejected, content="true")
  let two_col = doc.delete_table_column(id, 0) catch {
    error => fail("delete first column failed: " + error.to_string())
  }
  let one_col = two_col.delete_table_column(id, 0) catch {
    error => fail("delete second column failed: " + error.to_string())
  }
  let mut final_column_rejected = false
  let _ = one_col.delete_table_column(id, 0) catch {
    error => {
      final_column_rejected = true
      inspect(error.to_string().contains("最后一列"), content="true")
      one_col
    }
  }
  inspect(final_column_rejected, content="true")
}

///|
test "merge AppendText keeps every non-empty cell paragraph" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    2,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::AppendText,
  ) catch {
    error => fail("append merge failed: " + error.to_string())
  }
  let table = match merged.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  let origin = match table.origin_cell_at(2, 0) {
    Some(value) => value
    None => fail("origin missing")
  }
  inspect(origin.grid_span, content="2")
  let text = table_m4_text_of(merged, origin)
  inspect(text.contains("单元格3-1"), content="true")
  inspect(text.contains("单元格3-2"), content="true")
  let reopened = @mooffice_docx.MoDoc::load(
    merged.save() catch {
      error => fail("save failed: " + error.to_string())
    },
  ) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_table = match reopened.table_by_id(id) {
    Some(value) => value
    None => fail("reopened table missing")
  }
  let reopened_origin = match reopened_table.origin_cell_at(2, 0) {
    Some(value) => value
    None => fail("reopened origin missing")
  }
  inspect(
    table_m4_text_of(reopened, reopened_origin).contains("单元格3-2"),
    content="true",
  )
}

///|
test "non-rectangular merge selection is rejected without mutation" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    1,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let mut rejected = false
  let _ = merged.merge_table_cells(
    id,
    1,
    1,
    2,
    2,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => {
      rejected = true
      inspect(error.to_string().contains("非矩形"), content="true")
      merged
    }
  }
  inspect(rejected, content="true")
  let table = match merged.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  inspect(table.merged_cell_count, content="1")
}

///|
test "cell shading borders and alignment clear and round-trip" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let shaded = doc.set_table_cell_shading(
    id,
    1,
    1,
    Some(@mooffice_docx.MoDocColor::new(238, 220, 130)),
  ) catch {
    error => fail("shading failed: " + error.to_string())
  }
  let cleared = shaded.set_table_cell_shading(id, 1, 1, None) catch {
    error => fail("clear shading failed: " + error.to_string())
  }
  let table = match cleared.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  inspect(table_m4_find_cell(table, 1, 1).shading is None, content="true")
  let update : @mooffice_docx.MoDocCellBorderUpdate = {
    top: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        1.0,
        @mooffice_docx.MoDocColor::new(31, 78, 121),
      ),
    ),
    bottom: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        0.5,
        @mooffice_docx.MoDocColor::new(0, 0, 0),
      ),
    ),
    left: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        0.5,
        @mooffice_docx.MoDocColor::new(0, 0, 0),
      ),
    ),
    right: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        0.5,
        @mooffice_docx.MoDocColor::new(0, 0, 0),
      ),
    ),
  }
  let bordered = cleared.set_table_cell_borders(id, 1, 1, update) catch {
    error => fail("borders failed: " + error.to_string())
  }
  let table = match bordered.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  let cell = table_m4_find_cell(table, 1, 1)
  inspect(cell.borders.top is Some(_), content="true")
  inspect(cell.borders.bottom is Some(_), content="true")
  let clear_all = bordered.set_table_cell_borders(
    id,
    1,
    1,
    @mooffice_docx.MoDocCellBorderUpdate::all(
      @mooffice_docx.MoDocBorderChoice::Clear,
    ),
  ) catch {
    error => fail("clear borders failed: " + error.to_string())
  }
  let table = match clear_all.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  inspect(table_m4_find_cell(table, 1, 1).borders.is_empty(), content="true")
  let aligned = clear_all.set_table_cell_horizontal_alignment(
    id,
    1,
    1,
    @mooffice_docx.MoDocAlign::Right,
  ) catch {
    error => fail("h align failed: " + error.to_string())
  }
  let aligned = aligned.set_table_cell_vertical_alignment(
    id,
    1,
    1,
    @mooffice_docx.MoDocVerticalAlign::Bottom,
  ) catch {
    error => fail("v align failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(
    aligned.save() catch {
      error => fail("save failed: " + error.to_string())
    },
  ) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let table = match reopened.table_by_id(id) {
    Some(value) => value
    None => fail("reopened table missing")
  }
  let cell = table_m4_find_cell(table, 1, 1)
  inspect(
    cell.horizontal_alignment == @mooffice_docx.MoDocAlign::Right,
    content="true",
  )
  inspect(
    cell.vertical_alignment == @mooffice_docx.MoDocVerticalAlign::Bottom,
    content="true",
  )
  inspect(cell.borders.is_empty(), content="true")
  inspect(cell.shading is None, content="true")
}

///|
test "merged cell edit targets origin and rejects covered cells" {
  let doc = table_m4_fixture()
  let id = table_m4_id(doc)
  let merged = doc.merge_table_cells(
    id,
    1,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::KeepOrigin,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let edited = merged.replace_cell_run_text(
    0, 1, 0, 0, "合并 origin 已编辑",
  ) catch {
    error => fail("origin edit failed: " + error.to_string())
  }
  let table = match edited.table_by_id(id) {
    Some(value) => value
    None => fail("table missing")
  }
  let origin = match table.origin_cell_at(1, 0) {
    Some(value) => value
    None => fail("origin missing")
  }
  inspect(table_m4_text_of(edited, origin), content="合并 origin 已编辑")
  let mut rejected = false
  let _ = edited.replace_cell_run_text(0, 2, 0, 0, "covered 不应写入") catch {
    error => {
      rejected = true
      inspect(error.to_string().contains("覆盖"), content="true")
      edited
    }
  }
  inspect(rejected, content="true")
}

///|
test "M4 table edit preserves media headers page setup unknown parts and double-save" {
  let base = table_m4_fixture()
  let base_bytes = base.save() catch {
    error => fail("base save failed: " + error.to_string())
  }
  let archive = @zip.read_all(Bytes::from_array(base_bytes[:]).exact_view()) catch {
    error => fail("zip read failed: " + error.to_string())
  }
  let before_parts : Array[String] = []
  for entry in archive.entries() {
    before_parts.push(entry.name())
  }
  let unknown_part = "customXml/mowrite-m4-unknown.bin"
  let unknown_payload = "unknown MoOffice M4 part · table splice must preserve"
  archive.insert(unknown_part, @utf8.encode(unknown_payload).exact_view())
  let with_unknown = @zip.write(archive, preserve=true) catch {
    error => fail("zip write failed: " + error.to_string())
  }
  let doc = @mooffice_docx.MoDoc::load(with_unknown.to_fixedarray()) catch {
    error => fail("load with unknown part failed: " + error.to_string())
  }
  let id = table_m4_id(doc)
  let with_col = doc.insert_table_column(id, 2, false) catch {
    error => fail("insert column failed: " + error.to_string())
  }
  let with_row = with_col.insert_table_row(id, 2, false) catch {
    error => fail("insert row failed: " + error.to_string())
  }
  let sized = with_row.set_table_column_width(id, 1, 108.0) catch {
    error => fail("column width failed: " + error.to_string())
  }
  let sized = sized.set_table_row_height(
    id,
    1,
    40.0,
    @mooffice_docx.MoDocHeightRule::AtLeast,
  ) catch {
    error => fail("row height failed: " + error.to_string())
  }
  let merged = sized.merge_table_cells(
    id,
    1,
    0,
    2,
    1,
    @mooffice_docx.MoDocMergeContentPolicy::AppendText,
  ) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let shaded = merged.set_table_cell_shading(
    id,
    1,
    0,
    Some(@mooffice_docx.MoDocColor::new(242, 201, 76)),
  ) catch {
    error => fail("shading failed: " + error.to_string())
  }
  let bordered = shaded.set_table_cell_borders(id, 1, 0, {
    top: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        1.5,
        @mooffice_docx.MoDocColor::new(31, 78, 121),
      ),
    ),
    bottom: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        0.75,
        @mooffice_docx.MoDocColor::new(0, 0, 0),
      ),
    ),
    left: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        0.75,
        @mooffice_docx.MoDocColor::new(0, 0, 0),
      ),
    ),
    right: @mooffice_docx.MoDocBorderChoice::Set(
      @mooffice_docx.MoDocBorder::new(
        0.75,
        @mooffice_docx.MoDocColor::new(0, 0, 0),
      ),
    ),
  }) catch {
    error => fail("borders failed: " + error.to_string())
  }
  let aligned = bordered.set_table_cell_horizontal_alignment(
    id,
    1,
    0,
    @mooffice_docx.MoDocAlign::Center,
  ) catch {
    error => fail("h align failed: " + error.to_string())
  }
  let valigned = aligned.set_table_cell_vertical_alignment(
    id,
    1,
    0,
    @mooffice_docx.MoDocVerticalAlign::Center,
  ) catch {
    error => fail("v align failed: " + error.to_string())
  }
  let saved_first = valigned.save() catch {
    error => fail("first save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(saved_first) catch {
    error => fail("first reopen failed: " + error.to_string())
  }
  let table = match reopened.table_by_id(id) {
    Some(value) => value
    None => fail("reopened table missing")
  }
  inspect(table.rows, content="4")
  inspect(table.columns, content="4")
  inspect(table_m4_row_widths_are_consistent(table), content="true")
  inspect(table.has_merged_cells, content="true")
  inspect(table.merged_cell_count, content="1")
  let origin = match table.origin_cell_at(1, 0) {
    Some(value) => value
    None => fail("reopened origin missing")
  }
  inspect(origin.grid_span, content="2")
  inspect(origin.row_span, content="2")
  inspect(
    origin.shading == Some(@mooffice_docx.MoDocColor::new(242, 201, 76)),
    content="true",
  )
  inspect(origin.borders.top is Some(_), content="true")
  inspect(
    origin.horizontal_alignment == @mooffice_docx.MoDocAlign::Center,
    content="true",
  )
  inspect(
    origin.vertical_alignment == @mooffice_docx.MoDocVerticalAlign::Center,
    content="true",
  )
  inspect(table.grid_width_pt(1) == Some(108.0), content="true")
  inspect(table.row_height_pt(1) == Some(40.0), content="true")
  inspect(
    table_m4_text_of(reopened, origin).contains("单元格2-2"),
    content="true",
  )
  let saved_second = reopened.save() catch {
    error => fail("second save failed: " + error.to_string())
  }
  inspect(saved_first.length() == saved_second.length(), content="true")
  let reopened_second = @mooffice_docx.MoDoc::load(saved_second) catch {
    error => fail("second reopen failed: " + error.to_string())
  }
  let second_table = match reopened_second.table_by_id(id) {
    Some(value) => value
    None => fail("second table missing")
  }
  inspect(second_table.rows, content="4")
  inspect(second_table.columns, content="4")
  inspect(second_table.merged_cell_count, content="1")
  inspect(
    table_m4_text_of(
      reopened_second,
      match second_table.origin_cell_at(1, 0) {
        Some(value) => value
        None => fail("second origin missing")
      },
    ).contains("单元格2-2"),
    content="true",
  )
  let after_archive = @zip.read_all(
    Bytes::from_array(saved_second[:]).exact_view(),
  ) catch {
    error => fail("second zip read failed: " + error.to_string())
  }
  let preserved = match after_archive.get(unknown_part) {
    Some(value) => value
    None => fail("unknown part disappeared")
  }
  inspect(@utf8.decode(preserved), content=unknown_payload)
  for part_name in before_parts {
    if part_name == "word/document.xml" {
      continue
    }
    let before = match archive.get(part_name) {
      Some(value) => value.to_owned()
      None => fail("baseline part missing: " + part_name)
    }
    let after = match after_archive.get(part_name) {
      Some(value) => value.to_owned()
      None => fail("part disappeared after table splice: " + part_name)
    }
    inspect(before == after, content="true")
  }
  inspect(reopened_second.page_break_count(), content="2")
  let setup = reopened_second.page_setup()
  inspect(setup.paper == @mooffice_docx.A4, content="true")
  inspect(setup.orientation == @mooffice_docx.Portrait, content="true")
  inspect(reopened_second.page_count() >= 3, content="true")
  let mut images = 0
  for page in reopened_second.pages() {
    for item in page.items {
      match item {
        @mooffice_docx.MoDocPageItem::Image(image) if image.renderable =>
          images = images + 1
        _ => ()
      }
    }
  }
  inspect(images, content="2")
}

///|
fn table_m4_replace_all(
  text : String,
  old : String,
  replacement : String,
) -> String {
  let builder = StringBuilder()
  let mut remaining = text
  while true {
    match remaining.find(old) {
      Some(index) => {
        builder.write_string(remaining[0:index].to_owned())
        builder.write_string(replacement)
        remaining = remaining[index + old.length():].to_owned()
      }
      None => {
        builder.write_string(remaining)
        break
      }
    }
  }
  builder.to_string()
}

///|
test "inconsistent table columns keep diagnostics and render the document" {
  let base = table_m4_fixture()
  let bytes = base.save() catch {
    error => fail("base save failed: " + error.to_string())
  }
  let archive = @zip.read_all(Bytes::from_array(bytes[:]).exact_view()) catch {
    error => fail("zip read failed: " + error.to_string())
  }
  let document = match archive.get("word/document.xml") {
    Some(value) => value
    None => fail("document.xml missing")
  }
  let source = @utf8.decode(document) catch {
    _ => fail("document.xml is not UTF-8")
  }
  let extra_row = "<w:tr><w:tc><w:p><w:r><w:t>bad-row</w:t></w:r></w:p></w:tc></w:tr>"
  let patched = table_m4_replace_all(source, "</w:tbl>", extra_row + "</w:tbl>")
  if patched == source {
    fail("table close tag not found")
  }
  ignore(
    archive.replace("word/document.xml", @utf8.encode(patched).exact_view()),
  )
  let broken_bytes = @zip.write(archive, preserve=true) catch {
    error => fail("zip write failed: " + error.to_string())
  }
  let doc = @mooffice_docx.MoDoc::load(broken_bytes.to_fixedarray()) catch {
    error => fail("corrupt table document failed to open: " + error.to_string())
  }
  let table = match doc.table_at(0) {
    Some(value) => value
    None => fail("corrupt table missing")
  }
  inspect(table.rows, content="4")
  inspect(table.columns, content="3")
  inspect(table.editable, content="false")
  inspect(table.diagnostics.length() > 0, content="true")
  let mut width_diagnostic = false
  for note in table.diagnostics {
    if note.contains("不一致") {
      width_diagnostic = true
    }
  }
  inspect(width_diagnostic, content="true")
  inspect(doc.page_count() >= 1, content="true")
  let mut rejected = false
  let _ = doc.insert_table_row(table.id, 0, false) catch {
    _ => {
      rejected = true
      doc
    }
  }
  inspect(rejected, content="true")
}
