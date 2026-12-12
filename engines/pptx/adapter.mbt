///|
fn run_font_size(properties : @slide.RunProperties) -> Double {
  match properties.font_size {
    Some(size) => size.value()
    None => 18.0
  }
}

///|
fn run_color(properties : @slide.RunProperties) -> MoColor? {
  match properties.fill {
    Some(@oxml.SolidFill(color)) => Some(map_color(color))
    _ => None
  }
}

///|
fn run_font_family(properties : @slide.RunProperties) -> String? {
  let east_asian = match properties.east_asian {
    Some(name) if name != "" => Some(name)
    _ => None
  }
  match east_asian {
    Some(name) => Some(name)
    None =>
      match properties.latin {
        Some(name) if name != "" => Some(name)
        _ => None
      }
  }
}

///|
fn map_run(run : @slide.Run) -> MoRun {
  {
    text: run.text,
    font_size_pt: run_font_size(run.properties),
    color: run_color(run.properties),
    bold: run.properties.bold.unwrap_or(false),
    italic: run.properties.italic.unwrap_or(false),
    font_family: run_font_family(run.properties),
  }
}

///|
fn map_alignment(alignment : @slide.TextAlignment?) -> MoAlign {
  match alignment {
    Some(@slide.AlignCenter) => Center
    Some(@slide.AlignRight) => Right
    Some(@slide.AlignJustify) => Justify
    Some(@slide.AlignJustifyLow) => Justify
    Some(@slide.AlignDistributed) => Justify
    Some(@slide.AlignThaiDistributed) => Justify
    Some(@slide.AlignLeft) => Left
    None => Left
  }
}

///|
fn map_paragraph(paragraph : @slide.Paragraph) -> MoParagraph {
  let runs : Array[MoRun] = []
  for content in paragraph.content {
    match content {
      @slide.RunContent(run) => runs.push(map_run(run))
      @slide.FieldContent(field) =>
        runs.push({
          text: field.text,
          font_size_pt: run_font_size(field.properties),
          color: run_color(field.properties),
          bold: field.properties.bold.unwrap_or(false),
          italic: field.properties.italic.unwrap_or(false),
          font_family: run_font_family(field.properties),
        })
      @slide.Break(_) => ()
      @slide.MathContent(_) => ()
    }
  }
  { runs, align: map_alignment(paragraph.properties.alignment), }
}

///|
fn map_paragraphs(body : @slide.TextBody?) -> Array[MoParagraph] {
  match body {
    None => []
    Some(text_body) => {
      let paragraphs : Array[MoParagraph] = []
      for paragraph in text_body.paragraphs {
        paragraphs.push(map_paragraph(paragraph))
      }
      paragraphs
    }
  }
}

///|
fn preset_shape_kind(geometry : @slide.Geometry?) -> MoShapeKind {
  match geometry {
    Some(@slide.Geometry::Preset(@slide.Rect, _)) => Rect
    Some(@slide.Geometry::Preset(@slide.RoundRect, _)) => RoundRect
    Some(@slide.Geometry::Preset(@slide.Ellipse, _)) => Ellipse
    Some(@slide.Geometry::Preset(@slide.Line, _)) => Line
    Some(@slide.Geometry::Preset(@slide.LineInv, _)) => Line
    Some(@slide.Geometry::Preset(other, _)) =>
      Unsupported("preset:" + other.to_repr().to_string())
    Some(@slide.Geometry::Custom(_)) => Unsupported("custom-geometry")
    None => Unsupported("missing-geometry")
  }
}

///|
fn auto_shape_kind(shape : @slide.AutoShape) -> MoShapeKind {
  if shape.is_text_box() {
    Text
  } else {
    preset_shape_kind(shape.geometry)
  }
}

///|
fn shape_plain_text(shape : @slide.Shape) -> String? {
  match shape {
    @slide.AutoShape(shape) =>
      match shape.text_body {
        Some(body) => {
          let text = body.plain_text()
          if text == "" {
            None
          } else {
            Some(text)
          }
        }
        None => None
      }
    _ => None
  }
}

///|
fn map_shape(shape : @slide.Shape, z : Int32) -> MoShape {
  match shape {
    @slide.AutoShape(shape) =>
      {
        id: shape.id,
        name: shape.name,
        frame: frame_from_transform(shape.transform),
        kind: auto_shape_kind(shape),
        fill: map_fill(shape.fill),
        line: map_stroke(shape.stroke),
        paragraphs: map_paragraphs(shape.text_body),
        z,
      }
    @slide.Picture(shape) =>
      {
        id: shape.id,
        name: shape.name,
        frame: frame_from_transform(shape.transform),
        kind: Image,
        fill: NoFill,
        line: map_stroke(shape.stroke),
        paragraphs: [],
        z,
      }
    @slide.Connector(shape) =>
      {
        id: shape.id,
        name: shape.name,
        frame: frame_from_transform(shape.transform),
        kind: Line,
        fill: NoFill,
        line: map_stroke(shape.stroke),
        paragraphs: [],
        z,
      }
    @slide.Group(shape) =>
      {
        id: shape.id,
        name: shape.name,
        frame: frame_from_transform(shape.transform),
        kind: Unsupported(
          "group:" + shape.children.length().to_string() + "-children",
        ),
        fill: NoFill,
        line: None,
        paragraphs: [],
        z,
      }
    @slide.GraphicFrame(shape) => {
      let content = match shape.content {
        @slide.TableContent(_) => "table"
        @slide.ChartContent(_) => "chart"
        @slide.ChartExContent(_) => "chartex"
        @slide.OtherGraphic(uri, _) => "graphic:" + uri
      }
      {
        id: shape.id,
        name: shape.name,
        frame: frame_from_transform(shape.transform),
        kind: Unsupported(content),
        fill: NoFill,
        line: None,
        paragraphs: [],
        z,
      }
    }
    @slide.Unknown(_) =>
      {
        id: 0,
        name: "unknown",
        frame: MoFrame::empty(),
        kind: Unsupported("unknown-shape"),
        fill: NoFill,
        line: None,
        paragraphs: [],
        z,
      }
  }
}

///|
fn map_background(background : @slide.Background?) -> MoFill {
  match background {
    None => Solid(MoColor::white())
    Some(@slide.Background::Properties(properties)) => map_fill(properties.fill)
    Some(@slide.Background::StyleReference(_, color)) => Solid(map_color(color))
  }
}

///|
fn infer_slide_title(slide : @slide.Slide) -> String? {
  let primary = match slide.title() {
    Some(shape) => shape_plain_text(shape)
    None => None
  }
  match primary {
    Some(text) => Some(text)
    None => {
      let mut title : String? = None
      for shape in slide.shapes {
        match shape_plain_text(shape) {
          Some(text) if text != "" => {
            title = Some(text)
            break
          }
          _ => ()
        }
      }
      title
    }
  }
}

///|
fn map_slide(slide : @slide.Slide) -> MoSlide {
  let shapes : Array[MoShape] = []
  for index, shape in slide.shapes {
    shapes.push(map_shape(shape, index))
  }
  {
    title: infer_slide_title(slide),
    background: map_background(slide.background),
    shapes,
  }
}

///|
fn rebuilt_slides(
  prs : @presentation.Presentation,
) -> Array[MoSlide] raise MoOfficeError {
  let raw = prs.slides() catch { error => raise LoadFailed(error.to_string()) }
  let slides : Array[MoSlide] = []
  for slide in raw {
    slides.push(map_slide(slide))
  }
  slides
}

///|
pub fn PptxDocument::load(
  bytes : FixedArray[Byte],
) -> PptxDocument raise MoOfficeError {
  let prs = @presentation.Presentation::open(bytes) catch {
    error => raise LoadFailed(error.to_string())
  }
  let slides_data = rebuilt_slides(prs)
  {
    prs,
    slide_width_emu: prs.slide_w().value(),
    slide_height_emu: prs.slide_h().value(),
    slides_data,
  }
}

///|
pub fn PptxDocument::load_path(
  path : String,
) -> PptxDocument raise MoOfficeError {
  let bytes = @fs.read_file_to_bytes(path) catch {
    @fs.IOError(message) => raise LoadFailed(message)
  }
  PptxDocument::load(bytes.to_fixedarray())
}

///|
pub fn PptxDocument::save(
  self : PptxDocument,
) -> FixedArray[Byte] raise MoOfficeError {
  self.prs.save() catch {
    error => raise SaveFailed(error.to_string())
  }
}

///|
fn text_body_with_replacement(
  body : @slide.TextBody,
  text : String,
) -> @slide.TextBody {
  let mut properties = @slide.RunProperties::default()
  let mut alignment : @slide.TextAlignment? = None
  match body.paragraphs {
    [paragraph, ..] => {
      alignment = paragraph.properties.alignment
      match paragraph.content {
        [@slide.RunContent(run), ..] => properties = run.properties
        _ =>
          match paragraph.end_run_properties {
            Some(end_properties) => properties = end_properties
            None => ()
          }
      }
    }
    [] => ()
  }
  let paragraph = @slide.Paragraph::of_styled_text(text, properties)
  let paragraph = match alignment {
    Some(value) => paragraph.with_alignment(value)
    None => paragraph
  }
  { ..body, paragraphs: [paragraph], }
}

///|
fn replace_shape_text(shape : @slide.Shape, text : String) -> @slide.Shape {
  match shape {
    @slide.AutoShape(shape) => {
      let body = match shape.text_body {
        Some(existing) => text_body_with_replacement(existing, text)
        None => @slide.TextBody::of_text(text)
      }
      @slide.AutoShape({ ..shape, text_body: Some(body), })
    }
    _ => shape
  }
}

///|
/// Replace the text of one text-bearing shape. The first run's font/color and
/// the first paragraph's alignment are preserved so a title edit keeps its
/// visual identity. Unknown fields stay captured by the upstream model.
pub fn PptxDocument::edit_text(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  text : String,
) -> PptxDocument raise MoOfficeError {
  self.prs.update_shape_by_id_mut(slide_index, shape_id, shape => {
    replace_shape_text(shape, text)
  }) catch {
    error => raise EditFailed(error.to_string())
  }
  let slides_data = rebuilt_slides(self.prs)
  { ..self, slides_data, }
}
