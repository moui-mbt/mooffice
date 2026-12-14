///|
/// MoSlide M4 app layer: real table insert/edit plus typed animation metadata
/// and a paint-only preview. Everything here consumes MoOffice DTOs only; the
/// app never imports PPTX/pagelayout types or XML.

///|
fn m4_shape_by_id(
  slide : @engine.MoSlide,
  shape_id : Int32,
) -> @engine.MoShape? {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return Some(shape)
    }
  }
  None
}

///|
fn m4_table_context(model : Model) -> (Int32, @engine.MoTable, Int32, Int32)? {
  let shape = match model.selected_shape() {
    Some(shape) if shape.kind == @engine.Table => shape
    _ => return None
  }
  let table = match shape.table {
    Some(table) => table
    None => return None
  }
  let (row, col) = match model.selected_table_cell {
    Some(value) => value
    None => return None
  }
  Some((shape.id, table, row, col))
}

///|
fn m4_commit_selection(
  model : Model,
  snapshot : FixedArray[Byte],
  document : @engine.PptxDocument,
  status : String,
  cell : (Int32, Int32)?,
) -> Model {
  let next = {
    ..model,
    document: Some(document),
    dirty: true,
    cell_edit_open: false,
    cell_edit_draft: "",
    selected_table_cell: cell,
    drag: None,
    undo: push_bounded(model.undo, snapshot),
    redo: [],
    status,
    error: None,
  }
  sync_editor_context(revision_with(next, document))
}

///|
fn m4_capture(
  model : Model,
  document : @engine.PptxDocument,
) -> FixedArray[Byte]? {
  let _ = model
  Some(document.save()) catch {
    _ => None
  }
}

///|
fn Model::insert_table(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let width = document.slide_width_emu()
  let height = document.slide_height_emu()
  let table_width = width * 46L / 100L
  let table_height = height * 34L / 100L
  let frame : @engine.MoFrame = {
    x_emu: (width - table_width) / 2L,
    y_emu: (height - table_height) / 2L,
    cx_emu: table_width,
    cy_emu: table_height,
    rotation_deg: 0.0,
    flip_h: false,
    flip_v: false,
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let (updated, table_id) = document.insert_table(self.selected, 3, 3, frame) catch {
    error => return invalid_state(self, "插入表格失败", error.to_string())
  }
  let committed = m4_commit_selection(
    self,
    snapshot,
    updated,
    "已插入 3×3 表格（未保存）",
    Some((0, 0)),
  )
  {
    ..committed,
    selected_shape_id: Some(table_id),
    table_inspector_open: true,
    status: "已插入 3×3 表格并选中 #" +
    table_id.to_string() +
    "（未保存）",
  }
}

///|
fn Model::toggle_table_inspector(self : Model) -> Model {
  { ..self, table_inspector_open: !self.table_inspector_open, }
}

///|
fn Model::toggle_animation_inspector(self : Model) -> Model {
  { ..self, animation_inspector_open: !self.animation_inspector_open, }
}

///|
fn Model::select_table_cell(self : Model, row : Int32, col : Int32) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let shape = match self.selected_shape() {
    Some(shape) if shape.kind == @engine.Table => shape
    _ =>
      return invalid_state(self, "没有选中的表格", "no table selected")
  }
  let table = match shape.table {
    Some(table) => table
    None =>
      return invalid_state(self, "表格数据缺失", "table DTO is missing")
  }
  if row < 0 || row >= table.rows || col < 0 || col >= table.cols {
    return invalid_state(
      self,
      "单元格坐标超出范围",
      "cell (" + row.to_string() + "," + col.to_string() + ") is out of range",
    )
  }
  let cell = match table.cell_at(row, col) {
    Some(cell) => cell
    None =>
      return invalid_state(self, "表格单元格缺失", "cell is missing")
  }
  if cell.covered {
    return invalid_state(
      self,
      "合并覆盖单元格只读（M4 不提供合并/取消合并）",
      "covered cell is read-only: row " +
      row.to_string() +
      ", col " +
      col.to_string(),
    )
  }
  {
    ..self,
    selected_table_cell: Some((row, col)),
    cell_edit_open: false,
    cell_edit_draft: "",
    table_inspector_open: true,
    status: "已选择单元格 R" +
    (row + 1).to_string() +
    "C" +
    (col + 1).to_string() +
    "（双击或回车编辑）",
    error: None,
  }
}

///|
fn Model::start_table_cell_edit(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let shape = match self.selected_shape() {
    Some(shape) if shape.kind == @engine.Table => shape
    _ =>
      return invalid_state(self, "没有选中的表格", "no table selected")
  }
  let table = match shape.table {
    Some(table) => table
    None =>
      return invalid_state(self, "表格数据缺失", "table DTO is missing")
  }
  let (row, col) = match self.selected_table_cell {
    Some(value) => value
    None => (0, 0)
  }
  let cell = match table.cell_at(row, col) {
    Some(cell) => cell
    None =>
      return invalid_state(self, "表格单元格缺失", "cell is missing")
  }
  if cell.covered {
    return invalid_state(
      self, "合并覆盖单元格只读（M4 不提供合并/取消合并）", "covered cell cannot be edited",
    )
  }
  {
    ..self,
    selected_table_cell: Some((row, col)),
    cell_edit_open: true,
    cell_edit_draft: cell.text,
    cell_edit_shape_id: shape.id,
    cell_edit_row: row,
    cell_edit_col: col,
    table_inspector_open: true,
    status: "正在编辑单元格 R" +
    (row + 1).to_string() +
    "C" +
    (col + 1).to_string() +
    "（回车分段，提交写回 cell）",
    error: None,
  }
}

///|
fn m4_current_cell_text(model : Model) -> String? {
  let (_, table, row, col) = match m4_table_context(model) {
    Some(value) => value
    None => return None
  }
  match table.cell_at(row, col) {
    Some(cell) => Some(cell.text)
    None => None
  }
}

///|
fn Model::commit_table_cell(self : Model) -> Model {
  if !self.cell_edit_open {
    return self
  }
  let shape_id = self.cell_edit_shape_id
  let row = self.cell_edit_row
  let col = self.cell_edit_col
  let current = match m4_current_cell_text(self) {
    Some(text) => text
    None =>
      return invalid_state(self, "单元格已不存在", "cell is missing")
  }
  let normalized = self.cell_edit_draft
    .replace_all(old="\r\n", new="\n")
    .replace_all(old="\r", new="\n")
  if normalized == current {
    return {
      ..self,
      cell_edit_open: false,
      cell_edit_draft: "",
      status: "单元格文本未变化",
      error: None,
    }
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.edit_table_cell(
    self.selected,
    shape_id,
    row,
    col,
    normalized,
  ) catch {
    error =>
      return {
        ..self,
        status: "单元格写回失败",
        error: Some(error.to_string()),
      }
  }
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已提交单元格 R" + (row + 1).to_string() + "C" + (col + 1).to_string(),
    Some((row, col)),
  )
}

///|
fn Model::cancel_table_cell_edit(self : Model) -> Model {
  {
    ..self,
    cell_edit_open: false,
    cell_edit_draft: "",
    status: "已取消单元格编辑",
    error: None,
  }
}

///|
fn m4_require_table_cell(
  model : Model,
) -> (Int32, @engine.MoTable, Int32, Int32)? {
  match m4_table_context(model) {
    Some(value) => Some(value)
    None => None
  }
}

///|
fn Model::insert_table_row_at_selection(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let (shape_id, table, row, col) = match m4_require_table_cell(self) {
    Some(value) => value
    None =>
      return invalid_state(
        self, "先选择表格单元格", "no table cell selected",
      )
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.insert_table_row(self.selected, shape_id, row) catch {
    error => return invalid_state(self, "增加行失败", error.to_string())
  }
  let _ = table
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已在第 " +
    (row + 1).to_string() +
    " 行下方增加一行（未保存）",
    Some((row + 1, col)),
  )
}

///|
fn Model::delete_table_row_at_selection(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let (shape_id, table, row, col) = match m4_require_table_cell(self) {
    Some(value) => value
    None =>
      return invalid_state(
        self, "先选择表格单元格", "no table cell selected",
      )
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.delete_table_row(self.selected, shape_id, row) catch {
    error => return invalid_state(self, "删除行失败", error.to_string())
  }
  let next_row = if row >= table.rows - 1 {
    (table.rows - 2).max(0)
  } else {
    row
  }
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已删除第 " + (row + 1).to_string() + " 行（未保存）",
    Some((next_row, col)),
  )
}

///|
fn Model::insert_table_column_at_selection(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let (shape_id, table, row, col) = match m4_require_table_cell(self) {
    Some(value) => value
    None =>
      return invalid_state(
        self, "先选择表格单元格", "no table cell selected",
      )
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.insert_table_column(self.selected, shape_id, col) catch {
    error => return invalid_state(self, "增加列失败", error.to_string())
  }
  let _ = table
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已在第 " +
    (col + 1).to_string() +
    " 列右侧增加一列（未保存）",
    Some((row, col + 1)),
  )
}

///|
fn Model::delete_table_column_at_selection(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let (shape_id, table, row, col) = match m4_require_table_cell(self) {
    Some(value) => value
    None =>
      return invalid_state(
        self, "先选择表格单元格", "no table cell selected",
      )
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.delete_table_column(self.selected, shape_id, col) catch {
    error => return invalid_state(self, "删除列失败", error.to_string())
  }
  let next_col = if col >= table.cols - 1 {
    (table.cols - 2).max(0)
  } else {
    col
  }
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已删除第 " + (col + 1).to_string() + " 列（未保存）",
    Some((row, next_col)),
  )
}

///|
fn Model::apply_table_column_width(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let (shape_id, table, row, col) = match m4_require_table_cell(self) {
    Some(value) => value
    None =>
      return invalid_state(
        self, "先选择表格单元格", "no table cell selected",
      )
  }
  let trimmed = self.table_col_width_draft.trim().to_owned()
  if trimmed == "" {
    return invalid_state(
      self, "请输入列宽数值（EMU）", "column width is empty",
    )
  }
  let parsed = @string.parse_int(trimmed) catch { _ => -1 }
  if parsed <= 0 {
    return invalid_state(
      self,
      "列宽必须为正整数（EMU）",
      "invalid column width: " + trimmed,
    )
  }
  if parsed > 91440000 {
    return invalid_state(
      self, "列宽超过 100 英寸上限", "column width too large",
    )
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.set_table_column_width(
    self.selected,
    shape_id,
    col,
    parsed.to_int64(),
  ) catch {
    error => return invalid_state(self, "设置列宽失败", error.to_string())
  }
  let _ = table
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已设置第 " +
    (col + 1).to_string() +
    " 列宽为 " +
    parsed.to_string() +
    " EMU（未保存）",
    Some((row, col)),
  )
}

///|
fn m4_parse_duration(model : Model) -> Int32? {
  let trimmed = model.animation_duration_draft.trim().to_owned()
  let parsed = @string.parse_int(trimmed) catch { _ => -1 }
  if parsed < 200 || parsed > 2000 {
    None
  } else {
    Some(parsed)
  }
}

///|
fn Model::add_animation_to_selected(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let shape = match self.selected_shape() {
    Some(shape) => shape
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
  }
  let duration = match m4_parse_duration(self) {
    Some(value) => value
    None =>
      return invalid_state(
        self, "动画时长必须是 200–2000ms 的整数", "invalid animation duration",
      )
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.add_animation(
    self.selected,
    shape.id,
    self.animation_effect,
    self.animation_start,
    duration,
    None,
  ) catch {
    error => return invalid_state(self, "添加动画失败", error.to_string())
  }
  let slide = updated.slide_at(self.selected) catch {
    error => return invalid_state(self, "添加动画失败", error.to_string())
  }
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已为形状 #" +
    shape.id.to_string() +
    " 添加动画 · 共 " +
    slide.animations.length().to_string() +
    " 步（未保存）",
    self.selected_table_cell,
  )
}

///|
fn Model::remove_selected_shape_animations(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let shape = match self.selected_shape() {
    Some(shape) => shape
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
  }
  let slide = match self.current_slide() {
    Some(slide) => slide
    None =>
      return invalid_state(self, "没有可编辑的演示", "slide is missing")
  }
  let before = slide.animations.length()
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = match m4_capture(self, document) {
    Some(bytes) => bytes
    None => return invalid_state(self, "撤销快照失败", "serialize failed")
  }
  let updated = document.remove_animations_for_shape(self.selected, shape.id) catch {
    error => return invalid_state(self, "移除动画失败", error.to_string())
  }
  let after_slides = updated.slides()
  let after = if self.selected >= 0 && self.selected < after_slides.length() {
    after_slides[self.selected].animations.length()
  } else {
    0
  }
  if after == before {
    return invalid_state(
      self,
      "该形状没有可移除的动画",
      "no animation targets shape " + shape.id.to_string(),
    )
  }
  m4_commit_selection(
    self,
    snapshot,
    updated,
    "已移除形状 #" + shape.id.to_string() + " 的动画（未保存）",
    self.selected_table_cell,
  )
}

///|
fn m4_preview_total(model : Model) -> Int32 {
  match model.current_slide() {
    Some(slide) => slide.animations.length()
    None => 0
  }
}

///|
fn Model::start_animation_preview(self : Model) -> Model {
  let total = m4_preview_total(self)
  if total <= 0 {
    return invalid_state(
      self, "当前页没有动画可预览", "no animations on slide",
    )
  }
  {
    ..self,
    preview_active: true,
    preview_step: 0,
    preview_progress: 0.0,
    animation_inspector_open: true,
    status: "动画预览已开始：第 1/" +
    total.to_string() +
    " 步 · 进入过渡（静态视图未修改）",
    error: None,
  }
}

///|
fn Model::exit_animation_preview(self : Model) -> Model {
  {
    ..self,
    preview_active: false,
    preview_step: 0,
    preview_progress: 0.0,
    status: "已退出动画预览，恢复静态视图",
    error: None,
  }
}

///|
fn Model::animation_preview_advance(self : Model) -> Model {
  if !self.preview_active {
    return self.start_animation_preview()
  }
  let total = m4_preview_total(self)
  if total <= 0 {
    return self.exit_animation_preview()
  }
  let next = self.preview_progress + 0.34
  if next < 0.999 {
    {
      ..self,
      preview_progress: next,
      status: "动画预览 " +
      (self.preview_step + 1).to_string() +
      "/" +
      total.to_string() +
      " · 过渡 " +
      (next * 100.0).to_int().to_string() +
      "%",
      error: None,
    }
  } else if self.preview_step + 1 < total {
    {
      ..self,
      preview_step: self.preview_step + 1,
      preview_progress: 0.0,
      status: "动画预览 " +
      (self.preview_step + 2).to_string() +
      "/" +
      total.to_string() +
      " 步开始",
      error: None,
    }
  } else {
    {
      ..self,
      preview_progress: 1.0,
      status: "动画预览完成（共 " + total.to_string() + " 步）",
      error: None,
    }
  }
}

///|
fn Model::animation_preview_back(self : Model) -> Model {
  if !self.preview_active {
    return self
  }
  let total = m4_preview_total(self)
  if self.preview_progress > 0.01 {
    let progress = (self.preview_progress - 0.34).max(0.0)
    {
      ..self,
      preview_progress: progress,
      status: "动画预览 " +
      (self.preview_step + 1).to_string() +
      "/" +
      total.to_string() +
      " · 过渡 " +
      (progress * 100.0).to_int().to_string() +
      "%",
      error: None,
    }
  } else if self.preview_step > 0 {
    {
      ..self,
      preview_step: self.preview_step - 1,
      preview_progress: 1.0,
      status: "动画预览 第 " +
      self.preview_step.to_string() +
      "/" +
      total.to_string() +
      " 步完成",
      error: None,
    }
  } else {
    { ..self, preview_progress: 0.0, }
  }
}

///|
fn Model::animation_preview_restart(self : Model) -> Model {
  if !self.preview_active {
    return self.start_animation_preview()
  }
  {
    ..self,
    preview_step: 0,
    preview_progress: 0.0,
    status: "动画预览已重播：第 1/" +
    m4_preview_total(self).to_string() +
    " 步",
    error: None,
  }
}

///|
fn Model::canvas_double_tap(self : Model) -> Model {
  match self.selected_shape() {
    Some(shape) if shape.kind == @engine.Table => self.start_table_cell_edit()
    _ => self.start_text_edit_selected()
  }
}

///|
fn select_shape_or_cell(
  model : Model,
  slide : @engine.MoSlide,
  selected_shape : @engine.MoShape,
  input : CanvasPointerInput,
  page : @core.Rect,
  scale : Double,
) -> Model {
  match
    @renderer.hit_test_shape(
      slide,
      input.x,
      input.y,
      scale,
      page.origin.x,
      page.origin.y,
    ) {
    Some(shape_id) => {
      let started = begin_drag(model, MoveDrag, None, shape_id, input)
      if shape_id == selected_shape.id {
        select_cell_after_begin(started, slide, shape_id, input, page, scale)
      } else {
        started
      }
    }
    None => { ..model.clear_selection(), drag: None, }
  }
}

///|
fn select_cell_after_begin(
  model : Model,
  slide : @engine.MoSlide,
  shape_id : Int32,
  input : CanvasPointerInput,
  page : @core.Rect,
  scale : Double,
) -> Model {
  let shape = match m4_shape_by_id(slide, shape_id) {
    Some(shape) if shape.kind == @engine.Table => shape
    _ => return model
  }
  let table = match shape.table {
    Some(table) => table
    None => return model
  }
  match
    @renderer.hit_test_table_cell(
      table,
      input.x,
      input.y,
      scale,
      page.origin.x,
      page.origin.y,
    ) {
    Some((row, col)) =>
      {
        ..model,
        selected_table_cell: Some((row, col)),
        cell_edit_open: false,
        cell_edit_draft: "",
        table_inspector_open: true,
        status: "已选择表格单元格 R" +
        (row + 1).to_string() +
        "C" +
        (col + 1).to_string() +
        "（双击或回车编辑）",
        error: None,
      }
    None => model
  }
}

///|
fn table_cell_editor(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg]? {
  if !model.cell_edit_open {
    return None
  }
  let document = match model.document {
    None => return None
    Some(document) => document
  }
  let slide = document.slide_at(model.selected) catch { _ => return None }
  let shape = match m4_shape_by_id(slide, model.cell_edit_shape_id) {
    Some(shape) => shape
    None => return None
  }
  let table = match shape.table {
    Some(table) => table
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
  let rect = match
    @renderer.table_cell_px_rect(
      table,
      model.cell_edit_row,
      model.cell_edit_col,
      scale,
      page.origin.x,
      page.origin.y,
    ) {
    Some(rect) => rect
    None => return None
  }
  Some(
    @views.text_area(
      model.cell_edit_draft,
      on_input=text => TableCellDraftChanged(text),
      on_submit=Some(CommitTableCell),
      placeholder="输入单元格文本（回车分段，切换自动提交）",
      lines=3,
      variant=@views.TextFieldVariant::Outline,
      width=(rect.size.width - 4.0).max(90.0),
      line_height=18.0,
    ).offset(dx=rect.origin.x + 2.0, dy=rect.origin.y + 2.0),
  )
}

///|
fn m4_caption(
  text : String,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  @views.text(
    text,
    role=@views.TextRole::Caption,
    width~,
    height~,
    align=@core.TextAlign::TextStart,
    wrap=true,
  )
}

///|
fn table_inspector_content(model : Model, width : Double) -> @moui.View[Msg] {
  let shape = match model.selected_shape() {
    Some(shape) if shape.kind == @engine.Table => shape
    Some(shape) =>
      return @views.column(
        [
          m4_caption(
            "当前形状 #" + shape.id.to_string() + " 不是表格",
            width,
            28.0,
          ),
        ],
        spacing=4.0,
        align=@views.CrossAlign::Stretch,
      )
    None =>
      return @views.column(
        [m4_caption("选择表格后可编辑单元格与行列", width, 34.0)],
        spacing=4.0,
        align=@views.CrossAlign::Stretch,
      )
  }
  let table = match shape.table {
    Some(table) => table
    None =>
      return @views.column(
        [m4_caption("表格数据缺失，已保留 shape frame", width, 34.0)],
        spacing=4.0,
        align=@views.CrossAlign::Stretch,
      )
  }
  let entries : Array[@moui.View[Msg]] = [
    @views.text(
      "表格 #" +
      shape.id.to_string() +
      " · " +
      table.rows.to_string() +
      "×" +
      table.cols.to_string(),
      role=@views.TextRole::Caption,
      width~,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ).foreground(@core.Color::rgba(r=0.16, g=0.42, b=0.74)),
  ]
  match table.diagnostic {
    Some(message) =>
      entries.push(
        @views.text(
          "诊断：" + message,
          role=@views.TextRole::Caption,
          width~,
          height=40.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10)),
      )
    None => ()
  }
  let merged = table.has_merges()
  entries.push(
    m4_caption(
      "frame " +
      (table.frame.x_emu / 12700L).to_string() +
      "," +
      (table.frame.y_emu / 12700L).to_string() +
      " · " +
      (table.frame.cx_emu / 12700L).to_string() +
      "×" +
      (table.frame.cy_emu / 12700L).to_string() +
      " pt" +
      (if merged {
        " · 合并 " +
        table.covered_count().to_string() +
        " 个覆盖 cell（只读）"
      } else {
        ""
      }),
      width,
      30.0,
    ),
  )
  let (selected_row, selected_col) = match model.selected_table_cell {
    Some((row, col)) => (row, col)
    None => (-1, -1)
  }
  if selected_row >= 0 {
    let cell = table.cell_at(selected_row, selected_col)
    match cell {
      Some(cell) => {
        entries.push(
          @views.text(
            "单元格 R" +
            (selected_row + 1).to_string() +
            "C" +
            (selected_col + 1).to_string() +
            (if cell.covered { "（covered，只读）" } else { "" }),
            role=@views.TextRole::Caption,
            width~,
            height=22.0,
            align=@core.TextAlign::TextStart,
          ),
        )
        entries.push(
          @views.text(
            if cell.text == "" {
              "（空单元格）"
            } else {
              cell.text.replace_all(old="\n", new=" / ")
            },
            role=@views.TextRole::Caption,
            width~,
            height=30.0,
            align=@core.TextAlign::TextStart,
            ellipsis=true,
          ).foreground(@core.Color::rgba(r=0.36, g=0.42, b=0.50)),
        )
        if cell.covered {
          entries.push(
            @views.text(
              "合并区域内的 covered cell 不可编辑；M4 不提供合并/取消合并",
              role=@views.TextRole::Caption,
              width~,
              height=36.0,
              align=@core.TextAlign::TextStart,
              wrap=true,
            ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10)),
          )
        } else {
          entries.push(
            @views.row(
              [
                action_button(
                  if model.cell_edit_open {
                    "提交单元格"
                  } else {
                    "编辑单元格"
                  },
                  if model.cell_edit_open {
                    CommitTableCell
                  } else {
                    StartTableCellEdit
                  },
                  88.0,
                  variant=@views.ButtonVariant::Primary,
                ),
                action_button(
                  "取消",
                  CancelTableCellEdit,
                  50.0,
                  enabled=model.cell_edit_open,
                ),
              ],
              spacing=4.0,
              align=@views.CrossAlign::Center,
            ),
          )
        }
      }
      None => ()
    }
  } else {
    entries.push(
      m4_caption(
        "点击画布单元格选择；双击或回车进入编辑", width, 30.0,
      ),
    )
  }
  entries.push(
    @views.row(
      [
        action_button("增行", InsertTableRow, 50.0, enabled=!merged),
        action_button(
          "删行",
          DeleteTableRow,
          50.0,
          enabled=!merged && table.rows > 1,
        ),
        action_button("增列", InsertTableColumn, 50.0, enabled=!merged),
        action_button(
          "删列",
          DeleteTableColumn,
          50.0,
          enabled=!merged && table.cols > 1,
        ),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  if merged {
    entries.push(
      @views.text(
        "合并表格的行列结构在 M4 只读；仅可编辑 origin cell 文本",
        role=@views.TextRole::Caption,
        width~,
        height=32.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10, a=1.0)),
    )
  }
  entries.push(
    @views.text(
      "列宽（EMU，选中列）",
      role=@views.TextRole::Overline,
      width~,
      height=20.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  entries.push(
    @views.row(
      [
        @views.text_field(
          model.table_col_width_draft,
          on_input=text => TableColumnWidthDraftChanged(text),
          on_submit=Some(ApplyTableColumnWidth),
          key="mooffice-table-col-width",
          placeholder="例如 1600000",
          variant=@views.TextFieldVariant::Outline,
          width=(width - 58.0).max(90.0),
          height=30.0,
        ),
        action_button("应用", ApplyTableColumnWidth, 50.0),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  @views.column(entries, spacing=4.0, align=@views.CrossAlign::Stretch)
}

///|
fn m4_effect_label(effect : @engine.MoAnimEffect) -> String {
  match effect {
    @engine.MoAnimEffect::Fade => "Fade"
    @engine.MoAnimEffect::Appear => "Appear"
    @engine.MoAnimEffect::FlyIn(direction) =>
      "FlyIn " + m4_direction_label(direction)
    @engine.MoAnimEffect::Wipe(direction) =>
      "Wipe " + m4_direction_label(direction)
    @engine.MoAnimEffect::Unsupported(label) => "未识别(" + label + ")"
  }
}

///|
fn m4_direction_label(direction : @engine.MoTransitionDirection) -> String {
  match direction {
    @engine.Left => "Left"
    @engine.Right => "Right"
    @engine.Up => "Up"
    @engine.Down => "Down"
  }
}

///|
fn m4_start_label(start : @engine.MoAnimStart) -> String {
  match start {
    @engine.OnClick => "On Click"
    @engine.WithPrevious => "With Previous"
    @engine.AfterPrevious => "After Previous"
  }
}

///|
fn animation_inspector_content(
  model : Model,
  width : Double,
) -> @moui.View[Msg] {
  let entries : Array[@moui.View[Msg]] = []
  let slide = match model.current_slide() {
    Some(slide) => slide
    None =>
      return @views.column(
        [m4_caption("没有可编辑的演示", width, 28.0)],
        spacing=4.0,
        align=@views.CrossAlign::Stretch,
      )
  }
  let selected = model.selected_shape()
  match selected {
    Some(shape) =>
      entries.push(
        @views.text(
          "目标形状 #" +
          shape.id.to_string() +
          " · " +
          shape_kind_label(shape.kind),
          role=@views.TextRole::Caption,
          width~,
          height=22.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::rgba(r=0.16, g=0.42, b=0.74)),
      )
    None =>
      entries.push(
        m4_caption("选择形状后可添加入场动画", width, 28.0),
      )
  }
  if slide.animations.length() == 0 {
    entries.push(m4_caption("当前页没有动画", width, 24.0))
  } else {
    entries.push(
      @views.text(
        "当前页动画 " + slide.animations.length().to_string() + " 步",
        role=@views.TextRole::Overline,
        width~,
        height=20.0,
        align=@core.TextAlign::TextStart,
      ),
    )
    for animation in slide.animations {
      entries.push(
        @views.text(
          "step " +
          (animation.step + 1).to_string() +
          " · #" +
          animation.target_shape_id.to_string() +
          " · " +
          m4_effect_label(animation.effect) +
          " · " +
          m4_start_label(animation.start) +
          " · " +
          animation.duration_ms.to_string() +
          "ms" +
          (match animation.diagnostic {
            Some(_) => " · 未识别（只读保留）"
            None => ""
          }),
          role=@views.TextRole::Caption,
          width~,
          height=26.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ),
      )
    }
  }
  match slide.animation_diagnostic {
    Some(message) =>
      entries.push(
        @views.text(
          "诊断：" + message,
          role=@views.TextRole::Caption,
          width~,
          height=40.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10)),
      )
    None => ()
  }
  let editable = selected is Some(_) && slide.animation_diagnostic is None
  entries.push(
    @views.text(
      "入场效果",
      role=@views.TextRole::Overline,
      width~,
      height=20.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  entries.push(
    @views.row(
      [
        format_button(
          "淡入",
          AnimationEffectChanged(@engine.MoAnimEffect::Fade),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::Fade,
        ),
        format_button(
          "出现",
          AnimationEffectChanged(@engine.MoAnimEffect::Appear),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::Appear,
        ),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.row(
      [
        format_button(
          "飞左",
          AnimationEffectChanged(@engine.MoAnimEffect::FlyIn(@engine.Left)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::FlyIn(@engine.Left),
        ),
        format_button(
          "飞右",
          AnimationEffectChanged(@engine.MoAnimEffect::FlyIn(@engine.Right)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::FlyIn(@engine.Right),
        ),
        format_button(
          "飞上",
          AnimationEffectChanged(@engine.MoAnimEffect::FlyIn(@engine.Up)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::FlyIn(@engine.Up),
        ),
        format_button(
          "飞下",
          AnimationEffectChanged(@engine.MoAnimEffect::FlyIn(@engine.Down)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::FlyIn(@engine.Down),
        ),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.row(
      [
        format_button(
          "擦左",
          AnimationEffectChanged(@engine.MoAnimEffect::Wipe(@engine.Left)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::Wipe(@engine.Left),
        ),
        format_button(
          "擦右",
          AnimationEffectChanged(@engine.MoAnimEffect::Wipe(@engine.Right)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::Wipe(@engine.Right),
        ),
        format_button(
          "擦上",
          AnimationEffectChanged(@engine.MoAnimEffect::Wipe(@engine.Up)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::Wipe(@engine.Up),
        ),
        format_button(
          "擦下",
          AnimationEffectChanged(@engine.MoAnimEffect::Wipe(@engine.Down)),
          44.0,
          model.animation_effect == @engine.MoAnimEffect::Wipe(@engine.Down),
        ),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.text(
      "触发",
      role=@views.TextRole::Overline,
      width~,
      height=20.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  entries.push(
    @views.row(
      [
        format_button(
          "点击",
          AnimationStartChanged(@engine.MoAnimStart::OnClick),
          48.0,
          model.animation_start == @engine.MoAnimStart::OnClick,
        ),
        format_button(
          "同时",
          AnimationStartChanged(@engine.MoAnimStart::WithPrevious),
          48.0,
          model.animation_start == @engine.MoAnimStart::WithPrevious,
        ),
        format_button(
          "接续",
          AnimationStartChanged(@engine.MoAnimStart::AfterPrevious),
          48.0,
          model.animation_start == @engine.MoAnimStart::AfterPrevious,
        ),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.row(
      [
        @views.text_field(
          model.animation_duration_draft,
          on_input=text => AnimationDurationDraftChanged(text),
          on_submit=Some(AddAnimation),
          key="mooffice-animation-duration",
          placeholder="时长 200–2000ms",
          variant=@views.TextFieldVariant::Outline,
          width=(width - 84.0).max(90.0),
          height=30.0,
        ),
        action_button(
          "添加",
          AddAnimation,
          44.0,
          enabled=editable,
          variant=@views.ButtonVariant::Primary,
        ),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.row(
      [
        action_button(
          "移除该形状动画",
          RemoveShapeAnimations,
          112.0,
          enabled=editable,
        ),
        action_button(
          if model.preview_active {
            "退出预览"
          } else {
            "预览动画"
          },
          if model.preview_active {
            ExitAnimationPreview
          } else {
            StartAnimationPreview
          },
          76.0,
        ),
      ],
      spacing=4.0,
      align=@views.CrossAlign::Center,
    ),
  )
  if model.preview_active {
    entries.push(
      @views.row(
        [
          action_button("上一帧", AnimationPreviewBack, 58.0),
          action_button("下一帧", AnimationPreviewAdvance, 58.0),
          action_button("重播", AnimationPreviewRestart, 48.0),
        ],
        spacing=3.0,
        align=@views.CrossAlign::Center,
      ),
    )
    let current = if slide.animations.length() > 0 {
      match
        slide.animations[model.preview_step.min(slide.animations.length() - 1)] {
        animation =>
          "#" +
          animation.target_shape_id.to_string() +
          " " +
          m4_effect_label(animation.effect) +
          " " +
          m4_start_label(animation.start)
      }
    } else {
      "无动画"
    }
    entries.push(
      @views.text(
        "预览 step " +
        (model.preview_step + 1).to_string() +
        "/" +
        slide.animations.length().to_string() +
        " · " +
        current +
        " · 过渡 " +
        (model.preview_progress * 100.0).to_int().to_string() +
        "%",
        role=@views.TextRole::Caption,
        width~,
        height=30.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(@core.Color::rgba(r=0.16, g=0.42, b=0.74)),
    )
  }
  entries.push(
    m4_caption(
      "动画仅基础入场；预览不修改文档、不进入 undo；复制形状不复制动画",
      width, 30.0,
    ),
  )
  @views.column(entries, spacing=4.0, align=@views.CrossAlign::Stretch)
}

///|
pub fn Model::table_inspector_open_value(self : Model) -> Bool {
  self.table_inspector_open
}

///|
pub fn Model::animation_inspector_open_value(self : Model) -> Bool {
  self.animation_inspector_open
}

///|
pub fn Model::selected_table_cell_value(self : Model) -> (Int32, Int32)? {
  self.selected_table_cell
}

///|
pub fn Model::table_cell_edit_open(self : Model) -> Bool {
  self.cell_edit_open
}

///|
pub fn Model::table_cell_draft_value(self : Model) -> String {
  self.cell_edit_draft
}

///|
pub fn Model::table_col_width_draft_value(self : Model) -> String {
  self.table_col_width_draft
}

///|
pub fn Model::animation_effect_draft(self : Model) -> @engine.MoAnimEffect {
  self.animation_effect
}

///|
pub fn Model::animation_start_draft(self : Model) -> @engine.MoAnimStart {
  self.animation_start
}

///|
pub fn Model::animation_duration_draft_value(self : Model) -> String {
  self.animation_duration_draft
}

///|
pub fn Model::animation_preview_active(self : Model) -> Bool {
  self.preview_active
}

///|
pub fn Model::animation_preview_step(self : Model) -> Int32 {
  self.preview_step
}

///|
pub fn Model::animation_preview_progress(self : Model) -> Double {
  self.preview_progress
}
