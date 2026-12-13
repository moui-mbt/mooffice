///|
fn chart_color(index : Int32) -> @core.Color {
  match index % 7 {
    0 => @core.Color::rgba(r=0.16, g=0.47, b=0.84, a=1.0)
    1 => @core.Color::rgba(r=0.93, g=0.43, b=0.18, a=1.0)
    2 => @core.Color::rgba(r=0.16, g=0.66, b=0.48, a=1.0)
    3 => @core.Color::rgba(r=0.62, g=0.30, b=0.73, a=1.0)
    4 => @core.Color::rgba(r=0.90, g=0.68, b=0.13, a=1.0)
    5 => @core.Color::rgba(r=0.20, g=0.69, b=0.80, a=1.0)
    _ => @core.Color::rgba(r=0.79, g=0.29, b=0.42, a=1.0)
  }
}

///|
fn chart_grid_color() -> @core.Color {
  @core.Color::rgba(r=0.82, g=0.85, b=0.89, a=1.0)
}

///|
fn chart_axis_color() -> @core.Color {
  @core.Color::rgba(r=0.39, g=0.44, b=0.51, a=1.0)
}

///|
fn chart_text_color() -> @core.Color {
  @core.Color::rgba(r=0.20, g=0.25, b=0.32, a=1.0)
}

///|
fn stroke_segment(
  ctx : @views.PaintContext,
  x1 : Double,
  y1 : Double,
  x2 : Double,
  y2 : Double,
  color : @core.Color,
  width : Double,
) -> Unit {
  @views.draw_path(
    ctx,
    @core.PathSpec::new(
      verbs=[
        @core.PathVerb::MoveTo(@core.Point::new(x=x1, y=y1)),
        @core.PathVerb::LineTo(@core.Point::new(x=x2, y=y2)),
      ],
      stroke=Some(@core.Brush::solid(color)),
      stroke_width=width,
    ),
  )
}

///|
fn fill_circle(
  ctx : @views.PaintContext,
  x : Double,
  y : Double,
  radius : Double,
  color : @core.Color,
) -> Unit {
  @views.draw_path(
    ctx,
    @core.PathSpec::new(
      verbs=ellipse_verbs(
        @core.Rect::new(
          x=x - radius,
          y=y - radius,
          width=radius * 2.0,
          height=radius * 2.0,
        ),
      ),
      fill=Some(@core.Brush::solid(color)),
    ),
  )
}

///|
fn chart_label(
  ctx : @views.PaintContext,
  text : String,
  rect : @core.Rect,
  font_px : Double,
  color : @core.Color,
  align : @core.TextAlign,
) -> Unit {
  if text == "" || rect.size.width <= 1.0 || rect.size.height <= 1.0 {
    return
  }
  draw_text_in_rect(ctx, text, rect, font_px, color, align, None)
}

///|
fn chart_title(
  ctx : @views.PaintContext,
  chart : @engine.MoChart,
  rect : @core.Rect,
) -> Double {
  match chart.title {
    Some(title) if title != "" && rect.size.height > 54.0 => {
      chart_label(
        ctx,
        title,
        @core.Rect::new(
          x=rect.origin.x + 6.0,
          y=rect.origin.y + 4.0,
          width=rect.size.width - 12.0,
          height=20.0,
        ),
        13.0,
        chart_text_color(),
        @core.TextAlign::TextStart,
      )
      24.0
    }
    _ => 6.0
  }
}

///|
fn chart_legend_labels(chart : @engine.MoChart) -> Array[String] {
  let labels : Array[String] = []
  match chart.kind {
    @engine.MoChartKind::Pie =>
      for category in chart.categories {
        labels.push(category)
      }
    _ =>
      for index, series in chart.series {
        if series.label != "" {
          labels.push(series.label)
        } else {
          labels.push("系列 " + (index + 1).to_string())
        }
      }
  }
  labels
}

///|
fn chart_legend_height(chart : @engine.MoChart, rect : @core.Rect) -> Double {
  let labels = chart_legend_labels(chart)
  if labels.length() == 0 || rect.size.height < 92.0 {
    0.0
  } else {
    20.0
  }
}

///|
fn draw_chart_legend(
  ctx : @views.PaintContext,
  chart : @engine.MoChart,
  rect : @core.Rect,
) -> Unit {
  let labels = chart_legend_labels(chart)
  if labels.length() == 0 || rect.size.height < 92.0 || rect.size.width < 70.0 {
    return
  }
  let total_width = rect.size.width - 8.0
  let mut cursor_x = rect.origin.x + 4.0
  let max_items = labels.length().min(6)
  let item_width = (total_width / max_items.to_double()).max(30.0)
  for index in 0..<max_items {
    @views.fill_rect(
      ctx,
      @core.Rect::new(x=cursor_x, y=rect.origin.y + 6.0, width=7.0, height=7.0),
      chart_color(index),
    )
    chart_label(
      ctx,
      labels[index],
      @core.Rect::new(
        x=cursor_x + 10.0,
        y=rect.origin.y + 1.0,
        width=(item_width - 12.0).max(12.0),
        height=16.0,
      ),
      8.5,
      chart_text_color(),
      @core.TextAlign::TextStart,
    )
    cursor_x = cursor_x + item_width
  }
}

///|
fn chart_values_range(chart : @engine.MoChart) -> (Double, Double) {
  let mut low = 0.0
  let mut high = 0.0
  let mut seen = false
  for series in chart.series {
    for value in series.values {
      if !seen {
        low = value
        high = value
        seen = true
      } else {
        low = low.min(value)
        high = high.max(value)
      }
    }
  }
  low = low.min(0.0)
  high = high.max(0.0)
  if !seen || high == low {
    (0.0, 1.0)
  } else {
    (low, high)
  }
}

///|
fn chart_value_y(
  value : Double,
  low : Double,
  high : Double,
  top : Double,
  bottom : Double,
) -> Double {
  if high == low {
    bottom
  } else {
    bottom - (value - low) / (high - low) * (bottom - top)
  }
}

///|
fn chart_value_x(
  value : Double,
  low : Double,
  high : Double,
  left : Double,
  right : Double,
) -> Double {
  if high == low {
    left
  } else {
    left + (value - low) / (high - low) * (right - left)
  }
}

///|
fn draw_chart_grid_vertical(
  ctx : @views.PaintContext,
  low : Double,
  high : Double,
  left : Double,
  right : Double,
  top : Double,
  bottom : Double,
) -> Unit {
  for index in 0..<4 {
    let fraction = index.to_double() / 3.0
    let value = low + (high - low) * fraction
    let y = chart_value_y(value, low, high, top, bottom)
    stroke_segment(ctx, left, y, right, y, chart_grid_color(), 1.0)
  }
}

///|
fn draw_chart_grid_horizontal(
  ctx : @views.PaintContext,
  low : Double,
  high : Double,
  left : Double,
  right : Double,
  top : Double,
  bottom : Double,
) -> Unit {
  for index in 0..<4 {
    let fraction = index.to_double() / 3.0
    let value = low + (high - low) * fraction
    let x = chart_value_x(value, low, high, left, right)
    stroke_segment(ctx, x, top, x, bottom, chart_grid_color(), 1.0)
  }
}

///|
fn draw_bar_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoChart,
  rect : @core.Rect,
) -> Unit {
  let top = rect.origin.y + chart_title(ctx, chart, rect)
  let legend_h = chart_legend_height(chart, rect)
  let bottom = rect.max_y() - legend_h - 6.0
  let small = rect.size.width < 180.0 || rect.size.height < 100.0
  let label_pad = if small { 4.0 } else { 32.0 }
  let category_count = chart.categories.length()
  let series_count = chart.series.length()
  let plot_left = rect.origin.x + 8.0 + label_pad
  let plot_right = rect.max_x() - 8.0
  let plot_top = top + 4.0
  let plot_bottom = bottom - (if small { 4.0 } else { 18.0 })
  if plot_right <= plot_left || plot_bottom <= plot_top {
    return
  }
  let (low, high) = chart_values_range(chart)
  if chart.horizontal_bars {
    draw_chart_grid_horizontal(
      ctx, low, high, plot_left, plot_right, plot_top, plot_bottom,
    )
  } else {
    draw_chart_grid_vertical(
      ctx, low, high, plot_left, plot_right, plot_top, plot_bottom,
    )
  }
  let baseline = chart_value_y(0.0, low, high, plot_top, plot_bottom)
  stroke_segment(
    ctx,
    plot_left,
    baseline,
    plot_right,
    baseline,
    chart_axis_color(),
    1.0,
  )
  if chart.horizontal_bars {
    let band = (plot_bottom - plot_top) / category_count.max(1).to_double()
    let group = band * 0.72
    let bar_h = (group / series_count.max(1).to_double()).max(1.0)
    for category_index in 0..<category_count {
      let band_top = plot_top + band * category_index.to_double()
      for series_index, series in chart.series {
        if category_index < series.values.length() {
          let value = series.values[category_index]
          let value_x = chart_value_x(value, low, high, plot_left, plot_right)
          let x = value_x.min(baseline)
          let width = (value_x - baseline).abs().max(1.0)
          @views.fill_rect(
            ctx,
            @core.Rect::new(
              x~,
              y=band_top +
                (band - group) / 2.0 +
                bar_h * series_index.to_double(),
              width~,
              height=(bar_h - 1.0).max(1.0),
            ),
            chart_color(series_index),
          )
        }
      }
      if !small {
        chart_label(
          ctx,
          chart.categories[category_index],
          @core.Rect::new(
            x=rect.origin.x + 6.0,
            y=band_top + band / 2.0 - 8.0,
            width=label_pad - 6.0,
            height=16.0,
          ),
          8.0,
          chart_text_color(),
          @core.TextAlign::TextEnd,
        )
      }
    }
  } else {
    let band = (plot_right - plot_left) / category_count.max(1).to_double()
    let group = band * 0.70
    let bar_w = (group / series_count.max(1).to_double()).max(1.0)
    for category_index in 0..<category_count {
      let band_left = plot_left + band * category_index.to_double()
      for series_index, series in chart.series {
        if category_index < series.values.length() {
          let value = series.values[category_index]
          let value_y = chart_value_y(value, low, high, plot_top, plot_bottom)
          let y = value_y.min(baseline)
          let height = (value_y - baseline).abs().max(1.0)
          @views.fill_rect(
            ctx,
            @core.Rect::new(
              x=band_left +
                (band - group) / 2.0 +
                bar_w * series_index.to_double(),
              y~,
              width=(bar_w - 1.0).max(1.0),
              height~,
            ),
            chart_color(series_index),
          )
        }
      }
      if !small {
        chart_label(
          ctx,
          chart.categories[category_index],
          @core.Rect::new(
            x=band_left,
            y=plot_bottom + 2.0,
            width=band,
            height=16.0,
          ),
          8.0,
          chart_text_color(),
          @core.TextAlign::TextCenter,
        )
      }
    }
  }
  if legend_h > 0.0 {
    draw_chart_legend(
      ctx,
      chart,
      @core.Rect::new(
        x=rect.origin.x,
        y=rect.max_y() - legend_h,
        width=rect.size.width,
        height=legend_h,
      ),
    )
  }
}

///|
fn draw_line_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoChart,
  rect : @core.Rect,
) -> Unit {
  let top = rect.origin.y + chart_title(ctx, chart, rect)
  let legend_h = chart_legend_height(chart, rect)
  let bottom = rect.max_y() - legend_h - 6.0
  let small = rect.size.width < 180.0 || rect.size.height < 100.0
  let label_pad = if small { 4.0 } else { 30.0 }
  let plot_left = rect.origin.x + 8.0 + label_pad
  let plot_right = rect.max_x() - 8.0
  let plot_top = top + 4.0
  let plot_bottom = bottom - (if small { 4.0 } else { 18.0 })
  if plot_right <= plot_left || plot_bottom <= plot_top {
    return
  }
  let category_count = chart.categories.length().max(1)
  let (low, high) = chart_values_range(chart)
  draw_chart_grid_vertical(
    ctx, low, high, plot_left, plot_right, plot_top, plot_bottom,
  )
  let baseline = chart_value_y(0.0, low, high, plot_top, plot_bottom)
  stroke_segment(
    ctx,
    plot_left,
    baseline,
    plot_right,
    baseline,
    chart_axis_color(),
    1.0,
  )
  for series_index, series in chart.series {
    let color = chart_color(series_index)
    let verbs : Array[@core.PathVerb] = []
    let points : Array[@core.Point] = []
    for value_index, value in series.values {
      if value_index < category_count {
        let x = if category_count == 1 {
          (plot_left + plot_right) / 2.0
        } else {
          plot_left +
          (plot_right - plot_left) *
          value_index.to_double() /
          (category_count - 1).to_double()
        }
        let y = chart_value_y(value, low, high, plot_top, plot_bottom)
        let point = @core.Point::new(x~, y~)
        points.push(point)
        if value_index == 0 {
          verbs.push(@core.PathVerb::MoveTo(point))
        } else {
          verbs.push(@core.PathVerb::LineTo(point))
        }
      }
    }
    if verbs.length() > 0 {
      @views.draw_path(
        ctx,
        @core.PathSpec::new(
          verbs~,
          stroke=Some(@core.Brush::solid(color)),
          stroke_width=2.0,
        ),
      )
    }
    for point in points {
      fill_circle(ctx, point.x, point.y, 2.6, color)
    }
  }
  if !small {
    for category_index, category in chart.categories {
      let x = if category_count == 1 {
        (plot_left + plot_right) / 2.0
      } else {
        plot_left +
        (plot_right - plot_left) *
        category_index.to_double() /
        (category_count - 1).to_double()
      }
      chart_label(
        ctx,
        category,
        @core.Rect::new(
          x=x - 24.0,
          y=plot_bottom + 2.0,
          width=48.0,
          height=16.0,
        ),
        8.0,
        chart_text_color(),
        @core.TextAlign::TextCenter,
      )
    }
  }
  if legend_h > 0.0 {
    draw_chart_legend(
      ctx,
      chart,
      @core.Rect::new(
        x=rect.origin.x,
        y=rect.max_y() - legend_h,
        width=rect.size.width,
        height=legend_h,
      ),
    )
  }
}

///|
fn append_chart_arc(
  verbs : Array[@core.PathVerb],
  center_x : Double,
  center_y : Double,
  radius : Double,
  start : Double,
  end : Double,
) -> Unit {
  let span = end - start
  let segments = if span.abs() > @math.PI / 2.0 {
    (span.abs() / (@math.PI / 2.0)).to_int() + 1
  } else {
    1
  }
  let step = span / segments.to_double()
  let mut index = 0
  while index < segments {
    let angle0 = start + step * index.to_double()
    let angle1 = angle0 + step
    let p0 = @core.Point::new(
      x=center_x + radius * @math.cos(angle0),
      y=center_y + radius * @math.sin(angle0),
    )
    let p1 = @core.Point::new(
      x=center_x + radius * @math.cos(angle1),
      y=center_y + radius * @math.sin(angle1),
    )
    let k = radius * (4.0 / 3.0) * @math.tan(step / 4.0)
    let c1 = @core.Point::new(
      x=p0.x - k * @math.sin(angle0),
      y=p0.y + k * @math.cos(angle0),
    )
    let c2 = @core.Point::new(
      x=p1.x + k * @math.sin(angle1),
      y=p1.y - k * @math.cos(angle1),
    )
    verbs.push(@core.PathVerb::CubicTo(c1, c2, p1))
    index = index + 1
  }
}

///|
fn draw_pie_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoChart,
  rect : @core.Rect,
) -> Unit {
  let top = rect.origin.y + chart_title(ctx, chart, rect)
  let legend_h = chart_legend_height(chart, rect)
  let bottom = rect.max_y() - legend_h - 6.0
  if chart.series.length() == 0 {
    return
  }
  let series = chart.series[0]
  if series.values.length() == 0 {
    return
  }
  let mut total = 0.0
  for value in series.values {
    total = total + value.abs()
  }
  if total <= 0.0 {
    return
  }
  let available = @core.Rect::new(
    x=rect.origin.x + 8.0,
    y=top + 2.0,
    width=rect.size.width - 16.0,
    height=bottom - top - 2.0,
  )
  let radius = (available.size.width.min(available.size.height) / 2.0).max(1.0)
  let center_x = available.origin.x + available.size.width / 2.0
  let center_y = available.origin.y + available.size.height / 2.0
  let mut angle = -@math.PI / 2.0
  for index, value in series.values {
    let span = value.abs() / total * @math.PI * 2.0
    let end = angle + span
    let start_point = @core.Point::new(
      x=center_x + radius * @math.cos(angle),
      y=center_y + radius * @math.sin(angle),
    )
    let verbs : Array[@core.PathVerb] = [
      @core.PathVerb::MoveTo(@core.Point::new(x=center_x, y=center_y)),
      @core.PathVerb::LineTo(start_point),
    ]
    append_chart_arc(verbs, center_x, center_y, radius, angle, end)
    verbs.push(@core.PathVerb::Close)
    @views.draw_path(
      ctx,
      @core.PathSpec::new(
        verbs~,
        fill=Some(@core.Brush::solid(chart_color(index))),
        stroke=Some(@core.Brush::solid(@core.Color::white())),
        stroke_width=1.0,
      ),
    )
    angle = end
  }
  if legend_h > 0.0 {
    draw_chart_legend(
      ctx,
      chart,
      @core.Rect::new(
        x=rect.origin.x,
        y=rect.max_y() - legend_h,
        width=rect.size.width,
        height=legend_h,
      ),
    )
  }
}

///|
/// Paint a MoChart entirely from the MoOffice DTO. The caller supplies the
/// owning shape's frame in canvas pixels; all content is clipped so a chart
/// can never paint outside its shape.
pub fn draw_chart(
  ctx : @views.PaintContext,
  chart : @engine.MoChart,
  rect : @core.Rect,
) -> Unit {
  if rect.size.width < 4.0 || rect.size.height < 4.0 {
    return
  }
  @views.push_clip(ctx, rect)
  @views.fill_rect(ctx, rect, @core.Color::white())
  @views.stroke_rect(ctx, rect, chart_grid_color(), 1.0)
  match chart.kind {
    @engine.MoChartKind::Unsupported(label) => {
      let message = if chart.diagnostic is Some(text) {
        text
      } else {
        "暂不支持此图表类型：" + label
      }
      draw_placeholder(ctx, message, rect)
    }
    @engine.MoChartKind::Bar =>
      if chart.series.length() == 0 {
        draw_placeholder(ctx, "图表没有可绘制数据", rect)
      } else {
        draw_bar_chart(ctx, chart, rect)
      }
    @engine.MoChartKind::Line =>
      if chart.series.length() == 0 {
        draw_placeholder(ctx, "图表没有可绘制数据", rect)
      } else {
        draw_line_chart(ctx, chart, rect)
      }
    @engine.MoChartKind::Pie =>
      if chart.series.length() == 0 {
        draw_placeholder(ctx, "饼图没有可绘制数据", rect)
      } else {
        draw_pie_chart(ctx, chart, rect)
      }
  }
  @views.pop_clip(ctx)
}
