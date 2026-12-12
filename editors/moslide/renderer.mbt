///|
/// MoSlide canvas renderer. It consumes only MoOffice DTOs and emits MoUI
/// paint commands; no upstream pptx type is visible here.

///|
fn color_of(value : @engine.MoColor) -> @core.Color {
  @core.Color::rgba(r=value.r, g=value.g, b=value.b, a=value.a)
}

///|
fn solid_color(fill : @engine.MoFill) -> @core.Color? {
  match fill {
    @engine.NoFill => None
    @engine.Solid(color) => Some(color_of(color))
    @engine.Unsupported(_) => None
  }
}

///|
fn px(value : Int64, scale : Double) -> Double {
  value.to_double() * scale
}

///|
/// Fit the slide into the canvas frame, leaving a small page margin.
pub fn fit_scale(
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
  margin : Double,
) -> Double {
  let available_width = if frame.size.width > margin * 2.0 {
    frame.size.width - margin * 2.0
  } else {
    1.0
  }
  let available_height = if frame.size.height > margin * 2.0 {
    frame.size.height - margin * 2.0
  } else {
    1.0
  }
  if slide_width_emu <= 0L || slide_height_emu <= 0L {
    1.0
  } else {
    let sx = available_width / slide_width_emu.to_double()
    let sy = available_height / slide_height_emu.to_double()
    if sx < sy {
      sx
    } else {
      sy
    }
  }
}

///|
pub fn slide_rect(
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
) -> @core.Rect {
  let margin = 28.0
  let scale = fit_scale(slide_width_emu, slide_height_emu, frame, margin)
  let width = slide_width_emu.to_double() * scale
  let height = slide_height_emu.to_double() * scale
  @core.Rect::new(
    x=frame.origin.x + (frame.size.width - width) / 2.0,
    y=frame.origin.y + (frame.size.height - height) / 2.0,
    width~,
    height~,
  )
}

///|
pub fn shape_px_rect(
  shape : @engine.MoShape,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> @core.Rect {
  @core.Rect::new(
    x=origin_x + px(shape.frame.x_emu, scale),
    y=origin_y + px(shape.frame.y_emu, scale),
    width=px(shape.frame.cx_emu, scale),
    height=px(shape.frame.cy_emu, scale),
  )
}

///|
/// The eight selection handles, in clockwise order from the top-left.
#derive(Eq, Debug)
pub(all) enum MoHandle {
  TopLeft
  Top
  TopRight
  Right
  BottomRight
  Bottom
  BottomLeft
  Left
}

///|
pub fn handle_points(rect : @core.Rect) -> Array[(MoHandle, @core.Point)] {
  let mid_x = rect.origin.x + rect.size.width / 2.0
  let mid_y = rect.origin.y + rect.size.height / 2.0
  [
    (TopLeft, @core.Point::new(x=rect.origin.x, y=rect.origin.y)),
    (Top, @core.Point::new(x=mid_x, y=rect.origin.y)),
    (TopRight, @core.Point::new(x=rect.max_x(), y=rect.origin.y)),
    (Right, @core.Point::new(x=rect.max_x(), y=mid_y)),
    (BottomRight, @core.Point::new(x=rect.max_x(), y=rect.max_y())),
    (Bottom, @core.Point::new(x=mid_x, y=rect.max_y())),
    (BottomLeft, @core.Point::new(x=rect.origin.x, y=rect.max_y())),
    (Left, @core.Point::new(x=rect.origin.x, y=mid_y)),
  ]
}

///|
/// Hit-test the topmost shape under a canvas-local point. Iteration runs in
/// reverse so the visually topmost shape wins. A small pixel tolerance keeps
/// zero-height lines selectable.
pub fn hit_test_shape(
  slide : @engine.MoSlide,
  x : Double,
  y : Double,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> Int32? {
  let point = @core.Point::new(x~, y~)
  let mut index = slide.shapes.length() - 1
  while index >= 0 {
    let shape = slide.shapes[index]
    let rect = shape_px_rect(shape, scale, origin_x, origin_y)
    let hit_rect = if shape.kind == @engine.Line {
      rect.inflate(5.0)
    } else {
      rect
    }
    if hit_rect.contains(point) {
      return Some(shape.id)
    }
    index = index - 1
  }
  None
}

///|
pub fn hit_test_handle(
  shape : @engine.MoShape,
  x : Double,
  y : Double,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> MoHandle? {
  let rect = shape_px_rect(shape, scale, origin_x, origin_y)
  let radius = 8.0
  for entry in handle_points(rect) {
    let (handle, point) = entry
    let dx = x - point.x
    let dy = y - point.y
    if dx * dx + dy * dy <= radius * radius {
      return Some(handle)
    }
  }
  None
}

///|
fn handle_cursor_color(handle : MoHandle) -> @core.Color {
  match handle {
    TopLeft | BottomRight => @core.Color::rgba(r=0.08, g=0.48, b=0.78, a=1.0)
    _ => @core.Color::rgba(r=0.08, g=0.48, b=0.78, a=1.0)
  }
}

///|
/// Draw the selection frame and eight resize handles above slide content.
/// This is a paint-only overlay; it never enters the document model.
pub fn draw_selection(
  ctx : @views.PaintContext,
  shape : @engine.MoShape,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> Unit {
  let rect = shape_px_rect(shape, scale, origin_x, origin_y)
  let accent = @core.Color::rgba(r=0.05, g=0.48, b=0.78, a=1.0)
  @views.stroke_rect(ctx, rect, accent, 1.5)
  for entry in handle_points(rect) {
    let (handle, point) = entry
    let handle_rect = @core.Rect::new(
      x=point.x - 4.5,
      y=point.y - 4.5,
      width=9.0,
      height=9.0,
    )
    @views.fill_rect(ctx, handle_rect, @core.Color::white())
    @views.stroke_rect(ctx, handle_rect, handle_cursor_color(handle), 1.5)
  }
}

///|
fn ellipse_verbs(rect : @core.Rect) -> Array[@core.PathVerb] {
  let rx = rect.size.width / 2.0
  let ry = rect.size.height / 2.0
  let cx = rect.origin.x + rx
  let cy = rect.origin.y + ry
  let kappa = 0.5522847498307936
  let kx = rx * kappa
  let ky = ry * kappa
  [
    @core.PathVerb::MoveTo(@core.Point::new(x=cx, y=rect.origin.y)),
    @core.PathVerb::CubicTo(
      @core.Point::new(x=cx + kx, y=rect.origin.y),
      @core.Point::new(x=rect.max_x(), y=cy - ky),
      @core.Point::new(x=rect.max_x(), y=cy),
    ),
    @core.PathVerb::CubicTo(
      @core.Point::new(x=rect.max_x(), y=cy + ky),
      @core.Point::new(x=cx + kx, y=rect.max_y()),
      @core.Point::new(x=cx, y=rect.max_y()),
    ),
    @core.PathVerb::CubicTo(
      @core.Point::new(x=cx - kx, y=rect.max_y()),
      @core.Point::new(x=rect.origin.x, y=cy + ky),
      @core.Point::new(x=rect.origin.x, y=cy),
    ),
    @core.PathVerb::CubicTo(
      @core.Point::new(x=rect.origin.x, y=cy - ky),
      @core.Point::new(x=cx - kx, y=rect.origin.y),
      @core.Point::new(x=cx, y=rect.origin.y),
    ),
    @core.PathVerb::Close,
  ]
}

///|
fn line_verbs(
  shape : @engine.MoShape,
  rect : @core.Rect,
) -> Array[@core.PathVerb] {
  let start_x = if shape.frame.flip_h { rect.max_x() } else { rect.origin.x }
  let end_x = if shape.frame.flip_h { rect.origin.x } else { rect.max_x() }
  let start_y = if shape.frame.cy_emu == 0L {
    rect.origin.y
  } else if shape.frame.flip_v {
    rect.max_y()
  } else {
    rect.origin.y
  }
  let end_y = if shape.frame.cy_emu == 0L {
    rect.origin.y
  } else if shape.frame.flip_v {
    rect.origin.y
  } else {
    rect.max_y()
  }
  [
    @core.PathVerb::MoveTo(@core.Point::new(x=start_x, y=start_y)),
    @core.PathVerb::LineTo(@core.Point::new(x=end_x, y=end_y)),
  ]
}

///|
fn stroke_path(
  ctx : @views.PaintContext,
  verbs : Array[@core.PathVerb],
  line : @engine.MoLine,
  scale : Double,
) -> Unit {
  let width = px(line.width_emu, scale)
  @views.draw_path(
    ctx,
    @core.PathSpec::new(
      verbs~,
      stroke=Some(@core.Brush::solid(color_of(line.color))),
      stroke_width=if width < 0.75 { 0.75 } else { width },
    ),
  )
}

///|
fn draw_shape_background(
  ctx : @views.PaintContext,
  shape : @engine.MoShape,
  rect : @core.Rect,
  scale : Double,
) -> Unit {
  match solid_color(shape.fill) {
    Some(color) =>
      match shape.kind {
        @engine.RoundRect => {
          let radius = if rect.size.width < rect.size.height {
            rect.size.width * 0.12
          } else {
            rect.size.height * 0.12
          }
          @views.fill_rounded_rect(
            ctx,
            @core.RoundedRect::new(rect~, radius~),
            @core.Brush::solid(color),
          )
        }
        @engine.Ellipse =>
          @views.draw_path(
            ctx,
            @core.PathSpec::new(
              verbs=ellipse_verbs(rect),
              fill=Some(@core.Brush::solid(color)),
            ),
          )
        @engine.Line => ()
        _ => @views.fill_rect(ctx, rect, color)
      }
    None => ()
  }
  match shape.line {
    Some(line) =>
      match shape.kind {
        @engine.Line => stroke_path(ctx, line_verbs(shape, rect), line, scale)
        @engine.Ellipse => {
          let width = px(line.width_emu, scale)
          @views.draw_path(
            ctx,
            @core.PathSpec::new(
              verbs=ellipse_verbs(rect),
              stroke=Some(@core.Brush::solid(color_of(line.color))),
              stroke_width=if width < 0.75 { 0.75 } else { width },
            ),
          )
        }
        @engine.RoundRect => {
          let width = px(line.width_emu, scale)
          let radius = if rect.size.width < rect.size.height {
            rect.size.width * 0.12
          } else {
            rect.size.height * 0.12
          }
          @views.stroke_rounded_rect(
            ctx,
            @core.RoundedRect::new(rect~, radius~),
            @core.Brush::solid(color_of(line.color)),
            if width < 0.75 {
              0.75
            } else {
              width
            },
          )
        }
        _ => {
          let width = px(line.width_emu, scale)
          @views.stroke_rect(
            ctx,
            rect,
            color_of(line.color),
            if width < 0.75 {
              0.75
            } else {
              width
            },
          )
        }
      }
    None => ()
  }
}

///|
fn transform_for(
  shape : @engine.MoShape,
  rect : @core.Rect,
) -> @core.Transform2D? {
  let has_flip = shape.frame.flip_h || shape.frame.flip_v
  if shape.frame.rotation_deg == 0.0 && !has_flip {
    None
  } else {
    let angle = shape.frame.rotation_deg * @math.PI / 180.0
    let cos = @math.cos(angle)
    let sin = @math.sin(angle)
    let sx = if shape.frame.flip_h { -1.0 } else { 1.0 }
    let sy = if shape.frame.flip_v { -1.0 } else { 1.0 }
    let center_x = rect.origin.x + rect.size.width / 2.0
    let center_y = rect.origin.y + rect.size.height / 2.0
    let a = sx * cos
    let b = sx * sin
    let c = -sy * sin
    let d = sy * cos
    Some({
      a,
      b,
      c,
      d,
      tx: center_x - a * center_x - c * center_y,
      ty: center_y - b * center_x - d * center_y,
    })
  }
}

///|
fn text_color(run : @engine.MoRun?) -> @core.Color {
  match run {
    Some(run) =>
      match run.color {
        Some(color) => color_of(color)
        None => @core.Color::rgba(r=0.13, g=0.17, b=0.24)
      }
    None => @core.Color::rgba(r=0.13, g=0.17, b=0.24)
  }
}

///|
/// Map a DTO run to a MoUI font spec, preserving size, weight, style, and
/// the run's preferred font family.
pub fn text_font(run : @engine.MoRun?, font_px : Double) -> @core.FontSpec {
  let families = match run {
    Some(run) =>
      match run.font_family {
        Some(name) if name != "" =>
          @core.FontFamilyStack::new([
            @core.FontFamily::Name(name),
            @core.FontFamily::UiSansSerif,
            @core.FontFamily::FangSong,
          ])
        _ =>
          @core.FontFamilyStack::new([
            @core.FontFamily::UiSansSerif,
            @core.FontFamily::FangSong,
          ])
      }
    None =>
      @core.FontFamilyStack::new([
        @core.FontFamily::UiSansSerif,
        @core.FontFamily::FangSong,
      ])
  }
  let bold = match run {
    Some(run) => run.bold
    None => false
  }
  let italic = match run {
    Some(run) => run.italic
    None => false
  }
  @core.FontSpec::new(
    families~,
    size=if font_px < 6.0 { 6.0 } else { font_px },
    weight=if bold { 700 } else { 400 },
    style=if italic { @core.FontStyle::Italic } else { @core.FontStyle::Normal },
  )
}

///|
fn text_align(align : @engine.MoAlign) -> @core.TextAlign {
  match align {
    @engine.Center => @core.TextAlign::TextCenter
    @engine.Right => @core.TextAlign::TextEnd
    @engine.Justify => @core.TextAlign::TextStart
    @engine.Left => @core.TextAlign::TextStart
  }
}

///|
fn draw_text_in_rect(
  ctx : @views.PaintContext,
  text : String,
  rect : @core.Rect,
  font_px : Double,
  color : @core.Color,
  align : @core.TextAlign,
  run : @engine.MoRun?,
) -> Unit {
  if text != "" && rect.size.width > 1.0 && rect.size.height > 1.0 {
    @views.draw_text(
      ctx,
      @core.TextRun::new(
        text~,
        frame=rect,
        font=text_font(run, font_px),
        color~,
        align~,
      ),
    )
  }
}

///|
fn draw_shape_text(
  ctx : @views.PaintContext,
  shape : @engine.MoShape,
  rect : @core.Rect,
  scale : Double,
) -> Unit {
  let paragraph_count = shape.paragraphs.length()
  if paragraph_count == 0 {
    ()
  } else {
    let paragraph_height = rect.size.height / paragraph_count.to_double()
    for index, paragraph in shape.paragraphs {
      let mut text = ""
      for run in paragraph.runs {
        text = text + run.text
      }
      let first_run = if paragraph.runs.length() > 0 {
        Some(paragraph.runs[0])
      } else {
        None
      }
      let font_px = match first_run {
        Some(run) => run.font_size_pt * 12700.0 * scale
        None => paragraph_height * 0.45
      }
      let frame = @core.Rect::new(
        x=rect.origin.x + 2.0,
        y=rect.origin.y + paragraph_height * index.to_double(),
        width=if rect.size.width > 4.0 { rect.size.width - 4.0 } else { 1.0 },
        height=paragraph_height,
      )
      draw_text_in_rect(
        ctx,
        text,
        frame,
        font_px,
        text_color(first_run),
        text_align(paragraph.align),
        first_run,
      )
    }
  }
}

///|
fn unsupported_label(kind : @engine.MoShapeKind) -> String {
  match kind {
    @engine.Unsupported(label) => "暂未渲染：" + label
    @engine.Image => "图片（M0 不解码媒体）"
    _ => ""
  }
}

///|
fn draw_placeholder(
  ctx : @views.PaintContext,
  label : String,
  rect : @core.Rect,
) -> Unit {
  @views.fill_rect(ctx, rect, @core.Color::rgba(r=0.94, g=0.95, b=0.97, a=1.0))
  @views.stroke_rect(
    ctx,
    rect,
    @core.Color::rgba(r=0.70, g=0.74, b=0.80, a=1.0),
    1.0,
  )
  draw_text_in_rect(
    ctx,
    label,
    @core.Rect::new(
      x=rect.origin.x + 6.0,
      y=rect.origin.y + 4.0,
      width=if rect.size.width > 12.0 { rect.size.width - 12.0 } else { 1.0 },
      height=if rect.size.height > 8.0 { rect.size.height - 8.0 } else { 1.0 },
    ),
    12.0,
    @core.Color::rgba(r=0.34, g=0.39, b=0.47, a=1.0),
    @core.TextAlign::TextStart,
    None,
  )
}

///|
fn draw_shape(
  ctx : @views.PaintContext,
  shape : @engine.MoShape,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> Unit {
  let rect = shape_px_rect(shape, scale, origin_x, origin_y)
  let transform = transform_for(shape, rect)
  match transform {
    Some(value) => @views.push_transform(ctx, value)
    None => ()
  }
  match shape.kind {
    @engine.Image => draw_placeholder(ctx, unsupported_label(shape.kind), rect)
    @engine.Unsupported(_) if shape_plain_text_is_empty(shape) =>
      draw_placeholder(ctx, unsupported_label(shape.kind), rect)
    _ => {
      draw_shape_background(ctx, shape, rect, scale)
      if shape.kind == @engine.Text || shape.paragraphs.length() > 0 {
        draw_shape_text(ctx, shape, rect, scale)
      }
    }
  }
  match transform {
    Some(_) => @views.pop_transform(ctx)
    None => ()
  }
}

///|
fn shape_plain_text_is_empty(shape : @engine.MoShape) -> Bool {
  shape.plain_text() == ""
}

///|
fn slide_background(slide : @engine.MoSlide) -> @core.Color {
  match solid_color(slide.background) {
    Some(color) => color
    None => @core.Color::white()
  }
}

///|
/// Draw a slide into `frame`, scaling EMU geometry to the canvas.
pub fn draw_slide(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
) -> Unit {
  draw_slide_with_margin(
    ctx, slide, slide_width_emu, slide_height_emu, frame, 28.0,
  )
}

///|
fn draw_slide_with_margin(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
  margin : Double,
) -> Unit {
  let page = @core.Rect::new(
    x=frame.origin.x +
      (
        frame.size.width -
        slide_width_emu.to_double() *
        fit_scale(slide_width_emu, slide_height_emu, frame, margin)
      ) /
      2.0,
    y=frame.origin.y +
      (
        frame.size.height -
        slide_height_emu.to_double() *
        fit_scale(slide_width_emu, slide_height_emu, frame, margin)
      ) /
      2.0,
    width=slide_width_emu.to_double() *
      fit_scale(slide_width_emu, slide_height_emu, frame, margin),
    height=slide_height_emu.to_double() *
      fit_scale(slide_width_emu, slide_height_emu, frame, margin),
  )
  let scale = fit_scale(slide_width_emu, slide_height_emu, frame, margin)
  @views.push_clip(ctx, page)
  @views.fill_rect(ctx, page, slide_background(slide))
  for shape in slide.shapes {
    draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
  }
  @views.pop_clip(ctx)
  @views.stroke_rect(
    ctx,
    page,
    @core.Color::rgba(r=0.72, g=0.76, b=0.82, a=1.0),
    1.0,
  )
}

///|
/// Render a real scaled slide thumbnail. `revision` is only used by the app
/// cache; the paint path itself is deterministic from the DTO.
pub fn draw_thumbnail(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
) -> Unit {
  @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.88, g=0.90, b=0.94))
  draw_slide_with_margin(
    ctx, slide, slide_width_emu, slide_height_emu, frame, 2.0,
  )
}
