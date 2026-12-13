///|
/// MoOffice-owned DOCX DTOs shared by the wasm-gc preview build. The public
/// surface mirrors `engines/docx`; only native can perform real DOCX I/O.

///|
pub(all) suberror MoDocxError {
  LoadFailed(String)
  RenderFailed(String)
  SaveFailed(String)
  EditFailed(String)
  BuildFailed(String)
  Unsupported(String)
  PdfFailed(String)
  NativeOnly(String)
}

///|
pub impl Show for MoDocxError with fn output(self, logger) {
  match self {
    LoadFailed(message) => logger.write_string("load failed: " + message)
    RenderFailed(message) => logger.write_string("render failed: " + message)
    SaveFailed(message) => logger.write_string("save failed: " + message)
    EditFailed(message) => logger.write_string("edit failed: " + message)
    BuildFailed(message) => logger.write_string("build failed: " + message)
    Unsupported(message) => logger.write_string("unsupported: " + message)
    PdfFailed(message) => logger.write_string("pdf failed: " + message)
    NativeOnly(message) => logger.write_string("pdf native only: " + message)
  }
}

///|
pub extend MoDocxError with Show::{to_string}

///|
#derive(Eq, Debug)
pub(all) struct MoDocColor {
  r : Int32
  g : Int32
  b : Int32
}

///|
pub fn MoDocColor::new(r : Int32, g : Int32, b : Int32) -> MoDocColor {
  {
    r: r.clamp(min=0, max=255),
    g: g.clamp(min=0, max=255),
    b: b.clamp(min=0, max=255),
  }
}

///|
pub fn MoDocColor::to_hex(self : MoDocColor) -> String {
  let digits = "0123456789ABCDEF"
  let units = digits.code_units()
  let builder = StringBuilder(capacity=6)
  for channel in [self.r, self.g, self.b] {
    let value = channel.clamp(min=0, max=255)
    builder.write_char(units[value >> 4].to_int().unsafe_to_char())
    builder.write_char(units[value & 0xF].to_int().unsafe_to_char())
  }
  builder.to_string()
}

///|
pub fn MoDocColor::from_hex(value : String) -> MoDocColor? {
  let raw = if value.has_prefix("#") { value[1:].to_owned() } else { value }
  if raw.length() != 6 {
    return None
  }
  let mut result = 0
  for ch in raw {
    let digit = if ch is ('0'..<='9') {
      ch.to_int() - '0'.to_int()
    } else if ch is ('a'..<='f') {
      ch.to_int() - 'a'.to_int() + 10
    } else if ch is ('A'..<='F') {
      ch.to_int() - 'A'.to_int() + 10
    } else {
      return None
    }
    result = result * 16 + digit
  }
  Some(
    MoDocColor::new((result >> 16) & 0xFF, (result >> 8) & 0xFF, result & 0xFF),
  )
}

///|
#derive(Eq, Debug)
pub(all) enum MoDocAlign {
  Left
  Center
  Right
  Unknown
}

///|
pub fn MoDocAlign::label(self : MoDocAlign) -> String {
  match self {
    Left => "左对齐"
    Center => "居中"
    Right => "右对齐"
    Unknown => "未知对齐"
  }
}

///|
pub fn MoDocAlign::from_ooxml(value : String?) -> MoDocAlign {
  match value {
    Some("center") => Center
    Some("right") | Some("end") => Right
    Some("left") | Some("start") | Some("both") | Some("justify") => Left
    _ => Unknown
  }
}

///|
pub fn MoDocAlign::to_ooxml(self : MoDocAlign) -> String? {
  match self {
    Left => Some("left")
    Center => Some("center")
    Right => Some("right")
    Unknown => None
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocRunFormat {
  bold : Bool
  italic : Bool
  underline : Bool
  font_size_pt : Double?
  font_family : String?
  color : MoDocColor?
}

///|
pub fn MoDocRunFormat::empty() -> MoDocRunFormat {
  {
    bold: false,
    italic: false,
    underline: false,
    font_size_pt: None,
    font_family: None,
    color: None,
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocRun {
  index : Int32
  address : String
  text : String
  format : MoDocRunFormat
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocParagraph {
  index : Int32
  address : String
  plain_text : String
  runs : Array[MoDocRun]
  alignment : MoDocAlign
  editable : Bool
  unsupported_reason : String?
}

///|
pub fn MoDocParagraph::run_address(self : MoDocParagraph) -> String? {
  match self.runs {
    [run] => Some(run.address)
    _ => None
  }
}

///|
pub fn MoDocParagraph::run_at(
  self : MoDocParagraph,
  index : Int32,
) -> MoDocRun? {
  if index < 0 || index >= self.runs.length() {
    None
  } else {
    Some(self.runs[index])
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocBorder {
  width_pt : Double
  color : MoDocColor
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocCellBorders {
  top : MoDocBorder?
  bottom : MoDocBorder?
  left : MoDocBorder?
  right : MoDocBorder?
}

///|
pub fn MoDocCellBorders::none() -> MoDocCellBorders {
  { top: None, bottom: None, left: None, right: None, }
}

///|
#derive(Eq, Debug)
pub(all) enum MoDocVMerge {
  NotMerged
  MergeStart
  MergeContinue
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocCellRect {
  x_pt : Double
  y_pt : Double
  w_pt : Double
  h_pt : Double
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocTableCell {
  table_index : Int32
  row : Int32
  column : Int32
  address : String
  grid_span : Int32
  vmerge : MoDocVMerge
  merged : Bool
  borders : MoDocCellBorders
  shading : MoDocColor?
  page_index : Int32?
  rect : MoDocCellRect
  paragraph_indexes : Array[Int32]
  editable : Bool
  unsupported_reason : String?
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocTable {
  index : Int32
  address : String
  rows : Int32
  columns : Int32
  cells : Array[MoDocTableCell]
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocTableItem {
  table_index : Int32
  address : String
  rows : Int32
  columns : Int32
  cells : Array[MoDocTableCell]
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocTextItem {
  paragraph_index : Int32?
  run_index : Int32?
  x_pt : Double
  baseline_pt : Double
  size_pt : Double
  width_pt : Double
  text : String
  font_family : String
  bold : Bool
  italic : Bool
  color : MoDocColor
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocLineBreakItem {
  x_pt : Double
  baseline_pt : Double
  width_pt : Double
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocRectItem {
  x_pt : Double
  y_pt : Double
  w_pt : Double
  h_pt : Double
  fill : MoDocColor?
  stroke : MoDocColor?
  stroke_w_pt : Double
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocImageItem {
  x_pt : Double
  y_pt : Double
  w_pt : Double
  h_pt : Double
  mime : String
  data : Bytes
  pixel_width : Int32
  pixel_height : Int32
  relationship_id : String
  part_name : String
  renderable : Bool
  unsupported_reason : String?
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocUnsupportedItem {
  x_pt : Double
  y_pt : Double
  w_pt : Double
  h_pt : Double
  label : String
}

///|
#derive(Eq, Debug)
pub(all) enum MoDocPageItem {
  Text(MoDocTextItem)
  Rect(MoDocRectItem)
  Image(MoDocImageItem)
  Table(MoDocTableItem)
  LineBreak(MoDocLineBreakItem)
  Unsupported(MoDocUnsupportedItem)
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocPage {
  number : Int32
  width_pt : Double
  height_pt : Double
  items : Array[MoDocPageItem]
}

///|
pub struct MoDoc {
  priv paragraphs_data : Array[MoDocParagraph]
  priv tables_data : Array[MoDocTable]
  priv pages_data : Array[MoDocPage]
  priv unsupported_data : Array[String]
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocPdfResult {
  bytes : Bytes
  pages : Int32
  font_substitutions : Array[String]
}

///|
pub fn pdf_available() -> Bool {
  false
}

///|
pub fn pdf_unavailable_reason() -> String? {
  Some("PDF 导出仅 native：wasm-gc 预览不执行 pagelayout/pdf 渲染")
}

///|
pub fn MoDoc::paragraph_count(self : MoDoc) -> Int32 {
  self.paragraphs_data.length()
}

///|
pub fn MoDoc::paragraphs(self : MoDoc) -> Array[MoDocParagraph] {
  self.paragraphs_data.copy()
}

///|
pub fn MoDoc::table_count(self : MoDoc) -> Int32 {
  self.tables_data.length()
}

///|
pub fn MoDoc::tables(self : MoDoc) -> Array[MoDocTable] {
  self.tables_data.copy()
}

///|
pub fn MoDoc::table_at(self : MoDoc, index : Int32) -> MoDocTable? {
  if index < 0 || index >= self.tables_data.length() {
    None
  } else {
    Some(self.tables_data[index])
  }
}

///|
pub fn MoDoc::cell_at(
  self : MoDoc,
  table_index : Int32,
  row : Int32,
  column : Int32,
) -> MoDocTableCell? {
  match self.table_at(table_index) {
    Some(table) => {
      for cell in table.cells {
        if cell.row == row && cell.column == column {
          return Some(cell)
        }
      }
      None
    }
    None => None
  }
}

///|
pub fn MoDoc::cell_for_paragraph(
  self : MoDoc,
  paragraph_index : Int32,
) -> MoDocTableCell? {
  for table in self.tables_data {
    for cell in table.cells {
      for index in cell.paragraph_indexes {
        if index == paragraph_index {
          return Some(cell)
        }
      }
    }
  }
  None
}

///|
pub fn MoDoc::paragraph_at(self : MoDoc, index : Int32) -> MoDocParagraph? {
  if index < 0 || index >= self.paragraphs_data.length() {
    None
  } else {
    Some(self.paragraphs_data[index])
  }
}

///|
pub fn MoDoc::page_count(self : MoDoc) -> Int32 {
  self.pages_data.length()
}

///|
pub fn MoDoc::pages(self : MoDoc) -> Array[MoDocPage] {
  self.pages_data.copy()
}

///|
pub fn MoDoc::page_at(self : MoDoc, index : Int32) -> MoDocPage? {
  if index < 0 || index >= self.pages_data.length() {
    None
  } else {
    Some(self.pages_data[index])
  }
}

///|
pub fn MoDoc::unsupported(self : MoDoc) -> Array[String] {
  self.unsupported_data.copy()
}

///|
pub fn MoDoc::has_unsupported_editing(self : MoDoc) -> Bool {
  self.unsupported_data.length() > 0
}

///|
pub fn MoDoc::editable(self : MoDoc) -> Bool {
  let mut index = 0
  while index < self.paragraphs_data.length() {
    if self.paragraphs_data[index].editable {
      return true
    }
    index = index + 1
  }
  false
}

///|
pub fn MoDoc::first_editable_paragraph(self : MoDoc) -> Int32? {
  let mut index = 0
  while index < self.paragraphs_data.length() {
    if self.paragraphs_data[index].editable {
      return Some(index)
    }
    index = index + 1
  }
  None
}

///|
pub fn MoDoc::page_for_paragraph(
  self : MoDoc,
  paragraph_index : Int32,
) -> Int32? {
  let mut page_index = 0
  while page_index < self.pages_data.length() {
    for item in self.pages_data[page_index].items {
      match item {
        Text(text) =>
          if text.paragraph_index == Some(paragraph_index) {
            return Some(page_index)
          }
        _ => ()
      }
    }
    page_index = page_index + 1
  }
  None
}

///|
pub fn MoDoc::save(self : MoDoc) -> FixedArray[Byte] raise MoDocxError {
  let _ = self
  raise SaveFailed(wasm_gc_native_only("DOCX save"))
}

///|
pub fn MoDoc::export_pdf(self : MoDoc) -> MoDocPdfResult raise MoDocxError {
  let _ = self
  raise NativeOnly("PDF 导出仅 native")
}
