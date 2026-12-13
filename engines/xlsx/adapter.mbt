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
fn typed_value(value : @xlsx.CellValue?) -> MoCellValue {
  match value {
    None => MoValueEmpty
    Some(@xlsx.String(text)) =>
      if text == "" {
        MoValueEmpty
      } else {
        MoValueText(text)
      }
    Some(@xlsx.Numeric(number)) => MoValueNumber(number)
    Some(@xlsx.Bool(flag)) => MoValueBool(flag)
    Some(@xlsx.Error(text)) => MoValueText(text)
  }
}

///|
fn style_summary(workbook : @xlsx.Workbook, style_id : Int32?) -> MoCellStyle {
  let id = match style_id {
    Some(value) => value
    None => return MoCellStyle::plain()
  }
  let style = workbook.get_style(id) catch {
    _ => return { ..MoCellStyle::plain(), style_id: Some(id), }
  }
  let mut result : MoCellStyle = { ..MoCellStyle::plain(), style_id: Some(id), }
  match style.font {
    Some(font) =>
      result = {
        ..result,
        bold: font.bold.unwrap_or(false),
        italic: font.italic.unwrap_or(false),
        font_size_pt: font.size,
        font_family: font.family,
        font_color_hex: font.color,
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
  match style.border {
    Some(borders) => result = { ..result, has_border: borders.length() > 0, }
    None => ()
  }
  match style.number_format {
    Some(@xlsx.Builtin(id)) =>
      result = { ..result, number_format: Some("builtin:" + id.to_string()), }
    Some(@xlsx.Custom(code)) =>
      result = { ..result, number_format: Some(code), }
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
            Some(text) if text != "" => text
            _ => "=" + formula_text
          }
      }
      Some({
        address,
        raw: "=" + formula_text,
        display,
        formula: Some(formula_text),
        kind: Formula,
        style,
        value: MoValueFormula("=" + formula_text),
      })
    }
    None => {
      let raw = match stored {
        Some(text) => text
        None => ""
      }
      let value = match raw_value {
        Some(value) => typed_value(Some(value))
        None => if raw == "" { MoValueEmpty } else { MoValueText(raw) }
      }
      let style_id = match style_id {
        Some(value) => value
        None => 0
      }
      // A truly blank, unstyled cell is absent from the sparse DTO. A blank
      // cell with an explicit style remains visible so style edits and paste
      // can preserve it.
      if value.is_empty() && style_id == 0 {
        return None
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
        value,
      })
    }
  }
}

///|
fn sheet_defaults(workbook : @xlsx.Workbook, name : String) -> (Double, Double) {
  let props = workbook.get_sheet_props(name) catch {
    _ => @xlsx.SheetPropsOptions::with_values()
  }
  let row_height = match props.default_row_height {
    Some(value) => value
    None => 15.0
  }
  let col_width = match props.default_col_width {
    Some(value) => value
    None =>
      match props.base_col_width {
        Some(value) => value.to_double()
        None => 8.0
      }
  }
  (row_height, col_width)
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
  let row_heights : Map[Int32, Double] = Map([])
  for entry in worksheet.materialized_row_dimensions() {
    let (row, dimension) = entry
    match dimension.height {
      Some(value) => row_heights[row] = value
      None => ()
    }
  }
  let col_widths : Map[Int32, Double] = Map([])
  for entry in worksheet.materialized_col_dimensions() {
    let (col, dimension) = entry
    match dimension.width {
      Some(value) => col_widths[col] = value
      None => ()
    }
  }
  let merged_ranges = workbook.get_merge_cells(name) catch { _ => [] }
  let (default_row_height_pt, default_col_width_chars) = sheet_defaults(
    workbook, name,
  )
  let hidden = match worksheet.state() {
    @xlsx.Visible => false
    _ => true
  }
  {
    name,
    row_count: excel_max_rows,
    col_count: excel_max_cols,
    hidden,
    cells,
    row_heights,
    col_widths,
    default_row_height_pt,
    default_col_width_chars,
    merged_ranges,
  }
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
fn write_typed_value(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  reference : String,
  value : MoCellValue,
) -> Unit raise MoXlsxError {
  let worksheet = match workbook.sheet(sheet_name) {
    Some(worksheet) => worksheet
    None => raise EditFailed("sheet not found: " + sheet_name)
  }
  match value {
    MoValueEmpty =>
      worksheet.set_cell(reference, "") catch {
        error => raise EditFailed(xlsx_error(error))
      }
    MoValueText(text) =>
      worksheet.set_cell(reference, text) catch {
        error => raise EditFailed(xlsx_error(error))
      }
    MoValueNumber(number) =>
      worksheet.set_cell_value(reference, @xlsx.Numeric(number)) catch {
        error => raise EditFailed(xlsx_error(error))
      }
    MoValueBool(flag) =>
      worksheet.set_cell_value(reference, @xlsx.Bool(flag)) catch {
        error => raise EditFailed(xlsx_error(error))
      }
    MoValueFormula(formula_text) => {
      let formula = normalized_formula(formula_text)
      worksheet.set_cell_formula(reference, formula) catch {
        error => raise EditFailed(xlsx_error(error))
      }
      let computed = workbook.calc_cell_typed(sheet_name, reference) catch {
        _ => None
      }
      match computed {
        Some(computed_value) => {
          let cached = cell_value_text(computed_value)
          if cached != "" {
            worksheet.set_cell_formula(reference, formula, value=cached) catch {
              error => raise EditFailed(xlsx_error(error))
            }
          }
        }
        None => ()
      }
    }
  }
}

///|
fn refresh_sheet(
  workbook : MoWorkbook,
  sheet_index : Int32,
) -> Unit raise MoXlsxError {
  let sheet = workbook.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let worksheet = match workbook.workbook.sheet(sheet.name) {
    Some(worksheet) => worksheet
    None => raise EditFailed("sheet not found: " + sheet.name)
  }
  workbook.sheets_data[sheet_index] = build_sheet(
    workbook.workbook,
    worksheet,
    sheet.name,
  )
}

///|
pub fn MoWorkbook::set_cell(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  text : String,
) -> Unit raise MoXlsxError {
  let value : MoCellValue = if text.has_prefix("=") {
    MoValueFormula(text)
  } else {
    match parse_bool_text(text) {
      Some(flag) => MoValueBool(flag)
      None => {
        let numeric = Some(@string.parse_double(text)) catch { _ => None }
        match numeric {
          Some(number) => MoValueNumber(number)
          None => if text == "" { MoValueEmpty } else { MoValueText(text) }
        }
      }
    }
  }
  self.set_cell_value(sheet_index, row, col, value)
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
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let address : MoCellAddress = { row, col, }
  write_typed_value(self.workbook, sheet.name, address.ref_name(), value)
  refresh_sheet(self, sheet_index)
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
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let mut row = start_row
  for row_values in values {
    let mut col = start_col
    for value in row_values {
      if row >= 1 && row <= excel_max_rows && col >= 1 && col <= excel_max_cols {
        let address : MoCellAddress = { row, col, }
        write_typed_value(self.workbook, sheet.name, address.ref_name(), value)
      }
      col = col + 1
    }
    row = row + 1
  }
  refresh_sheet(self, sheet_index)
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
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let first_row = if start_row < end_row { start_row } else { end_row }
  let last_row = if start_row < end_row { end_row } else { start_row }
  let first_col = if start_col < end_col { start_col } else { end_col }
  let last_col = if start_col < end_col { end_col } else { start_col }
  let mut row = first_row
  while row <= last_row {
    let mut col = first_col
    while col <= last_col {
      let address : MoCellAddress = { row, col, }
      write_typed_value(
        self.workbook,
        sheet.name,
        address.ref_name(),
        MoValueEmpty,
      )
      col = col + 1
    }
    row = row + 1
  }
  refresh_sheet(self, sheet_index)
}

///|
fn normalized_color(text : String) -> String {
  let raw = if text.has_prefix("#") { text[1:].to_owned() } else { text }
  if raw.length() == 8 {
    raw[2:].to_owned()
  } else {
    raw
  }
}

///|
fn apply_style_edit(style : @xlsx.Style, edit : MoStyleEdit) -> @xlsx.Style {
  let font = match style.font {
    Some(font) => font
    None => @xlsx.Font::with_values()
  }
  match edit {
    Bold(value) =>
      @xlsx.Style::with_font(
        style,
        @xlsx.Font::with_values(
          bold=value,
          italic?=font.italic,
          strike?=font.strike,
          outline?=font.outline,
          shadow?=font.shadow,
          condense?=font.condense,
          extended?=font.extended,
          underline?=font.underline,
          size?=font.size,
          color?=font.color,
          color_theme?=font.color_theme,
          color_indexed?=font.color_indexed,
          color_tint?=font.color_tint,
          charset?=font.charset,
          family_number?=font.family_number,
          scheme?=font.scheme,
          vert_align?=font.vert_align,
          family?=font.family,
        ),
      )
    Italic(value) =>
      @xlsx.Style::with_font(
        style,
        @xlsx.Font::with_values(
          bold?=font.bold,
          italic=value,
          strike?=font.strike,
          outline?=font.outline,
          shadow?=font.shadow,
          condense?=font.condense,
          extended?=font.extended,
          underline?=font.underline,
          size?=font.size,
          color?=font.color,
          color_theme?=font.color_theme,
          color_indexed?=font.color_indexed,
          color_tint?=font.color_tint,
          charset?=font.charset,
          family_number?=font.family_number,
          scheme?=font.scheme,
          vert_align?=font.vert_align,
          family?=font.family,
        ),
      )
    FontSize(size) =>
      @xlsx.Style::with_font(
        style,
        @xlsx.Font::with_values(
          bold?=font.bold,
          italic?=font.italic,
          strike?=font.strike,
          outline?=font.outline,
          shadow?=font.shadow,
          condense?=font.condense,
          extended?=font.extended,
          underline?=font.underline,
          size~,
          color?=font.color,
          color_theme?=font.color_theme,
          color_indexed?=font.color_indexed,
          color_tint?=font.color_tint,
          charset?=font.charset,
          family_number?=font.family_number,
          scheme?=font.scheme,
          vert_align?=font.vert_align,
          family?=font.family,
        ),
      )
    FontColor(color) =>
      @xlsx.Style::with_font(
        style,
        @xlsx.Font::with_values(
          bold?=font.bold,
          italic?=font.italic,
          strike?=font.strike,
          outline?=font.outline,
          shadow?=font.shadow,
          condense?=font.condense,
          extended?=font.extended,
          underline?=font.underline,
          size?=font.size,
          color=normalized_color(color),
          color_theme?=font.color_theme,
          color_indexed?=font.color_indexed,
          color_tint?=font.color_tint,
          charset?=font.charset,
          family_number?=font.family_number,
          scheme?=font.scheme,
          vert_align?=font.vert_align,
          family?=font.family,
        ),
      )
    FillColor(color) =>
      @xlsx.Style::with_fill(style, @xlsx.Fill::solid(normalized_color(color)))
    HorizontalAlign(align) => {
      let alignment = match style.alignment {
        Some(alignment) => alignment
        None => @xlsx.Alignment::with_values()
      }
      @xlsx.Style::with_alignment(
        style,
        @xlsx.Alignment::with_values(
          horizontal=align,
          vertical?=alignment.vertical,
          wrap_text?=alignment.wrap_text,
          text_rotation?=alignment.text_rotation,
          indent?=alignment.indent,
          shrink_to_fit?=alignment.shrink_to_fit,
          justify_last_line?=alignment.justify_last_line,
          reading_order?=alignment.reading_order,
          relative_indent?=alignment.relative_indent,
        ),
      )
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
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let worksheet = match self.workbook.sheet(sheet.name) {
    Some(worksheet) => worksheet
    None => raise EditFailed("sheet not found: " + sheet.name)
  }
  let first_row = if start_row < end_row { start_row } else { end_row }
  let last_row = if start_row < end_row { end_row } else { start_row }
  let first_col = if start_col < end_col { start_col } else { end_col }
  let last_col = if start_col < end_col { end_col } else { start_col }
  let cache : Map[Int32, Int32] = Map([])
  let mut row = first_row
  while row <= last_row {
    let mut col = first_col
    while col <= last_col {
      let address : MoCellAddress = { row, col, }
      let reference = address.ref_name()
      let stored_style = worksheet.get_cell_style(reference) catch { _ => None }
      let old_style_id = match stored_style {
        Some(value) => value
        None => 0
      }
      let new_style_id = match cache.get(old_style_id) {
        Some(value) => value
        None => {
          let original = self.workbook.get_style(old_style_id) catch {
            _ => @xlsx.Style::new()
          }
          let updated = apply_style_edit(original, edit)
          let id = self.workbook.add_style(updated)
          cache[old_style_id] = id
          id
        }
      }
      worksheet.set_cell_style(reference, new_style_id) catch {
        error => raise EditFailed(xlsx_error(error))
      }
      col = col + 1
    }
    row = row + 1
  }
  refresh_sheet(self, sheet_index)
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
    None => {
      let sheet = self.sheet_at(sheet_index) catch {
        _ => return MoCellStyle::plain()
      }
      let address : MoCellAddress = { row, col, }
      let stored = self.workbook.get_cell_style(sheet.name, address.ref_name()) catch {
        _ => None
      }
      match stored {
        Some(style_id) => style_summary(self.workbook, Some(style_id))
        None => MoCellStyle::plain()
      }
    }
  }
}

///|
pub fn MoWorkbook::row_height(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
) -> Double raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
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
  let sheet = self.sheet_at(sheet_index) catch {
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
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let worksheet = match self.workbook.sheet(sheet.name) {
    Some(worksheet) => worksheet
    None => raise EditFailed("sheet not found: " + sheet.name)
  }
  worksheet.set_row_height(row, height_pt) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  refresh_sheet(self, sheet_index)
}

///|
pub fn MoWorkbook::set_col_width(
  self : MoWorkbook,
  sheet_index : Int32,
  col : Int32,
  width_chars : Double,
) -> Unit raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let worksheet = match self.workbook.sheet(sheet.name) {
    Some(worksheet) => worksheet
    None => raise EditFailed("sheet not found: " + sheet.name)
  }
  worksheet.set_col_width(col, width_chars) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  refresh_sheet(self, sheet_index)
}
