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

///|
test "M2 fixture has three sheets with formulas formats errors and stale cache" {
  let workbook = @mooffice_xlsx.MoWorkbook::load_path(
    "../../fixtures/mooffice-sheet.xlsx",
  ) catch {
    error => fail("fixture failed: " + error.to_string())
  }
  inspect(
    workbook.sheet_names() == ["M1 证据", "计算", "汇总"],
    content="true",
  )
  let calc = workbook.sheet_at(1) catch {
    error => fail("calc sheet failed: " + error.to_string())
  }
  inspect(calc.used_range.address(), content="A1:E7")
  let value = fn(row : Int32, col : Int32) -> @mooffice_xlsx.MoCell raise {
    match calc.cell(row, col) {
      Some(cell) => cell
      None =>
        fail("calc cell missing at " + row.to_string() + "," + col.to_string())
    }
  }
  inspect(value(3, 1).display, content="5")
  inspect(value(1, 2).display, content="10")
  inspect(value(1, 3).display, content="15")
  inspect(value(2, 4).formatted_display, content="1234.50")
  inspect(value(3, 4).formatted_display, content="12.34%")
  inspect(value(4, 4).formatted_display.contains("¥"), content="true")
  inspect(value(1, 5).formatted_display.contains("$"), content="true")
  let summary = workbook.sheet_at(2) catch {
    error => fail("summary sheet failed: " + error.to_string())
  }
  inspect(summary.used_range.address(), content="A1:E5")
  let summary_cell = fn(
    row : Int32,
    col : Int32,
  ) -> @mooffice_xlsx.MoCell raise {
    match summary.cell(row, col) {
      Some(cell) => cell
      None => fail("summary cell missing")
    }
  }
  inspect(summary_cell(2, 2).display, content="6")
  inspect(summary_cell(3, 2).display, content="7")
  inspect(summary_cell(4, 2).display, content="#DIV/0!")
  inspect(summary_cell(5, 2).display.has_prefix("#"), content="true")
  inspect(summary_cell(4, 4).display, content="#CYCLE!")
  inspect(summary_cell(2, 5).display, content="102")
  inspect(summary_cell(2, 5).cached_display == Some("999"), content="true")
  inspect(workbook.recalc_info().cycle_count >= 1, content="true")
}

///|
test "formula recalculation evaluates chains absolute and quoted cross-sheet refs" {
  let workbook = @mbtexcel.new_workbook()
  let calc = workbook.add_sheet("计算") catch {
    error => fail("calc sheet failed: " + @debug.to_string(error))
  }
  let summary = workbook.add_sheet("汇总") catch {
    error => fail("summary sheet failed: " + @debug.to_string(error))
  }
  calc.set_cell_value("A1", @xlsx.Numeric(2.0)) catch {
    error => fail("A1 failed: " + @debug.to_string(error))
  }
  calc.set_cell_value("A2", @xlsx.Numeric(3.0)) catch {
    error => fail("A2 failed: " + @debug.to_string(error))
  }
  calc.set_cell_formula("A3", "SUM(A1:A2)", value="0") catch {
    error => fail("A3 failed: " + @debug.to_string(error))
  }
  calc.set_cell_formula("B1", "A3*2", value="0") catch {
    error => fail("B1 failed: " + @debug.to_string(error))
  }
  calc.set_cell_formula("C1", "$A$3+10", value="0") catch {
    error => fail("C1 failed: " + @debug.to_string(error))
  }
  summary.set_cell_formula("B2", "'计算'!A3+1", value="0") catch {
    error => fail("B2 failed: " + @debug.to_string(error))
  }
  summary.set_cell_formula("C2", "'计算'!$A$3+2", value="0") catch {
    error => fail("C2 failed: " + @debug.to_string(error))
  }
  let raw = @mbtexcel.write(workbook) catch {
    error => fail("write failed: " + @debug.to_string(error))
  }
  let model = @mooffice_xlsx.MoWorkbook::load(raw.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let formula_at = fn(sheet : Int32, row : Int32, col : Int32) -> String {
    match model.cell_at(sheet, row, col) {
      Some(cell) => cell.display
      None => "<missing>"
    }
  }
  inspect(formula_at(0, 3, 1), content="5")
  inspect(formula_at(0, 1, 2), content="10")
  inspect(formula_at(0, 1, 3), content="15")
  inspect(formula_at(1, 2, 2), content="6")
  inspect(formula_at(1, 2, 3), content="7")
  inspect(model.recalc_info().formula_count, content="5")
  model.set_cell_value(0, 1, 1, @mooffice_xlsx.MoValueNumber(7.0)) catch {
    error => fail("edit failed: " + error.to_string())
  }
  inspect(formula_at(0, 3, 1), content="10")
  inspect(formula_at(0, 1, 2), content="20")
  inspect(formula_at(1, 2, 2), content="11")
  let bytes = model.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_b2 = match reopened.cell_at(1, 2, 2) {
    Some(cell) => cell
    None => fail("B2 missing after reopen")
  }
  inspect(reopened_b2.display, content="11")
  inspect(reopened_b2.formula == Some("'计算'!A3+1"), content="true")
  inspect(reopened_b2.cached_display == Some("11"), content="true")
}

///|
test "formula errors are readable and cycles are detected without hanging" {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("错误") catch {
    error => fail("error sheet failed: " + @debug.to_string(error))
  }
  let formulas : Array[(String, String)] = [
    ("A1", "1/0"),
    ("A2", "'不存在'!A1"),
    ("A3", "1+"),
    ("A4", "A4+1"),
  ]
  for pair in formulas {
    let (reference, formula) = pair
    sheet.set_cell_formula(reference, formula, value="0") catch {
      error => fail(reference + " failed: " + @debug.to_string(error))
    }
  }
  let raw = @mbtexcel.write(workbook) catch {
    error => fail("write failed: " + @debug.to_string(error))
  }
  let model = @mooffice_xlsx.MoWorkbook::load(raw.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let a1 = match model.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("A1 missing")
  }
  inspect(a1.error is Some(_), content="true")
  inspect(a1.display, content="#DIV/0!")
  let a2 = match model.cell_at(0, 2, 1) {
    Some(cell) => cell
    None => fail("A2 missing")
  }
  inspect(a2.error is Some(_), content="true")
  inspect(a2.display.has_prefix("#"), content="true")
  let a3 = match model.cell_at(0, 3, 1) {
    Some(cell) => cell
    None => fail("A3 missing")
  }
  inspect(a3.error is Some(_), content="true")
  inspect(a3.display.has_prefix("#"), content="true")
  let a4 = match model.cell_at(0, 4, 1) {
    Some(cell) => cell
    None => fail("A4 missing")
  }
  inspect(a4.display, content="#CYCLE!")
  inspect(a4.error is Some(_), content="true")
  let cycle = match a4.error {
    Some(error) => error
    None => fail("cycle error missing")
  }
  inspect(cycle.cycle, content="true")
  let info = model.recalc_info()
  inspect(info.cycle_count >= 1, content="true")
  inspect(info.error_count >= 3, content="true")
}

///|
test "stale cached formula values are replaced by fresh recalculation" {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("缓存") catch {
    error => fail("cache sheet failed: " + @debug.to_string(error))
  }
  sheet.set_cell_value("A1", @xlsx.Numeric(1.0)) catch {
    error => fail("A1 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_value("A2", @xlsx.Numeric(2.0)) catch {
    error => fail("A2 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_formula("B1", "SUM(A1:A2)", value="999") catch {
    error => fail("B1 failed: " + @debug.to_string(error))
  }
  let bytes = @mbtexcel.write(workbook) catch {
    error => fail("write failed: " + @debug.to_string(error))
  }
  let model = @mooffice_xlsx.MoWorkbook::load(bytes.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let cell = match model.cell_at(0, 1, 2) {
    Some(cell) => cell
    None => fail("B1 missing")
  }
  inspect(cell.display, content="3")
  inspect(cell.formatted_display, content="3")
  inspect(cell.cached_display == Some("999"), content="true")
}

///|
test "number formats format numeric cells only and preserve M1 styles" {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("格式") catch {
    error => fail("format sheet failed: " + @debug.to_string(error))
  }
  sheet.set_cell_value("A1", @xlsx.Numeric(1234.5)) catch {
    error => fail("A1 failed: " + @debug.to_string(error))
  }
  sheet.set_cell("A2", "文本") catch {
    error => fail("A2 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_value("A3", @xlsx.Bool(true)) catch {
    error => fail("A3 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_formula("A4", "1/0", value="0") catch {
    error => fail("A4 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_formula("A5", "A1*2", value="0") catch {
    error => fail("A5 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_value("B1", @xlsx.Numeric(0.1234)) catch {
    error => fail("B1 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_value("C1", @xlsx.Numeric(1234.5)) catch {
    error => fail("C1 failed: " + @debug.to_string(error))
  }
  sheet.set_cell_value("D1", @xlsx.Numeric(1234.5)) catch {
    error => fail("D1 failed: " + @debug.to_string(error))
  }
  let raw = @mbtexcel.write(workbook) catch {
    error => fail("write failed: " + @debug.to_string(error))
  }
  let model = @mooffice_xlsx.MoWorkbook::load(raw.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  model.set_style_range(0, 1, 1, 1, 1, @mooffice_xlsx.Bold(true)) catch {
    error => fail("bold failed: " + error.to_string())
  }
  model.set_style_range(0, 1, 1, 1, 1, @mooffice_xlsx.FillColor("FFF2CC")) catch {
    error => fail("fill failed: " + error.to_string())
  }
  model.set_number_format_range(0, 1, 1, 5, 1, @mooffice_xlsx.Fixed2) catch {
    error => fail("fixed2 failed: " + error.to_string())
  }
  model.set_number_format_range(0, 1, 2, 1, 2, @mooffice_xlsx.Percent2) catch {
    error => fail("percent failed: " + error.to_string())
  }
  model.set_number_format_range(0, 1, 3, 1, 3, @mooffice_xlsx.CurrencyYen) catch {
    error => fail("yen failed: " + error.to_string())
  }
  model.set_number_format_range(0, 1, 4, 1, 4, @mooffice_xlsx.CurrencyDollar) catch {
    error => fail("dollar failed: " + error.to_string())
  }
  let text_of = fn(row : Int32, col : Int32) -> String {
    match model.cell_at(0, row, col) {
      Some(cell) => cell.formatted_display
      None => "<missing>"
    }
  }
  inspect(text_of(1, 1), content="1234.50")
  inspect(text_of(2, 1), content="文本")
  inspect(text_of(3, 1), content="TRUE")
  inspect(text_of(4, 1), content="#DIV/0!")
  inspect(text_of(5, 1), content="2469.00")
  inspect(text_of(1, 2), content="12.34%")
  inspect(text_of(1, 3).contains("¥"), content="true")
  inspect(text_of(1, 3).contains("1,234.50"), content="true")
  inspect(text_of(1, 4).contains("$"), content="true")
  let a1 = match model.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("A1 missing")
  }
  inspect(a1.style.bold, content="true")
  inspect(a1.style.fill_hex == Some("FFF2CC"), content="true")
  inspect(a1.style.number_format_kind == @mooffice_xlsx.Fixed2, content="true")
  let bytes = model.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_a1 = match reopened.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("A1 missing after reopen")
  }
  inspect(reopened_a1.formatted_display, content="1234.50")
  inspect(reopened_a1.style.bold, content="true")
  inspect(reopened_a1.style.fill_hex == Some("FFF2CC"), content="true")
  inspect(
    reopened_a1.style.number_format_kind == @mooffice_xlsx.Fixed2,
    content="true",
  )
}

///|
test "sheet lifecycle creates unique names, rejects conflicts, and round-trips" {
  let model = @mooffice_xlsx.MoWorkbook::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let index = model.add_sheet_default() catch {
    error => fail("add failed: " + error.to_string())
  }
  inspect(index, content="2")
  inspect(model.sheet_names() == ["概览", "数据", "Sheet3"], content="true")
  inspect(model.active_sheet_index(), content="2")
  let duplicate_error = Ref("")
  ignore(
    model.add_sheet("Sheet3") catch {
      error => {
        duplicate_error.val = error.to_string()
        0
      }
    },
  )
  let duplicate_message = duplicate_error.val
  inspect(duplicate_message.contains("已存在"), content="true")
  let empty_error = Ref("")
  ignore(
    model.add_sheet("") catch {
      error => {
        empty_error.val = error.to_string()
        0
      }
    },
  )
  let empty_message = empty_error.val
  inspect(empty_message.contains("不能为空"), content="true")
  let illegal_error = Ref("")
  ignore(
    model.add_sheet("a/b") catch {
      error => {
        illegal_error.val = error.to_string()
        0
      }
    },
  )
  let illegal_message = illegal_error.val
  inspect(illegal_message.contains("不能包含"), content="true")
  let long_name = "12345678901234567890123456789012"
  let long_error = Ref("")
  ignore(
    model.add_sheet(long_name) catch {
      error => {
        long_error.val = error.to_string()
        0
      }
    },
  )
  let long_message = long_error.val
  inspect(long_message.contains("31"), content="true")
  model.rename_sheet(2, "归档") catch {
    error => fail("rename failed: " + error.to_string())
  }
  inspect(model.sheet_names() == ["概览", "数据", "归档"], content="true")
  let bytes = model.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_xlsx.MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(
    reopened.sheet_names() == ["概览", "数据", "归档"],
    content="true",
  )
  inspect(reopened.active_sheet_index(), content="2")
  reopened.delete_sheet(2) catch {
    error => fail("delete failed: " + error.to_string())
  }
  inspect(reopened.sheet_count(), content="2")
  inspect(reopened.active_sheet_index(), content="1")
  reopened.delete_sheet(1) catch {
    error => fail("second delete failed: " + error.to_string())
  }
  let last_error = Ref("")
  ignore(
    reopened.delete_sheet(0) catch {
      error => last_error.val = error.to_string()
    },
  )
  let last_message = last_error.val
  inspect(last_message.contains("最后一个"), content="true")
}

///|
test "renaming a sheet referenced by a formula is rejected instead of breaking refs" {
  let workbook = @mbtexcel.new_workbook()
  let calc = workbook.add_sheet("计算") catch {
    error => fail("calc sheet failed: " + @debug.to_string(error))
  }
  let summary = workbook.add_sheet("汇总") catch {
    error => fail("summary sheet failed: " + @debug.to_string(error))
  }
  calc.set_cell_value("A1", @xlsx.Numeric(4.0)) catch {
    error => fail("A1 failed: " + @debug.to_string(error))
  }
  summary.set_cell_formula("B1", "'计算'!A1+1", value="0") catch {
    error => fail("B1 failed: " + @debug.to_string(error))
  }
  let raw = @mbtexcel.write(workbook) catch {
    error => fail("write failed: " + @debug.to_string(error))
  }
  let model = @mooffice_xlsx.MoWorkbook::load(raw.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  inspect(model.sheet_name_in_formulas("计算"), content="true")
  let rename_error = Ref("")
  model.rename_sheet(0, "数据源") catch {
    error => rename_error.val = error.to_string()
  }
  let message = rename_error.val
  inspect(message.contains("公式引用"), content="true")
  inspect(model.sheet_names() == ["计算", "汇总"], content="true")
  model.rename_sheet(1, "结果") catch {
    error => fail("unreferenced rename failed: " + error.to_string())
  }
  inspect(model.sheet_names() == ["计算", "结果"], content="true")
  let cell = match model.cell_at(1, 1, 2) {
    Some(cell) => cell
    None => fail("B1 missing")
  }
  inspect(cell.display, content="5")
}

///|
test "recalculation stops at the formula cap and reports #LIMIT!" {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("上限") catch {
    error => fail("limit sheet failed: " + @debug.to_string(error))
  }
  for row in [1, 2, 3] {
    sheet.set_cell_formula("A\{row}", "1+1", value="0") catch {
      error => fail("formula failed: " + @debug.to_string(error))
    }
  }
  let raw = @mbtexcel.write(workbook) catch {
    error => fail("write failed: " + @debug.to_string(error))
  }
  let model = @mooffice_xlsx.MoWorkbook::load(raw.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let info = model.recalculate_with_limit(2)
  inspect(info.formula_count, content="3")
  inspect(info.evaluated_count, content="2")
  inspect(info.limit_hit, content="true")
  inspect(info.limit, content="2")
  inspect(info.message().contains("上限"), content="true")
  let mut limit_cells = 0
  for row in [1, 2, 3] {
    match model.cell_at(0, row, 1) {
      Some(cell) =>
        if cell.display == "#LIMIT!" {
          limit_cells = limit_cells + 1
        }
      None => ()
    }
  }
  inspect(limit_cells, content="1")
}

///|
test "loading a workbook over the formula cap marks excess formulas #LIMIT!" {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("大批量") catch {
    error => fail("limit load sheet failed: " + @debug.to_string(error))
  }
  for index in 0..<4100 {
    let reference = "A\{(index + 1)}"
    sheet.set_cell_formula(reference, "1+1", value="0") catch {
      error => fail(reference + " failed: " + @debug.to_string(error))
    }
  }
  let raw = @mbtexcel.write(workbook) catch {
    error => fail("write failed: " + @debug.to_string(error))
  }
  let model = @mooffice_xlsx.MoWorkbook::load(raw.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let info = model.recalc_info()
  inspect(info.formula_count, content="4100")
  inspect(info.evaluated_count, content="4096")
  inspect(info.limit_hit, content="true")
  inspect(info.limit, content="4096")
  let mut limit_cells = 0
  let mut row = 1
  while row <= 4100 {
    match model.cell_at(0, row, 1) {
      Some(cell) =>
        if cell.display == "#LIMIT!" {
          limit_cells = limit_cells + 1
        }
      None => ()
    }
    row = row + 1
  }
  inspect(limit_cells, content="4")
}
