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
/// The 24 px default row baseline is also the minimum at 1x zoom. A smaller
/// floor lets Noto Sans CJK line metrics exceed the row before text padding.
pub let min_row_px : Double = 24.0

///|
pub let max_row_px : Double = 500.0

///|
pub let min_col_px : Double = 20.0

///|
pub let max_col_px : Double = 500.0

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
#derive(Eq, Debug)
pub(all) enum SheetResizeKind {
  SheetRowResize
  SheetColResize
}

///|
#derive(Eq, Debug)
pub(all) struct SheetResizeHit {
  kind : SheetResizeKind
  index : Int32
}

///|
/// Sparse, zoom-aware sheet metrics. Explicit row heights (points) and column
/// widths (Excel character units) are converted to pixels once per draw or
/// pointer event; the default path stays O(1) for million-row worksheets.
pub struct SheetMetrics {
  priv row_count : Int32
  priv col_count : Int32
  priv default_row_px : Double
  priv default_col_px : Double
  priv row_entries : Array[(Int32, Double)]
  priv col_entries : Array[(Int32, Double)]
  priv row_delta_prefix : Array[Double]
  priv col_delta_prefix : Array[Double]
}

///|
fn clamp_px(value : Double, minimum : Double, maximum : Double) -> Double {
  value.clamp(min=minimum, max=maximum)
}

///|
fn row_px_at(height_pt : Double, zoom : Double) -> Double {
  clamp_px(height_pt * 4.0 / 3.0 * zoom, min_row_px * zoom, max_row_px)
}

///|
fn col_px_at(width_chars : Double, zoom : Double) -> Double {
  clamp_px(width_chars * 8.0 * zoom, min_col_px, max_col_px)
}

///|
fn text_frame_min_height(font_size : Double) -> Double {
  font_size * 1.5
}

///|
fn sorted_dimension_entries(
  values : Map[Int32, Double],
  zoom : Double,
  row : Bool,
) -> Array[(Int32, Double)] {
  let entries : Array[(Int32, Double)] = []
  for index, value in values {
    entries.push(
      (index, if row { row_px_at(value, zoom) } else { col_px_at(value, zoom) }),
    )
  }
  entries.sort_by((a, b) => a.0.compare(b.0))
  entries
}

///|
fn delta_prefix(
  entries : Array[(Int32, Double)],
  default_px : Double,
) -> Array[Double] {
  let result : Array[Double] = []
  let mut total = 0.0
  for entry in entries {
    let (_, value) = entry
    result.push(total)
    total = total + value - default_px
  }
  result
}

///|
pub fn SheetMetrics::new(
  sheet : @engine.MoSheet,
  zoom : Double,
) -> SheetMetrics {
  let zoom = clamp_zoom(zoom)
  let default_row_px = row_px_at(sheet.default_row_height_pt, zoom)
  let default_col_px = col_px_at(sheet.default_col_width_chars, zoom)
  let row_entries = sorted_dimension_entries(sheet.row_heights, zoom, true)
  let col_entries = sorted_dimension_entries(sheet.col_widths, zoom, false)
  {
    row_count: sheet.row_count,
    col_count: sheet.col_count,
    default_row_px,
    default_col_px,
    row_entries,
    col_entries,
    row_delta_prefix: delta_prefix(row_entries, default_row_px),
    col_delta_prefix: delta_prefix(col_entries, default_col_px),
  }
}

///|
pub fn SheetMetrics::default_row_height(self : SheetMetrics) -> Double {
  self.default_row_px
}

///|
pub fn SheetMetrics::default_col_width(self : SheetMetrics) -> Double {
  self.default_col_px
}

///|
fn entry_px(
  entries : Array[(Int32, Double)],
  index : Int32,
  default_px : Double,
) -> Double {
  for entry in entries {
    let (entry_index, value) = entry
    if entry_index == index {
      return value
    }
    if entry_index > index {
      break
    }
  }
  default_px
}

///|
fn offset_before(
  entries : Array[(Int32, Double)],
  deltas : Array[Double],
  index : Int32,
  default_px : Double,
) -> Double {
  let mut delta = 0.0
  for i, entry in entries {
    let (entry_index, value) = entry
    if entry_index < index {
      delta = deltas[i] + value - default_px
    } else {
      break
    }
  }
  (index - 1).to_double() * default_px + delta
}

///|
pub fn SheetMetrics::row_height(self : SheetMetrics, row : Int32) -> Double {
  entry_px(self.row_entries, row, self.default_row_px)
}

///|
pub fn SheetMetrics::col_width(self : SheetMetrics, col : Int32) -> Double {
  entry_px(self.col_entries, col, self.default_col_px)
}

///|
pub fn SheetMetrics::row_top(self : SheetMetrics, row : Int32) -> Double {
  offset_before(
    self.row_entries,
    self.row_delta_prefix,
    row,
    self.default_row_px,
  )
}

///|
pub fn SheetMetrics::col_left(self : SheetMetrics, col : Int32) -> Double {
  offset_before(
    self.col_entries,
    self.col_delta_prefix,
    col,
    self.default_col_px,
  )
}

///|
pub fn SheetMetrics::row_at(self : SheetMetrics, offset : Double) -> Int32 {
  if offset <= 0.0 || self.row_count <= 0 {
    return 1
  }
  let mut low = 1
  let mut high = self.row_count
  while low < high {
    let middle = low + (high - low + 1) / 2
    if self.row_top(middle) <= offset {
      low = middle
    } else {
      high = middle - 1
    }
  }
  low
}

///|
pub fn SheetMetrics::col_at(self : SheetMetrics, offset : Double) -> Int32 {
  if offset <= 0.0 || self.col_count <= 0 {
    return 1
  }
  let mut low = 1
  let mut high = self.col_count
  while low < high {
    let middle = low + (high - low + 1) / 2
    if self.col_left(middle) <= offset {
      low = middle
    } else {
      high = middle - 1
    }
  }
  low
}

///|
pub fn SheetMetrics::total_height(self : SheetMetrics) -> Double {
  self.row_top(self.row_count + 1)
}

///|
pub fn SheetMetrics::total_width(self : SheetMetrics) -> Double {
  self.col_left(self.col_count + 1)
}

///|
pub fn range_bounds(
  anchor_row : Int32,
  anchor_col : Int32,
  active_row : Int32,
  active_col : Int32,
) -> (Int32, Int32, Int32, Int32) {
  (
    if anchor_row < active_row {
      anchor_row
    } else {
      active_row
    },
    if anchor_col < active_col {
      anchor_col
    } else {
      active_col
    },
    if anchor_row > active_row {
      anchor_row
    } else {
      active_row
    },
    if anchor_col > active_col {
      anchor_col
    } else {
      active_col
    },
  )
}

///|
pub fn range_address(
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> String {
  let start = @engine.MoCellAddress::new(first_row, first_col).ref_name()
  if first_row == last_row && first_col == last_col {
    start
  } else {
    start + ":" + @engine.MoCellAddress::new(last_row, last_col).ref_name()
  }
}

///|
pub fn range_size_label(
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> String {
  let rows = (last_row - first_row + 1).max(1)
  let cols = (last_col - first_col + 1).max(1)
  "\{rows.to_string()}×\{cols.to_string()}"
}

///|
pub fn cell_in_range(
  row : Int32,
  col : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Bool {
  row >= first_row && row <= last_row && col >= first_col && col <= last_col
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
pub fn visible_range_with(
  metrics : SheetMetrics,
  viewport : GridViewport,
) -> (Int32, Int32, Int32, Int32) {
  let first_row = metrics.row_at(viewport.scroll_y)
  let last_row = metrics.row_at(viewport.scroll_y + content_height(viewport)) +
    1
  let first_col = metrics.col_at(viewport.scroll_x)
  let last_col = metrics.col_at(viewport.scroll_x + content_width(viewport)) + 1
  (
    clamp_i32(first_row, 1, metrics.row_count),
    clamp_i32(last_row, 1, metrics.row_count),
    clamp_i32(first_col, 1, metrics.col_count),
    clamp_i32(last_col, 1, metrics.col_count),
  )
}

///|
pub fn cell_rect_with(
  metrics : SheetMetrics,
  viewport : GridViewport,
  row : Int32,
  col : Int32,
) -> @core.Rect {
  let x = header_width_px + metrics.col_left(col) - viewport.scroll_x
  let y = header_height_px + metrics.row_top(row) - viewport.scroll_y
  @core.Rect::new(
    x~,
    y~,
    width=metrics.col_width(col),
    height=metrics.row_height(row),
  )
}

///|
pub fn hit_test_cell_with(
  metrics : SheetMetrics,
  viewport : GridViewport,
  x : Double,
  y : Double,
) -> @engine.MoCellAddress? {
  if x < header_width_px ||
    y < header_height_px ||
    x >= viewport.width ||
    y >= viewport.height {
    return None
  }
  let col = metrics.col_at(x - header_width_px + viewport.scroll_x)
  let row = metrics.row_at(y - header_height_px + viewport.scroll_y)
  if row < 1 || row > metrics.row_count || col < 1 || col > metrics.col_count {
    return None
  }
  Some({ row, col, })
}

///|
fn near_boundary(value : Double, boundary : Double) -> Bool {
  let delta = value - boundary
  delta >= -5.0 && delta <= 5.0
}

///|
pub fn resize_hit_test(
  metrics : SheetMetrics,
  viewport : GridViewport,
  x : Double,
  y : Double,
) -> SheetResizeHit? {
  if x < header_width_px && y < header_height_px {
    return None
  }
  if y < header_height_px && x >= header_width_px && x < viewport.width {
    let offset = x - header_width_px + viewport.scroll_x
    let col = metrics.col_at(offset - 4.0)
    let boundary = header_width_px +
      metrics.col_left(col) +
      metrics.col_width(col) -
      viewport.scroll_x
    if near_boundary(x, boundary) && col < metrics.col_count {
      return Some({ kind: SheetColResize, index: col, })
    }
    return None
  }
  if x < header_width_px && y >= header_height_px && y < viewport.height {
    let offset = y - header_height_px + viewport.scroll_y
    let row = metrics.row_at(offset - 4.0)
    let boundary = header_height_px +
      metrics.row_top(row) +
      metrics.row_height(row) -
      viewport.scroll_y
    if near_boundary(y, boundary) && row < metrics.row_count {
      return Some({ kind: SheetRowResize, index: row, })
    }
    return None
  }
  None
}

///|
pub fn resize_boundary_offset(
  metrics : SheetMetrics,
  viewport : GridViewport,
  hit : SheetResizeHit,
) -> Double {
  match hit.kind {
    SheetColResize =>
      header_width_px +
      metrics.col_left(hit.index) +
      metrics.col_width(hit.index) -
      viewport.scroll_x
    SheetRowResize =>
      header_height_px +
      metrics.row_top(hit.index) +
      metrics.row_height(hit.index) -
      viewport.scroll_y
  }
}

///|
pub fn ensure_visible_with(
  metrics : SheetMetrics,
  viewport : GridViewport,
  row : Int32,
  col : Int32,
) -> (Double, Double) {
  let mut scroll_y = viewport.scroll_y
  let row_top = metrics.row_top(row)
  let row_bottom = row_top + metrics.row_height(row)
  if row_top < scroll_y {
    scroll_y = row_top
  } else if row_bottom > scroll_y + content_height(viewport) {
    scroll_y = row_bottom - content_height(viewport)
  }
  let mut scroll_x = viewport.scroll_x
  let col_left = metrics.col_left(col)
  let col_right = col_left + metrics.col_width(col)
  if col_left < scroll_x {
    scroll_x = col_left
  } else if col_right > scroll_x + content_width(viewport) {
    scroll_x = col_right - content_width(viewport)
  }
  let max_scroll_x = (metrics.total_width() - content_width(viewport)).max(0.0)
  let max_scroll_y = (metrics.total_height() - content_height(viewport)).max(
    0.0,
  )
  (
    scroll_x.clamp(min=0.0, max=max_scroll_x),
    scroll_y.clamp(min=0.0, max=max_scroll_y),
  )
}

///|
pub fn clamp_scroll_with(
  metrics : SheetMetrics,
  viewport : GridViewport,
) -> (Double, Double) {
  let max_scroll_x = (metrics.total_width() - content_width(viewport)).max(0.0)
  let max_scroll_y = (metrics.total_height() - content_height(viewport)).max(
    0.0,
  )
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
  let text = cell.formatted_display
  if text == "" {
    return
  }
  let size = 13.0 * zoom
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
  let color = if cell.kind == @engine.ErrorCell || cell.has_error() {
    @core.Color::rgba(r=0.82, g=0.16, b=0.16)
  } else if cell.kind == @engine.Formula {
    @core.Color::rgba(r=0.10, g=0.34, b=0.62)
  } else {
    @core.Color::rgba(r=0.12, g=0.15, b=0.20)
  }
  @views.draw_text(
    ctx,
    @core.TextRun::new(
      text~,
      frame=@core.Rect::new(
        x=rect.origin.x + 5.0 * zoom,
        y=rect.origin.y,
        width=(rect.size.width - 8.0 * zoom).max(1.0),
        height=rect.size.height,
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
    size=(11.0 * viewport.zoom).max(8.0).min(16.0),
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
            y=frame.origin.y,
            width=rect.size.width,
            height=header_height_px,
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
fn draw_cell_text_with(
  ctx : @views.PaintContext,
  cell : @engine.MoCell,
  rect : @core.Rect,
  zoom : Double,
  color_override~ : @core.Color? = None,
  bold_override~ : Bool? = None,
  italic_override~ : Bool? = None,
  size_override~ : Double? = None,
  align_override~ : @core.TextAlign? = None,
) -> Unit {
  let text = cell.formatted_display
  if text == "" {
    return
  }
  let size_pt = match size_override {
    Some(size) => size
    None =>
      match cell.style.font_size_pt {
        Some(size) => size
        None => 12.0
      }
  }
  let size = (size_pt * 4.0 / 3.0 * zoom).max(8.0)
  let weight = match bold_override {
    Some(bold) => if bold { 700 } else { 400 }
    None => if cell.style.bold { 700 } else { 400 }
  }
  let italic = match italic_override {
    Some(value) => value
    None => cell.style.italic
  }
  let font = @core.FontSpec::new(
    families=@core.FontFamilyStack::new([
      match cell.style.font_family {
        Some(family) => @core.FontFamily::Name(family)
        None => @core.FontFamily::Name("Noto Sans CJK SC")
      },
      @core.FontFamily::UiSansSerif,
      @core.FontFamily::FangSong,
    ]),
    size~,
    weight~,
    style=if italic { @core.FontStyle::Italic } else { @core.FontStyle::Normal },
  )
  let color = match color_override {
    Some(value) => value
    None =>
      if cell.kind == @engine.ErrorCell || cell.has_error() {
        @core.Color::rgba(r=0.82, g=0.16, b=0.16)
      } else {
        match cell.style.font_color_hex {
          Some(hex) =>
            match style_fill(hex) {
              Some(value) => value
              None => @core.Color::rgba(r=0.12, g=0.15, b=0.20)
            }
          None =>
            if cell.kind == @engine.Formula {
              @core.Color::rgba(r=0.10, g=0.34, b=0.62)
            } else {
              @core.Color::rgba(r=0.12, g=0.15, b=0.20)
            }
        }
      }
  }
  let align = match align_override {
    Some(value) => value
    None =>
      match cell.style.align {
        Some("center") => @core.TextAlign::TextCenter
        Some("right") => @core.TextAlign::TextEnd
        Some("left") => @core.TextAlign::TextStart
        _ =>
          if cell.kind == @engine.Number {
            @core.TextAlign::TextEnd
          } else {
            @core.TextAlign::TextStart
          }
      }
  }
  @views.draw_text(
    ctx,
    @core.TextRun::new(
      text~,
      frame=@core.Rect::new(
        x=rect.origin.x + 4.0 * zoom,
        y=rect.origin.y,
        width=(rect.size.width - 8.0 * zoom).max(1.0),
        height=rect.size.height,
      ),
      font~,
      color~,
      align~,
    ),
  )
}

///|
fn draw_headers_with(
  ctx : @views.PaintContext,
  metrics : SheetMetrics,
  viewport : GridViewport,
  frame : @core.Rect,
  sheet : @engine.MoSheet,
  first_row : Int32,
  last_row : Int32,
  first_col : Int32,
  last_col : Int32,
  range_first_row : Int32,
  range_first_col : Int32,
  range_last_row : Int32,
  range_last_col : Int32,
  resize_hover~ : SheetResizeHit? = None,
  hidden_rows~ : Array[Int32] = [],
) -> Unit {
  let header_bg = @core.Color::rgba(r=0.94, g=0.96, b=0.98)
  let selected_bg = @core.Color::rgba(r=0.80, g=0.90, b=1.0)
  let header_fg = @core.Color::rgba(r=0.31, g=0.37, b=0.45)
  let font = @core.FontSpec::new(
    families=@core.FontFamilyStack::new([
      @core.FontFamily::Name("Noto Sans CJK SC"),
      @core.FontFamily::UiSansSerif,
      @core.FontFamily::FangSong,
    ]),
    size=(11.0 * viewport.zoom).max(8.0).min(16.0),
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
    let rect = cell_rect_frozen(metrics, viewport, sheet, 1, col)
    if col >= range_first_col && col <= range_last_col {
      @views.fill_rect(
        ctx,
        @core.Rect::new(
          x=frame.origin.x + rect.origin.x,
          y=frame.origin.y,
          width=rect.size.width,
          height=header_height_px,
        ),
        selected_bg,
      )
    }
    col = col + 1
  }
  let mut row = first_row
  while row <= last_row {
    if !hidden_rows.contains(row) {
      let rect = cell_rect_frozen(metrics, viewport, sheet, row, 1)
      if row >= range_first_row && row <= range_last_row {
        @views.fill_rect(
          ctx,
          @core.Rect::new(
            x=frame.origin.x,
            y=frame.origin.y + rect.origin.y,
            width=header_width_px,
            height=rect.size.height,
          ),
          selected_bg,
        )
      }
    }
    row = row + 1
  }
  col = first_col
  while col <= last_col {
    let rect = cell_rect_frozen(metrics, viewport, sheet, 1, col)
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
            y=frame.origin.y,
            width=rect.size.width,
            height=header_height_px,
          ),
          font~,
          color=header_fg,
          align=@core.TextAlign::TextCenter,
        ),
      )
    }
    col = col + 1
  }
  row = first_row
  while row <= last_row {
    if !hidden_rows.contains(row) {
      let rect = cell_rect_frozen(metrics, viewport, sheet, row, 1)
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
    }
    row = row + 1
  }
  match resize_hover {
    Some(hit) => {
      let boundary = resize_boundary_offset(metrics, viewport, hit)
      match hit.kind {
        SheetColResize =>
          @views.fill_rect(
            ctx,
            @core.Rect::new(
              x=frame.origin.x + boundary - 1.0,
              y=frame.origin.y,
              width=2.0,
              height=header_height_px,
            ),
            @core.Color::rgba(r=0.10, g=0.48, b=0.91),
          )
        SheetRowResize =>
          @views.fill_rect(
            ctx,
            @core.Rect::new(
              x=frame.origin.x,
              y=frame.origin.y + boundary - 1.0,
              width=header_width_px,
              height=2.0,
            ),
            @core.Color::rgba(r=0.10, g=0.48, b=0.91),
          )
      }
    }
    None => ()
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

///|
fn draw_sheet_cell_at(
  ctx : @views.PaintContext,
  sheet : @engine.MoSheet,
  metrics : SheetMetrics,
  viewport : GridViewport,
  frame : @core.Rect,
  row : Int32,
  col : Int32,
) -> Unit {
  let merged = sheet.merge_at(row, col)
  let merged = match merged {
    Some(range) => range
    None => {
      let cell_local = cell_rect_frozen(metrics, viewport, sheet, row, col)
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
          let (font_color, bold) = draw_cell_conditional(
            ctx,
            sheet,
            cell,
            row,
            col,
            rect,
            viewport.zoom,
          )
          draw_cell_text_with(
            ctx,
            cell,
            rect,
            viewport.zoom,
            color_override=font_color,
            bold_override=if bold { Some(true) } else { None },
          )
        }
        None => ()
      }
      m4_draw_cell_markers(ctx, sheet, row, col, rect, viewport.zoom)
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
      return ()
    }
  }
  // Covered cells are painted once through their merge origin. Returning
  // early removes duplicate text, caret/corner markers and internal grid
  // edges that would otherwise cut through the merged rectangle.
  if merged.is_covered(row, col) {
    return ()
  }
  let merged_local = merged_cell_rect_frozen(metrics, viewport, sheet, merged)
  let rect = @core.Rect::new(
    x=frame.origin.x + merged_local.origin.x,
    y=frame.origin.y + merged_local.origin.y,
    width=merged_local.size.width,
    height=merged_local.size.height,
  )
  match sheet.cell(merged.start_row, merged.start_col) {
    Some(cell) => {
      match cell.style.fill_hex {
        Some(hex) =>
          match style_fill(hex) {
            Some(fill) => @views.fill_rect(ctx, rect, fill)
            None => ()
          }
        None => ()
      }
      let (font_color, bold) = draw_cell_conditional(
        ctx,
        sheet,
        cell,
        merged.start_row,
        merged.start_col,
        rect,
        viewport.zoom,
      )
      draw_cell_text_with(
        ctx,
        cell,
        rect,
        viewport.zoom,
        color_override=font_color,
        bold_override=if bold { Some(true) } else { None },
        align_override=Some(@core.TextAlign::TextCenter),
      )
    }
    None => m4_draw_merged_origin_text(ctx, merged, rect, viewport.zoom)
  }
  m4_draw_cell_markers(
    ctx,
    sheet,
    merged.start_row,
    merged.start_col,
    rect,
    viewport.zoom,
  )
  m4_draw_merged_border(ctx, rect)
}

///|
pub fn draw_sheet_with(
  ctx : @views.PaintContext,
  workbook : @engine.MoWorkbook,
  sheet_index : Int32,
  anchor_row : Int32,
  anchor_col : Int32,
  active_row : Int32,
  active_col : Int32,
  viewport : GridViewport,
  frame : @core.Rect,
  resize_hover~ : SheetResizeHit? = None,
  selected_chart~ : Int32? = None,
  hidden_rows~ : Array[Int32] = [],
  find_hits~ : Array[@engine.MoCellAddress] = [],
) -> Unit {
  @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.985, g=0.99, b=1.0))
  let sheet = workbook.sheet_at(sheet_index) catch { _ => return () }
  let metrics = SheetMetrics::new(sheet, viewport.zoom)
  let content = @core.Rect::new(
    x=frame.origin.x + header_width_px,
    y=frame.origin.y + header_height_px,
    width=content_width(viewport),
    height=content_height(viewport),
  )
  let frozen_rows = sheet.freeze_panes.frozen_rows.max(0)
  let frozen_cols = sheet.freeze_panes.frozen_cols.max(0)
  let frozen_width = m3_frozen_width(metrics, sheet)
  let frozen_height = m3_frozen_height(metrics, sheet)
  let scroll_area = @core.Rect::new(
    x=content.origin.x + frozen_width,
    y=content.origin.y + frozen_height,
    width=(content.size.width - frozen_width).max(0.0),
    height=(content.size.height - frozen_height).max(0.0),
  )
  @views.push_clip(ctx, content)
  @views.fill_rect(ctx, content, @core.Color::white())
  @views.pop_clip(ctx)
  let (first_row, last_row, first_col, last_col) = visible_range_frozen(
    metrics, viewport, sheet,
  )
  if scroll_area.size.width > 0.0 && scroll_area.size.height > 0.0 {
    @views.push_clip(ctx, scroll_area)
    let mut row = first_row
    while row <= last_row {
      if row > frozen_rows && !hidden_rows.contains(row) {
        let mut col = first_col
        while col <= last_col {
          if col > frozen_cols {
            draw_sheet_cell_at(ctx, sheet, metrics, viewport, frame, row, col)
          }
          col = col + 1
        }
      }
      row = row + 1
    }
    @views.pop_clip(ctx)
  }
  @views.push_clip(ctx, content)
  let mut row = first_row
  while row <= last_row {
    if row <= frozen_rows && !hidden_rows.contains(row) {
      let mut col = first_col
      while col <= last_col {
        draw_sheet_cell_at(ctx, sheet, metrics, viewport, frame, row, col)
        col = col + 1
      }
    } else if frozen_cols > 0 && !hidden_rows.contains(row) {
      let mut col = first_col
      while col <= last_col && col <= frozen_cols {
        draw_sheet_cell_at(ctx, sheet, metrics, viewport, frame, row, col)
        col = col + 1
      }
    } else {
      break
    }
    row = row + 1
  }
  for index, chart in sheet.charts {
    let chart_local = chart_rect_local(metrics, viewport, sheet, chart)
    let rect = @core.Rect::new(
      x=frame.origin.x + chart_local.origin.x,
      y=frame.origin.y + chart_local.origin.y,
      width=chart_local.size.width,
      height=chart_local.size.height,
    )
    let selected = match selected_chart {
      Some(value) => value == index
      None => false
    }
    // A chart anchored in the scrollable area must never paint over the
    // frozen rows/columns. Charts anchored inside a frozen band keep the
    // content clip so they are still visible.
    let chart_clip = if chart.frame.anchor.row <= frozen_rows ||
      chart.frame.anchor.col <= frozen_cols {
      content
    } else {
      scroll_area
    }
    @views.push_clip(ctx, chart_clip)
    draw_chart_dto(ctx, chart, rect, viewport.zoom, selected)
    @views.pop_clip(ctx)
  }
  for hit in find_hits {
    if hit.row >= first_row &&
      hit.row <= last_row &&
      hit.col >= first_col &&
      hit.col <= last_col &&
      !hidden_rows.contains(hit.row) {
      let hit_rect = cell_rect_frozen(
        metrics,
        viewport,
        sheet,
        hit.row,
        hit.col,
      )
      let rect = @core.Rect::new(
        x=frame.origin.x + hit_rect.origin.x,
        y=frame.origin.y + hit_rect.origin.y,
        width=hit_rect.size.width,
        height=hit_rect.size.height,
      )
      @views.fill_rect(
        ctx,
        rect,
        @core.Color::rgba(r=1.0, g=0.78, b=0.18, a=0.30),
      )
      @views.stroke_rect(
        ctx,
        rect,
        @core.Color::rgba(r=0.94, g=0.52, b=0.06, a=0.95),
        1.5,
      )
    }
  }
  let (range_first_row, range_first_col, range_last_row, range_last_col) = range_bounds(
    anchor_row, anchor_col, active_row, active_col,
  )
  if range_first_row != range_last_row || range_first_col != range_last_col {
    let first_local = cell_rect_frozen(
      metrics, viewport, sheet, range_first_row, range_first_col,
    )
    let last_local = cell_rect_frozen(
      metrics, viewport, sheet, range_last_row, range_last_col,
    )
    let left = (frame.origin.x + first_local.origin.x).min(
      frame.origin.x + last_local.origin.x,
    )
    let top = (frame.origin.y + first_local.origin.y).min(
      frame.origin.y + last_local.origin.y,
    )
    let right = (frame.origin.x + first_local.origin.x + first_local.size.width).max(
      frame.origin.x + last_local.origin.x + last_local.size.width,
    )
    let bottom = (frame.origin.y +
    first_local.origin.y +
    first_local.size.height).max(
      frame.origin.y + last_local.origin.y + last_local.size.height,
    )
    let selection = @core.Rect::new(
      x=left,
      y=top,
      width=(right - left).max(0.0),
      height=(bottom - top).max(0.0),
    )
    @views.fill_rect(
      ctx,
      selection,
      @core.Color::rgba(r=0.10, g=0.48, b=0.91, a=0.14),
    )
    @views.stroke_rect(
      ctx,
      selection,
      @core.Color::rgba(r=0.10, g=0.48, b=0.91, a=0.85),
      1.5,
    )
  }
  let active_local = cell_edit_rect_frozen(
    metrics, viewport, sheet, active_row, active_col,
  )
  let active_rect = @core.Rect::new(
    x=frame.origin.x + active_local.origin.x,
    y=frame.origin.y + active_local.origin.y,
    width=active_local.size.width,
    height=active_local.size.height,
  )
  @views.stroke_rect(
    ctx,
    active_rect,
    @core.Color::rgba(r=0.06, g=0.36, b=0.78),
    2.5,
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=active_rect.origin.x + active_rect.size.width - 7.0,
      y=active_rect.origin.y + active_rect.size.height - 7.0,
      width=7.0,
      height=7.0,
    ),
    @core.Color::rgba(r=0.06, g=0.36, b=0.78),
  )
  @views.pop_clip(ctx)
  draw_headers_with(
    ctx,
    metrics,
    viewport,
    frame,
    sheet,
    first_row,
    last_row,
    first_col,
    last_col,
    range_first_row,
    range_first_col,
    range_last_row,
    range_last_col,
    resize_hover~,
    hidden_rows~,
  )
  if frozen_rows > 0 {
    @views.fill_rect(
      ctx,
      @core.Rect::new(
        x=frame.origin.x + header_width_px,
        y=frame.origin.y + header_height_px + frozen_height - 1.0,
        width=content.size.width,
        height=2.0,
      ),
      @core.Color::rgba(r=0.10, g=0.48, b=0.91, a=0.55),
    )
  }
  if frozen_cols > 0 {
    @views.fill_rect(
      ctx,
      @core.Rect::new(
        x=frame.origin.x + header_width_px + frozen_width - 1.0,
        y=frame.origin.y + header_height_px,
        width=2.0,
        height=content.size.height,
      ),
      @core.Color::rgba(r=0.10, g=0.48, b=0.91, a=0.55),
    )
  }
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
