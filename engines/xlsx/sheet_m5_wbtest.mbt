///|
fn m5_load_fixture() -> MoWorkbook raise {
  MoWorkbook::load_path("../../fixtures/mooffice-sheet-m5.xlsx") catch {
    error => fail("M5 fixture load failed: " + error.to_string())
  }
}

///|
fn m5_sheet_index(workbook : MoWorkbook, name : String) -> Int32 raise {
  for index, candidate in workbook.sheet_names() {
    if candidate == name {
      return index
    }
  }
  fail("sheet not found: " + name)
}

///|
fn m5_sheet(workbook : MoWorkbook, name : String) -> MoSheet raise {
  let index = m5_sheet_index(workbook, name)
  workbook.sheet_at(index) catch {
    error => fail("sheet read failed: " + error.to_string())
  }
}

///|
fn m5_cell(
  workbook : MoWorkbook,
  sheet : Int32,
  row : Int32,
  col : Int32,
) -> MoCell raise {
  match workbook.cell_at(sheet, row, col) {
    Some(cell) => cell
    None => fail("cell missing at " + MoCellAddress::new(row, col).ref_name())
  }
}

///|
fn m5_options(
  query : String,
  replacement : String,
  match_case : Bool,
  whole_cell : Bool,
  scope : MoFindScope,
  include_formulas : Bool,
) -> MoFindOptions {
  { query, replacement, match_case, whole_cell, scope, include_formulas, }
}

///|
fn m5_sheet_options(
  query : String,
  replacement : String,
  match_case : Bool,
  whole_cell : Bool,
  include_formulas : Bool,
) -> MoFindOptions {
  m5_options(
    query,
    replacement,
    match_case,
    whole_cell,
    FindCurrentSheet,
    include_formulas,
  )
}

///|
fn m5_addresses(results : Array[MoFindResult]) -> Array[String] {
  let addresses : Array[String] = []
  for result in results {
    addresses.push(result.address.ref_name())
  }
  addresses
}

///|
fn m5_display(
  workbook : MoWorkbook,
  sheet : Int32,
  row : Int32,
  col : Int32,
) -> String raise {
  m5_cell(workbook, sheet, row, col).formatted_display
}

///|
fn m5_sort_error(
  workbook : MoWorkbook,
  sheet : Int32,
  spec : MoSortSpec,
) -> String? {
  let attempt : Result[Int32, String] = Ok(workbook.sort_range(sheet, spec)) catch {
    error => Err(error.to_string())
  }
  match attempt {
    Ok(_) => None
    Err(message) => Some(message)
  }
}

///|
test "M5 fixture keeps M0-M4 sheets and exposes M5 evidence" {
  let workbook = m5_load_fixture()
  inspect(workbook.sheet_count(), content="6")
  inspect(workbook.active_sheet_index(), content="5")
  inspect(workbook.sheet_names()[5], content="M5 查找排序筛选")

  let m5 = m5_sheet(workbook, "M5 查找排序筛选")
  inspect(m5.used_range.last_row, content="8")
  inspect(m5.used_range.last_col, content="8")
  inspect(m5.cell(1, 1).unwrap().formatted_display, content="地区")
  inspect(m5.cell(1, 2).unwrap().formatted_display, content="数量")
  inspect(m5.cell(2, 2).unwrap().kind == Number, content="true")
  inspect(
    m5.cell(2, 2).unwrap().style.number_format_kind == Fixed2,
    content="true",
  )
  inspect(m5.cell(2, 3).unwrap().kind == Bool, content="true")
  inspect(m5.cell(4, 2).unwrap().value == MoValueEmpty, content="true")
  inspect(m5.cell(6, 8).unwrap().formula == Some("UPPER(F2)"), content="true")
  inspect(m5.cell(6, 8).unwrap().formatted_display, content="ALPHA")

  let m3 = m5_sheet(workbook, "M3 图表与条件格式")
  inspect(m3.chart_count(), content="3")
  inspect(m3.conditional_format_count(), content="4")
  inspect(m3.freeze_rows(), content="1")
  inspect(m3.freeze_cols(), content="1")

  let m4 = m5_sheet(workbook, "M4 合并验证批注")
  inspect(m4.merged_cells.length(), content="1")
  inspect(m4.merged_cells[0].address(), content="A1:C1")
  inspect(m4.data_validations.length(), content="3")
  inspect(m4.comments.length(), content="2")
}

///|
test "M5 find filters case whole cell scope and formula text" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let case_insensitive = workbook.find_all(
    sheet,
    m5_sheet_options("apple", "", false, false, false),
  )
  inspect(case_insensitive.length(), content="2")
  inspect(m5_addresses(case_insensitive) == ["F4", "G4"], content="true")

  let case_sensitive = workbook.find_all(
    sheet,
    m5_sheet_options("Apple", "", true, false, false),
  )
  inspect(case_sensitive.length(), content="2")
  inspect(m5_addresses(case_sensitive) == ["F4", "G4"], content="true")

  let exact_case_alpha = workbook.find_all(
    sheet,
    m5_sheet_options("Alpha", "", true, false, false),
  )
  inspect(m5_addresses(exact_case_alpha) == ["F2"], content="true")
  let folded_alpha = workbook.find_all(
    sheet,
    m5_sheet_options("Alpha", "", false, false, false),
  )
  inspect(m5_addresses(folded_alpha) == ["F2", "F3", "H6"], content="true")

  let cjk_whole = workbook.find_all(
    sheet,
    m5_sheet_options("苹果派", "", true, true, false),
  )
  inspect(cjk_whole.length(), content="2")
  inspect(m5_addresses(cjk_whole) == ["F5", "F6"], content="true")
  let whole_apple = workbook.find_all(
    sheet,
    m5_sheet_options("apple", "", false, true, false),
  )
  inspect(whole_apple.length(), content="0")

  let selection_scope = FindCurrentSelection(MoCellRange::new(1, 6, 2, 8))
  let selected = workbook.find_all(
    sheet,
    m5_options("alpha", "", false, false, selection_scope, false),
  )
  inspect(selected.length(), content="1")
  inspect(selected[0].address.ref_name(), content="F2")

  let formula_display = workbook.find_all(
    sheet,
    m5_sheet_options("ALPHA", "", true, false, false),
  )
  inspect(formula_display.length(), content="1")
  let formula_hit = formula_display[0]
  inspect(formula_hit.address.ref_name(), content="H6")
  inspect(formula_hit.is_formula, content="true")
  inspect(formula_hit.formula_text == Some("=UPPER(F2)"), content="true")
  inspect(formula_hit.display_text, content="ALPHA")
  inspect(formula_hit.replaceable, content="false")
  inspect(formula_hit.diagnostic is Some(_), content="true")

  let display_only_formula = workbook.find_all(
    sheet,
    m5_sheet_options("ALPHA", "=LOWER(F2)", true, false, true),
  )
  inspect(display_only_formula.length(), content="1")
  inspect(display_only_formula[0].replaceable, content="false")
  inspect(
    display_only_formula[0].diagnostic.unwrap().contains("仅显示值"),
    content="true",
  )

  let formula_text = workbook.find_all(
    sheet,
    m5_sheet_options("UPPER", "", true, false, true),
  )
  inspect(formula_text.length(), content="1")
  inspect(formula_text[0].match_text, content="=UPPER(F2)")
  inspect(formula_text[0].formula_text == Some("=UPPER(F2)"), content="true")
}

///|
test "M5 find next and previous advance and wrap row major" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let options = m5_sheet_options("苹果派", "", true, true, false)
  let first = workbook.find_next(sheet, options, 1, 1)
  inspect(first.unwrap().address.ref_name(), content="F5")
  let second = workbook.find_next(sheet, options, 5, 6)
  inspect(second.unwrap().address.ref_name(), content="F6")
  let wrapped = workbook.find_next(sheet, options, 6, 8)
  inspect(wrapped.unwrap().address.ref_name(), content="F5")

  let previous_wrap = workbook.find_previous(sheet, options, 5, 6)
  inspect(previous_wrap.unwrap().address.ref_name(), content="F6")
  let previous = workbook.find_previous(sheet, options, 6, 8)
  inspect(previous.unwrap().address.ref_name(), content="F6")

  let missing = workbook.find_next(
    sheet,
    m5_sheet_options("不存在", "", true, false, false),
    1,
    1,
  )
  inspect(missing is None, content="true")
}

///|
test "M5 replace current keeps number type style format comment and validation" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let before = m5_cell(workbook, sheet, 2, 2)
  workbook.add_cell_comment(sheet, 2, 2, "", "替换后保留批注") catch {
    error => fail("comment add failed: " + error.to_string())
  }
  workbook.apply_list_validation(sheet, 4, 4, 5, 4, ["是", "否"], false) catch {
    error => fail("validation add failed: " + error.to_string())
  }
  let summary = workbook.replace_at(
    sheet,
    m5_sheet_options("30.00", "45.5", true, true, false),
    2,
    2,
  )
  inspect(summary.matched_count, content="1")
  inspect(summary.replaced_count, content="1")
  inspect(summary.skipped_count, content="0")
  let after = m5_cell(workbook, sheet, 2, 2)
  inspect(after.kind == Number, content="true")
  inspect(after.formatted_display, content="45.50")
  inspect(
    match after.value {
      MoValueNumber(value) => value == 45.5
      _ => false
    },
    content="true",
  )
  inspect(after.style.style_id == before.style.style_id, content="true")
  inspect(
    after.style.number_format_kind == before.style.number_format_kind,
    content="true",
  )
  inspect(
    after.style.number_format == before.style.number_format,
    content="true",
  )
  let comment = m5_sheet(workbook, "M5 查找排序筛选")
    .comment_at(2, 2)
    .unwrap()
  inspect(comment.text.contains("替换后保留批注"), content="true")
  inspect(
    m5_sheet(workbook, "M5 查找排序筛选").data_validations.length(),
    content="1",
  )

  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_b2 = m5_cell(reopened, sheet, 2, 2)
  inspect(reopened_b2.kind == Number, content="true")
  inspect(reopened_b2.formatted_display, content="45.50")
  inspect(reopened_b2.style.style_id == before.style.style_id, content="true")
  inspect(
    m5_sheet(reopened, "M5 查找排序筛选").comment_at(2, 2).unwrap().text.contains(
      "替换后保留批注",
    ),
    content="true",
  )
}

///|
test "M5 formula replacement skips unsafe values and recalcs legal formula" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let skipped = workbook.replace_at(
    sheet,
    m5_sheet_options("=UPPER(F2)", "LOWER(F2)", true, true, true),
    6,
    8,
  )
  inspect(skipped.matched_count, content="1")
  inspect(skipped.replaced_count, content="0")
  inspect(skipped.skipped_count, content="1")
  inspect(skipped.diagnostic is Some(_), content="true")
  inspect(
    m5_cell(workbook, sheet, 6, 8).formula == Some("UPPER(F2)"),
    content="true",
  )

  let display_skip = workbook.replace_at(
    sheet,
    m5_sheet_options("ALPHA", "Beta", true, false, false),
    6,
    8,
  )
  inspect(display_skip.replaced_count, content="0")
  inspect(display_skip.skipped_count, content="1")
  inspect(
    m5_cell(workbook, sheet, 6, 8).formula == Some("UPPER(F2)"),
    content="true",
  )

  let replaced = workbook.replace_at(
    sheet,
    m5_sheet_options("=UPPER(F2)", "=LOWER(F2)", true, true, true),
    6,
    8,
  )
  inspect(replaced.replaced_count, content="1")
  let formula_cell = m5_cell(workbook, sheet, 6, 8)
  inspect(formula_cell.formula == Some("LOWER(F2)"), content="true")
  inspect(formula_cell.formatted_display, content="alpha")

  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_formula = m5_cell(reopened, sheet, 6, 8)
  inspect(reopened_formula.formula == Some("LOWER(F2)"), content="true")
  inspect(reopened_formula.formatted_display, content="alpha")
}

///|
test "M5 replace all counts replacements" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let summary = workbook.replace_all(
    sheet,
    m5_sheet_options("Alpha", "Beta", false, false, false),
  )
  inspect(summary.matched_count, content="3")
  inspect(summary.replaced_count, content="2")
  inspect(summary.skipped_count, content="1")
  inspect(summary.diagnostic is Some(_), content="true")
  inspect(m5_display(workbook, sheet, 2, 6), content="Beta")
  inspect(m5_display(workbook, sheet, 3, 6), content="Beta")
  inspect(m5_display(workbook, sheet, 4, 6), content="Apple pie")
  inspect(
    m5_cell(workbook, sheet, 6, 8).formula == Some("UPPER(F2)"),
    content="true",
  )
  inspect(m5_display(workbook, sheet, 6, 8), content="BETA")

  let cjk = workbook.replace_all(
    sheet,
    m5_sheet_options("苹果派", "橘子", true, true, false),
  )
  inspect(cjk.matched_count, content="2")
  inspect(cjk.replaced_count, content="2")
  inspect(cjk.skipped_count, content="0")
  inspect(m5_display(workbook, sheet, 5, 6), content="橘子")
  inspect(m5_display(workbook, sheet, 6, 6), content="橘子")
}

///|
test "M5 sort ascending protects header and moves values styles and formats" {
  let workbook = m5_load_fixture()
  let sheet = 5
  workbook.set_style_range(sheet, 3, 1, 3, 1, Bold(true)) catch {
    error => fail("style setup failed: " + error.to_string())
  }
  let original_b2_style = m5_cell(workbook, sheet, 2, 2).style
  let spec : MoSortSpec = {
    range: MoCellRange::new(1, 1, 5, 4),
    key_col: 2,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  let moved = workbook.sort_range(sheet, spec)
  inspect(moved, content="4")
  inspect(m5_display(workbook, sheet, 1, 1), content="地区")
  inspect(m5_display(workbook, sheet, 2, 1), content="华南")
  inspect(m5_display(workbook, sheet, 3, 1), content="西南")
  inspect(m5_display(workbook, sheet, 4, 1), content="华东")
  inspect(m5_display(workbook, sheet, 5, 1), content="华北")
  inspect(m5_display(workbook, sheet, 2, 2), content="10.00")
  inspect(m5_display(workbook, sheet, 3, 2), content="10.00")
  inspect(m5_display(workbook, sheet, 4, 2), content="30.00")
  inspect(m5_cell(workbook, sheet, 5, 2).value == MoValueEmpty, content="true")
  inspect(m5_display(workbook, sheet, 2, 3), content="FALSE")
  inspect(m5_display(workbook, sheet, 4, 3), content="TRUE")
  inspect(m5_cell(workbook, sheet, 2, 1).style.bold, content="true")
  inspect(m5_cell(workbook, sheet, 3, 1).style.bold, content="false")
  inspect(
    m5_cell(workbook, sheet, 2, 2).style.style_id == original_b2_style.style_id,
    content="true",
  )
  inspect(
    m5_cell(workbook, sheet, 2, 2).style.number_format_kind ==
    original_b2_style.number_format_kind,
    content="true",
  )

  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(m5_display(reopened, sheet, 2, 1), content="华南")
  inspect(m5_display(reopened, sheet, 5, 1), content="华北")
  inspect(m5_cell(reopened, sheet, 2, 1).style.bold, content="true")
  inspect(
    m5_cell(reopened, sheet, 2, 2).style.number_format_kind ==
    original_b2_style.number_format_kind,
    content="true",
  )
}

///|
test "M5 sort descending places blanks first and keeps ties stable" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let spec : MoSortSpec = {
    range: MoCellRange::new(1, 1, 5, 4),
    key_col: 2,
    ascending: false,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  ignore(workbook.sort_range(sheet, spec))
  inspect(m5_display(workbook, sheet, 2, 1), content="华北")
  inspect(m5_cell(workbook, sheet, 2, 2).value == MoValueEmpty, content="true")
  inspect(m5_display(workbook, sheet, 3, 1), content="华东")
  inspect(m5_display(workbook, sheet, 4, 1), content="华南")
  inspect(m5_display(workbook, sheet, 5, 1), content="西南")
  inspect(m5_display(workbook, sheet, 4, 2), content="10.00")
  inspect(m5_display(workbook, sheet, 5, 2), content="10.00")
  inspect(m5_display(workbook, sheet, 1, 2), content="数量")
}

///|
test "M5 sort text CJK and boolean keys keep stable blanks" {
  let text_workbook = m5_load_fixture()
  let sheet = 5
  let text_spec : MoSortSpec = {
    range: MoCellRange::new(1, 1, 5, 4),
    key_col: 4,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  ignore(text_workbook.sort_range(sheet, text_spec))
  inspect(m5_display(text_workbook, sheet, 2, 1), content="华北")
  inspect(m5_display(text_workbook, sheet, 3, 1), content="西南")
  inspect(m5_display(text_workbook, sheet, 4, 1), content="华南")
  inspect(m5_display(text_workbook, sheet, 5, 1), content="华东")
  inspect(m5_display(text_workbook, sheet, 2, 4), content="中")
  inspect(m5_display(text_workbook, sheet, 3, 4), content="中")
  inspect(m5_display(text_workbook, sheet, 4, 4), content="低")
  inspect(m5_display(text_workbook, sheet, 5, 4), content="高")

  let bool_workbook = m5_load_fixture()
  let bool_spec : MoSortSpec = {
    range: MoCellRange::new(1, 1, 5, 4),
    key_col: 3,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  ignore(bool_workbook.sort_range(sheet, bool_spec))
  inspect(m5_display(bool_workbook, sheet, 2, 1), content="华南")
  inspect(m5_display(bool_workbook, sheet, 3, 1), content="华东")
  inspect(m5_display(bool_workbook, sheet, 4, 1), content="华北")
  inspect(m5_display(bool_workbook, sheet, 5, 1), content="西南")
  inspect(m5_display(bool_workbook, sheet, 2, 3), content="FALSE")
  inspect(m5_display(bool_workbook, sheet, 3, 3), content="TRUE")
  inspect(m5_display(bool_workbook, sheet, 4, 3), content="TRUE")
  inspect(
    match bool_workbook.cell_at(sheet, 5, 3) {
      None => true
      Some(cell) => cell.value == MoValueEmpty
    },
    content="true",
  )
}

///|
test "M5 sort rejects formula merge validation comment and bad ranges" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let formula_before = m5_display(workbook, sheet, 2, 6)
  let formula_spec : MoSortSpec = {
    range: MoCellRange::new(1, 7, 6, 8),
    key_col: 7,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  let formula_error = m5_sort_error(workbook, sheet, formula_spec).unwrap()
  inspect(formula_error.contains("公式"), content="true")
  inspect(m5_display(workbook, sheet, 2, 6), content=formula_before)
  inspect(
    m5_cell(workbook, sheet, 6, 8).formula == Some("UPPER(F2)"),
    content="true",
  )

  let single_column : MoSortSpec = {
    range: MoCellRange::new(1, 1, 5, 1),
    key_col: 1,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  inspect(
    m5_sort_error(workbook, sheet, single_column)
    .unwrap()
    .contains("2 行 2 列"),
    content="true",
  )
  let single_row : MoSortSpec = {
    range: MoCellRange::new(1, 1, 1, 4),
    key_col: 1,
    ascending: true,
    has_header: false,
    type_ordering: SortNumbersTextBoolBlank,
  }
  inspect(
    m5_sort_error(workbook, sheet, single_row).unwrap().contains("2 行 2 列"),
    content="true",
  )
  let bad_key : MoSortSpec = {
    range: MoCellRange::new(1, 1, 5, 4),
    key_col: 6,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  inspect(
    m5_sort_error(workbook, sheet, bad_key)
    .unwrap()
    .contains("排序列不在所选范围内"),
    content="true",
  )

  workbook.apply_list_validation(sheet, 2, 3, 3, 4, ["甲", "乙"], false) catch {
    error => fail("validation setup failed: " + error.to_string())
  }
  let validation_spec : MoSortSpec = {
    range: MoCellRange::new(1, 1, 3, 4),
    key_col: 2,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  let a_before = m5_display(workbook, sheet, 2, 1)
  let validation_error = m5_sort_error(workbook, sheet, validation_spec).unwrap()
  inspect(validation_error.contains("数据验证"), content="true")
  inspect(m5_display(workbook, sheet, 2, 1), content=a_before)

  let comment_workbook = m5_load_fixture()
  comment_workbook.add_cell_comment(sheet, 2, 3, "", "排序拒绝批注") catch {
    error => fail("comment setup failed: " + error.to_string())
  }
  let comment_spec : MoSortSpec = {
    range: MoCellRange::new(1, 3, 3, 4),
    key_col: 3,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  let c_before = m5_display(comment_workbook, sheet, 2, 3)
  let comment_error = m5_sort_error(comment_workbook, sheet, comment_spec).unwrap()
  inspect(comment_error.contains("批注"), content="true")
  inspect(m5_display(comment_workbook, sheet, 2, 3), content=c_before)

  let m4_sheet = m5_sheet_index(workbook, "M4 合并验证批注")
  let merge_spec : MoSortSpec = {
    range: MoCellRange::new(1, 1, 3, 3),
    key_col: 2,
    ascending: true,
    has_header: true,
    type_ordering: SortNumbersTextBoolBlank,
  }
  let merge_error = m5_sort_error(workbook, m4_sheet, merge_spec).unwrap()
  inspect(merge_error.contains("合并"), content="true")
}

///|
test "M5 filter values count text number bool and blank" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let numbers = workbook.filter_values(sheet, 1, 2, 2, 5)
  inspect(numbers.length(), content="3")
  inspect(numbers[0].display_text, content="10.00")
  inspect(numbers[0].value_type == FilterNumber, content="true")
  inspect(numbers[0].unique_count, content="2")
  inspect(numbers[1].display_text, content="30.00")
  inspect(numbers[1].unique_count, content="1")
  inspect(numbers[2].display_text, content="（空白）")
  inspect(numbers[2].value_type == FilterBlank, content="true")
  inspect(numbers[2].unique_count, content="1")

  let text = workbook.filter_values(sheet, 1, 1, 2, 5)
  inspect(text.length(), content="4")
  for value in text {
    inspect(value.unique_count, content="1")
    inspect(value.value_type == FilterText, content="true")
  }
  let bools = workbook.filter_values(sheet, 1, 3, 2, 5)
  let mut true_count = -1
  let mut false_count = -1
  let mut blank_count = -1
  for value in bools {
    match value.value_type {
      FilterBool =>
        if value.display_text == "TRUE" {
          true_count = value.unique_count
        } else {
          false_count = value.unique_count
        }
      FilterBlank => blank_count = value.unique_count
      _ => ()
    }
  }
  inspect(true_count, content="2")
  inspect(false_count, content="1")
  inspect(blank_count, content="1")
}

///|
test "M5 filter state hides nonmatching data rows without mutating cells" {
  let workbook = m5_load_fixture()
  let sheet = 5
  let before = m5_display(workbook, sheet, 2, 2)
  let all = workbook.build_filter_state(sheet, 1, 2, 2, 5, [
    "10.00", "30.00", "（空白）",
  ])
  inspect(all.active, content="true")
  inspect(all.hidden_rows.length(), content="0")
  inspect(all.matching_rows.length(), content="4")
  let tens = workbook.build_filter_state(sheet, 1, 2, 2, 5, ["10.00"])
  inspect(tens.header_row, content="1")
  inspect(tens.column, content="2")
  inspect(tens.matching_rows == [3, 5], content="true")
  inspect(tens.hidden_rows == [2, 4], content="true")
  let blank = workbook.build_filter_state(sheet, 1, 2, 2, 5, ["（空白）"])
  inspect(blank.matching_rows == [4], content="true")
  inspect(blank.hidden_rows == [2, 3, 5], content="true")
  inspect(m5_display(workbook, sheet, 2, 2), content=before)
  inspect(m5_cell(workbook, sheet, 2, 2).kind == Number, content="true")

  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let rebuilt = reopened.build_filter_state(sheet, 1, 2, 2, 5, ["10.00"])
  inspect(rebuilt.hidden_rows == [2, 4], content="true")
  inspect(reopened.cell_at(sheet, 2, 2).unwrap().kind == Number, content="true")
}
