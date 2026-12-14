///|
/// MoOffice-owned presentation DTOs. No `@pptx` type crosses this boundary.

///|
pub(all) suberror MoOfficeError {
  LoadFailed(String)
  SaveFailed(String)
  EditFailed(String)
  BuildFailed(String)
}

///|
pub impl Show for MoOfficeError with fn output(self, logger) {
  match self {
    LoadFailed(message) => logger.write_string("load failed: " + message)
    SaveFailed(message) => logger.write_string("save failed: " + message)
    EditFailed(message) => logger.write_string("edit failed: " + message)
    BuildFailed(message) => logger.write_string("build failed: " + message)
  }
}

///|
pub extend MoOfficeError with Show::{to_string}

///|
#derive(Eq, Debug)
pub(all) struct MoColor {
  r : Double
  g : Double
  b : Double
  a : Double
}

///|
pub fn MoColor::new(
  r : Double,
  g : Double,
  b : Double,
  a~ : Double = 1.0,
) -> MoColor {
  { r, g, b, a, }
}

///|
pub fn MoColor::black() -> MoColor {
  { r: 0.0, g: 0.0, b: 0.0, a: 1.0, }
}

///|
pub fn MoColor::white() -> MoColor {
  { r: 1.0, g: 1.0, b: 1.0, a: 1.0, }
}

///|
#derive(Eq, Debug)
pub(all) enum MoFill {
  NoFill
  Solid(MoColor)
  Unsupported(String)
}

///|
#derive(Eq, Debug)
pub(all) struct MoLine {
  color : MoColor
  width_emu : Int64
}

///|
#derive(Eq, Debug)
pub(all) enum MoAlign {
  Left
  Center
  Right
  Justify
}

///|
#derive(Eq, Debug)
pub(all) struct MoRun {
  text : String
  font_size_pt : Double
  color : MoColor?
  bold : Bool
  italic : Bool
  underline : Bool
  font_family : String?
}

///|
/// Patch used by the editor toolbar. `None` means "leave unchanged".
#derive(Eq, Debug)
pub(all) struct MoRunFormat {
  bold : Bool?
  italic : Bool?
  underline : Bool?
  font_size_pt : Double?
  color : MoColor?
  align : MoAlign?
}

///|
pub fn MoRunFormat::empty() -> MoRunFormat {
  {
    bold: None,
    italic: None,
    underline: None,
    font_size_pt: None,
    color: None,
    align: None,
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoParagraph {
  runs : Array[MoRun]
  align : MoAlign
}

///|
pub fn MoParagraph::plain_text(self : MoParagraph) -> String {
  let mut text = ""
  for run in self.runs {
    text = text + run.text
  }
  text
}

///|
#derive(Eq, Debug)
pub(all) struct MoFrame {
  x_emu : Int64
  y_emu : Int64
  cx_emu : Int64
  cy_emu : Int64
  rotation_deg : Double
  flip_h : Bool
  flip_v : Bool
}

///|
pub fn MoFrame::empty() -> MoFrame {
  {
    x_emu: 0L,
    y_emu: 0L,
    cx_emu: 0L,
    cy_emu: 0L,
    rotation_deg: 0.0,
    flip_h: false,
    flip_v: false,
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoShapeKind {
  Text
  Rect
  RoundRect
  Ellipse
  Line
  Image
  Chart
  Table
  Unsupported(String)
}

///|
#derive(Eq, Debug)
pub(all) enum MoInsertKind {
  InsertTextBox
  InsertRectangle
  InsertEllipse
  InsertLine
}

///|
#derive(Eq, Debug)
pub(all) enum MoChartKind {
  Bar
  Line
  Pie
  Unsupported(String)
}

///|
#derive(Eq, Debug)
pub(all) struct MoChartSeries {
  label : String
  values : Array[Double]
}

///|
/// MoOffice-owned chart DTO. `frame` mirrors the owning shape's frame and is
/// kept explicitly so thumbnails and inspectors can render without touching
/// the PPTX package or upstream chart types.
#derive(Eq, Debug)
pub(all) struct MoChart {
  kind : MoChartKind
  title : String?
  categories : Array[String]
  series : Array[MoChartSeries]
  frame : MoFrame
  horizontal_bars : Bool
  diagnostic : String?
  part_name : String
}

///|
pub fn MoChart::unsupported(
  kind_label : String,
  frame : MoFrame,
  diagnostic : String,
) -> MoChart {
  {
    kind: Unsupported(kind_label),
    title: None,
    categories: [],
    series: [],
    frame,
    horizontal_bars: false,
    diagnostic: Some(diagnostic),
    part_name: "",
  }
}

///|
/// One real PowerPoint table cell. `row` / `col` are zero-based grid positions
/// of the cell's origin. Covered cells keep `h_merge` / `v_merge` and never
/// repeat the origin text in rendering.
#derive(Eq, Debug)
pub(all) struct MoTableCell {
  row : Int32
  col : Int32
  text : String
  paragraphs : Array[MoParagraph]
  grid_span : Int32
  row_span : Int32
  h_merge : Bool
  v_merge : Bool
  covered : Bool
  fill : MoFill
  border_left : MoLine?
  border_right : MoLine?
  border_top : MoLine?
  border_bottom : MoLine?
  diagnostic : String?
}

///|
/// MoOffice-owned table DTO. Widths / heights are EMU, matching the owning
/// shape frame. The renderer normalises them when the grid sum differs from
/// the frame extent, while saving writes the original values back unchanged.
#derive(Eq, Debug)
pub(all) struct MoTable {
  rows : Int32
  cols : Int32
  row_heights_emu : Array[Int64]
  col_widths_emu : Array[Int64]
  cells : Array[MoTableCell]
  frame : MoFrame
  first_row : Bool
  first_col : Bool
  last_row : Bool
  last_col : Bool
  band_row : Bool
  band_col : Bool
  fill : MoFill
  style_id : String?
  diagnostic : String?
}

///|
pub fn MoTable::cell_at(
  self : MoTable,
  row : Int32,
  col : Int32,
) -> MoTableCell? {
  for cell in self.cells {
    if cell.row == row && cell.col == col {
      return Some(cell)
    }
  }
  None
}

///|
pub fn MoTable::has_merges(self : MoTable) -> Bool {
  for cell in self.cells {
    if cell.grid_span > 1 || cell.row_span > 1 || cell.h_merge || cell.v_merge {
      return true
    }
  }
  false
}

///|
pub fn MoTable::covered_count(self : MoTable) -> Int32 {
  let mut count = 0
  for cell in self.cells {
    if cell.covered {
      count = count + 1
    }
  }
  count
}

///|
/// MoOffice-owned animation effect. Only the M4 entrance subset is editable;
/// any other upstream effect becomes `Unsupported` and keeps the original
/// `<p:timing>` XML untouched.
#derive(Eq, Debug)
pub(all) enum MoAnimEffect {
  Fade
  FlyIn(MoTransitionDirection)
  Wipe(MoTransitionDirection)
  Appear
  Unsupported(String)
}

///|
#derive(Eq, Debug)
pub(all) enum MoAnimStart {
  OnClick
  WithPrevious
  AfterPrevious
}

///|
#derive(Eq, Debug)
pub(all) struct MoAnimation {
  step : Int32
  target_shape_id : Int32
  effect : MoAnimEffect
  start : MoAnimStart
  duration_ms : Int32
  delay_ms : Int32
  paragraph : Int32?
  diagnostic : String?
}

///|
/// Plain-text speaker notes. Each entry is one paragraph.
#derive(Eq, Debug)
pub(all) struct MoNotes {
  paragraphs : Array[String]
  diagnostic : String?
}

///|
pub fn MoNotes::empty() -> MoNotes {
  { paragraphs: [], diagnostic: None, }
}

///|
pub fn MoNotes::plain_text(self : MoNotes) -> String {
  let mut text = ""
  for index, paragraph in self.paragraphs {
    if index > 0 {
      text = text + "\n"
    }
    text = text + paragraph
  }
  text
}

///|
#derive(Eq, Debug)
pub(all) enum MoTransitionKind {
  NoTransition
  Fade
  Push
  Wipe
  Unsupported(String)
}

///|
#derive(Eq, Debug)
pub(all) enum MoTransitionDirection {
  Left
  Right
  Up
  Down
}

///|
#derive(Eq, Debug)
pub(all) enum MoTransitionSpeed {
  Slow
  Medium
  Fast
}

///|
#derive(Eq, Debug)
pub(all) struct MoTransition {
  kind : MoTransitionKind
  direction : MoTransitionDirection?
  speed : MoTransitionSpeed
  advance_after_ms : Int32?
  advance_on_click : Bool
}

///|
/// MoOffice-owned raster image payload. `bytes` is copied out of the PPTX
/// media part while loading, so viewers never re-parse the presentation to
/// draw a picture. Crop values are percentages of the source image, matching
/// OOXML `a:srcRect`.
#derive(Eq, Debug)
pub(all) struct MoImage {
  bytes : Bytes
  mime : String
  part_name : String
  width_px : Int32
  height_px : Int32
  crop_left : Double
  crop_top : Double
  crop_right : Double
  crop_bottom : Double
  diagnostic : String?
}

///|
pub fn MoImage::unsupported(
  bytes : Bytes,
  mime : String,
  part_name : String,
  diagnostic : String,
) -> MoImage {
  {
    bytes,
    mime,
    part_name,
    width_px: 0,
    height_px: 0,
    crop_left: 0.0,
    crop_top: 0.0,
    crop_right: 0.0,
    crop_bottom: 0.0,
    diagnostic: Some(diagnostic),
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoShape {
  id : Int32
  name : String
  frame : MoFrame
  kind : MoShapeKind
  fill : MoFill
  line : MoLine?
  paragraphs : Array[MoParagraph]
  image : MoImage?
  chart : MoChart?
  table : MoTable?
  z : Int32
}

///|
pub fn MoShape::plain_text(self : MoShape) -> String {
  let mut text = ""
  for index, paragraph in self.paragraphs {
    if index > 0 {
      text = text + "\n"
    }
    text = text + paragraph.plain_text()
  }
  text
}

///|
#derive(Eq, Debug)
pub(all) struct MoSlide {
  title : String?
  background : MoFill
  shapes : Array[MoShape]
  transition : MoTransition?
  notes : MoNotes
  animations : Array[MoAnimation]
  animation_diagnostic : String?
}

///|
pub(all) struct PptxDocument {
  priv prs : @presentation.Presentation
  priv slide_width_emu : Int64
  priv slide_height_emu : Int64
  priv slides_data : Array[MoSlide]
}

///|
pub fn PptxDocument::slide_count(self : PptxDocument) -> Int32 {
  self.slides_data.length()
}

///|
pub fn PptxDocument::slide_width_emu(self : PptxDocument) -> Int64 {
  self.slide_width_emu
}

///|
pub fn PptxDocument::slide_height_emu(self : PptxDocument) -> Int64 {
  self.slide_height_emu
}

///|
pub fn PptxDocument::slides(self : PptxDocument) -> Array[MoSlide] {
  self.slides_data.copy()
}

///|
pub fn PptxDocument::slide_at(
  self : PptxDocument,
  index : Int32,
) -> MoSlide raise MoOfficeError {
  if index < 0 || index >= self.slides_data.length() {
    raise LoadFailed("slide index \{index} is out of range")
  }
  self.slides_data[index]
}
