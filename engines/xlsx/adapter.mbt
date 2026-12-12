///|
fn xlsx_error(error : @xlsx.XlsxError) -> String {
  @debug.to_string(error)
}

///|
fn cell_value_text(value : @xlsx.CellValue) -> String {
  match value {
    @xlsx.String(text) => text
    @xlsx.Numeric(number) => number.to_string()
    @xlsx.Bool(flag) => if flag { "TRUE" } else { "FALSE" }
    @xlsx.Error(text) => text
  }
}

///|
fn cell_value_kind(value : @xlsx.CellValue?) -> MoCellKind {
  match value {
    None => Empty
    Some(@xlsx.String(_)) => Text
    Some(@xlsx.Numeric(_)) => Number
    Some(@xlsx.Bool(_)) => Bool
    Some(@xlsx.Error(_)) => ErrorCell
  }
}

///|
fn style_summary(workbook : @xlsx.Workbook, style_id : Int32?) -> MoCellStyle {
  let style_id = match style_id {
    Some(value) => value
    None => return MoCellStyle::plain()
  }
  let style = workbook.get_style(style_id) catch {
    _ => return MoCellStyle::plain()
  }
  let mut result : MoCellStyle = { ..MoCellStyle::plain(), }
  match style.font {
    Some(font) =>
      result = {
        ..result,
        bold: font.bold.unwrap_or(false),
        italic: font.italic.unwrap_or(false),
        font_size_pt: font.size,
        font_family: font.family,
      }
    None => ()
  }
  match style.fill {
    Some(fill) =>
      match fill.colors {
        Some(colors) =>
          if colors.length() > 0 {
            result = { ..result, fill_hex: Some(colors[0]), }
          }
        None => ()
      }
    None => ()
  }
  match style.alignment {
    Some(alignment) => result = { ..result, align: alignment.horizontal, }
    None => ()
  }
  result
}

///|
fn sheet_cell(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  row : Int32,
  col : Int32,
) -> MoCell? {
  let address : MoCellAddress = { row, col, }
  let reference = address.ref_name()
  let stored = workbook.get_cell(sheet_name, reference) catch { _ => None }
  let formula = workbook.get_cell_formula(sheet_name, reference) catch {
    _ => None
  }
  let has_stored = match stored {
    Some(_) => true
    None => false
  }
  let has_formula = match formula {
    Some(_) => true
    None => false
  }
  if !has_stored && !has_formula {
    return None
  }
  let raw_value = workbook.get_cell_value_raw(sheet_name, reference) catch {
    _ => None
  }
  let style_id = workbook.get_cell_style(sheet_name, reference) catch {
    _ => None
  }
  let style = style_summary(workbook, style_id)
  match formula {
    Some(formula_text) => {
      let computed = workbook.calc_cell_typed(sheet_name, reference) catch {
        _ => None
      }
      let display = match computed {
        Some(value) => cell_value_text(value)
        None =>
          match stored {
            Some(text) => text
            None => "=" + formula_text
          }
      }
      Some({
        address,
        raw: "=" + formula_text,
        display,
        formula: Some(formula_text),
        kind: Formula,
        style,
      })
    }
    None => {
      let raw = match stored {
        Some(text) => text
        None => ""
      }
      let display = match raw_value {
        Some(value) => cell_value_text(value)
        None => raw
      }
      Some({
        address,
        raw,
        display,
        formula: None,
        kind: cell_value_kind(raw_value),
        style,
      })
    }
  }
}

///|
fn build_sheet(
  workbook : @xlsx.Workbook,
  worksheet : @xlsx.Worksheet,
  name : String,
) -> MoSheet {
  let cells : Map[String, MoCell] = Map([])
  let rows = worksheet.rows()
  while rows.next() {
    let row = match rows.row_index() {
      Some(value) => value
      None => continue
    }
    let values = rows.columns() catch { _ => [] }
    for index, _ in values {
      let col = index + 1
      match sheet_cell(workbook, name, row, col) {
        Some(cell) => cells[cell.address.ref_name()] = cell
        None => ()
      }
    }
  }
  let hidden = match worksheet.state() {
    @xlsx.Visible => false
    _ => true
  }
  { name, row_count: excel_max_rows, col_count: excel_max_cols, hidden, cells, }
}

///|
fn build_workbook(workbook : @xlsx.Workbook) -> Array[MoSheet] {
  let result : Array[MoSheet] = []
  let names = workbook.get_sheet_list()
  for name in names {
    match workbook.sheet(name) {
      Some(worksheet) => result.push(build_sheet(workbook, worksheet, name))
      None => ()
    }
  }
  result
}

///|
fn make_workbook(workbook : @xlsx.Workbook) -> MoWorkbook {
  {
    workbook,
    sheets_data: build_workbook(workbook),
    active_index: workbook.get_active_sheet_index(),
  }
}

///|
pub fn MoWorkbook::load(
  bytes : FixedArray[Byte],
) -> MoWorkbook raise MoXlsxError {
  let workbook = @mbtexcel.read(Bytes::from_array(bytes[:]).exact_view()) catch {
    error => raise LoadFailed(xlsx_error(error))
  }
  make_workbook(workbook)
}

///|
pub fn MoWorkbook::load_path(path : String) -> MoWorkbook raise MoXlsxError {
  let bytes = @fs.read_file_to_bytes(path) catch {
    @fs.IOError(message) => raise LoadFailed(message)
  }
  MoWorkbook::load(bytes.to_fixedarray())
}

///|
pub fn MoWorkbook::save(
  self : MoWorkbook,
) -> FixedArray[Byte] raise MoXlsxError {
  let bytes = @mbtexcel.write(self.workbook) catch {
    error => raise SaveFailed(xlsx_error(error))
  }
  bytes.to_fixedarray()
}

///|
pub fn MoWorkbook::save_path(
  self : MoWorkbook,
  path : String,
) -> Unit raise MoXlsxError {
  let bytes = self.save()
  @fs.write_bytes_to_file(path, Bytes::from_array(bytes)) catch {
    @fs.IOError(message) => raise SaveFailed(message)
  }
}

///|
fn normalized_formula(text : String) -> String {
  if text.has_prefix("=") {
    text[1:].to_owned()
  } else {
    text
  }
}

///|
fn parse_bool_text(text : String) -> Bool? {
  let upper = text.to_upper()
  if upper == "TRUE" {
    Some(true)
  } else if upper == "FALSE" {
    Some(false)
  } else {
    None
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
  if row < 1 || row > excel_max_rows || col < 1 || col > excel_max_cols {
    raise EditFailed("cell address is outside the XLSX grid")
  }
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let address : MoCellAddress = { row, col, }
  let reference = address.ref_name()
  if text.has_prefix("=") {
    let formula = normalized_formula(text)
    match self.workbook.sheet(sheet.name) {
      Some(worksheet) => {
        worksheet.set_cell_formula(reference, formula) catch {
          error => raise EditFailed(xlsx_error(error))
        }
        let computed = self.workbook.calc_cell_typed(sheet.name, reference) catch {
          _ => None
        }
        let cached = match computed {
          Some(value) => cell_value_text(value)
          None => ""
        }
        if cached != "" {
          worksheet.set_cell_formula(reference, formula, value=cached) catch {
            error => raise EditFailed(xlsx_error(error))
          }
        }
      }
      None => raise EditFailed("sheet not found: " + sheet.name)
    }
  } else {
    let numeric = Some(@string.parse_double(text)) catch { _ => None }
    match parse_bool_text(text) {
      Some(value) =>
        self.workbook.set_cell_bool(sheet.name, reference, value) catch {
          error => raise EditFailed(xlsx_error(error))
        }
      None =>
        match numeric {
          Some(value) =>
            self.workbook.set_cell_float(sheet.name, reference, value) catch {
              error => raise EditFailed(xlsx_error(error))
            }
          None =>
            self.workbook.set_cell(sheet.name, reference, text) catch {
              error => raise EditFailed(xlsx_error(error))
            }
        }
    }
  }
  let worksheet = match self.workbook.sheet(sheet.name) {
    Some(worksheet) => worksheet
    None => raise EditFailed("sheet not found: " + sheet.name)
  }
  self.sheets_data[sheet_index] = build_sheet(
    self.workbook,
    worksheet,
    sheet.name,
  )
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
