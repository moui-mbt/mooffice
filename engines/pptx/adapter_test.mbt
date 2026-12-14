///|
fn test_shape_text(slide : @mooffice_pptx.MoSlide, shape_id : Int32) -> String {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return shape.plain_text()
    }
  }
  ""
}

///|
fn test_shape(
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
fn test_close(left : Double, right : Double) -> Bool {
  let delta = if left > right { left - right } else { right - left }
  delta < 0.001
}

///|
fn test_find_shape(
  document : @mooffice_pptx.PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
) -> @mooffice_pptx.MoShape? {
  let slide = document.slide_at(slide_index) catch { _ => return None }
  test_shape(slide, shape_id)
}

///|
test "demo fixture opens with five slides and mapped title text" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  inspect(document.slide_count(), content="5")
  let first = document.slides()[0]
  match first.title {
    Some(title) => inspect(title, content="MoOffice M0")
    None => fail("demo title slide has no title")
  }
  inspect(test_shape_text(first, 2), content="MoOffice M0")
  inspect(
    test_shape_text(first, 3),
    content="MoSlide 演示 · 可编辑标题垂直切片",
  )
}

///|
test "checked-in fixture opens with expected slide count and CJK text" {
  let document = @mooffice_pptx.PptxDocument::load_path(
    "../../fixtures/mooffice-demo.pptx",
  ) catch {
    error => fail("fixture failed: " + error.to_string())
  }
  inspect(document.slide_count(), content="5")
  let first = document.slides()[0]
  inspect(test_shape_text(first, 2), content="MoOffice M0")
  inspect(
    test_shape_text(first, 3),
    content="MoSlide 演示 · 可编辑标题垂直切片",
  )
}

///|
test "adapter preserves slide shape order and z-order" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let shapes = document.slides()[1].shapes
  inspect(shapes.length(), content="7")
  let kinds : Array[@mooffice_pptx.MoShapeKind] = []
  let z_values : Array[Int32] = []
  for shape in shapes {
    kinds.push(shape.kind)
    z_values.push(shape.z)
  }
  inspect(
    kinds ==
    [
      @mooffice_pptx.Text,
      @mooffice_pptx.Text,
      @mooffice_pptx.Rect,
      @mooffice_pptx.Rect,
      @mooffice_pptx.Line,
      @mooffice_pptx.Rect,
      @mooffice_pptx.Image,
    ],
    content="true",
  )
  inspect(z_values == [0, 1, 2, 3, 4, 5, 6], content="true")
  inspect(shapes[5].frame.rotation_deg, content="15")
  inspect(shapes[5].frame.cx_emu > 0L, content="true")
}

///|
test "edit title, save, reopen, and retain the new text" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let edited = document.edit_text(0, 2, "MoOffice M0 已编辑") catch {
    error => fail("edit failed: " + error.to_string())
  }
  inspect(
    test_shape_text(edited.slides()[0], 2),
    content="MoOffice M0 已编辑",
  )
  let bytes = edited.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_pptx.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(
    test_shape_text(reopened.slides()[0], 2),
    content="MoOffice M0 已编辑",
  )
  match reopened.slides()[0].title {
    Some(title) => inspect(title, content="MoOffice M0 已编辑")
    None => fail("reopened title slide has no title")
  }
}

///|
test "set_shape_frame persists position, size, rotation, and flips" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let frame : @mooffice_pptx.MoFrame = {
    x_emu: 900000L,
    y_emu: 1200000L,
    cx_emu: 3100000L,
    cy_emu: 1100000L,
    rotation_deg: 22.5,
    flip_h: true,
    flip_v: false,
  }
  let moved = document.set_shape_frame(0, 3, frame) catch {
    error => fail("set frame failed: " + error.to_string())
  }
  let mapped = match test_find_shape(moved, 0, 3) {
    Some(shape) => shape.frame
    None => fail("shape 3 disappeared")
  }
  inspect(mapped.x_emu, content="900000")
  inspect(mapped.y_emu, content="1200000")
  inspect(mapped.cx_emu, content="3100000")
  inspect(mapped.cy_emu, content="1100000")
  inspect(test_close(mapped.rotation_deg, 22.5), content="true")
  inspect(mapped.flip_h, content="true")
  inspect(mapped.flip_v, content="false")

  let bytes = moved.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_pptx.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let roundtrip = match test_find_shape(reopened, 0, 3) {
    Some(shape) => shape.frame
    None => fail("shape 3 missing after reopen")
  }
  inspect(roundtrip.x_emu, content="900000")
  inspect(roundtrip.cx_emu, content="3100000")
  inspect(test_close(roundtrip.rotation_deg, 22.5), content="true")
  inspect(roundtrip.flip_h, content="true")
}

///|
test "format_shape patches every run and persists through save" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let format : @mooffice_pptx.MoRunFormat = {
    bold: Some(true),
    italic: Some(true),
    underline: Some(true),
    font_size_pt: Some(28.0),
    color: Some(@mooffice_pptx.MoColor::new(0.0, 0.0, 1.0)),
    align: Some(@mooffice_pptx.Center),
  }
  let formatted = document.format_shape(0, 3, format) catch {
    error => fail("format failed: " + error.to_string())
  }
  let shape = match test_find_shape(formatted, 0, 3) {
    Some(shape) => shape
    None => fail("shape 3 disappeared")
  }
  inspect(shape.paragraphs[0].align == @mooffice_pptx.Center, content="true")
  inspect(shape.paragraphs[0].runs[0].bold, content="true")
  inspect(shape.paragraphs[0].runs[0].italic, content="true")
  inspect(
    test_close(shape.paragraphs[0].runs[0].font_size_pt, 28.0),
    content="true",
  )
  match shape.paragraphs[0].runs[0].color {
    Some(color) => inspect(test_close(color.b, 1.0), content="true")
    None => fail("format color was not written")
  }

  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(formatted)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let roundtrip = match test_find_shape(reopened, 0, 3) {
    Some(shape) => shape
    None => fail("shape 3 missing after reopen")
  }
  inspect(
    roundtrip.paragraphs[0].align == @mooffice_pptx.Center,
    content="true",
  )
  inspect(roundtrip.paragraphs[0].runs[0].bold, content="true")
  inspect(roundtrip.paragraphs[0].runs[0].italic, content="true")
}

///|
fn shape_bytes(
  document : @mooffice_pptx.PptxDocument,
) -> FixedArray[Byte] raise {
  document.save() catch {
    error => fail("save failed: " + error.to_string())
  }
}

///|
test "insert duplicate delete and reorder shapes with save round-trip" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let frame : @mooffice_pptx.MoFrame = {
    x_emu: 800000L,
    y_emu: 900000L,
    cx_emu: 2200000L,
    cy_emu: 700000L,
    rotation_deg: 0.0,
    flip_h: false,
    flip_v: false,
  }
  let kinds = [
    @mooffice_pptx.InsertTextBox,
    @mooffice_pptx.InsertRectangle,
    @mooffice_pptx.InsertEllipse,
    @mooffice_pptx.InsertLine,
  ]
  let mut updated = document
  let inserted_ids : Array[Int32] = []
  for kind in kinds {
    let result = updated.insert_shape(0, kind, frame, "插入形状") catch {
      error => fail("insert failed: " + error.to_string())
    }
    updated = result.0
    inserted_ids.push(result.1)
  }
  inspect(updated.slides()[0].shapes.length(), content="9")
  inspect(inserted_ids.length(), content="4")
  let inserted = match test_find_shape(updated, 0, inserted_ids[0]) {
    Some(shape) => shape
    None => fail("inserted text box missing")
  }
  inspect(inserted.kind == @mooffice_pptx.Text, content="true")
  inspect(inserted.plain_text(), content="插入形状")

  let duplicate = updated.duplicate_shape(0, inserted_ids[0]) catch {
    error => fail("duplicate failed: " + error.to_string())
  }
  inspect(duplicate.0.slides()[0].shapes.length(), content="10")
  inspect(duplicate.1 == inserted_ids[0], content="false")
  let duplicate_shape = match test_find_shape(duplicate.0, 0, duplicate.1) {
    Some(shape) => shape
    None => fail("duplicated shape missing")
  }
  inspect(duplicate_shape.frame.x_emu, content="891440")
  inspect(duplicate_shape.frame.y_emu, content="991440")

  let reordered = duplicate.0.move_shape_to_index(0, duplicate.1, 0) catch {
    error => fail("reorder failed: " + error.to_string())
  }
  inspect(reordered.slides()[0].shapes[0].id, content=duplicate.1.to_string())
  inspect(reordered.slides()[0].shapes[0].z, content="0")
  let deleted = reordered.delete_shape(0, duplicate.1) catch {
    error => fail("delete failed: " + error.to_string())
  }
  inspect(deleted.slides()[0].shapes.length(), content="9")

  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(deleted)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.slides()[0].shapes.length(), content="9")
  inspect(
    test_shape_text(reopened.slides()[0], inserted_ids[0]),
    content="插入形状",
  )
}

///|
test "add duplicate remove and move slides then save and reopen" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let added = document.add_blank_slide() catch {
    error => fail("add slide failed: " + error.to_string())
  }
  inspect(added.0.slide_count(), content="6")
  inspect(added.1, content="5")

  let duplicated = added.0.duplicate_slide(0) catch {
    error => fail("duplicate slide failed: " + error.to_string())
  }
  inspect(duplicated.0.slide_count(), content="7")
  inspect(duplicated.1, content="1")
  inspect(test_shape_text(duplicated.0.slides()[1], 2), content="MoOffice M0")
  inspect(
    test_shape_text(duplicated.0.slides()[2], 2),
    content="M0 vertical spike",
  )

  let moved = duplicated.0.move_slide(1, 3) catch {
    error => fail("move slide failed: " + error.to_string())
  }
  inspect(test_shape_text(moved.slides()[3], 2), content="MoOffice M0")
  inspect(test_shape_text(moved.slides()[1], 2), content="M0 vertical spike")

  let removed = moved.remove_slide(3) catch {
    error => fail("remove slide failed: " + error.to_string())
  }
  inspect(removed.slide_count(), content="6")
  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(removed)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.slide_count(), content="6")
  inspect(test_shape_text(reopened.slides()[0], 2), content="MoOffice M0")
}

///|
test "non-title body text edit survives save and reopen" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let edited = document.edit_text(1, 3, "正文已编辑 · CJK round-trip") catch {
    error => fail("edit failed: " + error.to_string())
  }
  inspect(
    test_shape_text(edited.slides()[1], 3),
    content="正文已编辑 · CJK round-trip",
  )
  inspect(test_shape_text(edited.slides()[1], 2), content="M0 vertical spike")
  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(edited)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(
    test_shape_text(reopened.slides()[1], 3),
    content="正文已编辑 · CJK round-trip",
  )
  inspect(test_shape_text(reopened.slides()[1], 2), content="M0 vertical spike")
}

///|
fn test_shape_image(
  slide : @mooffice_pptx.MoSlide,
  shape_id : Int32,
) -> @mooffice_pptx.MoImage? {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return shape.image
    }
  }
  None
}

///|
test "demo maps real PNG and JPEG media bytes with crop and frame" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let png = match test_shape_image(document.slides()[0], 8) {
    Some(image) => image
    None => fail("demo PNG image missing")
  }
  inspect(png.bytes.length() > 1000, content="true")
  inspect(png.mime, content="image/png")
  inspect(png.width_px, content="240")
  inspect(png.height_px, content="135")
  inspect(test_close(png.crop_left, 6.0), content="true")
  inspect(test_close(png.crop_right, 6.0), content="true")
  inspect(test_close(png.crop_top, 4.0), content="true")
  inspect(test_close(png.crop_bottom, 4.0), content="true")
  let png_shape = match test_find_shape(document, 0, 8) {
    Some(shape) => shape
    None => fail("demo PNG shape missing")
  }
  inspect(test_close(png_shape.frame.rotation_deg, -3.0), content="true")
  inspect(png_shape.frame.cx_emu > 0L, content="true")

  let jpeg = match test_shape_image(document.slides()[1], 8) {
    Some(image) => image
    None => fail("demo JPEG image missing")
  }
  inspect(jpeg.bytes.length() > 1000, content="true")
  inspect(jpeg.mime, content="image/jpeg")
  inspect(jpeg.width_px, content="240")
  inspect(jpeg.height_px, content="135")
  let jpeg_shape = match test_find_shape(document, 1, 8) {
    Some(shape) => shape
    None => fail("demo JPEG shape missing")
  }
  inspect(jpeg_shape.frame.flip_h, content="true")
  inspect(test_close(jpeg_shape.frame.rotation_deg, 4.0), content="true")
}

///|
test "picture save and reopen retains bytes, crop, relationship, and frame" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let before = match test_shape_image(document.slides()[0], 8) {
    Some(image) => image
    None => fail("demo PNG image missing")
  }
  let before_frame = match test_find_shape(document, 0, 8) {
    Some(shape) => shape.frame
    None => fail("demo PNG shape missing")
  }
  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(document)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let after = match test_shape_image(reopened.slides()[0], 8) {
    Some(image) => image
    None => fail("reopened PNG image missing")
  }
  inspect(after.mime, content=before.mime)
  inspect(after.part_name, content=before.part_name)
  inspect(after.bytes.length(), content=before.bytes.length().to_string())
  inspect(after.bytes == before.bytes, content="true")
  inspect(test_close(after.crop_left, before.crop_left), content="true")
  inspect(test_close(after.crop_top, before.crop_top), content="true")
  inspect(test_close(after.crop_right, before.crop_right), content="true")
  inspect(test_close(after.crop_bottom, before.crop_bottom), content="true")
  let after_frame = match test_find_shape(reopened, 0, 8) {
    Some(shape) => shape.frame
    None => fail("reopened PNG shape missing")
  }
  inspect(after_frame == before_frame, content="true")
}

///|
test "insert picture adds a media part and keeps existing images" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let frame : @mooffice_pptx.MoFrame = {
    x_emu: 1000000L,
    y_emu: 800000L,
    cx_emu: 1800000L,
    cy_emu: 1000000L,
    rotation_deg: 0.0,
    flip_h: false,
    flip_v: false,
  }
  let result = document.insert_picture(
    0,
    @mooffice_pptx.demo_jpeg_bytes(),
    frame,
  ) catch {
    error => fail("insert picture failed: " + error.to_string())
  }
  let (inserted, new_id) = result
  let png = match test_shape_image(inserted.slides()[0], 8) {
    Some(image) => image
    None => fail("existing PNG disappeared after insert")
  }
  inspect(png.mime, content="image/png")
  let jpeg = match test_shape_image(inserted.slides()[0], new_id) {
    Some(image) => image
    None => fail("inserted JPEG image missing")
  }
  inspect(jpeg.mime, content="image/jpeg")
  inspect(jpeg.bytes.length() > 1000, content="true")
  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(inserted)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let roundtrip_png = match test_shape_image(reopened.slides()[0], 8) {
    Some(image) => image
    None => fail("reopened PNG missing")
  }
  inspect(roundtrip_png.bytes == png.bytes, content="true")
  let roundtrip_jpeg = match test_shape_image(reopened.slides()[0], new_id) {
    Some(image) => image
    None => fail("reopened inserted JPEG missing")
  }
  inspect(roundtrip_jpeg.mime, content="image/jpeg")
  let roundtrip_frame = match test_find_shape(reopened, 0, new_id) {
    Some(shape) => shape.frame
    None => fail("reopened inserted picture missing")
  }
  inspect(roundtrip_frame == frame, content="true")
}

///|
test "multi-run CJK paragraphs map three formats and edit one middle run" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let shape = match test_find_shape(document, 1, 3) {
    Some(shape) => shape
    None => fail("body shape missing")
  }
  inspect(shape.paragraphs.length(), content="2")
  let runs = shape.paragraphs[0].runs
  inspect(runs.length(), content="3")
  inspect(runs[0].text, content="打开 PPTX · ")
  inspect(runs[1].text, content="渲染形状 · ")
  inspect(runs[2].text, content="编辑文本框")
  inspect(test_close(runs[0].font_size_pt, 20.0), content="true")
  inspect(test_close(runs[1].font_size_pt, 18.0), content="true")
  inspect(test_close(runs[2].font_size_pt, 16.0), content="true")
  inspect(runs[0].bold, content="true")
  inspect(runs[1].italic, content="true")
  inspect(runs[2].underline, content="true")
  inspect(runs[0].bold && !runs[1].bold, content="true")

  let blue = @mooffice_pptx.MoColor::new(0.05, 0.38, 0.78)
  let format : @mooffice_pptx.MoRunFormat = {
    bold: Some(true),
    italic: Some(false),
    underline: Some(true),
    font_size_pt: Some(26.0),
    color: Some(blue),
    align: None,
  }
  let edited = document.edit_run(1, 3, 0, 1, "渲染图形 · ") catch {
    error => fail("edit run failed: " + error.to_string())
  }
  let formatted = edited.format_run(1, 3, 0, 1, format) catch {
    error => fail("format run failed: " + error.to_string())
  }
  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(formatted)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let roundtrip = match test_find_shape(reopened, 1, 3) {
    Some(shape) => shape
    None => fail("body shape missing after reopen")
  }
  let roundtrip_runs = roundtrip.paragraphs[0].runs
  inspect(roundtrip_runs.length(), content="3")
  inspect(roundtrip_runs[0].text, content="打开 PPTX · ")
  inspect(roundtrip_runs[1].text, content="渲染图形 · ")
  inspect(roundtrip_runs[2].text, content="编辑文本框")
  inspect(roundtrip_runs[0].bold, content="true")
  inspect(roundtrip_runs[1].bold, content="true")
  inspect(roundtrip_runs[1].italic, content="false")
  inspect(roundtrip_runs[1].underline, content="true")
  inspect(roundtrip_runs[2].underline, content="true")
  inspect(test_close(roundtrip_runs[1].font_size_pt, 26.0), content="true")
  inspect(test_close(roundtrip_runs[0].font_size_pt, 20.0), content="true")
  inspect(test_close(roundtrip_runs[2].font_size_pt, 16.0), content="true")
  match roundtrip_runs[1].color {
    Some(color) =>
      inspect(
        test_close(color.r, 0.05) &&
        test_close(color.g, 0.38) &&
        test_close(color.b, 0.78),
        content="true",
      )
    None => fail("middle run color missing after reopen")
  }
  inspect(
    roundtrip.paragraphs[1].plain_text(),
    content="Save, reopen, and keep the edit intact.",
  )
}

///|
test "insert paragraph after a run inherits formatting and survives reopen" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let edited = document.insert_paragraph_after(1, 3, 0, 2, "新增段落") catch {
    error => fail("insert paragraph failed: " + error.to_string())
  }
  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(edited)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let shape = match test_find_shape(reopened, 1, 3) {
    Some(shape) => shape
    None => fail("body shape missing after reopen")
  }
  inspect(shape.paragraphs.length(), content="3")
  inspect(shape.paragraphs[1].plain_text(), content="新增段落")
  let runs = shape.paragraphs[1].runs
  inspect(runs.length(), content="1")
  inspect(runs[0].underline, content="true")
  inspect(test_close(runs[0].font_size_pt, 16.0), content="true")
}
