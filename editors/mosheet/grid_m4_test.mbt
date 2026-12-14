///|
#cfg(target="native")
fn m4_test_workbook() -> @engine.MoWorkbook raise @engine.MoXlsxError {
  @engine.MoWorkbook::load(@engine.sheet_m4_fixture_bytes())
}

///|
#cfg(target="native")
fn m4_test_command_texts(
  commands : Array[@core.DrawCommand],
) -> Array[@core.TextRun] {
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
fn m4_test_text_count(runs : Array[@core.TextRun], text : String) -> Int32 {
  let mut count = 0
  for run in runs {
    if run.text == text {
      count = count + 1
    }
  }
  count
}

///|
#cfg(target="native")
fn m4_test_text_run(
  runs : Array[@core.TextRun],
  text : String,
) -> @core.TextRun? {
  for run in runs {
    if run.text == text {
      return Some(run)
    }
  }
  None
}

///|
#cfg(target="native")
fn m4_test_path_color_count(
  commands : Array[@core.DrawCommand],
  color : @core.Color,
) -> Int32 {
  let mut count = 0
  for command in commands {
    match command {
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
#cfg(target="native")
fn m4_test_inside_strict(inner : @core.Rect, outer : @core.Rect) -> Bool {
  inner.origin.x > outer.origin.x + 1.0 &&
  inner.origin.y > outer.origin.y + 1.0 &&
  inner.origin.x + inner.size.width < outer.origin.x + outer.size.width - 1.0 &&
  inner.origin.y + inner.size.height < outer.origin.y + outer.size.height - 1.0
}

///|
#cfg(target="native")
test "M4 merged title paints once across the rectangle with centered text" {
  let workbook = m4_test_workbook() catch {
    error => fail("M4 fixture load failed: " + error.to_string())
  }
  let sheet = workbook.sheet_at(4) catch {
    error => fail("M4 sheet failed: " + error.to_string())
  }
  inspect(sheet.name, content="M4 合并验证批注")
  let merged = sheet.merged_cells[0]
  let metrics = @mosheet.SheetMetrics::new(sheet, 1.0)
  let viewport = @mosheet.GridViewport::new(900.0, 520.0)
  let rect = @mosheet.merged_cell_rect_frozen(metrics, viewport, sheet, merged)
  inspect(rect.size.width, content="368")
  inspect(rect.size.height, content="45.33333333333334")
  let origin_edit_rect = @mosheet.cell_edit_rect_frozen(
    metrics, viewport, sheet, 1, 1,
  )
  inspect(origin_edit_rect.origin.x, content="54")
  inspect(origin_edit_rect.origin.y, content="26")
  inspect(origin_edit_rect.size.width, content="368")
  inspect(origin_edit_rect.size.height, content="45.33333333333334")
  let edit_rect = @mosheet.cell_edit_rect_frozen(metrics, viewport, sheet, 1, 2)
  inspect(edit_rect.size.width, content="368")

  let ctx = @views.PaintContext::new()
  @mosheet.draw_sheet_with(
    ctx,
    workbook,
    4,
    1,
    3,
    1,
    1,
    viewport,
    @core.Rect::new(x=0.0, y=0.0, width=900.0, height=520.0),
  )
  let commands = @views.PaintContext::finish(ctx)
  let runs = m4_test_command_texts(commands)
  inspect(
    m4_test_text_count(runs, "MoOffice MoSheet M4 合并标题（CJK）"),
    content="1",
  )
  let origin_run = match
    m4_test_text_run(runs, "MoOffice MoSheet M4 合并标题（CJK）") {
    Some(run) => run
    None => fail("merged origin text run missing")
  }
  inspect(origin_run.align == @core.TextAlign::TextCenter, content="true")
  inspect(origin_run.frame.size.width, content="360")

  let comment_red = @core.Color::rgba(r=0.86, g=0.16, b=0.20)
  inspect(m4_test_path_color_count(commands, comment_red) >= 2, content="true")
  let validation_blue = @core.Color::rgba(r=0.12, g=0.52, b=0.84)
  inspect(
    m4_test_path_color_count(commands, validation_blue) >= 7,
    content="true",
  )

  let grid = @core.Color::rgba(r=0.88, g=0.90, b=0.93)
  let mut internal_grid_lines = 0
  for command in commands {
    match command {
      @core.DrawCommand::FillRect(line, color) =>
        if color == grid && m4_test_inside_strict(line, rect) {
          internal_grid_lines = internal_grid_lines + 1
        }
      _ => ()
    }
  }
  inspect(internal_grid_lines, content="0")
}
