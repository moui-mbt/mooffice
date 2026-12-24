///|
/// MoSheet M3 DTO-only overlay: conditional-format cells, chart cards and
/// freeze-aware grid coordinates. No XLSX/DrawingML type is imported here.

///|
pub let m3_chart_palette : Array[@core.Color] = [
  @core.Color::rgba(r=0.16, g=0.47, b=0.84),
  @core.Color::rgba(r=0.93, g=0.43, b=0.18),
  @core.Color::rgba(r=0.18, g=0.62, b=0.27),
  @core.Color::rgba(r=0.61, g=0.21, b=0.71),
  @core.Color::rgba(r=0.83, g=0.63, b=0.09),
  @core.Color::rgba(r=0.04, g=0.45, b=0.52),
]

///|
fn m3_frozen_width(metrics : SheetMetrics, sheet : @engine.MoSheet) -> Double {
  let frozen = sheet.freeze_panes.frozen_cols.max(0)
  if frozen == 0 {
    0.0
  } else {
    metrics.col_left(frozen + 1)
  }
}

///|
fn m3_frozen_height(metrics : SheetMetrics, sheet : @engine.MoSheet) -> Double {
  let frozen = sheet.freeze_panes.frozen_rows.max(0)
  if frozen == 0 {
    0.0
  } else {
    metrics.row_top(frozen + 1)
  }
}

///|
pub fn cell_rect_frozen(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
  row : Int32,
  col : Int32,
) -> @core.Rect {
  let frozen_rows = sheet.freeze_panes.frozen_rows.max(0)
  let frozen_cols = sheet.freeze_panes.frozen_cols.max(0)
  let x = if col <= frozen_cols {
    header_width_px + metrics.col_left(col)
  } else {
    header_width_px + metrics.col_left(col) - viewport.scroll_x
  }
  let y = if row <= frozen_rows {
    header_height_px + metrics.row_top(row)
  } else {
    header_height_px + metrics.row_top(row) - viewport.scroll_y
  }
  @core.Rect::new(
    x~,
    y~,
    width=metrics.col_width(col),
    height=metrics.row_height(row),
  )
}

///|
pub fn visible_range_frozen(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
) -> (Int32, Int32, Int32, Int32) {
  let frozen_rows = sheet.freeze_panes.frozen_rows.max(0)
  let frozen_cols = sheet.freeze_panes.frozen_cols.max(0)
  let first_scroll_row = metrics.row_at(
    viewport.scroll_y + m3_frozen_height(metrics, sheet),
  )
  let first_scroll_col = metrics.col_at(
    viewport.scroll_x + m3_frozen_width(metrics, sheet),
  )
  let first_row = if frozen_rows > 0 { 1 } else { first_scroll_row }
  let first_col = if frozen_cols > 0 { 1 } else { first_scroll_col }
  let last_row = metrics.row_at(viewport.scroll_y + content_height(viewport)) +
    1
  let last_col = metrics.col_at(viewport.scroll_x + content_width(viewport)) + 1
  (
    clamp_i32(first_row, 1, metrics.row_count),
    clamp_i32(last_row, 1, metrics.row_count),
    clamp_i32(first_col, 1, metrics.col_count),
    clamp_i32(last_col, 1, metrics.col_count),
  )
}

///|
pub fn hit_test_cell_frozen(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
  x : Double,
  y : Double,
) -> @engine.MoCellAddress? {
  if x < header_width_px ||
    y < header_height_px ||
    x >= viewport.width ||
    y >= viewport.height {
    return None
  }
  let local_x = x - header_width_px
  let local_y = y - header_height_px
  let frozen_cols = sheet.freeze_panes.frozen_cols.max(0)
  let frozen_rows = sheet.freeze_panes.frozen_rows.max(0)
  let frozen_width = m3_frozen_width(metrics, sheet)
  let frozen_height = m3_frozen_height(metrics, sheet)
  let col = if frozen_cols > 0 && local_x < frozen_width {
    metrics.col_at(local_x)
  } else {
    metrics.col_at(local_x + viewport.scroll_x)
  }
  let row = if frozen_rows > 0 && local_y < frozen_height {
    metrics.row_at(local_y)
  } else {
    metrics.row_at(local_y + viewport.scroll_y)
  }
  if row < 1 || row > metrics.row_count || col < 1 || col > metrics.col_count {
    return None
  }
  Some({ row, col, })
}

///|
pub fn clamp_scroll_frozen(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
) -> (Double, Double) {
  let frozen_width = m3_frozen_width(metrics, sheet)
  let frozen_height = m3_frozen_height(metrics, sheet)
  let scrollable_width = (content_width(viewport) - frozen_width).max(1.0)
  let scrollable_height = (content_height(viewport) - frozen_height).max(1.0)
  let max_scroll_x = (metrics.total_width() - frozen_width - scrollable_width).max(
    0.0,
  )
  let max_scroll_y = (metrics.total_height() - frozen_height - scrollable_height).max(
    0.0,
  )
  (
    viewport.scroll_x.clamp(min=0.0, max=max_scroll_x),
    viewport.scroll_y.clamp(min=0.0, max=max_scroll_y),
  )
}

///|
pub fn ensure_visible_frozen(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
  row : Int32,
  col : Int32,
) -> (Double, Double) {
  let frozen_rows = sheet.freeze_panes.frozen_rows.max(0)
  let frozen_cols = sheet.freeze_panes.frozen_cols.max(0)
  let frozen_width = m3_frozen_width(metrics, sheet)
  let frozen_height = m3_frozen_height(metrics, sheet)
  let mut scroll_y = viewport.scroll_y
  if row > frozen_rows {
    let row_top = metrics.row_top(row)
    let row_bottom = row_top + metrics.row_height(row)
    let visible_top = scroll_y + frozen_height
    let visible_bottom = scroll_y + content_height(viewport)
    if row_top < visible_top {
      scroll_y = (row_top - frozen_height).max(0.0)
    } else if row_bottom > visible_bottom {
      scroll_y = row_bottom - content_height(viewport)
    }
  }
  let mut scroll_x = viewport.scroll_x
  if col > frozen_cols {
    let col_left = metrics.col_left(col)
    let col_right = col_left + metrics.col_width(col)
    let visible_left = scroll_x + frozen_width
    let visible_right = scroll_x + content_width(viewport)
    if col_left < visible_left {
      scroll_x = (col_left - frozen_width).max(0.0)
    } else if col_right > visible_right {
      scroll_x = col_right - content_width(viewport)
    }
  }
  let (max_x, max_y) = clamp_scroll_frozen(metrics, viewport, sheet)
  (scroll_x.clamp(min=0.0, max=max_x), scroll_y.clamp(min=0.0, max=max_y))
}

///|
pub fn chart_rect_local(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
  chart : @engine.MoSheetChart,
) -> @core.Rect {
  let anchor = cell_rect_frozen(
    metrics,
    viewport,
    sheet,
    chart.frame.anchor.row,
    chart.frame.anchor.col,
  )
  @core.Rect::new(
    x=anchor.origin.x + chart.frame.offset_x * viewport.zoom,
    y=anchor.origin.y + chart.frame.offset_y * viewport.zoom,
    width=(chart.frame.width_px * viewport.zoom).max(40.0),
    height=(chart.frame.height_px * viewport.zoom).max(30.0),
  )
}

///|
pub fn hit_test_chart(
  metrics : SheetMetrics,
  viewport : GridViewport,
  sheet : @engine.MoSheet,
  x : Double,
  y : Double,
) -> Int32? {
  let mut index = sheet.charts.length() - 1
  while index >= 0 {
    let rect = chart_rect_local(metrics, viewport, sheet, sheet.charts[index])
    if rect.contains(@core.Point::new(x~, y~)) {
      return Some(index)
    }
    index = index - 1
  }
  None
}

///|
fn m3_cell_number(cell : @engine.MoCell) -> Double? {
  match cell.value {
    @engine.MoValueNumber(value) =>
      if value.is_nan() || value.is_inf() {
        None
      } else {
        Some(value)
      }
    _ => Some(@string.parse_double(cell.formatted_display)) catch { _ => None }
  }
}

///|
fn m3_rule_bounds(
  sheet : @engine.MoSheet,
  rule : @engine.MoConditionalFormat,
) -> (Double, Double) {
  let mut minimum = 0.0
  let mut maximum = 1.0
  let mut found = false
  for range in rule.ranges {
    let mut row = range.first_row
    while row <= range.last_row {
      let mut col = range.first_col
      while col <= range.last_col {
        match sheet.cell(row, col) {
          Some(cell) =>
            match m3_cell_number(cell) {
              Some(value) =>
                if !found {
                  minimum = value
                  maximum = value
                  found = true
                } else {
                  minimum = minimum.min(value)
                  maximum = maximum.max(value)
                }
              None => ()
            }
          None => ()
        }
        col = col + 1
      }
      row = row + 1
    }
  }
  if !found {
    (0.0, 1.0)
  } else if maximum <= minimum {
    (minimum, minimum + 1.0)
  } else {
    (minimum, maximum)
  }
}

///|
fn m3_threshold_value(
  threshold : @engine.MoConditionalThreshold,
  minimum : Double,
  maximum : Double,
) -> Double {
  match threshold.kind {
    @engine.ConditionalThresholdNumber =>
      match threshold.value {
        Some(value) => value
        None => minimum
      }
    @engine.ConditionalThresholdPercent
    | @engine.ConditionalThresholdPercentile =>
      match threshold.value {
        Some(value) => minimum + (maximum - minimum) * value / 100.0
        None => minimum
      }
    @engine.ConditionalThresholdMin | @engine.ConditionalThresholdAutoMin =>
      minimum
    @engine.ConditionalThresholdMax | @engine.ConditionalThresholdAutoMax =>
      maximum
    @engine.ConditionalThresholdUnsupported(_) => minimum
  }
}

///|
fn m3_threshold_at(
  rule : @engine.MoConditionalFormat,
  index : Int32,
  minimum : Double,
  maximum : Double,
) -> Double? {
  if index < 0 || index >= rule.thresholds.length() {
    return None
  }
  Some(m3_threshold_value(rule.thresholds[index], minimum, maximum))
}

///|
fn m3_rule_color(
  rule : @engine.MoConditionalFormat,
  index : Int32,
  fallback : @core.Color,
) -> @core.Color {
  if index < 0 || index >= rule.colors.length() {
    fallback
  } else {
    match style_fill(rule.colors[index]) {
      Some(color) => color
      None => fallback
    }
  }
}

///|
fn m3_cf_fill(
  rule : @engine.MoConditionalFormat,
  value : Double?,
  minimum~ : Double = 0.0,
  maximum~ : Double = 1.0,
) -> @core.Color? {
  match rule.kind {
    @engine.ConditionalColorScale =>
      match value {
        None => None
        Some(number) => {
          let low = m3_threshold_at(rule, 0, minimum, maximum).unwrap_or(0.0)
          let mid = m3_threshold_at(rule, 1, minimum, maximum)
          let high = m3_threshold_at(
            rule,
            rule.thresholds.length() - 1,
            minimum,
            maximum,
          ).unwrap_or(1.0)
          let low_color = m3_rule_color(
            rule,
            0,
            @core.Color::rgba(r=0.97, g=0.41, b=0.42),
          )
          let high_color = m3_rule_color(
            rule,
            rule.colors.length() - 1,
            @core.Color::rgba(r=0.39, g=0.75, b=0.48),
          )
          match mid {
            Some(middle) =>
              if rule.colors.length() >= 3 {
                let middle_color = m3_rule_color(
                  rule,
                  1,
                  @core.Color::rgba(r=1.0, g=0.92, b=0.52),
                )
                if number <= middle {
                  let t = if middle <= low {
                    0.0
                  } else {
                    ((number - low) / (middle - low)).clamp(min=0.0, max=1.0)
                  }
                  Some(low_color.lerp(middle_color, t))
                } else {
                  let t = if high <= middle {
                    1.0
                  } else {
                    ((number - middle) / (high - middle)).clamp(
                      min=0.0,
                      max=1.0,
                    )
                  }
                  Some(middle_color.lerp(high_color, t))
                }
              } else {
                let t = if high <= low {
                  0.0
                } else {
                  ((number - low) / (high - low)).clamp(min=0.0, max=1.0)
                }
                Some(low_color.lerp(high_color, t))
              }
            None => {
              let t = if high <= low {
                0.0
              } else {
                ((number - low) / (high - low)).clamp(min=0.0, max=1.0)
              }
              Some(low_color.lerp(high_color, t))
            }
          }
        }
      }
    @engine.ConditionalCellIs =>
      match rule.fill_hex {
        Some(hex) => style_fill(hex)
        None => Some(@core.Color::rgba(r=1.0, g=0.78, b=0.81))
      }
    _ => None
  }
}

///|
fn m3_cell_is_matches(
  rule : @engine.MoConditionalFormat,
  cell : @engine.MoCell,
) -> Bool {
  let numeric = m3_cell_number(cell)
  let first = if rule.values.length() > 0 {
    Some(@string.parse_double(rule.values[0])) catch {
      _ => None
    }
  } else {
    None
  }
  let second = if rule.values.length() > 1 {
    Some(@string.parse_double(rule.values[1])) catch {
      _ => None
    }
  } else {
    None
  }
  match rule.operator {
    @engine.ConditionalGreaterThan =>
      match (numeric, first) {
        (Some(value), Some(threshold)) => value > threshold
        _ => false
      }
    @engine.ConditionalLessThan =>
      match (numeric, first) {
        (Some(value), Some(threshold)) => value < threshold
        _ => false
      }
    @engine.ConditionalEqual =>
      match (numeric, first) {
        (Some(value), Some(threshold)) => value == threshold
        _ =>
          rule.values.length() > 0 &&
          cell.formatted_display.trim() == rule.values[0].trim()
      }
    @engine.ConditionalGreaterOrEqual =>
      match (numeric, first) {
        (Some(value), Some(threshold)) => value >= threshold
        _ => false
      }
    @engine.ConditionalLessOrEqual =>
      match (numeric, first) {
        (Some(value), Some(threshold)) => value <= threshold
        _ => false
      }
    @engine.ConditionalNotEqual =>
      match (numeric, first) {
        (Some(value), Some(threshold)) => value != threshold
        _ =>
          rule.values.length() > 0 &&
          cell.formatted_display.trim() != rule.values[0].trim()
      }
    @engine.ConditionalBetween =>
      match (numeric, first, second) {
        (Some(value), Some(low), Some(high)) => value >= low && value <= high
        _ => false
      }
    @engine.ConditionalNotBetween =>
      match (numeric, first, second) {
        (Some(value), Some(low), Some(high)) => value < low || value > high
        _ => false
      }
    @engine.ConditionalNoOperator => false
  }
}

///|
fn m3_percent_level(
  thresholds : Array[@engine.MoConditionalThreshold],
  value : Double,
  minimum : Double,
  maximum : Double,
) -> Int32 {
  let mut level = 0
  let mut first = true
  for threshold in thresholds {
    if first {
      first = false
      continue
    }
    let bound = match threshold.value {
      Some(number) =>
        match threshold.kind {
          @engine.ConditionalThresholdPercent =>
            minimum + (maximum - minimum) * number / 100.0
          @engine.ConditionalThresholdPercentile =>
            minimum + (maximum - minimum) * number / 100.0
          _ => number
        }
      None => minimum
    }
    if value >= bound {
      level = level + 1
    }
  }
  level.clamp(min=0, max=2)
}

///|
pub fn draw_cell_conditional(
  ctx : @views.PaintContext,
  sheet : @engine.MoSheet,
  cell : @engine.MoCell,
  row : Int32,
  col : Int32,
  rect : @core.Rect,
  zoom : Double,
) -> (@core.Color?, Bool) {
  let mut font_color : @core.Color? = None
  let mut bold = false
  for rule in sheet.conditional_formats {
    if !rule.applies_to(row, col) {
      continue
    }
    let value = m3_cell_number(cell)
    match rule.kind {
      @engine.ConditionalDataBar => {
        let (minimum, maximum) = m3_rule_bounds(sheet, rule)
        let low = m3_threshold_at(rule, 0, minimum, maximum).unwrap_or(minimum)
        let high = m3_threshold_at(rule, 1, minimum, maximum).unwrap_or(maximum)
        match value {
          Some(number) => {
            let t = if high <= low {
              0.0
            } else {
              ((number - low) / (high - low)).clamp(min=0.0, max=1.0)
            }
            let color = m3_rule_color(
              rule,
              0,
              @core.Color::rgba(r=0.39, g=0.56, b=0.78),
            )
            let bar_width = (rect.size.width - 6.0 * zoom) * t
            if bar_width > 1.0 {
              @views.fill_rect(
                ctx,
                @core.Rect::new(
                  x=rect.origin.x + 3.0 * zoom,
                  y=rect.origin.y + rect.size.height * 0.22,
                  width=bar_width,
                  height=rect.size.height * 0.56,
                ),
                color,
              )
              @views.stroke_rect(
                ctx,
                @core.Rect::new(
                  x=rect.origin.x + 3.0 * zoom,
                  y=rect.origin.y + rect.size.height * 0.22,
                  width=bar_width,
                  height=rect.size.height * 0.56,
                ),
                color.darken(0.25),
                1.0,
              )
            }
          }
          None => ()
        }
      }
      @engine.ConditionalColorScale => {
        let (minimum, maximum) = m3_rule_bounds(sheet, rule)
        match m3_cf_fill(rule, value, minimum~, maximum~) {
          Some(fill) => @views.fill_rect(ctx, rect, fill)
          None => ()
        }
      }
      @engine.ConditionalIconSet => {
        let (minimum, maximum) = m3_rule_bounds(sheet, rule)
        match value {
          Some(number) => {
            let level = m3_percent_level(
              rule.thresholds,
              number,
              minimum,
              maximum,
            )
            let color = match level {
              0 => @core.Color::rgba(r=0.84, g=0.23, b=0.24)
              1 => @core.Color::rgba(r=0.93, g=0.70, b=0.13)
              _ => @core.Color::rgba(r=0.16, g=0.62, b=0.30)
            }
            let diameter = (rect.size.height * 0.32).max(6.0)
            @views.fill_rect(
              ctx,
              @core.Rect::new(
                x=rect.origin.x + rect.size.width - diameter - 4.0 * zoom,
                y=rect.origin.y + (rect.size.height - diameter) / 2.0,
                width=diameter,
                height=diameter,
              ),
              color,
            )
          }
          None => ()
        }
      }
      @engine.ConditionalCellIs =>
        if m3_cell_is_matches(rule, cell) {
          match m3_cf_fill(rule, value) {
            Some(fill) => @views.fill_rect(ctx, rect, fill)
            None => ()
          }
          match rule.font_color_hex {
            Some(hex) =>
              match style_fill(hex) {
                Some(color) => font_color = Some(color)
                None => ()
              }
            None => ()
          }
          bold = bold || rule.font_bold
        }
      @engine.ConditionalUnsupported(_) =>
        @views.draw_text(
          ctx,
          @core.TextRun::new(
            text="!",
            frame=@core.Rect::new(
              x=rect.origin.x + rect.size.width - 14.0 * zoom,
              y=rect.origin.y,
              width=12.0 * zoom,
              height=rect.size.height,
            ),
            font=@core.FontSpec::new(size=(11.0 * zoom).max(8.0), weight=700),
            color=@core.Color::rgba(r=0.87, g=0.45, b=0.10),
            align=@core.TextAlign::TextEnd,
          ),
        )
    }
  }
  (font_color, bold)
}

///|
fn m3_chart_title_font(
  zoom : Double,
  size : Double,
  weight : Int32,
) -> @core.FontSpec {
  @core.FontSpec::new(
    families=@core.FontFamilyStack::new([
      @core.FontFamily::Name("Noto Sans CJK SC"),
      @core.FontFamily::UiSansSerif,
      @core.FontFamily::FangSong,
    ]),
    size=(size * zoom).max(7.0),
    weight~,
  )
}

///|
fn m3_chart_bounds(
  chart : @engine.MoSheetChart,
) -> (Double, Double, Double, Double) {
  let mut minimum = 0.0
  let mut maximum = 0.0
  let mut count = 0
  for series in chart.series {
    for index, present in series.present {
      if present && index < series.values.length() {
        let value = series.values[index]
        if count == 0 {
          minimum = value
          maximum = value
        } else {
          minimum = minimum.min(value)
          maximum = maximum.max(value)
        }
        count = count + 1
      }
    }
  }
  if count == 0 {
    (0.0, 1.0, 0.0, 1.0)
  } else {
    (minimum.min(0.0), maximum.max(0.0), minimum, maximum)
  }
}

///|
fn m3_chart_count(chart : @engine.MoSheetChart) -> Int32 {
  let mut count = chart.categories.length()
  for series in chart.series {
    count = count.max(series.values.length())
  }
  count.max(1)
}

///|
fn m3_draw_chart_axes(
  ctx : @views.PaintContext,
  plot : @core.Rect,
  zoom : Double,
) -> Unit {
  let grid_color = @core.Color::rgba(r=0.90, g=0.92, b=0.95)
  let axis_color = @core.Color::rgba(r=0.60, g=0.65, b=0.72)
  let mut line = 0
  while line <= 3 {
    let y = plot.origin.y + plot.size.height * line.to_double() / 3.0
    @views.fill_rect(
      ctx,
      @core.Rect::new(x=plot.origin.x, y~, width=plot.size.width, height=1.0),
      grid_color,
    )
    line = line + 1
  }
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=plot.origin.x,
      y=plot.origin.y + plot.size.height,
      width=plot.size.width,
      height=(1.2 * zoom).max(1.0),
    ),
    axis_color,
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=plot.origin.x,
      y=plot.origin.y,
      width=(1.2 * zoom).max(1.0),
      height=plot.size.height,
    ),
    axis_color,
  )
}

///|
fn m3_draw_legend(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  rect : @core.Rect,
  zoom : Double,
) -> Unit {
  if chart.kind == @engine.MoSheetChartPie {
    let font = m3_chart_title_font(zoom, 9.0, 400)
    let line_height = (16.0 * zoom).max(text_frame_min_height(font.size))
    let mut index = 0
    while index < chart.categories.length() && index < 6 {
      let y = rect.origin.y + index.to_double() * line_height
      let color = m3_chart_palette[index % m3_chart_palette.length()]
      @views.fill_rect(
        ctx,
        @core.Rect::new(
          x=rect.origin.x,
          y=y + 3.0 * zoom,
          width=8.0 * zoom,
          height=8.0 * zoom,
        ),
        color,
      )
      @views.draw_text(
        ctx,
        @core.TextRun::new(
          text=chart.categories[index],
          frame=@core.Rect::new(
            x=rect.origin.x + 11.0 * zoom,
            y~,
            width=(rect.size.width - 11.0 * zoom).max(10.0),
            height=(14.0 * zoom).max(text_frame_min_height(font.size)),
          ),
          font~,
          color=@core.Color::rgba(r=0.24, g=0.28, b=0.34),
          align=@core.TextAlign::TextStart,
        ),
      )
      index = index + 1
    }
    return ()
  }
  if chart.series.length() == 0 {
    return ()
  }
  let font = m3_chart_title_font(zoom, 9.0, 400)
  let line_height = (16.0 * zoom).max(text_frame_min_height(font.size))
  let mut index = 0
  for series in chart.series {
    if index >= 6 {
      break
    }
    let y = rect.origin.y + index.to_double() * line_height
    let color = m3_chart_palette[index % m3_chart_palette.length()]
    @views.fill_rect(
      ctx,
      @core.Rect::new(
        x=rect.origin.x,
        y=y + 3.0 * zoom,
        width=8.0 * zoom,
        height=8.0 * zoom,
      ),
      color,
    )
    @views.draw_text(
      ctx,
      @core.TextRun::new(
        text=series.label,
        frame=@core.Rect::new(
          x=rect.origin.x + 11.0 * zoom,
          y~,
          width=(rect.size.width - 11.0 * zoom).max(10.0),
          height=(14.0 * zoom).max(text_frame_min_height(font.size)),
        ),
        font~,
        color=@core.Color::rgba(r=0.24, g=0.28, b=0.34),
        align=@core.TextAlign::TextStart,
      ),
    )
    index = index + 1
  }
}

///|
fn m3_draw_category_labels(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  plot : @core.Rect,
  zoom : Double,
) -> Unit {
  if chart.categories.length() == 0 {
    return ()
  }
  let font = m3_chart_title_font(zoom, 8.0, 400)
  let step = ((chart.categories.length() + 5) / 6).max(1)
  let mut index = 0
  while index < chart.categories.length() {
    if index % step == 0 {
      let slot = plot.size.width / chart.categories.length().to_double()
      let x = plot.origin.x + slot * index.to_double()
      @views.draw_text(
        ctx,
        @core.TextRun::new(
          text=chart.categories[index],
          frame=@core.Rect::new(
            x~,
            y=plot.origin.y + plot.size.height + 3.0 * zoom,
            width=slot.max(10.0),
            height=(13.0 * zoom).max(text_frame_min_height(font.size)),
          ),
          font~,
          color=@core.Color::rgba(r=0.32, g=0.37, b=0.44),
          align=@core.TextAlign::TextCenter,
        ),
      )
    }
    index = index + 1
  }
}

///|
fn m3_value_to_y(
  plot : @core.Rect,
  value : Double,
  minimum : Double,
  maximum : Double,
) -> Double {
  if maximum <= minimum {
    plot.origin.y + plot.size.height
  } else {
    plot.origin.y +
    plot.size.height -
    (value - minimum) / (maximum - minimum) * plot.size.height
  }
}

///|
fn m3_draw_col_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  plot : @core.Rect,
  zoom : Double,
) -> Unit {
  let (minimum, maximum, _, _) = m3_chart_bounds(chart)
  let count = m3_chart_count(chart)
  let series_count = chart.series.length().max(1)
  let group_width = plot.size.width / count.to_double()
  let bar_width = (group_width * 0.72 / series_count.to_double()).max(2.0)
  let zero_y = m3_value_to_y(plot, 0.0, minimum, maximum)
  let mut series_index = 0
  for series in chart.series {
    let color = m3_chart_palette[series_index % m3_chart_palette.length()]
    let mut index = 0
    while index < series.values.length() && index < count {
      if series.value_at(index) is Some(value) {
        let y = m3_value_to_y(plot, value, minimum, maximum)
        let x = plot.origin.x +
          group_width * index.to_double() +
          group_width * 0.14 +
          bar_width * series_index.to_double()
        let top = y.min(zero_y)
        let height = (y - zero_y).abs().max(1.0)
        @views.fill_rect(
          ctx,
          @core.Rect::new(x~, y=top, width=bar_width, height~),
          color,
        )
      }
      index = index + 1
    }
    series_index = series_index + 1
  }
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=plot.origin.x,
      y=zero_y,
      width=plot.size.width,
      height=(1.0 * zoom).max(1.0),
    ),
    @core.Color::rgba(r=0.40, g=0.45, b=0.52),
  )
  m3_draw_category_labels(ctx, chart, plot, zoom)
}

///|
fn m3_draw_bar_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  plot : @core.Rect,
  zoom : Double,
) -> Unit {
  let (minimum, maximum, _, _) = m3_chart_bounds(chart)
  let count = m3_chart_count(chart)
  let series_count = chart.series.length().max(1)
  let group_height = plot.size.height / count.to_double()
  let bar_height = (group_height * 0.72 / series_count.to_double()).max(2.0)
  let zero_x = if maximum <= minimum {
    plot.origin.x
  } else {
    plot.origin.x + (0.0 - minimum) / (maximum - minimum) * plot.size.width
  }
  let mut series_index = 0
  for series in chart.series {
    let color = m3_chart_palette[series_index % m3_chart_palette.length()]
    let mut index = 0
    while index < series.values.length() && index < count {
      if series.value_at(index) is Some(value) {
        let x = if maximum <= minimum {
          plot.origin.x
        } else {
          plot.origin.x +
          (value - minimum) / (maximum - minimum) * plot.size.width
        }
        let y = plot.origin.y +
          group_height * index.to_double() +
          group_height * 0.14 +
          bar_height * series_index.to_double()
        let left = x.min(zero_x)
        let width = (x - zero_x).abs().max(1.0)
        @views.fill_rect(
          ctx,
          @core.Rect::new(x=left, y~, width~, height=bar_height),
          color,
        )
      }
      index = index + 1
    }
    series_index = series_index + 1
  }
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=zero_x,
      y=plot.origin.y,
      width=(1.0 * zoom).max(1.0),
      height=plot.size.height,
    ),
    @core.Color::rgba(r=0.40, g=0.45, b=0.52),
  )
  m3_draw_category_labels(ctx, chart, plot, zoom)
}

///|
fn m3_draw_line_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  plot : @core.Rect,
  zoom : Double,
) -> Unit {
  let (minimum, maximum, _, _) = m3_chart_bounds(chart)
  let count = m3_chart_count(chart)
  let slot = plot.size.width / count.to_double()
  let mut series_index = 0
  for series in chart.series {
    let color = m3_chart_palette[series_index % m3_chart_palette.length()]
    let verbs : Array[@core.PathVerb] = []
    let mut started = false
    let mut index = 0
    while index < series.values.length() && index < count {
      match series.value_at(index) {
        Some(value) => {
          let x = plot.origin.x + slot * (index.to_double() + 0.5)
          let y = m3_value_to_y(plot, value, minimum, maximum)
          if !started {
            verbs.push(@core.MoveTo(@core.Point::new(x~, y~)))
            started = true
          } else {
            verbs.push(@core.LineTo(@core.Point::new(x~, y~)))
          }
        }
        None => started = false
      }
      index = index + 1
    }
    if verbs.length() > 1 {
      @views.draw_path(
        ctx,
        @core.PathSpec::new(
          verbs~,
          stroke=Some(@core.Brush::solid(color)),
          stroke_width=(2.0 * zoom).max(1.5),
          stroke_cap=Some(@core.StrokeCap::Round),
          stroke_join=Some(@core.StrokeJoin::Round),
        ),
      )
    }
    index = 0
    while index < series.values.length() && index < count {
      match series.value_at(index) {
        Some(value) => {
          let x = plot.origin.x + slot * (index.to_double() + 0.5)
          let y = m3_value_to_y(plot, value, minimum, maximum)
          let radius = (3.0 * zoom).max(2.0)
          @views.fill_rect(
            ctx,
            @core.Rect::new(
              x=x - radius,
              y=y - radius,
              width=radius * 2.0,
              height=radius * 2.0,
            ),
            color,
          )
        }
        None => ()
      }
      index = index + 1
    }
    series_index = series_index + 1
  }
  m3_draw_category_labels(ctx, chart, plot, zoom)
}

///|
fn m3_pie_slice_path(
  center_x : Double,
  center_y : Double,
  radius : Double,
  start_angle : Double,
  end_angle : Double,
) -> Array[@core.PathVerb] {
  let verbs : Array[@core.PathVerb] = [
    @core.MoveTo(@core.Point::new(x=center_x, y=center_y)),
  ]
  let steps = 20
  let mut step = 0
  while step <= steps {
    let angle = start_angle +
      (end_angle - start_angle) * step.to_double() / steps.to_double()
    verbs.push(
      @core.LineTo(
        @core.Point::new(
          x=center_x + radius * @math.cos(angle),
          y=center_y + radius * @math.sin(angle),
        ),
      ),
    )
    step = step + 1
  }
  verbs.push(@core.Close)
  verbs
}

///|
fn m3_draw_pie_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  plot : @core.Rect,
  zoom : Double,
) -> Unit {
  if chart.series.length() == 0 {
    return ()
  }
  let series = chart.series[0]
  let mut total = 0.0
  for index, present in series.present {
    if present && index < series.values.length() && series.values[index] > 0.0 {
      total = total + series.values[index]
    }
  }
  if total <= 0.0 {
    return ()
  }
  let radius = (plot.size.height.min(plot.size.width) / 2.0 - 4.0 * zoom).max(
    8.0,
  )
  let center_x = plot.origin.x + plot.size.width / 2.0
  let center_y = plot.origin.y + plot.size.height / 2.0
  let mut start = -1.5707963267948966
  let mut index = 0
  while index < series.values.length() {
    if index < series.present.length() &&
      series.present[index] &&
      series.values[index] > 0.0 {
      let sweep = series.values[index] / total * 6.283185307179586
      let color = m3_chart_palette[index % m3_chart_palette.length()]
      let verbs = m3_pie_slice_path(
        center_x,
        center_y,
        radius,
        start,
        start + sweep,
      )
      @views.draw_path(
        ctx,
        @core.PathSpec::new(verbs~, fill=Some(@core.Brush::solid(color))),
      )
      @views.draw_path(
        ctx,
        @core.PathSpec::new(
          verbs~,
          stroke=Some(@core.Brush::solid(@core.Color::white())),
          stroke_width=(1.5 * zoom).max(1.0),
        ),
      )
      start = start + sweep
    }
    index = index + 1
  }
}

///|
fn m3_draw_chart_badge(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  rect : @core.Rect,
  zoom : Double,
) -> Unit {
  let label = match chart.kind {
    @engine.MoSheetChartUnsupported(_) => "暂不支持此图表类型"
    _ => ""
  }
  if label != "" {
    let font = m3_chart_title_font(zoom, 12.0, 600)
    let frame_height = (20.0 * zoom).max(text_frame_min_height(font.size))
    @views.draw_text(
      ctx,
      @core.TextRun::new(
        text=label,
        frame=@core.Rect::new(
          x=rect.origin.x + 8.0 * zoom,
          y=rect.origin.y + rect.size.height / 2.0 - frame_height / 2.0,
          width=rect.size.width - 16.0 * zoom,
          height=frame_height,
        ),
        font~,
        color=@core.Color::rgba(r=0.45, g=0.49, b=0.55),
        align=@core.TextAlign::TextCenter,
      ),
    )
  }
  match chart.diagnostic {
    Some(text) => {
      let font = m3_chart_title_font(zoom, 8.0, 400)
      let frame_height = (14.0 * zoom).max(text_frame_min_height(font.size))
      @views.draw_text(
        ctx,
        @core.TextRun::new(
          text="诊断：" + text,
          frame=@core.Rect::new(
            x=rect.origin.x + 6.0 * zoom,
            y=rect.origin.y + rect.size.height - frame_height - 2.0 * zoom,
            width=rect.size.width - 12.0 * zoom,
            height=frame_height,
          ),
          font~,
          color=@core.Color::rgba(r=0.78, g=0.36, b=0.12),
          align=@core.TextAlign::TextStart,
        ),
      )
    }
    None => ()
  }
}

///|
pub fn draw_chart_dto(
  ctx : @views.PaintContext,
  chart : @engine.MoSheetChart,
  rect : @core.Rect,
  zoom : Double,
  selected : Bool,
) -> Unit {
  if rect.size.width <= 0.0 || rect.size.height <= 0.0 {
    return ()
  }
  @views.push_clip(ctx, rect)
  @views.fill_rect(ctx, rect, @core.Color::white())
  @views.stroke_rect(ctx, rect, @core.Color::rgba(r=0.80, g=0.84, b=0.89), 1.0)
  let title = match chart.title {
    Some(text) if text != "" => text
    _ => chart.kind.short_label()
  }
  let title_font = m3_chart_title_font(zoom, 11.0, 600)
  @views.draw_text(
    ctx,
    @core.TextRun::new(
      text=title,
      frame=@core.Rect::new(
        x=rect.origin.x + 8.0 * zoom,
        y=rect.origin.y + 3.0 * zoom,
        width=rect.size.width - 16.0 * zoom,
        height=(18.0 * zoom).max(text_frame_min_height(title_font.size)),
      ),
      font=title_font,
      color=@core.Color::rgba(r=0.16, g=0.20, b=0.27),
      align=@core.TextAlign::TextStart,
    ),
  )
  let has_legend = chart.kind == @engine.MoSheetChartPie ||
    chart.series.length() > 1
  let legend_width = if has_legend { 108.0 * zoom } else { 0.0 }
  let plot = @core.Rect::new(
    x=rect.origin.x + 30.0 * zoom,
    y=rect.origin.y + 24.0 * zoom,
    width=(rect.size.width - 42.0 * zoom - legend_width).max(20.0),
    height=(rect.size.height - 50.0 * zoom).max(16.0),
  )
  match chart.kind {
    @engine.MoSheetChartCol => {
      m3_draw_chart_axes(ctx, plot, zoom)
      m3_draw_col_chart(ctx, chart, plot, zoom)
    }
    @engine.MoSheetChartBar => {
      @views.fill_rect(
        ctx,
        @core.Rect::new(
          x=plot.origin.x,
          y=plot.origin.y,
          width=1.0,
          height=plot.size.height,
        ),
        @core.Color::rgba(r=0.60, g=0.65, b=0.72),
      )
      m3_draw_bar_chart(ctx, chart, plot, zoom)
    }
    @engine.MoSheetChartLine => {
      m3_draw_chart_axes(ctx, plot, zoom)
      m3_draw_line_chart(ctx, chart, plot, zoom)
    }
    @engine.MoSheetChartPie => m3_draw_pie_chart(ctx, chart, plot, zoom)
    @engine.MoSheetChartUnsupported(_) => {
      @views.fill_rect(ctx, plot, @core.Color::rgba(r=0.96, g=0.97, b=0.98))
      m3_draw_chart_badge(ctx, chart, rect, zoom)
    }
  }
  if has_legend {
    m3_draw_legend(
      ctx,
      chart,
      @core.Rect::new(
        x=rect.origin.x + rect.size.width - legend_width + 4.0 * zoom,
        y=rect.origin.y + 26.0 * zoom,
        width=legend_width - 12.0 * zoom,
        height=rect.size.height - 34.0 * zoom,
      ),
      zoom,
    )
  }
  match chart.diagnostic {
    Some(_) => m3_draw_chart_badge(ctx, chart, rect, zoom)
    None => ()
  }
  if selected {
    @views.stroke_rect(
      ctx,
      rect,
      @core.Color::rgba(r=0.10, g=0.48, b=0.91),
      2.5,
    )
  }
  @views.pop_clip(ctx)
}
