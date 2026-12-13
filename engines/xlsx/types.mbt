///|
/// Number formats exposed to the editor. The engine maps these to upstream
/// built-in/custom codes; the UI never stores `@xlsx.Style` values.
#derive(Eq, Debug)
pub(all) enum MoNumberFormat {
  General
  Fixed2
  Percent2
  CurrencyYen
  CurrencyDollar
  Builtin(Int32)
  Custom(String)
}

///|
pub fn MoNumberFormat::label(self : MoNumberFormat) -> String {
  match self {
    General => "常规"
    Fixed2 => "0.00"
    Percent2 => "0.00%"
    CurrencyYen => "货币 ¥"
    CurrencyDollar => "货币 $"
    Builtin(id) => "内置 " + id.to_string()
    Custom(code) => code
  }
}

///|
pub fn MoNumberFormat::picker_id(self : MoNumberFormat) -> String {
  match self {
    General => "general"
    Fixed2 => "fixed2"
    Percent2 => "percent2"
    CurrencyYen => "currency_yen"
    CurrencyDollar => "currency_dollar"
    Builtin(id) => "builtin:" + id.to_string()
    Custom(code) => "custom:" + code
  }
}

///|
pub fn MoNumberFormat::from_picker_id(id : String) -> MoNumberFormat? {
  match id {
    "general" => Some(General)
    "fixed2" => Some(Fixed2)
    "percent2" => Some(Percent2)
    "currency_yen" => Some(CurrencyYen)
    "currency_dollar" => Some(CurrencyDollar)
    _ =>
      if id.has_prefix("builtin:") {
        let suffix = id[8:].to_owned()
        let number = Some(@string.parse_int(suffix)) catch { _ => None }
        match number {
          Some(value) => Some(Builtin(value))
          None => None
        }
      } else if id.has_prefix("custom:") {
        Some(Custom(id[7:].to_owned()))
      } else {
        None
      }
  }
}

///|
/// A calculation error attached to a formula cell. `cycle` is true only when
/// the upstream evaluator reported `#CALC!`, which MoOffice maps to the
/// readable `#CYCLE!` code.
#derive(Eq, Debug)
pub(all) struct MoCalcError {
  code : String
  message : String
  cycle : Bool
}

///|
/// Sparse used range of a worksheet. `empty` is true when no cells exist.
#derive(Eq, Debug)
pub(all) struct MoUsedRange {
  first_row : Int32
  first_col : Int32
  last_row : Int32
  last_col : Int32
  empty : Bool
}

///|
pub fn MoUsedRange::cell_count(self : MoUsedRange) -> Int32 {
  if self.empty {
    0
  } else {
    (self.last_row - self.first_row + 1) * (self.last_col - self.first_col + 1)
  }
}

///|
pub fn MoUsedRange::address(self : MoUsedRange) -> String {
  if self.empty {
    ""
  } else {
    let first : MoCellAddress = { row: self.first_row, col: self.first_col, }
    let last : MoCellAddress = { row: self.last_row, col: self.last_col, }
    if first.row == last.row && first.col == last.col {
      first.ref_name()
    } else {
      first.ref_name() + ":" + last.ref_name()
    }
  }
}

///|
/// Workbook-level recalculation summary. `limit_hit` means some formula cells
/// were not evaluated because `limit` was reached; those cells display
/// `#LIMIT!` instead of a stale cached value.
#derive(Eq, Debug)
pub(all) struct MoRecalcInfo {
  formula_count : Int32
  evaluated_count : Int32
  cycle_count : Int32
  error_count : Int32
  limit_hit : Bool
  limit : Int32
}

///|
pub fn MoRecalcInfo::message(self : MoRecalcInfo) -> String {
  let text = "重算 \{self.evaluated_count}/\{self.formula_count} 个公式"
  if self.limit_hit {
    text + "（达到上限 \{self.limit}）"
  } else if self.cycle_count > 0 {
    text + " · 循环 \{self.cycle_count}"
  } else if self.error_count > 0 {
    text + " · 错误 \{self.error_count}"
  } else {
    text
  }
}

///|
/// MoOffice-owned spreadsheet DTOs. The app, editors and platform entrypoints
/// never see `moonbitlang/mbtexcel` types.

///|
pub(all) suberror MoXlsxError {
  LoadFailed(String)
  SaveFailed(String)
  EditFailed(String)
  BuildFailed(String)
}

///|
pub impl Show for MoXlsxError with fn output(self, logger) {
  match self {
    LoadFailed(message) => logger.write_string("load failed: " + message)
    SaveFailed(message) => logger.write_string("save failed: " + message)
    EditFailed(message) => logger.write_string("edit failed: " + message)
    BuildFailed(message) => logger.write_string("build failed: " + message)
  }
}

///|
pub extend MoXlsxError with Show::{to_string}

///|
pub let excel_max_rows : Int32 = 1048576

///|
pub let excel_max_cols : Int32 = 16384

///|
#derive(Eq, Debug)
pub(all) struct MoCellAddress {
  row : Int32
  col : Int32
}

///|
pub fn MoCellAddress::new(row : Int32, col : Int32) -> MoCellAddress {
  { row, col, }
}

///|
pub fn MoCellAddress::ref_name(self : MoCellAddress) -> String {
  let mut number = self.col
  let letters : Array[Char] = []
  while number > 0 {
    let rem = (number - 1) % 26
    letters.push((65 + rem).unsafe_to_char())
    number = (number - 1) / 26
  }
  let mut text = ""
  let mut index = letters.length() - 1
  while index >= 0 {
    text = text + String::from_array([letters[index]])
    index = index - 1
  }
  text + self.row.to_string()
}

///|
#derive(Eq, Debug)
pub(all) enum MoCellKind {
  Empty
  Text
  Number
  Bool
  Formula
  ErrorCell
}

///|
/// Typed cell value exposed to the editor and app. Formulas retain their
/// leading `=` so copy/cut/paste can preserve their source text exactly.
#derive(Eq, Debug)
pub(all) enum MoCellValue {
  MoValueEmpty
  MoValueText(String)
  MoValueNumber(Double)
  MoValueBool(Bool)
  MoValueFormula(String)
}

///|
pub fn MoCellValue::is_empty(self : MoCellValue) -> Bool {
  match self {
    MoValueEmpty => true
    _ => false
  }
}

///|
pub fn MoCellValue::kind(self : MoCellValue) -> MoCellKind {
  match self {
    MoValueEmpty => Empty
    MoValueText(_) => Text
    MoValueNumber(_) => Number
    MoValueBool(_) => Bool
    MoValueFormula(_) => Formula
  }
}

///|
pub fn MoCellValue::text(self : MoCellValue) -> String {
  match self {
    MoValueEmpty => ""
    MoValueText(text) => text
    MoValueNumber(value) => value.to_string()
    MoValueBool(value) => if value { "TRUE" } else { "FALSE" }
    MoValueFormula(formula) => formula
  }
}

///|
/// A single property edit applied to every cell in a rectangular range. The
/// engine rebuilds the complete upstream Style from the existing style id, so
/// borders, number formats and other unedited components survive.
#derive(Eq, Debug)
pub(all) enum MoStyleEdit {
  Bold(Bool)
  Italic(Bool)
  FontSize(Double)
  FontColor(String)
  FillColor(String)
  HorizontalAlign(String)
  NumberFormat(MoNumberFormat)
}

///|
#derive(Eq, Debug)
pub(all) struct MoCellStyle {
  bold : Bool
  italic : Bool
  font_size_pt : Double?
  font_family : String?
  fill_hex : String?
  align : String?
  font_color_hex : String?
  /// True when the original style carries at least one explicit border.
  has_border : Bool
  /// Upstream number format summarized as MoOffice text: a custom format code
  /// verbatim, or `builtin:<id>` for a built-in format.
  number_format : String?
  /// Semantic number format used by the toolbar and formatting comparisons.
  number_format_kind : MoNumberFormat
  /// Original upstream style id. Keeping it lets a later style edit rebuild
  /// the complete upstream Style without discarding borders, number formats,
  /// protection or future/unknown components.
  style_id : Int32?
}

///|
pub fn MoCellStyle::plain() -> MoCellStyle {
  {
    bold: false,
    italic: false,
    font_size_pt: None,
    font_family: None,
    fill_hex: None,
    align: None,
    font_color_hex: None,
    has_border: false,
    number_format: None,
    number_format_kind: General,
    style_id: None,
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoCell {
  address : MoCellAddress
  /// User-entered text: formulas keep their leading `=`.
  raw : String
  /// Computed/display text used by the grid.
  display : String
  /// Display text after applying the cell's number format. The grid uses this;
  /// formula text and edit drafts continue to use the raw formula/value.
  formatted_display : String
  /// Value cached in the XLSX. It is retained for diagnostics and only used as
  /// fallback; a fresh evaluation always wins.
  cached_display : String?
  /// Calculation error code/message. Formula cells remain `Formula` so the
  /// formula bar can still edit them.
  error : MoCalcError?
  /// Formula text without the leading `=`, when this is a formula cell.
  formula : String?
  kind : MoCellKind
  style : MoCellStyle
  /// Typed source value for lossless copy/paste.
  value : MoCellValue
}

///|
pub fn MoCell::edit_text(self : MoCell) -> String {
  match self.formula {
    Some(formula) => "=" + formula
    None => self.raw
  }
}

///|
pub fn MoCell::typed_value(self : MoCell) -> MoCellValue {
  self.value
}

///|
pub fn MoCell::formatted_text(self : MoCell) -> String {
  self.formatted_display
}

///|
pub fn MoCell::has_error(self : MoCell) -> Bool {
  self.error is Some(_)
}

///|
#derive(Eq, Debug)
pub(all) struct MoSheet {
  name : String
  /// Zero-based position in workbook order.
  index : Int32
  row_count : Int32
  col_count : Int32
  hidden : Bool
  /// Sparse cell map keyed by A1 reference. Empty cells are absent.
  cells : Map[String, MoCell]
  /// Explicit row heights in points, keyed by 1-based row index.
  row_heights : Map[Int32, Double]
  /// Explicit column widths in Excel character units, keyed by 1-based column
  /// index. mbtexcel stores widths as `width * 8` pixels.
  col_widths : Map[Int32, Double]
  default_row_height_pt : Double
  default_col_width_chars : Double
  /// Merged ranges are read-only metadata in M1 for display/round-trip tests;
  /// merge/unmerge editing itself is out of scope.
  merged_ranges : Array[String]
  /// Sparse used range computed from `cells`.
  used_range : MoUsedRange
}

///|
pub fn MoSheet::cell(self : MoSheet, row : Int32, col : Int32) -> MoCell? {
  let address : MoCellAddress = { row, col, }
  self.cells.get(address.ref_name())
}

///|
pub fn MoSheet::cell_count(self : MoSheet) -> Int32 {
  self.cells.length()
}

///|
pub fn MoSheet::row_height(self : MoSheet, row : Int32) -> Double {
  match self.row_heights.get(row) {
    Some(value) => value
    None => self.default_row_height_pt
  }
}

///|
pub fn MoSheet::col_width(self : MoSheet, col : Int32) -> Double {
  match self.col_widths.get(col) {
    Some(value) => value
    None => self.default_col_width_chars
  }
}

///|
pub fn MoSheet::last_used_row(self : MoSheet) -> Int32 {
  let mut result = 0
  for _, cell in self.cells {
    if cell.address.row > result {
      result = cell.address.row
    }
  }
  result
}

///|
pub fn MoSheet::last_used_col(self : MoSheet) -> Int32 {
  let mut result = 0
  for _, cell in self.cells {
    if cell.address.col > result {
      result = cell.address.col
    }
  }
  result
}

///|
pub struct MoWorkbook {
  priv workbook : @xlsx.Workbook
  priv mut sheets_data : Array[MoSheet]
  priv mut active_index : Int32
  priv mut recalc_info : MoRecalcInfo
}

///|
pub fn MoWorkbook::sheet_count(self : MoWorkbook) -> Int32 {
  self.sheets_data.length()
}

///|
pub fn MoWorkbook::sheet_names(self : MoWorkbook) -> Array[String] {
  let names : Array[String] = []
  for sheet in self.sheets_data {
    names.push(sheet.name)
  }
  names
}

///|
pub fn MoWorkbook::sheet_at(
  self : MoWorkbook,
  index : Int32,
) -> MoSheet raise MoXlsxError {
  if index < 0 || index >= self.sheets_data.length() {
    raise LoadFailed("sheet index \{index} is out of range")
  }
  self.sheets_data[index]
}

///|
pub fn MoWorkbook::sheets(self : MoWorkbook) -> Array[MoSheet] {
  self.sheets_data.copy()
}

///|
pub fn MoWorkbook::active_sheet_index(self : MoWorkbook) -> Int32 {
  self.active_index
}

///|
pub fn MoWorkbook::set_active_sheet(
  self : MoWorkbook,
  index : Int32,
) -> Unit raise MoXlsxError {
  if index < 0 || index >= self.sheets_data.length() {
    raise EditFailed("sheet index \{index} is out of range")
  }
  self.workbook.set_active_sheet(index)
  self.active_index = index
}

///|
pub fn MoWorkbook::cell_at(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
) -> MoCell? {
  let sheet = self.sheet_at(sheet_index) catch { _ => return None }
  sheet.cell(row, col)
}

///|
pub fn MoWorkbook::recalc_info(self : MoWorkbook) -> MoRecalcInfo {
  self.recalc_info
}
