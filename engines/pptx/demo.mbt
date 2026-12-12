///|
fn demo_rgb(r : Int32, g : Int32, b : Int32) -> @units.RgbColor {
  @units.RgbColor::new(r, g, b)
}

///|
fn demo_fill(r : Int32, g : Int32, b : Int32) -> @oxml.Fill {
  @oxml.Fill::solid(demo_rgb(r, g, b))
}

///|
fn demo_stroke(rgb : @units.RgbColor, width_emu : Int64) -> @oxml.Stroke {
  {
    width: Some(@units.Emu(width_emu)),
    cap: None,
    compound: None,
    alignment: None,
    fill: Some(@oxml.SolidFill(@oxml.Color::srgb(rgb))),
    dash: None,
    join: None,
    head_end: None,
    tail_end: None,
    extension: [],
  }
}

///|
fn demo_run(
  size_pt : Double,
  color : @units.RgbColor,
  bold : Bool,
) -> @slide.RunProperties {
  let properties = @slide.RunProperties::default()
    .with_font_size(@units.Pt(size_pt))
    .with_color(color)
    .with_font_for_all_scripts("Noto Sans CJK SC")
  if bold {
    properties.with_bold()
  } else {
    properties
  }
}

///|
fn demo_paragraph(
  text : String,
  size_pt : Double,
  color : @units.RgbColor,
  bold : Bool,
  align : @slide.TextAlignment,
) -> @slide.Paragraph {
  @slide.Paragraph::of_styled_text(text, demo_run(size_pt, color, bold)).with_alignment(
    align,
  )
}

///|
fn demo_presentation() -> @presentation.Presentation raise MoOfficeError {
  let prs = @presentation.Presentation::new() catch {
    error => raise BuildFailed(error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => raise BuildFailed(error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => raise BuildFailed(error.to_string())
  }
  let navy = demo_rgb(31, 78, 121)
  let teal = demo_rgb(17, 124, 120)
  let ink = demo_rgb(38, 48, 61)

  let title = @slide.AutoShape::textbox(
    id=2,
    name="Title",
    x=prs.pct_w(8.0),
    y=prs.pct_h(28.0),
    cx=prs.pct_w(84.0),
    cy=prs.pct_h(18.0),
    "",
  ).with_text_body(
    @slide.TextBody::of_paragraphs([
      demo_paragraph("MoOffice M0", 44.0, navy, true, @slide.AlignLeft),
    ]),
  )
  let subtitle = @slide.AutoShape::textbox(
    id=3,
    name="Subtitle",
    x=prs.pct_w(8.0),
    y=prs.pct_h(48.0),
    cx=prs.pct_w(84.0),
    cy=prs.pct_h(12.0),
    "",
  ).with_text_body(
    @slide.TextBody::of_paragraphs([
      demo_paragraph(
        "MoSlide 演示 · 可编辑标题垂直切片",
        20.0,
        teal,
        false,
        @slide.AlignLeft,
      ),
    ]),
  )
  let accent = @slide.AutoShape::rect(
    id=4,
    name="Accent bar",
    x=prs.pct_w(8.0),
    y=prs.pct_h(24.0),
    cx=prs.pct_w(24.0),
    cy=@units.Emu(52000L),
  ).with_fill(demo_fill(17, 124, 120))

  let slide_zero = prs.slides()[0] catch {
      error => raise BuildFailed(error.to_string())
    }
  let slide_zero = slide_zero
    .with_shape(@slide.AutoShape(accent))
    .with_shape(@slide.AutoShape(title))
    .with_shape(@slide.AutoShape(subtitle))
  prs.update_slide_mut(0, slide_zero) catch {
    error => raise BuildFailed(error.to_string())
  }

  let content_title = @slide.AutoShape::textbox(
    id=2,
    name="Content title",
    x=prs.pct_w(7.0),
    y=prs.pct_h(8.0),
    cx=prs.pct_w(86.0),
    cy=prs.pct_h(12.0),
    "",
  ).with_text_body(
    @slide.TextBody::of_paragraphs([
      demo_paragraph("M0 vertical spike", 30.0, navy, true, @slide.AlignLeft),
    ]),
  )
  let content_body = @slide.AutoShape::textbox(
    id=3,
    name="Body",
    x=prs.pct_w(7.0),
    y=prs.pct_h(22.0),
    cx=prs.pct_w(50.0),
    cy=prs.pct_h(34.0),
    "",
  ).with_text_body(
    @slide.TextBody::of_paragraphs([
      demo_paragraph(
        "打开 PPTX · 渲染形状 · 编辑文本框",
        18.0,
        ink,
        false,
        @slide.AlignLeft,
      ),
      demo_paragraph(
        "Save, reopen, and keep the edit intact.",
        18.0,
        ink,
        false,
        @slide.AlignLeft,
      ),
    ]),
  )
  let card = @slide.AutoShape::round_rect(
      id=4,
      name="Card",
      x=prs.pct_w(60.0),
      y=prs.pct_h(24.0),
      cx=prs.pct_w(30.0),
      cy=prs.pct_h(24.0),
    )
    .with_fill(demo_fill(226, 239, 245))
    .with_stroke(demo_stroke(demo_rgb(74, 144, 226), 25400L))
  let dot = @slide.AutoShape::ellipse(
    id=5,
    name="Ellipse",
    x=prs.pct_w(66.0),
    y=prs.pct_h(29.0),
    cx=prs.pct_w(8.0),
    cy=prs.pct_h(12.0),
  ).with_fill(demo_fill(232, 126, 68))
  let rule = @slide.AutoShape::of_preset(
    id=6,
    name="Rule",
    @slide.Line,
    x=prs.pct_w(7.0),
    y=prs.pct_h(64.0),
    cx=prs.pct_w(50.0),
    cy=@units.Emu(0L),
  ).with_stroke(demo_stroke(demo_rgb(17, 124, 120), 38100L))
  let rotated = @slide.AutoShape::rect(
      id=7,
      name="Rotated marker",
      x=prs.pct_w(81.0),
      y=prs.pct_h(12.0),
      cx=prs.pct_w(7.0),
      cy=prs.pct_h(7.0),
    )
    .with_fill(demo_fill(255, 209, 102))
    .with_rotation(@units.Angle(15.0))

  let slide_one = prs.slides()[1] catch {
      error => raise BuildFailed(error.to_string())
    }
  let slide_one = slide_one
    .with_shape(@slide.AutoShape(content_title))
    .with_shape(@slide.AutoShape(content_body))
    .with_shape(@slide.AutoShape(card))
    .with_shape(@slide.AutoShape(dot))
    .with_shape(@slide.AutoShape(rule))
    .with_shape(@slide.AutoShape(rotated))
  prs.update_slide_mut(1, slide_one) catch {
    error => raise BuildFailed(error.to_string())
  }
  prs
}

///|
/// The built-in two-slide demo. Slide 1 is a title slide; slide 2 carries CJK
/// text plus rectangle, ellipse, line, and rotated-shape coverage.
pub fn demo_bytes() -> FixedArray[Byte] raise MoOfficeError {
  let prs = demo_presentation()
  prs.save() catch {
    error => raise BuildFailed(error.to_string())
  }
}

///|
pub fn PptxDocument::demo() -> PptxDocument raise MoOfficeError {
  PptxDocument::load(demo_bytes())
}
