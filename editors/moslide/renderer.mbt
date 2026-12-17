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
fn run_font_px(run : @engine.MoRun, scale : Double) -> Double {
  run.font_size_pt * 12700.0 * scale
}

///|
fn is_wide_char(code : Int32) -> Bool {
  (code >= 0x2E80 && code <= 0x9FFF) ||
  (code >= 0xF900 && code <= 0xFAFF) ||
  (code >= 0xFF00 && code <= 0xFFEF) ||
  code >= 0x20000
}

///|
/// Approximate advance for one character. CJK advances are full-width; Latin
/// text and spaces use a compact proportional estimate. This keeps mixed-run
/// wrapping stable without re-parsing the presentation.
fn char_advance(code : Int32, font_px : Double) -> Double {
  if is_wide_char(code) {
    font_px
  } else if code == 32 {
    font_px * 0.30
  } else {
    font_px * 0.55
  }
}

///|
fn text_slice(text : String, start : Int32, end : Int32) -> String {
  match text.get_view(start~, end~) {
    Some(view) => view.to_owned()
    None => ""
  }
}

///|
fn measure_slice(
  text : String,
  start : Int32,
  end : Int32,
  font_px : Double,
) -> Double {
  let mut width = 0.0
  let mut index = start
  while index < end {
    let code = match text.get_char(index) {
      Some(value) => value.to_int()
      None => 0
    }
    width = width + char_advance(code, font_px)
    index = index + 1
  }
  width
}

///|
priv struct MoTextAtom {
  text : String
  run : @engine.MoRun
}

///|
fn wrap_paragraph(
  paragraph : @engine.MoParagraph,
  max_width : Double,
  scale : Double,
) -> Array[Array[MoTextAtom]] {
  let lines : Array[Array[MoTextAtom]] = []
  let mut line : Array[MoTextAtom] = []
  let mut line_width = 0.0
  for run in paragraph.runs {
    let font_px = run_font_px(run, scale)
    let mut atom_text = ""
    let mut atom_width = 0.0
    let mut index = 0
    let count = run.text.char_length()
    while index < count {
      let code = match run.text.get_char(index) {
        Some(value) => value.to_int()
        None => 10
      }
      if code == 10 {
        if atom_text != "" {
          line.push({ text: atom_text, run, })
          atom_text = ""
          atom_width = 0.0
        }
        lines.push(line)
        line = []
        line_width = 0.0
      } else {
        let advance = char_advance(code, font_px)
        if line_width + atom_width + advance > max_width &&
          (atom_text != "" || line.length() > 0) {
          if atom_text != "" {
            line.push({ text: atom_text, run, })
            atom_text = ""
            atom_width = 0.0
          }
          lines.push(line)
          line = []
          line_width = 0.0
        }
        atom_text = atom_text + text_slice(run.text, index, index + 1)
        atom_width = atom_width + advance
      }
      index = index + 1
    }
    if atom_text != "" {
      line.push({ text: atom_text, run, })
      line_width = line_width + atom_width
    }
  }
  lines.push(line)
  lines
}

///|
fn line_width_of(line : Array[MoTextAtom], scale : Double) -> Double {
  let mut width = 0.0
  for atom in line {
    width = width +
      measure_slice(
        atom.text,
        0,
        atom.text.char_length(),
        run_font_px(atom.run, scale),
      )
  }
  width
}

///|
fn line_height_of(line : Array[MoTextAtom], scale : Double) -> Double {
  let mut size = 12.0
  for atom in line {
    let font_px = run_font_px(atom.run, scale)
    if font_px > size {
      size = font_px
    }
  }
  size * 1.28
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
fn draw_paragraphs_in_rect(
  ctx : @views.PaintContext,
  paragraphs : Array[@engine.MoParagraph],
  rect : @core.Rect,
  scale : Double,
  padding : Double,
) -> Unit {
  let paragraph_count = paragraphs.length()
  if paragraph_count == 0 {
    ()
  } else {
    let max_width = if rect.size.width > padding * 2.0 + 2.0 {
      rect.size.width - padding * 2.0
    } else {
      1.0
    }
    @views.push_clip(ctx, rect)
    let mut cursor_y = rect.origin.y + padding
    for paragraph in paragraphs {
      let lines = wrap_paragraph(paragraph, max_width, scale)
      for line in lines {
        let height = line_height_of(line, scale)
        let width = line_width_of(line, scale)
        let line_left = rect.origin.x + padding
        let line_right = line_left + max_width
        let mut cursor_x = match paragraph.align {
          @engine.Center => line_left + (max_width - width) / 2.0
          @engine.Right => line_right - width
          _ => line_left
        }
        let single_run = line.length() == 1
        let align = if single_run {
          match paragraph.align {
            @engine.Center => @core.TextAlign::TextCenter
            @engine.Right => @core.TextAlign::TextEnd
            _ => @core.TextAlign::TextStart
          }
        } else {
          @core.TextAlign::TextStart
        }
        for atom in line {
          let font_px = run_font_px(atom.run, scale)
          let atom_width = measure_slice(
            atom.text,
            0,
            atom.text.char_length(),
            font_px,
          )
          let frame_width = if single_run {
            max_width
          } else {
            (line_right - cursor_x).max(atom_width + 1.0)
          }
          draw_text_in_rect(
            ctx,
            atom.text,
            @core.Rect::new(
              x=if single_run { line_left } else { cursor_x },
              y=cursor_y,
              width=frame_width,
              height~,
            ),
            font_px,
            text_color(Some(atom.run)),
            align,
            Some(atom.run),
          )
          if atom.run.underline && atom.text != "" {
            @views.fill_rect(
              ctx,
              @core.Rect::new(
                x=cursor_x,
                y=cursor_y + font_px * 1.02,
                width=atom_width.max(1.0),
                height=(font_px * 0.06).max(1.0),
              ),
              text_color(Some(atom.run)),
            )
          }
          cursor_x = cursor_x + atom_width
        }
        cursor_y = cursor_y + height
        if cursor_y > rect.max_y() {
          break
        }
      }
      if cursor_y > rect.max_y() {
        break
      }
    }
    @views.pop_clip(ctx)
  }
}

///|
fn draw_shape_text(
  ctx : @views.PaintContext,
  shape : @engine.MoShape,
  rect : @core.Rect,
  scale : Double,
) -> Unit {
  draw_paragraphs_in_rect(ctx, shape.paragraphs, rect, scale, 2.0)
}

///|
fn unsupported_label(kind : @engine.MoShapeKind) -> String {
  match kind {
    @engine.Unsupported(label) => "暂未渲染：" + label
    @engine.Image => "图片不可用"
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
    @engine.Table =>
      match shape.table {
        Some(table) => draw_table(ctx, table, rect, scale)
        None => draw_placeholder(ctx, "表格数据缺失", rect)
      }
    @engine.Chart =>
      match shape.chart {
        Some(chart) => draw_chart(ctx, chart, rect)
        None => draw_placeholder(ctx, "图表数据缺失", rect)
      }
    @engine.Image =>
      match shape.image {
        Some(image) =>
          match image.diagnostic {
            Some(message) =>
              draw_placeholder(ctx, "图片未渲染：" + message, rect)
            None => {
              let source = "data:" +
                image.mime +
                ";base64," +
                @base64.encode(image.bytes)
              let src_rect = if (
                  image.crop_left == 0.0 &&
                  image.crop_top == 0.0 &&
                  image.crop_right == 0.0 &&
                  image.crop_bottom == 0.0
                ) ||
                image.width_px <= 0 ||
                image.height_px <= 0 {
                None
              } else {
                let left = image.crop_left / 100.0
                let top = image.crop_top / 100.0
                let right = image.crop_right / 100.0
                let bottom = image.crop_bottom / 100.0
                Some(
                  @core.Rect::new(
                    x=image.width_px.to_double() * left,
                    y=image.height_px.to_double() * top,
                    width=image.width_px.to_double() * (1.0 - left - right),
                    height=image.height_px.to_double() * (1.0 - top - bottom),
                  ),
                )
              }
              @views.draw_image(
                ctx,
                @core.ImageRun::new(
                  source,
                  rect,
                  src_rect~,
                  fit=@core.ImageFit::Stretch,
                ),
              )
              match shape.line {
                Some(line) => {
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
                None => ()
              }
            }
          }
        None => draw_placeholder(ctx, "图片缺少 media part", rect)
      }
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
fn slide_page_rect(
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
  margin : Double,
) -> @core.Rect {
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
fn preview_offset(
  direction : @engine.MoTransitionDirection,
  rect : @core.Rect,
  progress : Double,
) -> (Double, Double) {
  let remaining = (1.0 - progress).max(0.0)
  match direction {
    @engine.Left => (-rect.size.width * 0.22 * remaining, 0.0)
    @engine.Right => (rect.size.width * 0.22 * remaining, 0.0)
    @engine.Up => (0.0, -rect.size.height * 0.22 * remaining)
    @engine.Down => (0.0, rect.size.height * 0.22 * remaining)
  }
}

///|
fn wipe_rect(
  direction : @engine.MoTransitionDirection,
  rect : @core.Rect,
  progress : Double,
) -> @core.Rect {
  let p = progress.clamp(min=0.0, max=1.0)
  match direction {
    @engine.Left =>
      @core.Rect::new(
        x=rect.origin.x,
        y=rect.origin.y,
        width=rect.size.width * p,
        height=rect.size.height,
      )
    @engine.Right =>
      @core.Rect::new(
        x=rect.max_x() - rect.size.width * p,
        y=rect.origin.y,
        width=rect.size.width * p,
        height=rect.size.height,
      )
    @engine.Up =>
      @core.Rect::new(
        x=rect.origin.x,
        y=rect.origin.y,
        width=rect.size.width,
        height=rect.size.height * p,
      )
    @engine.Down =>
      @core.Rect::new(
        x=rect.origin.x,
        y=rect.max_y() - rect.size.height * p,
        width=rect.size.width,
        height=rect.size.height * p,
      )
  }
}

///|
fn shape_first_animation(
  slide : @engine.MoSlide,
  shape_id : Int32,
) -> @engine.MoAnimation? {
  let mut found : @engine.MoAnimation? = None
  for animation in slide.animations {
    if animation.target_shape_id == shape_id {
      match found {
        Some(current) =>
          if animation.step < current.step {
            found = Some(animation)
          }
        None => found = Some(animation)
      }
    }
  }
  found
}

///|
fn draw_shape_preview(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  shape : @engine.MoShape,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
  step : Int32,
  progress : Double,
) -> Unit {
  let animation = match shape_first_animation(slide, shape.id) {
    Some(animation) => animation
    None => return draw_shape(ctx, shape, scale, origin_x, origin_y)
  }
  let p = progress.clamp(min=0.0, max=1.0)
  if animation.step > step {
    return ()
  }
  if animation.step < step {
    return draw_shape(ctx, shape, scale, origin_x, origin_y)
  }
  if p <= 0.0 {
    return ()
  }
  let rect = shape_px_rect(shape, scale, origin_x, origin_y)
  match animation.effect {
    @engine.Fade => {
      @views.push_opacity(ctx, p)
      draw_shape(ctx, shape, scale, origin_x, origin_y)
      @views.pop_opacity(ctx)
    }
    @engine.Appear =>
      if p >= 0.5 {
        draw_shape(ctx, shape, scale, origin_x, origin_y)
      }
    @engine.FlyIn(direction) => {
      let (dx, dy) = preview_offset(direction, rect, p)
      @views.push_opacity(ctx, p)
      @views.push_transform(ctx, {
        a: 1.0,
        b: 0.0,
        c: 0.0,
        d: 1.0,
        tx: dx,
        ty: dy,
      })
      draw_shape(ctx, shape, scale, origin_x, origin_y)
      @views.pop_transform(ctx)
      @views.pop_opacity(ctx)
    }
    @engine.Wipe(direction) => {
      @views.push_clip(ctx, wipe_rect(direction, rect, p))
      draw_shape(ctx, shape, scale, origin_x, origin_y)
      @views.pop_clip(ctx)
    }
    @engine.Unsupported(_) => {
      @views.push_opacity(ctx, p)
      draw_shape(ctx, shape, scale, origin_x, origin_y)
      @views.pop_opacity(ctx)
    }
  }
}

///|
fn draw_slide_content(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  page : @core.Rect,
  scale : Double,
  preview : Bool,
  step : Int32,
  progress : Double,
) -> Unit {
  @views.push_clip(ctx, page)
  @views.fill_rect(ctx, page, slide_background(slide))
  for shape in slide.shapes {
    if preview {
      draw_shape_preview(
        ctx,
        slide,
        shape,
        scale,
        page.origin.x,
        page.origin.y,
        step,
        progress,
      )
    } else {
      draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
    }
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
  let page = slide_page_rect(slide_width_emu, slide_height_emu, frame, margin)
  let scale = fit_scale(slide_width_emu, slide_height_emu, frame, margin)
  draw_slide_content(ctx, slide, page, scale, false, 0, 1.0)
}

///|
/// Draw the editor animation preview. Steps with index below `step` are fully
/// visible, the `step`-th animation uses `progress` (0..1) for a visible
/// Fade/FlyIn/Wipe transition, and later steps stay hidden. Non-animated
/// shapes are always visible. Paint-only: the document is never mutated.
pub fn draw_slide_preview(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
  step : Int32,
  progress : Double,
) -> Unit {
  let margin = 28.0
  let page = slide_page_rect(slide_width_emu, slide_height_emu, frame, margin)
  let scale = fit_scale(slide_width_emu, slide_height_emu, frame, margin)
  draw_slide_content(ctx, slide, page, scale, true, step, progress)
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

///|
/// Presentation page rectangle. Unlike the editor canvas this has no page
/// margin: the slide is fit to the frame by its aspect ratio and the remaining
/// area is the app's dark letterbox.
pub fn presentation_page_rect(
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  frame : @core.Rect,
) -> @core.Rect {
  let scale = fit_scale(slide_width_emu, slide_height_emu, frame, 0.0)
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
fn draw_full_slide(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  page : @core.Rect,
  scale : Double,
) -> Unit {
  @views.push_clip(ctx, page)
  @views.fill_rect(ctx, page, slide_background(slide))
  for shape in slide.shapes {
    draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
  }
  @views.pop_clip(ctx)
}

///|
fn present_shape_cue(
  cues : Array[MoPresentationCue],
  shape_id : Int32,
) -> Int32? {
  let mut index = 0
  while index < cues.length() {
    for animation in cues[index].animations {
      if animation.target_shape_id == shape_id {
        return Some(index)
      }
    }
    index = index + 1
  }
  None
}

///|
fn present_animation_progress(
  state : MoPresentationState,
  animation : @engine.MoAnimation,
) -> Double {
  let start = state.running_start_ms +
    presentation_int32_max(animation.delay_ms).to_double()
  let duration = presentation_int32_max(animation.duration_ms).to_double()
  if state.elapsed_ms < start {
    return 0.0
  }
  if duration <= 0.0 {
    return 1.0
  }
  ((state.elapsed_ms - start) / duration).clamp(min=0.0, max=1.0)
}

///|
fn present_shape_effect(
  state : MoPresentationState,
  cue_index : Int32,
  shape_id : Int32,
) -> (@engine.MoAnimEffect, Double)? {
  let cue = state.cues[cue_index]
  let mut effect : @engine.MoAnimEffect? = None
  let mut progress = 0.0
  for animation in cue.animations {
    if animation.target_shape_id == shape_id {
      let value = present_animation_progress(state, animation)
      if effect is None {
        effect = Some(animation.effect)
      }
      if value > progress {
        progress = value
      }
    }
  }
  match effect {
    Some(effect) => Some((effect, progress))
    None => None
  }
}

///|
fn draw_present_shape(
  ctx : @views.PaintContext,
  shape : @engine.MoShape,
  scale : Double,
  page : @core.Rect,
  effect : @engine.MoAnimEffect,
  progress : Double,
) -> Unit {
  let p = progress.clamp(min=0.0, max=1.0)
  if p <= 0.0 {
    return ()
  }
  let rect = shape_px_rect(shape, scale, page.origin.x, page.origin.y)
  match effect {
    @engine.Fade => {
      @views.push_opacity(ctx, p)
      draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
      @views.pop_opacity(ctx)
    }
    @engine.Appear =>
      draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
    @engine.FlyIn(direction) => {
      let (dx, dy) = preview_offset(direction, rect, p)
      @views.push_opacity(ctx, p)
      @views.push_transform(ctx, {
        a: 1.0,
        b: 0.0,
        c: 0.0,
        d: 1.0,
        tx: dx,
        ty: dy,
      })
      draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
      @views.pop_transform(ctx)
      @views.pop_opacity(ctx)
    }
    @engine.Wipe(direction) => {
      @views.push_clip(ctx, wipe_rect(direction, rect, p))
      draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
      @views.pop_clip(ctx)
    }
    @engine.Unsupported(_) =>
      draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
  }
}

///|
fn draw_present_slide(
  ctx : @views.PaintContext,
  slide : @engine.MoSlide,
  page : @core.Rect,
  scale : Double,
  state : MoPresentationState,
) -> Unit {
  @views.push_clip(ctx, page)
  @views.fill_rect(ctx, page, slide_background(slide))
  for shape in slide.shapes {
    let cue_index = match present_shape_cue(state.cues, shape.id) {
      Some(index) => index
      None => {
        draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
        continue
      }
    }
    if cue_index < state.current_step {
      draw_shape(ctx, shape, scale, page.origin.x, page.origin.y)
    } else if cue_index == state.current_step &&
      state.running &&
      state.running_cue == cue_index {
      match present_shape_effect(state, cue_index, shape.id) {
        Some((effect, progress)) =>
          draw_present_shape(ctx, shape, scale, page, effect, progress)
        None => ()
      }
    }
  }
  @views.pop_clip(ctx)
}

///|
fn presentation_offset(
  direction : @engine.MoTransitionDirection,
  page : @core.Rect,
  progress : Double,
  entering : Bool,
) -> (Double, Double) {
  let p = progress.clamp(min=0.0, max=1.0)
  let remaining = if entering { 1.0 - p } else { -p }
  match direction {
    @engine.Left => (page.size.width * remaining, 0.0)
    @engine.Right => (-page.size.width * remaining, 0.0)
    @engine.Up => (0.0, page.size.height * remaining)
    @engine.Down => (0.0, -page.size.height * remaining)
  }
}

///|
fn translate_slide(
  ctx : @views.PaintContext,
  dx : Double,
  dy : Double,
  draw : () -> Unit,
) -> Unit {
  @views.push_transform(ctx, { a: 1.0, b: 0.0, c: 0.0, d: 1.0, tx: dx, ty: dy, })
  draw()
  @views.pop_transform(ctx)
}

///|
fn draw_presentation_transition(
  ctx : @views.PaintContext,
  from_slide : @engine.MoSlide,
  to_slide : @engine.MoSlide,
  page : @core.Rect,
  scale : Double,
  state : MoPresentationState,
) -> Unit {
  let progress = state.transition_progress.clamp(min=0.0, max=1.0)
  match state.transition_kind {
    @engine.MoTransitionKind::Fade => {
      @views.push_opacity(ctx, 1.0 - progress)
      draw_full_slide(ctx, from_slide, page, scale)
      @views.pop_opacity(ctx)
      @views.push_opacity(ctx, progress)
      draw_full_slide(ctx, to_slide, page, scale)
      @views.pop_opacity(ctx)
    }
    @engine.MoTransitionKind::Push => {
      let direction = state.transition_direction_or_left()
      let (out_dx, out_dy) = match direction {
        @engine.Left => (-page.size.width * progress, 0.0)
        @engine.Right => (page.size.width * progress, 0.0)
        @engine.Up => (0.0, -page.size.height * progress)
        @engine.Down => (0.0, page.size.height * progress)
      }
      let (in_dx, in_dy) = presentation_offset(direction, page, progress, true)
      translate_slide(ctx, out_dx, out_dy, () => {
        draw_full_slide(ctx, from_slide, page, scale)
      })
      translate_slide(ctx, in_dx, in_dy, () => {
        draw_full_slide(ctx, to_slide, page, scale)
      })
    }
    @engine.MoTransitionKind::Wipe => {
      draw_full_slide(ctx, from_slide, page, scale)
      let direction = state.transition_direction_or_left()
      @views.push_clip(ctx, wipe_rect(direction, page, progress))
      draw_full_slide(ctx, to_slide, page, scale)
      @views.pop_clip(ctx)
    }
    _ => draw_full_slide(ctx, to_slide, page, scale)
  }
}

///|
/// Draw a full-window presentation frame from DTO-only state. The editor
/// chrome, cursors, selection handles, and inspector are not part of this
/// paint path. During a slide transition both slides are painted with the
/// typed Fade/Push/Wipe effect; entrance steps are grouped by the cue model.
pub fn draw_presentation(
  ctx : @views.PaintContext,
  slides : Array[@engine.MoSlide],
  slide_width_emu : Int64,
  slide_height_emu : Int64,
  state : MoPresentationState,
  frame : @core.Rect,
) -> Unit {
  @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=1.0))
  if !state.active || state.black_screen {
    return ()
  }
  let page = presentation_page_rect(slide_width_emu, slide_height_emu, frame)
  let scale = fit_scale(slide_width_emu, slide_height_emu, frame, 0.0)
  if state.transition_active {
    let from_slide = match slides.get(state.transition_from_slide) {
      Some(slide) => slide
      None => return ()
    }
    let to_slide = match slides.get(state.transition_to_slide) {
      Some(slide) => slide
      None => return ()
    }
    draw_presentation_transition(ctx, from_slide, to_slide, page, scale, state)
    return ()
  }
  let slide = match slides.get(state.current_slide) {
    Some(slide) => slide
    None => return ()
  }
  draw_present_slide(ctx, slide, page, scale, state)
}
