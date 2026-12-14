///|
/// MoOffice-owned DOCX DTOs. No upstream `docx2html` or `pagelayout` type
/// crosses this package boundary.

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
  /// Zero-based run index within the paragraph.
  index : Int32
  /// Mutation-safe source address, for example `p[3]/r[1]`.
  address : String
  text : String
  format : MoDocRunFormat
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocParagraph {
  /// Zero-based direct-body paragraph index.
  index : Int32
  /// Mutation-safe source address, for example `p[3]`.
  address : String
  plain_text : String
  runs : Array[MoDocRun]
  alignment : MoDocAlign
  editable : Bool
  /// Why this paragraph is not editable in M1, when applicable.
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
/// Search scope is explicit so the editor can narrow the same command path to
/// one selected paragraph/cell without inventing a second engine API.
#derive(Eq, Debug)
pub(all) enum MoWriteFindScope {
  Document
  Selection
}

///|
#derive(Eq, Debug)
pub(all) struct MoWriteFindOptions {
  query : String
  replacement : String
  match_case : Bool
  whole_word : Bool
  scope : MoWriteFindScope
  scope_paragraph : Int32?
  include_tables : Bool
}

///|
pub fn MoWriteFindOptions::new(
  query : String,
  replacement~ : String = "",
  match_case~ : Bool = false,
  whole_word~ : Bool = false,
  scope~ : MoWriteFindScope = Document,
  scope_paragraph~ : Int32? = None,
  include_tables~ : Bool = true,
) -> MoWriteFindOptions {
  {
    query,
    replacement,
    match_case,
    whole_word,
    scope,
    scope_paragraph,
    include_tables,
  }
}

///|
/// A match keeps both a stable DTO address and Unicode-scalar offsets. The
/// offsets are character indexes, never UTF-8 byte indexes.
#derive(Eq, Debug)
pub(all) struct MoWriteFindHit {
  index : Int32
  paragraph_index : Int32
  paragraph_address : String
  run_start : Int32
  run_end : Int32
  start_char : Int32
  length_chars : Int32
  text : String
  page_index : Int32?
  table_index : Int32?
  table_address : String?
  cell_address : String?
  row : Int32?
  column : Int32?
  replaceable : Bool
  special : Bool
  diagnostic : String?
}

///|
#derive(Eq, Debug)
pub(all) struct MoWriteFindSummary {
  hits : Array[MoWriteFindHit]
  hit_count : Int32
  current_index : Int32
  replacement_count : Int32
  unmatched_reason : String?
}

///|
/// `characters` and `unicode_scalars` are the same Unicode scalar count in this
/// milestone. `words` counts each CJK Han character as one unit and each
/// contiguous ASCII letter/digit/underscore run as one word.
#derive(Eq, Debug)
pub(all) struct MoWriteTextStats {
  characters : Int32
  cjk_characters : Int32
  unicode_scalars : Int32
  words : Int32
  paragraphs : Int32
  tables : Int32
  pages : Int32
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocBorder {
  width_pt : Double
  color : MoDocColor
}

///|
pub fn MoDocBorder::new(width_pt : Double, color : MoDocColor) -> MoDocBorder {
  { width_pt: width_pt.clamp(min=0.25, max=12.0), color, }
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
pub fn MoDocCellBorders::is_empty(self : MoDocCellBorders) -> Bool {
  self.top is None &&
  self.bottom is None &&
  self.left is None &&
  self.right is None
}

///|
#derive(Eq, Debug)
pub(all) enum MoDocBorderChoice {
  Keep
  Clear
  Set(MoDocBorder)
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocCellBorderUpdate {
  top : MoDocBorderChoice
  bottom : MoDocBorderChoice
  left : MoDocBorderChoice
  right : MoDocBorderChoice
}

///|
pub fn MoDocCellBorderUpdate::keep() -> MoDocCellBorderUpdate {
  { top: Keep, bottom: Keep, left: Keep, right: Keep, }
}

///|
pub fn MoDocCellBorderUpdate::all(
  choice : MoDocBorderChoice,
) -> MoDocCellBorderUpdate {
  { top: choice, bottom: choice, left: choice, right: choice, }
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
pub(all) enum MoDocVerticalAlign {
  Top
  Center
  Bottom
  Unknown
}

///|
pub fn MoDocVerticalAlign::label(self : MoDocVerticalAlign) -> String {
  match self {
    Top => "顶部"
    Center => "居中"
    Bottom => "底部"
    Unknown => "默认"
  }
}

///|
pub fn MoDocVerticalAlign::from_ooxml(value : String?) -> MoDocVerticalAlign {
  match value {
    Some("top") => Top
    Some("center") => Center
    Some("bottom") => Bottom
    _ => Unknown
  }
}

///|
pub fn MoDocVerticalAlign::to_ooxml(self : MoDocVerticalAlign) -> String? {
  match self {
    Top => Some("top")
    Center => Some("center")
    Bottom => Some("bottom")
    Unknown => None
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoDocHeightRule {
  Auto
  AtLeast
  Exact
}

///|
pub fn MoDocHeightRule::label(self : MoDocHeightRule) -> String {
  match self {
    Auto => "自动"
    AtLeast => "至少"
    Exact => "固定"
  }
}

///|
pub fn MoDocHeightRule::from_ooxml(value : String?) -> MoDocHeightRule {
  match value {
    Some("atLeast") => AtLeast
    Some("exact") => Exact
    _ => Auto
  }
}

///|
pub fn MoDocHeightRule::to_ooxml(self : MoDocHeightRule) -> String {
  match self {
    Auto => "auto"
    AtLeast => "atLeast"
    Exact => "exact"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoDocMergeContentPolicy {
  KeepOrigin
  AppendText
}

///|
pub fn MoDocMergeContentPolicy::label(self : MoDocMergeContentPolicy) -> String {
  match self {
    KeepOrigin => "仅保留左上单元格文本"
    AppendText => "保留左上，并把其他非空文本追加为段落"
  }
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
  /// Zero-based row and grid column.
  row : Int32
  column : Int32
  address : String
  grid_span : Int32
  row_span : Int32
  vmerge : MoDocVMerge
  /// True for a vMerge continuation cell covered by a merge origin.
  covered : Bool
  /// The origin of a vertical merge; equal to row/column for non-covered cells.
  origin_row : Int32
  origin_col : Int32
  /// True when this cell's origin spans more than one grid column or row.
  merged : Bool
  borders : MoDocCellBorders
  shading : MoDocColor?
  horizontal_alignment : MoDocAlign
  vertical_alignment : MoDocVerticalAlign
  /// One-based page number for the cell's first laid-out text, when mapped.
  page_index : Int32?
  /// Page-local rectangle derived from `pagelayout` table geometry.
  rect : MoDocCellRect
  paragraph_indexes : Array[Int32]
  editable : Bool
  unsupported_reason : String?
}

///|
pub fn MoDocTableCell::span_area(self : MoDocTableCell) -> Int32 {
  self.grid_span.max(1) * self.row_span.max(1)
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocTableRow {
  index : Int32
  address : String
  height_pt : Double?
  height_rule : MoDocHeightRule
  is_header : Bool
  cells : Array[MoDocTableCell]
  editable : Bool
  diagnostics : Array[String]
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocTable {
  index : Int32
  /// Stable DTO id; currently equal to `address` (`tbl[n]`).
  id : String
  address : String
  rows : Int32
  columns : Int32
  grid_widths_pt : Array[Double]
  row_items : Array[MoDocTableRow]
  cells : Array[MoDocTableCell]
  has_merged_cells : Bool
  merged_cell_count : Int32
  nested_table_count : Int32
  editable : Bool
  diagnostics : Array[String]
}

///|
pub fn MoDocTable::row_at(self : MoDocTable, index : Int32) -> MoDocTableRow? {
  if index < 0 || index >= self.row_items.length() {
    None
  } else {
    Some(self.row_items[index])
  }
}

///|
/// Resolve a covered vMerge continuation cell to its origin.
pub fn MoDocTable::origin_cell_at(
  self : MoDocTable,
  row : Int32,
  column : Int32,
) -> MoDocTableCell? {
  let mut exact : MoDocTableCell? = None
  for cell in self.cells {
    if cell.row == row && cell.column == column {
      exact = Some(cell)
      break
    }
  }
  match exact {
    Some(cell) if cell.covered => {
      let mut found : MoDocTableCell? = None
      for candidate in self.cells {
        if candidate.row == cell.origin_row &&
          candidate.column == cell.origin_col &&
          !candidate.covered {
          found = Some(candidate)
          break
        }
      }
      found
    }
    value => value
  }
}

///|
pub fn MoDocTable::row_height_pt(self : MoDocTable, index : Int32) -> Double? {
  match self.row_at(index) {
    Some(row) => row.height_pt
    None => None
  }
}

///|
pub fn MoDocTable::grid_width_pt(self : MoDocTable, column : Int32) -> Double? {
  self.grid_widths_pt.get(column.to_int())
}

///|
pub fn MoDocTable::total_width_pt(self : MoDocTable) -> Double {
  let mut total = 0.0
  for width in self.grid_widths_pt {
    total = total + width
  }
  total
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocTableItem {
  table_index : Int32
  address : String
  rows : Int32
  columns : Int32
  /// Cells that appear on this page, with page-local rectangles.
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
  /// Encoded media bytes exactly as stored in the DOCX package.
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
  /// One-based page number in the paginated document.
  number : Int32
  width_pt : Double
  height_pt : Double
  items : Array[MoDocPageItem]
}

///|
/// A header or footer story. `paragraphs` contains only plain text, while
/// `present` distinguishes an absent story from a present but empty one.
#derive(Eq, Debug)
pub(all) enum MoHeaderFooterKind {
  Header
  Footer
}

///|
pub fn MoHeaderFooterKind::label(self : MoHeaderFooterKind) -> String {
  match self {
    Header => "页眉"
    Footer => "页脚"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoHeaderFooterVariant {
  Default
  First
  Even
}

///|
pub fn MoHeaderFooterVariant::label(self : MoHeaderFooterVariant) -> String {
  match self {
    Default => "默认"
    First => "首页"
    Even => "偶数页"
  }
}

///|
pub fn MoHeaderFooterVariant::ooxml(self : MoHeaderFooterVariant) -> String {
  match self {
    Default => "default"
    First => "first"
    Even => "even"
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoHeaderFooter {
  kind : MoHeaderFooterKind
  variant : MoHeaderFooterVariant
  /// One entry per story paragraph; paragraph count is preserved.
  paragraphs : Array[String]
  /// Whether the section actually references this story part.
  present : Bool
  diagnostic : String?
}

///|
pub fn MoHeaderFooter::plain_text(self : MoHeaderFooter) -> String {
  let builder = StringBuilder()
  for index, paragraph in self.paragraphs {
    if index > 0 {
      builder.write_string("\n")
    }
    builder.write_string(paragraph)
  }
  builder.to_string()
}

///|
pub fn MoHeaderFooter::empty(
  kind : MoHeaderFooterKind,
  variant : MoHeaderFooterVariant,
) -> MoHeaderFooter {
  { kind, variant, paragraphs: [], present: false, diagnostic: None, }
}

///|
#derive(Eq, Debug)
pub(all) enum MoPaper {
  A4
  Letter
  Custom
}

///|
pub fn MoPaper::label(self : MoPaper) -> String {
  match self {
    A4 => "A4"
    Letter => "Letter"
    Custom => "自定义"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoOrientation {
  Portrait
  Landscape
}

///|
pub fn MoOrientation::label(self : MoOrientation) -> String {
  match self {
    Portrait => "纵向"
    Landscape => "横向"
  }
}

///|
/// Canonical page size in points for a named paper. Custom returns None.
pub fn MoPaper::size_pt(
  self : MoPaper,
  orientation : MoOrientation,
) -> (Double, Double)? {
  let (width, height) = match self {
    A4 => (595.3, 841.9)
    Letter => (612.0, 792.0)
    Custom => return None
  }
  match orientation {
    Portrait => Some((width, height))
    Landscape => Some((height, width))
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoPageSetup {
  paper : MoPaper
  orientation : MoOrientation
  page_width_pt : Double
  page_height_pt : Double
  margin_top_pt : Double
  margin_right_pt : Double
  margin_bottom_pt : Double
  margin_left_pt : Double
  header_pt : Double
  footer_pt : Double
  /// M3 exposes editing only when the document has one section.
  multi_section : Bool
  section_count : Int32
  editable : Bool
  diagnostic : String?
}

///|
pub fn MoPageSetup::size_label(self : MoPageSetup) -> String {
  self.paper.label() + " · " + self.orientation.label()
}

///|
pub fn MoPageSetup::default() -> MoPageSetup {
  {
    paper: Letter,
    orientation: Portrait,
    page_width_pt: 612.0,
    page_height_pt: 792.0,
    margin_top_pt: 72.0,
    margin_right_pt: 72.0,
    margin_bottom_pt: 72.0,
    margin_left_pt: 72.0,
    header_pt: 36.0,
    footer_pt: 36.0,
    multi_section: false,
    section_count: 1,
    editable: false,
    diagnostic: Some("没有可写回的正文 w:sectPr"),
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoPageBreakKind {
  Explicit
}

///|
#derive(Eq, Debug)
pub(all) struct MoPageBreak {
  /// Zero-based paragraph index in the MoDoc paragraph list.
  paragraph_index : Int32
  anchor_address : String
  /// Zero-based ordinal among explicit page breaks in that paragraph.
  ordinal : Int32
  kind : MoPageBreakKind
}

///|
pub struct MoDoc {
  priv source_bytes : FixedArray[Byte]
  priv annotated : @docx.DocxAnnotatedResult
  priv story : @docx.DocxStoryPartSource
  priv paragraphs_data : Array[MoDocParagraph]
  priv tables_data : Array[MoDocTable]
  priv pages_data : Array[MoDocPage]
  priv unsupported_data : Array[String]
  priv header_footer_data : Array[MoHeaderFooter]
  priv page_setup_data : MoPageSetup
  priv page_breaks_data : Array[MoPageBreak]
  priv furniture_degraded : Bool
  priv text_stats_data : MoWriteTextStats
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
  true
}

///|
pub fn pdf_unavailable_reason() -> String? {
  None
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
pub fn MoDoc::table_by_id(self : MoDoc, id : String) -> MoDocTable? {
  for table in self.tables_data {
    if table.id == id {
      return Some(table)
    }
  }
  None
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
pub fn MoDoc::header_footers(self : MoDoc) -> Array[MoHeaderFooter] {
  self.header_footer_data.copy()
}

///|
pub fn MoDoc::header_footer(
  self : MoDoc,
  kind : MoHeaderFooterKind,
  variant : MoHeaderFooterVariant,
) -> MoHeaderFooter? {
  for story in self.header_footer_data {
    if story.kind == kind && story.variant == variant {
      return Some(story)
    }
  }
  None
}

///|
pub fn MoDoc::page_setup(self : MoDoc) -> MoPageSetup {
  self.page_setup_data
}

///|
pub fn MoDoc::page_breaks(self : MoDoc) -> Array[MoPageBreak] {
  self.page_breaks_data.copy()
}

///|
pub fn MoDoc::page_break_count(self : MoDoc) -> Int32 {
  self.page_breaks_data.length()
}

///|
pub fn MoDoc::page_break_at(self : MoDoc, index : Int32) -> MoPageBreak? {
  if index < 0 || index >= self.page_breaks_data.length() {
    None
  } else {
    Some(self.page_breaks_data[index])
  }
}

///|
pub fn MoDoc::furniture_degraded(self : MoDoc) -> Bool {
  self.furniture_degraded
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
pub fn MoDoc::text_stats(self : MoDoc) -> MoWriteTextStats {
  self.text_stats_data
}

///|
pub fn MoDoc::save(self : MoDoc) -> FixedArray[Byte] raise MoDocxError {
  if self.source_bytes.length() == 0 {
    raise SaveFailed("document bytes are empty")
  }
  self.source_bytes.copy()
}

///|
/// Render the current in-memory DOCX bytes (including unsaved edits) through
/// `pagelayout.docx.render_docx` and `pagelayout.pdf.render_pdf`. The bytes
/// returned here are the complete PDF; callers only write them after this
/// command succeeds.
pub fn MoDoc::export_pdf(self : MoDoc) -> MoDocPdfResult raise MoDocxError {
  if self.source_bytes.length() == 0 {
    raise PdfFailed("document bytes are empty")
  }
  let model = @pagelayout_docx.render_docx(
    Bytes::from_array(self.source_bytes[:]),
  ) catch {
    error => raise PdfFailed("layout: " + @debug.to_string(error))
  }
  let pages = model.pages.length()
  if pages == 0 {
    raise PdfFailed("pagelayout returned no pages")
  }
  let pdf = @pagelayout_pdf.render_pdf(
    model,
    options=@pagelayout_pdf.RenderOptions::new(),
  ) catch {
    error => raise PdfFailed(@debug.to_string(error))
  }
  { bytes: pdf, pages, font_substitutions: [], }
}
