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

///|
fn refresh_document(
  document : PptxDocument,
) -> PptxDocument raise MoOfficeError {
  let slides_data = rebuilt_slides(document.prs)
  { ..document, slides_data, }
}

///|
fn transform_from_frame(frame : MoFrame) -> @slide.Transform {
  let rotation = if frame.rotation_deg == 0.0 {
    None
  } else {
    Some(@units.Angle(frame.rotation_deg))
  }
  @slide.Transform::new(
    offset={ x: @units.Emu(frame.x_emu), y: @units.Emu(frame.y_emu), },
    extent={ cx: @units.Emu(frame.cx_emu), cy: @units.Emu(frame.cy_emu), },
    rotation~,
    flip_h=frame.flip_h,
    flip_v=frame.flip_v,
  )
}

///|
fn replace_shape_frame(shape : @slide.Shape, frame : MoFrame) -> @slide.Shape {
  let transform = Some(transform_from_frame(frame))
  match shape {
    @slide.AutoShape(value) => @slide.AutoShape({ ..value, transform, })
    @slide.Picture(value) => @slide.Picture({ ..value, transform, })
    @slide.Connector(value) => @slide.Connector({ ..value, transform, })
    @slide.Group(value) => @slide.Group({ ..value, transform, })
    @slide.GraphicFrame(value) => @slide.GraphicFrame({ ..value, transform, })
    @slide.Unknown(_) => shape
  }
}

///|
/// Persist a frame (position, size, rotation, flips) into the upstream shape
/// model. The DTO frame is reconstructed through public pptx builders; no
/// upstream type crosses the adapter boundary.
pub fn PptxDocument::set_shape_frame(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  frame : MoFrame,
) -> PptxDocument raise MoOfficeError {
  self.prs.update_shape_by_id_mut(slide_index, shape_id, shape => {
    replace_shape_frame(shape, frame)
  }) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(self)
}

///|
pub fn PptxDocument::delete_shape(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
) -> PptxDocument raise MoOfficeError {
  let slide = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let trimmed = slide.without_shape_by_id(shape_id) catch {
    error => raise EditFailed(error.to_string())
  }
  self.prs.update_slide_mut(slide_index, trimmed) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(self)
}

///|
fn shape_at(
  document : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
) -> @slide.Shape? raise MoOfficeError {
  let slide = document.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  for shape in slide.shapes {
    match @slide.Shape::id(shape) {
      Some(id) if id == shape_id => return Some(shape)
      _ => ()
    }
  }
  None
}

///|
/// Duplicate one shape, append the copy above the source, and return the new
/// shape id. The copy gets a small offset so it is visibly distinct.
pub fn PptxDocument::duplicate_shape(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
) -> (PptxDocument, Int32) raise MoOfficeError {
  let source = shape_at(self, slide_index, shape_id) catch {
    error => raise EditFailed(error.to_string())
  }
  let source = match source {
    Some(shape) => shape
    None => raise EditFailed("shape not found: " + shape_id.to_string())
  }
  let mut source_frame : MoFrame = MoFrame::empty()
  for shape in self.slides_data[slide_index].shapes {
    if shape.id == shape_id {
      source_frame = shape.frame
    }
  }
  let offset : MoFrame = {
    x_emu: source_frame.x_emu + 91440L,
    y_emu: source_frame.y_emu + 91440L,
    cx_emu: source_frame.cx_emu,
    cy_emu: source_frame.cy_emu,
    rotation_deg: source_frame.rotation_deg,
    flip_h: source_frame.flip_h,
    flip_v: source_frame.flip_v,
  }
  let copy = replace_shape_frame(source, offset)
  let slide = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let updated = slide.with_shape_auto_id(copy)
  let new_id = match
    @slide.Shape::id(updated.shapes[updated.shapes.length() - 1]) {
    Some(id) => id
    None => raise EditFailed("duplicated shape has no id")
  }
  self.prs.update_slide_mut(slide_index, updated) catch {
    error => raise EditFailed(error.to_string())
  }
  let document = refresh_document(self)
  (document, new_id)
}

///|
/// Reorder a shape inside one slide. `to_index` is clamped into range.
pub fn PptxDocument::move_shape_to_index(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  to_index : Int32,
) -> PptxDocument raise MoOfficeError {
  let slide = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let shapes : Array[@slide.Shape] = []
  let mut from_index = -1
  for index, shape in slide.shapes {
    match @slide.Shape::id(shape) {
      Some(id) if id == shape_id => from_index = index
      _ => ()
    }
    shapes.push(shape)
  }
  if from_index < 0 {
    raise EditFailed("shape not found: " + shape_id.to_string())
  }
  let target = to_index.clamp(min=0, max=shapes.length() - 1)
  if from_index != target {
    let moved = shapes.remove(from_index)
    shapes.insert(target, moved)
    let updated = { ..slide, shapes, }
    self.prs.update_slide_mut(slide_index, updated) catch {
      error => raise EditFailed(error.to_string())
    }
  }
  refresh_document(self)
}

///|
fn align_to_pptx(align : MoAlign) -> @slide.TextAlignment {
  match align {
    Left => @slide.AlignLeft
    Center => @slide.AlignCenter
    Right => @slide.AlignRight
    Justify => @slide.AlignJustify
  }
}

///|
fn rgb_from_color(color : MoColor) -> @units.RgbColor {
  let channel = fn(value : Double) -> Int32 {
    let scaled = (value * 255.0 + 0.5).to_int()
    if scaled < 0 {
      0
    } else if scaled > 255 {
      255
    } else {
      scaled
    }
  }
  @units.RgbColor::new(channel(color.r), channel(color.g), channel(color.b))
}

///|
fn format_run_properties(
  properties : @slide.RunProperties,
  format : MoRunFormat,
) -> @slide.RunProperties {
  let mut result = properties
  match format.bold {
    Some(value) => result = { ..result, bold: Some(value), }
    None => ()
  }
  match format.italic {
    Some(value) => result = { ..result, italic: Some(value), }
    None => ()
  }
  match format.font_size_pt {
    Some(value) => result = result.with_font_size(@units.Pt(value.max(1.0)))
    None => ()
  }
  match format.color {
    Some(value) => result = result.with_color(rgb_from_color(value))
    None => ()
  }
  result
}

///|
fn format_paragraph(
  paragraph : @slide.Paragraph,
  format : MoRunFormat,
) -> @slide.Paragraph {
  let content : Array[@slide.ParagraphContent] = []
  for item in paragraph.content {
    content.push(
      match item {
        @slide.RunContent(run) =>
          @slide.RunContent({
            ..run,
            properties: format_run_properties(run.properties, format),
          })
        @slide.FieldContent(field) =>
          @slide.FieldContent({
            ..field,
            properties: format_run_properties(field.properties, format),
          })
        other => other
      },
    )
  }
  let mut result = { ..paragraph, content, }
  match format.align {
    Some(value) => result = result.with_alignment(align_to_pptx(value))
    None => ()
  }
  result
}

///|
fn replace_shape_format(
  shape : @slide.Shape,
  format : MoRunFormat,
) -> @slide.Shape {
  match shape {
    @slide.AutoShape(value) => {
      let body = match value.text_body {
        Some(existing) => {
          let paragraphs : Array[@slide.Paragraph] = []
          for paragraph in existing.paragraphs {
            paragraphs.push(format_paragraph(paragraph, format))
          }
          Some({ ..existing, paragraphs, })
        }
        None => None
      }
      @slide.AutoShape({ ..value, text_body: body, })
    }
    other => other
  }
}

///|
/// Apply a whole-shape formatting patch (all runs and paragraphs).
pub fn PptxDocument::format_shape(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  format : MoRunFormat,
) -> PptxDocument raise MoOfficeError {
  self.prs.update_shape_by_id_mut(slide_index, shape_id, shape => {
    replace_shape_format(shape, format)
  }) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(self)
}

///|
fn default_stroke() -> @oxml.Stroke {
  {
    width: Some(@units.Emu(25400L)),
    cap: None,
    compound: None,
    alignment: None,
    fill: Some(
      @oxml.SolidFill(@oxml.Color::srgb(@units.RgbColor::new(38, 48, 61))),
    ),
    dash: None,
    join: None,
    head_end: None,
    tail_end: None,
    extension: [],
  }
}

///|
fn new_auto_shape(
  kind : MoInsertKind,
  frame : MoFrame,
  text : String,
) -> @slide.AutoShape {
  match kind {
    InsertTextBox => {
      let properties = @slide.RunProperties::default().with_font_size(
        @units.Pt(24.0),
      )
      @slide.AutoShape::textbox(
        id=0,
        name="Text box",
        x=@units.Emu(frame.x_emu),
        y=@units.Emu(frame.y_emu),
        cx=@units.Emu(frame.cx_emu),
        cy=@units.Emu(frame.cy_emu),
        "",
      ).with_text_body(
        @slide.TextBody::of_paragraphs([
          @slide.Paragraph::of_styled_text(
            if text == "" {
              "双击编辑文本"
            } else {
              text
            },
            properties,
          ),
        ]),
      )
    }
    InsertRectangle =>
      @slide.AutoShape::rect(
        id=0,
        name="Rectangle",
        x=@units.Emu(frame.x_emu),
        y=@units.Emu(frame.y_emu),
        cx=@units.Emu(frame.cx_emu),
        cy=@units.Emu(frame.cy_emu),
      )
    InsertEllipse =>
      @slide.AutoShape::ellipse(
        id=0,
        name="Ellipse",
        x=@units.Emu(frame.x_emu),
        y=@units.Emu(frame.y_emu),
        cx=@units.Emu(frame.cx_emu),
        cy=@units.Emu(frame.cy_emu),
      )
    InsertLine =>
      @slide.AutoShape::of_preset(
        id=0,
        name="Line",
        Line,
        x=@units.Emu(frame.x_emu),
        y=@units.Emu(frame.y_emu),
        cx=@units.Emu(frame.cx_emu),
        cy=@units.Emu(frame.cy_emu),
      ).with_stroke(default_stroke())
  }
}

///|
/// Append a new text box / rectangle / ellipse / line. Returns the document
/// and the auto-assigned shape id.
pub fn PptxDocument::insert_shape(
  self : PptxDocument,
  slide_index : Int32,
  kind : MoInsertKind,
  frame : MoFrame,
  text : String,
) -> (PptxDocument, Int32) raise MoOfficeError {
  let shape = new_auto_shape(kind, frame, text)
  let slide = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let updated = slide.with_shape_auto_id(@slide.AutoShape(shape))
  let new_id = match
    @slide.Shape::id(updated.shapes[updated.shapes.length() - 1]) {
    Some(id) => id
    None => raise EditFailed("inserted shape has no id")
  }
  self.prs.update_slide_mut(slide_index, updated) catch {
    error => raise EditFailed(error.to_string())
  }
  let document = refresh_document(self)
  (document, new_id)
}

///|
pub fn PptxDocument::add_blank_slide(
  self : PptxDocument,
) -> (PptxDocument, Int32) raise MoOfficeError {
  let index = self.slides_data.length()
  let _ = self.prs.add_slide_mut(0) catch {
    error => raise BuildFailed(error.to_string())
  }
  (refresh_document(self), index)
}

///|
pub fn PptxDocument::duplicate_slide(
  self : PptxDocument,
  slide_index : Int32,
) -> (PptxDocument, Int32) raise MoOfficeError {
  let old_count = self.slides_data.length()
  let _ = self.prs.duplicate_slide_mut(slide_index) catch {
    error => raise BuildFailed(error.to_string())
  }
  let target = slide_index + 1
  self.prs.move_slide_mut(old_count, target) catch {
    error => raise BuildFailed(error.to_string())
  }
  (refresh_document(self), target)
}

///|
pub fn PptxDocument::remove_slide(
  self : PptxDocument,
  slide_index : Int32,
) -> PptxDocument raise MoOfficeError {
  if self.slides_data.length() <= 1 {
    raise EditFailed("cannot remove the last slide")
  }
  self.prs.remove_slide_mut(slide_index) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(self)
}

///|
pub fn PptxDocument::move_slide(
  self : PptxDocument,
  from_index : Int32,
  to_index : Int32,
) -> PptxDocument raise MoOfficeError {
  self.prs.move_slide_mut(from_index, to_index) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(self)
}
