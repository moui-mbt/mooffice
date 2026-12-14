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
    .with_font_for_all_scripts("Noto Sans SC")
  if bold {
    properties.with_bold()
  } else {
    properties
  }
}

///|
fn demo_styled_run(
  text : String,
  size_pt : Double,
  color : @units.RgbColor,
  bold~ : Bool = false,
  italic~ : Bool = false,
  underline~ : Bool = false,
) -> @slide.Run {
  let mut properties = demo_run(size_pt, color, bold)
  if italic {
    properties = properties.with_italic()
  }
  if underline {
    properties = { ..properties, underline: Some(@slide.UlSingle), }
  }
  { properties, text, extension: [], }
}

///|
fn demo_rich_paragraph(
  runs : Array[@slide.Run],
  align : @slide.TextAlignment,
) -> @slide.Paragraph {
  let content : Array[@slide.ParagraphContent] = []
  for run in runs {
    content.push(@slide.RunContent(run))
  }
  let paragraph : @slide.Paragraph = {
    properties: @slide.ParagraphProperties::default(),
    content,
    end_run_properties: None,
    extension: [],
  }
  paragraph.with_alignment(align)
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
fn demo_table_cell(
  text : String,
  size_pt : Double,
  color : @units.RgbColor,
  bold : Bool,
  header : Bool,
) -> @slide.TableCell {
  let cell = @slide.TableCell::of_text(text)
  let body = @slide.TextBody::of_paragraphs([
    demo_paragraph(text, size_pt, color, bold, @slide.AlignLeft),
  ])
  let mut properties = @slide.TableCellProperties::default().with_border_all(
    demo_stroke(demo_rgb(168, 184, 200), 12700L),
  )
  if header {
    properties = properties.with_fill(demo_fill(219, 234, 247))
  }
  { ..cell, text_body: Some(body), properties: Some(properties), }
}

///|
fn demo_base_presentation() -> @presentation.Presentation raise MoOfficeError {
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
  let orange = demo_rgb(214, 93, 30)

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
      demo_rich_paragraph(
        [
          demo_styled_run("MoSlide 演示 · ", 20.0, navy, bold=true),
          demo_styled_run("可编辑标题", 20.0, teal, italic=true),
          demo_styled_run("垂直切片", 20.0, orange, underline=true),
        ],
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
  let png_embed_id = prs.embed_image_mut(0, demo_png_bytes()) catch {
    error => raise BuildFailed(error.to_string())
  }
  let png_picture = @slide.Picture::of_image(
      id=8,
      name="Demo PNG",
      png_embed_id,
      x=prs.pct_w(8.0),
      y=prs.pct_h(66.0),
      cx=prs.pct_w(24.0),
      cy=prs.pct_h(22.0),
    )
    .with_crop(
      left=@units.Percentage(6.0),
      right=@units.Percentage(6.0),
      top=@units.Percentage(4.0),
      bottom=@units.Percentage(4.0),
    )
    .with_rotation(@units.Angle(-3.0))

  let slide_zero = prs.slides()[0] catch {
      error => raise BuildFailed(error.to_string())
    }
  let slide_zero = slide_zero
    .with_background(demo_fill(255, 255, 255))
    .with_shape(@slide.AutoShape(accent))
    .with_shape(@slide.AutoShape(title))
    .with_shape(@slide.AutoShape(subtitle))
    .with_shape(@slide.Picture(png_picture))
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
      demo_rich_paragraph(
        [
          demo_styled_run("打开 PPTX · ", 20.0, navy, bold=true),
          demo_styled_run("渲染形状 · ", 18.0, teal, italic=true),
          demo_styled_run("编辑文本框", 16.0, orange, underline=true),
        ],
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
  let card = @slide.AutoShape::rect(
      id=4,
      name="Card",
      x=prs.pct_w(60.0),
      y=prs.pct_h(24.0),
      cx=prs.pct_w(30.0),
      cy=prs.pct_h(24.0),
    )
    .with_fill(demo_fill(226, 239, 245))
    .with_stroke(demo_stroke(demo_rgb(74, 144, 226), 25400L))
  let dot = @slide.AutoShape::rect(
    id=5,
    name="Accent square",
    x=prs.pct_w(66.0),
    y=prs.pct_h(29.0),
    cx=prs.pct_w(8.0),
    cy=prs.pct_h(8.0),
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
  let jpeg_embed_id = prs.embed_image_mut(1, demo_jpeg_bytes()) catch {
    error => raise BuildFailed(error.to_string())
  }
  let jpeg_picture = @slide.Picture::of_image(
      id=8,
      name="Demo JPEG",
      jpeg_embed_id,
      x=prs.pct_w(60.0),
      y=prs.pct_h(54.0),
      cx=prs.pct_w(30.0),
      cy=prs.pct_h(24.0),
    )
    .with_rotation(@units.Angle(4.0))
    .with_flip(h=true)

  let slide_one = prs.slides()[1] catch {
      error => raise BuildFailed(error.to_string())
    }
  let slide_one = slide_one
    .with_background(demo_fill(255, 255, 255))
    .with_shape(@slide.AutoShape(content_title))
    .with_shape(@slide.AutoShape(content_body))
    .with_shape(@slide.AutoShape(card))
    .with_shape(@slide.AutoShape(dot))
    .with_shape(@slide.AutoShape(rule))
    .with_shape(@slide.AutoShape(rotated))
    .with_shape(@slide.Picture(jpeg_picture))
    .with_animations(
      @slide.Timeline::new()
      .on_click(
        @slide.AnimEffect::Entrance(@slide.VisualEffect::Fade),
        2,
        duration_ms=500,
      )
      .with_previous(
        @slide.AnimEffect::Entrance(
          @slide.VisualEffect::FlyIn(@slide.AnimDirection::Right),
        ),
        3,
        duration_ms=800,
      )
      .with_previous(
        @slide.AnimEffect::Entrance(
          @slide.VisualEffect::Wipe(@slide.AnimDirection::Up),
        ),
        4,
        duration_ms=700,
      )
      .after_previous(
        @slide.AnimEffect::Entrance(@slide.VisualEffect::Appear),
        5,
        duration_ms=300,
      ),
    )
    .with_transition(
      @slide.Transition::wipe(@slide.TransitionSide::Up).with_speed(
        @slide.TransitionSpeed::Fast,
      ),
    )
  prs.update_slide_mut(1, slide_one) catch {
    error => raise BuildFailed(error.to_string())
  }
  prs.set_notes_mut(
    1, "第二页备注：Fade、FlyIn、Wipe 同组入场。\nAfter Previous 自动进入最后一步。",
  ) catch {
    error => raise BuildFailed(error.to_string())
  }
  prs
}

///|
fn demo_presentation() -> @presentation.Presentation raise MoOfficeError {
  let prs = demo_base_presentation()
  let navy = demo_rgb(31, 78, 121)
  let teal = demo_rgb(17, 124, 120)
  let ink = demo_rgb(38, 48, 61)
  let header_cells = [
    demo_table_cell("区域", 16.0, navy, true, true),
    demo_table_cell("一季度", 16.0, navy, true, true),
    demo_table_cell("二季度", 16.0, navy, true, true),
  ]
  let merged_origin = {
    ..@slide.TableCell::merged_origin("合并单元格", grid_span=2),
    text_body: Some(
      @slide.TextBody::of_paragraphs([
        demo_paragraph("合并单元格", 16.0, teal, true, @slide.AlignLeft),
      ]),
    ),
    properties: Some(
      @slide.TableCellProperties::default()
      .with_border_all(demo_stroke(demo_rgb(168, 184, 200), 12700L))
      .with_fill(demo_fill(235, 246, 242)),
    ),
  }
  let covered = {
    ..@slide.TableCell::h_merge_covered(),
    properties: Some(
      @slide.TableCellProperties::default()
      .with_border_all(demo_stroke(demo_rgb(168, 184, 200), 12700L))
      .with_fill(demo_fill(235, 246, 242)),
    ),
  }
  let table_rows = [
    @slide.TableRow::of_cells(header_cells, height=@units.Emu(550000L)),
    @slide.TableRow::of_cells(
      [
        demo_table_cell("华东", 16.0, ink, false, false),
        merged_origin,
        covered,
      ],
      height=@units.Emu(550000L),
    ),
    @slide.TableRow::of_cells(
      [
        demo_table_cell("华南", 16.0, ink, false, false),
        demo_table_cell("120", 16.0, ink, false, false),
        demo_table_cell("95", 16.0, ink, false, false),
      ],
      height=@units.Emu(550000L),
    ),
  ]
  let table = @slide.Table::of_rows(table_rows, col_widths=[
    @units.Emu(1600000L),
    @units.Emu(1900000L),
    @units.Emu(1900000L),
  ])
  let table = {
    ..table,
    properties: Some({
      ..@slide.TableProperties::default(),
      first_row: Some(true),
      band_row: Some(false),
      fill: Some(demo_fill(255, 255, 255)),
    }),
  }
  let table_frame = @slide.GraphicFrame::of_table(
    id=9,
    name="CJK Table",
    x=@units.Emu(3200000L),
    y=@units.Emu(4389120L),
    cx=@units.Emu(5400000L),
    cy=@units.Emu(1650000L),
    table,
  )
  let slide_zero = prs.slides()[0] catch {
      error => raise BuildFailed(error.to_string())
    }
  let slide_zero = slide_zero
    .with_shape(@slide.GraphicFrame(table_frame))
    .with_transition(
      @slide.Transition::push(@slide.TransitionSide::Left).with_speed(
        @slide.TransitionSpeed::Medium,
      ),
    )
  let timeline = @slide.Timeline::new()
    .on_click(
      @slide.AnimEffect::Entrance(@slide.VisualEffect::Fade),
      2,
      duration_ms=600,
    )
    .after_previous(
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::FlyIn(@slide.AnimDirection::Right),
      ),
      9,
      duration_ms=800,
    )
    .after_previous(
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::Wipe(@slide.AnimDirection::Up),
      ),
      3,
      duration_ms=500,
    )
  let slide_zero = slide_zero.with_animations(timeline)
  prs.update_slide_mut(0, slide_zero) catch {
    error => raise BuildFailed(error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => raise BuildFailed(error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => raise BuildFailed(error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => raise BuildFailed(error.to_string())
  }

  let chart_titles = [
    ("柱状图 · 月度对比", "Chart slide · bar"),
    ("折线图 · 季度趋势", "Chart slide · line"),
    ("饼图 · 产品占比", "Chart slide · pie"),
  ]
  for index in 2..<5 {
    let (title_text, name) = chart_titles[index - 2]
    let chart_title = @slide.AutoShape::textbox(
      id=2,
      name~,
      x=prs.pct_w(7.0),
      y=prs.pct_h(7.0),
      cx=prs.pct_w(86.0),
      cy=prs.pct_h(11.0),
      "",
    ).with_text_body(
      @slide.TextBody::of_paragraphs([
        demo_paragraph(title_text, 28.0, navy, true, @slide.AlignLeft),
      ]),
    )
    let slide = prs.slides()[index] catch {
        error => raise BuildFailed(error.to_string())
      }
    let slide = slide
      .with_background(demo_fill(255, 255, 255))
      .with_shape(@slide.AutoShape(chart_title))
    prs.update_slide_mut(index, slide) catch {
      error => raise BuildFailed(error.to_string())
    }
  }

  let bar_data = @chart.ChartData::new()
    .with_category("一月")
    .with_category("二月")
    .with_series("收入", [120.0, 180.0])
    .with_series("成本", [80.0, 110.0])
  let bar_chart = @chart.Chart::of_bar(bar_data).with_options([
    @chart.Title("月度对比"),
    @chart.Legend(@chart.LegendBottom),
  ])
  prs.add_chart_mut(
    2,
    bar_chart,
    x=prs.pct_w(8.0),
    y=prs.pct_h(21.0),
    cx=prs.pct_w(84.0),
    cy=prs.pct_h(66.0),
    embed_data=bar_data,
  ) catch {
    error => raise BuildFailed(error.to_string())
  }

  let line_data = @chart.ChartData::new()
    .with_category("Q1")
    .with_category("Q2")
    .with_category("Q3")
    .with_series("完成量", [42.0, 68.0, 91.0])
  let line_chart = @chart.Chart::of_line(line_data).with_options([
    @chart.Title("季度趋势"),
    @chart.Legend(@chart.LegendBottom),
  ])
  prs.add_chart_mut(
    3,
    line_chart,
    x=prs.pct_w(8.0),
    y=prs.pct_h(21.0),
    cx=prs.pct_w(84.0),
    cy=prs.pct_h(66.0),
    embed_data=line_data,
  ) catch {
    error => raise BuildFailed(error.to_string())
  }

  let pie_data = @chart.ChartData::new()
    .with_category("产品A")
    .with_category("产品B")
    .with_category("产品C")
    .with_category("产品D")
    .with_series("销量", [35.0, 25.0, 20.0, 20.0])
  let pie_chart = @chart.Chart::of_pie(pie_data).with_options([
    @chart.Title("产品占比"),
    @chart.Legend(@chart.LegendBottom),
  ])
  prs.add_chart_mut(
    4,
    pie_chart,
    x=prs.pct_w(8.0),
    y=prs.pct_h(21.0),
    cx=prs.pct_w(84.0),
    cy=prs.pct_h(66.0),
    embed_data=pie_data,
  ) catch {
    error => raise BuildFailed(error.to_string())
  }

  let bar_slide = prs.slides()[2] catch {
      error => raise BuildFailed(error.to_string())
    }
  let bar_slide = bar_slide.with_transition(
    @slide.Transition::fade()
    .with_speed(@slide.TransitionSpeed::Medium)
    .with_on_click(false)
    .with_advance_after(5000),
  )
  prs.update_slide_mut(2, bar_slide) catch {
    error => raise BuildFailed(error.to_string())
  }
  prs
}

///|
/// The built-in five-slide demo. Slides 1-2 preserve the M0/M1/M2 title and
/// rich-text/PNG/JPEG regressions; slides 3-5 carry real bar/line/pie chart
/// parts with embedded workbooks. Slide 2 has the M5 entrance animations,
/// Wipe transition and two speaker-note paragraphs; slide 3 keeps the bar
/// chart and Fade transition with an empty notes story.
pub fn demo_bytes() -> FixedArray[Byte] raise MoOfficeError {
  let prs = demo_presentation()
  prs.save() catch {
    error => raise BuildFailed(error.to_string())
  }
}

///|
/// The M2 two-slide core without chart/table graphic frames. PDF export uses
/// this to keep the native pagelayout regression alive after M3 charts became
/// an explicit `Unsupported` boundary.
pub fn demo_non_chart_bytes() -> FixedArray[Byte] raise MoOfficeError {
  let prs = demo_base_presentation()
  prs.save() catch {
    error => raise BuildFailed(error.to_string())
  }
}

///|
pub fn PptxDocument::demo() -> PptxDocument raise MoOfficeError {
  PptxDocument::load(demo_bytes())
}
