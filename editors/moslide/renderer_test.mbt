///|
test "fit_scale letterboxes the wide slide inside the canvas" {
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=500.0)
  let scale = @moslide.fit_scale(12192000L, 6858000L, frame, 20.0)
  assert_true(scale > 0.0)
  assert_true(scale < 1.0)
  let page = @moslide.slide_rect(12192000L, 6858000L, frame)
  assert_true(page.size.width <= 1000.0)
  assert_true(page.size.height <= 500.0)
}

///|
test "shape_px_rect maps EMU through the slide origin" {
  let shape : @engine.MoShape = {
    id: 2,
    name: "Title",
    frame: {
      x_emu: 100L,
      y_emu: 200L,
      cx_emu: 300L,
      cy_emu: 400L,
      rotation_deg: 0.0,
      flip_h: false,
      flip_v: false,
    },
    kind: @engine.Text,
    fill: @engine.NoFill,
    line: None,
    paragraphs: [],
    image: None,
    chart: None,
    table: None,
    z: 0,
  }
  let rect = @moslide.shape_px_rect(shape, 0.5, 10.0, 20.0)
  inspect(rect.origin.x, content="60")
  inspect(rect.origin.y, content="120")
  inspect(rect.size.width, content="150")
  inspect(rect.size.height, content="200")
}

///|
test "text font honors run-level bold, italic, and size" {
  let run : @engine.MoRun = {
    text: "标题",
    font_size_pt: 18.0,
    color: None,
    bold: true,
    italic: true,
    underline: false,
    font_family: Some("Noto Sans CJK SC"),
  }
  let font = @moslide.text_font(Some(run), 24.0)
  inspect(font.size, content="24")
  inspect(font.weight, content="700")
  inspect(font.style == @core.FontStyle::Italic, content="true")
}

///|
fn test_shape(
  id : Int32,
  x : Int64,
  y : Int64,
  cx : Int64,
  cy : Int64,
  kind : @engine.MoShapeKind,
) -> @engine.MoShape {
  {
    id,
    name: "Shape",
    frame: {
      x_emu: x,
      y_emu: y,
      cx_emu: cx,
      cy_emu: cy,
      rotation_deg: 0.0,
      flip_h: false,
      flip_v: false,
    },
    kind,
    fill: @engine.NoFill,
    line: None,
    paragraphs: [],
    image: None,
    chart: None,
    table: None,
    z: 0,
  }
}

///|
test "hit_test_shape returns the topmost overlapping shape and misses empty space" {
  let lower = test_shape(10, 0L, 0L, 1000L, 1000L, @engine.Rect)
  let upper = test_shape(20, 0L, 0L, 1000L, 1000L, @engine.Ellipse)
  let slide : @engine.MoSlide = {
    title: Some("Hit test"),
    background: @engine.Solid(@engine.MoColor::white()),
    shapes: [lower, upper],
    transition: None,
    notes: @engine.MoNotes::empty(),
    animations: [],
    animation_diagnostic: None,
  }
  inspect(
    @moslide.hit_test_shape(slide, 500.0, 500.0, 1.0, 0.0, 0.0) == Some(20),
    content="true",
  )
  inspect(
    @moslide.hit_test_shape(slide, 1500.0, 1500.0, 1.0, 0.0, 0.0) is None,
    content="true",
  )
}

///|
test "hit_test_shape keeps zero-height lines selectable with tolerance" {
  let line = test_shape(30, 100L, 200L, 600L, 0L, @engine.Line)
  let slide : @engine.MoSlide = {
    title: None,
    background: @engine.NoFill,
    shapes: [line],
    transition: None,
    notes: @engine.MoNotes::empty(),
    animations: [],
    animation_diagnostic: None,
  }
  inspect(
    @moslide.hit_test_shape(slide, 300.0, 204.0, 1.0, 0.0, 0.0) == Some(30),
    content="true",
  )
  inspect(
    @moslide.hit_test_shape(slide, 300.0, 220.0, 1.0, 0.0, 0.0) is None,
    content="true",
  )
}

///|
test "handle_points exposes eight ordered handles and hit_test_handle matches them" {
  let shape = test_shape(7, 100L, 100L, 200L, 100L, @engine.Rect)
  let rect = @moslide.shape_px_rect(shape, 1.0, 0.0, 0.0)
  let points = @moslide.handle_points(rect)
  inspect(points.length(), content="8")
  let expected = [
    @moslide.TopLeft,
    @moslide.Top,
    @moslide.TopRight,
    @moslide.Right,
    @moslide.BottomRight,
    @moslide.Bottom,
    @moslide.BottomLeft,
    @moslide.Left,
  ]
  for index, entry in points {
    let (handle, point) = entry
    inspect(handle == expected[index], content="true")
    let hit = @moslide.hit_test_handle(shape, point.x, point.y, 1.0, 0.0, 0.0)
    inspect(hit == Some(handle), content="true")
  }
  inspect(
    @moslide.hit_test_handle(shape, 200.0, 150.0, 1.0, 0.0, 0.0) is None,
    content="true",
  )
}

///|
fn chart_command_color_count(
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
      @core.DrawCommand::DrawPath(spec) =>
        match spec.fill {
          Some(@core.Solid(value)) => if value == color { count = count + 1 }
          _ => ()
        }
      _ => ()
    }
  }
  count
}

///|
fn chart_test_chart(
  kind : @engine.MoChartKind,
  categories : Array[String],
  series : Array[@engine.MoChartSeries],
) -> @engine.MoChart {
  {
    kind,
    title: Some("图表渲染测试"),
    categories,
    series,
    frame: {
      x_emu: 0L,
      y_emu: 0L,
      cx_emu: 5000000L,
      cy_emu: 3000000L,
      rotation_deg: 0.0,
      flip_h: false,
      flip_v: false,
    },
    horizontal_bars: false,
    diagnostic: None,
    part_name: "",
  }
}

///|
test "chart renderer emits clipped multi-color bar line and pie paint commands" {
  let rect = @core.Rect::new(x=40.0, y=30.0, width=480.0, height=320.0)
  let bar = chart_test_chart(@engine.Bar, ["一月", "二月", "三月"], [
    @engine.MoChartSeries::{ label: "收入", values: [7.0, 9.0, 12.0], },
    @engine.MoChartSeries::{ label: "成本", values: [4.0, 6.0, 8.0], },
  ])
  let line = chart_test_chart(@engine.Line, ["Q1", "Q2", "Q3"], [
    @engine.MoChartSeries::{ label: "完成量", values: [42.0, 68.0, 91.0], },
  ])
  let pie = chart_test_chart(
    @engine.Pie,
    ["产品A", "产品B", "产品C", "产品D"],
    [
      @engine.MoChartSeries::{
        label: "销量",
        values: [35.0, 25.0, 20.0, 20.0],
      },
    ],
  )
  let blue = @core.Color::rgba(r=0.16, g=0.47, b=0.84, a=1.0)
  let orange = @core.Color::rgba(r=0.93, g=0.43, b=0.18, a=1.0)
  let green = @core.Color::rgba(r=0.16, g=0.66, b=0.48, a=1.0)
  for chart in [bar, line, pie] {
    let ctx = @views.PaintContext::new()
    @moslide.draw_chart(ctx, chart, rect)
    let commands = @views.PaintContext::finish(ctx)
    inspect(commands.length() > 7, content="true")
    let mut pushes = 0
    let mut pops = 0
    let mut text_commands = 0
    let mut paths = 0
    for command in commands {
      match command {
        @core.DrawCommand::PushClip(_) => pushes = pushes + 1
        @core.DrawCommand::PopClip => pops = pops + 1
        @core.DrawCommand::DrawText(_) => text_commands = text_commands + 1
        @core.DrawCommand::DrawPath(_) => paths = paths + 1
        _ => ()
      }
    }
    inspect(pushes, content="1")
    inspect(pops, content="1")
    inspect(text_commands > 0, content="true")
    let blue_count = chart_command_color_count(commands, blue)
    match chart.kind {
      @engine.MoChartKind::Bar => {
        inspect(blue_count >= 3, content="true")
        inspect(
          chart_command_color_count(commands, orange) >= 3,
          content="true",
        )
      }
      @engine.MoChartKind::Line => {
        inspect(blue_count >= 1, content="true")
        inspect(paths >= 2, content="true")
      }
      @engine.MoChartKind::Pie => {
        inspect(blue_count >= 1, content="true")
        inspect(
          chart_command_color_count(commands, orange) >= 1,
          content="true",
        )
        inspect(chart_command_color_count(commands, green) >= 1, content="true")
        inspect(paths >= 4, content="true")
      }
      _ => fail("unexpected chart kind")
    }
  }
}

///|
fn renderer_text_count(
  commands : Array[@core.DrawCommand],
  text : String,
) -> Int32 {
  let mut count = 0
  for command in commands {
    match command {
      @core.DrawCommand::DrawText(run) =>
        if run.text == text {
          count = count + 1
        }
      _ => ()
    }
  }
  count
}

///|
fn renderer_text_run(
  commands : Array[@core.DrawCommand],
  text : String,
) -> @core.TextRun? {
  for command in commands {
    match command {
      @core.DrawCommand::DrawText(run) =>
        if run.text == text {
          return Some(run)
        }
      _ => ()
    }
  }
  None
}

///|
fn renderer_has_clip_rect(
  commands : Array[@core.DrawCommand],
  rect : @core.Rect,
) -> Bool {
  for command in commands {
    match command {
      @core.DrawCommand::PushClip(value) => if value == rect { return true }
      _ => ()
    }
  }
  false
}

///|
fn renderer_shape_by_id(
  slide : @engine.MoSlide,
  shape_id : Int32,
) -> @engine.MoShape? {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return Some(shape)
    }
  }
  None
}

///|
fn renderer_demo_table(
  slide : @engine.MoSlide,
  shape_id : Int32,
) -> (@engine.MoShape, @engine.MoTable) raise {
  let shape = match renderer_shape_by_id(slide, shape_id) {
    Some(shape) => shape
    None => fail("demo table shape missing")
  }
  let table = match shape.table {
    Some(table) => table
    None => fail("demo table DTO missing")
  }
  (shape, table)
}

///|
test "table renderer paints a real grid and merged origin text once" {
  let document = @engine.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let slide = document.slide_at(0) catch { error => fail(error.to_string()) }
  let (shape, table) = renderer_demo_table(slide, 9)
  inspect(table.rows, content="3")
  inspect(table.cols, content="3")
  inspect(table.col_widths_emu.length(), content="3")
  inspect(table.row_heights_emu.length(), content="3")
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0)
  let ctx = @views.PaintContext::new()
  @moslide.draw_slide(
    ctx,
    slide,
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
  )
  let commands = @views.PaintContext::finish(ctx)
  inspect(commands.length() > 10, content="true")
  inspect(renderer_text_count(commands, "合并单元格"), content="1")
  inspect(renderer_text_count(commands, "区域"), content="1")
  inspect(renderer_text_count(commands, "华东"), content="1")
  let mut paths = 0
  for command in commands {
    match command {
      @core.DrawCommand::DrawPath(_) => paths = paths + 1
      _ => ()
    }
  }
  inspect(paths >= 8, content="true")
  let scale = @moslide.fit_scale(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
    28.0,
  )
  let page = @moslide.slide_rect(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
  )
  let table_rect = @moslide.shape_px_rect(
    shape,
    scale,
    page.origin.x,
    page.origin.y,
  )
  inspect(renderer_has_clip_rect(commands, table_rect), content="true")
  let mut merged_frame_inside = false
  for command in commands {
    match command {
      @core.DrawCommand::DrawText(run) =>
        if run.text == "合并单元格" {
          merged_frame_inside = run.frame.origin.x >= table_rect.origin.x - 0.01 &&
            run.frame.origin.y >= table_rect.origin.y - 0.01 &&
            run.frame.max_x() <= table_rect.max_x() + 0.01 &&
            run.frame.max_y() <= table_rect.max_y() + 0.01
        }
      _ => ()
    }
  }
  inspect(merged_frame_inside, content="true")
}

///|
test "single-run text frames use the available line box" {
  let document = @engine.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let slide = document.slide_at(0) catch { error => fail(error.to_string()) }
  for
    frame in [
      @core.Rect::new(x=0.0, y=0.0, width=938.0, height=717.0),
      @core.Rect::new(x=0.0, y=0.0, width=354.0, height=317.0),
    ] {
    let ctx = @views.PaintContext::new()
    @moslide.draw_slide(
      ctx,
      slide,
      document.slide_width_emu(),
      document.slide_height_emu(),
      frame,
    )
    let commands = @views.PaintContext::finish(ctx)
    let scale = @moslide.fit_scale(
      document.slide_width_emu(),
      document.slide_height_emu(),
      frame,
      28.0,
    )
    let page = @moslide.slide_rect(
      document.slide_width_emu(),
      document.slide_height_emu(),
      frame,
    )
    let title = match renderer_shape_by_id(slide, 2) {
      Some(shape) => shape
      None => fail("title shape missing")
    }
    let title_rect = @moslide.shape_px_rect(
      title,
      scale,
      page.origin.x,
      page.origin.y,
    )
    let title_run = match renderer_text_run(commands, "MoOffice M0") {
      Some(run) => run
      None => fail("title text run missing")
    }
    let title_width = title_rect.size.width - 4.0
    inspect(
      (title_run.frame.size.width - title_width).abs() < 0.01,
      content="true",
    )
    inspect(
      (title_run.frame.origin.x - title_rect.origin.x - 2.0).abs() < 0.01,
      content="true",
    )
    let (_, table) = renderer_demo_table(slide, 9)
    for cell_spec in [("120", 2, 1), ("95", 2, 2)] {
      let (text, row, col) = cell_spec
      let cell = match
        @moslide.table_cell_px_rect(
          table,
          row,
          col,
          scale,
          page.origin.x,
          page.origin.y,
        ) {
        Some(rect) => rect
        None => fail("table cell missing: " + text)
      }
      let run = match renderer_text_run(commands, text) {
        Some(run) => run
        None => fail("table text run missing: " + text)
      }
      let content_width = (cell.size.width - 6.0).max(1.0)
      inspect(
        (run.frame.size.width - content_width).abs() < 0.01,
        content="true",
      )
      inspect(
        (run.frame.origin.x - cell.origin.x - 3.0).abs() < 0.01,
        content="true",
      )
    }
  }
}

///|
test "table cell geometry scales with the grid and merged spans" {
  let document = @engine.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let slide = document.slide_at(0) catch { error => fail(error.to_string()) }
  let (_, table) = renderer_demo_table(slide, 9)
  let origin_x = 100.0
  let origin_y = 50.0
  let scale = 0.5
  let cell = match
    @moslide.table_cell_px_rect(table, 0, 0, scale, origin_x, origin_y) {
    Some(rect) => rect
    None => fail("cell rect missing")
  }
  inspect(
    cell.origin.x == origin_x + table.frame.x_emu.to_double() * scale,
    content="true",
  )
  inspect(
    cell.origin.y == origin_y + table.frame.y_emu.to_double() * scale,
    content="true",
  )
  inspect(cell.size.width == 1600000.0 * scale, content="true")
  inspect(cell.size.height == 550000.0 * scale, content="true")
  let merged = match
    @moslide.table_cell_px_rect(table, 1, 1, scale, origin_x, origin_y) {
    Some(rect) => rect
    None => fail("merged cell rect missing")
  }
  inspect(merged.size.width == 3800000.0 * scale, content="true")
  inspect(merged.size.height == 550000.0 * scale, content="true")
  inspect(
    merged.origin.x ==
    origin_x + (table.frame.x_emu + 1600000L).to_double() * scale,
    content="true",
  )
  let hit = @moslide.hit_test_table_cell(
    table,
    merged.max_x() - 1.0,
    merged.max_y() - 1.0,
    scale,
    origin_x,
    origin_y,
  )
  inspect(hit == Some((1, 1)), content="true")
  inspect(
    @moslide.hit_test_table_cell(
      table,
      origin_x - 10.0,
      origin_y - 10.0,
      scale,
      origin_x,
      origin_y,
    )
    is None,
    content="true",
  )
}

///|
fn renderer_preview_commands(
  document : @engine.PptxDocument,
  slide : @engine.MoSlide,
  step : Int32,
  progress : Double,
) -> Array[@core.DrawCommand] {
  let ctx = @views.PaintContext::new()
  @moslide.draw_slide_preview(
    ctx,
    slide,
    document.slide_width_emu(),
    document.slide_height_emu(),
    @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0),
    step,
    progress,
  )
  @views.PaintContext::finish(ctx)
}

///|
test "animation preview reveals steps in order and restores the static slide" {
  let document = @engine.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let slide = document.slide_at(0) catch { error => fail(error.to_string()) }
  inspect(slide.animations.length(), content="3")
  inspect(slide.animations[0].target_shape_id, content="2")
  inspect(slide.animations[1].target_shape_id, content="9")
  inspect(slide.animations[2].target_shape_id, content="3")

  let start = renderer_preview_commands(document, slide, 0, 0.0)
  inspect(renderer_text_count(start, "MoOffice M0"), content="0")
  inspect(renderer_text_count(start, "合并单元格"), content="0")
  inspect(renderer_text_count(start, "MoSlide 演示 · "), content="0")

  let fading = renderer_preview_commands(document, slide, 0, 0.5)
  inspect(renderer_text_count(fading, "MoOffice M0"), content="1")
  inspect(renderer_text_count(fading, "合并单元格"), content="0")
  let mut half_opacity = false
  for command in fading {
    match command {
      @core.DrawCommand::PushOpacity(value) =>
        if value == 0.5 {
          half_opacity = true
        }
      _ => ()
    }
  }
  inspect(half_opacity, content="true")

  let fly_start = renderer_preview_commands(document, slide, 1, 0.0)
  inspect(renderer_text_count(fly_start, "MoOffice M0"), content="1")
  inspect(renderer_text_count(fly_start, "合并单元格"), content="0")
  let flying = renderer_preview_commands(document, slide, 1, 0.5)
  inspect(renderer_text_count(flying, "合并单元格"), content="1")
  inspect(renderer_text_count(flying, "MoSlide 演示 · "), content="0")
  let mut fly_transform = false
  for command in flying {
    match command {
      @core.DrawCommand::PushTransform(value) =>
        if value.tx > 0.0 {
          fly_transform = true
        }
      _ => ()
    }
  }
  inspect(fly_transform, content="true")

  let wipe = renderer_preview_commands(document, slide, 2, 0.5)
  inspect(renderer_text_count(wipe, "合并单元格"), content="1")
  inspect(renderer_text_count(wipe, "MoSlide 演示 · "), content="1")
  let scale = @moslide.fit_scale(
    document.slide_width_emu(),
    document.slide_height_emu(),
    @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0),
    28.0,
  )
  let page = @moslide.slide_rect(
    document.slide_width_emu(),
    document.slide_height_emu(),
    @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0),
  )
  let subtitle = match renderer_shape_by_id(slide, 3) {
    Some(shape) => shape
    None => fail("subtitle shape missing")
  }
  let subtitle_rect = @moslide.shape_px_rect(
    subtitle,
    scale,
    page.origin.x,
    page.origin.y,
  )
  let expected_wipe = @core.Rect::new(
    x=subtitle_rect.origin.x,
    y=subtitle_rect.origin.y,
    width=subtitle_rect.size.width,
    height=subtitle_rect.size.height * 0.5,
  )
  let mut wipe_clip = false
  for command in wipe {
    match command {
      @core.DrawCommand::PushClip(rect) =>
        if rect == expected_wipe {
          wipe_clip = true
        }
      _ => ()
    }
  }
  inspect(wipe_clip, content="true")

  let ctx = @views.PaintContext::new()
  @moslide.draw_slide(
    ctx,
    slide,
    document.slide_width_emu(),
    document.slide_height_emu(),
    @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0),
  )
  let static_commands = @views.PaintContext::finish(ctx)
  inspect(renderer_text_count(static_commands, "MoOffice M0"), content="1")
  inspect(renderer_text_count(static_commands, "合并单元格"), content="1")
  inspect(
    renderer_text_count(static_commands, "MoSlide 演示 · "),
    content="1",
  )
  inspect(slide.animations.length(), content="3")
}
