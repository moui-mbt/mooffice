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
