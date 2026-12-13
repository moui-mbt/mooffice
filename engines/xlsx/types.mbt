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
#derive(Eq, Debug)
pub(all) struct MoSheet {
  name : String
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
  priv sheets_data : Array[MoSheet]
  priv mut active_index : Int32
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
