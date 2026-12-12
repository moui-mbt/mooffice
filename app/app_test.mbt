///|
fn shape_text(slide : @engine.MoSlide, shape_id : Int32) -> String {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return shape.plain_text()
    }
  }
  ""
}

///|
test "demo model exposes the expected slide count and title" {
  let model = @app.Model::new()
  inspect(model.slide_count(), content="2")
  inspect(model.current_slide_title(), content="MoOffice M0")
  let slide = match model.current_slide() {
    Some(slide) => slide
    None => fail("demo did not load")
  }
  inspect(shape_text(slide, 2), content="MoOffice M0")
}

///|
test "edit title goes through messages and marks the model dirty" {
  let opened = @app.update(@app.Model::new(), @app.StartTitleEdit)
  inspect(opened.is_editing(), content="true")
  inspect(opened.editing_shape(), content="2")
  let typed = @app.update(
    opened,
    @app.TitleDraftChanged("MoOffice M0 已编辑"),
  )
  let committed = @app.update(typed, @app.CommitTitle)
  inspect(committed.is_dirty(), content="true")
  inspect(committed.is_editing(), content="false")
  inspect(committed.history_length(), content="1")
  let slide = match committed.current_slide() {
    Some(slide) => slide
    None => fail("document disappeared after edit")
  }
  inspect(shape_text(slide, 2), content="MoOffice M0 已编辑")
}

///|
test "save callback records the path and serialized bytes" {
  let opened = @app.update(@app.Model::new(), @app.StartTitleEdit)
  let typed = @app.update(
    opened,
    @app.TitleDraftChanged("MoOffice M0 已编辑"),
  )
  let committed = @app.update(typed, @app.CommitTitle)
  let paths : Array[String] = []
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    paths.push(path)
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(committed, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  inspect(paths.length(), content="1")
  inspect(saved.save_path_value(), content="moslide-demo-edited.pptx")
  inspect(payloads.length(), content="1")

  let reopened = @engine.PptxDocument::load(payloads[0]) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let slide = reopened.slide_at(0) catch {
    error => fail("slide load failed: " + error.to_string())
  }
  inspect(shape_text(slide, 2), content="MoOffice M0 已编辑")
}

///|
test "undo restores the serialized pre-edit snapshot" {
  let opened = @app.update(@app.Model::new(), @app.StartTitleEdit)
  let typed = @app.update(opened, @app.TitleDraftChanged("临时标题"))
  let committed = @app.update(typed, @app.CommitTitle)
  let undone = @app.update(committed, @app.Undo)
  let slide = match undone.current_slide() {
    Some(slide) => slide
    None => fail("document disappeared after undo")
  }
  inspect(shape_text(slide, 2), content="MoOffice M0")
  inspect(undone.is_dirty(), content="true")
}
