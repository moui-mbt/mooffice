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
#derive(Eq, Debug)
pub(all) struct MoCellStyle {
  bold : Bool
  italic : Bool
  font_size_pt : Double?
  font_family : String?
  fill_hex : String?
  align : String?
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
}

///|
pub fn MoCell::edit_text(self : MoCell) -> String {
  match self.formula {
    Some(formula) => "=" + formula
    None => self.raw
  }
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
