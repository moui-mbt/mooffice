///|
fn wasm_gc_native_only(operation : String) -> String {
  operation +
  " requires the native MoOffice build: moonbitlang/mbtexcel@0.4.1 " +
  "only supports native, wasm and js targets, not wasm-gc."
}

///|
pub fn MoWorkbook::merge_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = first_row
  let _ = first_col
  let _ = last_row
  let _ = last_col
  raise EditFailed(wasm_gc_native_only("合并单元格"))
}

///|
pub fn MoWorkbook::unmerge_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = first_row
  let _ = first_col
  let _ = last_row
  let _ = last_col
  raise EditFailed(wasm_gc_native_only("取消合并单元格"))
}

///|
pub fn MoWorkbook::apply_list_validation(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
  items : Array[String],
  allow_blank : Bool,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = first_row
  let _ = first_col
  let _ = last_row
  let _ = last_col
  let _ = items
  let _ = allow_blank
  raise EditFailed(wasm_gc_native_only("数据验证"))
}

///|
pub fn MoWorkbook::clear_list_validations(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = first_row
  let _ = first_col
  let _ = last_row
  let _ = last_col
  raise EditFailed(wasm_gc_native_only("数据验证清除"))
}

///|
pub fn MoWorkbook::add_cell_comment(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  author : String,
  text : String,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = row
  let _ = col
  let _ = author
  let _ = text
  raise EditFailed(wasm_gc_native_only("批注添加"))
}

///|
pub fn MoWorkbook::replace_cell_comment(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  author : String,
  text : String,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = row
  let _ = col
  let _ = author
  let _ = text
  raise EditFailed(wasm_gc_native_only("批注编辑"))
}

///|
pub fn MoWorkbook::delete_cell_comment(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = row
  let _ = col
  raise EditFailed(wasm_gc_native_only("批注删除"))
}

///|
pub fn MoWorkbook::load(
  bytes : FixedArray[Byte],
) -> MoWorkbook raise MoXlsxError {
  let _ = bytes
  raise LoadFailed(wasm_gc_native_only("XLSX load"))
}

///|
pub fn MoWorkbook::load_path(path : String) -> MoWorkbook raise MoXlsxError {
  let _ = path
  raise LoadFailed(wasm_gc_native_only("XLSX load"))
}

///|
pub fn MoWorkbook::insert_chart_from_selection(
  self : MoWorkbook,
  sheet_index : Int32,
  kind : MoSheetChartKind,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
  anchor_row : Int32,
  anchor_col : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = kind
  let _ = first_row
  let _ = first_col
  let _ = last_row
  let _ = last_col
  let _ = anchor_row
  let _ = anchor_col
  raise EditFailed(wasm_gc_native_only("图表插入"))
}

///|
pub fn MoWorkbook::delete_chart_at(
  self : MoWorkbook,
  sheet_index : Int32,
  anchor_row : Int32,
  anchor_col : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = anchor_row
  let _ = anchor_col
  raise EditFailed(wasm_gc_native_only("图表删除"))
}

///|
pub fn MoWorkbook::set_conditional_format_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
  request : MoConditionalFormatRequest,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = first_row
  let _ = first_col
  let _ = last_row
  let _ = last_col
  let _ = request
  raise EditFailed(wasm_gc_native_only("条件格式"))
}

///|
pub fn MoWorkbook::clear_conditional_formats_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = first_row
  let _ = first_col
  let _ = last_row
  let _ = last_col
  raise EditFailed(wasm_gc_native_only("条件格式清除"))
}

///|
pub fn MoWorkbook::set_freeze_panes(
  self : MoWorkbook,
  sheet_index : Int32,
  frozen_rows : Int32,
  frozen_cols : Int32,
  top_left_cell : String,
  active_pane : String,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = frozen_rows
  let _ = frozen_cols
  let _ = top_left_cell
  let _ = active_pane
  raise EditFailed(wasm_gc_native_only("冻结窗格"))
}

///|
pub fn MoWorkbook::clear_freeze_panes(
  self : MoWorkbook,
  sheet_index : Int32,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  raise EditFailed(wasm_gc_native_only("取消冻结窗格"))
}

///|
pub fn MoWorkbook::save(
  self : MoWorkbook,
) -> FixedArray[Byte] raise MoXlsxError {
  let _ = self
  raise SaveFailed(wasm_gc_native_only("XLSX save"))
}

///|
pub fn MoWorkbook::save_path(
  self : MoWorkbook,
  path : String,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = path
  raise SaveFailed(wasm_gc_native_only("XLSX save"))
}

///|
fn stub_sheet_at(
  workbook : MoWorkbook,
  sheet_index : Int32,
) -> MoSheet raise MoXlsxError {
  if sheet_index < 0 || sheet_index >= workbook.sheets_data.length() {
    raise EditFailed("sheet index \{sheet_index} is out of range")
  }
  workbook.sheets_data[sheet_index]
}

///|
fn stub_refresh_sheet(workbook : MoWorkbook, sheet_index : Int32) -> Unit {
  let sheet = workbook.sheets_data[sheet_index]
  workbook.sheets_data[sheet_index] = {
    ..sheet,
    used_range: stub_used_range_of(sheet.cells),
  }
}

///|
fn stub_reindex(sheets : Array[MoSheet]) -> Array[MoSheet] {
  let result : Array[MoSheet] = []
  for index, sheet in sheets {
    result.push({ ..sheet, index, })
  }
  result
}

///|
fn stub_cell_from_value(
  row : Int32,
  col : Int32,
  value : MoCellValue,
  style : MoCellStyle,
) -> MoCell {
  let raw = value.text()
  match value {
    MoValueFormula(formula) => {
      let normalized = if formula.has_prefix("=") {
        formula[1:].to_owned()
      } else {
        formula
      }
      {
        address: { row, col, },
        raw: "=" + normalized,
        display: "=" + normalized,
        formatted_display: "=" + normalized,
        cached_display: None,
        error: None,
        formula: Some(normalized),
        kind: Formula,
        style,
        value,
      }
    }
    _ =>
      {
        address: { row, col, },
        raw,
        display: raw,
        formatted_display: raw,
        cached_display: None,
        error: None,
        formula: None,
        kind: value.kind(),
        style,
        value,
      }
  }
}

///|
fn stub_parse_value(text : String) -> MoCellValue {
  if text.has_prefix("=") {
    MoValueFormula(text)
  } else if text == "" {
    MoValueEmpty
  } else {
    let upper = text.to_upper()
    if upper == "TRUE" {
      MoValueBool(true)
    } else if upper == "FALSE" {
      MoValueBool(false)
    } else {
      let numeric = Some(@string.parse_double(text)) catch { _ => None }
      match numeric {
        Some(number) => MoValueNumber(number)
        None => MoValueText(text)
      }
    }
  }
}

///|
pub fn MoWorkbook::set_cell(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  text : String,
) -> Unit raise MoXlsxError {
  self.set_cell_value(sheet_index, row, col, stub_parse_value(text))
}

///|
pub fn MoWorkbook::set_cell_value(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  value : MoCellValue,
) -> Unit raise MoXlsxError {
  if row < 1 || row > excel_max_rows || col < 1 || col > excel_max_cols {
    raise EditFailed("cell address is outside the XLSX grid")
  }
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let address : MoCellAddress = { row, col, }
  let reference = address.ref_name()
  let style = match sheet.cells.get(reference) {
    Some(cell) => cell.style
    None => MoCellStyle::plain()
  }
  let cells = sheet.cells.copy()
  cells[reference] = stub_cell_from_value(row, col, value, style)
  self.sheets_data[sheet_index] = { ..sheet, cells, }
  stub_refresh_sheet(self, sheet_index)
}

///|
pub fn MoWorkbook::set_cell_rc(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  text : String,
) -> Unit raise MoXlsxError {
  self.set_cell(sheet_index, row, col, text)
}

///|
pub fn MoWorkbook::cell_value_at(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
) -> MoCellValue {
  match self.cell_at(sheet_index, row, col) {
    Some(cell) => cell.value
    None => MoValueEmpty
  }
}

///|
pub fn MoWorkbook::set_range(
  self : MoWorkbook,
  sheet_index : Int32,
  start_row : Int32,
  start_col : Int32,
  values : Array[Array[MoCellValue]],
) -> Unit raise MoXlsxError {
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let cells = sheet.cells.copy()
  let mut row = start_row
  for row_values in values {
    let mut col = start_col
    for value in row_values {
      if row >= 1 && row <= excel_max_rows && col >= 1 && col <= excel_max_cols {
        let address : MoCellAddress = { row, col, }
        let reference = address.ref_name()
        let style = match cells.get(reference) {
          Some(cell) => cell.style
          None => MoCellStyle::plain()
        }
        cells[reference] = stub_cell_from_value(row, col, value, style)
      }
      col = col + 1
    }
    row = row + 1
  }
  self.sheets_data[sheet_index] = { ..sheet, cells, }
  stub_refresh_sheet(self, sheet_index)
}

///|
pub fn MoWorkbook::clear_range(
  self : MoWorkbook,
  sheet_index : Int32,
  start_row : Int32,
  start_col : Int32,
  end_row : Int32,
  end_col : Int32,
) -> Unit raise MoXlsxError {
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let first_row = if start_row < end_row { start_row } else { end_row }
  let last_row = if start_row < end_row { end_row } else { start_row }
  let first_col = if start_col < end_col { start_col } else { end_col }
  let last_col = if start_col < end_col { end_col } else { start_col }
  let cells = sheet.cells.copy()
  let mut row = first_row
  while row <= last_row {
    let mut col = first_col
    while col <= last_col {
      let address : MoCellAddress = { row, col, }
      let reference = address.ref_name()
      let style = match cells.get(reference) {
        Some(cell) => cell.style
        None => MoCellStyle::plain()
      }
      cells[reference] = stub_cell_from_value(row, col, MoValueEmpty, style)
      col = col + 1
    }
    row = row + 1
  }
  self.sheets_data[sheet_index] = { ..sheet, cells, }
  stub_refresh_sheet(self, sheet_index)
}

///|
fn stub_normalized_color(text : String) -> String {
  let raw = if text.has_prefix("#") { text[1:].to_owned() } else { text }
  if raw.length() == 8 {
    raw[2:].to_owned()
  } else {
    raw
  }
}

///|
fn stub_apply_style_edit(
  style : MoCellStyle,
  edit : MoStyleEdit,
) -> MoCellStyle {
  match edit {
    Bold(value) => { ..style, bold: value, }
    Italic(value) => { ..style, italic: value, }
    FontSize(size) => { ..style, font_size_pt: Some(size), }
    FontColor(color) =>
      { ..style, font_color_hex: Some(stub_normalized_color(color)), }
    FillColor(color) =>
      { ..style, fill_hex: Some(stub_normalized_color(color)), }
    HorizontalAlign(align) => { ..style, align: Some(align), }
    NumberFormat(format) =>
      {
        ..style,
        number_format_kind: format,
        number_format: Some(format.label()),
      }
  }
}

///|
pub fn MoWorkbook::set_style_range(
  self : MoWorkbook,
  sheet_index : Int32,
  start_row : Int32,
  start_col : Int32,
  end_row : Int32,
  end_col : Int32,
  edit : MoStyleEdit,
) -> Unit raise MoXlsxError {
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let first_row = if start_row < end_row { start_row } else { end_row }
  let last_row = if start_row < end_row { end_row } else { start_row }
  let first_col = if start_col < end_col { start_col } else { end_col }
  let last_col = if start_col < end_col { end_col } else { start_col }
  let cells = sheet.cells.copy()
  let mut row = first_row
  while row <= last_row {
    let mut col = first_col
    while col <= last_col {
      let address : MoCellAddress = { row, col, }
      let reference = address.ref_name()
      let existing = match cells.get(reference) {
        Some(cell) => cell
        None =>
          stub_cell_from_value(row, col, MoValueEmpty, MoCellStyle::plain())
      }
      cells[reference] = {
        ..existing,
        style: stub_apply_style_edit(existing.style, edit),
      }
      col = col + 1
    }
    row = row + 1
  }
  self.sheets_data[sheet_index] = { ..sheet, cells, }
  stub_refresh_sheet(self, sheet_index)
}

///|
pub fn MoWorkbook::set_number_format_range(
  self : MoWorkbook,
  sheet_index : Int32,
  start_row : Int32,
  start_col : Int32,
  end_row : Int32,
  end_col : Int32,
  format : MoNumberFormat,
) -> Unit raise MoXlsxError {
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let first_row = if start_row < end_row { start_row } else { end_row }
  let last_row = if start_row < end_row { end_row } else { start_row }
  let first_col = if start_col < end_col { start_col } else { end_col }
  let last_col = if start_col < end_col { end_col } else { start_col }
  let cells = sheet.cells.copy()
  let mut row = first_row
  while row <= last_row {
    let mut col = first_col
    while col <= last_col {
      let address : MoCellAddress = { row, col, }
      let reference = address.ref_name()
      let existing = match cells.get(reference) {
        Some(cell) => cell
        None =>
          stub_cell_from_value(row, col, MoValueEmpty, MoCellStyle::plain())
      }
      let applicable = match existing.kind {
        Number | Empty => true
        Text | Bool | ErrorCell | Formula => false
      }
      if applicable {
        cells[reference] = {
          ..existing,
          style: stub_apply_style_edit(existing.style, NumberFormat(format)),
        }
      }
      col = col + 1
    }
    row = row + 1
  }
  self.sheets_data[sheet_index] = { ..sheet, cells, }
  stub_refresh_sheet(self, sheet_index)
}

///|
pub fn MoWorkbook::recalculate_all(self : MoWorkbook) -> MoRecalcInfo {
  self.recalculate_with_limit(4096)
}

///|
pub fn MoWorkbook::recalculate_with_limit(
  self : MoWorkbook,
  limit : Int32,
) -> MoRecalcInfo {
  let mut formula_count = 0
  for sheet in self.sheets_data {
    for _, cell in sheet.cells {
      if cell.formula is Some(_) {
        formula_count = formula_count + 1
      }
    }
  }
  let info : MoRecalcInfo = {
    formula_count,
    evaluated_count: 0,
    cycle_count: 0,
    error_count: 0,
    limit_hit: false,
    limit,
  }
  self.recalc_info = info
  info
}

///|
pub fn MoWorkbook::cell_style_at(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
) -> MoCellStyle {
  match self.cell_at(sheet_index, row, col) {
    Some(cell) => cell.style
    None => MoCellStyle::plain()
  }
}

///|
pub fn MoWorkbook::row_height(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
) -> Double raise MoXlsxError {
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  sheet.row_height(row)
}

///|
pub fn MoWorkbook::col_width(
  self : MoWorkbook,
  sheet_index : Int32,
  col : Int32,
) -> Double raise MoXlsxError {
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  sheet.col_width(col)
}

///|
pub fn MoWorkbook::set_row_height(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  height_pt : Double,
) -> Unit raise MoXlsxError {
  if row < 1 || height_pt < 0.0 {
    raise EditFailed("row height is invalid")
  }
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let row_heights = sheet.row_heights.copy()
  row_heights[row] = height_pt
  self.sheets_data[sheet_index] = { ..sheet, row_heights, }
}

///|
pub fn MoWorkbook::set_col_width(
  self : MoWorkbook,
  sheet_index : Int32,
  col : Int32,
  width_chars : Double,
) -> Unit raise MoXlsxError {
  if col < 1 || width_chars < 0.0 {
    raise EditFailed("column width is invalid")
  }
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let col_widths = sheet.col_widths.copy()
  col_widths[col] = width_chars
  self.sheets_data[sheet_index] = { ..sheet, col_widths, }
}

///|
fn stub_sheet_name_problem(name : String) -> String? {
  if name == "" {
    return Some("工作表名不能为空")
  }
  if name.to_array().length() > 31 {
    return Some("工作表名不能超过 31 个字符")
  }
  for ch in name.to_array() {
    match ch {
      ':' | '\\' | '/' | '?' | '*' | '[' | ']' =>
        return Some("工作表名不能包含 : \\ / ? * [ ]")
      _ => ()
    }
  }
  if name.has_prefix("'") || name.has_suffix("'") {
    return Some("工作表名不能以单引号开头或结尾")
  }
  None
}

///|
fn stub_formula_references_sheet(formula : String, sheet_name : String) -> Bool {
  let normalized_formula = formula.to_lower()
  let normalized_name = sheet_name.to_lower()
  normalized_formula.contains(normalized_name + "!") ||
  normalized_formula.contains("'" + normalized_name + "'!")
}

///|
pub fn MoWorkbook::sheet_name_in_formulas(
  self : MoWorkbook,
  sheet_name : String,
) -> Bool {
  for sheet in self.sheets_data {
    for _, cell in sheet.cells {
      match cell.formula {
        Some(formula) =>
          if stub_formula_references_sheet(formula, sheet_name) {
            return true
          }
        None => ()
      }
    }
  }
  false
}

///|
fn stub_empty_sheet(name : String, index : Int32) -> MoSheet {
  {
    name,
    index,
    row_count: excel_max_rows,
    col_count: excel_max_cols,
    hidden: false,
    cells: Map([]),
    row_heights: Map([]),
    col_widths: Map([]),
    default_row_height_pt: 15.0,
    default_col_width_chars: 8.0,
    merged_ranges: [],
    charts: [],
    conditional_formats: [],
    freeze_panes: {
      frozen_rows: 0,
      frozen_cols: 0,
      top_left_cell: "",
      active_pane: "",
      selection: [],
      split_mode: false,
      diagnostic: None,
    },
    merged_cells: [],
    data_validations: [],
    comments: [],
    m4_diagnostics: [],
    used_range: {
      first_row: 0,
      first_col: 0,
      last_row: 0,
      last_col: 0,
      empty: true,
    },
  }
}

///|
pub fn MoWorkbook::add_sheet(
  self : MoWorkbook,
  name : String,
) -> Int32 raise MoXlsxError {
  match stub_sheet_name_problem(name) {
    Some(message) => raise EditFailed(message)
    None => ()
  }
  if self.sheet_names().contains(name) {
    raise EditFailed("工作表名已存在：" + name)
  }
  let index = self.sheets_data.length()
  self.sheets_data.push(stub_empty_sheet(name, index))
  self.active_index = index
  ignore(self.recalculate_all())
  index
}

///|
pub fn MoWorkbook::add_sheet_default(
  self : MoWorkbook,
) -> Int32 raise MoXlsxError {
  let existing = self.sheet_names()
  let mut suffix = self.sheets_data.length() + 1
  if suffix < 2 {
    suffix = 2
  }
  let mut candidate = "Sheet" + suffix.to_string()
  while existing.contains(candidate) {
    suffix = suffix + 1
    candidate = "Sheet" + suffix.to_string()
  }
  self.add_sheet(candidate)
}

///|
pub fn MoWorkbook::rename_sheet(
  self : MoWorkbook,
  sheet_index : Int32,
  new_name : String,
) -> Unit raise MoXlsxError {
  let sheet = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  match stub_sheet_name_problem(new_name) {
    Some(message) => raise EditFailed(message)
    None => ()
  }
  if new_name == sheet.name {
    return
  }
  for existing in self.sheets_data {
    if existing.name == new_name {
      raise EditFailed("工作表名已存在：" + new_name)
    }
  }
  if self.sheet_name_in_formulas(sheet.name) {
    raise EditFailed(
      "无法重命名工作表：仍有公式引用 \"" +
      sheet.name +
      "\"，请先修改相关公式",
    )
  }
  let sheets : Array[MoSheet] = []
  for existing in self.sheets_data {
    if existing.index == sheet_index {
      sheets.push({ ..existing, name: new_name, })
    } else {
      sheets.push(existing)
    }
  }
  self.sheets_data = stub_reindex(sheets)
  ignore(self.recalculate_all())
}

///|
pub fn MoWorkbook::delete_sheet(
  self : MoWorkbook,
  sheet_index : Int32,
) -> Unit raise MoXlsxError {
  let _ = stub_sheet_at(self, sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  if self.sheets_data.length() <= 1 {
    raise EditFailed("不能删除最后一个工作表")
  }
  let active_before = self.active_index
  ignore(self.sheets_data.remove(sheet_index))
  let count_after = self.sheets_data.length()
  let active_after = if sheet_index < active_before {
    active_before - 1
  } else if sheet_index == active_before {
    if sheet_index >= count_after {
      (count_after - 1).max(0)
    } else {
      sheet_index
    }
  } else {
    active_before
  }
  self.sheets_data = stub_reindex(self.sheets_data)
  self.active_index = active_after.max(0).min(self.sheets_data.length() - 1)
  ignore(self.recalculate_all())
}
