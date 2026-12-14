///|
/// Real table graphic-frame mapping and M4 table / animation edit commands.
/// Everything below converts at the package boundary: callers only see
/// MoOffice-owned DTOs and EMU geometry.

///|
fn table_cell_diagnostic(cell : @slide.TableCell) -> String? {
  if cell.grid_span <= 0 || cell.row_span <= 0 {
    Some("单元格 span 非法，已保留原始属性")
  } else {
    None
  }
}

///|
fn table_cell_fill(cell : @slide.TableCell) -> MoFill {
  match cell.properties {
    Some(properties) => map_fill(properties.fill)
    None => NoFill
  }
}

///|
fn table_cell_border(cell : @slide.TableCell, which : Int32) -> MoLine? {
  let properties = match cell.properties {
    Some(value) => value
    None => return None
  }
  if which == 0 {
    map_stroke(properties.border_left)
  } else if which == 1 {
    map_stroke(properties.border_right)
  } else if which == 2 {
    map_stroke(properties.border_top)
  } else {
    map_stroke(properties.border_bottom)
  }
}

///|
fn map_table_cell(
  cell : @slide.TableCell,
  row : Int32,
  col : Int32,
) -> MoTableCell {
  let text = match cell.text_body {
    Some(body) => body.plain_text()
    None => ""
  }
  {
    row,
    col,
    text,
    paragraphs: map_paragraphs(cell.text_body),
    grid_span: cell.grid_span,
    row_span: cell.row_span,
    h_merge: cell.h_merge,
    v_merge: cell.v_merge,
    covered: cell.h_merge || cell.v_merge,
    fill: table_cell_fill(cell),
    border_left: table_cell_border(cell, 0),
    border_right: table_cell_border(cell, 1),
    border_top: table_cell_border(cell, 2),
    border_bottom: table_cell_border(cell, 3),
    diagnostic: table_cell_diagnostic(cell),
  }
}

///|
fn table_join_diagnostics(items : Array[String]) -> String? {
  if items.length() == 0 {
    return None
  }
  let mut text = ""
  for index, item in items {
    if index > 0 {
      text = text + "；"
    }
    text = text + item
  }
  Some(text)
}

///|
fn map_table(frame : MoFrame, table : @slide.Table) -> MoTable {
  let diagnostics : Array[String] = []
  let mut max_cells = 0
  for row in table.rows {
    max_cells = max_cells.max(row.cells.length())
  }
  let cols = if table.grid.length() > 0 {
    table.grid.length()
  } else {
    max_cells
  }
  if table.grid.length() == 0 {
    diagnostics.push("表格缺少列宽 grid")
  }
  if table.rows.length() == 0 {
    diagnostics.push("表格没有行")
  }
  let col_widths : Array[Int64] = []
  for width in table.grid {
    if width.value() <= 0L {
      diagnostics.push(
        "列宽为非正数，已按 frame 宽度归一化渲染",
      )
    }
    col_widths.push(width.value())
  }
  let row_heights : Array[Int64] = []
  let cells : Array[MoTableCell] = []
  for row_index, row in table.rows {
    row_heights.push(row.height.value())
    if row.cells.length() != cols {
      diagnostics.push(
        "第 \{row_index + 1} 行有 \{row.cells.length()} 个 cell，列宽 grid 为 \{cols} 列",
      )
    }
    for cell_index, cell in row.cells {
      cells.push(map_table_cell(cell, row_index, cell_index))
    }
  }
  let properties = table.properties
  let (
    first_row,
    first_col,
    last_row,
    last_col,
    band_row,
    band_col,
    fill,
    style_id,
  ) = match properties {
    Some(value) =>
      (
        value.first_row.unwrap_or(false),
        value.first_col.unwrap_or(false),
        value.last_row.unwrap_or(false),
        value.last_col.unwrap_or(false),
        value.band_row.unwrap_or(false),
        value.band_col.unwrap_or(false),
        map_fill(value.fill),
        value.table_style_id,
      )
    None => (false, false, false, false, false, false, NoFill, None)
  }
  {
    rows: table.rows.length(),
    cols,
    row_heights_emu: row_heights,
    col_widths_emu: col_widths,
    cells,
    frame,
    first_row,
    first_col,
    last_row,
    last_col,
    band_row,
    band_col,
    fill,
    style_id,
    diagnostic: table_join_diagnostics(diagnostics),
  }
}

///|
fn map_typed_anim_direction(
  direction : @slide.AnimDirection,
) -> MoTransitionDirection {
  match direction {
    @slide.AnimDirection::Left => Left
    @slide.AnimDirection::Right => Right
    @slide.AnimDirection::Up => Up
    @slide.AnimDirection::Down => Down
  }
}

///|
fn typed_anim_effect_label(effect : @slide.AnimEffect) -> String {
  match effect {
    @slide.AnimEffect::Entrance(@slide.VisualEffect::Blinds(_)) =>
      "entrance:blinds"
    @slide.AnimEffect::Entrance(@slide.VisualEffect::RandomBars(_)) =>
      "entrance:randombars"
    @slide.AnimEffect::Entrance(@slide.VisualEffect::Dissolve) =>
      "entrance:dissolve"
    @slide.AnimEffect::Entrance(@slide.VisualEffect::Wedge) => "entrance:wedge"
    @slide.AnimEffect::Entrance(@slide.VisualEffect::Wheel(_)) =>
      "entrance:wheel"
    @slide.AnimEffect::Exit(_) => "exit"
    @slide.AnimEffect::Emphasis(_) => "emphasis"
    @slide.AnimEffect::Motion(_) => "motion"
    _ => "unsupported"
  }
}

///|
fn map_typed_anim_effect(effect : @slide.AnimEffect) -> MoAnimEffect {
  match effect {
    @slide.AnimEffect::Entrance(@slide.VisualEffect::Fade) => Fade
    @slide.AnimEffect::Entrance(@slide.VisualEffect::FlyIn(direction)) =>
      FlyIn(map_typed_anim_direction(direction))
    @slide.AnimEffect::Entrance(@slide.VisualEffect::Wipe(direction)) =>
      Wipe(map_typed_anim_direction(direction))
    @slide.AnimEffect::Entrance(@slide.VisualEffect::Appear) => Appear
    other => Unsupported(typed_anim_effect_label(other))
  }
}

///|
fn map_typed_anim_start(start : @slide.AnimStart) -> MoAnimStart {
  match start {
    @slide.AnimStart::OnClick => OnClick
    @slide.AnimStart::WithPrevious => WithPrevious
    @slide.AnimStart::AfterPrevious => AfterPrevious
  }
}

///|
fn typed_timeline_animations(
  timeline : @slide.Timeline,
) -> (Array[MoAnimation], String?) {
  let animations : Array[MoAnimation] = []
  let mut unsupported = 0
  for index, step in timeline.steps {
    let effect = map_typed_anim_effect(step.effect)
    let diagnostic = match effect {
      Unsupported(label) =>
        if unsupported == 0 {
          unsupported = unsupported + 1
          Some(
            "含未识别动画（" +
            label +
            "），保存会保留原始 <p:timing>",
          )
        } else {
          Some("未识别动画：" + label)
        }
      _ => None
    }
    animations.push({
      step: index,
      target_shape_id: step.target_shape_id,
      effect,
      start: map_typed_anim_start(step.start),
      duration_ms: step.duration_ms,
      delay_ms: 0,
      paragraph: step.paragraph,
      diagnostic,
    })
  }
  (
    animations,
    if unsupported > 0 {
      Some(
        "动画含未识别 effect；M4 仅保留原 XML，不提供再次编辑",
      )
    } else {
      None
    },
  )
}

///|
fn animation_timing_element(
  extension : Array[@xml.XmlElement],
) -> @xml.XmlElement? {
  for element in extension {
    if element.name.uri == @oxml.presentation_ns &&
      element.name.local_name == "timing" {
      return Some(element)
    }
  }
  None
}

///|
fn collect_named_elements(
  element : @xml.XmlElement,
  name : String,
  out : Array[@xml.XmlElement],
) -> Unit {
  for node in element.children {
    match node {
      @xml.Element(child) => {
        if child.name.local_name == name {
          out.push(child)
        }
        collect_named_elements(child, name, out)
      }
      _ => ()
    }
  }
}

///|
fn first_named_descendant(
  element : @xml.XmlElement,
  name : String,
) -> @xml.XmlElement? {
  xml_descendant(element, name)
}

///|
fn anim_duration_from_par(par : @xml.XmlElement) -> Int32 {
  let durations : Array[@xml.XmlElement] = []
  collect_named_elements(par, "cTn", durations)
  let mut duration = 0
  for ctn in durations {
    match xml_attr(ctn, "dur") {
      Some(value) => {
        let parsed = @string.parse_int(value) catch { _ => 0 }
        if parsed > duration {
          duration = parsed
        }
      }
      None => ()
    }
  }
  duration
}

///|
fn anim_delay_from_par(par : @xml.XmlElement) -> Int32 {
  match xml_attr(par, "delay") {
    Some("indefinite") => 0
    Some(value) => @string.parse_int(value) catch { _ => 0 }
    None => 0
  }
}

///|
fn anim_direction_from_text(text : String) -> MoTransitionDirection? {
  let lower = text.to_lower()
  if lower.contains("left") {
    Some(Left)
  } else if lower.contains("right") {
    Some(Right)
  } else if lower.contains("up") {
    Some(Up)
  } else if lower.contains("down") {
    Some(Down)
  } else {
    None
  }
}

///|
fn wipe_direction(filter : String) -> MoTransitionDirection? {
  let lower = filter.to_lower()
  let mut direction = anim_direction_from_text(lower)
  if direction is None {
    if lower.contains("0-") || lower.contains("0 -") {
      direction = if lower.contains("ppt_x") { Some(Left) } else { Some(Up) }
    }
  }
  direction
}

///|
fn fly_direction_from_anim(anim : @xml.XmlElement) -> MoTransitionDirection? {
  let names : Array[@xml.XmlElement] = []
  collect_named_elements(anim, "attrName", names)
  let mut axis = ""
  for name in names {
    match xml_direct_text(name) {
      text if text == "ppt_x" => axis = "x"
      text if text == "ppt_y" => axis = "y"
      _ => ()
    }
  }
  if axis == "" {
    return None
  }
  let taves : Array[@xml.XmlElement] = []
  collect_named_elements(anim, "tav", taves)
  let mut first_value = ""
  let mut last_value = ""
  for tav in taves {
    let value = match xml_descendant(tav, "strVal") {
      Some(str_val) => xml_attr(str_val, "val").unwrap_or("")
      None => ""
    }
    if first_value == "" {
      first_value = value
    }
    last_value = value
  }
  let probe = if first_value != "" { first_value } else { last_value }
  if axis == "x" {
    if probe.contains("0-") {
      Some(Left)
    } else if probe.contains("1+") {
      Some(Right)
    } else {
      None
    }
  } else if probe.contains("0-") {
    Some(Up)
  } else if probe.contains("1+") {
    Some(Down)
  } else {
    None
  }
}

///|
fn anim_effect_from_par(
  par : @xml.XmlElement,
  preset_class : String,
) -> MoAnimEffect {
  if preset_class != "entr" {
    return Unsupported(preset_class)
  }
  let anim_effects : Array[@xml.XmlElement] = []
  collect_named_elements(par, "animEffect", anim_effects)
  for effect in anim_effects {
    let filter = xml_attr(effect, "filter").unwrap_or("")
    if filter == "fade" {
      return Fade
    }
    if filter.has_prefix("wipe(") {
      match wipe_direction(filter) {
        Some(direction) => return Wipe(direction)
        None => return Unsupported("filter:" + filter)
      }
    }
    if filter != "" {
      return Unsupported("filter:" + filter)
    }
  }
  let anims : Array[@xml.XmlElement] = []
  collect_named_elements(par, "anim", anims)
  for anim in anims {
    match fly_direction_from_anim(anim) {
      Some(direction) => return FlyIn(direction)
      None => return Unsupported("anim-without-direction")
    }
  }
  let unsupported_names = ["animRot", "animScale", "animClr", "animMotion"]
  for name in unsupported_names {
    let found : Array[@xml.XmlElement] = []
    collect_named_elements(par, name, found)
    if found.length() > 0 {
      return Unsupported(name)
    }
  }
  let sets : Array[@xml.XmlElement] = []
  collect_named_elements(par, "set", sets)
  if sets.length() > 0 {
    return Appear
  }
  match xml_attr(par, "presetID") {
    Some("1") => Appear
    Some("10") => Fade
    Some(id) => Unsupported("presetID:" + id)
    None => Unsupported("empty-effect")
  }
}

///|
fn anim_start_from_par(par : @xml.XmlElement) -> MoAnimStart {
  match xml_attr(par, "nodeType") {
    Some("withEffect") => WithPrevious
    Some("afterEffect") => AfterPrevious
    Some("clickEffect") => OnClick
    _ =>
      match xml_attr(par, "delay") {
        Some("indefinite") => OnClick
        Some(_) => AfterPrevious
        None => OnClick
      }
  }
}

///|
fn animation_paragraph_from_par(par : @xml.XmlElement) -> Int32? {
  let ranges : Array[@xml.XmlElement] = []
  collect_named_elements(par, "pRg", ranges)
  match ranges {
    [range, ..] =>
      match xml_attr(range, "st") {
        Some(value) => Some(@string.parse_int(value) catch { _ => 0 })
        None => Some(0)
      }
    [] => None
  }
}

///|
fn timing_animations(timing : @xml.XmlElement) -> (Array[MoAnimation], String?) {
  let pars : Array[@xml.XmlElement] = []
  collect_named_elements(timing, "par", pars)
  let animations : Array[MoAnimation] = []
  let mut unsupported = 0
  for par in pars {
    let ctn = match xml_child(par, "cTn") {
      Some(value) => value
      None => continue
    }
    let preset_class = xml_attr(ctn, "presetClass").unwrap_or("")
    if preset_class == "" {
      continue
    }
    let target_shape_id = match first_named_descendant(par, "spTgt") {
      Some(target) =>
        match xml_attr(target, "spid") {
          Some(value) => @string.parse_int(value) catch { _ => 0 }
          None => 0
        }
      None => 0
    }
    let effect = anim_effect_from_par(ctn, preset_class)
    let label = match effect {
      Unsupported(value) => value
      _ => ""
    }
    let diagnostic = if label == "" {
      None
    } else {
      unsupported = unsupported + 1
      Some("未识别动画：" + label + "（原 XML 已保留）")
    }
    animations.push({
      step: animations.length(),
      target_shape_id,
      effect,
      start: anim_start_from_par(ctn),
      duration_ms: anim_duration_from_par(par),
      delay_ms: anim_delay_from_par(par),
      paragraph: animation_paragraph_from_par(ctn),
      diagnostic,
    })
  }
  (
    animations,
    if unsupported > 0 {
      Some(
        "已有动画含未识别 step；M4 只保留原 XML，不提供再次编辑",
      )
    } else {
      None
    },
  )
}

///|
fn slide_animations(slide : @slide.Slide) -> (Array[MoAnimation], String?) {
  match slide.timing {
    Some(timeline) => typed_timeline_animations(timeline)
    None =>
      match animation_timing_element(slide.extension) {
        Some(timing) => timing_animations(timing)
        None => ([], None)
      }
  }
}

///|
fn animation_to_upstream(
  animation : MoAnimation,
) -> (@slide.AnimEffect, @slide.AnimStart) raise MoOfficeError {
  let effect = match animation.effect {
    Fade => @slide.AnimEffect::Entrance(@slide.VisualEffect::Fade)
    FlyIn(Left) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::FlyIn(@slide.AnimDirection::Left),
      )
    FlyIn(Right) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::FlyIn(@slide.AnimDirection::Right),
      )
    FlyIn(Up) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::FlyIn(@slide.AnimDirection::Up),
      )
    FlyIn(Down) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::FlyIn(@slide.AnimDirection::Down),
      )
    Wipe(Left) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::Wipe(@slide.AnimDirection::Left),
      )
    Wipe(Right) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::Wipe(@slide.AnimDirection::Right),
      )
    Wipe(Up) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::Wipe(@slide.AnimDirection::Up),
      )
    Wipe(Down) =>
      @slide.AnimEffect::Entrance(
        @slide.VisualEffect::Wipe(@slide.AnimDirection::Down),
      )
    Appear => @slide.AnimEffect::Entrance(@slide.VisualEffect::Appear)
    Unsupported(label) =>
      raise EditFailed("未识别动画不可写入: " + label)
  }
  let start = match animation.start {
    OnClick => @slide.AnimStart::OnClick
    WithPrevious => @slide.AnimStart::WithPrevious
    AfterPrevious => @slide.AnimStart::AfterPrevious
  }
  (effect, start)
}

///|
fn timeline_from_animations(
  animations : Array[MoAnimation],
) -> @slide.Timeline raise MoOfficeError {
  let mut timeline = @slide.Timeline::new()
  for animation in animations {
    let (effect, start) = animation_to_upstream(animation)
    let duration = animation.duration_ms
    timeline = match animation.paragraph {
      Some(paragraph) =>
        match start {
          @slide.AnimStart::OnClick =>
            timeline.on_click(
              effect,
              animation.target_shape_id,
              paragraph~,
              duration_ms=duration,
            )
          @slide.AnimStart::WithPrevious =>
            timeline.with_previous(
              effect,
              animation.target_shape_id,
              paragraph~,
              duration_ms=duration,
            )
          @slide.AnimStart::AfterPrevious =>
            timeline.after_previous(
              effect,
              animation.target_shape_id,
              paragraph~,
              duration_ms=duration,
            )
        }
      None =>
        match start {
          @slide.AnimStart::OnClick =>
            timeline.on_click(
              effect,
              animation.target_shape_id,
              duration_ms=duration,
            )
          @slide.AnimStart::WithPrevious =>
            timeline.with_previous(
              effect,
              animation.target_shape_id,
              duration_ms=duration,
            )
          @slide.AnimStart::AfterPrevious =>
            timeline.after_previous(
              effect,
              animation.target_shape_id,
              duration_ms=duration,
            )
        }
    }
  }
  timeline
}

///|
fn slide_for_edit(
  document : PptxDocument,
  slide_index : Int32,
) -> @slide.Slide raise MoOfficeError {
  if slide_index < 0 || slide_index >= document.slides_data.length() {
    raise EditFailed("slide index \{slide_index} is out of range")
  }
  document.prs.slides()[slide_index] catch {
    error => raise EditFailed(error.to_string())
  }
}

///|
fn update_table_in_shape(
  shape : @slide.Shape,
  update : (@slide.Table) -> @slide.Table raise MoOfficeError,
) -> @slide.Shape raise MoOfficeError {
  match shape {
    @slide.GraphicFrame(value) =>
      match value.content {
        @slide.TableContent(table) =>
          @slide.GraphicFrame({
            ..value,
            content: @slide.TableContent(update(table)),
          })
        _ => raise EditFailed("目标 graphic frame 不是表格")
      }
    _ => raise EditFailed("目标形状不是表格")
  }
}

///|
fn update_table_in_slide(
  document : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  update : (@slide.Table) -> @slide.Table raise MoOfficeError,
) -> PptxDocument raise MoOfficeError {
  let slide = document_slide_at(document, slide_index)
  let mut found = false
  for shape in slide.shapes {
    if shape.id == shape_id {
      match shape.kind {
        MoShapeKind::Table => found = true
        _ => ()
      }
    }
  }
  if !found {
    raise EditFailed("表格 shape 不存在: " + shape_id.to_string())
  }
  let mut failure : MoOfficeError? = None
  document.prs.update_shape_by_id_mut(slide_index, shape_id, shape => {
    update_table_in_shape(shape, update) catch {
      error => {
        failure = Some(error)
        shape
      }
    }
  }) catch {
    error => raise EditFailed(error.to_string())
  }
  match failure {
    Some(error) => raise error
    None => ()
  }
  refresh_document(document)
}

///|
fn empty_table_cell() -> @slide.TableCell {
  @slide.TableCell::empty()
}

///|
/// Build cell text as one paragraph per newline, preserving the first run's
/// font/size/color and the first paragraph's properties when readable.
fn table_cell_text_body(
  existing : @slide.TextBody?,
  text : String,
) -> @slide.TextBody {
  let mut run_properties = @slide.RunProperties::default()
  let mut paragraph_properties = @slide.ParagraphProperties::default()
  match existing {
    Some(body) =>
      match body.paragraphs {
        [paragraph, ..] => {
          paragraph_properties = paragraph.properties
          match paragraph.content {
            [@slide.RunContent(run), ..] => run_properties = run.properties
            _ =>
              match paragraph.end_run_properties {
                Some(value) => run_properties = value
                None => ()
              }
          }
        }
        [] => ()
      }
    None => ()
  }
  let paragraphs : Array[@slide.Paragraph] = []
  for line_view in text.split("\n") {
    let line = line_view.to_owned()
    paragraphs.push(
      @slide.Paragraph::of_styled_text(line, run_properties).with_properties(
        paragraph_properties,
      ),
    )
  }
  @slide.TextBody::of_paragraphs(paragraphs)
}

///|
pub fn PptxDocument::insert_table(
  self : PptxDocument,
  slide_index : Int32,
  rows : Int32,
  cols : Int32,
  frame : MoFrame,
) -> (PptxDocument, Int32) raise MoOfficeError {
  if rows < 1 || cols < 1 {
    raise EditFailed("表格至少需要 1 行 1 列")
  }
  if frame.cx_emu <= 0L || frame.cy_emu <= 0L {
    raise EditFailed("表格 frame 尺寸必须为正")
  }
  let rows_i = rows
  let cols_i = cols
  let col_width = @units.Emu(frame.cx_emu / cols_i.to_int64())
  let row_height = @units.Emu(frame.cy_emu / rows_i.to_int64())
  let table = @slide.Table::of_grid(rows~, cols~, col_width~, row_height~)
  let graphic_frame = @slide.GraphicFrame::of_table(
    id=0,
    name="Table",
    x=@units.Emu(frame.x_emu),
    y=@units.Emu(frame.y_emu),
    cx=@units.Emu(frame.cx_emu),
    cy=@units.Emu(frame.cy_emu),
    table,
  )
  let slide = slide_for_edit(self, slide_index)
  let updated = slide.with_shape_auto_id(@slide.GraphicFrame(graphic_frame))
  let new_id = match
    @slide.Shape::id(updated.shapes[updated.shapes.length() - 1]) {
    Some(id) => id
    None => raise EditFailed("inserted table has no id")
  }
  self.prs.update_slide_mut(slide_index, updated) catch {
    error => raise EditFailed(error.to_string())
  }
  (refresh_document(self), new_id)
}

///|
pub fn PptxDocument::edit_table_cell(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  row : Int32,
  col : Int32,
  text : String,
) -> PptxDocument raise MoOfficeError {
  if row < 0 || col < 0 {
    raise EditFailed("cell 坐标不能为负")
  }
  update_table_in_slide(self, slide_index, shape_id, table => {
    if row >= table.rows.length() {
      raise EditFailed("cell 行超出范围: " + row.to_string())
    }
    let target_row = table.rows[row]
    if col >= target_row.cells.length() {
      raise EditFailed("cell 列超出范围: " + col.to_string())
    }
    let target = target_row.cells[col]
    if target.h_merge || target.v_merge {
      raise EditFailed(
        "covered cell 在 M4 只读，不能在合并区域内编辑",
      )
    }
    let cells : Array[@slide.TableCell] = []
    for index, cell in target_row.cells {
      if index == col {
        cells.push({
          ..cell,
          text_body: Some(table_cell_text_body(cell.text_body, text)),
        })
      } else {
        cells.push(cell)
      }
    }
    let rows : Array[@slide.TableRow] = []
    for index, item in table.rows {
      if index == row {
        rows.push(@slide.TableRow::with_cells(item, cells))
      } else {
        rows.push(item)
      }
    }
    { ..table, rows, }
  })
}

///|
fn table_has_merge(table : @slide.Table) -> Bool {
  for row in table.rows {
    for cell in row.cells {
      if cell.grid_span > 1 || cell.row_span > 1 || cell.h_merge || cell.v_merge {
        return true
      }
    }
  }
  false
}

///|
pub fn PptxDocument::insert_table_row(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  after_row : Int32,
) -> PptxDocument raise MoOfficeError {
  update_table_in_slide(self, slide_index, shape_id, table => {
    if table_has_merge(table) {
      raise EditFailed("M4 合并表格只读结构：不能增删行列")
    }
    if after_row < -1 || after_row >= table.rows.length() {
      raise EditFailed("行索引超出范围: " + after_row.to_string())
    }
    let height = if table.rows.length() > 0 {
      table.rows[(after_row + 1).clamp(min=0, max=table.rows.length() - 1)].height
    } else {
      @units.Emu(370840L)
    }
    let cells : Array[@slide.TableCell] = []
    for _ in 0..<table.grid.length() {
      cells.push(empty_table_cell())
    }
    let row = @slide.TableRow::of_cells(cells, height~)
    let rows = table.rows.copy()
    rows.insert(after_row + 1, row)
    { ..table, rows, }
  })
}

///|
pub fn PptxDocument::delete_table_row(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  row : Int32,
) -> PptxDocument raise MoOfficeError {
  update_table_in_slide(self, slide_index, shape_id, table => {
    if table_has_merge(table) {
      raise EditFailed("M4 合并表格只读结构：不能增删行列")
    }
    if table.rows.length() <= 1 {
      raise EditFailed("表格至少需要 1 行")
    }
    if row < 0 || row >= table.rows.length() {
      raise EditFailed("行索引超出范围: " + row.to_string())
    }
    let rows = table.rows.copy()
    let _ = rows.remove(row)
    { ..table, rows, }
  })
}

///|
pub fn PptxDocument::insert_table_column(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  after_col : Int32,
) -> PptxDocument raise MoOfficeError {
  update_table_in_slide(self, slide_index, shape_id, table => {
    if table_has_merge(table) {
      raise EditFailed("M4 合并表格只读结构：不能增删行列")
    }
    if after_col < -1 || after_col >= table.grid.length() {
      raise EditFailed("列索引超出范围: " + after_col.to_string())
    }
    let width = if table.grid.length() > 0 {
      table.grid[(after_col + 1).clamp(min=0, max=table.grid.length() - 1)]
    } else {
      @units.Emu(914400L)
    }
    let grid = table.grid.copy()
    grid.insert(after_col + 1, width)
    let rows : Array[@slide.TableRow] = []
    for row in table.rows {
      let cells = row.cells.copy()
      cells.insert(after_col + 1, empty_table_cell())
      rows.push(@slide.TableRow::with_cells(row, cells))
    }
    { ..table, grid, rows, }
  })
}

///|
pub fn PptxDocument::delete_table_column(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  col : Int32,
) -> PptxDocument raise MoOfficeError {
  update_table_in_slide(self, slide_index, shape_id, table => {
    if table_has_merge(table) {
      raise EditFailed("M4 合并表格只读结构：不能增删行列")
    }
    if table.grid.length() <= 1 {
      raise EditFailed("表格至少需要 1 列")
    }
    if col < 0 || col >= table.grid.length() {
      raise EditFailed("列索引超出范围: " + col.to_string())
    }
    let grid = table.grid.copy()
    let _ = grid.remove(col)
    let rows : Array[@slide.TableRow] = []
    for row in table.rows {
      let cells = row.cells.copy()
      if col < cells.length() {
        let _ = cells.remove(col)
      }
      rows.push(@slide.TableRow::with_cells(row, cells))
    }
    { ..table, grid, rows, }
  })
}

///|
pub fn PptxDocument::set_table_column_width(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  col : Int32,
  width_emu : Int64,
) -> PptxDocument raise MoOfficeError {
  if width_emu <= 0L {
    raise EditFailed("列宽必须为正数")
  }
  if width_emu > 91440000L {
    raise EditFailed("列宽超过 100 英寸上限")
  }
  update_table_in_slide(self, slide_index, shape_id, table => {
    if col < 0 || col >= table.grid.length() {
      raise EditFailed("列索引超出范围: " + col.to_string())
    }
    let grid : Array[@units.Emu] = []
    for index, width in table.grid {
      if index == col {
        grid.push(@units.Emu(width_emu))
      } else {
        grid.push(width)
      }
    }
    { ..table, grid, }
  })
}

///|
fn slide_with_animations_for_edit(
  document : PptxDocument,
  slide_index : Int32,
  animations : Array[MoAnimation],
) -> PptxDocument raise MoOfficeError {
  let slide = slide_for_edit(document, slide_index)
  let timeline = timeline_from_animations(animations)
  let updated = slide.with_animations(timeline)
  document.prs.update_slide_mut(slide_index, updated) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(document)
}

///|
fn animations_are_editable(animations : Array[MoAnimation]) -> Bool {
  for animation in animations {
    match animation.effect {
      Unsupported(_) => return false
      _ => ()
    }
  }
  true
}

///|
pub fn PptxDocument::add_animation(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  effect : MoAnimEffect,
  start : MoAnimStart,
  duration_ms : Int32,
  paragraph : Int32?,
) -> PptxDocument raise MoOfficeError {
  let slide = document_slide_at(self, slide_index)
  let mut found = false
  for shape in slide.shapes {
    if shape.id == shape_id {
      found = true
    }
  }
  if !found {
    raise EditFailed("动画目标形状不存在: " + shape_id.to_string())
  }
  if duration_ms < 200 || duration_ms > 2000 {
    raise EditFailed("动画时长必须在 200–2000ms")
  }
  let existing = slide.animations
  if !animations_are_editable(existing) {
    raise EditFailed(
      "已有未识别动画为只读，不能安全追加 typed timeline",
    )
  }
  match effect {
    Unsupported(label) =>
      raise EditFailed("未识别动画不可新增: " + label)
    _ => ()
  }
  let animations = existing.copy()
  animations.push({
    step: animations.length(),
    target_shape_id: shape_id,
    effect,
    start,
    duration_ms,
    delay_ms: 0,
    paragraph,
    diagnostic: None,
  })
  slide_with_animations_for_edit(self, slide_index, animations)
}

///|
pub fn PptxDocument::remove_animations_for_shape(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
) -> PptxDocument raise MoOfficeError {
  let slide = document_slide_at(self, slide_index)
  let existing = slide.animations
  if !animations_are_editable(existing) {
    raise EditFailed(
      "已有未识别动画为只读，不能安全删除动画",
    )
  }
  let remaining : Array[MoAnimation] = []
  for animation in existing {
    if animation.target_shape_id != shape_id {
      remaining.push({ ..animation, step: remaining.length(), })
    }
  }
  slide_with_animations_for_edit(self, slide_index, remaining)
}

///|
pub fn PptxDocument::remove_animation_at(
  self : PptxDocument,
  slide_index : Int32,
  step : Int32,
) -> PptxDocument raise MoOfficeError {
  let slide = document_slide_at(self, slide_index)
  let existing = slide.animations
  if !animations_are_editable(existing) {
    raise EditFailed(
      "已有未识别动画为只读，不能安全删除动画",
    )
  }
  if step < 0 || step >= existing.length() {
    raise EditFailed("动画 step 超出范围: " + step.to_string())
  }
  let remaining : Array[MoAnimation] = []
  for index, animation in existing {
    if index != step {
      remaining.push({ ..animation, step: remaining.length(), })
    }
  }
  slide_with_animations_for_edit(self, slide_index, remaining)
}

///|
fn document_slide_at(
  document : PptxDocument,
  slide_index : Int32,
) -> MoSlide raise MoOfficeError {
  if slide_index < 0 || slide_index >= document.slides_data.length() {
    raise EditFailed("slide index \{slide_index} is out of range")
  }
  document.slides_data[slide_index]
}
