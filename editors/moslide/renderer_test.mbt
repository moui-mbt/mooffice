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
    font_family: Some("Noto Sans CJK SC"),
  }
  let font = @moslide.text_font(Some(run), 24.0)
  inspect(font.size, content="24")
  inspect(font.weight, content="700")
  inspect(font.style == @core.FontStyle::Italic, content="true")
}
