///|
/// MoWrite page-viewport math and canvas paint. Only MoOffice DOCX DTOs cross
/// this package boundary; positioned text and rectangles come from the real
/// `pagelayout` page model.

///|
pub let min_zoom : Double = 0.5

///|
pub let max_zoom : Double = 2.5

///|
pub let page_margin_px : Double = 24.0

///|
#derive(Eq, Debug)
pub struct WritePageViewport {
  width : Double
  height : Double
  scroll_x : Double
  scroll_y : Double
  zoom : Double
}

///|
pub fn WritePageViewport::new(
  width : Double,
  height : Double,
  scroll_x~ : Double = 0.0,
  scroll_y~ : Double = 0.0,
  zoom~ : Double = 1.0,
) -> WritePageViewport {
  {
    width: width.max(1.0),
    height: height.max(1.0),
    scroll_x,
    scroll_y,
    zoom: clamp_zoom(zoom),
  }
}

///|
pub fn clamp_zoom(value : Double) -> Double {
  if value < min_zoom {
    min_zoom
  } else if value > max_zoom {
    max_zoom
  } else {
    value
  }
}

///|
/// Fit the page at 100% zoom, leaving a visible paper margin.
pub fn fit_scale(
  page_width_pt : Double,
  page_height_pt : Double,
  viewport : WritePageViewport,
) -> Double {
  if page_width_pt <= 0.0 || page_height_pt <= 0.0 {
    return 1.0
  }
  let available_width = (viewport.width - page_margin_px * 2.0).max(1.0)
  let available_height = (viewport.height - page_margin_px * 2.0).max(1.0)
  let sx = available_width / page_width_pt
  let sy = available_height / page_height_pt
  if sx < sy {
    sx
  } else {
    sy
  }
}

///|
pub fn page_scale(
  page_width_pt : Double,
  page_height_pt : Double,
  viewport : WritePageViewport,
) -> Double {
  fit_scale(page_width_pt, page_height_pt, viewport) * viewport.zoom
}

///|
pub fn content_size(
  page_width_pt : Double,
  page_height_pt : Double,
  viewport : WritePageViewport,
) -> (Double, Double) {
  let scale = page_scale(page_width_pt, page_height_pt, viewport)
  (
    page_width_pt * scale + page_margin_px * 2.0,
    page_height_pt * scale + page_margin_px * 2.0,
  )
}

///|
pub fn clamp_scroll(
  page_width_pt : Double,
  page_height_pt : Double,
  viewport : WritePageViewport,
) -> (Double, Double) {
  let (content_width, content_height) = content_size(
    page_width_pt, page_height_pt, viewport,
  )
  (
    viewport.scroll_x.clamp(
      min=0.0,
      max=(content_width - viewport.width).max(0.0),
    ),
    viewport.scroll_y.clamp(
      min=0.0,
      max=(content_height - viewport.height).max(0.0),
    ),
  )
}

///|
/// Page rectangle in canvas-local pixels. Zoomed pages larger than the viewport
/// are offset by scroll; smaller pages stay centered.
pub fn page_rect(
  page_width_pt : Double,
  page_height_pt : Double,
  viewport : WritePageViewport,
) -> @core.Rect {
  let scale = page_scale(page_width_pt, page_height_pt, viewport)
  let width = page_width_pt * scale
  let height = page_height_pt * scale
  let x = if width + page_margin_px * 2.0 <= viewport.width {
    (viewport.width - width) / 2.0
  } else {
    page_margin_px - viewport.scroll_x
  }
  let y = if height + page_margin_px * 2.0 <= viewport.height {
    (viewport.height - height) / 2.0
  } else {
    page_margin_px - viewport.scroll_y
  }
  @core.Rect::new(x~, y~, width~, height~)
}

///|
pub fn text_rect(
  text : @engine.MoDocTextItem,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> @core.Rect {
  let size = (text.size_pt * scale).max(1.0)
  @core.Rect::new(
    x=origin_x + text.x_pt * scale,
    y=origin_y + (text.baseline_pt - text.size_pt) * scale,
    width=(text.width_pt * scale).max(2.0),
    height=size * 1.38,
  )
}

///|
#derive(Eq, Debug)
pub struct WriteTextHit {
  paragraph_index : Int32
  run_index : Int32?
}

///|
/// Hit-test the laid-out text run under a canvas-local point. The result keeps
/// both the paragraph and run index so callers can open the run inspector.
pub fn hit_test_text(
  page : @engine.MoDocPage,
  viewport : WritePageViewport,
  x : Double,
  y : Double,
) -> WriteTextHit? {
  let page_rect = page_rect(page.width_pt, page.height_pt, viewport)
  if !page_rect.inflate(1.0).contains(@core.Point::new(x~, y~)) {
    return None
  }
  let scale = page_scale(page.width_pt, page.height_pt, viewport)
  let point = @core.Point::new(x~, y~)
  for item in page.items {
    match item {
      Text(text) =>
        match text.paragraph_index {
          Some(paragraph_index) =>
            if text_rect(text, scale, page_rect.origin.x, page_rect.origin.y)
              .inflate(3.0)
              .contains(point) {
              return Some({ paragraph_index, run_index: text.run_index, })
            }
          None => ()
        }
      _ => ()
    }
  }
  None
}

///|
/// Hit-test the laid-out line under a canvas-local point. Only text runs that
/// mapped back to a source paragraph are selectable.
pub fn hit_test_paragraph(
  page : @engine.MoDocPage,
  viewport : WritePageViewport,
  x : Double,
  y : Double,
) -> Int32? {
  match hit_test_text(page, viewport, x, y) {
    Some(hit) => Some(hit.paragraph_index)
    None => None
  }
}

///|
#derive(Eq, Debug)
pub struct WriteCellHit {
  table_index : Int32
  row : Int32
  column : Int32
}

///|
pub fn WriteCellHit::new(
  table_index : Int32,
  row : Int32,
  column : Int32,
) -> WriteCellHit {
  { table_index, row, column, }
}

///|
/// Hit-test a real table cell. Cells come from `pagelayout` table geometry, so
/// the hit area follows the rendered border rectangle rather than a mock grid.
pub fn hit_test_cell(
  page : @engine.MoDocPage,
  viewport : WritePageViewport,
  x : Double,
  y : Double,
) -> WriteCellHit? {
  let page_rect = page_rect(page.width_pt, page.height_pt, viewport)
  if !page_rect.inflate(1.0).contains(@core.Point::new(x~, y~)) {
    return None
  }
  let scale = page_scale(page.width_pt, page.height_pt, viewport)
  let point = @core.Point::new(x~, y~)
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Table(table) =>
        for cell in table.cells {
          if cell.covered {
            continue
          }
          if cell.rect.w_pt <= 0.0 || cell.rect.h_pt <= 0.0 {
            continue
          }
          let rect = @core.Rect::new(
            x=page_rect.origin.x + cell.rect.x_pt * scale,
            y=page_rect.origin.y + cell.rect.y_pt * scale,
            width=(cell.rect.w_pt * scale).max(1.0),
            height=(cell.rect.h_pt * scale).max(1.0),
          )
          if rect.contains(point) {
            return Some({
              table_index: cell.table_index,
              row: cell.row,
              column: cell.column,
            })
          }
        }
      _ => ()
    }
  }
  None
}

///|
fn color_of(value : @engine.MoDocColor) -> @core.Color {
  @core.Color::rgba(
    r=value.r.to_double() / 255.0,
    g=value.g.to_double() / 255.0,
    b=value.b.to_double() / 255.0,
    a=1.0,
  )
}

///|
fn text_font(text : @engine.MoDocTextItem, size_px : Double) -> @core.FontSpec {
  let family = if text.font_family == "" {
    "Noto Sans CJK SC"
  } else {
    text.font_family
  }
  @core.FontSpec::new(
    families=@core.FontFamilyStack::new([
      @core.FontFamily::Name(family),
      @core.FontFamily::Name("Noto Sans CJK SC"),
      @core.FontFamily::UiSansSerif,
      @core.FontFamily::FangSong,
    ]),
    size=size_px.max(6.0),
    weight=if text.bold { 700 } else { 400 },
    style=if text.italic {
      @core.FontStyle::Italic
    } else {
      @core.FontStyle::Normal
    },
  )
}

///|
fn draw_text_item(
  ctx : @views.PaintContext,
  text : @engine.MoDocTextItem,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> Unit {
  if text.text == "" {
    return
  }
  let rect = text_rect(text, scale, origin_x, origin_y)
  @views.draw_text(
    ctx,
    @core.TextRun::new(
      text=text.text,
      frame=@core.Rect::new(
        x=rect.origin.x,
        y=rect.origin.y,
        width=(rect.size.width + 6.0).max(8.0),
        height=(rect.size.height + 2.0).max(8.0),
      ),
      font=text_font(text, text.size_pt * scale),
      color=color_of(text.color),
      align=@core.TextAlign::TextStart,
    ),
  )
}

///|
fn draw_placeholder(
  ctx : @views.PaintContext,
  rect : @core.Rect,
  label : String,
  zoom : Double,
) -> Unit {
  @views.fill_rect(ctx, rect, @core.Color::rgba(r=0.90, g=0.94, b=0.99, a=1.0))
  @views.stroke_rect(
    ctx,
    rect,
    @core.Color::rgba(r=0.32, g=0.52, b=0.78, a=1.0),
    1.0,
  )
  @views.draw_text(
    ctx,
    @core.TextRun::new(
      text=label,
      frame=@core.Rect::new(
        x=rect.origin.x + 4.0,
        y=rect.origin.y + 2.0,
        width=(rect.size.width - 8.0).max(20.0),
        height=(rect.size.height - 4.0).max(14.0),
      ),
      font=@core.FontSpec::new(
        families=@core.FontFamilyStack::new([
          @core.FontFamily::Name("Noto Sans CJK SC"),
          @core.FontFamily::UiSansSerif,
        ]),
        size=(10.0 * zoom).max(7.0),
      ),
      color=@core.Color::rgba(r=0.22, g=0.38, b=0.58, a=1.0),
      align=@core.TextAlign::TextCenter,
    ),
  )
}

///|
fn draw_image_item(
  ctx : @views.PaintContext,
  image : @engine.MoDocImageItem,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
  zoom : Double,
) -> Unit {
  let rect = @core.Rect::new(
    x=origin_x + image.x_pt * scale,
    y=origin_y + image.y_pt * scale,
    width=(image.w_pt * scale).max(12.0),
    height=(image.h_pt * scale).max(12.0),
  )
  if !image.renderable || image.data.length() == 0 {
    let reason = match image.unsupported_reason {
      Some(message) => message
      None => "图片不可渲染"
    }
    draw_placeholder(ctx, rect, "图片未渲染：" + reason, zoom)
    return
  }
  let source = "data:" + image.mime + ";base64," + @base64.encode(image.data)
  @views.draw_image(
    ctx,
    @core.ImageRun::new(source, rect, fit=@core.ImageFit::Stretch),
  )
}

///|
fn draw_border_side(
  ctx : @views.PaintContext,
  rect : @core.Rect,
  side : @engine.MoDocBorder,
  top : Bool,
  scale : Double,
) -> Unit {
  let thickness = (side.width_pt * scale).max(0.75)
  let target = if top {
    @core.Rect::new(
      x=rect.origin.x,
      y=rect.origin.y,
      width=rect.size.width.max(1.0),
      height=thickness,
    )
  } else {
    @core.Rect::new(
      x=rect.origin.x,
      y=rect.origin.y + rect.size.height - thickness,
      width=rect.size.width.max(1.0),
      height=thickness,
    )
  }
  @views.fill_rect(ctx, target, color_of(side.color))
}

///|
fn draw_vertical_border_side(
  ctx : @views.PaintContext,
  rect : @core.Rect,
  side : @engine.MoDocBorder,
  left : Bool,
  scale : Double,
) -> Unit {
  let thickness = (side.width_pt * scale).max(0.75)
  let target = if left {
    @core.Rect::new(
      x=rect.origin.x,
      y=rect.origin.y,
      width=thickness,
      height=rect.size.height.max(1.0),
    )
  } else {
    @core.Rect::new(
      x=rect.origin.x + rect.size.width - thickness,
      y=rect.origin.y,
      width=thickness,
      height=rect.size.height.max(1.0),
    )
  }
  @views.fill_rect(ctx, target, color_of(side.color))
}

///|
fn draw_table_cell(
  ctx : @views.PaintContext,
  cell : @engine.MoDocTableCell,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> Unit {
  if cell.covered {
    return ()
  }
  if cell.rect.w_pt <= 0.0 || cell.rect.h_pt <= 0.0 {
    return
  }
  let rect = @core.Rect::new(
    x=origin_x + cell.rect.x_pt * scale,
    y=origin_y + cell.rect.y_pt * scale,
    width=(cell.rect.w_pt * scale).max(1.0),
    height=(cell.rect.h_pt * scale).max(1.0),
  )
  match cell.shading {
    Some(color) => @views.fill_rect(ctx, rect, color_of(color))
    None => ()
  }
  match cell.borders.top {
    Some(border) => draw_border_side(ctx, rect, border, true, scale)
    None => ()
  }
  match cell.borders.bottom {
    Some(border) => draw_border_side(ctx, rect, border, false, scale)
    None => ()
  }
  match cell.borders.left {
    Some(border) => draw_vertical_border_side(ctx, rect, border, true, scale)
    None => ()
  }
  match cell.borders.right {
    Some(border) => draw_vertical_border_side(ctx, rect, border, false, scale)
    None => ()
  }
}

///|
fn draw_selected_cell(
  ctx : @views.PaintContext,
  table : @engine.MoDocTableItem,
  selected_cell : WriteCellHit?,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> Unit {
  let selected = match selected_cell {
    Some(value) => value
    None => return ()
  }
  if selected.table_index != table.table_index {
    return ()
  }
  for cell in table.cells {
    if cell.covered {
      continue
    }
    if cell.row != selected.row || cell.column != selected.column {
      continue
    }
    if cell.rect.w_pt <= 0.0 || cell.rect.h_pt <= 0.0 {
      return ()
    }
    let rect = @core.Rect::new(
      x=origin_x + cell.rect.x_pt * scale,
      y=origin_y + cell.rect.y_pt * scale,
      width=(cell.rect.w_pt * scale).max(1.0),
      height=(cell.rect.h_pt * scale).max(1.0),
    )
    @views.fill_rect(
      ctx,
      rect,
      if cell.editable {
        @core.Color::rgba(r=0.98, g=0.76, b=0.24, a=0.24)
      } else {
        @core.Color::rgba(r=0.55, g=0.60, b=0.68, a=0.20)
      },
    )
    @views.stroke_rect(
      ctx,
      rect,
      if cell.editable {
        @core.Color::rgba(r=0.95, g=0.42, b=0.08, a=0.95)
      } else {
        @core.Color::rgba(r=0.35, g=0.40, b=0.48, a=0.85)
      },
      2.0,
    )
  }
}

///|
pub fn draw_page(
  ctx : @views.PaintContext,
  doc : @engine.MoDoc,
  page_index : Int32,
  selected_paragraph : Int32?,
  selected_run : Int32?,
  selected_cell : WriteCellHit?,
  viewport : WritePageViewport,
  frame : @core.Rect,
  find_paragraph~ : Int32? = None,
  find_run_start~ : Int32? = None,
  find_run_end~ : Int32? = None,
) -> Unit {
  @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.86, g=0.89, b=0.93))
  let page = match doc.page_at(page_index) {
    Some(page) => page
    None => return ()
  }
  let scale = page_scale(page.width_pt, page.height_pt, viewport)
  let page_rect = page_rect(page.width_pt, page.height_pt, viewport)
  @views.push_clip(ctx, frame)
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=frame.origin.x + page_rect.origin.x + 7.0,
      y=frame.origin.y + page_rect.origin.y + 7.0,
      width=page_rect.size.width,
      height=page_rect.size.height,
    ),
    @core.Color::rgba(r=0.05, g=0.08, b=0.12, a=0.16),
  )
  let paper = @core.Rect::new(
    x=frame.origin.x + page_rect.origin.x,
    y=frame.origin.y + page_rect.origin.y,
    width=page_rect.size.width,
    height=page_rect.size.height,
  )
  @views.fill_rect(ctx, paper, @core.Color::white())
  let origin_x = paper.origin.x
  let origin_y = paper.origin.y
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Rect(rect) => {
        let target = @core.Rect::new(
          x=origin_x + rect.x_pt * scale,
          y=origin_y + rect.y_pt * scale,
          width=(rect.w_pt * scale).max(1.0),
          height=(rect.h_pt * scale).max(1.0),
        )
        match rect.fill {
          Some(fill) => @views.fill_rect(ctx, target, color_of(fill))
          None => ()
        }
        match rect.stroke {
          Some(stroke) =>
            @views.stroke_rect(
              ctx,
              target,
              color_of(stroke),
              (rect.stroke_w_pt * scale).max(1.0),
            )
          None => ()
        }
      }
      @engine.MoDocPageItem::Image(image) =>
        draw_image_item(ctx, image, scale, origin_x, origin_y, viewport.zoom)
      @engine.MoDocPageItem::Table(table) =>
        for cell in table.cells {
          draw_table_cell(ctx, cell, scale, origin_x, origin_y)
        }
      @engine.MoDocPageItem::Unsupported(item) =>
        draw_placeholder(
          ctx,
          @core.Rect::new(
            x=origin_x + item.x_pt * scale,
            y=origin_y + item.y_pt * scale,
            width=(item.w_pt * scale).max(12.0),
            height=(item.h_pt * scale).max(12.0),
          ),
          item.label,
          viewport.zoom,
        )
      @engine.MoDocPageItem::Text(_) => ()
      @engine.MoDocPageItem::LineBreak(_) => ()
    }
  }
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Table(table) =>
        draw_selected_cell(ctx, table, selected_cell, scale, origin_x, origin_y)
      _ => ()
    }
  }
  match selected_paragraph {
    Some(paragraph_index) =>
      for item in page.items {
        match item {
          @engine.MoDocPageItem::Text(text) =>
            if text.paragraph_index == Some(paragraph_index) {
              let rect = text_rect(text, scale, origin_x, origin_y)
              @views.fill_rect(
                ctx,
                @core.Rect::new(
                  x=rect.origin.x - 2.0,
                  y=rect.origin.y - 1.0,
                  width=rect.size.width + 4.0,
                  height=rect.size.height + 2.0,
                ),
                @core.Color::rgba(r=0.98, g=0.76, b=0.24, a=0.28),
              )
              if selected_run is Some(_) && text.run_index == selected_run {
                @views.stroke_rect(
                  ctx,
                  @core.Rect::new(
                    x=rect.origin.x - 1.0,
                    y=rect.origin.y - 1.0,
                    width=rect.size.width + 2.0,
                    height=rect.size.height + 2.0,
                  ),
                  @core.Color::rgba(r=0.95, g=0.42, b=0.08, a=0.92),
                  2.0,
                )
              }
            }
          _ => ()
        }
      }
    None => ()
  }
  match find_paragraph {
    Some(find_index) =>
      for item in page.items {
        match item {
          @engine.MoDocPageItem::Text(text) =>
            if text.paragraph_index == Some(find_index) &&
              (match (find_run_start, find_run_end, text.run_index) {
                (Some(start), Some(end), Some(run)) if start >= 0 && end >= 0 =>
                  run >= start && run <= end
                _ => true
              }) {
              let rect = text_rect(text, scale, origin_x, origin_y)
              let highlight = @core.Rect::new(
                x=rect.origin.x - 3.0,
                y=rect.origin.y - 2.0,
                width=rect.size.width + 6.0,
                height=rect.size.height + 4.0,
              )
              @views.fill_rect(
                ctx,
                highlight,
                @core.Color::rgba(r=0.13, g=0.55, b=0.88, a=0.32),
              )
              @views.stroke_rect(
                ctx,
                highlight,
                @core.Color::rgba(r=0.05, g=0.38, b=0.72, a=0.95),
                2.0,
              )
            }
          _ => ()
        }
      }
    None => ()
  }
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Text(text) =>
        draw_text_item(ctx, text, scale, origin_x, origin_y)
      @engine.MoDocPageItem::LineBreak(line) =>
        @views.fill_rect(
          ctx,
          @core.Rect::new(
            x=origin_x + line.x_pt * scale,
            y=origin_y + line.baseline_pt * scale,
            width=(line.width_pt * scale).max(2.0),
            height=1.0,
          ),
          @core.Color::rgba(r=0.65, g=0.70, b=0.76, a=1.0),
        )
      _ => ()
    }
  }
  @views.stroke_rect(
    ctx,
    paper,
    @core.Color::rgba(r=0.64, g=0.68, b=0.74, a=1.0),
    1.0,
  )
  @views.pop_clip(ctx)
}
