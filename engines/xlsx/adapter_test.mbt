///|
fn test_cell(
  workbook : @mooffice_xlsx.MoWorkbook,
  sheet : Int32,
  row : Int32,
  col : Int32,
) -> @mooffice_xlsx.MoCell? {
  workbook.cell_at(sheet, row, col)
}

///|
test "demo workbook has two sheets and CJK cell values" {
  let workbook = @mooffice_xlsx.MoWorkbook::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  inspect(workbook.sheet_count(), content="2")
  inspect(workbook.sheet_names() == ["概览", "数据"], content="true")
  let summary = workbook.sheet_at(0) catch {
    error => fail("sheet failed: " + error.to_string())
  }
  inspect(summary.name, content="概览")
  let title = match summary.cell(1, 1) {
    Some(cell) => cell.display
    None => fail("demo title cell missing")
  }
  inspect(title, content="MoOffice MoSheet 演示")
  let data = workbook.sheet_at(1) catch {
    error => fail("sheet failed: " + error.to_string())
  }
  let cjk = match data.cell(4, 1) {
    Some(cell) => cell.display
    None => fail("CJK cell missing")
  }
  inspect(cjk, content="CJK 测试")
  let boolean = match data.cell(6, 2) {
    Some(cell) => cell.display
    None => fail("boolean cell missing")
  }
  inspect(boolean, content="TRUE")
}

///|
test "checked-in fixture opens with formulas and styled header" {
  let workbook = @mooffice_xlsx.MoWorkbook::load_path(
    "../../fixtures/mooffice-demo.xlsx",
  ) catch {
    error => fail("fixture failed: " + error.to_string())
  }
  inspect(workbook.sheet_count(), content="2")
  let data = workbook.sheet_at(1) catch {
    error => fail("sheet failed: " + error.to_string())
  }
  let header = match data.cell(1, 1) {
    Some(cell) => cell
    None => fail("header cell missing")
  }
  inspect(header.display, content="项目")
  inspect(header.style.bold, content="true")
  inspect(header.style.fill_hex == Some("1F4E79"), content="true")
  let formula = match data.cell(2, 4) {
    Some(cell) => cell
    None => fail("formula cell missing")
  }
  inspect(formula.formula == Some("SUM(B2:C2)"), content="true")
  inspect(formula.raw, content="=SUM(B2:C2)")
  inspect(formula.display, content="200")
  let number = match data.cell(2, 2) {
    Some(cell) => cell
    None => fail("number cell missing")
  }
  inspect(number.kind == @mooffice_xlsx.Number, content="true")
}

///|
test "edit a non-title CJK cell, save, reopen, and retain it" {
  let workbook = @mooffice_xlsx.MoWorkbook::load_path(
    "../../fixtures/mooffice-demo.xlsx",
  ) catch {
    error => fail("fixture failed: " + error.to_string())
  }
  workbook.set_cell(1, 3, 1, "华南 已编辑") catch {
    error => fail("edit failed: " + error.to_string())
  }
  let immediate = match test_cell(workbook, 1, 3, 1) {
    Some(cell) => cell
    None => fail("edited cell missing before save")
  }
  inspect(immediate.display, content="华南 已编辑")
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let cell = match test_cell(reopened, 1, 3, 1) {
    Some(cell) => cell
    None => fail("edited cell missing")
  }
  inspect(cell.display, content="华南 已编辑")
}

///|
test "formula edit round-trips and evaluates with SUM" {
  let workbook = @mooffice_xlsx.MoWorkbook::load_path(
    "../../fixtures/mooffice-demo.xlsx",
  ) catch {
    error => fail("fixture failed: " + error.to_string())
  }
  workbook.set_cell(1, 5, 2, "=SUM(B2:B4)") catch {
    error => fail("formula edit failed: " + error.to_string())
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let cell = match test_cell(reopened, 1, 5, 2) {
    Some(cell) => cell
    None => fail("formula cell missing")
  }
  inspect(cell.formula == Some("SUM(B2:B4)"), content="true")
  inspect(cell.raw, content="=SUM(B2:B4)")
  inspect(cell.display, content="257.5")
}

///|
test "overwriting an existing formula refreshes the DTO immediately" {
  let workbook = @mooffice_xlsx.MoWorkbook::load_path(
    "../../fixtures/mooffice-demo.xlsx",
  ) catch {
    error => fail("fixture failed: " + error.to_string())
  }
  workbook.set_cell(1, 4, 4, "=SUM(B2:B4)") catch {
    error => fail("formula edit failed: " + error.to_string())
  }
  let cell = match test_cell(workbook, 1, 4, 4) {
    Some(cell) => cell
    None => fail("formula cell missing")
  }
  inspect(cell.formula == Some("SUM(B2:B4)"), content="true")
  inspect(cell.raw, content="=SUM(B2:B4)")
  inspect(cell.display, content="257.5")
}

///|
test "setting numeric, boolean, and text values persists types" {
  let workbook = @mooffice_xlsx.MoWorkbook::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  workbook.set_cell(0, 2, 2, "42.5") catch {
    _ => ()
  }
  workbook.set_cell(0, 2, 3, "TRUE") catch {
    _ => ()
  }
  workbook.set_cell(0, 2, 4, "中文字符串") catch {
    _ => ()
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let number = match test_cell(reopened, 0, 2, 2) {
    Some(cell) => cell
    None => fail("number missing")
  }
  inspect(number.kind == @mooffice_xlsx.Number, content="true")
  let boolean = match test_cell(reopened, 0, 2, 3) {
    Some(cell) => cell
    None => fail("boolean missing")
  }
  inspect(boolean.kind == @mooffice_xlsx.Bool, content="true")
  let text = match test_cell(reopened, 0, 2, 4) {
    Some(cell) => cell
    None => fail("text missing")
  }
  inspect(text.kind == @mooffice_xlsx.Text, content="true")
}

///|
test "sheet M1 fixture carries styles, dimensions, merges and copy source" {
  let workbook = @mooffice_xlsx.sheet_fixture() catch {
    error => fail("sheet fixture failed: " + error.to_string())
  }
  let sheet = workbook.sheet_at(0) catch {
    error => fail("sheet fixture sheet failed: " + error.to_string())
  }
  let header = match sheet.cell(1, 1) {
    Some(cell) => cell
    None => fail("fixture header missing")
  }
  inspect(header.display, content="项目")
  inspect(header.style.bold, content="true")
  inspect(header.style.fill_hex == Some("1F4E79"), content="true")
  inspect(header.style.align == Some("center"), content="true")
  inspect(header.style.style_id is Some(_), content="true")
  inspect(sheet.row_height(1), content="30")
  inspect(sheet.row_height(2), content="24")
  inspect(sheet.col_width(1), content="18")
  inspect(sheet.col_width(2), content="11")
  inspect(sheet.merged_ranges.contains("A10:C10"), content="true")
  let b7 = match sheet.cell(7, 2) {
    Some(cell) => cell
    None => fail("copy source B7 missing")
  }
  inspect(
    match b7.value {
      @mooffice_xlsx.MoValueNumber(value) => value == 42.0
      _ => false
    },
    content="true",
  )
  inspect(sheet.cell(7, 3) is None, content="true")
  let d7 = match sheet.cell(7, 4) {
    Some(cell) => cell
    None => fail("copy source D7 missing")
  }
  inspect(d7.formula == Some("SUM(B2:B4)"), content="true")
  let bool = match sheet.cell(8, 3) {
    Some(cell) => cell
    None => fail("copy source C8 missing")
  }
  inspect(
    match bool.value {
      @mooffice_xlsx.MoValueBool(value) => value
      _ => false
    },
    content="true",
  )
  let total = match sheet.cell(5, 2) {
    Some(cell) => cell
    None => fail("total B5 missing")
  }
  inspect(total.style.has_border, content="true")
  inspect(total.style.number_format == Some("builtin:2"), content="true")
}

///|
test "typed range writes save and reopen without touching other cells" {
  let workbook = @mooffice_xlsx.sheet_fixture() catch {
    error => fail("sheet fixture failed: " + error.to_string())
  }
  let untouched = match workbook.cell_at(0, 11, 1) {
    Some(cell) => cell.display
    None => fail("fixture note cell missing")
  }
  let values : Array[Array[@mooffice_xlsx.MoCellValue]] = [
    [
      @mooffice_xlsx.MoValueText("甲"),
      @mooffice_xlsx.MoValueNumber(1.5),
      @mooffice_xlsx.MoValueBool(true),
    ],
    [
      @mooffice_xlsx.MoValueFormula("=SUM(B2:B4)"),
      @mooffice_xlsx.MoValueEmpty,
      @mooffice_xlsx.MoValueText("乙"),
    ],
  ]
  workbook.set_range(0, 12, 1, values) catch {
    error => fail("range write failed: " + error.to_string())
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let a12 = match reopened.cell_at(0, 12, 1) {
    Some(cell) => cell
    None => fail("A12 missing")
  }
  inspect(
    match a12.value {
      @mooffice_xlsx.MoValueText(text) => text == "甲"
      _ => false
    },
    content="true",
  )
  let b12 = match reopened.cell_at(0, 12, 2) {
    Some(cell) => cell
    None => fail("B12 missing")
  }
  inspect(
    match b12.value {
      @mooffice_xlsx.MoValueNumber(value) => value == 1.5
      _ => false
    },
    content="true",
  )
  let c12 = match reopened.cell_at(0, 12, 3) {
    Some(cell) => cell
    None => fail("C12 missing")
  }
  inspect(
    match c12.value {
      @mooffice_xlsx.MoValueBool(value) => value
      _ => false
    },
    content="true",
  )
  let d12 = match reopened.cell_at(0, 13, 1) {
    Some(cell) => cell
    None => fail("D12 missing")
  }
  inspect(d12.formula == Some("SUM(B2:B4)"), content="true")
  inspect(d12.display, content="257.5")
  inspect(reopened.cell_at(0, 13, 2) is None, content="true")
  let note = match reopened.cell_at(0, 11, 1) {
    Some(cell) => cell.display
    None => fail("fixture note cell lost")
  }
  inspect(note == untouched, content="true")
  let merged = reopened.sheet_at(0) catch {
    error => fail("reopened sheet failed: " + error.to_string())
  }
  inspect(merged.merged_ranges.contains("A10:C10"), content="true")
}

///|
test "style edits preserve unedited style components across save" {
  let workbook = @mooffice_xlsx.sheet_fixture() catch {
    error => fail("sheet fixture failed: " + error.to_string())
  }
  workbook.set_style_range(0, 1, 1, 1, 1, @mooffice_xlsx.Italic(true)) catch {
    error => fail("italic edit failed: " + error.to_string())
  }
  workbook.set_style_range(0, 5, 2, 5, 2, @mooffice_xlsx.FontSize(14.0)) catch {
    error => fail("size edit failed: " + error.to_string())
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let header = match reopened.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("header missing after style edit")
  }
  inspect(header.style.italic, content="true")
  inspect(header.style.bold, content="true")
  inspect(header.style.fill_hex == Some("1F4E79"), content="true")
  inspect(header.style.align == Some("center"), content="true")
  let total = match reopened.cell_at(0, 5, 2) {
    Some(cell) => cell
    None => fail("total missing after style edit")
  }
  inspect(total.style.bold, content="true")
  inspect(total.style.font_size_pt == Some(14.0), content="true")
  inspect(total.style.fill_hex == Some("FFF2CC"), content="true")
  inspect(total.style.has_border, content="true")
  inspect(total.style.number_format == Some("builtin:2"), content="true")
}

///|
test "row heights and column widths round-trip exactly in points and chars" {
  let workbook = @mooffice_xlsx.sheet_fixture() catch {
    error => fail("sheet fixture failed: " + error.to_string())
  }
  workbook.set_row_height(0, 3, 36.5) catch {
    error => fail("row height failed: " + error.to_string())
  }
  workbook.set_col_width(0, 1, 24.5) catch {
    error => fail("col width failed: " + error.to_string())
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let row = reopened.row_height(0, 3) catch {
    error => fail("row height read failed: " + error.to_string())
  }
  inspect(row, content="36.5")
  let col = reopened.col_width(0, 1) catch {
    error => fail("col width read failed: " + error.to_string())
  }
  inspect(col, content="24.5")
  let unset_row = reopened.row_height(0, 9) catch {
    error => fail("default row height read failed: " + error.to_string())
  }
  inspect(unset_row, content="15")
}

///|
test "clearing a range keeps the cell style so later paste can preserve it" {
  let workbook = @mooffice_xlsx.sheet_fixture() catch {
    error => fail("sheet fixture failed: " + error.to_string())
  }
  workbook.clear_range(0, 1, 1, 1, 1) catch {
    error => fail("clear failed: " + error.to_string())
  }
  let cell = match workbook.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("styled blank cell was dropped after clear")
  }
  inspect(cell.raw, content="")
  inspect(cell.style.style_id is Some(_), content="true")
  inspect(cell.style.fill_hex == Some("1F4E79"), content="true")
}
