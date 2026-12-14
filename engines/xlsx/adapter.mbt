///|
fn xlsx_error(error : @xlsx.XlsxError) -> String {
  @debug.to_string(error)
}

///|
let mo_recalc_formula_limit : Int32 = 4096

///|
fn empty_used_range() -> MoUsedRange {
  { first_row: 0, first_col: 0, last_row: 0, last_col: 0, empty: true, }
}

///|
fn used_range_of(cells : Map[String, MoCell]) -> MoUsedRange {
  if cells.length() == 0 {
    return empty_used_range()
  }
  let mut first_row = excel_max_rows
  let mut first_col = excel_max_cols
  let mut last_row = 1
  let mut last_col = 1
  for _, cell in cells {
    if cell.address.row < first_row {
      first_row = cell.address.row
    }
    if cell.address.col < first_col {
      first_col = cell.address.col
    }
    if cell.address.row > last_row {
      last_row = cell.address.row
    }
    if cell.address.col > last_col {
      last_col = cell.address.col
    }
  }
  { first_row, first_col, last_row, last_col, empty: false, }
}

///|
fn empty_recalc_info() -> MoRecalcInfo {
  {
    formula_count: 0,
    evaluated_count: 0,
    cycle_count: 0,
    error_count: 0,
    limit_hit: false,
    limit: mo_recalc_formula_limit,
  }
}

///|
fn number_format_kind(format : @xlsx.NumberFormat?) -> MoNumberFormat {
  match format {
    None => General
    Some(@xlsx.Builtin(id)) =>
      if id == 2 {
        Fixed2
      } else if id == 10 {
        Percent2
      } else if id == 0 {
        General
      } else {
        Builtin(id)
      }
    Some(@xlsx.Custom(code)) => {
      let normalized = code.trim().to_lower()
      if normalized == "general" {
        General
      } else if normalized == "0.00" {
        Fixed2
      } else if normalized == "0.00%" {
        Percent2
      } else if normalized.contains("¥") && normalized.contains("#,##0.00") {
        CurrencyYen
      } else if normalized.contains("$") && normalized.contains("#,##0.00") {
        CurrencyDollar
      } else {
        Custom(code)
      }
    }
  }
}

///|
fn calc_error_for_code(code : String) -> MoCalcError {
  match code {
    "#CALC!" =>
      {
        code: "#CYCLE!",
        message: "循环引用：公式依赖自身或形成循环",
        cycle: true,
      }
    "#DIV/0!" => { code, message: "除零错误", cycle: false, }
    "#REF!" =>
      {
        code,
        message: "引用无效：工作表或单元格不存在",
        cycle: false,
      }
    "#NAME?" => { code, message: "未知函数或名称", cycle: false, }
    "#VALUE!" => { code, message: "参数类型不兼容", cycle: false, }
    "#NUM!" => { code, message: "数值超出范围", cycle: false, }
    "#N/A" => { code, message: "结果不可用", cycle: false, }
    _ => { code, message: "公式计算错误 " + code, cycle: false, }
  }
}

///|
fn calc_parse_error(message : String) -> MoCalcError {
  { code: "#ERROR!", message: "公式解析失败：" + message, cycle: false, }
}

///|
fn limit_error(limit : Int32) -> MoCalcError {
  {
    code: "#LIMIT!",
    message: "重算达到 \{limit} 个公式上限，未计算",
    cycle: false,
  }
}

///|
fn typed_cell_text(value : @xlsx.CellValue?) -> String {
  match value {
    None => ""
    Some(@xlsx.String(text)) => text
    Some(@xlsx.Numeric(number)) => number.to_string()
    Some(@xlsx.Bool(flag)) => if flag { "TRUE" } else { "FALSE" }
    Some(@xlsx.Error(text)) => text
  }
}

///|
fn calc_typed_result(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  reference : String,
) -> Result[@xlsx.CellValue?, String] {
  let value = workbook.calc_cell_typed(sheet_name, reference) catch {
    error => return Err(xlsx_error(error))
  }
  Ok(value)
}

///|
/// Fresh formula evaluation. Returns (unformatted display, formatted display,
/// error). A raised structural/parse error is surfaced as `#ERROR!`; cached
/// values are never substituted here.
fn evaluate_formula(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  reference : String,
) -> (String, String, MoCalcError?) {
  let typed = calc_typed_result(workbook, sheet_name, reference)
  match typed {
    Err(message) => {
      let error = calc_parse_error(message)
      (error.code, error.code, Some(error))
    }
    Ok(None) => ("", "", None)
    Ok(Some(@xlsx.Error(code))) => {
      let error = calc_error_for_code(code)
      (error.code, error.code, Some(error))
    }
    Ok(Some(value)) => {
      let display = typed_cell_text(Some(value))
      let formatted = workbook.calc_cell_value(sheet_name, reference) catch {
        _ => display
      }
      (display, formatted, None)
    }
  }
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
  result = {
    ..result,
    number_format_kind: number_format_kind(style.number_format),
  }
  result
}

///|
fn sheet_cell(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  row : Int32,
  col : Int32,
  previous : MoCell?,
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
      let cached_display = match stored {
        Some(text) if text != "" => Some(text)
        _ => None
      }
      // Fresh evaluation is performed by the bounded recalculate pass after
      // DTO construction. Reuse the previous display only when the formula is
      // unchanged; otherwise fall back to the XLSX cache until recalc runs.
      let fallback = match cached_display {
        Some(text) => text
        None => "=" + formula_text
      }
      let (display, formatted_display, error) = match previous {
        Some(old) =>
          match old.formula {
            Some(old_formula) if old_formula == formula_text =>
              (old.display, old.formatted_display, old.error)
            _ => (fallback, fallback, None)
          }
        None => (fallback, fallback, None)
      }
      Some({
        address,
        raw: "=" + formula_text,
        display,
        formatted_display,
        cached_display,
        error,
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
      let formatted_display = workbook.get_cell_value(sheet_name, reference) catch {
        _ => Some(display)
      }
      let formatted_display = match formatted_display {
        Some(text) => text
        None => display
      }
      let error = match raw_value {
        Some(@xlsx.Error(code)) => Some(calc_error_for_code(code))
        _ => None
      }
      Some({
        address,
        raw,
        display,
        formatted_display,
        cached_display: None,
        error,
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
  index : Int32,
  previous : MoSheet?,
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
      let address : MoCellAddress = { row, col, }
      let reference = address.ref_name()
      let previous_cell = match previous {
        Some(sheet) => sheet.cells.get(reference)
        None => None
      }
      match sheet_cell(workbook, name, row, col, previous_cell) {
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
  let (merged_cells, merge_diagnostics) = m4_build_merges(workbook, name, index)
  let (data_validations, validation_diagnostics) = m4_build_validations(
    workbook, name,
  )
  let (comments, comment_diagnostics) = m4_build_comments(workbook, name)
  let m4_diagnostics : Array[String] = []
  for diagnostic in merge_diagnostics {
    m4_diagnostics.push(diagnostic)
  }
  for diagnostic in validation_diagnostics {
    m4_diagnostics.push(diagnostic)
  }
  for diagnostic in comment_diagnostics {
    m4_diagnostics.push(diagnostic)
  }
  let provisional : MoSheet = {
    name,
    index,
    row_count: excel_max_rows,
    col_count: excel_max_cols,
    hidden,
    cells,
    row_heights,
    col_widths,
    default_row_height_pt,
    default_col_width_chars,
    merged_ranges,
    used_range: used_range_of(cells),
    charts: [],
    conditional_formats: [],
    freeze_panes: MoFreezePanes::none(),
    merged_cells,
    data_validations,
    comments,
    m4_diagnostics,
  }
  let charts = m3_build_charts(workbook, worksheet, provisional)
  let conditional_formats = m3_build_conditional_formats(workbook, worksheet)
  let freeze_panes = m3_build_freeze_panes(worksheet)
  { ..provisional, charts, conditional_formats, freeze_panes, }
}

///|
fn build_workbook(workbook : @xlsx.Workbook) -> Array[MoSheet] {
  let result : Array[MoSheet] = []
  let names = workbook.get_sheet_list()
  for index, name in names {
    match workbook.sheet(name) {
      Some(worksheet) =>
        result.push(build_sheet(workbook, worksheet, name, index, None))
      None => ()
    }
  }
  result
}

///|
fn make_workbook(workbook : @xlsx.Workbook) -> MoWorkbook {
  let result : MoWorkbook = {
    workbook,
    sheets_data: build_workbook(workbook),
    active_index: workbook.get_active_sheet_index(),
    recalc_info: empty_recalc_info(),
  }
  ignore(result.recalculate_all())
  result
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
/// Writes a fresh cached value next to every formula before serialization.
/// Later reopen still recalculates; the cache exists so other OOXML readers
/// and the fallback path see the same value as the grid.
fn MoWorkbook::sync_formula_caches(self : MoWorkbook) -> Unit {
  let mut evaluated = 0
  let mut sheet_index = 0
  while sheet_index < self.sheets_data.length() {
    let sheet = self.sheets_data[sheet_index]
    match self.workbook.sheet(sheet.name) {
      None => ()
      Some(worksheet) =>
        for reference, cell in sheet.cells {
          match cell.formula {
            None => ()
            Some(formula) =>
              if evaluated < mo_recalc_formula_limit {
                let (display, _formatted, error) = evaluate_formula(
                  self.workbook,
                  sheet.name,
                  reference,
                )
                let cached = match error {
                  Some(problem) => problem.code
                  None => display
                }
                worksheet.set_cell_formula(reference, formula, value=cached) catch {
                  _ => ()
                }
                evaluated = evaluated + 1
              } else {
                worksheet.set_cell_formula(reference, formula, value="#LIMIT!") catch {
                  _ => ()
                }
              }
          }
        }
    }
    sheet_index = sheet_index + 1
  }
}

///|
pub fn MoWorkbook::save(
  self : MoWorkbook,
) -> FixedArray[Byte] raise MoXlsxError {
  self.sync_formula_caches()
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
    sheet_index,
    Some(sheet),
  )
}

///|
/// Recalculates every formula cell in every sheet. Only cells present in the
/// sparse used maps are inspected. Evaluation stops after
/// `mo_recalc_formula_limit` formulas so an adversarial workbook cannot block
/// the UI; remaining formulas display `#LIMIT!`.

///|
/// Bounded recalculation used by `recalculate_all` and tests. A limit of
/// zero or less marks every formula `#LIMIT!`.
pub fn MoWorkbook::recalculate_with_limit(
  self : MoWorkbook,
  limit : Int32,
) -> MoRecalcInfo {
  let mut formula_count = 0
  let mut evaluated_count = 0
  let mut cycle_count = 0
  let mut error_count = 0
  let mut limit_hit = false
  let mut sheet_index = 0
  while sheet_index < self.sheets_data.length() {
    let sheet = self.sheets_data[sheet_index]
    let cells : Map[String, MoCell] = Map([])
    for reference, cell in sheet.cells {
      if cell.formula is Some(_) {
        formula_count = formula_count + 1
        if evaluated_count < limit {
          let (display, formatted_display, error) = evaluate_formula(
            self.workbook,
            sheet.name,
            reference,
          )
          evaluated_count = evaluated_count + 1
          match error {
            Some(problem) => {
              error_count = error_count + 1
              if problem.cycle {
                cycle_count = cycle_count + 1
              }
            }
            None => ()
          }
          cells[reference] = { ..cell, display, formatted_display, error, }
        } else {
          limit_hit = true
          let error = limit_error(limit)
          error_count = error_count + 1
          cells[reference] = {
            ..cell,
            display: error.code,
            formatted_display: error.code,
            error: Some(error),
          }
        }
      } else {
        cells[reference] = cell
      }
    }
    self.sheets_data[sheet_index] = {
      ..sheet,
      cells,
      used_range: used_range_of(cells),
    }
    sheet_index = sheet_index + 1
  }
  let info : MoRecalcInfo = {
    formula_count,
    evaluated_count,
    cycle_count,
    error_count,
    limit_hit,
    limit,
  }
  self.recalc_info = info
  info
}

///|
pub fn MoWorkbook::recalculate_all(self : MoWorkbook) -> MoRecalcInfo {
  self.recalculate_with_limit(mo_recalc_formula_limit)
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
  ignore(self.recalculate_all())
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
  ignore(self.recalculate_all())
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
  ignore(self.recalculate_all())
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
fn style_with_number_format(
  style : @xlsx.Style,
  format : MoNumberFormat,
) -> @xlsx.Style {
  match format {
    General => @xlsx.Style::with_number_format(style, "General")
    Fixed2 => @xlsx.Style::with_builtin_number_format(style, 2)
    Percent2 => @xlsx.Style::with_builtin_number_format(style, 10)
    CurrencyYen => @xlsx.Style::with_number_format(style, "\"¥\"#,##0.00")
    CurrencyDollar => @xlsx.Style::with_number_format(style, "\"$\"#,##0.00")
    Builtin(id) => @xlsx.Style::with_builtin_number_format(style, id)
    Custom(code) => @xlsx.Style::with_number_format(style, code)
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
    NumberFormat(format) => style_with_number_format(style, format)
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
pub fn MoWorkbook::set_number_format_range(
  self : MoWorkbook,
  sheet_index : Int32,
  start_row : Int32,
  start_col : Int32,
  end_row : Int32,
  end_col : Int32,
  format : MoNumberFormat,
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
      let applicable = match sheet.cells.get(reference) {
        None => true
        Some(cell) =>
          match cell.kind {
            Empty | Number => true
            Text | Bool | ErrorCell => false
            Formula =>
              match calc_typed_result(self.workbook, sheet.name, reference) {
                Ok(Some(@xlsx.Numeric(_))) => true
                _ => false
              }
          }
      }
      if applicable {
        let stored_style = worksheet.get_cell_style(reference) catch {
          _ => None
        }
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
            let updated = apply_style_edit(original, NumberFormat(format))
            let id = self.workbook.add_style(updated)
            cache[old_style_id] = id
            id
          }
        }
        worksheet.set_cell_style(reference, new_style_id) catch {
          error => raise EditFailed(xlsx_error(error))
        }
      }
      col = col + 1
    }
    row = row + 1
  }
  refresh_sheet(self, sheet_index)
  ignore(self.recalculate_all())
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

///|
fn sheet_name_problem(name : String) -> String? {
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
fn formula_references_sheet(formula : String, sheet_name : String) -> Bool {
  let chars = formula.to_array()
  let target = sheet_name.to_array()
  let mut index = 0
  while index < chars.length() {
    if chars[index] == '!' && index >= target.length() {
      let mut offset = 0
      let mut same = true
      while offset < target.length() {
        if chars[index - target.length() + offset] != target[offset] {
          same = false
        }
        offset = offset + 1
      }
      if same {
        return true
      }
    }
    if chars[index] == '\'' {
      let mut cursor = index + 1
      let name_chars : Array[Char] = []
      while cursor < chars.length() {
        if chars[cursor] == '\'' {
          if cursor + 1 < chars.length() && chars[cursor + 1] == '\'' {
            name_chars.push('\'')
            cursor = cursor + 2
          } else {
            break
          }
        } else {
          name_chars.push(chars[cursor])
          cursor = cursor + 1
        }
      }
      if cursor + 1 < chars.length() &&
        chars[cursor + 1] == '!' &&
        name_chars.length() == target.length() {
        let mut offset = 0
        let mut same = true
        while offset < target.length() {
          if name_chars[offset] != target[offset] {
            same = false
          }
          offset = offset + 1
        }
        if same {
          return true
        }
      }
      index = cursor + 1
    } else {
      index = index + 1
    }
  }
  let normalized_formula = formula.to_lower()
  let normalized_name = sheet_name.to_lower()
  normalized_formula.contains(normalized_name + "!") ||
  normalized_formula.contains(normalized_name + "'!")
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
          if formula_references_sheet(formula, sheet_name) {
            return true
          }
        None => ()
      }
    }
  }
  false
}

///|
fn MoWorkbook::rebuild_workbook(self : MoWorkbook) -> Unit {
  self.sheets_data = build_workbook(self.workbook)
  let max_sheet = (self.sheets_data.length() - 1).max(0)
  let upstream_active = self.workbook.get_active_sheet_index()
  self.active_index = if upstream_active < 0 {
    0
  } else if upstream_active > max_sheet {
    max_sheet
  } else {
    upstream_active
  }
  ignore(self.recalculate_all())
}

///|
pub fn MoWorkbook::add_sheet(
  self : MoWorkbook,
  name : String,
) -> Int32 raise MoXlsxError {
  match sheet_name_problem(name) {
    Some(message) => raise EditFailed(message)
    None => ()
  }
  if self.sheet_names().contains(name) {
    raise EditFailed("工作表名已存在：" + name)
  }
  let index = self.sheets_data.length()
  ignore(
    self.workbook.add_sheet(name) catch {
      error => raise EditFailed("新增工作表失败：" + xlsx_error(error))
    },
  )
  self.workbook.set_active_sheet(index)
  self.rebuild_workbook()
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
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  match sheet_name_problem(new_name) {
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
  self.workbook.set_sheet_name(sheet.name, new_name) catch {
    error => raise EditFailed("重命名工作表失败：" + xlsx_error(error))
  }
  self.rebuild_workbook()
}

///|
pub fn MoWorkbook::delete_sheet(
  self : MoWorkbook,
  sheet_index : Int32,
) -> Unit raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  if self.sheets_data.length() <= 1 {
    raise EditFailed("不能删除最后一个工作表")
  }
  let active_before = self.active_index
  self.workbook.delete_sheet(sheet.name) catch {
    error => raise EditFailed("删除工作表失败：" + xlsx_error(error))
  }
  let count_after = self.sheets_data.length() - 1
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
  self.workbook.set_active_sheet(active_after)
  self.rebuild_workbook()
}
