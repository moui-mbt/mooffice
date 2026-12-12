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
