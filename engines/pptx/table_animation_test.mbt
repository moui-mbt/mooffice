///|
fn ta_shape(
  slide : @mooffice_pptx.MoSlide,
  shape_id : Int32,
) -> @mooffice_pptx.MoShape? {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return Some(shape)
    }
  }
  None
}

///|
fn ta_save(document : @mooffice_pptx.PptxDocument) -> FixedArray[Byte] raise {
  document.save() catch {
    error => fail("save failed: " + error.to_string())
  }
}

///|
fn ta_reopen(bytes : FixedArray[Byte]) -> @mooffice_pptx.PptxDocument raise {
  @mooffice_pptx.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
}

///|
test "demo maps a real 3x3 CJK table with one merged origin" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let slide = document.slide_at(0) catch { error => fail(error.to_string()) }
  let shape = match ta_shape(slide, 9) {
    Some(shape) => shape
    None => fail("table shape 9 missing")
  }
  inspect(shape.kind == @mooffice_pptx.Table, content="true")
  inspect(shape.chart is None, content="true")
  let table = match shape.table {
    Some(table) => table
    None => fail("table DTO missing")
  }
  inspect(table.rows, content="3")
  inspect(table.cols, content="3")
  inspect(table.row_heights_emu.length(), content="3")
  inspect(table.col_widths_emu.length(), content="3")
  inspect(table.col_widths_emu[0], content="1600000")
  inspect(table.row_heights_emu[1], content="550000")
  let header = match table.cell_at(0, 0) {
    Some(cell) => cell
    None => fail("header cell missing")
  }
  inspect(header.text, content="区域")
  inspect(header.diagnostic is None, content="true")
  match header.fill {
    @mooffice_pptx.Solid(_) => ()
    _ => fail("header fill was not mapped")
  }
  inspect(header.border_bottom is Some(_), content="true")
  let origin = match table.cell_at(1, 1) {
    Some(cell) => cell
    None => fail("merged origin missing")
  }
  inspect(origin.text, content="合并单元格")
  inspect(origin.grid_span, content="2")
  inspect(origin.covered, content="false")
  let covered = match table.cell_at(1, 2) {
    Some(cell) => cell
    None => fail("covered cell missing")
  }
  inspect(covered.covered, content="true")
  inspect(covered.h_merge, content="true")
  inspect(table.covered_count(), content="1")
  inspect(table.has_merges(), content="true")
}

///|
test "demo maps Fade FlyIn and Wipe animations from captured p:timing" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let slide = document.slide_at(0) catch { error => fail(error.to_string()) }
  inspect(slide.animations.length(), content="3")
  inspect(slide.animation_diagnostic is None, content="true")
  let fade = slide.animations[0]
  inspect(fade.target_shape_id, content="2")
  inspect(fade.effect is @mooffice_pptx.Fade, content="true")
  inspect(fade.start is @mooffice_pptx.OnClick, content="true")
  inspect(fade.duration_ms, content="600")
  inspect(fade.delay_ms, content="0")
  let fly = slide.animations[1]
  inspect(fly.target_shape_id, content="9")
  match fly.effect {
    @mooffice_pptx.FlyIn(@mooffice_pptx.Right) => ()
    _ => fail("FlyIn Right not mapped")
  }
  inspect(fly.start is @mooffice_pptx.AfterPrevious, content="true")
  inspect(fly.duration_ms, content="800")
  let wipe = slide.animations[2]
  inspect(wipe.target_shape_id, content="3")
  match wipe.effect {
    @mooffice_pptx.Wipe(@mooffice_pptx.Up) => ()
    _ => fail("Wipe Up not mapped")
  }
}

///|
test "table cell row column and width edits round-trip through save and reopen" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let frame : @mooffice_pptx.MoFrame = {
    x_emu: 1000000L,
    y_emu: 1200000L,
    cx_emu: 3000000L,
    cy_emu: 1200000L,
    rotation_deg: 0.0,
    flip_h: false,
    flip_v: false,
  }
  let inserted = document.insert_table(1, 2, 2, frame) catch {
    error => fail("insert table failed: " + error.to_string())
  }
  let (with_table, table_id) = inserted
  let edited = with_table.edit_table_cell(1, table_id, 0, 0, "你好\n世界") catch {
    error => fail("cell edit failed: " + error.to_string())
  }
  let row_added = edited.insert_table_row(1, table_id, 0) catch {
    error => fail("row insert failed: " + error.to_string())
  }
  let col_added = row_added.insert_table_column(1, table_id, 1) catch {
    error => fail("column insert failed: " + error.to_string())
  }
  let resized = col_added.set_table_column_width(1, table_id, 1, 1234567L) catch {
    error => fail("column width failed: " + error.to_string())
  }
  let reopened = ta_reopen(ta_save(resized))
  let slide = reopened.slide_at(1) catch { error => fail(error.to_string()) }
  let shape = match ta_shape(slide, table_id) {
    Some(shape) => shape
    None => fail("reopened table missing")
  }
  inspect(shape.kind == @mooffice_pptx.Table, content="true")
  let table = match shape.table {
    Some(table) => table
    None => fail("reopened table DTO missing")
  }
  inspect(table.rows, content="3")
  inspect(table.cols, content="3")
  inspect(table.col_widths_emu[1], content="1234567")
  let cell = match table.cell_at(0, 0) {
    Some(cell) => cell
    None => fail("reopened cell missing")
  }
  inspect(cell.text, content="你好\n世界")
  inspect(cell.paragraphs.length(), content="2")
  inspect(cell.paragraphs[1].plain_text(), content="世界")
  inspect(table.diagnostic is None, content="true")
}

///|
test "merged cells reject structural edits but allow origin text edit" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let covered = document.edit_table_cell(0, 9, 1, 2, "覆盖") catch {
    error => {
      inspect(error.to_string().contains("covered cell"), content="true")
      document
    }
  }
  let covered_table = match
    ta_shape(covered.slide_at(0) catch { _ => fail("slide") }, 9) {
    Some(shape) =>
      match shape.table {
        Some(table) => table
        None => fail("table missing")
      }
    None => fail("shape missing")
  }
  inspect(covered_table.covered_count(), content="1")
  let covered_cell = match covered_table.cell_at(1, 2) {
    Some(cell) => cell
    None => fail("covered cell missing")
  }
  inspect(covered_cell.covered, content="true")
  let structural = document.insert_table_row(0, 9, 0) catch {
    error => {
      inspect(error.to_string().contains("合并"), content="true")
      document
    }
  }
  let _ = structural
  let edited = document.edit_table_cell(0, 9, 1, 1, "合并更新") catch {
    error => fail("origin edit failed: " + error.to_string())
  }
  let table = match
    ta_shape(edited.slide_at(0) catch { _ => fail("slide") }, 9) {
    Some(shape) =>
      match shape.table {
        Some(table) => table
        None => fail("table missing")
      }
    None => fail("shape missing")
  }
  let origin = match table.cell_at(1, 1) {
    Some(cell) => cell
    None => fail("origin missing")
  }
  inspect(origin.text, content="合并更新")
  inspect(origin.grid_span, content="2")
}

///|
test "animation add remove and delete-shape cleanup round-trip" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let removed = document.remove_animation_at(0, 0) catch {
    error => fail("remove animation failed: " + error.to_string())
  }
  let added = removed.add_animation(
    0,
    9,
    @mooffice_pptx.Wipe(@mooffice_pptx.Left),
    @mooffice_pptx.OnClick,
    1000,
    None,
  ) catch {
    error => fail("add animation failed: " + error.to_string())
  }
  let reopened = ta_reopen(ta_save(added))
  let slide = reopened.slide_at(0) catch { error => fail(error.to_string()) }
  inspect(slide.animations.length(), content="3")
  inspect(slide.animations[2].target_shape_id, content="9")
  inspect(slide.animations[2].duration_ms, content="1000")
  match slide.animations[2].effect {
    @mooffice_pptx.Wipe(@mooffice_pptx.Left) => ()
    _ => fail("reopened Wipe Left missing")
  }
  let duplicate = reopened.duplicate_shape(0, 2) catch {
    error => fail("duplicate failed: " + error.to_string())
  }
  let (duplicated, new_id) = duplicate
  let duplicated_slide = duplicated.slide_at(0) catch {
    error => fail(error.to_string())
  }
  inspect(duplicated_slide.animations.length(), content="3")
  for animation in duplicated_slide.animations {
    inspect(animation.target_shape_id == new_id, content="false")
  }
  let cleaned = reopened.delete_shape(0, 9) catch {
    error => fail("delete table failed: " + error.to_string())
  }
  let cleaned_slide = cleaned.slide_at(0) catch {
    error => fail(error.to_string())
  }
  inspect(ta_shape(cleaned_slide, 9) is None, content="true")
  for animation in cleaned_slide.animations {
    inspect(animation.target_shape_id == 9, content="false")
  }
}

///|
test "FlyIn Left AfterPrevious appends after demo Fade and Wipe steps" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let added = document.add_animation(
    0,
    4,
    @mooffice_pptx.FlyIn(@mooffice_pptx.Left),
    @mooffice_pptx.AfterPrevious,
    1200,
    None,
  ) catch {
    error => fail("add animation failed: " + error.to_string())
  }
  let before = added.slide_at(0) catch { error => fail(error.to_string()) }
  inspect(before.animations.length(), content="4")
  let reopened = ta_reopen(ta_save(added))
  let slide = reopened.slide_at(0) catch { error => fail(error.to_string()) }
  inspect(slide.animations.length(), content="4")
  inspect(slide.animations[3].target_shape_id, content="4")
  inspect(slide.animations[3].duration_ms, content="1200")
  match slide.animations[3].effect {
    @mooffice_pptx.FlyIn(@mooffice_pptx.Left) => ()
    _ => fail("reopened FlyIn Left missing")
  }
  inspect(
    slide.animations[3].start is @mooffice_pptx.AfterPrevious,
    content="true",
  )
}

///|
test "duplicate table gets a new shape id and keeps animations on the source" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let (duplicated, new_id) = document.duplicate_shape(0, 9) catch {
    error => fail("duplicate failed: " + error.to_string())
  }
  inspect(new_id == 9, content="false")
  let slide = duplicated.slide_at(0) catch { error => fail(error.to_string()) }
  let copy = match ta_shape(slide, new_id) {
    Some(shape) => shape
    None => fail("duplicated table missing")
  }
  inspect(copy.kind == @mooffice_pptx.Table, content="true")
  let table = match copy.table {
    Some(table) => table
    None => fail("duplicated table DTO missing")
  }
  inspect(table.rows, content="3")
  inspect(table.cols, content="3")
  inspect(slide.animations.length(), content="3")
  for animation in slide.animations {
    inspect(animation.target_shape_id == new_id, content="false")
  }
}

///|
test "unrecognised animation effect is preserved and marked read-only" {
  let prs = @presentation.Presentation::new() catch {
    error => fail("presentation failed: " + error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => fail("add slide failed: " + error.to_string())
  }
  let shape = @slide.AutoShape::textbox(
    id=2,
    name="Animated",
    x=prs.pct_w(10.0),
    y=prs.pct_h(10.0),
    cx=prs.pct_w(60.0),
    cy=prs.pct_h(20.0),
    "保留动画",
  )
  let slide = prs.slides()[0] catch { error => fail(error.to_string()) }
  let slide = slide.with_shape(@slide.AutoShape(shape))
  let timeline = @slide.Timeline::new().on_click(
    @slide.AnimEffect::Exit(@slide.VisualEffect::Fade),
    2,
    duration_ms=700,
  )
  let slide = slide.with_animations(timeline)
  prs.update_slide_mut(0, slide) catch {
    error => fail("update slide failed: " + error.to_string())
  }
  let bytes = prs.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let document = ta_reopen(bytes)
  let loaded_slide = document.slide_at(0) catch {
    error => fail(error.to_string())
  }
  inspect(loaded_slide.animations.length(), content="1")
  match loaded_slide.animations[0].effect {
    @mooffice_pptx.Unsupported(label) => inspect(label, content="exit")
    _ => fail("Exit effect should map to Unsupported")
  }
  match loaded_slide.animation_diagnostic {
    Some(message) => inspect(message.contains("未识别"), content="true")
    None => fail("missing unknown-animation diagnostic")
  }
  let refused = document.add_animation(
    0,
    2,
    @mooffice_pptx.Fade,
    @mooffice_pptx.OnClick,
    600,
    None,
  ) catch {
    error => {
      inspect(error.to_string().contains("只读"), content="true")
      document
    }
  }
  let after = ta_reopen(ta_save(refused))
  let after_slide = after.slide_at(0) catch { error => fail(error.to_string()) }
  inspect(after_slide.animations.length(), content="1")
  match after_slide.animations[0].effect {
    @mooffice_pptx.Unsupported(_) => ()
    _ => fail("raw timing was lost")
  }
}

///|
test "mismatched table row keeps its frame and reports a diagnostic" {
  let prs = @presentation.Presentation::new() catch {
    error => fail("presentation failed: " + error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => fail("add slide failed: " + error.to_string())
  }
  let table = @slide.Table::of_grid(
    rows=2,
    cols=2,
    col_width=@units.Emu(1000000L),
    row_height=@units.Emu(400000L),
  )
  let rows = table.rows.copy()
  rows[0] = @slide.TableRow::with_cells(rows[0], [
    @slide.TableCell::of_text("只有一列"),
  ])
  let broken = { ..table, rows, }
  let frame = @slide.GraphicFrame::of_table(
    id=5,
    name="Broken Table",
    x=@units.Emu(700000L),
    y=@units.Emu(800000L),
    cx=@units.Emu(2000000L),
    cy=@units.Emu(800000L),
    broken,
  )
  let slide = prs.slides()[0] catch { error => fail(error.to_string()) }
  let slide = slide.with_shape(@slide.GraphicFrame(frame))
  prs.update_slide_mut(0, slide) catch {
    error => fail("update slide failed: " + error.to_string())
  }
  let bytes = prs.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let document = ta_reopen(bytes)
  let loaded_slide = document.slide_at(0) catch {
    error => fail(error.to_string())
  }
  let shape = match ta_shape(loaded_slide, 5) {
    Some(shape) => shape
    None => fail("broken table shape was dropped")
  }
  inspect(shape.kind == @mooffice_pptx.Table, content="true")
  inspect(shape.frame.x_emu, content="700000")
  let mapped = match shape.table {
    Some(table) => table
    None => fail("broken table DTO missing")
  }
  match mapped.diagnostic {
    Some(message) => inspect(message.contains("cell"), content="true")
    None => fail("broken table has no diagnostic")
  }
  inspect(mapped.cells.length() >= 2, content="true")
}
