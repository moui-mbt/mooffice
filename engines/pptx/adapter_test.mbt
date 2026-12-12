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
