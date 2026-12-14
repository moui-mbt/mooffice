///|
/// MoSheet M5 engine boundary: find/replace, rectangle sorting and read-only
/// filter aggregation. The app and renderers only consume these MoOffice DTOs.

///|
#derive(Eq, Debug)
pub(all) enum MoFindScope {
  FindCurrentSheet
  FindCurrentSelection(MoCellRange)
}

///|
#derive(Eq, Debug)
pub(all) struct MoFindOptions {
  query : String
  replacement : String
  match_case : Bool
  whole_cell : Bool
  scope : MoFindScope
  include_formulas : Bool
}

///|
#derive(Eq, Debug)
pub(all) struct MoFindResult {
  address : MoCellAddress
  match_text : String
  display_text : String
  formula_text : String?
  is_formula : Bool
  replaceable : Bool
  diagnostic : String?
}

///|
#derive(Eq, Debug)
pub(all) struct MoReplaceSummary {
  matched_count : Int32
  replaced_count : Int32
  skipped_count : Int32
  diagnostic : String?
}

///|
#derive(Eq, Debug)
pub(all) enum MoSortTypeOrder {
  SortNumbersTextBoolBlank
}

///|
#derive(Eq, Debug)
pub(all) struct MoSortSpec {
  range : MoCellRange
  key_col : Int32
  ascending : Bool
  has_header : Bool
  type_ordering : MoSortTypeOrder
}

///|
#derive(Eq, Debug)
pub(all) enum MoFilterValueKind {
  FilterText
  FilterNumber
  FilterBool
  FilterBlank
}

///|
#derive(Eq, Debug)
pub(all) struct MoFilterValue {
  display_text : String
  value_type : MoFilterValueKind
  unique_count : Int32
}

///|
#derive(Eq, Debug)
pub(all) struct MoFilterState {
  header_row : Int32
  column : Int32
  allowed_values : Array[String]
  matching_rows : Array[Int32]
  hidden_rows : Array[Int32]
  active : Bool
  diagnostic : String?
}

///|
fn m5_matches(
  text : String,
  query : String,
  match_case : Bool,
  whole_cell : Bool,
) -> Bool {
  if query == "" {
    return false
  }
  let source = if match_case { text } else { text.to_lower() }
  let needle = if match_case { query } else { query.to_lower() }
  if whole_cell {
    source == needle
  } else {
    source.contains(needle)
  }
}

///|
fn m5_replace_text(
  text : String,
  query : String,
  replacement : String,
  match_case : Bool,
  whole_cell : Bool,
) -> String {
  if query == "" {
    return text
  }
  let source = if match_case { text } else { text.to_lower() }
  let needle = if match_case { query } else { query.to_lower() }
  if whole_cell {
    return if source == needle { replacement } else { text }
  }
  if !source.contains(needle) {
    return text
  }
  let mut result = ""
  let mut cursor = 0
  while cursor <= text.length() {
    let found = source[cursor:].find(needle)
    match found {
      None => {
        result = result + text[cursor:].to_owned()
        break
      }
      Some(relative) => {
        let index = cursor + relative
        result = result + text[cursor:index].to_owned() + replacement
        cursor = index + needle.length()
      }
    }
  }
  result
}

///|
fn m5_scope_range(sheet : MoSheet, options : MoFindOptions) -> MoCellRange? {
  match options.scope {
    FindCurrentSelection(range) =>
      if range.first_row < 1 ||
        range.first_col < 1 ||
        range.last_row > sheet.row_count ||
        range.last_col > sheet.col_count {
        None
      } else {
        Some(range)
      }
    FindCurrentSheet =>
      if sheet.used_range.empty {
        None
      } else {
        Some(
          MoCellRange::new(
            sheet.used_range.first_row,
            sheet.used_range.first_col,
            sheet.used_range.last_row,
            sheet.used_range.last_col,
          ),
        )
      }
  }
}

///|
fn m5_valid_formula_replacement(text : String) -> Bool {
  let trimmed = text.trim().to_owned()
  trimmed.length() > 1 && trimmed.has_prefix("=")
}

///|
fn m5_find_cell(cell : MoCell, options : MoFindOptions) -> MoFindResult? {
  let is_formula = cell.formula is Some(_)
  let display = cell.formatted_display
  let formula_text = if is_formula { Some(cell.edit_text()) } else { None }
  let display_match = m5_matches(
    display,
    options.query,
    options.match_case,
    options.whole_cell,
  )
  let formula_source_match = match formula_text {
    Some(text) =>
      m5_matches(text, options.query, options.match_case, options.whole_cell)
    None => false
  }
  let formula_match = options.include_formulas && formula_source_match
  if !display_match && !formula_match {
    return None
  }
  let replacement_is_formula = m5_valid_formula_replacement(options.replacement)
  let replaceable = if is_formula {
    options.include_formulas && replacement_is_formula && formula_source_match
  } else {
    true
  }
  let diagnostic = if is_formula && !replaceable {
    if !options.include_formulas {
      Some(
        "公式单元格默认跳过；启用“包含公式”后仅接受合法公式替换值",
      )
    } else if !replacement_is_formula {
      Some(
        "替换值必须以“=”开头且不能为空，公式单元格未修改",
      )
    } else {
      Some(
        "仅显示值匹配，公式文本不含查找内容，公式单元格未修改",
      )
    }
  } else {
    None
  }
  Some({
    address: cell.address,
    match_text: if formula_match && formula_text is Some(text) {
      text
    } else {
      display
    },
    display_text: display,
    formula_text,
    is_formula,
    replaceable,
    diagnostic,
  })
}

///|
fn m5_address_order(left : MoCellAddress, right : MoCellAddress) -> Int32 {
  if left.row != right.row {
    left.row.compare(right.row)
  } else {
    left.col.compare(right.col)
  }
}

///|
/// Finds all matches in the requested scope in row-major order. Formula
/// display text is searched by default; raw formula text is searched only when
/// `include_formulas` is enabled.
pub fn MoWorkbook::find_all(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
) -> Array[MoFindResult] raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let results : Array[MoFindResult] = []
  let range = match m5_scope_range(sheet, options) {
    Some(range) => range
    None => return results
  }
  let mut row = range.first_row
  while row <= range.last_row {
    let mut col = range.first_col
    while col <= range.last_col {
      let reference = MoCellAddress::new(row, col).ref_name()
      match sheet.cells.get(reference) {
        Some(cell) =>
          match m5_find_cell(cell, options) {
            Some(result) => results.push(result)
            None => ()
          }
        None => ()
      }
      col = col + 1
    }
    row = row + 1
  }
  results
}

///|
pub fn MoWorkbook::find_next(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
  start_row : Int32,
  start_col : Int32,
) -> MoFindResult? raise MoXlsxError {
  let results = self.find_all(sheet_index, options)
  if results.length() == 0 {
    return None
  }
  let start : MoCellAddress = { row: start_row, col: start_col, }
  let mut chosen : MoFindResult? = None
  for result in results {
    if m5_address_order(result.address, start) > 0 {
      chosen = Some(result)
      break
    }
  }
  match chosen {
    Some(result) => Some(result)
    None => Some(results[0])
  }
}

///|
pub fn MoWorkbook::find_previous(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
  start_row : Int32,
  start_col : Int32,
) -> MoFindResult? raise MoXlsxError {
  let results = self.find_all(sheet_index, options)
  if results.length() == 0 {
    return None
  }
  let start : MoCellAddress = { row: start_row, col: start_col, }
  let mut chosen : MoFindResult? = None
  let mut index = 0
  while index < results.length() {
    if m5_address_order(results[index].address, start) < 0 {
      chosen = Some(results[index])
    } else {
      break
    }
    index = index + 1
  }
  match chosen {
    Some(result) => Some(result)
    None => Some(results[results.length() - 1])
  }
}

///|
fn m5_replacement_value(cell : MoCell, text : String) -> MoCellValue {
  if text == "" {
    return MoValueEmpty
  }
  match cell.kind {
    Number =>
      match (Some(@string.parse_double(text)) catch { _ => None }) {
        Some(number) => MoValueNumber(number)
        None => MoValueText(text)
      }
    Bool => {
      let upper = text.to_upper()
      if upper == "TRUE" {
        MoValueBool(true)
      } else if upper == "FALSE" {
        MoValueBool(false)
      } else {
        MoValueText(text)
      }
    }
    Text => MoValueText(text)
    Empty => MoValueText(text)
    Formula | ErrorCell => MoValueText(text)
  }
}

///|
/// Replaces one matching cell. Formula cells are skipped unless
/// `include_formulas` is enabled and the replacement is formula text. A
/// rejected formula is reported instead of writing its display string into the
/// formula cell.
pub fn MoWorkbook::replace_at(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
  row : Int32,
  col : Int32,
) -> MoReplaceSummary raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let address = MoCellAddress::new(row, col)
  let cell = match sheet.cells.get(address.ref_name()) {
    Some(cell) => cell
    None =>
      return {
        matched_count: 0,
        replaced_count: 0,
        skipped_count: 0,
        diagnostic: Some("目标单元格为空，没有可替换的匹配"),
      }
  }
  let result = match m5_find_cell(cell, options) {
    Some(result) => result
    None =>
      return {
        matched_count: 0,
        replaced_count: 0,
        skipped_count: 0,
        diagnostic: Some("目标单元格不再匹配查找内容"),
      }
  }
  if !result.replaceable {
    return {
      matched_count: 1,
      replaced_count: 0,
      skipped_count: 1,
      diagnostic: result.diagnostic,
    }
  }
  if cell.formula is Some(_) {
    let source = cell.edit_text()
    let replaced = m5_replace_text(
      source,
      options.query,
      options.replacement,
      options.match_case,
      options.whole_cell,
    )
    if replaced == source {
      return {
        matched_count: 1,
        replaced_count: 0,
        skipped_count: 1,
        diagnostic: Some(
          "公式文本不包含查找内容，公式单元格未修改",
        ),
      }
    }
    if !m5_valid_formula_replacement(replaced) {
      return {
        matched_count: 1,
        replaced_count: 0,
        skipped_count: 1,
        diagnostic: Some(
          "替换结果不是合法公式文本，公式单元格未修改",
        ),
      }
    }
    self.set_cell_value(sheet_index, row, col, MoValueFormula(replaced))
    return {
      matched_count: 1,
      replaced_count: 1,
      skipped_count: 0,
      diagnostic: None,
    }
  }
  let source = cell.formatted_display
  let replaced = m5_replace_text(
    source,
    options.query,
    options.replacement,
    options.match_case,
    options.whole_cell,
  )
  self.set_cell_value(
    sheet_index,
    row,
    col,
    m5_replacement_value(cell, replaced),
  )
  { matched_count: 1, replaced_count: 1, skipped_count: 0, diagnostic: None, }
}

///|
pub fn MoWorkbook::replace_all(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
) -> MoReplaceSummary raise MoXlsxError {
  let results = self.find_all(sheet_index, options)
  let mut matched_count = 0
  let mut replaced_count = 0
  let mut skipped_count = 0
  let mut diagnostic : String? = None
  for result in results {
    let summary = if result.is_formula && !result.replaceable {
      {
        matched_count: 1,
        replaced_count: 0,
        skipped_count: 1,
        diagnostic: result.diagnostic,
      }
    } else {
      self.replace_at(
        sheet_index,
        options,
        result.address.row,
        result.address.col,
      )
    }
    matched_count = matched_count + summary.matched_count
    replaced_count = replaced_count + summary.replaced_count
    skipped_count = skipped_count + summary.skipped_count
    match summary.diagnostic {
      Some(message) =>
        diagnostic = match diagnostic {
          Some(existing) => Some(existing + "；" + message)
          None => Some(message)
        }
      None => ()
    }
  }
  { matched_count, replaced_count, skipped_count, diagnostic, }
}

///|
fn m5_ranges_overlap(first : MoCellRange, second : MoCellRange) -> Bool {
  !(first.last_row < second.first_row ||
  first.first_row > second.last_row ||
  first.last_col < second.first_col ||
  first.first_col > second.last_col)
}

///|
fn m5_sort_rank(value : MoCellValue) -> Int32 {
  match value {
    MoValueNumber(_) => 0
    MoValueText(_) => 1
    MoValueBool(_) => 2
    MoValueEmpty => 3
    MoValueFormula(_) => 4
  }
}

///|
fn m5_compare_values(left : MoCellValue, right : MoCellValue) -> Int32 {
  let left_rank = m5_sort_rank(left)
  let right_rank = m5_sort_rank(right)
  if left_rank != right_rank {
    return left_rank.compare(right_rank)
  }
  match (left, right) {
    (MoValueNumber(a), MoValueNumber(b)) => a.compare(b)
    (MoValueText(a), MoValueText(b)) => a.compare(b)
    (MoValueBool(a), MoValueBool(b)) => a.compare(b)
    _ => 0
  }
}

///|
priv struct M5SortRow {
  original_index : Int32
  values : Array[MoCellValue]
  styles : Array[Int32?]
}

///|
fn m5_validate_sort_range(
  sheet : MoSheet,
  range : MoCellRange,
) -> Unit raise MoXlsxError {
  if range.first_row < 1 ||
    range.first_col < 1 ||
    range.last_row > sheet.row_count ||
    range.last_col > sheet.col_count {
    raise EditFailed("排序范围超出工作表边界")
  }
  if range.first_row == range.last_row || range.first_col == range.last_col {
    raise EditFailed("排序范围必须至少为 2 行 2 列")
  }
}

///|
fn m5_sort_rejection(sheet : MoSheet, range : MoCellRange) -> String? {
  let mut row = range.first_row
  while row <= range.last_row {
    let mut col = range.first_col
    while col <= range.last_col {
      match sheet.cell(row, col) {
        Some(cell) if cell.formula is Some(_) =>
          return Some(
            "排序范围包含公式 " +
            cell.address.ref_name() +
            "，M5 拒绝公式范围排序",
          )
        _ => ()
      }
      col = col + 1
    }
    row = row + 1
  }
  for merged in sheet.merged_cells {
    if m5_ranges_overlap(range, merged.range()) {
      return Some(
        "排序范围与合并单元格 " +
        merged.address() +
        " 相交，已拒绝以免破坏结构",
      )
    }
  }
  for validation in sheet.data_validations {
    for validation_range in validation.ranges {
      if m5_ranges_overlap(range, validation_range) {
        return Some(
          "排序范围与数据验证 " +
          validation.range_address() +
          " 相交，已拒绝以免丢失验证",
        )
      }
    }
  }
  for comment in sheet.comments {
    match comment.cell {
      Some(address) if range.contains(address.row, address.col) =>
        return Some(
          "排序范围包含批注 " +
          comment.anchor_ref() +
          "，已拒绝以免搬错批注",
        )
      _ => ()
    }
  }
  None
}

///|
/// Sorts a rectangular, pure-value range. Header rows are fixed, blank order is
/// numbers -> text -> booleans -> blanks ascending (reversed descending), and
/// ties keep the original row order. Formulas, merges, validations and comments
/// are rejected before any mutation.
pub fn MoWorkbook::sort_range(
  self : MoWorkbook,
  sheet_index : Int32,
  spec : MoSortSpec,
) -> Int32 raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let worksheet = match self.workbook.sheet(sheet.name) {
    Some(worksheet) => worksheet
    None => raise EditFailed("无法定位排序工作表")
  }
  let range = spec.range
  m5_validate_sort_range(sheet, range)
  if spec.key_col < range.first_col || spec.key_col > range.last_col {
    raise EditFailed("排序列不在所选范围内")
  }
  match m5_sort_rejection(sheet, range) {
    Some(message) => raise EditFailed(message)
    None => ()
  }
  let first_data_row = if spec.has_header {
    range.first_row + 1
  } else {
    range.first_row
  }
  if first_data_row > range.last_row {
    raise EditFailed("所选范围只有表头，没有可排序的数据行")
  }
  let rows : Array[M5SortRow] = []
  let mut source_row = first_data_row
  while source_row <= range.last_row {
    let values : Array[MoCellValue] = []
    let styles : Array[Int32?] = []
    let mut col = range.first_col
    while col <= range.last_col {
      let reference = MoCellAddress::new(source_row, col).ref_name()
      let value = match sheet.cells.get(reference) {
        Some(cell) => cell.value
        None => MoValueEmpty
      }
      let style = worksheet.get_cell_style(reference) catch { _ => None }
      values.push(value)
      styles.push(style)
      col = col + 1
    }
    rows.push({ original_index: source_row, values, styles, })
    source_row = source_row + 1
  }
  let key_index = spec.key_col - range.first_col
  rows.sort_by((left, right) => {
    let compared = m5_compare_values(
      left.values[key_index],
      right.values[key_index],
    )
    let ordered = if spec.ascending { compared } else { -compared }
    if ordered != 0 {
      ordered
    } else {
      left.original_index.compare(right.original_index)
    }
  })
  let mut destination_row = first_data_row
  for row_data in rows {
    let mut col = range.first_col
    let mut value_index = 0
    while col <= range.last_col {
      let reference = MoCellAddress::new(destination_row, col).ref_name()
      write_typed_value(
        self.workbook,
        sheet.name,
        reference,
        row_data.values[value_index],
      )
      let style_id = match row_data.styles[value_index] {
        Some(id) => id
        None => 0
      }
      worksheet.set_cell_style(reference, style_id) catch {
        error => raise EditFailed(xlsx_error(error))
      }
      col = col + 1
      value_index = value_index + 1
    }
    destination_row = destination_row + 1
  }
  refresh_sheet(self, sheet_index)
  ignore(self.recalculate_all())
  rows.length()
}

///|
priv struct M5FilterAggregate {
  display_text : String
  value_type : MoFilterValueKind
  count : Int32
}

///|
fn m5_filter_cell_value(cell : MoCell?) -> (String, MoFilterValueKind) {
  match cell {
    None => ("（空白）", FilterBlank)
    Some(cell) =>
      if cell.kind == Empty || cell.formatted_display == "" {
        ("（空白）", FilterBlank)
      } else {
        (
          cell.formatted_display,
          match cell.kind {
            Number => FilterNumber
            Bool => FilterBool
            Formula => {
              let upper = cell.formatted_display.to_upper()
              if upper == "TRUE" || upper == "FALSE" {
                FilterBool
              } else {
                match
                  (Some(@string.parse_double(cell.formatted_display)) catch {
                    _ => None
                  }) {
                  Some(_) => FilterNumber
                  None => FilterText
                }
              }
            }
            _ => FilterText
          },
        )
      }
  }
}

///|
pub fn MoWorkbook::filter_values(
  self : MoWorkbook,
  sheet_index : Int32,
  header_row : Int32,
  column : Int32,
  first_data_row : Int32,
  last_data_row : Int32,
) -> Array[MoFilterValue] raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  if header_row < 1 ||
    column < 1 ||
    column > sheet.col_count ||
    first_data_row < 1 ||
    last_data_row < first_data_row ||
    last_data_row > sheet.row_count {
    raise EditFailed("筛选表头或数据范围无效")
  }
  let aggregates : Array[M5FilterAggregate] = []
  let mut row = first_data_row
  while row <= last_data_row {
    let cell = sheet.cell(row, column)
    let (text, kind) = m5_filter_cell_value(cell)
    let mut found = false
    for index, aggregate in aggregates {
      if aggregate.display_text == text {
        aggregates[index] = { ..aggregate, count: aggregate.count + 1, }
        found = true
      }
    }
    if !found {
      aggregates.push({ display_text: text, value_type: kind, count: 1, })
    }
    row = row + 1
  }
  let values : Array[MoFilterValue] = []
  for aggregate in aggregates {
    values.push({
      display_text: aggregate.display_text,
      value_type: aggregate.value_type,
      unique_count: aggregate.count,
    })
  }
  values.sort_by((left, right) => {
    let left_rank = match left.value_type {
      FilterText => 0
      FilterNumber => 1
      FilterBool => 2
      FilterBlank => 3
    }
    let right_rank = match right.value_type {
      FilterText => 0
      FilterNumber => 1
      FilterBool => 2
      FilterBlank => 3
    }
    if left_rank != right_rank {
      left_rank.compare(right_rank)
    } else {
      left.display_text.compare(right.display_text)
    }
  })
  values
}

///|
pub fn MoWorkbook::build_filter_state(
  self : MoWorkbook,
  sheet_index : Int32,
  header_row : Int32,
  column : Int32,
  first_data_row : Int32,
  last_data_row : Int32,
  allowed_values : Array[String],
) -> MoFilterState raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  if header_row < 1 ||
    column < 1 ||
    column > sheet.col_count ||
    first_data_row < 1 ||
    last_data_row < first_data_row ||
    last_data_row > sheet.row_count {
    raise EditFailed("筛选范围无效")
  }
  let matching_rows : Array[Int32] = []
  let hidden_rows : Array[Int32] = []
  let mut row = first_data_row
  while row <= last_data_row {
    let (text, _) = m5_filter_cell_value(sheet.cell(row, column))
    if allowed_values.contains(text) {
      matching_rows.push(row)
    } else {
      hidden_rows.push(row)
    }
    row = row + 1
  }
  {
    header_row,
    column,
    allowed_values: allowed_values.copy(),
    matching_rows,
    hidden_rows,
    active: true,
    diagnostic: None,
  }
}
