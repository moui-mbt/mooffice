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
fn shape_by_id(slide : @engine.MoSlide, shape_id : Int32) -> @engine.MoShape? {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return Some(shape)
    }
  }
  None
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

///|
fn test_pointer(
  x : Double,
  y : Double,
  phase : @core.PointerPhase,
) -> @app.CanvasPointerInput {
  { x, y, width: 1000.0, height: 700.0, phase, shift: false, }
}

///|
fn test_key(key : String, shift : Bool) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift,
    control: false,
    alt: false,
    meta: false,
  }
}

///|
fn test_canvas_slide_rect(model : @app.Model) -> @core.Rect {
  let document = match model.document_opt() {
    Some(document) => document
    None => abort("document is not loaded")
  }
  @renderer.slide_rect(
    document.slide_width_emu(),
    document.slide_height_emu(),
    @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0),
  )
}

///|
fn test_shape_frame(
  model : @app.Model,
  slide_index : Int32,
  shape_id : Int32,
) -> @engine.MoFrame? {
  let document = match model.document_opt() {
    Some(document) => document
    None => return None
  }
  let slide = document.slide_at(slide_index) catch { _ => return None }
  for shape in slide.shapes {
    if shape.id == shape_id {
      return Some(shape.frame)
    }
  }
  None
}

///|
fn test_shape_center(
  model : @app.Model,
  slide_index : Int32,
  shape_id : Int32,
) -> @core.Point {
  let document = match model.document_opt() {
    Some(document) => document
    None => abort("document is not loaded")
  }
  let slide = document.slide_at(slide_index) catch {
    _ => abort("slide is out of range")
  }
  let mut found : @engine.MoShape? = None
  for shape in slide.shapes {
    if shape.id == shape_id {
      found = Some(shape)
    }
  }
  let shape = match found {
    Some(shape) => shape
    None => abort("shape not found: " + shape_id.to_string())
  }
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0)
  let scale = @renderer.fit_scale(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
    28.0,
  )
  let page = @renderer.slide_rect(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
  )
  @core.Point::new(
    x=page.origin.x +
      (shape.frame.x_emu + shape.frame.cx_emu / 2L).to_double() * scale,
    y=page.origin.y +
      (shape.frame.y_emu + shape.frame.cy_emu / 2L).to_double() * scale,
  )
}

///|
fn click_at(model : @app.Model, point : @core.Point) -> @app.Model {
  let down = @app.update(
    model,
    @app.CanvasPointer(test_pointer(point.x, point.y, @core.Down)),
  )
  @app.update(
    down,
    @app.CanvasPointer(test_pointer(point.x, point.y, @core.Up)),
  )
}

///|
fn click_shape(
  model : @app.Model,
  slide_index : Int32,
  shape_id : Int32,
) -> @app.Model {
  let on_slide = @app.update(model, @app.SelectSlide(slide_index))
  let point = test_shape_center(on_slide, slide_index, shape_id)
  click_at(on_slide, point)
}

///|
fn test_sheet_pointer(
  x : Double,
  y : Double,
  phase : @core.PointerPhase,
) -> @app.SheetPointerInput {
  {
    x,
    y,
    width: 900.0,
    height: 520.0,
    phase,
    wheel_x: 0.0,
    wheel_y: 0.0,
    control: false,
    shift: false,
  }
}

///|
fn test_sheet_key(key : String, shift : Bool) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift,
    control: false,
    alt: false,
    meta: false,
  }
}

///|
test "click selects a shape and clicking empty slide area clears selection" {
  let model = @app.Model::new()
  let selected = click_shape(model, 0, 2)
  inspect(selected.selected_shape_id() == Some(2), content="true")
  let page = test_canvas_slide_rect(selected)
  let empty = @core.Point::new(
    x=page.origin.x + page.size.width * 0.92,
    y=page.origin.y + page.size.height * 0.92,
  )
  let cleared = click_at(selected, empty)
  inspect(cleared.selected_shape_id() is None, content="true")
}

///|
test "pointer drag moves a shape, records one undo step, and undo/redo return frames" {
  let model = click_shape(@app.Model::new(), 0, 2)
  let initial = match test_shape_frame(model, 0, 2) {
    Some(frame) => frame
    None => fail("title shape missing")
  }
  let center = test_shape_center(model, 0, 2)
  let down = @app.update(
    model,
    @app.CanvasPointer(test_pointer(center.x, center.y, @core.Down)),
  )
  let moved = @app.update(
    down,
    @app.CanvasPointer(
      test_pointer(center.x + 36.0, center.y + 24.0, @core.Move),
    ),
  )
  let released = @app.update(
    moved,
    @app.CanvasPointer(test_pointer(center.x + 36.0, center.y + 24.0, @core.Up)),
  )
  let moved_frame = match test_shape_frame(released, 0, 2) {
    Some(frame) => frame
    None => fail("title shape missing after drag")
  }
  inspect(moved_frame.x_emu > initial.x_emu, content="true")
  inspect(moved_frame.y_emu > initial.y_emu, content="true")
  inspect(released.undo_length(), content="1")
  inspect(released.is_dirty(), content="true")

  let undone = @app.update(released, @app.Undo)
  let restored = match test_shape_frame(undone, 0, 2) {
    Some(frame) => frame
    None => fail("title shape missing after undo")
  }
  inspect(restored == initial, content="true")
  inspect(undone.redo_length(), content="1")

  let redone = @app.update(undone, @app.Redo)
  let again = match test_shape_frame(redone, 0, 2) {
    Some(frame) => frame
    None => fail("title shape missing after redo")
  }
  inspect(again == moved_frame, content="true")
}

///|
test "resize math enforces minimum size and preserves image aspect" {
  let initial : @engine.MoFrame = {
    x_emu: 100000L,
    y_emu: 200000L,
    cx_emu: 1000000L,
    cy_emu: 500000L,
    rotation_deg: 0.0,
    flip_h: false,
    flip_v: false,
  }
  let minimum = @app.resize_frame(
    initial,
    @renderer.BottomRight,
    -5000000L,
    -5000000L,
    127000L,
    127000L,
    false,
  )
  inspect(minimum.cx_emu, content="127000")
  inspect(minimum.cy_emu, content="127000")
  inspect(minimum.x_emu, content="100000")
  inspect(minimum.y_emu, content="200000")

  let aspect = @app.resize_frame(
    initial,
    @renderer.BottomRight,
    1000000L,
    0L,
    127000L,
    127000L,
    true,
  )
  inspect(aspect.cx_emu, content="2000000")
  inspect(aspect.cy_emu, content="1000000")
}

///|
test "corner handle drag resizes the selected shape and undo restores it" {
  let selected = click_shape(@app.Model::new(), 0, 3)
  let shape = match selected.selected_shape() {
    Some(shape) => shape
    None => fail("subtitle shape not selected")
  }
  let document = match selected.document_opt() {
    Some(document) => document
    None => fail("document is not loaded")
  }
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=700.0)
  let scale = @renderer.fit_scale(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
    28.0,
  )
  let page = @renderer.slide_rect(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
  )
  let shape_rect = @renderer.shape_px_rect(
    shape,
    scale,
    page.origin.x,
    page.origin.y,
  )
  let handle = @core.Point::new(x=shape_rect.max_x(), y=shape_rect.max_y())
  let initial = shape.frame
  let down = @app.update(
    selected,
    @app.CanvasPointer(test_pointer(handle.x, handle.y, @core.Down)),
  )
  let resized = @app.update(
    down,
    @app.CanvasPointer(
      test_pointer(handle.x + 24.0, handle.y + 12.0, @core.Move),
    ),
  )
  let released = @app.update(
    resized,
    @app.CanvasPointer(test_pointer(handle.x + 24.0, handle.y + 12.0, @core.Up)),
  )
  let updated = match test_shape_frame(released, 0, 3) {
    Some(frame) => frame
    None => fail("subtitle shape missing after resize")
  }
  inspect(updated.cx_emu > initial.cx_emu, content="true")
  inspect(updated.cy_emu > initial.cy_emu, content="true")
  inspect(released.undo_length(), content="1")
  let undone = @app.update(released, @app.Undo)
  let restored = match test_shape_frame(undone, 0, 3) {
    Some(frame) => frame
    None => fail("subtitle shape missing after undo")
  }
  inspect(restored == initial, content="true")
}

///|
test "arrow keys nudge small and Shift+arrow nudge larger" {
  let selected = click_shape(@app.Model::new(), 0, 2)
  let initial = match test_shape_frame(selected, 0, 2) {
    Some(frame) => frame
    None => fail("title shape missing")
  }
  let small = @app.update(
    selected,
    @app.CanvasKey(test_key("ArrowRight", false)),
  )
  let small_frame = match test_shape_frame(small, 0, 2) {
    Some(frame) => frame
    None => fail("title shape missing after nudge")
  }
  inspect(small_frame.x_emu - initial.x_emu, content="127000")
  inspect(small_frame.y_emu == initial.y_emu, content="true")

  let large = @app.update(small, @app.CanvasKey(test_key("ArrowDown", true)))
  let large_frame = match test_shape_frame(large, 0, 2) {
    Some(frame) => frame
    None => fail("title shape missing after large nudge")
  }
  inspect(large_frame.y_emu - small_frame.y_emu, content="635000")
}

///|
test "Delete removes the selected shape and undo restores it" {
  let selected = click_shape(@app.Model::new(), 0, 2)
  let deleted = @app.update(selected, @app.CanvasKey(test_key("Delete", false)))
  let slide = match deleted.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared")
  }
  inspect(shape_text(slide, 2), content="")
  inspect(deleted.undo_length(), content="1")
  let restored = @app.update(deleted, @app.Undo)
  let restored_slide = match restored.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after undo")
  }
  inspect(shape_text(restored_slide, 2), content="MoOffice M0")
}

///|
test "duplicate selects a new shape and z-order commands change shape order" {
  let selected = click_shape(@app.Model::new(), 1, 3)
  let duplicated = @app.update(selected, @app.DuplicateShape)
  let duplicated_id = match duplicated.selected_shape_id() {
    Some(id) => id
    None => fail("duplicate did not select a shape")
  }
  inspect(duplicated_id == 3, content="false")
  let slide = match duplicated.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared")
  }
  inspect(slide.shapes.length(), content="8")
  let mut duplicate_z = -1
  for shape in slide.shapes {
    if shape.id == duplicated_id {
      duplicate_z = shape.z
    }
  }
  inspect(duplicate_z, content="7")

  let sent_back = @app.update(duplicated, @app.SendBackward)
  let slide = match sent_back.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after z-order command")
  }
  inspect(slide.shapes[6].id, content=duplicated_id.to_string())
  let forwarded = @app.update(sent_back, @app.BringForward)
  let slide = match forwarded.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after bring forward")
  }
  inspect(slide.shapes[7].id, content=duplicated_id.to_string())
}

///|
test "any non-title text shape can be edited in place and canceled safely" {
  let selected = click_shape(@app.Model::new(), 1, 3)
  let editing = @app.update(selected, @app.StartTextEditSelected)
  inspect(editing.is_editing(), content="true")
  inspect(editing.editing_shape(), content="3")
  inspect(editing.editing_run_mode(), content="true")
  inspect(editing.selected_run_address() == Some((0, 0)), content="true")
  let typed = @app.update(editing, @app.TextDraftChanged("正文 M1 已编辑"))
  let committed = @app.update(typed, @app.CommitText)
  inspect(committed.is_editing(), content="false")
  let slide = match committed.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared")
  }
  let body = match shape_by_id(slide, 3) {
    Some(shape) => shape
    None => fail("body shape disappeared")
  }
  inspect(body.paragraphs[0].runs.length(), content="3")
  inspect(body.paragraphs[0].runs[0].text, content="正文 M1 已编辑")
  inspect(body.paragraphs[0].runs[1].text, content="渲染形状 · ")
  inspect(body.paragraphs[0].runs[2].text, content="编辑文本框")
  inspect(shape_text(slide, 2), content="M0 vertical spike")

  let editing_again = @app.update(committed, @app.StartTextEditSelected)
  let typed_again = @app.update(
    editing_again,
    @app.TextDraftChanged("不应提交"),
  )
  let canceled = @app.update(typed_again, @app.CancelTextEdit)
  let slide = match canceled.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after cancel")
  }
  let body = match shape_by_id(slide, 3) {
    Some(shape) => shape
    None => fail("body shape disappeared after cancel")
  }
  inspect(body.paragraphs[0].runs[0].text, content="正文 M1 已编辑")
  inspect(body.paragraphs[0].runs[1].text, content="渲染形状 · ")
  inspect(canceled.history_length(), content="1")
}

///|
test "formatting commands apply bold italic size color and alignment" {
  let selected = click_shape(@app.Model::new(), 0, 3)
  let run_selected = @app.update(selected, @app.SelectRun(0, 1))
  let bold = @app.update(run_selected, @app.ToggleBold)
  let italic = @app.update(bold, @app.ToggleItalic)
  let sized = @app.update(italic, @app.ChangeFontSize(2.0))
  let colored = @app.update(sized, @app.SetTextColor(1))
  let aligned = @app.update(colored, @app.SetAlignment(@engine.Center))
  let shape = match aligned.selected_shape() {
    Some(shape) => shape
    None => fail("subtitle shape disappeared")
  }
  inspect(shape.paragraphs[0].runs[0].bold, content="true")
  inspect(shape.paragraphs[0].runs[0].italic, content="false")
  inspect(shape.paragraphs[0].runs[0].font_size_pt, content="20")
  inspect(shape.paragraphs[0].runs[1].bold, content="true")
  inspect(shape.paragraphs[0].runs[1].italic, content="false")
  inspect(shape.paragraphs[0].runs[1].font_size_pt, content="22")
  inspect(shape.paragraphs[0].runs[2].underline, content="true")
  inspect(shape.paragraphs[0].align == @engine.Center, content="true")
  match shape.paragraphs[0].runs[1].color {
    Some(color) => inspect(color.r > 0.7, content="true")
    None => fail("text color was not applied")
  }
}

///|
test "demo images expose real PNG and JPEG bytes with crop and frame" {
  let model = @app.Model::new()
  let slide_zero = match model.thumbnail_slide(0) {
    Some(slide) => slide
    None => fail("slide 0 missing")
  }
  let png_shape = match shape_by_id(slide_zero, 8) {
    Some(shape) => shape
    None => fail("demo PNG shape missing")
  }
  inspect(png_shape.kind == @engine.Image, content="true")
  let png = match png_shape.image {
    Some(image) => image
    None => fail("demo PNG image DTO missing")
  }
  inspect(png.bytes.length() > 1000, content="true")
  inspect(png.mime, content="image/png")
  inspect(png.width_px, content="240")
  inspect(png.height_px, content="135")
  inspect(png.crop_left == 6.0, content="true")
  inspect(png.crop_right == 6.0, content="true")
  inspect(png.crop_top == 4.0, content="true")
  inspect(png.crop_bottom == 4.0, content="true")
  inspect(png_shape.frame.rotation_deg == -3.0, content="true")

  let slide_one = match model.thumbnail_slide(1) {
    Some(slide) => slide
    None => fail("slide 1 missing")
  }
  let jpeg_shape = match shape_by_id(slide_one, 8) {
    Some(shape) => shape
    None => fail("demo JPEG shape missing")
  }
  let jpeg = match jpeg_shape.image {
    Some(image) => image
    None => fail("demo JPEG image DTO missing")
  }
  inspect(jpeg.bytes.length() > 1000, content="true")
  inspect(jpeg.mime, content="image/jpeg")
  inspect(jpeg.width_px, content="240")
  inspect(jpeg.height_px, content="135")
  inspect(jpeg_shape.frame.flip_h, content="true")
  inspect(jpeg_shape.frame.rotation_deg == 4.0, content="true")
}

///|
test "insert picture selects image and undo redo save reopen keep media" {
  let model = @app.Model::new()
  let inserted = @app.update(model, @app.InsertPicture)
  let new_id = match inserted.selected_shape_id() {
    Some(id) => id
    None => fail("inserted picture was not selected")
  }
  inspect(new_id == 8, content="false")
  let slide = match inserted.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after insert")
  }
  inspect(slide.shapes.length(), content="5")
  let picture = match shape_by_id(slide, new_id) {
    Some(shape) => shape
    None => fail("inserted picture missing")
  }
  inspect(picture.kind == @engine.Image, content="true")
  match picture.image {
    Some(image) => inspect(image.mime, content="image/png")
    None => fail("inserted picture has no image DTO")
  }
  inspect(inserted.undo_length(), content="1")
  inspect(inserted.is_dirty(), content="true")

  let undone = @app.update(inserted, @app.Undo)
  let slide = match undone.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after undo")
  }
  inspect(slide.shapes.length(), content="4")
  let redone = @app.update(undone, @app.Redo)
  let slide = match redone.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after redo")
  }
  inspect(slide.shapes.length(), content="5")

  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(redone, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  let reopened = @engine.PptxDocument::load(payloads[0]) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let slide = reopened.slide_at(0) catch {
    error => fail("slide load failed: " + error.to_string())
  }
  inspect(slide.shapes.length(), content="5")
  let reopened_picture = match shape_by_id(slide, new_id) {
    Some(shape) => shape
    None => fail("inserted picture missing after reopen")
  }
  match reopened_picture.image {
    Some(image) => {
      inspect(image.mime, content="image/png")
      inspect(image.bytes.length() > 1000, content="true")
    }
    None => fail("inserted picture lost image bytes after reopen")
  }
  match shape_by_id(slide, 8) {
    Some(shape) => inspect(shape.kind == @engine.Image, content="true")
    None => fail("demo PNG was destroyed by insert")
  }
}

///|
test "editing a middle run saves and reopens text and run formatting" {
  let selected = click_shape(@app.Model::new(), 1, 3)
  let run_selected = @app.update(selected, @app.SelectRun(0, 1))
  let editing = @app.update(run_selected, @app.StartRunEditSelected)
  inspect(editing.editing_run_mode(), content="true")
  inspect(editing.editing_run_address() == (0, 1), content="true")
  let typed = @app.update(
    editing,
    @app.TextDraftChanged("中间 run 已编辑"),
  )
  let committed = @app.update(typed, @app.CommitText)
  let bold = @app.update(committed, @app.ToggleBold)
  let sized = @app.update(bold, @app.ChangeFontSize(4.0))
  let colored = @app.update(sized, @app.SetTextColor(2))
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(colored, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  let reopened = @engine.PptxDocument::load(payloads[0]) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let slide = reopened.slide_at(1) catch {
    error => fail("slide load failed: " + error.to_string())
  }
  let body = match shape_by_id(slide, 3) {
    Some(shape) => shape
    None => fail("body shape missing after reopen")
  }
  inspect(body.paragraphs[0].runs.length(), content="3")
  inspect(body.paragraphs[0].runs[0].text, content="打开 PPTX · ")
  inspect(body.paragraphs[0].runs[1].text, content="中间 run 已编辑")
  inspect(body.paragraphs[0].runs[2].text, content="编辑文本框")
  inspect(body.paragraphs[0].runs[0].font_size_pt, content="20")
  inspect(body.paragraphs[0].runs[2].font_size_pt, content="16")
  let middle = body.paragraphs[0].runs[1]
  inspect(middle.font_size_pt, content="22")
  inspect(middle.bold, content="true")
  inspect(middle.italic, content="true")
  inspect(middle.underline, content="false")
  match middle.color {
    Some(color) => inspect(color.b > 0.6, content="true")
    None => fail("middle run color missing after reopen")
  }
}

///|
test "Enter commits the run and appends a new paragraph without merging" {
  let selected = click_shape(@app.Model::new(), 0, 3)
  let run_selected = @app.update(selected, @app.SelectRun(0, 1))
  let editing = @app.update(run_selected, @app.StartRunEditSelected)
  let typed = @app.update(editing, @app.TextDraftChanged("第二 run"))
  let no_merge = @app.update(
    typed,
    @app.CanvasKey(test_key("Backspace", false)),
  )
  inspect(no_merge.is_editing(), content="true")
  inspect(no_merge.selected_run_address() == Some((0, 1)), content="true")
  let next_paragraph = @app.update(no_merge, @app.CommitTextAndNewParagraph)
  inspect(next_paragraph.is_editing(), content="true")
  inspect(next_paragraph.selected_run_address() == Some((1, 0)), content="true")
  let slide = match next_paragraph.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after new paragraph")
  }
  let shape = match shape_by_id(slide, 3) {
    Some(shape) => shape
    None => fail("subtitle shape missing after new paragraph")
  }
  inspect(shape.paragraphs.length(), content="2")
  inspect(shape.paragraphs[0].runs.length(), content="3")
  inspect(shape.paragraphs[0].runs[1].text, content="第二 run")
  inspect(shape.paragraphs[1].runs.length(), content="1")
  inspect(shape.paragraphs[1].runs[0].text, content="")

  let typed_new = @app.update(
    next_paragraph,
    @app.TextDraftChanged("新增段落"),
  )
  let committed = @app.update(typed_new, @app.CommitText)
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let _ = @app.update_with_save(committed, @app.Save, save)
  let reopened = @engine.PptxDocument::load(payloads[0]) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let slide = reopened.slide_at(0) catch {
    error => fail("slide load failed: " + error.to_string())
  }
  let shape = match shape_by_id(slide, 3) {
    Some(shape) => shape
    None => fail("subtitle shape missing after reopen")
  }
  inspect(shape.paragraphs.length(), content="2")
  inspect(shape.paragraphs[0].runs[1].text, content="第二 run")
  inspect(shape.paragraphs[1].runs[0].text, content="新增段落")
}

///|
test "native PDF export writes a real PDF for current in-memory edits" {
  let model = @app.Model::new()
  let pdfs : Array[(String, FixedArray[Byte])] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    pdfs.push((path, bytes))
    Ok(())
  }
  let exported = @app.update_with_save(model, @app.ExportPdf, save)
  inspect(exported.pdf_available_value(), content="true")
  inspect(exported.pdf_path_value(), content="moslide-demo.pdf")
  inspect(exported.pdf_pages_value(), content="2")
  inspect(exported.pdf_bytes_value() > 10000, content="true")
  inspect(exported.pdf_error_value() is None, content="true")
  inspect(pdfs.length(), content="1")
  let (_, pdf) = pdfs[0]
  inspect(pdf.length() == exported.pdf_bytes_value(), content="true")
  inspect(pdf[0] == b'%', content="true")
  inspect(pdf[1] == b'P', content="true")
  inspect(pdf[2] == b'D', content="true")
  inspect(pdf[3] == b'F', content="true")
  inspect(pdf[4] == b'-', content="true")

  let bytes = @engine.demo_bytes() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let source_model = @app.Model::new(
    initial_path="fixtures/mooffice-demo.pptx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  let source_pdfs : Array[String] = []
  let save_source : (String, FixedArray[Byte]) -> Result[Unit, String] = (
    path,
    _bytes,
  ) => {
    source_pdfs.push(path)
    Ok(())
  }
  let source_exported = @app.update_with_save(
    source_model,
    @app.ExportPdf,
    save_source,
  )
  inspect(source_exported.pdf_path_value(), content="fixtures/moslide-demo.pdf")
  inspect(source_pdfs.length(), content="1")
}

///|
test "slide add duplicate delete and move update selection and undo" {
  let model = @app.Model::new()
  let added = @app.update(model, @app.AddSlide)
  inspect(added.slide_count(), content="3")
  inspect(added.current_slide_title() != "", content="true")
  inspect(added.is_dirty(), content="true")
  inspect(
    added.thumbnail_cache_revision() == added.revision_value(),
    content="true",
  )

  let duplicated = @app.update(added, @app.DuplicateSlide)
  inspect(duplicated.slide_count(), content="4")
  let moved_up = @app.update(duplicated, @app.MoveSlideUp)
  inspect(moved_up.slide_count(), content="4")
  let moved_down = @app.update(moved_up, @app.MoveSlideDown)
  inspect(moved_down.slide_count(), content="4")
  let deleted = @app.update(moved_down, @app.DeleteSlide)
  inspect(deleted.slide_count(), content="3")

  let undone = @app.update(deleted, @app.Undo)
  inspect(undone.slide_count(), content="4")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.slide_count(), content="3")
}

///|
test "last slide cannot be deleted" {
  let one_slide = @app.update(
    @app.update(@app.Model::new(), @app.DeleteSlide),
    @app.DeleteSlide,
  )
  inspect(one_slide.slide_count(), content="1")
  let refused = @app.update(one_slide, @app.DeleteSlide)
  inspect(refused.slide_count(), content="1")
}

///|
test "undo history is capped at 50 snapshots" {
  let selected = click_shape(@app.Model::new(), 0, 3)
  let mut model = selected
  for _ in 0..<55 {
    model = @app.update(model, @app.ToggleBold)
  }
  inspect(model.undo_length(), content="50")
  for _ in 0..<50 {
    model = @app.update(model, @app.Undo)
  }
  inspect(model.undo_length(), content="0")
  inspect(model.redo_length(), content="50")
}

///|
test "save after undo writes the reverted text" {
  let selected = click_shape(@app.Model::new(), 0, 2)
  let editing = @app.update(selected, @app.StartTextEditSelected)
  let typed = @app.update(editing, @app.TextDraftChanged("临时标题"))
  let committed = @app.update(typed, @app.CommitText)
  let undone = @app.update(committed, @app.Undo)
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(undone, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  let reopened = @engine.PptxDocument::load(payloads[0]) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let slide = reopened.slide_at(0) catch {
    error => fail("slide load failed: " + error.to_string())
  }
  inspect(shape_text(slide, 2), content="MoOffice M0")
}

///|
test "save and reopen preserve edited text, moved frame, and added slide" {
  let selected = click_shape(@app.Model::new(), 1, 3)
  let editing = @app.update(selected, @app.StartTextEditSelected)
  let typed = @app.update(editing, @app.TextDraftChanged("M1 round-trip body"))
  let committed = @app.update(typed, @app.CommitText)
  let center = test_shape_center(committed, 1, 3)
  let down = @app.update(
    committed,
    @app.CanvasPointer(test_pointer(center.x, center.y, @core.Down)),
  )
  let moved = @app.update(
    down,
    @app.CanvasPointer(
      test_pointer(center.x + 32.0, center.y + 20.0, @core.Move),
    ),
  )
  let released = @app.update(
    moved,
    @app.CanvasPointer(test_pointer(center.x + 32.0, center.y + 20.0, @core.Up)),
  )
  let with_slide = @app.update(released, @app.AddSlide)
  let moved_frame = match test_shape_frame(with_slide, 1, 3) {
    Some(frame) => frame
    None => fail("body shape missing")
  }
  let payloads : Array[FixedArray[Byte]] = []
  let paths : Array[String] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    paths.push(path)
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(with_slide, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  inspect(paths.length(), content="1")
  let reopened = @engine.PptxDocument::load(payloads[0]) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.slide_count(), content="3")
  let slide = reopened.slide_at(1) catch {
    error => fail("body slide load failed: " + error.to_string())
  }
  let body = match shape_by_id(slide, 3) {
    Some(shape) => shape
    None => fail("body shape missing after reopen")
  }
  inspect(body.paragraphs[0].runs.length(), content="3")
  inspect(body.paragraphs[0].runs[0].text, content="M1 round-trip body")
  inspect(body.paragraphs[0].runs[1].text, content="渲染形状 · ")
  inspect(body.paragraphs[0].runs[2].text, content="编辑文本框")
  let roundtrip_frame = match
    test_shape_frame(
      @app.Model::new(initial_bytes=Some(Bytes::from_array(payloads[0]))),
      1,
      3,
    ) {
    Some(frame) => frame
    None => fail("body shape missing after reopen")
  }
  inspect(roundtrip_frame.x_emu == moved_frame.x_emu, content="true")
  inspect(roundtrip_frame.y_emu == moved_frame.y_emu, content="true")
  inspect(roundtrip_frame.cx_emu == moved_frame.cx_emu, content="true")
  inspect(roundtrip_frame.cy_emu == moved_frame.cy_emu, content="true")
}

///|
test "document switch loads sheet demo and keeps MoSlide available" {
  let model = @app.Model::new()
  let sheet = @app.update(model, @app.SwitchDocument(@app.MoSheet))
  inspect(sheet.document_kind() == @app.MoSheet, content="true")
  inspect(sheet.sheet_count(), content="2")
  inspect(sheet.sheet_names() == ["概览", "数据"], content="true")
  inspect(sheet.active_sheet_index(), content="0")

  let slide = @app.update(sheet, @app.SwitchDocument(@app.MoSlide))
  inspect(slide.document_kind() == @app.MoSlide, content="true")
  inspect(slide.slide_count(), content="2")
  inspect(slide.current_slide_title(), content="MoOffice M0")
}

///|
test "CLI-shaped xlsx bytes open MoSheet and keep the source save path" {
  let bytes = @xlsx_engine.demo_bytes() catch {
    error => fail("sheet demo failed: " + error.to_string())
  }
  let model = @app.Model::new(
    initial_path="fixtures/mooffice-demo.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  inspect(model.document_kind() == @app.MoSheet, content="true")
  inspect(model.sheet_names() == ["概览", "数据"], content="true")
  inspect(model.save_path_value(), content="fixtures/mooffice-demo.xlsx")
  inspect(model.is_dirty(), content="false")
}

///|
test "sheet pointer hit test selects a cell and updates selection state" {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let viewport = @sheet_renderer.GridViewport::new(900.0, 520.0)
  let rect = @sheet_renderer.cell_rect(viewport, 3, 2)
  let selected = @app.update(
    data,
    @app.SheetPointer(
      test_sheet_pointer(rect.origin.x + 8.0, rect.origin.y + 8.0, @core.Down),
    ),
  )
  inspect(selected.selected_cell().ref_name(), content="B3")
  inspect(selected.is_dirty(), content="false")
}

///|
test "edit a non-title CJK cell, undo, redo, and keep the new value" {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let cell = @app.update(data, @app.SelectCell(4, 1))
  inspect(cell.selected_cell().ref_name(), content="A4")
  inspect(cell.selected_cell_edit_text(), content="CJK 测试")
  let editing = @app.update(cell, @app.StartCellEdit)
  inspect(editing.sheet_is_editing(), content="true")
  let typed = @app.update(editing, @app.CellDraftChanged("CJK 已编辑"))
  let committed = @app.update(typed, @app.CommitCell)
  inspect(committed.is_dirty(), content="true")
  inspect(committed.selected_cell_edit_text(), content="CJK 已编辑")
  inspect(committed.history_length(), content="1")

  let undone = @app.update(committed, @app.Undo)
  inspect(undone.selected_cell_edit_text(), content="CJK 测试")
  inspect(undone.redo_length(), content="1")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.selected_cell_edit_text(), content="CJK 已编辑")
}

///|
test "formula bar commits SUM formula and updates computed display" {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let formula = @app.update(data, @app.SelectCell(4, 4))
  inspect(formula.sheet_formula_draft(), content="=SUM(B4:C4)")
  let typed = @app.update(formula, @app.FormulaDraftChanged("=SUM(B2:B4)"))
  let committed = @app.update(typed, @app.CommitFormula)
  let cell = match committed.sheet_cell(1, 4, 4) {
    Some(cell) => cell
    None => fail("formula cell missing after commit")
  }
  inspect(cell.formula == Some("SUM(B2:B4)"), content="true")
  inspect(cell.raw, content="=SUM(B2:B4)")
  inspect(cell.display, content="257.5")
  inspect(committed.sheet_formula_draft(), content="=SUM(B2:B4)")
}

///|
test "sheet keyboard moves selection, starts typing, commits, and clears" {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let at_b2 = @app.update(data, @app.SelectCell(2, 2))
  let moved = @app.update(
    at_b2,
    @app.SheetKey(test_sheet_key("ArrowDown", false)),
  )
  inspect(moved.selected_cell().ref_name(), content="B3")
  let typed = @app.update(moved, @app.SheetKey(test_sheet_key("中", false)))
  inspect(typed.sheet_is_editing(), content="true")
  let editing_text = @app.update(typed, @app.CellDraftChanged("华南 M0"))
  let committed = @app.update(editing_text, @app.CommitCell)
  let cell = match committed.sheet_cell(1, 3, 2) {
    Some(cell) => cell
    None => fail("B3 missing")
  }
  inspect(cell.display, content="华南 M0")
  let cleared = @app.update(
    committed,
    @app.SheetKey(test_sheet_key("Delete", false)),
  )
  let cleared_cell = cleared.sheet_cell(1, 3, 2)
  let cleared_text = match cleared_cell {
    Some(cell) => cell.display
    None => ""
  }
  inspect(cleared_text, content="")
}

///|
test "sheet wheel scrolls and Ctrl-wheel zooms the virtual grid" {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let scrolled = @app.update(
    data,
    @app.SheetPointer({
      x: 200.0,
      y: 200.0,
      width: 900.0,
      height: 520.0,
      phase: @core.Move,
      wheel_x: 0.0,
      wheel_y: -3.0,
      control: false,
      shift: false,
    }),
  )
  inspect(scrolled.sheet_zoom(), content="1")
  let zoomed = @app.update(
    data,
    @app.SheetPointer({
      x: 200.0,
      y: 200.0,
      width: 900.0,
      height: 520.0,
      phase: @core.Move,
      wheel_x: 0.0,
      wheel_y: 1.0,
      control: true,
      shift: false,
    }),
  )
  inspect(zoomed.sheet_zoom() > 1.0, content="true")
}

///|
test "sheet edits save and reopen with CJK cell and SUM formula intact" {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let at_a4 = @app.update(data, @app.SelectCell(4, 1))
  let editing = @app.update(at_a4, @app.StartCellEdit)
  let typed = @app.update(editing, @app.CellDraftChanged("CJK 保存往返"))
  let cell_committed = @app.update(typed, @app.CommitCell)
  let at_d4 = @app.update(cell_committed, @app.SelectCell(4, 4))
  let formula_typed = @app.update(
    at_d4,
    @app.FormulaDraftChanged("=SUM(B2:B4)"),
  )
  let committed = @app.update(formula_typed, @app.CommitFormula)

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
  inspect(paths[0], content="mosheet-demo-edited.xlsx")
  inspect(payloads.length(), content="1")

  let reopened = @xlsx_engine.MoWorkbook::load(payloads[0]) catch {
    error => fail("xlsx reopen failed: " + error.to_string())
  }
  let a4 = match reopened.cell_at(1, 4, 1) {
    Some(cell) => cell
    None => fail("A4 missing after reopen")
  }
  inspect(a4.display, content="CJK 保存往返")
  let d4 = match reopened.cell_at(1, 4, 4) {
    Some(cell) => cell
    None => fail("D4 missing after reopen")
  }
  inspect(d4.formula == Some("SUM(B2:B4)"), content="true")
  inspect(d4.display, content="257.5")
}

///|
test "MoSlide commands still work after a sheet session" {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let slide = @app.update(sheet, @app.SwitchDocument(@app.MoSlide))
  let selected = click_shape(slide, 0, 2)
  inspect(selected.selected_shape_id() == Some(2), content="true")
  let edited = @app.update(selected, @app.StartTextEditSelected)
  let typed = @app.update(edited, @app.TextDraftChanged("M0 回归"))
  let committed = @app.update(typed, @app.CommitText)
  inspect(committed.is_dirty(), content="true")
  let current = match committed.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after sheet regression")
  }
  inspect(shape_text(current, 2), content="M0 回归")
}

///|
test "switching to MoWrite loads real DOCX pages, paragraphs, and selection" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  inspect(model.document_kind() == @app.MoWrite, content="true")
  inspect(model.write_page_count() >= 2, content="true")
  inspect(model.write_paragraph_count(), content="47")
  inspect(model.write_page_index(), content="0")
  inspect(model.write_selected_paragraph() == Some(0), content="true")
  inspect(
    model.write_selected_paragraph_address() == Some("p[1]"),
    content="true",
  )
  inspect(model.write_selected_page() == Some(0), content="true")

  let body = @app.update(model, @app.SelectWriteParagraph(1))
  inspect(body.write_selected_paragraph() == Some(1), content="true")
  inspect(
    body.write_selected_paragraph_address() == Some("p[2]"),
    content="true",
  )
  inspect(
    body.write_selected_run_address() == Some("p[2]/r[1]"),
    content="true",
  )
  inspect(
    body
    .write_selected_paragraph_text()
    .has_prefix("华南办公室季度纪要"),
    content="true",
  )
}

///|
test "select a paragraph on page two and follow its real pagelayout page" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let count = model.write_paragraph_count()
  let mut candidate = 1
  let mut found = false
  let mut selected = model
  while candidate < count {
    selected = @app.update(model, @app.SelectWriteParagraph(candidate))
    if selected.write_selected_page() == Some(1) {
      found = true
      break
    }
    candidate = candidate + 1
  }
  inspect(found, content="true")
  inspect(selected.write_page_index(), content="1")
}

///|
test "edit a CJK DOCX paragraph through messages and save then reopen it" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteParagraph(1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  inspect(editing.write_is_editing(), content="true")
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged(
      "华南办公室季度纪要：CJK 已编辑 · MoWrite M0",
    ),
  )
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  inspect(committed.write_is_editing(), content="false")
  inspect(committed.is_dirty(), content="true")
  inspect(committed.history_length(), content="1")
  inspect(
    committed.write_selected_paragraph_text(),
    content="华南办公室季度纪要：CJK 已编辑 · MoWrite M0",
  )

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
  inspect(paths[0], content="mowrite-demo-edited.docx")
  inspect(payloads.length(), content="1")

  let reopened = @docx_engine.MoDoc::load(payloads[0]) catch {
    error => fail("docx reopen failed: " + error.to_string())
  }
  let paragraph = match reopened.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("edited paragraph missing after reopen")
  }
  inspect(
    paragraph.plain_text,
    content="华南办公室季度纪要：CJK 已编辑 · MoWrite M0",
  )
  inspect(reopened.page_count() >= 2, content="true")
}

///|
test "switching paragraphs commits the pending DOCX edit before selecting" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteParagraph(1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged("切换段落前提交的 CJK 文本"),
  )
  let switched = @app.update(typed, @app.SelectWriteParagraph(2))
  inspect(switched.write_is_editing(), content="false")
  inspect(switched.write_selected_paragraph() == Some(2), content="true")
  let back = @app.update(switched, @app.SelectWriteParagraph(1))
  inspect(
    back.write_selected_paragraph_text(),
    content="切换段落前提交的 CJK 文本",
  )
  inspect(back.history_length(), content="1")
}

///|
test "DOCX edit undo and redo restore the spliced paragraph text" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteParagraph(1))
  let original = body.write_selected_paragraph_text()
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(editing, @app.WriteDraftChanged("CJK undo redo"))
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  inspect(committed.write_selected_paragraph_text(), content="CJK undo redo")
  let undone = @app.update(committed, @app.Undo)
  inspect(undone.write_selected_paragraph_text(), content=original)
  inspect(undone.redo_length(), content="1")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.write_selected_paragraph_text(), content="CJK undo redo")
}

///|
test "CLI-shaped DOCX bytes open MoWrite and save back to the source path" {
  let bytes = @docx_engine.demo_bytes() catch {
    error => fail("docx demo failed: " + error.to_string())
  }
  let model = @app.Model::new(
    initial_path="fixtures/mooffice-demo.docx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  inspect(model.document_kind() == @app.MoWrite, content="true")
  inspect(model.write_page_count() >= 2, content="true")
  inspect(model.save_path_value(), content="fixtures/mooffice-demo.docx")
  inspect(model.is_dirty(), content="false")

  let body = @app.update(model, @app.SelectWriteParagraph(1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged("CLI 来源路径 CJK"),
  )
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  let paths : Array[String] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, _bytes) => {
    paths.push(path)
    Ok(())
  }
  let saved = @app.update_with_save(committed, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  inspect(paths[0], content="fixtures/mooffice-demo.docx")
  inspect(saved.save_path_value(), content="fixtures/mooffice-demo.docx")
}

///|
test "DOCX save failure reports the callback error and stays dirty" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteParagraph(1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(editing, @app.WriteDraftChanged("保存失败 CJK"))
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  let failed = @app.update_with_save(committed, @app.Save, (_path, _bytes) => {
    Err("disk full")
  })
  inspect(failed.is_dirty(), content="true")
  inspect(failed.write_error() == Some("disk full"), content="true")
  inspect(failed.write_selected_paragraph_text(), content="保存失败 CJK")
}

///|
test "MoWrite undo history is bounded at 50 snapshots" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteParagraph(1))
  let mut current = body
  for index in 0..<55 {
    let editing = @app.update(current, @app.StartWriteParagraphEdit)
    let text = "CJK 历史 " + index.to_string()
    let typed = @app.update(editing, @app.WriteDraftChanged(text))
    current = @app.update(typed, @app.CommitWriteParagraph)
  }
  inspect(current.undo_length(), content="50")
  inspect(current.write_selected_paragraph_text(), content="CJK 历史 54")
  let undone = @app.update(current, @app.Undo)
  inspect(undone.redo_length(), content="1")
  inspect(undone.write_selected_paragraph_text(), content="CJK 历史 53")
}

///|
test "MoWrite, MoSheet, and MoSlide sessions keep isolated document state" {
  let write = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(write, @app.SelectWriteParagraph(1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(editing, @app.WriteDraftChanged("会话隔离 CJK"))
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  inspect(committed.is_dirty(), content="true")

  let sheet = @app.update(committed, @app.SwitchDocument(@app.MoSheet))
  inspect(sheet.document_kind() == @app.MoSheet, content="true")
  inspect(sheet.sheet_count(), content="2")
  inspect(sheet.is_dirty(), content="false")

  let slide = @app.update(sheet, @app.SwitchDocument(@app.MoSlide))
  inspect(slide.document_kind() == @app.MoSlide, content="true")
  inspect(slide.slide_count(), content="2")
  let selected = click_shape(slide, 0, 2)
  let slide_editing = @app.update(selected, @app.StartTextEditSelected)
  let slide_typed = @app.update(
    slide_editing,
    @app.TextDraftChanged("MoSlide 回归 CJK"),
  )
  let slide_committed = @app.update(slide_typed, @app.CommitText)
  let current = match slide_committed.current_slide() {
    Some(current) => current
    None => fail("slide missing after write regression")
  }
  inspect(shape_text(current, 2), content="MoSlide 回归 CJK")

  let write_back = @app.update(
    slide_committed,
    @app.SwitchDocument(@app.MoWrite),
  )
  inspect(write_back.document_kind() == @app.MoWrite, content="true")
  inspect(write_back.is_dirty(), content="true")
  inspect(
    write_back.write_selected_paragraph_text(),
    content="会话隔离 CJK",
  )
}
