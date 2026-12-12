///|
/// MoSheet virtual grid math and paint. Only MoOffice DTOs cross this package
/// boundary; one canvas paints the entire visible range.

///|
pub let header_width_px : Double = 54.0

///|
pub let header_height_px : Double = 26.0

///|
pub let base_row_height_px : Double = 24.0

///|
pub let base_col_width_px : Double = 104.0

///|
pub let min_zoom : Double = 0.5

///|
pub let max_zoom : Double = 2.5

///|
#derive(Eq, Debug)
pub struct GridViewport {
  width : Double
  height : Double
  scroll_x : Double
  scroll_y : Double
  zoom : Double
}

///|
pub fn GridViewport::new(
  width : Double,
  height : Double,
  scroll_x~ : Double = 0.0,
  scroll_y~ : Double = 0.0,
  zoom~ : Double = 1.0,
) -> GridViewport {
  { width, height, scroll_x, scroll_y, zoom: clamp_zoom(zoom), }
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
pub fn row_height(viewport : GridViewport) -> Double {
  base_row_height_px * viewport.zoom
}

///|
pub fn col_width(viewport : GridViewport) -> Double {
  base_col_width_px * viewport.zoom
}

///|
pub fn content_width(viewport : GridViewport) -> Double {
  (viewport.width - header_width_px).max(1.0)
}

///|
pub fn content_height(viewport : GridViewport) -> Double {
  (viewport.height - header_height_px).max(1.0)
}

///|
/// Cell frame in canvas-local coordinates. Row/column are 1-based.
pub fn cell_rect(
  viewport : GridViewport,
  row : Int32,
  col : Int32,
) -> @core.Rect {
  let x = header_width_px +
    (col - 1).to_double() * col_width(viewport) -
    viewport.scroll_x
  let y = header_height_px +
    (row - 1).to_double() * row_height(viewport) -
    viewport.scroll_y
  @core.Rect::new(
    x~,
    y~,
    width=col_width(viewport),
    height=row_height(viewport),
  )
}

///|
pub fn hit_test_cell(
  viewport : GridViewport,
  row_count : Int32,
  col_count : Int32,
  x : Double,
  y : Double,
) -> @engine.MoCellAddress? {
  if x < header_width_px ||
    y < header_height_px ||
    x >= viewport.width ||
    y >= viewport.height {
    return None
  }
  let col = ((x - header_width_px + viewport.scroll_x) / col_width(viewport)).to_int() +
    1
  let row = ((y - header_height_px + viewport.scroll_y) / row_height(viewport)).to_int() +
    1
  if row < 1 || row > row_count || col < 1 || col > col_count {
    return None
  }
  Some({ row, col, })
}

///|
/// Returns `(first_row, last_row, first_col, last_col)`, inclusive.
pub fn visible_range(
  viewport : GridViewport,
  row_count : Int32,
  col_count : Int32,
) -> (Int32, Int32, Int32, Int32) {
  let rh = row_height(viewport)
  let cw = col_width(viewport)
  let first_row = (viewport.scroll_y / rh).to_int() + 1
  let last_row = ((viewport.scroll_y + content_height(viewport)) / rh).to_int() +
    2
  let first_col = (viewport.scroll_x / cw).to_int() + 1
  let last_col = ((viewport.scroll_x + content_width(viewport)) / cw).to_int() +
    2
  let first_row = clamp_i32(first_row, 1, row_count)
  let last_row = clamp_i32(last_row, 1, row_count)
  let first_col = clamp_i32(first_col, 1, col_count)
  let last_col = clamp_i32(last_col, 1, col_count)
  (first_row, last_row, first_col, last_col)
}

///|
pub fn clamp_i32(value : Int32, minimum : Int32, maximum : Int32) -> Int32 {
  if value < minimum {
    minimum
  } else if value > maximum {
    maximum
  } else {
    value
  }
}

///|
pub fn move_address(
  address : @engine.MoCellAddress,
  delta_row : Int32,
  delta_col : Int32,
  row_count : Int32,
  col_count : Int32,
) -> @engine.MoCellAddress {
  {
    row: clamp_i32(address.row + delta_row, 1, row_count),
    col: clamp_i32(address.col + delta_col, 1, col_count),
  }
}

///|
/// Scroll offsets that keep the active cell visible.
pub fn ensure_visible(
  viewport : GridViewport,
  row : Int32,
  col : Int32,
  row_count : Int32,
  col_count : Int32,
) -> (Double, Double) {
  let rh = row_height(viewport)
  let cw = col_width(viewport)
  let mut scroll_y = viewport.scroll_y
  let row_top = (row - 1).to_double() * rh
  let row_bottom = row_top + rh
  if row_top < scroll_y {
    scroll_y = row_top
  } else if row_bottom > scroll_y + content_height(viewport) {
    scroll_y = row_bottom - content_height(viewport)
  }
  let mut scroll_x = viewport.scroll_x
  let col_left = (col - 1).to_double() * cw
  let col_right = col_left + cw
  if col_left < scroll_x {
    scroll_x = col_left
  } else if col_right > scroll_x + content_width(viewport) {
    scroll_x = col_right - content_width(viewport)
  }
  let max_scroll_x = (col_count.to_double() * cw - content_width(viewport)).max(
    0.0,
  )
  let max_scroll_y = (row_count.to_double() * rh - content_height(viewport)).max(
    0.0,
  )
  (
    scroll_x.clamp(min=0.0, max=max_scroll_x),
    scroll_y.clamp(min=0.0, max=max_scroll_y),
  )
}

///|
pub fn clamp_scroll(
  viewport : GridViewport,
  row_count : Int32,
  col_count : Int32,
) -> (Double, Double) {
  let max_scroll_x = (col_count.to_double() * col_width(viewport) -
  content_width(viewport)).max(0.0)
  let max_scroll_y = (row_count.to_double() * row_height(viewport) -
  content_height(viewport)).max(0.0)
  (
    viewport.scroll_x.clamp(min=0.0, max=max_scroll_x),
    viewport.scroll_y.clamp(min=0.0, max=max_scroll_y),
  )
}

///|
fn hex_digit(char : Char) -> Int32 {
  if char >= '0' && char <= '9' {
    char.to_int() - '0'.to_int()
  } else if char >= 'a' && char <= 'f' {
    char.to_int() - 'a'.to_int() + 10
  } else if char >= 'A' && char <= 'F' {
    char.to_int() - 'A'.to_int() + 10
  } else {
    0
  }
}

///|
pub fn style_fill(hex : String) -> @core.Color? {
  let raw = if hex.has_prefix("#") { hex[1:].to_owned() } else { hex }
  let text = if raw.length() == 8 { raw[2:].to_owned() } else { raw }
  if text.length() != 6 {
    return None
  }
  let red = hex_digit(text.get_char(0).unwrap()) * 16 +
    hex_digit(text.get_char(1).unwrap())
  let green = hex_digit(text.get_char(2).unwrap()) * 16 +
    hex_digit(text.get_char(3).unwrap())
  let blue = hex_digit(text.get_char(4).unwrap()) * 16 +
    hex_digit(text.get_char(5).unwrap())
  Some(
    @core.Color::rgba(
      r=red.to_double() / 255.0,
      g=green.to_double() / 255.0,
      b=blue.to_double() / 255.0,
    ),
  )
}

///|
fn draw_grid_line(
  ctx : @views.PaintContext,
  x : Double,
  y : Double,
  width : Double,
  height : Double,
) -> Unit {
  @views.fill_rect(
    ctx,
    @core.Rect::new(x~, y~, width~, height~),
    @core.Color::rgba(r=0.88, g=0.90, b=0.93),
  )
}

///|
fn draw_cell_text(
  ctx : @views.PaintContext,
  cell : @engine.MoCell,
  rect : @core.Rect,
  zoom : Double,
) -> Unit {
  if cell.display == "" {
    return
  }
  let size = (13.0 * zoom).max(9.0)
  let weight = if cell.style.bold { 700 } else { 400 }
  let font = @core.FontSpec::new(
    families=@core.FontFamilyStack::new([
      @core.FontFamily::Name("Noto Sans CJK SC"),
      @core.FontFamily::UiSansSerif,
      @core.FontFamily::FangSong,
    ]),
    size~,
    weight~,
  )
  let color = if cell.kind == @engine.ErrorCell {
    @core.Color::rgba(r=0.82, g=0.16, b=0.16)
  } else if cell.kind == @engine.Formula {
    @core.Color::rgba(r=0.10, g=0.34, b=0.62)
  } else {
    @core.Color::rgba(r=0.12, g=0.15, b=0.20)
  }
  @views.draw_text(
    ctx,
    @core.TextRun::new(
      text=cell.display,
      frame=@core.Rect::new(
        x=rect.origin.x + 5.0 * zoom,
        y=rect.origin.y + 4.0 * zoom,
        width=(rect.size.width - 8.0 * zoom).max(1.0),
        height=(rect.size.height - 6.0 * zoom).max(1.0),
      ),
      font~,
      color~,
      align=@core.TextAlign::TextStart,
    ),
  )
}

///|
fn draw_headers(
  ctx : @views.PaintContext,
  viewport : GridViewport,
  frame : @core.Rect,
  first_row : Int32,
  last_row : Int32,
  first_col : Int32,
  last_col : Int32,
) -> Unit {
  let header_bg = @core.Color::rgba(r=0.94, g=0.96, b=0.98)
  let header_fg = @core.Color::rgba(r=0.31, g=0.37, b=0.45)
  let font = @core.FontSpec::new(
    families=@core.FontFamilyStack::new([
      @core.FontFamily::Name("Noto Sans CJK SC"),
      @core.FontFamily::UiSansSerif,
      @core.FontFamily::FangSong,
    ]),
    size=(11.0 * viewport.zoom).max(8.0),
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=frame.origin.x,
      y=frame.origin.y,
      width=header_width_px,
      height=header_height_px,
    ),
    header_bg,
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=frame.origin.x,
      y=frame.origin.y,
      width=viewport.width,
      height=header_height_px,
    ),
    header_bg,
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=frame.origin.x,
      y=frame.origin.y,
      width=header_width_px,
      height=viewport.height,
    ),
    header_bg,
  )
  let mut col = first_col
  while col <= last_col {
    let rect = cell_rect(viewport, 1, col)
    let x = frame.origin.x + rect.origin.x
    if x >= frame.origin.x + header_width_px - 1.0 &&
      x < frame.origin.x + viewport.width {
      @views.draw_text(
        ctx,
        @core.TextRun::new(
          text=@engine.MoCellAddress::new(1, col)
            .ref_name()
            .replace_all(old="1", new=""),
          frame=@core.Rect::new(
            x~,
            y=frame.origin.y + 3.0,
            width=rect.size.width,
            height=header_height_px - 4.0,
          ),
          font~,
          color=header_fg,
          align=@core.TextAlign::TextCenter,
        ),
      )
    }
    col = col + 1
  }
  let mut row = first_row
  while row <= last_row {
    let rect = cell_rect(viewport, row, 1)
    let y = frame.origin.y + rect.origin.y
    if y >= frame.origin.y + header_height_px - 1.0 &&
      y < frame.origin.y + viewport.height {
      @views.draw_text(
        ctx,
        @core.TextRun::new(
          text=row.to_string(),
          frame=@core.Rect::new(
            x=frame.origin.x + 2.0,
            y~,
            width=header_width_px - 4.0,
            height=rect.size.height,
          ),
          font~,
          color=header_fg,
          align=@core.TextAlign::TextEnd,
        ),
      )
    }
    row = row + 1
  }
}

///|
pub fn draw_sheet(
  ctx : @views.PaintContext,
  workbook : @engine.MoWorkbook,
  sheet_index : Int32,
  active_row : Int32,
  active_col : Int32,
  viewport : GridViewport,
  frame : @core.Rect,
) -> Unit {
  @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.985, g=0.99, b=1.0))
  let sheet = workbook.sheet_at(sheet_index) catch { _ => return () }
  let content = @core.Rect::new(
    x=frame.origin.x + header_width_px,
    y=frame.origin.y + header_height_px,
    width=content_width(viewport),
    height=content_height(viewport),
  )
  @views.push_clip(ctx, content)
  @views.fill_rect(ctx, content, @core.Color::white())
  let (first_row, last_row, first_col, last_col) = visible_range(
    viewport,
    sheet.row_count,
    sheet.col_count,
  )
  let mut row = first_row
  while row <= last_row {
    let mut col = first_col
    while col <= last_col {
      let cell_local = cell_rect(viewport, row, col)
      let rect = @core.Rect::new(
        x=frame.origin.x + cell_local.origin.x,
        y=frame.origin.y + cell_local.origin.y,
        width=cell_local.size.width,
        height=cell_local.size.height,
      )
      match sheet.cell(row, col) {
        Some(cell) => {
          match cell.style.fill_hex {
            Some(hex) =>
              match style_fill(hex) {
                Some(fill) => @views.fill_rect(ctx, rect, fill)
                None => ()
              }
            None => ()
          }
          draw_cell_text(ctx, cell, rect, viewport.zoom)
        }
        None => ()
      }
      draw_grid_line(
        ctx,
        rect.origin.x + rect.size.width,
        rect.origin.y,
        1.0,
        rect.size.height,
      )
      draw_grid_line(
        ctx,
        rect.origin.x,
        rect.origin.y + rect.size.height,
        rect.size.width,
        1.0,
      )
      col = col + 1
    }
    row = row + 1
  }
  @views.pop_clip(ctx)
  let selected = cell_rect(viewport, active_row, active_col)
  let selected_rect = @core.Rect::new(
    x=frame.origin.x + selected.origin.x,
    y=frame.origin.y + selected.origin.y,
    width=selected.size.width,
    height=selected.size.height,
  )
  @views.stroke_rect(
    ctx,
    selected_rect,
    @core.Color::rgba(r=0.10, g=0.48, b=0.91),
    2.5,
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=selected_rect.origin.x + selected_rect.size.width - 7.0,
      y=selected_rect.origin.y + selected_rect.size.height - 7.0,
      width=7.0,
      height=7.0,
    ),
    @core.Color::rgba(r=0.10, g=0.48, b=0.91),
  )
  draw_headers(ctx, viewport, frame, first_row, last_row, first_col, last_col)
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=frame.origin.x,
      y=frame.origin.y + header_height_px - 1.0,
      width=viewport.width,
      height=1.0,
    ),
    @core.Color::rgba(r=0.78, g=0.82, b=0.88),
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=frame.origin.x + header_width_px - 1.0,
      y=frame.origin.y,
      width=1.0,
      height=viewport.height,
    ),
    @core.Color::rgba(r=0.78, g=0.82, b=0.88),
  )
}
