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
test "demo fixture opens with two slides and mapped title text" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  inspect(document.slide_count(), content="2")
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
  inspect(document.slide_count(), content="2")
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
  inspect(shapes.length(), content="6")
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
      @mooffice_pptx.RoundRect,
      @mooffice_pptx.Ellipse,
      @mooffice_pptx.Line,
      @mooffice_pptx.Rect,
    ],
    content="true",
  )
  inspect(z_values == [0, 1, 2, 3, 4, 5], content="true")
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
  inspect(updated.slides()[0].shapes.length(), content="7")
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
  inspect(duplicate.0.slides()[0].shapes.length(), content="8")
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
  inspect(deleted.slides()[0].shapes.length(), content="7")

  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(deleted)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.slides()[0].shapes.length(), content="7")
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
  inspect(added.0.slide_count(), content="3")
  inspect(added.1, content="2")

  let duplicated = added.0.duplicate_slide(0) catch {
    error => fail("duplicate slide failed: " + error.to_string())
  }
  inspect(duplicated.0.slide_count(), content="4")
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
  inspect(removed.slide_count(), content="3")
  let reopened = @mooffice_pptx.PptxDocument::load(shape_bytes(removed)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.slide_count(), content="3")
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
