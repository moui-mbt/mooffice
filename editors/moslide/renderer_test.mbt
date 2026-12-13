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
