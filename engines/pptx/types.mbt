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
