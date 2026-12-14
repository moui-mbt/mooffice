///|
/// MoSheet M4 paint support: merged rectangles, list-validation markers and
/// classic-comment corner markers. Inputs are MoOffice DTOs only.

///|
pub fn merged_cell_rect_frozen(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
  merged : @engine.MoMergedRange,
) -> @core.Rect {
  let first = cell_rect_frozen(
    metrics,
    viewport,
    sheet,
    merged.start_row,
    merged.start_col,
  )
  let last = cell_rect_frozen(
    metrics,
    viewport,
    sheet,
    merged.end_row,
    merged.end_col,
  )
  let left = first.origin.x.min(last.origin.x)
  let top = first.origin.y.min(last.origin.y)
  let right = (first.origin.x + first.size.width).max(
    last.origin.x + last.size.width,
  )
  let bottom = (first.origin.y + first.size.height).max(
    last.origin.y + last.size.height,
  )
  @core.Rect::new(
    x=left,
    y=top,
    width=(right - left).max(0.0),
    height=(bottom - top).max(0.0),
  )
}

///|
pub fn cell_edit_rect_frozen(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
  row : Int32,
  col : Int32,
) -> @core.Rect {
  match sheet.merge_at(row, col) {
    Some(merged) => merged_cell_rect_frozen(metrics, viewport, sheet, merged)
    None => cell_rect_frozen(metrics, viewport, sheet, row, col)
  }
}

///|
fn m4_triangle_path(
  first : @core.Point,
  second : @core.Point,
  third : @core.Point,
  color : @core.Color,
) -> @core.PathSpec {
  @core.PathSpec::new(
    verbs=[
      @core.PathVerb::MoveTo(first),
      @core.PathVerb::LineTo(second),
      @core.PathVerb::LineTo(third),
      @core.PathVerb::Close,
    ],
    fill=Some(@core.Brush::solid(color)),
  )
}

///|
fn m4_draw_validation_marker(
  ctx : @views.PaintContext,
  rect : @core.Rect,
  zoom : Double,
) -> Unit {
  let right = rect.origin.x + rect.size.width - 2.0
  let bottom = rect.origin.y + rect.size.height - 2.0
  let size = (7.0 * zoom).clamp(min=4.0, max=9.0)
  @views.draw_path(
    ctx,
    m4_triangle_path(
      @core.Point::new(x=right - size, y=bottom - size * 0.35),
      @core.Point::new(x=right, y=bottom - size * 0.35),
      @core.Point::new(x=right - size * 0.5, y=bottom),
      @core.Color::rgba(r=0.12, g=0.52, b=0.84),
    ),
  )
}

///|
fn m4_draw_comment_marker(
  ctx : @views.PaintContext,
  rect : @core.Rect,
  zoom : Double,
) -> Unit {
  let right = rect.origin.x + rect.size.width - 1.0
  let top = rect.origin.y + 1.0
  let size = (8.0 * zoom).clamp(min=5.0, max=10.0)
  @views.draw_path(
    ctx,
    m4_triangle_path(
      @core.Point::new(x=right - size, y=top),
      @core.Point::new(x=right, y=top),
      @core.Point::new(x=right, y=top + size),
      @core.Color::rgba(r=0.86, g=0.16, b=0.20),
    ),
  )
}

///|
fn m4_draw_cell_markers(
  ctx : @views.PaintContext,
  sheet : @engine.MoSheet,
  row : Int32,
  col : Int32,
  rect : @core.Rect,
  zoom : Double,
) -> Unit {
  if sheet.validation_at(row, col) is Some(_) {
    m4_draw_validation_marker(ctx, rect, zoom)
  }
  if sheet.comment_for_cell(row, col) is Some(_) {
    m4_draw_comment_marker(ctx, rect, zoom)
  }
}

///|
fn m4_draw_merged_origin_text(
  ctx : @views.PaintContext,
  merged : @engine.MoMergedRange,
  rect : @core.Rect,
  zoom : Double,
) -> Unit {
  let text = match merged.origin_text {
    Some(value) if value != "" => value
    _ => return ()
  }
  let font = @core.FontSpec::new(
    families=@core.FontFamilyStack::new([
      @core.FontFamily::Name("Noto Sans CJK SC"),
      @core.FontFamily::UiSansSerif,
      @core.FontFamily::FangSong,
    ]),
    size=(14.0 * 4.0 / 3.0 * zoom).max(9.0),
    weight=700,
  )
  @views.draw_text(
    ctx,
    @core.TextRun::new(
      text~,
      frame=@core.Rect::new(
        x=rect.origin.x + 4.0 * zoom,
        y=rect.origin.y + 2.0 * zoom,
        width=(rect.size.width - 8.0 * zoom).max(1.0),
        height=(rect.size.height - 4.0 * zoom).max(1.0),
      ),
      font~,
      color=@core.Color::rgba(r=0.12, g=0.15, b=0.20),
      align=@core.TextAlign::TextCenter,
    ),
  )
}

///|
fn m4_draw_merged_border(ctx : @views.PaintContext, rect : @core.Rect) -> Unit {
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
}

///|
/// True when the cell is hidden by a merge and must not paint text, caret,
/// marker or an internal grid edge.
pub fn merged_cell_is_covered(
  sheet : @engine.MoSheet,
  row : Int32,
  col : Int32,
) -> Bool {
  sheet.cell_is_covered(row, col)
}
