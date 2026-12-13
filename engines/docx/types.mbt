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
#derive(Eq, Debug)
pub(all) struct MoDocRun {
  /// Zero-based run index within the paragraph.
  index : Int32
  /// Mutation-safe source address, for example `p[3]/r[1]`.
  address : String
  text : String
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
  editable : Bool
  /// Why this paragraph is not editable in M0, when applicable.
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
#derive(Eq, Debug)
pub(all) struct MoDocTextItem {
  paragraph_index : Int32?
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
  Unsupported(MoDocUnsupportedItem)
}

///|
#derive(Eq, Debug)
pub(all) struct MoDocPage {
  width_pt : Double
  height_pt : Double
  items : Array[MoDocPageItem]
}

///|
pub struct MoDoc {
  priv source_bytes : FixedArray[Byte]
  priv annotated : @docx.DocxAnnotatedResult
  priv story : @docx.DocxStoryPartSource
  priv paragraphs_data : Array[MoDocParagraph]
  priv pages_data : Array[MoDocPage]
  priv unsupported_data : Array[String]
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
  if self.source_bytes.length() == 0 {
    raise SaveFailed("document bytes are empty")
  }
  self.source_bytes.copy()
}
