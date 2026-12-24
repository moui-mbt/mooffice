///|
fn m3_test_series(
  label : String,
  values : Array[Double],
) -> @engine.MoSheetChartSeries {
  let present : Array[Bool] = []
  for _ in values {
    present.push(true)
  }
  { label, values, present, }
}

///|
fn m3_test_chart(
  kind : @engine.MoSheetChartKind,
  title : String?,
  categories : Array[String],
  series : Array[@engine.MoSheetChartSeries],
  diagnostic : String?,
) -> @engine.MoSheetChart {
  {
    kind,
    title,
    categories,
    series,
    frame: {
      anchor: @engine.MoCellAddress::new(2, 5),
      offset_x: 0.0,
      offset_y: 0.0,
      width_px: 480.0,
      height_px: 260.0,
      grid_left_px: 310.0,
      grid_top_px: 26.0,
    },
    source_ranges: [],
    diagnostic,
  }
}

///|
fn m3_test_rule(
  kind : @engine.MoConditionalFormatKind,
  ranges : Array[@engine.MoCellRange],
  colors : Array[String],
  values : Array[String],
  operator : @engine.MoConditionalOperator,
  fill_hex : String?,
  font_color_hex : String?,
  font_bold : Bool,
) -> @engine.MoConditionalFormat {
  let range_text = if ranges.length() > 0 { ranges[0].address() } else { "" }
  {
    range: range_text,
    ranges,
    kind,
    thresholds: [],
    colors,
    icon_style: None,
    operator,
    values,
    fill_hex,
    font_color_hex,
    font_bold,
    font_italic: false,
    font_size_pt: None,
    diagnostic: None,
  }
}

///|
fn m3_test_sheet(
  charts : Array[@engine.MoSheetChart],
  rules : Array[@engine.MoConditionalFormat],
  frozen_rows : Int32,
  frozen_cols : Int32,
) -> @engine.MoSheet {
  let cells : Map[String, @engine.MoCell] = Map([])
  let top_left = if frozen_rows > 0 || frozen_cols > 0 {
    @engine.MoCellAddress::new(frozen_rows + 1, frozen_cols + 1).ref_name()
  } else {
    ""
  }
  {
    name: "M3 渲染测试",
    index: 0,
    row_count: 100,
    col_count: 20,
    hidden: false,
    cells,
    row_heights: Map([]),
    col_widths: Map([]),
    default_row_height_pt: 15.0,
    default_col_width_chars: 8.0,
    merged_ranges: [],
    used_range: {
      first_row: 0,
      first_col: 0,
      last_row: 0,
      last_col: 0,
      empty: true,
    },
    charts,
    conditional_formats: rules,
    freeze_panes: {
      frozen_rows,
      frozen_cols,
      top_left_cell: top_left,
      active_pane: "",
      selection: [],
      split_mode: false,
      diagnostic: None,
    },
    merged_cells: [],
    data_validations: [],
    comments: [],
    m4_diagnostics: [],
  }
}

///|
fn m3_test_number_cell(
  row : Int32,
  col : Int32,
  value : Double,
) -> @engine.MoCell {
  {
    address: @engine.MoCellAddress::new(row, col),
    raw: value.to_string(),
    display: value.to_string(),
    formatted_display: value.to_string(),
    cached_display: None,
    error: None,
    formula: None,
    kind: @engine.Number,
    style: @engine.MoCellStyle::plain(),
    value: @engine.MoValueNumber(value),
  }
}

///|
fn m3_test_threshold_number(value : Double) -> @engine.MoConditionalThreshold {
  { kind: @engine.ConditionalThresholdNumber, value: Some(value), text: None, }
}

///|
fn m3_test_threshold_percent(value : Double) -> @engine.MoConditionalThreshold {
  { kind: @engine.ConditionalThresholdPercent, value: Some(value), text: None, }
}

///|
fn m3_command_color_count(
  commands : Array[@core.DrawCommand],
  color : @core.Color,
) -> Int32 {
  let mut count = 0
  for command in commands {
    match command {
      @core.DrawCommand::FillRect(_, value) =>
        if value == color {
          count = count + 1
        }
      @core.DrawCommand::StrokeRect(_, value, _) =>
        if value == color {
          count = count + 1
        }
      @core.DrawCommand::DrawPath(spec) => {
        match spec.fill {
          Some(@core.Solid(value)) => if value == color { count = count + 1 }
          _ => ()
        }
        match spec.stroke {
          Some(@core.Solid(value)) => if value == color { count = count + 1 }
          _ => ()
        }
      }
      _ => ()
    }
  }
  count
}

///|
fn m3_command_texts(commands : Array[@core.DrawCommand]) -> Array[String] {
  let texts : Array[String] = []
  for command in commands {
    match command {
      @core.DrawCommand::DrawText(run) => texts.push(run.text)
      _ => ()
    }
  }
  texts
}

///|
fn m3_text_contains(texts : Array[String], needle : String) -> Bool {
  for text in texts {
    if text == needle || text.contains(needle) {
      return true
    }
  }
  false
}

///|
test "M3 Col Bar Line and Pie DTO render non-empty clipped paint commands" {
  let blue = @mosheet.m3_chart_palette[0]
  let orange = @mosheet.m3_chart_palette[1]
  let green = @mosheet.m3_chart_palette[2]
  let categories = ["华东", "华南"]
  let col = m3_test_chart(
    @engine.MoSheetChartCol,
    Some("双系列柱状图"),
    categories,
    [
      m3_test_series("一月", [120.0, 95.0]),
      m3_test_series("二月", [80.0, 105.0]),
    ],
    None,
  )
  let bar = m3_test_chart(
    @engine.MoSheetChartBar,
    Some("条形图"),
    categories,
    [
      m3_test_series("一月", [120.0, 95.0]),
      m3_test_series("二月", [80.0, 105.0]),
    ],
    None,
  )
  let line = m3_test_chart(
    @engine.MoSheetChartLine,
    Some("季度趋势"),
    ["Q1", "Q2", "Q3"],
    [m3_test_series("销量", [40.0, 75.0, 110.0])],
    None,
  )
  let pie = m3_test_chart(
    @engine.MoSheetChartPie,
    Some("渠道占比"),
    ["线上", "线下", "伙伴", "直销"],
    [m3_test_series("占比", [45.0, 30.0, 15.0, 10.0])],
    None,
  )
  let rect = @core.Rect::new(x=40.0, y=30.0, width=480.0, height=260.0)
  let charts : Array[@engine.MoSheetChart] = [col, bar, line, pie]
  let kinds : Array[@engine.MoSheetChartKind] = [
    @engine.MoSheetChartCol,
    @engine.MoSheetChartBar,
    @engine.MoSheetChartLine,
    @engine.MoSheetChartPie,
  ]
  for index, chart in charts {
    let ctx = @views.PaintContext::new()
    @mosheet.draw_chart_dto(ctx, chart, rect, 1.0, index == 0)
    let commands = @views.PaintContext::finish(ctx)
    assert_true(commands.length() > 10)
    let mut pushes = 0
    let mut pops = 0
    let mut paths = 0
    for command in commands {
      match command {
        @core.DrawCommand::PushClip(_) => pushes = pushes + 1
        @core.DrawCommand::PopClip => pops = pops + 1
        @core.DrawCommand::DrawPath(_) => paths = paths + 1
        _ => ()
      }
    }
    assert_eq(pushes, 1)
    assert_eq(pops, 1)
    let texts = m3_command_texts(commands)
    assert_true(texts.length() > 0)
    match kinds[index] {
      @engine.MoSheetChartCol => {
        assert_true(m3_command_color_count(commands, blue) >= 2)
        assert_true(m3_command_color_count(commands, orange) >= 2)
        assert_true(m3_text_contains(texts, "华东"))
      }
      @engine.MoSheetChartBar => {
        assert_true(m3_command_color_count(commands, blue) >= 2)
        assert_true(m3_command_color_count(commands, orange) >= 2)
        assert_true(m3_text_contains(texts, "华南"))
      }
      @engine.MoSheetChartLine => {
        assert_true(m3_command_color_count(commands, blue) >= 2)
        assert_true(paths >= 1)
        assert_true(m3_text_contains(texts, "Q2"))
      }
      @engine.MoSheetChartPie => {
        assert_true(m3_command_color_count(commands, blue) >= 1)
        assert_true(m3_command_color_count(commands, orange) >= 1)
        assert_true(m3_command_color_count(commands, green) >= 1)
        assert_true(paths >= 4)
        assert_true(m3_text_contains(texts, "伙伴"))
        assert_true(m3_text_contains(texts, "直销"))
      }
      @engine.MoSheetChartUnsupported(_) => fail("unexpected unsupported chart")
    }
  }
}

///|
test "M3 unsupported chart keeps frame and diagnostic badge readable" {
  let chart = m3_test_chart(
    @engine.MoSheetChartUnsupported("scatterChart"),
    None,
    ["A", "B"],
    [m3_test_series("S", [1.0, 2.0])],
    Some("图表 XML 损坏：无法解析 plotArea"),
  )
  let ctx = @views.PaintContext::new()
  @mosheet.draw_chart_dto(
    ctx,
    chart,
    @core.Rect::new(x=10.0, y=10.0, width=360.0, height=200.0),
    1.0,
    false,
  )
  let commands = @views.PaintContext::finish(ctx)
  let texts = m3_command_texts(commands)
  assert_true(m3_text_contains(texts, "暂不支持此图表类型"))
  assert_true(m3_text_contains(texts, "诊断"))
  assert_true(m3_text_contains(texts, "无法解析"))
}

///|
test "M3 chart frame follows scroll and freeze coordinates" {
  let chart = m3_test_chart(
    @engine.MoSheetChartCol,
    Some("冻结"),
    ["A", "B"],
    [m3_test_series("S", [1.0, 2.0])],
    None,
  )
  let sheet = m3_test_sheet([chart], [], 1, 1)
  let metrics = @mosheet.SheetMetrics::new(sheet, 1.0)
  let viewport = @mosheet.GridViewport::new(
    900.0,
    520.0,
    scroll_x=64.0,
    scroll_y=24.0,
  )
  let rect = @mosheet.chart_rect_local(metrics, viewport, sheet, chart)
  // E2 anchor: col E is outside the frozen first column and row 2 is below
  // the frozen first row, so both offsets follow scroll.
  assert_eq(rect.origin.x, 54.0 + 256.0 - 64.0)
  assert_eq(rect.origin.y, 26.0 + 24.0 - 24.0)
  let frozen_rect = @mosheet.cell_rect_frozen(metrics, viewport, sheet, 1, 1)
  assert_eq(frozen_rect.origin.x, 54.0)
  assert_eq(frozen_rect.origin.y, 26.0)
  let scrolled_rect = @mosheet.cell_rect_frozen(metrics, viewport, sheet, 4, 4)
  assert_eq(scrolled_rect.origin.x, 54.0 + 192.0 - 64.0)
  assert_eq(scrolled_rect.origin.y, 26.0 + 72.0 - 24.0)
  let hit = @mosheet.hit_test_chart(metrics, viewport, sheet, 260.0, 80.0)
  assert_true(hit is Some(_))
  let frozen_hit = @mosheet.hit_test_cell_frozen(
    metrics,
    viewport,
    sheet,
    54.0 + 4.0,
    26.0 + 4.0,
  )
  match frozen_hit {
    Some(address) => {
      assert_eq(address.row, 1)
      assert_eq(address.col, 1)
    }
    None => fail("frozen cell hit test missed")
  }
  let scroll_hit = @mosheet.hit_test_cell_frozen(
    metrics,
    viewport,
    sheet,
    54.0 + 64.0 + 4.0,
    26.0 + 24.0 + 4.0,
  )
  match scroll_hit {
    Some(address) => {
      assert_eq(address.row, 3)
      assert_eq(address.col, 3)
    }
    None => fail("scrolled cell hit test missed")
  }
}

///|
test "M3 visible range and scroll clamps keep frozen rows and columns" {
  let sheet = m3_test_sheet([], [], 1, 1)
  let metrics = @mosheet.SheetMetrics::new(sheet, 1.0)
  let viewport = @mosheet.GridViewport::new(
    900.0,
    520.0,
    scroll_x=200.0,
    scroll_y=100.0,
  )
  let (first_row, _last_row, first_col, _last_col) = @mosheet.visible_range_frozen(
    metrics, viewport, sheet,
  )
  assert_eq(first_row, 1)
  assert_eq(first_col, 1)
  let (scroll_x, scroll_y) = @mosheet.clamp_scroll_frozen(
    metrics, viewport, sheet,
  )
  assert_true(scroll_x >= 0.0)
  assert_true(scroll_y >= 0.0)
  let (kept_x, kept_y) = @mosheet.ensure_visible_frozen(
    metrics, viewport, sheet, 1, 1,
  )
  assert_eq(kept_x, scroll_x)
  assert_eq(kept_y, scroll_y)
}

///|
test "M3 conditional formats paint bars scales icons and cellIs emphasis" {
  let bar_rule = m3_test_rule(
    @engine.ConditionalDataBar,
    [@engine.MoCellRange::new(2, 2, 3, 2)],
    ["638EC6"],
    [],
    @engine.ConditionalNoOperator,
    None,
    None,
    false,
  )
  let scale_rule = m3_test_rule(
    @engine.ConditionalColorScale,
    [@engine.MoCellRange::new(2, 3, 3, 3)],
    ["F8696B", "FFEB84", "63BE7B"],
    [],
    @engine.ConditionalNoOperator,
    None,
    None,
    false,
  )
  let icon_rule = {
    ..m3_test_rule(
      @engine.ConditionalIconSet,
      [@engine.MoCellRange::new(6, 2, 8, 2)],
      [],
      [],
      @engine.ConditionalNoOperator,
      None,
      None,
      false,
    ),
    thresholds: [
      m3_test_threshold_number(0.0),
      m3_test_threshold_percent(33.0),
      m3_test_threshold_percent(67.0),
    ],
  }
  let cell_rule = m3_test_rule(
    @engine.ConditionalCellIs,
    [@engine.MoCellRange::new(11, 2, 14, 2)],
    [],
    ["30"],
    @engine.ConditionalGreaterThan,
    Some("FFC7CE"),
    Some("9C0006"),
    true,
  )
  let sheet = m3_test_sheet(
    [],
    [bar_rule, scale_rule, icon_rule, cell_rule],
    1,
    1,
  )
  let cell = m3_test_number_cell(2, 2, 120.0)
  let rect = @core.Rect::new(x=100.0, y=100.0, width=64.0, height=20.0)

  let ctx = @views.PaintContext::new()
  let (font, bold) = @mosheet.draw_cell_conditional(
    ctx, sheet, cell, 2, 2, rect, 1.0,
  )
  let commands = @views.PaintContext::finish(ctx)
  let bar_color = match @mosheet.style_fill("638EC6") {
    Some(color) => color
    None => fail("data bar color did not parse")
  }
  assert_true(m3_command_color_count(commands, bar_color) >= 1)
  assert_true(font is None)
  assert_false(bold)

  let scale_cell = m3_test_number_cell(2, 3, 92.5)
  let scale_ctx = @views.PaintContext::new()
  let _ = @mosheet.draw_cell_conditional(
    scale_ctx, sheet, scale_cell, 2, 3, rect, 1.0,
  )
  let scale_commands = @views.PaintContext::finish(scale_ctx)
  let mut fills = 0
  for command in scale_commands {
    match command {
      @core.DrawCommand::FillRect(_, _) => fills = fills + 1
      _ => ()
    }
  }
  assert_true(fills >= 1)

  let icon_cell = m3_test_number_cell(6, 2, 100.0)
  let icon_ctx = @views.PaintContext::new()
  let _ = @mosheet.draw_cell_conditional(
    icon_ctx, sheet, icon_cell, 6, 2, rect, 1.0,
  )
  let icon_commands = @views.PaintContext::finish(icon_ctx)
  let green = @core.Color::rgba(r=0.16, g=0.62, b=0.30)
  assert_true(m3_command_color_count(icon_commands, green) >= 1)

  let cell_ctx = @views.PaintContext::new()
  let (cell_font, cell_bold) = @mosheet.draw_cell_conditional(
    cell_ctx,
    sheet,
    m3_test_number_cell(11, 2, 45.0),
    11,
    2,
    rect,
    1.0,
  )
  let cell_commands = @views.PaintContext::finish(cell_ctx)
  let fill = match @mosheet.style_fill("FFC7CE") {
    Some(color) => color
    None => fail("cellIs fill did not parse")
  }
  assert_true(m3_command_color_count(cell_commands, fill) >= 1)
  assert_true(cell_bold)
  match cell_font {
    Some(color) => {
      assert_eq((color.r * 255.0 + 0.5).to_int(), 156)
      assert_eq((color.g * 255.0 + 0.5).to_int(), 0)
      assert_eq((color.b * 255.0 + 0.5).to_int(), 6)
    }
    None => fail("cellIs font color was not resolved")
  }
}

///|
#cfg(target="native")
test "M3 draw_sheet_with paints fixture chart CF freeze and selection" {
  let workbook = @engine.MoWorkbook::load(@engine.sheet_m3_fixture_bytes()) catch {
    error => fail("M3 fixture load failed: " + error.to_string())
  }
  let ctx = @views.PaintContext::new()
  @mosheet.draw_sheet_with(
    ctx,
    workbook,
    3,
    2,
    2,
    3,
    2,
    @mosheet.GridViewport::new(900.0, 520.0),
    @core.Rect::new(x=0.0, y=0.0, width=900.0, height=520.0),
    selected_chart=Some(0),
  )
  let commands = @views.PaintContext::finish(ctx)
  assert_true(commands.length() > 40)
  let texts = m3_command_texts(commands)
  assert_true(m3_text_contains(texts, "双系列柱状图"))
  assert_true(m3_text_contains(texts, "华东"))
  let blue = @mosheet.m3_chart_palette[0]
  assert_true(m3_command_color_count(commands, blue) >= 1)
  let selection = @core.Color::rgba(r=0.10, g=0.48, b=0.91, a=0.14)
  assert_true(m3_command_color_count(commands, selection) >= 1)
}
