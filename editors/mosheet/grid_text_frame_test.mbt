///|
#cfg(target="native")
fn text_frame_runs(commands : Array[@core.DrawCommand]) -> Array[@core.TextRun] {
  let runs : Array[@core.TextRun] = []
  for command in commands {
    match command {
      @core.DrawCommand::DrawText(run) => runs.push(run)
      _ => ()
    }
  }
  runs
}

///|
#cfg(target="native")
fn text_frame_run(
  runs : Array[@core.TextRun],
  text : String,
) -> @core.TextRun raise {
  for run in runs {
    if run.text == text {
      return run
    }
  }
  fail("text run missing: " + text)
}

///|
#cfg(target="native")
fn assert_close(
  actual : Double,
  expected : Double,
  label : String,
) -> Unit raise {
  if (actual - expected).abs() > 0.000001 {
    fail(
      label +
      ": expected " +
      expected.to_string() +
      ", got " +
      actual.to_string(),
    )
  }
}

///|
#cfg(target="native")
fn assert_condition(condition : Bool, label : String) -> Unit raise {
  if !condition {
    fail(label)
  }
}

///|
#cfg(target="native")
fn assert_vertical_frame(
  run : @core.TextRun,
  rect : @core.Rect,
  label : String,
) -> Unit raise {
  assert_condition(
    run.frame.size.height >= run.font.size * 1.5,
    label + " vertical frame is shorter than the glyph line budget",
  )
  assert_close(run.frame.origin.y, rect.origin.y, label + " frame y")
  assert_close(run.frame.size.height, rect.size.height, label + " frame height")
  assert_condition(
    run.frame.origin.y >= rect.origin.y &&
    run.frame.origin.y + run.frame.size.height <=
    rect.origin.y + rect.size.height + 0.000001,
    label + " text frame leaves its cell or merged rectangle",
  )
}

///|
#cfg(target="native")
fn demo_cell_text_targets() -> Array[(Int32, Int32, String)] {
  [
    (1, 1, "项目"),
    (1, 2, "一月"),
    (2, 2, "120"),
    (3, 2, "95.5"),
    (4, 1, "CJK 测试"),
    (5, 1, "总计"),
    (5, 2, "257.5"),
    (6, 2, "TRUE"),
    (7, 1, "备注"),
    (7, 2, "公式 =SUM(B2:B4) 在公式栏中可见"),
  ]
}

///|
#cfg(target="native")
fn assert_demo_cell_frames(
  sheet : @engine.MoSheet,
  viewport : @mosheet.GridViewport,
  commands : Array[@core.DrawCommand],
  horizontal_padding : Double,
  sheet_metrics : Bool,
) -> Unit raise {
  let metrics = @mosheet.SheetMetrics::new(sheet, viewport.zoom)
  let runs = text_frame_runs(commands)
  for target in demo_cell_text_targets() {
    let (row, col, text) = target
    let rect = if sheet_metrics {
      @mosheet.cell_rect_frozen(metrics, viewport, sheet, row, col)
    } else {
      @mosheet.cell_rect(viewport, row, col)
    }
    let run = text_frame_run(runs, text)
    assert_vertical_frame(run, rect, text)
    assert_close(
      run.frame.origin.x,
      rect.origin.x + horizontal_padding * viewport.zoom,
      text + " frame x",
    )
    assert_close(
      run.frame.size.width,
      (rect.size.width - 8.0 * viewport.zoom).max(1.0),
      text + " frame width",
    )
  }
}

///|
#cfg(target="native")
test "MoSheet cell text frames fit full vertical glyph budgets" {
  let workbook = @engine.MoWorkbook::load(@engine.demo_bytes()) catch {
    error => fail("demo workbook load failed: " + error.to_string())
  }
  let sheet = workbook.sheet_at(1) catch {
    error => fail("demo sheet failed: " + error.to_string())
  }
  let canvases : Array[(Double, Double, Double)] = [
    (1439.0, 643.0, 1.0),
    (719.0, 243.0, 1.0),
    (1439.0, 643.0, 0.5),
    (719.0, 243.0, 0.5),
    (1439.0, 643.0, 2.0),
    (1439.0, 643.0, 2.5),
  ]
  for canvas in canvases {
    let (width, height, zoom) = canvas
    let viewport = @mosheet.GridViewport::new(width, height, zoom~)
    let ctx = @views.PaintContext::new()
    @mosheet.draw_sheet_with(
      ctx,
      workbook,
      1,
      1,
      1,
      1,
      1,
      viewport,
      @core.Rect::new(x=0.0, y=0.0, width~, height~),
    )
    assert_demo_cell_frames(
      sheet,
      viewport,
      @views.PaintContext::finish(ctx),
      4.0,
      true,
    )
  }
}

///|
#cfg(target="native")
test "MoSheet legacy draw_sheet frames fit at desktop and compact scales" {
  let workbook = @engine.MoWorkbook::load(@engine.demo_bytes()) catch {
    error => fail("demo workbook load failed: " + error.to_string())
  }
  let sheet = workbook.sheet_at(1) catch {
    error => fail("demo sheet failed: " + error.to_string())
  }
  let canvases : Array[(Double, Double, Double)] = [
    (1439.0, 643.0, 1.0),
    (719.0, 243.0, 0.5),
    (1439.0, 643.0, 2.0),
  ]
  for canvas in canvases {
    let (width, height, zoom) = canvas
    let viewport = @mosheet.GridViewport::new(width, height, zoom~)
    let ctx = @views.PaintContext::new()
    @mosheet.draw_sheet(
      ctx,
      workbook,
      1,
      1,
      1,
      viewport,
      @core.Rect::new(x=0.0, y=0.0, width~, height~),
    )
    assert_demo_cell_frames(
      sheet,
      viewport,
      @views.PaintContext::finish(ctx),
      5.0,
      false,
    )
  }
}

///|
#cfg(target="native")
fn text_frame_test_cell(
  row : Int32,
  col : Int32,
  raw : String,
  display : String,
  kind : @engine.MoCellKind,
  formula : String?,
  value : @engine.MoCellValue,
  size_pt : Double,
  bold : Bool,
) -> @engine.MoCell {
  let style : @engine.MoCellStyle = {
    ..@engine.MoCellStyle::plain(),
    font_size_pt: Some(size_pt),
    bold,
  }
  {
    address: @engine.MoCellAddress::new(row, col),
    raw,
    display,
    formatted_display: display,
    cached_display: None,
    error: None,
    formula,
    kind,
    style,
    value,
  }
}

///|
#cfg(target="native")
fn text_frame_test_sheet() -> @engine.MoSheet {
  let cells : Map[String, @engine.MoCell] = Map([])
  cells["A1"] = text_frame_test_cell(
    1,
    1,
    "宽列标题",
    "宽列标题",
    @engine.Text,
    None,
    @engine.MoValueText("宽列标题"),
    14.0,
    true,
  )
  cells["A2"] = text_frame_test_cell(
    2,
    1,
    "TRUE",
    "TRUE",
    @engine.Bool,
    None,
    @engine.MoValueBool(true),
    14.0,
    true,
  )
  cells["B2"] = text_frame_test_cell(
    2,
    2,
    "=SUM(B2:B4)",
    "257.5",
    @engine.Formula,
    Some("SUM(B2:B4)"),
    @engine.MoValueFormula("=SUM(B2:B4)"),
    11.0,
    true,
  )
  cells["C2"] = text_frame_test_cell(
    2,
    3,
    "95.5",
    "95.5",
    @engine.Number,
    None,
    @engine.MoValueNumber(95.5),
    12.0,
    false,
  )
  cells["B5"] = text_frame_test_cell(
    5,
    2,
    "42",
    "42",
    @engine.Number,
    None,
    @engine.MoValueNumber(42.0),
    12.0,
    false,
  )
  let rule : @engine.MoConditionalFormat = {
    range: "B5",
    ranges: [@engine.MoCellRange::new(5, 2, 5, 2)],
    kind: @engine.ConditionalUnsupported("dataBar"),
    thresholds: [],
    colors: [],
    icon_style: None,
    operator: @engine.ConditionalNoOperator,
    values: [],
    fill_hex: None,
    font_color_hex: None,
    font_bold: false,
    font_italic: false,
    font_size_pt: None,
    diagnostic: None,
  }
  let merged : @engine.MoMergedRange = {
    sheet_index: 0,
    sheet_name: "text-frame",
    start_row: 3,
    start_col: 1,
    end_row: 4,
    end_col: 2,
    origin_text: Some("合并窄标题"),
    source_range: "A3:B4",
    diagnostic: None,
  }
  {
    name: "text-frame",
    index: 0,
    row_count: 10,
    col_count: 4,
    hidden: false,
    cells,
    row_heights: Map([(1, 30.0), (2, 24.0), (5, 12.0)]),
    col_widths: Map([(1, 18.0), (2, 11.0), (3, 4.0), (4, 62.5)]),
    default_row_height_pt: 15.0,
    default_col_width_chars: 8.0,
    merged_ranges: ["A3:B4"],
    used_range: {
      first_row: 1,
      first_col: 1,
      last_row: 5,
      last_col: 3,
      empty: false,
    },
    charts: [],
    conditional_formats: [rule],
    freeze_panes: @engine.MoFreezePanes::none(),
    merged_cells: [merged],
    data_validations: [],
    comments: [],
    m4_diagnostics: [],
  }
}

///|
#cfg(target="native")
test "MoSheet explicit rows columns merges markers and headers keep frames full" {
  let sheet = text_frame_test_sheet()
  let workbook = @engine.MoWorkbook::load(@engine.sheet_fixture_bytes()) catch {
    error => fail("sheet fixture load failed: " + error.to_string())
  }
  let fixture_sheet = workbook.sheet_at(0) catch {
    error => fail("sheet fixture sheet failed: " + error.to_string())
  }
  let target_cells : Array[(Int32, Int32, String)] = [
    (1, 1, "项目"),
    (1, 2, "一月"),
    (2, 2, "120"),
    (3, 2, "95.5"),
    (5, 2, "257.50"),
    (7, 4, "257.5"),
  ]
  for zoom in [0.5, 1.0, 2.0, 2.5] {
    let metrics = @mosheet.SheetMetrics::new(sheet, zoom)
    assert_close(
      metrics.default_row_height(),
      24.0 * zoom,
      "default row height at zoom " + zoom.to_string(),
    )
    assert_close(
      metrics.row_height(5),
      24.0 * zoom,
      "small explicit row clamps to the vertical text baseline",
    )
    let viewport = @mosheet.GridViewport::new(1200.0, 1200.0, zoom~)
    let ctx = @views.PaintContext::new()
    @mosheet.draw_sheet_with(
      ctx,
      workbook,
      0,
      1,
      1,
      1,
      1,
      viewport,
      @core.Rect::new(x=0.0, y=0.0, width=1200.0, height=1200.0),
    )
    let commands = @views.PaintContext::finish(ctx)
    let runs = text_frame_runs(commands)
    let fixture_metrics = @mosheet.SheetMetrics::new(fixture_sheet, zoom)
    for target in target_cells {
      let (row, col, text) = target
      let rect = @mosheet.cell_rect_frozen(
        fixture_metrics, viewport, fixture_sheet, row, col,
      )
      let run = text_frame_run(runs, text)
      assert_vertical_frame(run, rect, text + " at zoom " + zoom.to_string())
      assert_close(
        run.frame.origin.x,
        rect.origin.x + 4.0 * zoom,
        text + " frame x",
      )
      assert_close(
        run.frame.size.width,
        (rect.size.width - 8.0 * zoom).max(1.0),
        text + " frame width",
      )
    }
    let merged_rect = @mosheet.merged_cell_rect_frozen(
      fixture_metrics,
      viewport,
      fixture_sheet,
      fixture_sheet.merged_cells[0],
    )
    let merged_run = text_frame_run(runs, "合并标题")
    assert_vertical_frame(
      merged_run,
      merged_rect,
      "merged origin at zoom " + zoom.to_string(),
    )
    assert_close(
      merged_run.frame.size.width,
      (merged_rect.size.width - 8.0 * zoom).max(1.0),
      "merged origin frame width",
    )
    let marker_rect = @mosheet.cell_rect_frozen(metrics, viewport, sheet, 5, 2)
    let marker_cell = match sheet.cells.get("B5") {
      Some(cell) => cell
      None => fail("conditional marker cell missing")
    }
    let marker_ctx = @views.PaintContext::new()
    ignore(
      @mosheet.draw_cell_conditional(
        marker_ctx, sheet, marker_cell, 5, 2, marker_rect, zoom,
      ),
    )
    let marker = text_frame_run(
      text_frame_runs(@views.PaintContext::finish(marker_ctx)),
      "!",
    )
    assert_vertical_frame(marker, marker_rect, "conditional marker")
    let column_header = text_frame_run(runs, "A")
    assert_condition(
      column_header.font.size <= 16.0,
      "header font exceeds chrome",
    )
    assert_condition(
      column_header.frame.size.height >= column_header.font.size * 1.5,
      "column header vertical budget is too short",
    )
    assert_close(
      column_header.frame.size.height,
      @mosheet.header_height_px,
      "column header frame height",
    )
    let row_header_rect = @mosheet.cell_rect_frozen(
      fixture_metrics, viewport, fixture_sheet, 10, 1,
    )
    let row_header = text_frame_run(runs, "10")
    assert_condition(
      row_header.frame.size.height >= row_header.font.size * 1.5,
      "row header vertical budget is too short",
    )
    assert_close(
      row_header.frame.size.height,
      row_header_rect.size.height,
      "row header frame height",
    )
  }
}

///|
#cfg(target="native")
fn text_frame_test_series(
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
#cfg(target="native")
fn text_frame_test_chart(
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
#cfg(target="native")
fn assert_chart_text_frames(
  chart : @engine.MoSheetChart,
  zoom : Double,
) -> Unit raise {
  let rect = @core.Rect::new(
    x=10.0,
    y=20.0,
    width=480.0 * zoom,
    height=260.0 * zoom,
  )
  let ctx = @views.PaintContext::new()
  @mosheet.draw_chart_dto(ctx, chart, rect, zoom, false)
  let runs = text_frame_runs(@views.PaintContext::finish(ctx))
  assert_condition(runs.length() > 0, "chart emitted no text frames")
  for run in runs {
    assert_condition(
      run.frame.size.height >= run.font.size * 1.5,
      run.text + " chart frame is shorter than its glyph line budget",
    )
    assert_condition(
      run.frame.origin.x >= rect.origin.x - 0.000001 &&
      run.frame.origin.y >= rect.origin.y - 0.000001 &&
      run.frame.origin.x + run.frame.size.width <=
      rect.origin.x + rect.size.width + 0.000001 &&
      run.frame.origin.y + run.frame.size.height <=
      rect.origin.y + rect.size.height + 0.000001,
      run.text + " chart frame leaves the chart rectangle",
    )
  }
}

///|
#cfg(target="native")
test "MoSheet chart labels fit full glyph line budgets at compact and zoomed scales" {
  let column_chart = text_frame_test_chart(
    @engine.MoSheetChartCol,
    Some("双系列柱状图"),
    ["华东", "华南"],
    [
      text_frame_test_series("一月", [120.0, 95.0]),
      text_frame_test_series("二月", [80.0, 105.0]),
    ],
    None,
  )
  let unsupported = text_frame_test_chart(
    @engine.MoSheetChartUnsupported("scatterChart"),
    None,
    ["甲", "乙"],
    [text_frame_test_series("系列", [1.0, 2.0])],
    Some("图表 XML 损坏：无法解析 plotArea"),
  )
  for zoom in [0.5, 1.0, 2.5] {
    assert_chart_text_frames(column_chart, zoom)
    assert_chart_text_frames(unsupported, zoom)
  }
}
