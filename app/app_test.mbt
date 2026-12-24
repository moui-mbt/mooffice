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
fn chart_shape(slide : @engine.MoSlide) -> @engine.MoShape? {
  for shape in slide.shapes {
    if shape.kind == @engine.Chart {
      return Some(shape)
    }
  }
  None
}

///|
fn chart_shape_count(slide : @engine.MoSlide) -> Int32 {
  let mut count = 0
  for shape in slide.shapes {
    if shape.kind == @engine.Chart {
      count = count + 1
    }
  }
  count
}

///|
fn save_model_bytes(model : @app.Model) -> (@app.Model, FixedArray[Byte]) raise {
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(model, @app.Save, save)
  if payloads.length() != 1 {
    fail("expected exactly one save payload")
  }
  (saved, payloads[0])
}

///|
test "demo model exposes the expected slide count and title" {
  let model = @app.Model::new()
  inspect(model.document_kind() == @app.MoSlide, content="true")
  inspect(model.slide_count(), content="5")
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
  inspect(slide.shapes.length(), content="6")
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
  inspect(slide.shapes.length(), content="5")
  let redone = @app.update(undone, @app.Redo)
  let slide = match redone.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after redo")
  }
  inspect(slide.shapes.length(), content="6")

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
  inspect(slide.shapes.length(), content="6")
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
test "native PDF export rejects chart decks with a readable Unsupported error" {
  let model = @app.Model::new()
  let pdfs : Array[(String, FixedArray[Byte])] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    pdfs.push((path, bytes))
    Ok(())
  }
  let exported = @app.update_with_save(model, @app.ExportPdf, save)
  inspect(exported.pdf_available_value(), content="true")
  inspect(exported.pdf_path_value(), content="")
  inspect(exported.pdf_pages_value(), content="0")
  inspect(exported.pdf_bytes_value(), content="0")
  let error = match exported.pdf_error_value() {
    Some(value) => value
    None => fail("chart PDF export should report an error")
  }
  inspect(error.contains("不支持图表"), content="true")
  inspect(error.contains("graphicFrame"), content="true")
  inspect(pdfs.length(), content="0")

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
  inspect(source_exported.pdf_path_value(), content="")
  inspect(source_pdfs.length(), content="0")
}

///|
test "native PDF export still writes a real PDF for non-chart decks" {
  let bytes = @engine.demo_non_chart_bytes() catch {
    error => fail("non-chart demo failed: " + error.to_string())
  }
  let model = @app.Model::new(
    initial_path="fixtures/mooffice-demo.pptx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  let pdfs : Array[(String, FixedArray[Byte])] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    pdfs.push((path, bytes))
    Ok(())
  }
  let exported = @app.update_with_save(model, @app.ExportPdf, save)
  inspect(exported.pdf_available_value(), content="true")
  inspect(exported.pdf_path_value(), content="fixtures/moslide-demo.pdf")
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
}

///|
test "slide add duplicate delete and move update selection and undo" {
  let model = @app.Model::new()
  let added = @app.update(model, @app.AddSlide)
  inspect(added.slide_count(), content="6")
  inspect(added.current_slide_title() != "", content="true")
  inspect(added.is_dirty(), content="true")
  inspect(
    added.thumbnail_cache_revision() == added.revision_value(),
    content="true",
  )

  let duplicated = @app.update(added, @app.DuplicateSlide)
  inspect(duplicated.slide_count(), content="7")
  let moved_up = @app.update(duplicated, @app.MoveSlideUp)
  inspect(moved_up.slide_count(), content="7")
  let moved_down = @app.update(moved_up, @app.MoveSlideDown)
  inspect(moved_down.slide_count(), content="7")
  let deleted = @app.update(moved_down, @app.DeleteSlide)
  inspect(deleted.slide_count(), content="6")

  let undone = @app.update(deleted, @app.Undo)
  inspect(undone.slide_count(), content="7")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.slide_count(), content="6")
}

///|
test "last slide cannot be deleted" {
  let mut model = @app.Model::new()
  for _ in 0..<4 {
    model = @app.update(model, @app.DeleteSlide)
  }
  inspect(model.slide_count(), content="1")
  let refused = @app.update(model, @app.DeleteSlide)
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
  inspect(reopened.slide_count(), content="6")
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
test "insert chart undo redo and save reopen preserve chart data and frame" {
  let model = @app.update(@app.Model::new(), @app.SelectSlide(0))
  let inserted = @app.update(model, @app.InsertChart(@engine.Bar))
  inspect(inserted.is_dirty(), content="true")
  let selected = match inserted.selected_shape() {
    Some(shape) => shape
    None => fail("inserted chart was not selected")
  }
  inspect(selected.kind == @engine.Chart, content="true")
  let inserted_chart = match selected.chart {
    Some(chart) => chart
    None => fail("inserted chart has no DTO")
  }
  inspect(inserted_chart.kind == @engine.Bar, content="true")
  inspect(inserted_chart.categories == ["一月", "二月"], content="true")
  inspect(inserted_chart.series.length(), content="2")
  inspect(inserted_chart.series[0].label, content="收入")
  inspect(inserted_chart.series[0].values == [120.0, 180.0], content="true")
  let inserted_frame = selected.frame

  let undone = @app.update(inserted, @app.Undo)
  let undone_slide = match undone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after undo")
  }
  inspect(chart_shape_count(undone_slide), content="0")
  let redone = @app.update(undone, @app.Redo)
  let redone_slide = match redone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after redo")
  }
  inspect(chart_shape_count(redone_slide), content="1")

  let (saved, bytes) = save_model_bytes(redone) catch {
    error => fail("save failed: " + error.to_string())
  }
  inspect(saved.is_dirty(), content="false")
  let reopened = @engine.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_slide = reopened.slide_at(0) catch {
    error => fail("reopened slide missing: " + error.to_string())
  }
  let reopened_shape = match chart_shape(reopened_slide) {
    Some(shape) => shape
    None => fail("chart missing after reopen")
  }
  let reopened_chart = match reopened_shape.chart {
    Some(chart) => chart
    None => fail("chart DTO missing after reopen")
  }
  inspect(reopened_chart.categories == ["一月", "二月"], content="true")
  inspect(reopened_chart.series[0].label, content="收入")
  inspect(reopened_chart.series[1].values == [80.0, 110.0], content="true")
  inspect(reopened_shape.frame.x_emu == inserted_frame.x_emu, content="true")
  inspect(reopened_shape.frame.y_emu == inserted_frame.y_emu, content="true")
  inspect(reopened_shape.frame.cx_emu == inserted_frame.cx_emu, content="true")
  inspect(reopened_shape.frame.cy_emu == inserted_frame.cy_emu, content="true")
}

///|
test "edit chart categories series values keeps one chart and round-trips" {
  let base = @app.update(@app.Model::new(), @app.SelectSlide(2))
  let base_slide = match base.current_slide() {
    Some(slide) => slide
    None => fail("bar slide missing")
  }
  let base_shape = match chart_shape(base_slide) {
    Some(shape) => shape
    None => fail("bar chart missing")
  }
  let original_frame = base_shape.frame
  let selected = click_shape(base, 2, base_shape.id)
  let edited = @app.update(
    selected,
    @app.ChartTitleDraftChanged("M3 编辑图表"),
  )
  let edited = @app.update(edited, @app.ChartCategoryDraftChanged(0, "甲"))
  let edited = @app.update(edited, @app.ChartCategoryDraftChanged(1, "乙"))
  let edited = @app.update(edited, @app.AddChartCategory)
  let edited = @app.update(edited, @app.ChartCategoryDraftChanged(2, "丙"))
  let edited = @app.update(
    edited,
    @app.ChartSeriesLabelDraftChanged(0, "系列A"),
  )
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(0, 0, "7"))
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(0, 1, "9"))
  let edited = @app.update(
    edited,
    @app.ChartSeriesValueDraftChanged(0, 2, "11"),
  )
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(1, 0, "4"))
  let edited = @app.update(
    edited,
    @app.ChartSeriesLabelDraftChanged(1, "系列B"),
  )
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(1, 1, "6"))
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(1, 2, "8"))
  let edited = @app.update(edited, @app.AddChartSeries)
  let edited = @app.update(
    edited,
    @app.ChartSeriesLabelDraftChanged(2, "系列C"),
  )
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(2, 0, "3"))
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(2, 1, "5"))
  let edited = @app.update(edited, @app.ChartSeriesValueDraftChanged(2, 2, "7"))
  let committed = @app.update(edited, @app.CommitChartData)
  let committed_slide = match committed.current_slide() {
    Some(slide) => slide
    None => fail("bar slide missing after chart commit")
  }
  inspect(chart_shape_count(committed_slide), content="1")
  let committed_shape = match chart_shape(committed_slide) {
    Some(shape) => shape
    None => fail("edited chart missing")
  }
  let committed_chart = match committed_shape.chart {
    Some(chart) => chart
    None => fail("edited chart DTO missing")
  }
  inspect(committed_chart.title == Some("M3 编辑图表"), content="true")
  inspect(committed_chart.categories == ["甲", "乙", "丙"], content="true")
  inspect(committed_chart.series.length(), content="3")
  inspect(committed_chart.series[0].label, content="系列A")
  inspect(committed_chart.series[0].values == [7.0, 9.0, 11.0], content="true")
  inspect(committed_chart.series[1].label, content="系列B")
  inspect(committed_chart.series[1].values == [4.0, 6.0, 8.0], content="true")
  inspect(committed_chart.series[2].label, content="系列C")
  inspect(committed_chart.series[2].values == [3.0, 5.0, 7.0], content="true")
  inspect(committed_shape.frame.x_emu == original_frame.x_emu, content="true")
  inspect(committed_shape.frame.y_emu == original_frame.y_emu, content="true")
  inspect(committed_shape.frame.cx_emu == original_frame.cx_emu, content="true")
  inspect(committed_shape.frame.cy_emu == original_frame.cy_emu, content="true")

  let (saved, bytes) = save_model_bytes(committed) catch {
    error => fail("save failed: " + error.to_string())
  }
  inspect(saved.is_dirty(), content="false")
  let reopened = @engine.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_slide = reopened.slide_at(2) catch {
    error => fail("reopened slide missing: " + error.to_string())
  }
  inspect(chart_shape_count(reopened_slide), content="1")
  let reopened_shape = match chart_shape(reopened_slide) {
    Some(shape) => shape
    None => fail("reopened chart missing")
  }
  let reopened_chart = match reopened_shape.chart {
    Some(chart) => chart
    None => fail("reopened chart DTO missing")
  }
  inspect(reopened_chart.categories == ["甲", "乙", "丙"], content="true")
  inspect(reopened_chart.series.length(), content="3")
  inspect(reopened_chart.series[2].label, content="系列C")
  inspect(reopened_chart.series[2].values == [3.0, 5.0, 7.0], content="true")
  inspect(reopened_shape.frame.cx_emu == original_frame.cx_emu, content="true")
}

///|
test "invalid chart number is reported and blocks save without mutation" {
  let base = @app.update(@app.Model::new(), @app.SelectSlide(2))
  let base_slide = match base.current_slide() {
    Some(slide) => slide
    None => fail("bar slide missing")
  }
  let base_shape = match chart_shape(base_slide) {
    Some(shape) => shape
    None => fail("bar chart missing")
  }
  let selected = click_shape(base, 2, base_shape.id)
  let invalid = @app.update(
    selected,
    @app.ChartSeriesValueDraftChanged(0, 0, "not-a-number"),
  )
  let history_before = invalid.undo_length()
  let rejected = @app.update(invalid, @app.CommitChartData)
  inspect(rejected.undo_length() == history_before, content="true")
  let rejected_slide = match rejected.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after invalid chart number")
  }
  let rejected_shape = match chart_shape(rejected_slide) {
    Some(shape) => shape
    None => fail("chart disappeared after invalid number")
  }
  let rejected_chart = match rejected_shape.chart {
    Some(chart) => chart
    None => fail("chart DTO disappeared after invalid number")
  }
  inspect(rejected_chart.series[0].values[0] == 120.0, content="true")
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let _ = @app.update_with_save(rejected, @app.Save, save)
  inspect(payloads.length(), content="0")
  let cancelled = @app.update(rejected, @app.CancelChartData)
  let cancelled_slide = match cancelled.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after cancel chart data")
  }
  let cancelled_shape = match chart_shape(cancelled_slide) {
    Some(shape) => shape
    None => fail("chart missing after cancel")
  }
  let cancelled_chart = match cancelled_shape.chart {
    Some(chart) => chart
    None => fail("chart DTO missing after cancel")
  }
  inspect(cancelled_chart.categories == ["一月", "二月"], content="true")
}

///|
test "transition set undo redo and save reopen preserve typed state" {
  let base = @app.update(@app.Model::new(), @app.SelectSlide(2))
  let fade_slide = match base.current_slide() {
    Some(slide) => slide
    None => fail("bar slide missing")
  }
  let fade = match fade_slide.transition {
    Some(value) => value
    None => fail("demo fade transition missing")
  }
  inspect(fade.kind == @engine.Fade, content="true")
  inspect(fade.speed == @engine.Medium, content="true")
  inspect(fade.advance_after_ms == Some(5000), content="true")
  inspect(fade.advance_on_click, content="false")

  let pushed = @app.update(base, @app.SetTransition(@engine.Push))
  let pushed = @app.update(pushed, @app.SetTransitionDirection(@engine.Left))
  let pushed = @app.update(pushed, @app.SetTransitionSpeed(@engine.Fast))
  let pushed = @app.update(pushed, @app.SetTransitionAdvance(Some(3)))
  let pushed = @app.update(pushed, @app.ToggleTransitionClick)
  let pushed_slide = match pushed.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after transition")
  }
  let typed = match pushed_slide.transition {
    Some(value) => value
    None => fail("push transition missing")
  }
  inspect(typed.kind == @engine.Push, content="true")
  inspect(typed.direction == Some(@engine.Left), content="true")
  inspect(typed.speed == @engine.Fast, content="true")
  inspect(typed.advance_after_ms == Some(3000), content="true")
  inspect(typed.advance_on_click, content="true")

  let undone = @app.update(pushed, @app.Undo)
  let undone_slide = match undone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after transition undo")
  }
  let undone_transition = match undone_slide.transition {
    Some(value) => value
    None => fail("transition missing after undo")
  }
  inspect(undone_transition.advance_on_click, content="false")
  let redone = @app.update(undone, @app.Redo)
  let redone_slide = match redone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after transition redo")
  }
  let redone_transition = match redone_slide.transition {
    Some(value) => value
    None => fail("transition missing after redo")
  }
  inspect(redone_transition.advance_on_click, content="true")

  let (saved, bytes) = save_model_bytes(redone) catch {
    error => fail("save failed: " + error.to_string())
  }
  inspect(saved.is_dirty(), content="false")
  let reopened = @engine.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_slide = reopened.slide_at(2) catch {
    error => fail("reopened slide missing: " + error.to_string())
  }
  let roundtrip = match reopened_slide.transition {
    Some(value) => value
    None => fail("transition missing after reopen")
  }
  inspect(roundtrip.kind == @engine.Push, content="true")
  inspect(roundtrip.direction == Some(@engine.Left), content="true")
  inspect(roundtrip.speed == @engine.Fast, content="true")
  inspect(roundtrip.advance_after_ms == Some(3000), content="true")

  let none = @app.update(redone, @app.SetTransition(@engine.NoTransition))
  let none_slide = match none.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after clearing transition")
  }
  inspect(none_slide.transition is None, content="true")
}

///|
test "notes edit switch commit undo redo and save reopen preserve paragraphs" {
  let base = @app.update(@app.Model::new(), @app.SelectSlide(1))
  let base_slide = match base.current_slide() {
    Some(slide) => slide
    None => fail("notes slide missing")
  }
  inspect(
    base_slide.notes.paragraphs ==
    [
      "第二页备注：Fade、FlyIn、Wipe 同组入场。", "After Previous 自动进入最后一步。",
    ],
    content="true",
  )
  let typed = @app.update(
    base,
    @app.NotesDraftChanged("第一段\n第二段\n第三段"),
  )
  let committed = @app.update(typed, @app.CommitNotes)
  let committed_slide = match committed.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after notes commit")
  }
  inspect(
    committed_slide.notes.paragraphs == ["第一段", "第二段", "第三段"],
    content="true",
  )

  let undone = @app.update(committed, @app.Undo)
  let undone_slide = match undone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after notes undo")
  }
  inspect(undone_slide.notes.paragraphs.length(), content="2")
  let redone = @app.update(undone, @app.Redo)
  let redone_slide = match redone.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after notes redo")
  }
  inspect(redone_slide.notes.paragraphs.length(), content="3")

  let switching = @app.update(
    @app.update(base, @app.NotesDraftChanged("切换前提交")),
    @app.SelectSlide(3),
  )
  let switched_back = @app.update(switching, @app.SelectSlide(1))
  let switched_slide = match switched_back.current_slide() {
    Some(slide) => slide
    None => fail("slide missing after switching back")
  }
  inspect(
    switched_slide.notes.paragraphs == ["切换前提交"],
    content="true",
  )

  let (saved, bytes) = save_model_bytes(redone) catch {
    error => fail("save failed: " + error.to_string())
  }
  inspect(saved.is_dirty(), content="false")
  let reopened = @engine.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_slide = reopened.slide_at(1) catch {
    error => fail("reopened slide missing: " + error.to_string())
  }
  inspect(
    reopened_slide.notes.paragraphs == ["第一段", "第二段", "第三段"],
    content="true",
  )
  let line_slide = reopened.slide_at(3) catch {
    error => fail("line slide missing: " + error.to_string())
  }
  inspect(line_slide.notes.paragraphs.length(), content="0")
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
  inspect(slide.slide_count(), content="5")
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
  inspect(model.write_page_count(), content="3")
  inspect(model.write_paragraph_count(), content="23")
  inspect(model.write_page_index(), content="0")
  inspect(model.write_selected_paragraph() == Some(0), content="true")
  inspect(
    model.write_selected_paragraph_address() == Some("p[1]"),
    content="true",
  )
  inspect(
    model.write_selected_run_address() == Some("p[1]/r[1]"),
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
  inspect(body.write_selected_paragraph_runs().length(), content="3")
  inspect(body.write_selected_run_text(), content="粗体纪要")
  let runs = body.write_selected_paragraph_runs()
  inspect(runs[0].format.bold, content="true")
  inspect(runs[1].format.italic, content="true")
  inspect(runs[2].format.underline, content="true")
  inspect(runs[0].format.font_size_pt == Some(16.0), content="true")
  inspect(runs[1].format.font_size_pt == Some(14.0), content="true")
  inspect(runs[2].format.font_size_pt == Some(12.0), content="true")
  inspect(
    runs[1].format.color == Some(@docx_engine.MoDocColor::new(0, 128, 128)),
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
    committed.write_selected_run_text(),
    content="华南办公室季度纪要：CJK 已编辑 · MoWrite M0",
  )
  let edited_runs = committed.write_selected_paragraph_runs()
  inspect(edited_runs.length(), content="3")
  inspect(edited_runs[1].text, content=" · 斜体说明")
  inspect(edited_runs[2].text, content=" · 下划线强调")
  inspect(edited_runs[1].format.italic, content="true")
  inspect(edited_runs[2].format.underline, content="true")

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
  inspect(paragraph.runs.length(), content="3")
  inspect(
    paragraph.runs[0].text,
    content="华南办公室季度纪要：CJK 已编辑 · MoWrite M0",
  )
  inspect(paragraph.runs[1].text, content=" · 斜体说明")
  inspect(paragraph.runs[2].text, content=" · 下划线强调")
  inspect(paragraph.runs[0].format.bold, content="true")
  inspect(paragraph.runs[1].format.italic, content="true")
  inspect(paragraph.runs[2].format.underline, content="true")
  inspect(reopened.page_count(), content="3")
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
    back.write_selected_run_text(),
    content="切换段落前提交的 CJK 文本",
  )
  let runs = back.write_selected_paragraph_runs()
  inspect(runs.length(), content="3")
  inspect(runs[1].text, content=" · 斜体说明")
  inspect(runs[2].text, content=" · 下划线强调")
  inspect(back.history_length(), content="1")
}

///|
test "DOCX edit undo and redo restore the spliced paragraph text" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteParagraph(1))
  let original = body.write_selected_run_text()
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(editing, @app.WriteDraftChanged("CJK undo redo"))
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  inspect(committed.write_selected_run_text(), content="CJK undo redo")
  let undone = @app.update(committed, @app.Undo)
  inspect(undone.write_selected_run_text(), content=original)
  inspect(undone.write_selected_paragraph_runs().length(), content="3")
  inspect(undone.redo_length(), content="1")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.write_selected_run_text(), content="CJK undo redo")
  inspect(redone.write_selected_paragraph_runs().length(), content="3")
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
  inspect(failed.write_selected_run_text(), content="保存失败 CJK")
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
  inspect(current.write_selected_run_text(), content="CJK 历史 54")
  let undone = @app.update(current, @app.Undo)
  inspect(undone.redo_length(), content="1")
  inspect(undone.write_selected_run_text(), content="CJK 历史 53")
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
  inspect(slide.slide_count(), content="5")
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
  inspect(write_back.write_selected_run_text(), content="会话隔离 CJK")
  inspect(write_back.write_selected_paragraph_runs().length(), content="3")
}

///|
test "MoWrite page navigation commits the pending run edit and follows keys" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  inspect(model.write_page_count(), content="3")
  let body = @app.update(model, @app.SelectWriteRun(1, 1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  inspect(editing.write_is_editing(), content="true")
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged("第一页中段 CJK"),
  )
  let paged = @app.update(typed, @app.SelectWritePage(1))
  inspect(paged.write_page_index(), content="1")
  inspect(paged.write_is_editing(), content="false")
  inspect(paged.is_dirty(), content="true")
  inspect(paged.history_length(), content="1")
  inspect(paged.write_selected_paragraph() == Some(1), content="true")
  inspect(paged.write_selected_run_text(), content="第一页中段 CJK")

  let back = @app.update(paged, @app.SelectWritePage(0))
  inspect(back.write_page_index(), content="0")
  inspect(back.write_selected_run_text(), content="第一页中段 CJK")
  let down = @app.update(back, @app.WriteKey(test_key("PageDown", false)))
  inspect(down.write_page_index(), content="1")
  let up = @app.update(down, @app.WriteKey(test_key("PageUp", false)))
  inspect(up.write_page_index(), content="0")
  let clamped = @app.update(up, @app.SelectWritePage(back.write_page_count()))
  inspect(clamped.write_page_index(), content="0")
  inspect(clamped.write_error() is Some(_), content="true")
}

///|
test "MoWrite toolbar formats only the selected run with one undo step each" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteRun(1, 1))
  let no_italic = @app.update(body, @app.WriteToggleItalic)
  inspect(no_italic.history_length(), content="1")
  inspect(no_italic.is_dirty(), content="true")
  let no_italic_format = match no_italic.write_selected_run_format() {
    Some(format) => format
    None => fail("selected run format missing")
  }
  inspect(no_italic_format.italic, content="false")
  inspect(no_italic_format.bold, content="false")
  inspect(no_italic_format.underline, content="false")
  let runs_after_italic = no_italic.write_selected_paragraph_runs()
  inspect(runs_after_italic.length(), content="3")
  inspect(runs_after_italic[0].format.bold, content="true")
  inspect(runs_after_italic[2].format.underline, content="true")
  inspect(runs_after_italic[0].text, content="粗体纪要")
  inspect(runs_after_italic[2].text, content=" · 下划线强调")

  let sized = @app.update(no_italic, @app.WriteSetFontSize(18.0))
  inspect(sized.history_length(), content="2")
  let sized_format = match sized.write_selected_run_format() {
    Some(format) => format
    None => fail("sized run format missing")
  }
  inspect(sized_format.font_size_pt == Some(18.0), content="true")

  let colored = @app.update(
    sized,
    @app.WriteSetColor(@docx_engine.MoDocColor::new(197, 90, 17)),
  )
  inspect(colored.history_length(), content="3")
  let colored_format = match colored.write_selected_run_format() {
    Some(format) => format
    None => fail("colored run format missing")
  }
  inspect(
    colored_format.color == Some(@docx_engine.MoDocColor::new(197, 90, 17)),
    content="true",
  )

  let bolded = @app.update(colored, @app.WriteToggleBold)
  let bolded_format = match bolded.write_selected_run_format() {
    Some(format) => format
    None => fail("bold run format missing")
  }
  inspect(bolded_format.bold, content="true")
  let underlined = @app.update(bolded, @app.WriteToggleUnderline)
  inspect(underlined.history_length(), content="5")
  let underlined_format = match underlined.write_selected_run_format() {
    Some(format) => format
    None => fail("underlined run format missing")
  }
  inspect(underlined_format.underline, content="true")
  let undone = @app.update(underlined, @app.Undo)
  inspect(undone.history_length(), content="4")
  inspect(undone.redo_length(), content="1")
  let undone_format = match undone.write_selected_run_format() {
    Some(format) => format
    None => fail("undone run format missing")
  }
  inspect(undone_format.underline, content="false")
  inspect(undone_format.bold, content="true")
  let redone = @app.update(undone, @app.Redo)
  let redone_format = match redone.write_selected_run_format() {
    Some(format) => format
    None => fail("redone run format missing")
  }
  inspect(redone_format.underline, content="true")
  inspect(redone.history_length(), content="5")

  inspect(body.write_text_inspector_open(), content="true")
  let closed = @app.update(body, @app.ToggleWriteTextInspector)
  inspect(closed.write_text_inspector_open(), content="false")
  let opened = @app.update(closed, @app.ToggleWriteTextInspector)
  inspect(opened.write_text_inspector_open(), content="true")
}

///|
test "MoWrite paragraph insertion deletion and alignment are single undo steps" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteRun(1, 1))
  let inserted = @app.update(body, @app.InsertWriteParagraph)
  inspect(inserted.write_paragraph_count(), content="24")
  inspect(inserted.history_length(), content="1")
  inspect(inserted.write_selected_paragraph() == Some(2), content="true")
  inspect(
    inserted.write_selected_paragraph_text(),
    content="新段落（CJK 可编辑）",
  )
  inspect(inserted.write_selected_paragraph_runs().length(), content="1")
  let inserted_run = match inserted.write_selected_run() {
    Some(run) => run
    None => fail("inserted run missing")
  }
  inspect(inserted_run.format.bold, content="true")
  inspect(inserted_run.format.italic, content="false")
  inspect(inserted_run.format.underline, content="false")

  let deleted = @app.update(inserted, @app.DeleteWriteParagraph)
  inspect(deleted.write_paragraph_count(), content="23")
  inspect(deleted.history_length(), content="2")
  inspect(deleted.write_selected_paragraph() == Some(2), content="true")
  inspect(
    deleted
    .write_selected_paragraph_text()
    .has_prefix("本段用于验证多 run 保留"),
    content="true",
  )

  let undo_delete = @app.update(deleted, @app.Undo)
  inspect(undo_delete.write_paragraph_count(), content="24")
  inspect(undo_delete.write_selected_paragraph() == Some(2), content="true")
  inspect(
    undo_delete.write_selected_paragraph_text(),
    content="新段落（CJK 可编辑）",
  )
  inspect(undo_delete.history_length(), content="1")
  inspect(undo_delete.redo_length(), content="1")
  let undo_insert = @app.update(undo_delete, @app.Undo)
  inspect(undo_insert.write_paragraph_count(), content="23")
  inspect(undo_insert.history_length(), content="0")
  inspect(undo_insert.redo_length(), content="2")
  let redo_insert = @app.update(undo_insert, @app.Redo)
  inspect(redo_insert.write_paragraph_count(), content="24")
  let redo_delete = @app.update(redo_insert, @app.Redo)
  inspect(redo_delete.write_paragraph_count(), content="23")

  let fresh = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let mixed = @app.update(fresh, @app.SelectWriteParagraph(1))
  let centered = @app.update(
    mixed,
    @app.WriteSetAlignment(@docx_engine.MoDocAlign::Center),
  )
  inspect(centered.history_length(), content="1")
  inspect(
    centered.write_selected_alignment() == Some(@docx_engine.MoDocAlign::Center),
    content="true",
  )
  let right = @app.update(
    centered,
    @app.WriteSetAlignment(@docx_engine.MoDocAlign::Right),
  )
  inspect(right.history_length(), content="2")
  let undo_align = @app.update(right, @app.Undo)
  inspect(
    undo_align.write_selected_alignment() ==
    Some(@docx_engine.MoDocAlign::Center),
    content="true",
  )
  let redo_align = @app.update(undo_align, @app.Redo)
  inspect(
    redo_align.write_selected_alignment() ==
    Some(@docx_engine.MoDocAlign::Right),
    content="true",
  )

  let first = @app.update(fresh, @app.SelectWriteParagraph(0))
  let deleted_first = @app.update(first, @app.DeleteWriteParagraph)
  inspect(deleted_first.write_paragraph_count(), content="22")
  inspect(deleted_first.write_selected_paragraph() == Some(0), content="true")
  inspect(
    deleted_first.write_selected_paragraph_text(),
    content="粗体纪要 · 斜体说明 · 下划线强调",
  )
  let mut last_index = 0
  for paragraph in deleted_first.write_paragraphs() {
    if paragraph.editable && !paragraph.address.has_prefix("tbl[") {
      last_index = paragraph.index
    }
  }
  let last = @app.update(deleted_first, @app.SelectWriteParagraph(last_index))
  let deleted_last = @app.update(last, @app.DeleteWriteParagraph)
  inspect(deleted_last.write_paragraph_count(), content="21")
  inspect(
    deleted_last.write_selected_paragraph() == Some(last_index),
    content="true",
  )
}

///|
test "MoWrite multi-run edit formats and save reopen keep pages and runs" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(model, @app.SelectWriteRun(1, 1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged("中间 run 已编辑 · CJK"),
  )
  let edited = @app.update(typed, @app.CommitWriteParagraph)
  let bolded = @app.update(edited, @app.WriteToggleBold)
  let underlined = @app.update(bolded, @app.WriteToggleUnderline)
  let sized = @app.update(underlined, @app.WriteSetFontSize(20.0))
  let colored = @app.update(
    sized,
    @app.WriteSetColor(@docx_engine.MoDocColor::new(197, 90, 17)),
  )
  let centered = @app.update(
    colored,
    @app.WriteSetAlignment(@docx_engine.MoDocAlign::Center),
  )
  inspect(centered.history_length(), content="6")
  inspect(centered.is_dirty(), content="true")

  let paths : Array[String] = []
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    paths.push(path)
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(centered, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  inspect(paths.length(), content="1")
  inspect(paths[0], content="mowrite-demo-edited.docx")

  let reopened = match payloads.get(0) {
    Some(bytes) =>
      @app.Model::new(
        initial_path="fixtures/mooffice-demo.docx",
        initial_bytes=Some(Bytes::from_array(bytes)),
      )
    None => fail("saved payload missing")
  }
  inspect(reopened.document_kind() == @app.MoWrite, content="true")
  inspect(reopened.write_page_count(), content="3")
  inspect(reopened.write_paragraph_count(), content="23")
  inspect(reopened.is_dirty(), content="false")
  let title = match reopened.write_paragraph_text(0) {
    Some(text) => text
    None => fail("reopened title missing")
  }
  inspect(title.has_prefix("MoOffice MoWrite M1"), content="true")
  let reopened_mixed = @app.update(reopened, @app.SelectWriteParagraph(1))
  inspect(
    reopened_mixed.write_selected_alignment() ==
    Some(@docx_engine.MoDocAlign::Center),
    content="true",
  )
  let reopened_runs = reopened_mixed.write_selected_paragraph_runs()
  inspect(reopened_runs.length(), content="3")
  inspect(reopened_runs[0].text, content="粗体纪要")
  inspect(reopened_runs[0].format.bold, content="true")
  inspect(reopened_runs[1].text, content="中间 run 已编辑 · CJK")
  inspect(reopened_runs[1].format.bold, content="true")
  inspect(reopened_runs[1].format.italic, content="true")
  inspect(reopened_runs[1].format.underline, content="true")
  inspect(reopened_runs[1].format.font_size_pt == Some(20.0), content="true")
  inspect(
    reopened_runs[1].format.color ==
    Some(@docx_engine.MoDocColor::new(197, 90, 17)),
    content="true",
  )
  inspect(reopened_runs[2].text, content=" · 下划线强调")
  inspect(reopened_runs[2].format.underline, content="true")
}

///|
#cfg(target="native")
test "MoWrite canvas hit testing selects the mixed paragraph and run" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let doc = @docx_engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let page = match doc.page_at(0) {
    Some(page) => page
    None => fail("first page missing")
  }
  let viewport = @write_renderer.WritePageViewport::new(1000.0, 700.0)
  let rect = @write_renderer.page_rect(page.width_pt, page.height_pt, viewport)
  let scale = @write_renderer.page_scale(
    page.width_pt,
    page.height_pt,
    viewport,
  )
  let mut target : (@docx_engine.MoDocTextItem, @core.Rect)? = None
  for item in page.items {
    match item {
      @docx_engine.MoDocPageItem::Text(text) =>
        if text.paragraph_index == Some(1) &&
          text.run_index == Some(0) &&
          text.text.has_prefix("粗体纪要") {
          target = Some(
            (
              text,
              @write_renderer.text_rect(
                text,
                scale,
                rect.origin.x,
                rect.origin.y,
              ),
            ),
          )
        }
      _ => ()
    }
  }
  let (text, text_rect) = match target {
    Some(value) => value
    None => fail("mixed run text item missing")
  }
  let _ = text
  let hit = @app.update(
    model,
    @app.WritePointer({
      x: text_rect.origin.x + 2.0,
      y: text_rect.origin.y + 2.0,
      width: 1000.0,
      height: 700.0,
      phase: @core.Down,
      wheel_x: 0.0,
      wheel_y: 0.0,
      control: false,
      shift: false,
    }),
  )
  inspect(hit.write_selected_paragraph() == Some(1), content="true")
  inspect(hit.write_selected_run_index() == Some(0), content="true")
  inspect(hit.write_selected_run_text(), content="粗体纪要")
  let switched = @app.update(hit, @app.SelectWritePage(2))
  inspect(switched.write_page_index(), content="2")
  let hit_page_two = @app.update(
    switched,
    @app.WritePointer({
      x: 400.0,
      y: 300.0,
      width: 1000.0,
      height: 700.0,
      phase: @core.Down,
      wheel_x: 0.0,
      wheel_y: 0.0,
      control: false,
      shift: false,
    }),
  )
  inspect(hit_page_two.write_page_index(), content="2")
}

///|
test "MoWrite table cell selection and text edit are one undo step" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  inspect(
    selected.write_selected_cell_address() == Some("tbl[1]/tr[2]/tc[2]"),
    content="true",
  )
  inspect(selected.write_selected_cell_editable(), content="true")
  inspect(selected.write_page_index(), content="2")
  inspect(selected.write_selected_paragraph_text(), content="单元格2-2")
  let editing = @app.update(selected, @app.StartWriteParagraphEdit)
  inspect(editing.write_is_editing(), content="true")
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged("单元格2-2 已编辑 · CJK"),
  )
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  inspect(committed.write_is_editing(), content="false")
  inspect(committed.is_dirty(), content="true")
  inspect(committed.history_length(), content="1")
  inspect(
    committed.write_selected_paragraph_text(),
    content="单元格2-2 已编辑 · CJK",
  )
  inspect(
    committed.write_selected_cell_address() == Some("tbl[1]/tr[2]/tc[2]"),
    content="true",
  )
  let undone = @app.update(committed, @app.Undo)
  inspect(undone.write_selected_paragraph_text(), content="单元格2-2")
  inspect(undone.history_length(), content="0")
  inspect(undone.redo_length(), content="1")
  let redone = @app.update(undone, @app.Redo)
  inspect(
    redone.write_selected_paragraph_text(),
    content="单元格2-2 已编辑 · CJK",
  )
}

///|
test "MoWrite table cell formatting is one undo step" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let selected = @app.update(model, @app.SelectWriteCell(0, 2, 0))
  inspect(selected.write_selected_run_text(), content="单元格3-1")
  let bolded = @app.update(selected, @app.WriteToggleBold)
  inspect(bolded.history_length(), content="1")
  let run = match bolded.write_selected_run() {
    Some(run) => run
    None => fail("cell run missing after format")
  }
  inspect(run.format.bold, content="true")
  let undone = @app.update(bolded, @app.Undo)
  let restored = match undone.write_selected_run() {
    Some(run) => run
    None => fail("cell run missing after undo")
  }
  inspect(restored.format.bold, content="false")
}

///|
test "MoWrite cell edit save and reopen keeps 3x3 table structure" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  let editing = @app.update(selected, @app.StartWriteParagraphEdit)
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged("保存后的单元格2-2"),
  )
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  let paths : Array[String] = []
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    paths.push(path)
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(committed, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  let bytes = match payloads.get(0) {
    Some(bytes) => bytes
    None => fail("saved payload missing")
  }
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-demo.docx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  inspect(reopened.write_page_count(), content="3")
  inspect(reopened.write_tables().length(), content="1")
  let table = match reopened.write_tables().get(0) {
    Some(table) => table
    None => fail("reopened table missing")
  }
  inspect(table.rows, content="3")
  inspect(table.columns, content="3")
  inspect(table.cells.length(), content="9")
  let reopened_cell = @app.update(reopened, @app.SelectWriteCell(0, 1, 1))
  inspect(
    reopened_cell.write_selected_cell_address() == Some("tbl[1]/tr[2]/tc[2]"),
    content="true",
  )
  inspect(
    reopened_cell.write_selected_paragraph_text(),
    content="保存后的单元格2-2",
  )
}

///|
#cfg(target="native")
test "MoWrite pointer hit testing selects a real page-three cell" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let on_page_three = @app.update(model, @app.SelectWritePage(2))
  let doc = @docx_engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let page = match doc.page_at(2) {
    Some(page) => page
    None => fail("page three missing")
  }
  let viewport = @write_renderer.WritePageViewport::new(1000.0, 700.0)
  let rect = @write_renderer.page_rect(page.width_pt, page.height_pt, viewport)
  let scale = @write_renderer.page_scale(
    page.width_pt,
    page.height_pt,
    viewport,
  )
  let mut target : @docx_engine.MoDocTableCell? = None
  for item in page.items {
    match item {
      @docx_engine.MoDocPageItem::Table(table) =>
        if target is None && table.cells.length() > 0 {
          target = Some(table.cells[0])
        }
      _ => ()
    }
  }
  let cell = match target {
    Some(cell) => cell
    None => fail("page-three table cell missing")
  }
  let x = rect.origin.x + (cell.rect.x_pt + cell.rect.w_pt / 2.0) * scale
  let y = rect.origin.y + (cell.rect.y_pt + cell.rect.h_pt / 2.0) * scale
  let hit = @app.update(
    on_page_three,
    @app.WritePointer({
      x,
      y,
      width: 1000.0,
      height: 700.0,
      phase: @core.Down,
      wheel_x: 0.0,
      wheel_y: 0.0,
      control: false,
      shift: false,
    }),
  )
  inspect(
    hit.write_selected_cell_address() == Some("tbl[1]/tr[1]/tc[1]"),
    content="true",
  )
  inspect(hit.write_selected_paragraph_text(), content="表头一")
}

///|
#cfg(target="native")
test "MoWrite export PDF keeps dirty state and writes real PDF bytes" {
  let model = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let selected = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  let editing = @app.update(selected, @app.StartWriteParagraphEdit)
  let typed = @app.update(editing, @app.WriteDraftChanged("PDF 前编辑"))
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  inspect(committed.is_dirty(), content="true")
  let paths : Array[String] = []
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    paths.push(path)
    payloads.push(bytes)
    Ok(())
  }
  let exported = @app.update_with_save(committed, @app.ExportPdf, save)
  inspect(exported.write_pdf_error() is None, content="true")
  inspect(exported.write_pdf_pages(), content="3")
  inspect(exported.write_pdf_bytes() > 10000, content="true")
  inspect(exported.write_pdf_path(), content="mowrite-demo.pdf")
  inspect(exported.is_dirty(), content="true")
  inspect(paths.length(), content="1")
  let bytes = match payloads.get(0) {
    Some(bytes) => bytes
    None => fail("PDF payload missing")
  }
  inspect(bytes.length() > 10000, content="true")
  inspect(bytes[0] == b'%', content="true")
  inspect(bytes[1] == b'P', content="true")
  inspect(bytes[2] == b'D', content="true")
  inspect(bytes[3] == b'F', content="true")
  inspect(bytes[4] == b'-', content="true")
}

///|
#cfg(target="native")
fn sheet_fixture_model_with_clipboard(
  clipboard : @app.ClipboardBridge?,
) -> @app.Model {
  let bytes = @xlsx_engine.sheet_fixture_bytes() catch {
    error => abort("sheet fixture bytes failed: " + error.to_string())
  }
  @app.Model::new(
    initial_path="fixtures/mooffice-sheet.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
    clipboard~,
  )
}

///|
#cfg(target="native")
fn sheet_fixture_model() -> @app.Model {
  sheet_fixture_model_with_clipboard(None)
}

///|
#cfg(target="native")
fn test_sheet_pointer_full(
  x : Double,
  y : Double,
  phase : @core.PointerPhase,
  shift : Bool,
) -> @app.SheetPointerInput {
  {
    x,
    y,
    width: 1000.0,
    height: 900.0,
    phase,
    wheel_x: 0.0,
    wheel_y: 0.0,
    control: false,
    shift,
  }
}

///|
#cfg(target="native")
fn sheet_click_point(
  model : @app.Model,
  x : Double,
  y : Double,
  shift : Bool,
) -> @app.Model {
  let down = @app.update(
    model,
    @app.SheetPointer(test_sheet_pointer_full(x, y, @core.Down, shift)),
  )
  @app.update(
    down,
    @app.SheetPointer(test_sheet_pointer_full(x, y, @core.Up, shift)),
  )
}

///|
#cfg(target="native")
fn sheet_drag_point(
  model : @app.Model,
  x1 : Double,
  y1 : Double,
  x2 : Double,
  y2 : Double,
) -> @app.Model {
  let down = @app.update(
    model,
    @app.SheetPointer(test_sheet_pointer_full(x1, y1, @core.Down, false)),
  )
  let moved = @app.update(
    down,
    @app.SheetPointer(test_sheet_pointer_full(x2, y2, @core.Move, false)),
  )
  @app.update(
    moved,
    @app.SheetPointer(test_sheet_pointer_full(x2, y2, @core.Up, false)),
  )
}

///|
#cfg(target="native")
fn sheet_test_key_full(
  key : String,
  shift : Bool,
  control : Bool,
  meta : Bool,
) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift,
    control,
    alt: false,
    meta,
  }
}

///|
#cfg(target="native")
fn sheet_cell_display(model : @app.Model, row : Int32, col : Int32) -> String {
  match model.sheet_cell(0, row, col) {
    Some(cell) => cell.display
    None => "<empty>"
  }
}

///|
#cfg(target="native")
fn sheet_m2_select(
  model : @app.Model,
  sheet : Int32,
  row : Int32,
  col : Int32,
) -> @app.Model {
  let switched = @app.update(model, @app.SelectSheet(sheet))
  @app.update(switched, @app.SelectCell(row, col))
}

///|
#cfg(target="native")
fn sheet_m2_set_selected_text(model : @app.Model, text : String) -> @app.Model {
  let editing = @app.update(model, @app.StartCellEdit)
  let typed = @app.update(editing, @app.CellDraftChanged(text))
  @app.update(typed, @app.CommitCell)
}

///|
#cfg(target="native")
fn sheet_m2_cell(
  model : @app.Model,
  sheet : Int32,
  row : Int32,
  col : Int32,
) -> @xlsx_engine.MoCell {
  match model.sheet_cell(sheet, row, col) {
    Some(cell) => cell
    None =>
      abort(
        "sheet cell missing at " +
        sheet.to_string() +
        "," +
        row.to_string() +
        "," +
        col.to_string(),
      )
  }
}

///|
#cfg(target="native")
fn sheet_m2_rename_attempt(model : @app.Model, name : String) -> @app.Model {
  let started = @app.update(model, @app.StartSheetRename)
  let drafted = @app.update(started, @app.SheetRenameDraftChanged(name))
  @app.update(drafted, @app.CommitSheetRename)
}

///|
#cfg(target="native")
test "sheet range drag normalizes, formats address, and keeps the active cell" {
  let model = sheet_fixture_model()
  let selected = sheet_drag_point(model, 242.0, 82.0, 450.0, 195.0)
  inspect(selected.selected_cell().ref_name(), content="D6")
  inspect(selected.sheet_selection_address(), content="B2:D6")
  inspect(selected.sheet_selection_size(), content="5×3")

  let reverse = sheet_drag_point(model, 450.0, 195.0, 242.0, 82.0)
  inspect(reverse.selected_cell().ref_name(), content="B2")
  inspect(reverse.sheet_selection_address(), content="B2:D6")
  inspect(reverse.sheet_selection_size(), content="5×3")

  let collapsed = sheet_click_point(reverse, 126.0, 46.0, false)
  inspect(collapsed.sheet_selection_address(), content="A1")
  inspect(collapsed.sheet_selection_size(), content="1×1")
}

///|
#cfg(target="native")
test "sheet shift click extends from anchor and shift arrows extend by one" {
  let model = sheet_fixture_model()
  let anchor = @app.update(model, @app.SelectCell(2, 2))
  let extended = sheet_click_point(anchor, 450.0, 195.0, true)
  inspect(extended.selected_cell().ref_name(), content="D6")
  inspect(extended.sheet_selection_address(), content="B2:D6")

  let down = @app.update(
    extended,
    @app.SheetKey(sheet_test_key_full("ArrowDown", true, false, false)),
  )
  inspect(down.selected_cell().ref_name(), content="D7")
  inspect(down.sheet_selection_address(), content="B2:D7")
  inspect(down.sheet_selection_size(), content="6×3")
  let right = @app.update(
    down,
    @app.SheetKey(sheet_test_key_full("ArrowRight", true, false, false)),
  )
  inspect(right.selected_cell().ref_name(), content="E7")
  inspect(right.sheet_selection_address(), content="B2:E7")

  let editing = @app.update(right, @app.StartCellEdit)
  inspect(editing.sheet_selection_address(), content="E7")
  inspect(editing.sheet_selection_size(), content="1×1")
}

///|
#cfg(target="native")
test "sheet copy and paste preserve a 2x3 typed matrix in-app" {
  let model = sheet_fixture_model()
  let copied_source = sheet_drag_point(model, 242.0, 215.0, 450.0, 240.0)
  let copied = @app.update(copied_source, @app.SheetCopy)
  inspect(
    copied.sheet_clipboard_text() ==
    Some("42\t\t=SUM(B2:B4)\n复制文本\tTRUE\t"),
    content="true",
  )
  inspect(copied.sheet_clipboard_cut(), content="false")
  inspect(copied.sheet_has_system_clipboard(), content="false")

  let target = sheet_click_point(copied, 126.0, 380.0, false)
  let pasted = @app.update(target, @app.SheetPaste)
  inspect(sheet_cell_display(pasted, 13, 1), content="42")
  inspect(pasted.sheet_cell(0, 13, 2) is None, content="true")
  let formula = match pasted.sheet_cell(0, 13, 3) {
    Some(cell) => cell
    None => fail("pasted formula C13 missing")
  }
  inspect(formula.raw, content="=SUM(B2:B4)")
  inspect(formula.display, content="257.5")
  inspect(sheet_cell_display(pasted, 14, 1), content="复制文本")
  inspect(sheet_cell_display(pasted, 14, 2), content="TRUE")
  inspect(pasted.sheet_cell(0, 14, 3) is None, content="true")
  inspect(pasted.sheet_selection_address(), content="A13:C14")
  inspect(pasted.sheet_selection_size(), content="2×3")
}

///|
#cfg(target="native")
test "sheet cut clears the source as one undoable command and paste keeps formula text" {
  let model = sheet_fixture_model()
  let source = sheet_drag_point(model, 242.0, 215.0, 450.0, 240.0)
  let cut = @app.update(source, @app.SheetCut)
  inspect(cut.sheet_clipboard_cut(), content="true")
  inspect(cut.sheet_cell(0, 7, 2) is None, content="true")
  inspect(cut.sheet_cell(0, 8, 2) is None, content="true")
  inspect(cut.undo_length(), content="1")

  let undone = @app.update(cut, @app.Undo)
  inspect(sheet_cell_display(undone, 7, 2), content="42")
  inspect(sheet_cell_display(undone, 8, 2), content="复制文本")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.sheet_cell(0, 7, 2) is None, content="true")

  let target = sheet_click_point(redone, 126.0, 455.0, false)
  let pasted = @app.update(target, @app.SheetPaste)
  let formula = match pasted.sheet_cell(0, 16, 3) {
    Some(cell) => cell
    None => fail("cut-pasted formula missing")
  }
  inspect(formula.raw, content="=SUM(B2:B4)")
  inspect(formula.formula == Some("SUM(B2:B4)"), content="true")
}

///|
#cfg(target="native")
test "sheet paste from a matching target range fills it and preserves target styles" {
  let model = sheet_fixture_model()
  let copied = @app.update(
    sheet_drag_point(model, 242.0, 215.0, 450.0, 240.0),
    @app.SheetCopy,
  )
  let styled_target = @app.update(
    sheet_drag_point(copied, 126.0, 380.0, 360.0, 410.0),
    @app.SheetFormat(@xlsx_engine.FillColor("DDEBF7")),
  )
  let matched = @app.update(styled_target, @app.SheetPaste)
  inspect(matched.sheet_selection_address(), content="A13:C14")
  inspect(sheet_cell_display(matched, 13, 1), content="42")
  inspect(sheet_cell_display(matched, 14, 2), content="TRUE")
  let style = match matched.sheet_cell_style(13, 1) {
    Some(style) => style
    None => fail("target style missing after paste")
  }
  inspect(style.fill_hex == Some("DDEBF7"), content="true")
}

///|
#cfg(target="native")
test "sheet paste clips at worksheet bounds and reports the trim" {
  let model = sheet_fixture_model()
  let copied = @app.update(
    sheet_drag_point(model, 242.0, 215.0, 450.0, 240.0),
    @app.SheetCopy,
  )
  let edge = @app.update(copied, @app.SelectCell(1048576, 16384))
  let pasted = @app.update(edge, @app.SheetPaste)
  let cell = match pasted.sheet_cell(0, 1048576, 16384) {
    Some(cell) => cell
    None => fail("clipped paste cell missing")
  }
  inspect(cell.display, content="42")
  inspect(pasted.sheet_selection_address(), content="XFD1048576")
  inspect(pasted.sheet_state_status_contains("裁剪"), content="true")
}

///|
#cfg(target="native")
test "sheet system clipboard bridge writes TSV and can seed an in-app paste" {
  let stored = Ref("")
  let bridge : @app.ClipboardBridge = {
    available: () => true,
    read_text: () => Ok(stored.val),
    write_text: text => {
      stored.val = text
      Ok(())
    },
  }
  let model = sheet_fixture_model_with_clipboard(Some(bridge))
  let copied = @app.update(
    sheet_drag_point(model, 242.0, 215.0, 450.0, 240.0),
    @app.SheetCopy,
  )
  inspect(stored.val, content="42\t\t=SUM(B2:B4)\n复制文本\tTRUE\t")
  inspect(copied.sheet_has_system_clipboard(), content="true")

  let fresh = sheet_fixture_model_with_clipboard(Some(bridge))
  let target = sheet_click_point(fresh, 126.0, 380.0, false)
  let pasted = @app.update(target, @app.SheetPaste)
  inspect(sheet_cell_display(pasted, 13, 1), content="42")
  let formula = match pasted.sheet_cell(0, 13, 3) {
    Some(cell) => cell
    None => fail("TSV fallback formula missing")
  }
  inspect(formula.formula == Some("SUM(B2:B4)"), content="true")
}

///|
#cfg(target="native")
test "sheet formats apply to a range, preserve unknown style parts, and show mixed state" {
  let model = sheet_fixture_model()
  let range = sheet_drag_point(model, 242.0, 82.0, 450.0, 115.0)
  let bold = @app.update(range, @app.SheetFormat(@xlsx_engine.Bold(true)))
  let italic = @app.update(bold, @app.SheetFormat(@xlsx_engine.Italic(true)))
  let sized = @app.update(italic, @app.SheetFormat(@xlsx_engine.FontSize(16.0)))
  let colored = @app.update(
    sized,
    @app.SheetFormat(@xlsx_engine.FontColor("C00000")),
  )
  let filled = @app.update(
    colored,
    @app.SheetFormat(@xlsx_engine.FillColor("FFF2CC")),
  )
  let aligned = @app.update(
    filled,
    @app.SheetFormat(@xlsx_engine.HorizontalAlign("center")),
  )
  let style = match aligned.sheet_cell_style(2, 2) {
    Some(style) => style
    None => fail("formatted B2 style missing")
  }
  inspect(style.bold, content="true")
  inspect(style.italic, content="true")
  inspect(style.font_size_pt == Some(16.0), content="true")
  inspect(style.font_color_hex == Some("C00000"), content="true")
  inspect(style.fill_hex == Some("FFF2CC"), content="true")
  inspect(style.align == Some("center"), content="true")
  inspect(aligned.undo_length(), content="6")

  let undone = @app.update(aligned, @app.Undo)
  let undone_style = match undone.sheet_cell_style(2, 2) {
    Some(style) => style
    None => fail("undone B2 style missing")
  }
  inspect(undone_style.align is None, content="true")
  let redone = @app.update(undone, @app.Redo)
  let redone_style = match redone.sheet_cell_style(2, 2) {
    Some(style) => style
    None => fail("redone B2 style missing")
  }
  inspect(redone_style.align == Some("center"), content="true")

  let mixed = sheet_drag_point(model, 126.0, 46.0, 242.0, 82.0)
  inspect(mixed.sheet_style_label().has_prefix("混合"), content="true")
  let totals = sheet_drag_point(model, 242.0, 156.0, 450.0, 156.0)
  let resized = @app.update(
    totals,
    @app.SheetFormat(@xlsx_engine.FontSize(14.0)),
  )
  let total_style = match resized.sheet_cell_style(5, 2) {
    Some(style) => style
    None => fail("total B5 style missing")
  }
  inspect(total_style.bold, content="true")
  inspect(total_style.has_border, content="true")
  inspect(total_style.number_format == Some("builtin:2"), content="true")
  inspect(total_style.font_size_pt == Some(14.0), content="true")
}

///|
#cfg(target="native")
test "sheet row height and column width drags clamp and undo in one step" {
  let model = sheet_fixture_model()
  let height_down = @app.update(
    model,
    @app.SheetPointer(test_sheet_pointer_full(198.0, 10.0, @core.Down, false)),
  )
  let height_moved = @app.update(
    height_down,
    @app.SheetPointer(test_sheet_pointer_full(214.0, 10.0, @core.Move, false)),
  )
  let height_up = @app.update(
    height_moved,
    @app.SheetPointer(test_sheet_pointer_full(214.0, 10.0, @core.Up, false)),
  )
  inspect(height_up.sheet_col_width(1), content="20")
  inspect(height_up.undo_length(), content="1")
  let clamp_down = @app.update(
    height_up,
    @app.SheetPointer(test_sheet_pointer_full(214.0, 10.0, @core.Down, false)),
  )
  let clamp_move = @app.update(
    clamp_down,
    @app.SheetPointer(test_sheet_pointer_full(-5000.0, 10.0, @core.Move, false)),
  )
  let clamped = @app.update(
    clamp_move,
    @app.SheetPointer(test_sheet_pointer_full(-5000.0, 10.0, @core.Up, false)),
  )
  inspect(clamped.sheet_col_width(1), content="2.5")

  let undone = @app.update(clamped, @app.Undo)
  inspect(undone.sheet_col_width(1), content="20")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.sheet_col_width(1), content="2.5")

  let row_down = @app.update(
    model,
    @app.SheetPointer(test_sheet_pointer_full(10.0, 66.0, @core.Down, false)),
  )
  let row_moved = @app.update(
    row_down,
    @app.SheetPointer(test_sheet_pointer_full(10.0, 78.0, @core.Move, false)),
  )
  let row_up = @app.update(
    row_moved,
    @app.SheetPointer(test_sheet_pointer_full(10.0, 78.0, @core.Up, false)),
  )
  inspect(row_up.sheet_row_height(1), content="39")
  let clamped_row = @app.update(
    @app.update(
      @app.update(
        row_up,
        @app.SheetPointer(
          test_sheet_pointer_full(10.0, 78.0, @core.Down, false),
        ),
      ),
      @app.SheetPointer(
        test_sheet_pointer_full(10.0, 5000.0, @core.Move, false),
      ),
    ),
    @app.SheetPointer(test_sheet_pointer_full(10.0, 5000.0, @core.Up, false)),
  )
  inspect(clamped_row.sheet_row_height(1), content="375")
  let row_undone = @app.update(clamped_row, @app.Undo)
  inspect(row_undone.sheet_row_height(1), content="39")
}

///|
#cfg(target="native")
test "sheet save and reopen keeps typed paste, style subset, and dimensions" {
  let model = sheet_fixture_model()
  let copied = @app.update(
    sheet_drag_point(model, 242.0, 215.0, 450.0, 240.0),
    @app.SheetCopy,
  )
  let target = sheet_click_point(copied, 126.0, 380.0, false)
  let pasted = @app.update(target, @app.SheetPaste)
  let bold = @app.update(pasted, @app.SheetFormat(@xlsx_engine.Bold(true)))
  let filled = @app.update(
    bold,
    @app.SheetFormat(@xlsx_engine.FillColor("FFF2CC")),
  )
  let centered = @app.update(
    filled,
    @app.SheetFormat(@xlsx_engine.HorizontalAlign("center")),
  )
  let row = @app.update(centered, @app.SheetSetRowHeight(2, 44.0))
  let col = @app.update(row, @app.SheetSetColWidth(2, 22.0))
  let captured : Ref[FixedArray[Byte]] = Ref([])
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    captured.val = bytes
    Ok(())
  }
  let saved = @app.update_with_save(col, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  inspect(captured.val.length() > 0, content="true")
  let reopened = @app.Model::new(
    initial_path="roundtrip.xlsx",
    initial_bytes=Some(Bytes::from_array(captured.val)),
  )
  inspect(sheet_cell_display(reopened, 13, 1), content="42")
  let blank = match reopened.sheet_cell(0, 13, 2) {
    Some(cell) => cell
    None => fail("round-trip styled blank cell missing")
  }
  inspect(blank.value.is_empty(), content="true")
  inspect(blank.display, content="")
  let formula = match reopened.sheet_cell(0, 13, 3) {
    Some(cell) => cell
    None => fail("round-trip formula missing")
  }
  inspect(formula.raw, content="=SUM(B2:B4)")
  inspect(formula.display, content="257.5")
  inspect(sheet_cell_display(reopened, 14, 2), content="TRUE")
  let style = match reopened.sheet_cell_style(13, 1) {
    Some(style) => style
    None => fail("round-trip style missing")
  }
  inspect(style.bold, content="true")
  inspect(style.fill_hex == Some("FFF2CC"), content="true")
  inspect(style.align == Some("center"), content="true")
  inspect(reopened.sheet_row_height(2), content="44")
  inspect(reopened.sheet_col_width(2), content="22")
  let header = match reopened.sheet_cell_style(1, 1) {
    Some(style) => style
    None => fail("round-trip header style missing")
  }
  inspect(header.bold, content="true")
  inspect(header.fill_hex == Some("1F4E79"), content="true")
  let total = match reopened.sheet_cell_style(5, 2) {
    Some(style) => style
    None => fail("round-trip total style missing")
  }
  inspect(total.has_border, content="true")
  inspect(total.number_format == Some("builtin:2"), content="true")
}

///|
#cfg(target="native")
test "sheet history is bounded at 50 commands" {
  let model = sheet_fixture_model()
  let mut current = @app.update(model, @app.SelectCell(2, 2))
  for index in 0..<55 {
    current = @app.update(
      current,
      @app.SheetFormat(@xlsx_engine.Bold(index % 2 == 0)),
    )
  }
  inspect(current.undo_length(), content="50")
}

///|
test "default startup remains MoSlide and three workspace tabs switch" {
  let model = @app.Model::new()
  inspect(model.document_kind() == @app.MoSlide, content="true")
  let sheet = @app.update(model, @app.SwitchDocument(@app.MoSheet))
  inspect(sheet.document_kind() == @app.MoSheet, content="true")
  let write = @app.update(sheet, @app.SwitchDocument(@app.MoWrite))
  inspect(write.document_kind() == @app.MoWrite, content="true")
  let slide = @app.update(write, @app.SwitchDocument(@app.MoSlide))
  inspect(slide.document_kind() == @app.MoSlide, content="true")
  inspect(slide.slide_count() >= 2, content="true")
}

///|
#cfg(target="native")
test "MoSheet M2 formulas recompute dependencies and round-trip caches" {
  let model = sheet_fixture_model()
  inspect(model.sheet_count(), content="3")
  let a3 = sheet_m2_select(model, 1, 3, 1)
  inspect(a3.sheet_formula_draft(), content="=SUM(A1:A2)")
  let a3_cell = sheet_m2_cell(a3, 1, 3, 1)
  inspect(a3_cell.display, content="5")
  inspect(a3_cell.formatted_display, content="5")

  let stale = sheet_m2_select(model, 2, 2, 5)
  let stale_cell = sheet_m2_cell(stale, 2, 2, 5)
  inspect(stale_cell.display, content="102")
  inspect(stale_cell.formatted_display, content="102")
  inspect(stale_cell.cached_display == Some("999"), content="true")

  let cycle = sheet_m2_select(stale, 2, 4, 4)
  let cycle_cell = sheet_m2_cell(cycle, 2, 4, 4)
  inspect(cycle_cell.display, content="#CYCLE!")
  let cycle_error = match cycle_cell.error {
    Some(error) => error
    None => fail("cycle error missing")
  }
  inspect(cycle_error.cycle, content="true")
  inspect(cycle.sheet_recalc_message().contains("循环"), content="true")

  let div_zero = sheet_m2_select(cycle, 2, 4, 2)
  inspect(sheet_m2_cell(div_zero, 2, 4, 2).display, content="#DIV/0!")
  let bad_ref = sheet_m2_select(div_zero, 2, 5, 2)
  inspect(
    sheet_m2_cell(bad_ref, 2, 5, 2).display.has_prefix("#"),
    content="true",
  )

  let a1 = sheet_m2_select(bad_ref, 1, 1, 1)
  let committed = sheet_m2_set_selected_text(a1, "7")
  inspect(committed.history_length(), content="1")
  inspect(sheet_m2_cell(committed, 1, 3, 1).display, content="10")
  inspect(sheet_m2_cell(committed, 1, 1, 2).display, content="20")
  inspect(sheet_m2_cell(committed, 2, 2, 2).display, content="11")

  let undone = @app.update(committed, @app.Undo)
  inspect(sheet_m2_cell(undone, 1, 1, 1).display, content="2")
  inspect(sheet_m2_cell(undone, 1, 3, 1).display, content="5")
  inspect(sheet_m2_cell(undone, 2, 2, 2).display, content="6")
  let redone = @app.update(undone, @app.Redo)
  inspect(sheet_m2_cell(redone, 1, 3, 1).display, content="10")
  inspect(sheet_m2_cell(redone, 2, 2, 2).display, content="11")

  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(redone, @app.Save, save)
  inspect(saved.is_dirty(), content="false")
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-sheet.xlsx",
    initial_bytes=Some(Bytes::from_array(payloads[0])),
  )
  let reopened_a3 = sheet_m2_select(reopened, 1, 3, 1)
  let reopened_a3_cell = sheet_m2_cell(reopened_a3, 1, 3, 1)
  inspect(reopened_a3_cell.display, content="10")
  inspect(reopened_a3_cell.formula == Some("SUM(A1:A2)"), content="true")
  inspect(reopened_a3_cell.cached_display == Some("10"), content="true")
  let reopened_b2 = sheet_m2_cell(reopened_a3, 2, 2, 2)
  inspect(reopened_b2.display, content="11")
  inspect(reopened_b2.formula == Some("'计算'!A3+1"), content="true")
  inspect(reopened_b2.cached_display == Some("11"), content="true")
}

///|
#cfg(target="native")
test "MoSheet M2 number formats apply to mixed ranges and keep M1 styles" {
  let model = sheet_m2_select(sheet_fixture_model(), 1, 1, 4)
  inspect(sheet_m2_cell(model, 1, 2, 4).formatted_display, content="1234.50")
  let extended = @app.update(
    model,
    @app.SheetKey(sheet_test_key_full("ArrowRight", true, false, false)),
  )
  let range = @app.update(
    extended,
    @app.SheetKey(sheet_test_key_full("ArrowDown", true, false, false)),
  )
  inspect(range.sheet_selection_address(), content="D1:E2")
  inspect(range.sheet_number_format_mixed(), content="true")
  inspect(range.sheet_number_format_label(), content="混合")

  let applied = @app.update(
    range,
    @app.SheetSetNumberFormat(@xlsx_engine.Fixed2),
  )
  inspect(applied.history_length(), content="1")
  inspect(applied.sheet_number_format_mixed(), content="false")
  inspect(applied.sheet_number_format_label(), content="0.00")
  inspect(sheet_m2_cell(applied, 1, 1, 4).formatted_display, content="1234.50")
  inspect(sheet_m2_cell(applied, 1, 1, 5).formatted_display, content="1234.50")
  inspect(sheet_m2_cell(applied, 1, 2, 4).formatted_display, content="1234.50")

  let undone = @app.update(applied, @app.Undo)
  inspect(
    sheet_m2_cell(undone, 1, 2, 4).style.number_format_kind ==
    @xlsx_engine.Fixed2,
    content="true",
  )
  inspect(
    sheet_m2_cell(undone, 1, 1, 5).style.number_format_kind ==
    @xlsx_engine.CurrencyDollar,
    content="true",
  )
  let redone = @app.update(undone, @app.Redo)
  let dollar_range = @app.update(
    @app.update(redone, @app.SelectCell(2, 4)),
    @app.SheetSetNumberFormat(@xlsx_engine.CurrencyDollar),
  )
  let d2 = sheet_m2_cell(dollar_range, 1, 2, 4)
  inspect(d2.formatted_display.contains("$"), content="true")
  inspect(d2.formatted_display.contains("1,234.50"), content="true")
  inspect(d2.style.bold, content="true")
  inspect(d2.style.fill_hex == Some("E2EFDA"), content="true")
  inspect(
    d2.style.number_format_kind == @xlsx_engine.CurrencyDollar,
    content="true",
  )

  let summary_sheet = @app.update(dollar_range, @app.SelectSheet(2))
  let mut ranged = @app.update(summary_sheet, @app.SelectCell(2, 2))
  for _ in 0..<3 {
    ranged = @app.update(
      ranged,
      @app.SheetKey(sheet_test_key_full("ArrowDown", true, false, false)),
    )
  }
  let header_range = @app.update(
    ranged,
    @app.SheetSetNumberFormat(@xlsx_engine.Fixed2),
  )
  inspect(header_range.sheet_selection_address(), content="B2:B5")
  inspect(
    sheet_m2_cell(header_range, 2, 2, 2).formatted_display,
    content="6.00",
  )
  inspect(
    sheet_m2_cell(header_range, 2, 4, 2).formatted_display,
    content="#DIV/0!",
  )
  inspect(sheet_m2_cell(header_range, 2, 4, 1).display, content="除零")
}

///|
#cfg(target="native")
test "MoSheet M2 sheet lifecycle uses one snapshot per command" {
  let model = sheet_fixture_model()
  let added = @app.update(model, @app.SheetAddSheet)
  inspect(added.sheet_count(), content="4")
  inspect(added.sheet_names()[3], content="Sheet4")
  inspect(added.active_sheet_index(), content="3")
  inspect(added.history_length(), content="1")
  let undone = @app.update(added, @app.Undo)
  inspect(undone.sheet_count(), content="3")
  inspect(undone.active_sheet_index(), content="0")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.sheet_count(), content="4")
  inspect(redone.active_sheet_index(), content="3")

  let renamed = sheet_m2_rename_attempt(redone, "归档")
  inspect(renamed.sheet_names()[3], content="归档")
  inspect(renamed.history_length(), content="2")

  let duplicate = sheet_m2_rename_attempt(renamed, "汇总")
  inspect(duplicate.sheet_names()[3], content="归档")
  inspect(duplicate.history_length(), content="2")
  inspect(duplicate.sheet_rename_open(), content="true")
  inspect(duplicate.sheet_error_contains("已存在"), content="true")
  let cancelled = @app.update(duplicate, @app.CancelSheetRename)
  inspect(cancelled.sheet_rename_open(), content="false")

  let empty = sheet_m2_rename_attempt(cancelled, "   ")
  inspect(empty.sheet_error_contains("不能为空"), content="true")
  let illegal = sheet_m2_rename_attempt(empty, "a/b")
  inspect(illegal.sheet_error_contains("不能包含"), content="true")
  let long = sheet_m2_rename_attempt(
    illegal, "12345678901234567890123456789012",
  )
  inspect(long.sheet_error_contains("31"), content="true")
  inspect(long.sheet_names()[3], content="归档")
  inspect(long.history_length(), content="2")

  let switched = @app.update(long, @app.SelectSheet(1))
  inspect(switched.active_sheet_index(), content="1")
  inspect(switched.history_length(), content="2")

  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (_path, bytes) => {
    payloads.push(bytes)
    Ok(())
  }
  let saved = @app.update_with_save(switched, @app.Save, save)
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-sheet.xlsx",
    initial_bytes=Some(Bytes::from_array(payloads[0])),
  )
  inspect(
    reopened.sheet_names() == ["M1 证据", "计算", "汇总", "归档"],
    content="true",
  )
  inspect(reopened.active_sheet_index(), content="1")
  inspect(saved.is_dirty(), content="false")

  let at_last = @app.update(switched, @app.SelectSheet(3))
  let deleted = @app.update(at_last, @app.SheetDeleteSheet)
  inspect(deleted.sheet_count(), content="3")
  inspect(
    deleted.sheet_names() == ["M1 证据", "计算", "汇总"],
    content="true",
  )
  inspect(deleted.active_sheet_index(), content="2")
  inspect(deleted.history_length(), content="3")

  let mut guarded = deleted
  for _ in 0..<2 {
    let index = guarded.sheet_count() - 1
    let selected = @app.update(guarded, @app.SelectSheet(index))
    guarded = @app.update(selected, @app.SheetDeleteSheet)
  }
  inspect(guarded.sheet_count(), content="1")
  let history_before_guard = guarded.history_length()
  let last_guard = @app.update(guarded, @app.SheetDeleteSheet)
  inspect(last_guard.sheet_count(), content="1")
  inspect(last_guard.history_length(), content=history_before_guard.to_string())
  inspect(
    last_guard.sheet_state_status_contains("不能删除最后一个工作表"),
    content="true",
  )
}

///|
#cfg(target="native")
test "MoSheet M2 renaming a referenced sheet is rejected with a readable error" {
  let model = sheet_m2_select(sheet_fixture_model(), 1, 1, 1)
  let attempted = sheet_m2_rename_attempt(model, "数据源")
  inspect(
    attempted.sheet_names() == ["M1 证据", "计算", "汇总"],
    content="true",
  )
  inspect(attempted.history_length(), content="0")
  inspect(
    attempted.sheet_state_status_contains("重命名工作表失败"),
    content="true",
  )
  inspect(attempted.sheet_error_contains("公式引用"), content="true")
  let cell = sheet_m2_cell(attempted, 2, 2, 2)
  inspect(cell.display, content="6")
}

///|
#cfg(target="native")
fn sheet_m3_fixture_model() -> @app.Model {
  let bytes = @xlsx_engine.sheet_m3_fixture_bytes() catch {
    error => abort("M3 fixture bytes failed: " + error.to_string())
  }
  @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m3.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
fn sheet_m3_reopen(bytes : FixedArray[Byte]) -> @app.Model {
  @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m3.xlsx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
}

///|
#cfg(target="native")
fn sheet_m3_cell(
  model : @app.Model,
  sheet : Int32,
  row : Int32,
  col : Int32,
) -> @xlsx_engine.MoCell {
  match model.sheet_cell(sheet, row, col) {
    Some(cell) => cell
    None =>
      abort(
        "M3 cell missing at " +
        sheet.to_string() +
        "," +
        row.to_string() +
        "," +
        col.to_string(),
      )
  }
}

///|
#cfg(target="native")
fn sheet_m3_cf_count_for_range(model : @app.Model, range : String) -> Int32 {
  let mut count = 0
  for rule in model.sheet_conditional_formats() {
    if rule.range == range {
      count = count + 1
    }
  }
  count
}

///|
#cfg(target="native")
test "MoSheet M3 fixture exposes charts conditional formats and freeze" {
  let model = sheet_m3_fixture_model()
  inspect(model.document_kind() == @app.MoSheet, content="true")
  inspect(model.active_sheet_index(), content="3")
  inspect(model.sheet_names()[3], content="M3 图表与条件格式")
  inspect(model.sheet_charts().length(), content="3")
  inspect(model.sheet_conditional_formats().length(), content="4")
  let freeze = model.sheet_freeze_panes()
  inspect(freeze.frozen_rows, content="1")
  inspect(freeze.frozen_cols, content="1")
  inspect(freeze.top_left_cell, content="B2")
  inspect(freeze.split_mode, content="false")
  inspect(model.sheet_chart_diagnostic_count(), content="0")

  let charts = model.sheet_charts()
  inspect(charts[0].kind == @xlsx_engine.MoSheetChartCol, content="true")
  inspect(charts[0].title == Some("双系列柱状图"), content="true")
  inspect(charts[0].categories == ["华东", "华南"], content="true")
  inspect(charts[0].series.length(), content="2")
  inspect(charts[0].series[0].values == [120.0, 95.0], content="true")
  inspect(charts[0].frame.anchor.row, content="2")
  inspect(charts[0].frame.anchor.col, content="5")
  inspect(charts[1].kind == @xlsx_engine.MoSheetChartLine, content="true")
  inspect(charts[1].series[0].values == [40.0, 75.0, 110.0], content="true")
  inspect(charts[2].kind == @xlsx_engine.MoSheetChartPie, content="true")
  inspect(charts[2].categories.length(), content="4")

  let rules = model.sheet_conditional_formats()
  inspect(rules[0].kind == @xlsx_engine.ConditionalDataBar, content="true")
  inspect(rules[0].range, content="B2:B3")
  inspect(rules[1].kind == @xlsx_engine.ConditionalColorScale, content="true")
  inspect(rules[1].colors == ["F8696B", "FFEB84", "63BE7B"], content="true")
  inspect(rules[2].kind == @xlsx_engine.ConditionalIconSet, content="true")
  inspect(rules[2].icon_style == Some("3TrafficLights1"), content="true")
  inspect(rules[3].kind == @xlsx_engine.ConditionalCellIs, content="true")
  inspect(
    rules[3].operator == @xlsx_engine.ConditionalGreaterThan,
    content="true",
  )
  inspect(rules[3].values == ["30"], content="true")
  inspect(rules[3].fill_hex == Some("FFC7CE"), content="true")
  inspect(rules[3].font_color_hex == Some("9C0006"), content="true")
  inspect(rules[3].font_bold, content="true")
  inspect(model.sheet_state_status_contains("已打开"), content="true")
}

///|
#cfg(target="native")
test "MoSheet M3 inserts a real chart by selection undo redo and round-trips" {
  let model = sheet_m3_fixture_model()
  let mut ranged = @app.update(model, @app.SelectCell(1, 1))
  for _ in 0..<2 {
    ranged = @app.update(
      ranged,
      @app.SheetKey(sheet_test_key_full("ArrowRight", true, false, false)),
    )
  }
  for _ in 0..<2 {
    ranged = @app.update(
      ranged,
      @app.SheetKey(sheet_test_key_full("ArrowDown", true, false, false)),
    )
  }
  inspect(ranged.sheet_selection_address(), content="A1:C3")
  let inserted = @app.update(
    ranged,
    @app.SheetInsertChart(@xlsx_engine.MoSheetChartCol),
  )
  inspect(inserted.sheet_charts().length(), content="4")
  inspect(inserted.sheet_selected_chart() == Some(3), content="true")
  inspect(inserted.history_length(), content="1")
  inspect(inserted.is_dirty(), content="true")
  let chart = inserted.sheet_charts()[3]
  inspect(chart.kind == @xlsx_engine.MoSheetChartCol, content="true")
  inspect(chart.categories == ["华东", "华南"], content="true")
  inspect(chart.series.length(), content="2")
  inspect(chart.series[0].label, content="一月")
  inspect(chart.series[0].values == [120.0, 95.0], content="true")
  inspect(chart.series[1].label, content="二月")
  inspect(chart.series[1].values == [80.0, 105.0], content="true")
  inspect(chart.frame.anchor.row, content="1")
  inspect(chart.frame.anchor.col, content="11")

  let undone = @app.update(inserted, @app.Undo)
  inspect(undone.sheet_charts().length(), content="3")
  inspect(undone.history_length(), content="0")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.sheet_charts().length(), content="4")
  inspect(redone.history_length(), content="1")

  let (saved, bytes) = save_model_bytes(redone)
  let reopened = sheet_m3_reopen(bytes)
  inspect(reopened.sheet_charts().length(), content="4")
  let reopened_chart = reopened.sheet_charts()[3]
  inspect(reopened_chart.categories == ["华东", "华南"], content="true")
  inspect(reopened_chart.series[1].values == [80.0, 105.0], content="true")
  inspect(reopened_chart.frame.anchor.row, content="1")
  inspect(reopened_chart.frame.anchor.col, content="11")
  inspect(saved.is_dirty(), content="false")

  let selected = @app.update(reopened, @app.SheetSelectChart(3))
  let deleted = @app.update(selected, @app.SheetDeleteChart)
  inspect(deleted.sheet_charts().length(), content="3")
  inspect(deleted.history_length(), content="1")
  let b2 = sheet_m3_cell(deleted, 3, 2, 2)
  inspect(b2.value == @xlsx_engine.MoValueNumber(120.0), content="true")
  inspect(b2.display, content="120")
  let delete_undone = @app.update(deleted, @app.Undo)
  inspect(delete_undone.sheet_charts().length(), content="4")
  let delete_redone = @app.update(delete_undone, @app.Redo)
  inspect(delete_redone.sheet_charts().length(), content="3")
}

///|
#cfg(target="native")
test "MoSheet M3 chart insertion rejects selections without numeric data" {
  let model = sheet_m3_fixture_model()
  let selected = @app.update(model, @app.SelectCell(1, 4))
  let error = @app.update(
    selected,
    @app.SheetInsertChart(@xlsx_engine.MoSheetChartPie),
  )
  inspect(error.sheet_charts().length(), content="3")
  inspect(error.history_length(), content="0")
  inspect(error.sheet_error_contains("数值"), content="true")
}

///|
#cfg(target="native")
test "MoSheet M3 conditional formats append clear undo redo and reopen" {
  let model = sheet_m3_fixture_model()
  let mut ranged = @app.update(model, @app.SelectCell(2, 2))
  ranged = @app.update(
    ranged,
    @app.SheetKey(sheet_test_key_full("ArrowDown", true, false, false)),
  )
  inspect(ranged.sheet_selection_address(), content="B2:B3")
  inspect(ranged.sheet_conditional_formats().length(), content="4")
  inspect(sheet_m3_cf_count_for_range(ranged, "B2:B3"), content="1")

  let scaled = @app.update(ranged, @app.SheetApplyColorScale)
  inspect(scaled.sheet_conditional_formats().length(), content="5")
  inspect(sheet_m3_cf_count_for_range(scaled, "B2:B3"), content="2")
  inspect(
    scaled.sheet_conditional_formats()[4].kind ==
    @xlsx_engine.ConditionalColorScale,
    content="true",
  )
  let iconed = @app.update(scaled, @app.SheetApplyIconSet)
  inspect(iconed.sheet_conditional_formats().length(), content="6")
  inspect(sheet_m3_cf_count_for_range(iconed, "B2:B3"), content="3")
  inspect(sheet_m3_cf_count_for_range(iconed, "C2:C3"), content="1")
  inspect(sheet_m3_cf_count_for_range(iconed, "B6:B8"), content="1")
  inspect(sheet_m3_cf_count_for_range(iconed, "B11:B14"), content="1")

  let drafted = @app.update(iconed, @app.SheetCfThresholdDraftChanged("100"))
  let filled = @app.update(drafted, @app.SheetCfFillDraftChanged("FFF2CC"))
  let fonted = @app.update(filled, @app.SheetCfFontDraftChanged("9C0006"))
  let cell_is = @app.update(
    fonted,
    @app.SheetApplyCellIs(@xlsx_engine.ConditionalGreaterThan),
  )
  inspect(cell_is.sheet_conditional_formats().length(), content="7")
  inspect(cell_is.history_length(), content="3")
  let rule = cell_is.sheet_conditional_formats()[6]
  inspect(rule.kind == @xlsx_engine.ConditionalCellIs, content="true")
  inspect(rule.operator == @xlsx_engine.ConditionalGreaterThan, content="true")
  inspect(rule.values == ["100"], content="true")
  inspect(rule.fill_hex == Some("FFF2CC"), content="true")
  inspect(rule.font_color_hex == Some("9C0006"), content="true")
  inspect(rule.font_bold, content="true")

  let (saved, bytes) = save_model_bytes(cell_is)
  let reopened = sheet_m3_reopen(bytes)
  inspect(reopened.sheet_conditional_formats().length(), content="7")
  inspect(sheet_m3_cf_count_for_range(reopened, "B2:B3"), content="4")
  inspect(saved.is_dirty(), content="false")

  let reopened_ranged = @app.update(
    @app.update(reopened, @app.SelectCell(2, 2)),
    @app.SheetKey(sheet_test_key_full("ArrowDown", true, false, false)),
  )
  inspect(reopened_ranged.sheet_selection_address(), content="B2:B3")
  let cleared = @app.update(reopened_ranged, @app.SheetClearConditionalFormats)
  inspect(cleared.sheet_conditional_formats().length(), content="3")
  inspect(sheet_m3_cf_count_for_range(cleared, "B2:B3"), content="0")
  inspect(sheet_m3_cf_count_for_range(cleared, "C2:C3"), content="1")
  inspect(sheet_m3_cf_count_for_range(cleared, "B6:B8"), content="1")
  inspect(sheet_m3_cf_count_for_range(cleared, "B11:B14"), content="1")
  let undone = @app.update(cleared, @app.Undo)
  inspect(undone.sheet_conditional_formats().length(), content="7")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.sheet_conditional_formats().length(), content="3")

  let invalid = @app.update(
    @app.update(reopened, @app.SheetCfThresholdDraftChanged("abc")),
    @app.SheetApplyCellIs(@xlsx_engine.ConditionalGreaterThan),
  )
  inspect(invalid.sheet_state_status_contains("阈值"), content="true")
}

///|
#cfg(target="native")
test "MoSheet M3 freeze set scroll edit clear and reopen keep coordinates" {
  let model = sheet_m3_fixture_model()
  inspect(model.sheet_freeze_panes().label(), content="冻结 1 行 / 1 列")

  let at_c5 = @app.update(
    @app.update(model, @app.SelectCell(5, 3)),
    @app.SheetFreezeAtCell,
  )
  inspect(at_c5.sheet_freeze_panes().frozen_rows, content="4")
  inspect(at_c5.sheet_freeze_panes().frozen_cols, content="2")
  inspect(at_c5.sheet_freeze_panes().top_left_cell, content="C5")
  inspect(at_c5.history_length(), content="1")

  let undone = @app.update(at_c5, @app.Undo)
  inspect(undone.sheet_freeze_panes().frozen_rows, content="1")
  inspect(undone.sheet_freeze_panes().frozen_cols, content="1")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.sheet_freeze_panes().frozen_rows, content="4")
  inspect(redone.sheet_freeze_panes().frozen_cols, content="2")

  let (saved, bytes) = save_model_bytes(redone)
  let reopened = sheet_m3_reopen(bytes)
  inspect(reopened.sheet_freeze_panes().frozen_rows, content="4")
  inspect(reopened.sheet_freeze_panes().frozen_cols, content="2")
  inspect(reopened.sheet_freeze_panes().top_left_cell, content="C5")
  inspect(reopened.sheet_freeze_panes().split_mode, content="false")
  inspect(saved.is_dirty(), content="false")

  let unfrozen = @app.update(reopened, @app.SheetUnfreezePanes)
  inspect(unfrozen.sheet_freeze_panes().frozen_rows, content="0")
  inspect(unfrozen.sheet_freeze_panes().frozen_cols, content="0")
  inspect(unfrozen.sheet_freeze_panes().label(), content="未冻结")
  let (_, clear_bytes) = save_model_bytes(unfrozen)
  let clear_reopened = sheet_m3_reopen(clear_bytes)
  inspect(clear_reopened.sheet_freeze_panes().frozen_rows, content="0")
  inspect(clear_reopened.sheet_freeze_panes().frozen_cols, content="0")

  let fresh = sheet_m3_fixture_model()
  let rows = @app.update(
    @app.update(fresh, @app.SelectCell(4, 3)),
    @app.SheetFreezeRows,
  )
  inspect(rows.sheet_freeze_panes().frozen_rows, content="3")
  inspect(rows.sheet_freeze_panes().frozen_cols, content="1")
  let cols = @app.update(rows, @app.SheetFreezeCols)
  inspect(cols.sheet_freeze_panes().frozen_rows, content="3")
  inspect(cols.sheet_freeze_panes().frozen_cols, content="2")

  let scroll_model = sheet_m3_fixture_model()
  let scrolled = @app.update(scroll_model, @app.SheetScroll(0.0, 5.0))
  let frozen_click = sheet_click_point(scrolled, 60.0, 30.0, false)
  inspect(frozen_click.selected_cell().row, content="1")
  inspect(frozen_click.selected_cell().col, content="1")
  // M3 fixture: A is 16 chars (128 px) wide and row 1 is 28 pt (37.3 px)
  // tall, so x=192/y=80 lands just outside the frozen first column/row.
  let scroll_click = sheet_click_point(scrolled, 192.0, 80.0, false)
  inspect(scroll_click.selected_cell().col, content="2")
  inspect(scroll_click.selected_cell().row >= 2, content="true")
  let edited = @app.update(frozen_click, @app.StartCellEdit)
  let typed = @app.update(edited, @app.CellDraftChanged("冻结 A1 已编辑"))
  let committed = @app.update(typed, @app.CommitCell)
  inspect(
    sheet_m3_cell(committed, 3, 1, 1).display,
    content="冻结 A1 已编辑",
  )
  inspect(sheet_m3_cell(committed, 3, 1, 2).display, content="一月")
}

///|
#cfg(target="native")
test "MoSheet M3 conditional format history is bounded at 50 commands" {
  let model = sheet_m3_fixture_model()
  let mut current = @app.update(model, @app.SelectCell(2, 2))
  for _ in 0..<55 {
    current = @app.update(current, @app.SheetApplyDataBar)
  }
  inspect(current.undo_length(), content="50")
  inspect(current.sheet_conditional_formats().length(), content="59")
}

///|
#cfg(target="native")
test "MoWrite M3 header/footer edit commits and round-trips with undo" {
  let model = @app.update(@app.Model::new(), @app.LoadWriteM3Demo)
  inspect(model.document_kind() == @app.MoWrite, content="true")
  inspect(model.write_page_count() >= 3, content="true")
  let default_header = match
    model.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(value) => value
    None => fail("default header missing")
  }
  inspect(default_header.present, content="true")
  inspect(default_header.plain_text(), content="MoOffice 机密")
  inspect(model.write_page_setup().paper == @docx_engine.A4, content="true")
  inspect(model.write_page_break_count(), content="2")

  let opened = @app.update(model, @app.ToggleWriteHeaderFooter)
  inspect(opened.write_header_footer_panel_open(), content="true")
  let started = @app.update(opened, @app.StartWriteHeaderFooterEdit)
  inspect(started.write_header_footer_is_editing(), content="true")
  inspect(started.write_header_footer_draft(), content="MoOffice 机密")
  let typed = @app.update(
    started,
    @app.WriteHeaderFooterDraftChanged("MoOffice 机密 · M3 已编辑"),
  )
  let committed = @app.update(typed, @app.CommitWriteHeaderFooter)
  inspect(committed.write_header_footer_is_editing(), content="false")
  let edited_header = match
    committed.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(value) => value
    None => fail("edited header missing")
  }
  inspect(edited_header.plain_text(), content="MoOffice 机密 · M3 已编辑")
  inspect(committed.undo_length(), content="1")
  inspect(committed.is_dirty(), content="true")

  let undone = @app.update(committed, @app.Undo)
  let undone_header = match
    undone.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(value) => value
    None => fail("undone header missing")
  }
  inspect(undone_header.plain_text(), content="MoOffice 机密")
  let redone = @app.update(undone, @app.Redo)
  let redone_header = match
    redone.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(value) => value
    None => fail("redone header missing")
  }
  inspect(redone_header.plain_text(), content="MoOffice 机密 · M3 已编辑")

  let (saved, bytes) = save_model_bytes(redone)
  inspect(saved.is_dirty(), content="false")
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m3.docx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  let reopened_header = match
    reopened.write_header_footer(@docx_engine.Header, @docx_engine.Default) {
    Some(value) => value
    None => fail("reopened header missing")
  }
  inspect(
    reopened_header.plain_text(),
    content="MoOffice 机密 · M3 已编辑",
  )
  inspect(reopened.write_page_break_count(), content="2")
  let first_header = match
    reopened.write_header_footer(@docx_engine.Header, @docx_engine.First) {
    Some(value) => value
    None => fail("first header missing")
  }
  inspect(first_header.plain_text(), content="MoOffice 首页机密")
  let even_footer = match
    reopened.write_header_footer(@docx_engine.Footer, @docx_engine.Even) {
    Some(value) => value
    None => fail("even footer missing")
  }
  inspect(even_footer.plain_text(), content="偶数页内部文档")
}

///|
#cfg(target="native")
test "MoWrite M3 page break insert delete undo and reopen keep count" {
  let model = @app.update(@app.Model::new(), @app.LoadWriteM3Demo)
  let before_pages = model.write_page_count()
  inspect(model.write_page_break_count(), content="2")
  let inserted = @app.update(model, @app.InsertWritePageBreak)
  inspect(inserted.write_page_break_count(), content="3")
  inspect(inserted.write_page_count() >= before_pages, content="true")
  inspect(inserted.undo_length(), content="1")
  inspect(inserted.is_dirty(), content="true")
  inspect(inserted.write_selected_page_break() is Some(_), content="true")

  let undone = @app.update(inserted, @app.Undo)
  inspect(undone.write_page_break_count(), content="2")
  let redone = @app.update(undone, @app.Redo)
  inspect(redone.write_page_break_count(), content="3")
  let deleted = @app.update(redone, @app.DeleteWritePageBreak)
  inspect(deleted.write_page_break_count(), content="2")
  let delete_undone = @app.update(deleted, @app.Undo)
  inspect(delete_undone.write_page_break_count(), content="3")

  let (saved, bytes) = save_model_bytes(delete_undone)
  inspect(saved.is_dirty(), content="false")
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m3.docx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  inspect(reopened.write_page_break_count(), content="3")
  let reopened_pages = reopened.write_page_count()
  let selected_break = @app.update(reopened, @app.SelectWritePageBreak(0))
  inspect(selected_break.write_selected_page_break() == Some(0), content="true")
  let final_delete = @app.update(selected_break, @app.DeleteWritePageBreak)
  inspect(final_delete.write_page_break_count(), content="2")
  inspect(final_delete.write_page_count() <= reopened_pages, content="true")
}

///|
#cfg(target="native")
test "MoWrite M3 page setup Letter landscape margins undo and reopen" {
  let model = @app.update(@app.Model::new(), @app.LoadWriteM3Demo)
  let setup = model.write_page_setup()
  inspect(setup.paper == @docx_engine.A4, content="true")
  inspect((setup.margin_top_pt - 72.0).abs() < 0.01, content="true")

  let opened = @app.update(model, @app.ToggleWritePageSetup)
  inspect(opened.write_page_setup_panel_open(), content="true")
  let letter = @app.update(opened, @app.WriteSetPaper(@docx_engine.Letter))
  let letter_setup = letter.write_page_setup()
  inspect(letter_setup.paper == @docx_engine.Letter, content="true")
  inspect(letter_setup.orientation == @docx_engine.Portrait, content="true")
  inspect((letter_setup.page_width_pt - 612.0).abs() < 0.01, content="true")
  inspect((letter_setup.page_height_pt - 792.0).abs() < 0.01, content="true")
  inspect(letter.undo_length(), content="1")
  let landscape = @app.update(
    letter,
    @app.WriteSetOrientation(@docx_engine.Landscape),
  )
  let landscape_setup = landscape.write_page_setup()
  inspect(landscape_setup.orientation == @docx_engine.Landscape, content="true")
  inspect((landscape_setup.page_width_pt - 792.0).abs() < 0.01, content="true")
  inspect((landscape_setup.page_height_pt - 612.0).abs() < 0.01, content="true")
  inspect(landscape.undo_length(), content="2")

  let invalid = @app.update(
    @app.update(
      landscape,
      @app.WritePageSetupDraftChanged(@app.WriteSetupTop, "abc"),
    ),
    @app.WriteApplyPageSetup,
  )
  inspect(
    invalid.write_page_setup().paper == @docx_engine.Letter,
    content="true",
  )
  inspect(invalid.undo_length(), content="2")
  match invalid.write_error() {
    Some(message) =>
      inspect(message.contains("不是合法数字"), content="true")
    None => fail("invalid margin should be rejected")
  }

  let mut drafted = landscape
  drafted = @app.update(
    drafted,
    @app.WritePageSetupDraftChanged(@app.WriteSetupTop, "60"),
  )
  drafted = @app.update(
    drafted,
    @app.WritePageSetupDraftChanged(@app.WriteSetupRight, "48"),
  )
  drafted = @app.update(
    drafted,
    @app.WritePageSetupDraftChanged(@app.WriteSetupBottom, "60"),
  )
  drafted = @app.update(
    drafted,
    @app.WritePageSetupDraftChanged(@app.WriteSetupLeft, "48"),
  )
  drafted = @app.update(
    drafted,
    @app.WritePageSetupDraftChanged(@app.WriteSetupHeader, "24"),
  )
  drafted = @app.update(
    drafted,
    @app.WritePageSetupDraftChanged(@app.WriteSetupFooter, "24"),
  )
  let applied = @app.update(drafted, @app.WriteApplyPageSetup)
  let applied_setup = applied.write_page_setup()
  inspect((applied_setup.margin_top_pt - 60.0).abs() < 0.01, content="true")
  inspect((applied_setup.margin_left_pt - 48.0).abs() < 0.01, content="true")
  inspect((applied_setup.header_pt - 24.0).abs() < 0.01, content="true")
  inspect(applied.undo_length(), content="3")

  let undone = @app.update(applied, @app.Undo)
  inspect(
    (undone.write_page_setup().margin_top_pt - 72.0).abs() < 0.01,
    content="true",
  )
  let redone = @app.update(undone, @app.Redo)
  inspect(
    (redone.write_page_setup().margin_top_pt - 60.0).abs() < 0.01,
    content="true",
  )

  let (saved, bytes) = save_model_bytes(redone)
  inspect(saved.is_dirty(), content="false")
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m3.docx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  let reopened_setup = reopened.write_page_setup()
  inspect(reopened_setup.paper == @docx_engine.Letter, content="true")
  inspect(reopened_setup.orientation == @docx_engine.Landscape, content="true")
  inspect((reopened_setup.page_width_pt - 792.0).abs() < 0.01, content="true")
  inspect((reopened_setup.margin_right_pt - 48.0).abs() < 0.01, content="true")
  inspect((reopened_setup.footer_pt - 24.0).abs() < 0.01, content="true")
}
