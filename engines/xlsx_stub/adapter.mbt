///|
fn wasm_gc_native_only(operation : String) -> String {
  operation +
  " requires the native MoOffice build: moonbitlang/mbtexcel@0.4.1 " +
  "only supports native, wasm and js targets, not wasm-gc."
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
