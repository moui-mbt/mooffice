///|
/// MoSlide M1 application model. The model owns only MoOffice DTOs. Every
/// mutation enters through `Msg` -> `update`, so undo and later agent commands
/// share one command path.

///|
pub struct Model {
  priv document : @engine.PptxDocument?
  priv selected : Int32
  priv selected_shape_id : Int32?
  priv zoom : Double
  priv dirty : Bool
  priv edit_open : Bool
  priv edit_draft : String
  priv editing_shape_id : Int32
  priv source_path : String
  priv save_path : String
  priv status : String
  priv error : String?
  priv undo : Array[FixedArray[Byte]]
  priv redo : Array[FixedArray[Byte]]
  priv drag : DragState?
  priv revision : Int32
  priv thumbnail_revision : Int32
  priv thumbnail_slides : Array[@engine.MoSlide]
}

///|
priv enum DragKind {
  MoveDrag
  ResizeDrag
}

///|
priv struct DragState {
  kind : DragKind
  handle : @renderer.MoHandle?
  shape_id : Int32
  start_x : Double
  start_y : Double
  initial_frame : @engine.MoFrame
  snapshot : FixedArray[Byte]
  pushed : Bool
}

///|
pub(all) struct CanvasPointerInput {
  x : Double
  y : Double
  width : Double
  height : Double
  phase : @core.PointerPhase
  shift : Bool
}

///|
pub(all) struct CanvasKeyInput {
  key : String
  code : String
  pressed : Bool
  repeat : Bool
  shift : Bool
  control : Bool
  alt : Bool
  meta : Bool
}

///|
pub(all) enum Msg {
  LoadDemo
  LoadBytes(Bytes)
  SelectSlide(Int32)
  CanvasPointer(CanvasPointerInput)
  CanvasKey(CanvasKeyInput)
  ClearSelection
  DeleteSelected
  NudgeSelected(Int64, Int64)
  DuplicateShape
  BringForward
  SendBackward
  StartTitleEdit
  StartTextEditSelected
  TextDraftChanged(String)
  TitleDraftChanged(String)
  CommitTitle
  CommitText
  CancelTitleEdit
  CancelTextEdit
  ToggleBold
  ToggleItalic
  ChangeFontSize(Double)
  SetTextColor(Int32)
  SetAlignment(@engine.MoAlign)
  InsertShape(@engine.MoInsertKind)
  AddSlide
  DuplicateSlide
  DeleteSlide
  MoveSlideUp
  MoveSlideDown
  Undo
  Redo
  Save
}

///|
fn default_save_path() -> String {
  "moslide-demo-edited.pptx"
}

///|
fn empty_model() -> Model {
  {
    document: None,
    selected: 0,
    selected_shape_id: None,
    zoom: 1.0,
    dirty: false,
    edit_open: false,
    edit_draft: "",
    editing_shape_id: 0,
    source_path: "",
    save_path: default_save_path(),
    status: "正在加载演示",
    error: None,
    undo: [],
    redo: [],
    drag: None,
    revision: 0,
    thumbnail_revision: -1,
    thumbnail_slides: [],
  }
}

///|
fn revision_with(model : Model, document : @engine.PptxDocument) -> Model {
  let revision = model.revision + 1
  {
    ..model,
    revision,
    thumbnail_revision: revision,
    thumbnail_slides: document.slides(),
  }
}

///|
fn load_document(
  model : Model,
  document : @engine.PptxDocument,
  source_path : String,
  save_path : String,
  status : String,
) -> Model {
  let base : Model = {
    ..model,
    document: Some(document),
    selected: 0,
    selected_shape_id: None,
    dirty: false,
    edit_open: false,
    edit_draft: "",
    editing_shape_id: 0,
    source_path,
    save_path,
    status,
    error: None,
    undo: [],
    redo: [],
    drag: None,
  }
  revision_with(base, document)
}

///|
pub fn Model::new(
  initial_path~ : String = "",
  initial_bytes~ : Bytes? = None,
) -> Model {
  let base = empty_model()
  match initial_bytes {
    Some(bytes) => base.load_initial_bytes(bytes, initial_path)
    None => base.load_demo()
  }
}

///|
fn Model::load_demo(self : Model) -> Model {
  let document = @engine.PptxDocument::demo() catch {
    error =>
      return {
        ..self,
        status: "内置演示加载失败",
        error: Some(error.to_string()),
      }
  }
  load_document(
    self,
    document,
    "",
    default_save_path(),
    "已加载内置演示",
  )
}

///|
fn Model::load_initial_bytes(
  self : Model,
  bytes : Bytes,
  source_path : String,
) -> Model {
  let document = @engine.PptxDocument::load(bytes.to_fixedarray()) catch {
    error =>
      return {
        ..self,
        source_path,
        status: "打开文件失败",
        error: Some(error.to_string()),
      }
  }
  load_document(
    self,
    document,
    source_path,
    if source_path == "" {
      default_save_path()
    } else {
      source_path
    },
    if source_path == "" {
      "已从字节加载演示"
    } else {
      "已打开 " + source_path
    },
  )
}

///|
fn document_slide_count(model : Model) -> Int32 {
  match model.document {
    Some(document) => document.slide_count()
    None => 0
  }
}

///|
pub fn Model::slide_count(self : Model) -> Int32 {
  document_slide_count(self)
}

///|
pub fn Model::document_opt(self : Model) -> @engine.PptxDocument? {
  self.document
}

///|
pub fn Model::current_slide(self : Model) -> @engine.MoSlide? {
  match self.document {
    Some(document) => {
      let slide = document.slide_at(self.selected) catch { _ => return None }
      Some(slide)
    }
    None => None
  }
}

///|
pub fn Model::selected_shape_id(self : Model) -> Int32? {
  self.selected_shape_id
}

///|
pub fn Model::selected_shape(self : Model) -> @engine.MoShape? {
  match self.current_slide() {
    Some(slide) =>
      match self.selected_shape_id {
        Some(id) => find_shape(slide, id)
        None => None
      }
    None => None
  }
}

///|
pub fn Model::current_slide_title(self : Model) -> String {
  selected_slide_title(self)
}

///|
pub fn Model::is_dirty(self : Model) -> Bool {
  self.dirty
}

///|
pub fn Model::is_editing(self : Model) -> Bool {
  self.edit_open
}

///|
pub fn Model::editing_shape(self : Model) -> Int32 {
  self.editing_shape_id
}

///|
pub fn Model::history_length(self : Model) -> Int32 {
  self.undo.length()
}

///|
pub fn Model::undo_length(self : Model) -> Int32 {
  self.undo.length()
}

///|
pub fn Model::redo_length(self : Model) -> Int32 {
  self.redo.length()
}

///|
pub fn Model::save_path_value(self : Model) -> String {
  self.save_path
}

///|
pub fn Model::revision_value(self : Model) -> Int32 {
  self.revision
}

///|
pub fn Model::thumbnail_cache_revision(self : Model) -> Int32 {
  self.thumbnail_revision
}

///|
pub fn Model::thumbnail_slide(self : Model, index : Int32) -> @engine.MoSlide? {
  if self.thumbnail_revision == self.revision &&
    index >= 0 &&
    index < self.thumbnail_slides.length() {
    return Some(self.thumbnail_slides[index])
  }
  match self.document {
    Some(document) => {
      let slide = document.slide_at(index) catch { _ => return None }
      Some(slide)
    }
    None => None
  }
}

///|
fn find_shape(slide : @engine.MoSlide, shape_id : Int32) -> @engine.MoShape? {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return Some(shape)
    }
  }
  None
}

///|
fn first_run(shape : @engine.MoShape) -> @engine.MoRun? {
  for paragraph in shape.paragraphs {
    if paragraph.runs.length() > 0 {
      return Some(paragraph.runs[0])
    }
  }
  None
}

///|
fn shape_is_text(shape : @engine.MoShape) -> Bool {
  shape.paragraphs.length() > 0 || shape.kind == @engine.Text
}

///|
fn shape_kind_label(kind : @engine.MoShapeKind) -> String {
  match kind {
    @engine.Text => "文本"
    @engine.Rect => "矩形"
    @engine.RoundRect => "圆角矩形"
    @engine.Ellipse => "椭圆"
    @engine.Line => "线条"
    @engine.Image => "图片"
    @engine.Unsupported(name) => "不支持(" + name + ")"
  }
}

///|
fn slide_title(slide : @engine.MoSlide, index : Int32) -> String {
  match slide.title {
    Some(title) if title != "" => title
    _ => {
      let mut result = "幻灯片 \{(index + 1).to_string()}"
      for shape in slide.shapes {
        let text = shape.plain_text()
        if shape.kind == @engine.Text && text != "" {
          result = text
          break
        }
      }
      result
    }
  }
}

///|
fn selected_slide_title(model : Model) -> String {
  match model.document {
    Some(document) => {
      let slide = document.slide_at(model.selected) catch {
        _ => return "无标题"
      }
      slide_title(slide, model.selected)
    }
    None => "无幻灯片"
  }
}

///|
fn document_label(model : Model) -> String {
  if model.source_path != "" {
    model.source_path
  } else {
    "内置演示 · mooffice-demo.pptx"
  }
}

///|
fn invalid_state(model : Model, status : String, error : String) -> Model {
  { ..model, status, error: Some(error), }
}

///|
fn push_bounded(
  stack : Array[FixedArray[Byte]],
  snapshot : FixedArray[Byte],
) -> Array[FixedArray[Byte]] {
  let result = stack.copy()
  result.push(snapshot)
  while result.length() > 50 {
    let _ = result.remove(0)
  }
  result
}

///|
fn commit_document(
  model : Model,
  snapshot : FixedArray[Byte],
  document : @engine.PptxDocument,
  status : String,
  selected_shape_id : Int32?,
) -> Model {
  let next = {
    ..model,
    document: Some(document),
    selected_shape_id,
    dirty: true,
    edit_open: false,
    edit_draft: "",
    drag: None,
    undo: push_bounded(model.undo, snapshot),
    redo: [],
    status,
    error: None,
  }
  revision_with(next, document)
}

///|
fn clamp_selected_slide(
  document : @engine.PptxDocument,
  index : Int32,
) -> Int32 {
  if index < 0 {
    0
  } else if index >= document.slide_count() {
    document.slide_count() - 1
  } else {
    index
  }
}

///|
fn valid_shape_id(
  document : @engine.PptxDocument,
  slide_index : Int32,
  shape_id : Int32?,
) -> Int32? {
  match shape_id {
    None => None
    Some(id) => {
      let slide = document.slide_at(slide_index) catch { _ => return None }
      match find_shape(slide, id) {
        Some(_) => Some(id)
        None => None
      }
    }
  }
}

///|
fn Model::select_slide(self : Model, index : Int32) -> Model {
  let count = document_slide_count(self)
  if index < 0 || index >= count {
    invalid_state(
      self,
      "幻灯片索引超出范围",
      "slide index \{index} is out of range",
    )
  } else {
    {
      ..self,
      selected: index,
      selected_shape_id: None,
      edit_open: false,
      edit_draft: "",
      drag: None,
      status: "已选择第 \{(index + 1).to_string()} 页",
      error: None,
    }
  }
}

///|
fn Model::clear_selection(self : Model) -> Model {
  {
    ..self,
    selected_shape_id: None,
    status: "已清除形状选择",
    error: None,
  }
}

///|
fn start_edit_for(model : Model, preferred_id : Int32?) -> Model {
  match model.document {
    None =>
      invalid_state(model, "没有可编辑的演示", "document is not loaded")
    Some(document) => {
      let slide = document.slide_at(model.selected) catch {
        error =>
          return invalid_state(
            model,
            "无法定位当前页",
            error.to_string(),
          )
      }
      let target = match preferred_id {
        Some(id) => find_shape(slide, id)
        None => None
      }
      let target = match target {
        Some(shape) if shape_is_text(shape) => Some(shape)
        _ => {
          let mut found : @engine.MoShape? = None
          for shape in slide.shapes {
            if shape_is_text(shape) {
              found = Some(shape)
              break
            }
          }
          found
        }
      }
      match target {
        Some(shape) =>
          {
            ..model,
            selected_shape_id: Some(shape.id),
            edit_open: true,
            edit_draft: shape.plain_text(),
            editing_shape_id: shape.id,
            status: "正在编辑形状 #\{shape.id.to_string()}",
            error: None,
          }
        None =>
          invalid_state(
            model, "当前页没有可编辑文本", "no text shape on selected slide",
          )
      }
    }
  }
}

///|
fn Model::start_text_edit_selected(self : Model) -> Model {
  start_edit_for(self, self.selected_shape_id)
}

///|
fn Model::start_title_edit_compat(self : Model) -> Model {
  start_edit_for(self, self.selected_shape_id)
}

///|
fn Model::cancel_text_edit(self : Model) -> Model {
  if !self.edit_open {
    return self
  }
  {
    ..self,
    edit_open: false,
    edit_draft: "",
    status: "已取消文本编辑",
    error: None,
  }
}

///|
fn Model::commit_text(self : Model) -> Model {
  if !self.edit_open {
    return self
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let shape_id = self.editing_shape_id
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let edited = document.edit_text(self.selected, shape_id, self.edit_draft) catch {
    error => return invalid_state(self, "文本修改失败", error.to_string())
  }
  let status = "文本已修改（未保存）"
  let committed = commit_document(
    self,
    snapshot,
    edited,
    status,
    Some(shape_id),
  )
  { ..committed, edit_open: false, edit_draft: "", }
}

///|
fn round_emu(value : Double) -> Int64 {
  let rounded = if value >= 0.0 { value + 0.5 } else { value - 0.5 }
  rounded.to_int64()
}

///|
fn clamp_i64(value : Int64, minimum : Int64, maximum : Int64) -> Int64 {
  if value < minimum {
    minimum
  } else if value > maximum {
    maximum
  } else {
    value
  }
}

///|
pub fn move_frame(
  initial : @engine.MoFrame,
  dx_emu : Int64,
  dy_emu : Int64,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
) -> @engine.MoFrame {
  let max_x = (slide_width_emu - initial.cx_emu).max(0L)
  let max_y = (slide_height_emu - initial.cy_emu).max(0L)
  {
    ..initial,
    x_emu: clamp_i64(initial.x_emu + dx_emu, 0L, max_x),
    y_emu: clamp_i64(initial.y_emu + dy_emu, 0L, max_y),
  }
}

///|
/// Resize math for the eight handles. The selected edge moves, the opposite
/// edge stays fixed, and the minimum size is enforced. Corner drags preserve
/// the initial aspect ratio when `preserve_aspect` is true.
pub fn resize_frame(
  initial : @engine.MoFrame,
  handle : @renderer.MoHandle,
  dx_emu : Int64,
  dy_emu : Int64,
  min_width_emu : Int64,
  min_height_emu : Int64,
  preserve_aspect : Bool,
) -> @engine.MoFrame {
  let mut x1 = initial.x_emu
  let mut y1 = initial.y_emu
  let mut x2 = initial.x_emu + initial.cx_emu
  let mut y2 = initial.y_emu + initial.cy_emu
  match handle {
    TopLeft => {
      x1 = x1 + dx_emu
      y1 = y1 + dy_emu
    }
    Top => y1 = y1 + dy_emu
    TopRight => {
      x2 = x2 + dx_emu
      y1 = y1 + dy_emu
    }
    Right => x2 = x2 + dx_emu
    BottomRight => {
      x2 = x2 + dx_emu
      y2 = y2 + dy_emu
    }
    Bottom => y2 = y2 + dy_emu
    BottomLeft => {
      x1 = x1 + dx_emu
      y2 = y2 + dy_emu
    }
    Left => x1 = x1 + dx_emu
  }
  let mut width = (x2 - x1).max(min_width_emu)
  let mut height = (y2 - y1).max(min_height_emu)
  if preserve_aspect && initial.cx_emu > 0L && initial.cy_emu > 0L {
    match handle {
      TopLeft | TopRight | BottomLeft | BottomRight => {
        let ratio = initial.cy_emu.to_double() / initial.cx_emu.to_double()
        let width_change = if width > initial.cx_emu {
          width - initial.cx_emu
        } else {
          initial.cx_emu - width
        }
        let height_change = if height > initial.cy_emu {
          height - initial.cy_emu
        } else {
          initial.cy_emu - height
        }
        if width_change >= height_change {
          height = (width.to_double() * ratio).to_int64()
        } else {
          width = (height.to_double() / ratio).to_int64()
        }
        width = width.max(min_width_emu)
        height = height.max(min_height_emu)
      }
      _ => ()
    }
  }
  match handle {
    TopLeft | BottomLeft | Left => x1 = x2 - width
    _ => x2 = x1 + width
  }
  match handle {
    TopLeft | TopRight | Top => y1 = y2 - height
    _ => y2 = y1 + height
  }
  {
    ..initial,
    x_emu: x1,
    y_emu: y1,
    cx_emu: (x2 - x1).max(0L),
    cy_emu: (y2 - y1).max(0L),
  }
}

///|
fn clamp_frame_to_slide(
  frame : @engine.MoFrame,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
) -> @engine.MoFrame {
  let width = if frame.cx_emu < 1L {
    1L
  } else if frame.cx_emu > slide_width_emu {
    slide_width_emu
  } else {
    frame.cx_emu
  }
  let height = if frame.cy_emu < 0L {
    0L
  } else if frame.cy_emu > slide_height_emu {
    slide_height_emu
  } else {
    frame.cy_emu
  }
  {
    ..frame,
    x_emu: clamp_i64(frame.x_emu, 0L, (slide_width_emu - width).max(0L)),
    y_emu: clamp_i64(frame.y_emu, 0L, (slide_height_emu - height).max(0L)),
    cx_emu: width,
    cy_emu: height,
  }
}

///|
fn canvas_page(model : Model, input : CanvasPointerInput) -> @core.Rect {
  let frame = @core.Rect::new(
    x=0.0,
    y=0.0,
    width=input.width.max(1.0),
    height=input.height.max(1.0),
  )
  match model.document {
    Some(document) =>
      @renderer.slide_rect(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
      )
    None => frame
  }
}

///|
fn canvas_scale(model : Model, input : CanvasPointerInput) -> Double {
  let frame = @core.Rect::new(
    x=0.0,
    y=0.0,
    width=input.width.max(1.0),
    height=input.height.max(1.0),
  )
  match model.document {
    Some(document) =>
      @renderer.fit_scale(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
        28.0,
      )
    None => 1.0
  }
}

///|
fn begin_drag(
  model : Model,
  kind : DragKind,
  handle : @renderer.MoHandle?,
  shape_id : Int32,
  input : CanvasPointerInput,
) -> Model {
  let document = match model.document {
    None => return model
    Some(document) => document
  }
  let slide = document.slide_at(model.selected) catch {
    error =>
      return invalid_state(model, "无法开始拖动", error.to_string())
  }
  let shape = match find_shape(slide, shape_id) {
    Some(shape) => shape
    None => return model
  }
  let snapshot = document.save() catch {
    error =>
      return invalid_state(model, "撤销快照失败", error.to_string())
  }
  {
    ..model,
    selected_shape_id: Some(shape_id),
    drag: Some({
      kind,
      handle,
      shape_id,
      start_x: input.x,
      start_y: input.y,
      initial_frame: shape.frame,
      snapshot,
      pushed: false,
    }),
    status: match kind {
      MoveDrag => "拖动移动形状"
      ResizeDrag => "拖动缩放形状"
    },
    error: None,
  }
}

///|
fn Model::pointer_down(self : Model, input : CanvasPointerInput) -> Model {
  let model = if self.edit_open { self.commit_text() } else { self }
  let document = match model.document {
    None => return model
    Some(document) => document
  }
  let slide = document.slide_at(model.selected) catch {
    error =>
      return invalid_state(model, "无法定位当前页", error.to_string())
  }
  let page = canvas_page(model, input)
  let scale = canvas_scale(model, input)
  match model.selected_shape() {
    Some(shape) =>
      match
        @renderer.hit_test_handle(
          shape,
          input.x,
          input.y,
          scale,
          page.origin.x,
          page.origin.y,
        ) {
        Some(handle) =>
          begin_drag(model, ResizeDrag, Some(handle), shape.id, input)
        None =>
          match
            @renderer.hit_test_shape(
              slide,
              input.x,
              input.y,
              scale,
              page.origin.x,
              page.origin.y,
            ) {
            Some(shape_id) => begin_drag(model, MoveDrag, None, shape_id, input)
            None =>
              {
                ..model,
                selected_shape_id: None,
                drag: None,
                status: "已清除形状选择",
                error: None,
              }
          }
      }
    None =>
      match
        @renderer.hit_test_shape(
          slide,
          input.x,
          input.y,
          scale,
          page.origin.x,
          page.origin.y,
        ) {
        Some(shape_id) => begin_drag(model, MoveDrag, None, shape_id, input)
        None =>
          {
            ..model,
            selected_shape_id: None,
            drag: None,
            status: "已清除形状选择",
            error: None,
          }
      }
  }
}

///|
fn Model::apply_drag(self : Model, input : CanvasPointerInput) -> Model {
  let drag = match self.drag {
    None => return self
    Some(drag) => drag
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let scale = canvas_scale(self, input)
  if scale <= 0.0 {
    return self
  }
  let dx = round_emu((input.x - drag.start_x) / scale)
  let dy = round_emu((input.y - drag.start_y) / scale)
  let slide = document.slide_at(self.selected) catch {
    error => return invalid_state(self, "无法拖动", error.to_string())
  }
  let shape = match find_shape(slide, drag.shape_id) {
    Some(shape) => shape
    None => return self
  }
  let frame = match drag.kind {
    MoveDrag =>
      move_frame(
        drag.initial_frame,
        dx,
        dy,
        document.slide_width_emu(),
        document.slide_height_emu(),
      )
    ResizeDrag => {
      let handle = match drag.handle {
        Some(handle) => handle
        None => return self
      }
      let min_width = 127000L
      let min_height = if shape.kind == @engine.Line { 0L } else { 127000L }
      let resized = resize_frame(
        drag.initial_frame,
        handle,
        dx,
        dy,
        min_width,
        min_height,
        shape.kind == @engine.Image,
      )
      clamp_frame_to_slide(
        resized,
        document.slide_width_emu(),
        document.slide_height_emu(),
      )
    }
  }
  if frame == drag.initial_frame {
    return self
  }
  let updated = document.set_shape_frame(self.selected, drag.shape_id, frame) catch {
    error => return invalid_state(self, "拖动失败", error.to_string())
  }
  let pushed = drag.pushed || frame != drag.initial_frame
  let undo = if drag.pushed {
    self.undo
  } else {
    push_bounded(self.undo, drag.snapshot)
  }
  let next = {
    ..self,
    document: Some(updated),
    dirty: true,
    undo,
    redo: [],
    drag: Some({ ..drag, pushed, }),
    status: match drag.kind {
      MoveDrag => "正在移动形状（未保存）"
      ResizeDrag => "正在缩放形状（未保存）"
    },
    error: None,
  }
  revision_with(next, updated)
}

///|
fn Model::pointer_up(self : Model, input : CanvasPointerInput) -> Model {
  let _ = input
  match self.drag {
    None => self
    Some(drag) => {
      let status = if drag.pushed {
        match drag.kind {
          MoveDrag => "形状已移动（未保存）"
          ResizeDrag => "形状已缩放（未保存）"
        }
      } else {
        "已选择形状"
      }
      { ..self, drag: None, status, error: None, }
    }
  }
}

///|
fn Model::pointer(self : Model, input : CanvasPointerInput) -> Model {
  match input.phase {
    @core.PointerPhase::Down => self.pointer_down(input)
    @core.PointerPhase::Move => self.apply_drag(input)
    @core.PointerPhase::Up | @core.PointerPhase::Cancel =>
      self.pointer_up(input)
    @core.PointerPhase::Exit => self
  }
}

///|
fn Model::nudge(self : Model, dx : Int64, dy : Int64) -> Model {
  if self.edit_open {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let slide = document.slide_at(self.selected) catch {
    error => return invalid_state(self, "无法移动形状", error.to_string())
  }
  let shape = match find_shape(slide, shape_id) {
    Some(shape) => shape
    None => return self
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let frame = move_frame(
    shape.frame,
    dx,
    dy,
    document.slide_width_emu(),
    document.slide_height_emu(),
  )
  let updated = document.set_shape_frame(self.selected, shape_id, frame) catch {
    error => return invalid_state(self, "移动形状失败", error.to_string())
  }
  commit_document(
    self,
    snapshot,
    updated,
    "形状已移动（未保存）",
    Some(shape_id),
  )
}

///|
fn Model::delete_selected(self : Model) -> Model {
  if self.edit_open {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.delete_shape(self.selected, shape_id) catch {
    error => return invalid_state(self, "删除形状失败", error.to_string())
  }
  commit_document(
    self,
    snapshot,
    updated,
    "形状已删除（未保存）",
    None,
  )
}

///|
fn Model::duplicate_selected(self : Model) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.duplicate_shape(self.selected, shape_id) catch {
    error => return invalid_state(self, "复制形状失败", error.to_string())
  }
  let (updated, new_id) = result
  commit_document(
    self,
    snapshot,
    updated,
    "形状已复制（未保存）",
    Some(new_id),
  )
}

///|
fn Model::change_z(self : Model, forward : Bool) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let slide = document.slide_at(self.selected) catch {
    error => return invalid_state(self, "无法调整层级", error.to_string())
  }
  let shape = match find_shape(slide, shape_id) {
    Some(shape) => shape
    None => return self
  }
  let target = if forward { shape.z + 1 } else { shape.z - 1 }
  if target < 0 || target >= slide.shapes.length() {
    return {
      ..self,
      status: if forward {
        "已在最前层"
      } else {
        "已在最后层"
      },
      error: None,
    }
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.move_shape_to_index(self.selected, shape_id, target) catch {
    error => return invalid_state(self, "调整层级失败", error.to_string())
  }
  commit_document(
    self,
    snapshot,
    updated,
    if forward {
      "形状已前移（未保存）"
    } else {
      "形状已后移（未保存）"
    },
    Some(shape_id),
  )
}

///|
fn Model::apply_format(
  self : Model,
  format : @engine.MoRunFormat,
  status : String,
) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.format_shape(self.selected, shape_id, format) catch {
    error =>
      return invalid_state(self, "文本格式修改失败", error.to_string())
  }
  commit_document(self, snapshot, updated, status, Some(shape_id))
}

///|
fn Model::toggle_bold(self : Model) -> Model {
  let bold = match self.selected_shape() {
    Some(shape) =>
      match first_run(shape) {
        Some(run) => !run.bold
        None => true
      }
    None => true
  }
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), bold: Some(bold), },
    if bold {
      "已设为粗体（未保存）"
    } else {
      "已取消粗体（未保存）"
    },
  )
}

///|
fn Model::toggle_italic(self : Model) -> Model {
  let italic = match self.selected_shape() {
    Some(shape) =>
      match first_run(shape) {
        Some(run) => !run.italic
        None => true
      }
    None => true
  }
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), italic: Some(italic), },
    if italic {
      "已设为斜体（未保存）"
    } else {
      "已取消斜体（未保存）"
    },
  )
}

///|
fn Model::change_font_size(self : Model, delta : Double) -> Model {
  let current = match self.selected_shape() {
    Some(shape) =>
      match first_run(shape) {
        Some(run) => run.font_size_pt
        None => 18.0
      }
    None => 18.0
  }
  let next = (current + delta).clamp(min=6.0, max=96.0)
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), font_size_pt: Some(next), },
    "字号已修改（未保存）",
  )
}

///|
fn color_preset(index : Int32) -> @engine.MoColor {
  match index {
    1 => @engine.MoColor::new(0.78, 0.13, 0.18)
    2 => @engine.MoColor::new(0.05, 0.38, 0.78)
    3 => @engine.MoColor::new(0.05, 0.55, 0.34)
    _ => @engine.MoColor::new(0.12, 0.16, 0.22)
  }
}

///|
fn Model::set_text_color(self : Model, preset : Int32) -> Model {
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), color: Some(color_preset(preset)), },
    "文字颜色已修改（未保存）",
  )
}

///|
fn Model::set_alignment(self : Model, align : @engine.MoAlign) -> Model {
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), align: Some(align), },
    "段落对齐已修改（未保存）",
  )
}

///|
fn Model::insert_shape(self : Model, kind : @engine.MoInsertKind) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let width = document.slide_width_emu()
  let height = document.slide_height_emu()
  let frame = match kind {
    @engine.InsertTextBox =>
      {
        ..@engine.MoFrame::empty(),
        x_emu: width / 10L,
        y_emu: height / 10L,
        cx_emu: width * 6L / 10L,
        cy_emu: height * 15L / 100L,
      }
    @engine.InsertRectangle | @engine.InsertEllipse =>
      {
        ..@engine.MoFrame::empty(),
        x_emu: width * 35L / 100L,
        y_emu: height * 30L / 100L,
        cx_emu: width * 30L / 100L,
        cy_emu: height * 30L / 100L,
      }
    @engine.InsertLine =>
      {
        ..@engine.MoFrame::empty(),
        x_emu: width * 20L / 100L,
        y_emu: height / 2L,
        cx_emu: width * 60L / 100L,
        cy_emu: 0L,
      }
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.insert_shape(
    self.selected,
    kind,
    frame,
    "双击编辑文本",
  ) catch {
    error => return invalid_state(self, "插入形状失败", error.to_string())
  }
  let (updated, new_id) = result
  commit_document(
    self,
    snapshot,
    updated,
    "已插入形状（未保存）",
    Some(new_id),
  )
}

///|
fn Model::add_slide(self : Model) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.add_blank_slide() catch {
    error =>
      return invalid_state(self, "添加幻灯片失败", error.to_string())
  }
  let (updated, index) = result
  let next = commit_document(
    self,
    snapshot,
    updated,
    "已添加空白幻灯片",
    None,
  )
  { ..next, selected: index, }
}

///|
fn Model::duplicate_slide(self : Model) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.duplicate_slide(self.selected) catch {
    error =>
      return invalid_state(self, "复制幻灯片失败", error.to_string())
  }
  let (updated, index) = result
  let next = commit_document(
    self,
    snapshot,
    updated,
    "已复制幻灯片",
    None,
  )
  { ..next, selected: index, }
}

///|
fn Model::delete_slide(self : Model) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  if document.slide_count() <= 1 {
    return invalid_state(
      self, "不能删除最后一页", "cannot remove the last slide",
    )
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.remove_slide(self.selected) catch {
    error =>
      return invalid_state(self, "删除幻灯片失败", error.to_string())
  }
  let next = commit_document(
    self,
    snapshot,
    updated,
    "已删除幻灯片",
    None,
  )
  let selected = clamp_selected_slide(updated, self.selected)
  { ..next, selected, }
}

///|
fn Model::move_slide(self : Model, delta : Int32) -> Model {
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let target = self.selected + delta
  if target < 0 || target >= document.slide_count() {
    return {
      ..self,
      status: if delta < 0 {
        "已是第一页"
      } else {
        "已是最后一页"
      },
      error: None,
    }
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.move_slide(self.selected, target) catch {
    error =>
      return invalid_state(self, "移动幻灯片失败", error.to_string())
  }
  let next = commit_document(
    self,
    snapshot,
    updated,
    "幻灯片顺序已调整",
    None,
  )
  { ..next, selected: target, }
}

///|
fn Model::undo_command(self : Model) -> Model {
  let stack = self.undo.copy()
  match stack.pop() {
    None => { ..self, status: "没有可撤销的操作", error: None, }
    Some(snapshot) => {
      let restored = @engine.PptxDocument::load(snapshot) catch {
        error => return invalid_state(self, "撤销失败", error.to_string())
      }
      let current = match self.document {
        Some(document) =>
          document.save() catch {
            error =>
              return invalid_state(self, "撤销失败", error.to_string())
          }
        None => FixedArray::make(0, b'\x00')
      }
      let selected = clamp_selected_slide(restored, self.selected)
      let next = {
        ..self,
        document: Some(restored),
        selected,
        selected_shape_id: valid_shape_id(
          restored,
          selected,
          self.selected_shape_id,
        ),
        dirty: true,
        edit_open: false,
        edit_draft: "",
        drag: None,
        undo: stack,
        redo: push_bounded(self.redo, current),
        status: "已撤销（未保存）",
        error: None,
      }
      revision_with(next, restored)
    }
  }
}

///|
fn Model::redo_command(self : Model) -> Model {
  let stack = self.redo.copy()
  match stack.pop() {
    None => { ..self, status: "没有可重做的操作", error: None, }
    Some(snapshot) => {
      let restored = @engine.PptxDocument::load(snapshot) catch {
        error => return invalid_state(self, "重做失败", error.to_string())
      }
      let current = match self.document {
        Some(document) =>
          document.save() catch {
            error =>
              return invalid_state(self, "重做失败", error.to_string())
          }
        None => FixedArray::make(0, b'\x00')
      }
      let selected = clamp_selected_slide(restored, self.selected)
      let next = {
        ..self,
        document: Some(restored),
        selected,
        selected_shape_id: valid_shape_id(
          restored,
          selected,
          self.selected_shape_id,
        ),
        dirty: true,
        edit_open: false,
        edit_draft: "",
        drag: None,
        undo: push_bounded(self.undo, current),
        redo: stack,
        status: "已重做（未保存）",
        error: None,
      }
      revision_with(next, restored)
    }
  }
}

///|
fn Model::keyboard(self : Model, key : CanvasKeyInput) -> Model {
  if !key.pressed {
    return self
  }
  let command = key.control || key.meta
  if command && (key.key == "z" || key.key == "Z") {
    return if key.shift { self.redo_command() } else { self.undo_command() }
  }
  if command && (key.key == "y" || key.key == "Y") {
    return self.redo_command()
  }
  if command && (key.key == "d" || key.key == "D") {
    return self.duplicate_selected()
  }
  if self.edit_open {
    if key.key == "Escape" {
      return self.cancel_text_edit()
    }
    return self
  }
  match key.key {
    "Delete" | "Backspace" => self.delete_selected()
    "Escape" =>
      {
        ..self,
        selected_shape_id: None,
        status: "已清除形状选择",
        error: None,
      }
    "Enter" => self.start_text_edit_selected()
    "ArrowLeft" => self.nudge(if key.shift { -635000L } else { -127000L }, 0L)
    "ArrowRight" => self.nudge(if key.shift { 635000L } else { 127000L }, 0L)
    "ArrowUp" => self.nudge(0L, if key.shift { -635000L } else { -127000L })
    "ArrowDown" => self.nudge(0L, if key.shift { 635000L } else { 127000L })
    _ => self
  }
}

///|
fn save_document(
  model : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  match model.document {
    None =>
      invalid_state(model, "没有可保存的演示", "document is not loaded")
    Some(document) => {
      let bytes = document.save() catch {
        error =>
          return invalid_state(model, "序列化失败", error.to_string())
      }
      let path = if model.save_path == "" {
        default_save_path()
      } else {
        model.save_path
      }
      match save(path, bytes) {
        Ok(_) =>
          {
            ..model,
            dirty: false,
            source_path: if model.source_path == "" {
              path
            } else {
              model.source_path
            },
            save_path: path,
            status: "已保存到 " + path,
            error: None,
          }
        Err(message) => invalid_state(model, "保存失败", message)
      }
    }
  }
}

///|
pub fn update_with_save(
  model : Model,
  message : Msg,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  match message {
    LoadDemo => model.load_demo()
    LoadBytes(bytes) => model.load_initial_bytes(bytes, "")
    SelectSlide(index) => model.select_slide(index)
    CanvasPointer(input) => model.pointer(input)
    CanvasKey(input) => model.keyboard(input)
    ClearSelection => model.clear_selection()
    DeleteSelected => model.delete_selected()
    NudgeSelected(dx, dy) => model.nudge(dx, dy)
    DuplicateShape => model.duplicate_selected()
    BringForward => model.change_z(true)
    SendBackward => model.change_z(false)
    StartTitleEdit => model.start_title_edit_compat()
    StartTextEditSelected => model.start_text_edit_selected()
    TextDraftChanged(text) => { ..model, edit_draft: text, }
    TitleDraftChanged(text) => { ..model, edit_draft: text, }
    CommitTitle => model.commit_text()
    CommitText => model.commit_text()
    CancelTitleEdit => model.cancel_text_edit()
    CancelTextEdit => model.cancel_text_edit()
    ToggleBold => model.toggle_bold()
    ToggleItalic => model.toggle_italic()
    ChangeFontSize(delta) => model.change_font_size(delta)
    SetTextColor(preset) => model.set_text_color(preset)
    SetAlignment(align) => model.set_alignment(align)
    InsertShape(kind) => model.insert_shape(kind)
    AddSlide => model.add_slide()
    DuplicateSlide => model.duplicate_slide()
    DeleteSlide => model.delete_slide()
    MoveSlideUp => model.move_slide(-1)
    MoveSlideDown => model.move_slide(1)
    Undo => model.undo_command()
    Redo => model.redo_command()
    Save => save_document(model, save)
  }
}

///|
pub fn update(model : Model, message : Msg) -> Model {
  update_with_save(model, message, (_path, _bytes) => {
    Err("当前程序没有配置文件写入器")
  })
}

///|
fn action_button(
  label : String,
  message : Msg,
  width : Double,
  enabled~ : Bool = true,
  variant~ : @views.ButtonVariant = @views.ButtonVariant::Outline,
) -> @moui.View[Msg] {
  @views.button(label, on_click=message, variant~, width~, height=32.0).disabled(
    disabled=!enabled,
  )
}

///|
fn title_bar(model : Model, width : Double) -> @moui.View[Msg] {
  let dirty_label = if model.dirty { "● 未保存" } else { "● 已保存" }
  @views.container(
    @views.row(
      [
        @views.row(
          [
            @views.text(
              "MoSlide",
              role=@views.TextRole::Title,
              width=88.0,
              height=30.0,
              align=@core.TextAlign::TextStart,
            ).foreground(@core.Color::white()),
            @views.text(
              document_label(model),
              role=@views.TextRole::Body,
              width=if width > 560.0 { width - 360.0 } else { 240.0 },
              height=28.0,
              align=@core.TextAlign::TextStart,
              ellipsis=true,
            ).foreground(@core.Color::rgba(r=0.78, g=0.84, b=0.94)),
          ],
          spacing=10.0,
          align=@views.CrossAlign::Center,
        ),
        @views.text(
          dirty_label,
          role=@views.TextRole::Caption,
          width=84.0,
          height=24.0,
          align=@core.TextAlign::TextEnd,
        ).foreground(
          if model.dirty {
            @core.Color::rgba(r=1.0, g=0.77, b=0.38)
          } else {
            @core.Color::rgba(r=0.62, g=0.82, b=0.72)
          },
        ),
      ],
      justify=@views.MainAlign::Between,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=46.0,
    background=@core.Color::rgba(r=0.08, g=0.12, b=0.19),
    padding=12.0,
  )
}

///|
fn toolbar(model : Model, width : Double) -> @moui.View[Msg] {
  let has_shape = model.selected_shape_id is Some(_)
  let can_slide_up = model.selected > 0
  let can_slide_down = model.selected + 1 < document_slide_count(model)
  @views.container(
    @views.toolbar(
      [
        action_button("打开演示", LoadDemo, 78.0),
        action_button("编辑文本", StartTextEditSelected, 78.0),
        action_button(
          "保存",
          Save,
          54.0,
          variant=@views.ButtonVariant::Primary,
        ),
        action_button("撤销", Undo, 50.0),
        action_button("重做", Redo, 50.0),
        action_button("复制", DuplicateShape, 50.0, enabled=has_shape),
        action_button("前移", BringForward, 50.0, enabled=has_shape),
        action_button("后移", SendBackward, 50.0, enabled=has_shape),
        action_button("文本框", InsertShape(@engine.InsertTextBox), 62.0),
        action_button("矩形", InsertShape(@engine.InsertRectangle), 50.0),
        action_button("椭圆", InsertShape(@engine.InsertEllipse), 50.0),
        action_button("线条", InsertShape(@engine.InsertLine), 50.0),
        action_button("加页", AddSlide, 50.0),
        action_button("复页", DuplicateSlide, 50.0),
        action_button("删页", DeleteSlide, 50.0),
        action_button("上移", MoveSlideUp, 50.0, enabled=can_slide_up),
        action_button("下移", MoveSlideDown, 50.0, enabled=can_slide_down),
      ],
      width=if width > 24.0 { width - 24.0 } else { width },
      height=40.0,
    ),
    width~,
    height=50.0,
    background=@core.Color::rgba(r=0.97, g=0.98, b=0.99),
    padding=8.0,
  )
}

///|
fn format_bar(model : Model, width : Double) -> @moui.View[Msg] {
  let text_shape = match model.selected_shape() {
    Some(shape) => shape_is_text(shape)
    None => false
  }
  let label = match model.selected_shape() {
    Some(shape) =>
      "#\{shape.id.to_string()} " +
      shape.plain_text().replace_all(old="\n", new=" ")
    None => "未选择形状"
  }
  @views.container(
    @views.row(
      [
        @views.text(
          "格式",
          role=@views.TextRole::Overline,
          width=34.0,
          height=28.0,
          align=@core.TextAlign::TextStart,
        ),
        action_button("B", ToggleBold, 34.0, enabled=text_shape),
        action_button("I", ToggleItalic, 34.0, enabled=text_shape),
        action_button("-", ChangeFontSize(-2.0), 34.0, enabled=text_shape),
        action_button("+", ChangeFontSize(2.0), 34.0, enabled=text_shape),
        action_button("黑", SetTextColor(0), 34.0, enabled=text_shape),
        action_button("红", SetTextColor(1), 34.0, enabled=text_shape),
        action_button("蓝", SetTextColor(2), 34.0, enabled=text_shape),
        action_button("绿", SetTextColor(3), 34.0, enabled=text_shape),
        action_button(
          "左",
          SetAlignment(@engine.Left),
          34.0,
          enabled=text_shape,
        ),
        action_button(
          "中",
          SetAlignment(@engine.Center),
          34.0,
          enabled=text_shape,
        ),
        action_button(
          "右",
          SetAlignment(@engine.Right),
          34.0,
          enabled=text_shape,
        ),
        @views.text(
          label,
          role=@views.TextRole::Caption,
          width=if width > 640.0 { width - 430.0 } else { 180.0 },
          height=26.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ),
      ],
      spacing=5.0,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=44.0,
    background=@core.Color::rgba(r=1.0, g=0.98, b=0.92),
    padding=6.0,
  )
}

///|
fn slide_thumbnail(model : Model, index : Int32) -> @moui.View[Msg] {
  let slide = model.thumbnail_slide(index)
  let draw : (@views.PaintContext, @core.Rect) -> Unit = (ctx, frame) => {
    match slide {
      Some(slide) =>
        match model.document {
          Some(document) =>
            @renderer.draw_thumbnail(
              ctx,
              slide,
              document.slide_width_emu(),
              document.slide_height_emu(),
              frame,
            )
          None => ()
        }
      None => ()
    }
  }
  @views.canvas(
    measure=constraints => {
      constraints.constrain(@core.Size::new(width=184.0, height=100.0))
    },
    draw~,
    semantics_label="幻灯片缩略图",
  ).on_tap(SelectSlide(index))
}

///|
fn slide_list(model : Model) -> @moui.View[Msg] {
  let entries : Array[@moui.View[Msg]] = []
  let count = document_slide_count(model)
  for index in 0..<count {
    let slide = match model.thumbnail_slide(index) {
      Some(value) => value
      None => continue
    }
    let label = "\{(index + 1).to_string()}. " + slide_title(slide, index)
    entries.push(
      @views.container(
        @views.column(
          [
            slide_thumbnail(model, index),
            @views.text(
              label,
              role=@views.TextRole::Caption,
              width=184.0,
              height=22.0,
              align=@core.TextAlign::TextStart,
              ellipsis=true,
            ),
          ],
          spacing=4.0,
          align=@views.CrossAlign::Start,
        ),
        width=192.0,
        height=134.0,
        background=if index == model.selected {
          @core.Color::rgba(r=0.82, g=0.90, b=0.99)
        } else {
          @core.Color::rgba(r=0.93, g=0.95, b=0.98)
        },
        padding=4.0,
      ).on_tap(SelectSlide(index)),
    )
  }
  @views.container(
    @views.column(
      [
        @views.text(
          "幻灯片",
          role=@views.TextRole::Overline,
          width=184.0,
          height=22.0,
          align=@core.TextAlign::TextStart,
        ),
        ..entries,
      ],
      spacing=6.0,
      align=@views.CrossAlign::Stretch,
    ),
    width=208.0,
    background=@core.Color::rgba(r=0.91, g=0.94, b=0.97),
    padding=8.0,
  )
}

///|
fn draw_blank_canvas(ctx : @views.PaintContext, frame : @core.Rect) -> Unit {
  @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.86, g=0.89, b=0.93))
}

///|
fn draw_current_slide(
  ctx : @views.PaintContext,
  model : Model,
  frame : @core.Rect,
) -> Unit {
  draw_blank_canvas(ctx, frame)
  match model.document {
    Some(document) => {
      let slide = document.slide_at(model.selected) catch { _ => return () }
      @renderer.draw_slide(
        ctx,
        slide,
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
      )
      match model.selected_shape() {
        Some(shape) => {
          let page = @renderer.slide_rect(
            document.slide_width_emu(),
            document.slide_height_emu(),
            frame,
          )
          let scale = @renderer.fit_scale(
            document.slide_width_emu(),
            document.slide_height_emu(),
            frame,
            28.0,
          )
          @renderer.draw_selection(
            ctx,
            shape,
            scale,
            page.origin.x,
            page.origin.y,
          )
        }
        None => ()
      }
    }
    None => ()
  }
}

///|
fn pointer_message(event : @core.PointerEvent, frame : @core.Rect) -> Msg {
  CanvasPointer({
    x: event.position.x - frame.origin.x,
    y: event.position.y - frame.origin.y,
    width: frame.size.width,
    height: frame.size.height,
    phase: event.phase,
    shift: event.modifiers.shift,
  })
}

///|
fn key_message(event : @core.KeyboardEvent) -> Msg {
  CanvasKey({
    key: event.key,
    code: event.code,
    pressed: event.pressed,
    repeat: event.repeat,
    shift: event.modifiers.shift,
    control: event.modifiers.control,
    alt: event.modifiers.alt,
    meta: event.modifiers.meta,
  })
}

///|
fn canvas_surface(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let _ = width
  let _ = height
  @views.measured_canvas(
    measure=(constraints, _text_system) => {
      constraints.constrain(
        @core.Size::new(
          width=constraints.max.width,
          height=constraints.max.height,
        ),
      )
    },
    draw=(ctx, frame) => draw_current_slide(ctx, model, frame),
    semantics_label="MoSlide 幻灯片画布",
  )
  .on_pointer(pointer_message)
  .on_key(key_message)
  .on_double_tap(StartTextEditSelected)
}

///|
fn in_place_editor(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg]? {
  if !model.edit_open {
    return None
  }
  match model.document {
    None => None
    Some(document) => {
      let slide = document.slide_at(model.selected) catch { _ => return None }
      let shape = match find_shape(slide, model.editing_shape_id) {
        Some(shape) => shape
        None => return None
      }
      let frame = @core.Rect::new(
        x=0.0,
        y=0.0,
        width=width.max(1.0),
        height=height.max(1.0),
      )
      let page = @renderer.slide_rect(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
      )
      let scale = @renderer.fit_scale(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
        28.0,
      )
      let rect = @renderer.shape_px_rect(
        shape,
        scale,
        page.origin.x,
        page.origin.y,
      )
      let inset = 12.0
      let field_width = (rect.size.width - inset * 2.0).max(80.0)
      let field_height = (rect.size.height - inset * 2.0).max(38.0)
      Some(
        @views.text_field(
          model.edit_draft,
          on_input=text => TextDraftChanged(text),
          on_submit=Some(CommitText),
          on_cancel=CancelTextEdit,
          key="mooffice-inline-text-edit",
          placeholder="输入文本",
          variant=@views.TextFieldVariant::Outline,
          width=field_width,
          height=field_height,
        ).offset(dx=rect.origin.x + inset, dy=rect.origin.y + inset),
      )
    }
  }
}

///|
fn canvas_area(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [canvas_surface(model, width, height)]
  match in_place_editor(model, width, height) {
    Some(editor) => children.push(editor)
    None => ()
  }
  @views.expanded(@views.stack(children), weight=1.0)
}

///|
fn workspace(
  model : Model,
  canvas_width : Double,
  canvas_height : Double,
) -> @moui.View[Msg] {
  @views.row(
    [slide_list(model), canvas_area(model, canvas_width, canvas_height)],
    spacing=0.0,
    align=@views.CrossAlign::Stretch,
  )
}

///|
fn status_line(model : Model, width : Double) -> @moui.View[Msg] {
  let count = document_slide_count(model)
  let shape_label = match model.selected_shape() {
    Some(shape) =>
      "形状 #\{shape.id.to_string()} · \{shape_kind_label(shape.kind)}"
    None => "无形状选择"
  }
  let items : Array[String] = [
    "第 \{(model.selected + 1).to_string()}/\{count.to_string()} 页",
    if model.dirty {
      "未保存"
    } else {
      "已保存"
    },
    shape_label,
    "撤销 \{model.undo.length().to_string()} / 重做 \{model.redo.length().to_string()}",
    "缩放 \{(model.zoom * 100.0).to_int().to_string()}%",
  ]
  match model.error {
    Some(message) => items.push("错误：" + message)
    None => items.push(model.status)
  }
  @views.status_bar(items, width~, height=32.0)
}

///|
pub fn view(model : Model, viewport : @core.Size) -> @moui.View[Msg] {
  let width = viewport.width.max(720.0)
  let height = viewport.height.max(480.0)
  let canvas_width = (width - 208.0).max(480.0)
  let canvas_height = (height - 46.0 - 50.0 - 44.0 - 32.0).max(300.0)
  @views.container(
    @views.column(
      [
        title_bar(model, width),
        toolbar(model, width),
        format_bar(model, width),
        @views.expanded(
          workspace(model, canvas_width, canvas_height),
          weight=1.0,
        ),
        status_line(model, width),
      ],
      spacing=0.0,
      align=@views.CrossAlign::Stretch,
    ).frame(width~, height~),
    width~,
    height~,
    background=@core.Color::rgba(r=0.95, g=0.96, b=0.98),
    padding=0.0,
  )
}

///|
pub fn program_with_file(
  initial_path~ : String = "",
  initial_bytes~ : Bytes? = None,
  save~ : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> @moui.Program[Model, Msg] {
  let initial = Model::new(initial_path~, initial_bytes~)
  @moui.Program::new_with_environment(
    init=() => (initial, @moui.Effect::none()),
    update=(model, message) => {
      (update_with_save(model, message, save), @moui.Effect::none())
    },
    view=(model, environment) => view(model, environment.viewport_size()),
  )
}

///|
pub fn program() -> @moui.Program[Model, Msg] {
  program_with_file(initial_path="", initial_bytes=None, save=(_path, _bytes) => {
    Err("当前程序没有配置文件写入器")
  })
}
