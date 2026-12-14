///|
/// Structural table edits. Every command rewrites only the target `w:tbl`
/// fragment through the splice layer; all sibling parts, media, headers,
/// footers, page setup, and unknown archive entries stay untouched.

///|
priv struct TableEditContext {
  part : String
  data : BytesView
  start : Int32
  end : Int32
  namespaces : Map[String, String]
  raw : RawTable
}

///|
fn xml_with_children(
  element : @xml.XmlElement,
  children : Array[@xml.XmlNode],
) -> @xml.XmlElement {
  { ..element, children, }
}

///|
fn prefix_for_uri(namespaces : Map[String, String], uri : String) -> String? {
  let mut found : String? = None
  for prefix, value in namespaces {
    if value == uri {
      found = Some(prefix)
    }
  }
  found
}

///|
fn declark_name(name : String, namespaces : Map[String, String]) -> String {
  if name == "" || name.code_unit_at(0) != '{' {
    return name
  }
  let units = name.code_units()
  let mut close = -1
  let mut index = 1
  while index < units.length() {
    if units[index].to_int() == '}'.to_int() {
      close = index
      break
    }
    index = index + 1
  }
  if close <= 1 || close + 1 >= units.length() {
    return name
  }
  let uri = name[1:close].to_owned()
  let local_part = name[close + 1:].to_owned()
  match prefix_for_uri(namespaces, uri) {
    Some(prefix) if prefix != "" => prefix + ":" + local_part
    Some(_) => local_part
    None => name
  }
}

///|
fn declark_element(
  element : @xml.XmlElement,
  namespaces : Map[String, String],
) -> @xml.XmlElement {
  let attributes : Map[String, String] = Map([])
  for name, value in element.attributes {
    attributes[declark_name(name, namespaces)] = value
  }
  let children : Array[@xml.XmlNode] = []
  for child in element.children {
    match child {
      @xml.XmlElement(value) =>
        children.push(@xml.XmlElement(declark_element(value, namespaces)))
      @xml.XmlText(_) => children.push(child)
    }
  }
  @xml.xml_element(
    declark_name(element.name, namespaces),
    attributes~,
    children~,
  )
}

///|
fn child_index_of(
  element : @xml.XmlElement,
  name : String,
  ordinal : Int32,
) -> Int32 {
  let mut seen = -1
  for index, child in element.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == name {
          seen = seen + 1
          if seen == ordinal {
            return index
          }
        }
      @xml.XmlText(_) => ()
    }
  }
  -1
}

///|
fn replace_child_at(
  element : @xml.XmlElement,
  index : Int32,
  replacement : @xml.XmlNode,
) -> @xml.XmlElement {
  if index < 0 || index >= element.children.length() {
    return element
  }
  let children = element.children.copy()
  children[index.to_int()] = replacement
  xml_with_children(element, children)
}

///|
fn insert_child_at(
  element : @xml.XmlElement,
  index : Int32,
  node : @xml.XmlNode,
) -> @xml.XmlElement {
  let children : Array[@xml.XmlNode] = []
  let at = index.clamp(min=0, max=element.children.length())
  for child_index, child in element.children {
    if child_index == at {
      children.push(node)
    }
    children.push(child)
  }
  if at == element.children.length() {
    children.push(node)
  }
  xml_with_children(element, children)
}

///|
fn remove_child_at(element : @xml.XmlElement, index : Int32) -> @xml.XmlElement {
  if index < 0 || index >= element.children.length() {
    return element
  }
  let children : Array[@xml.XmlNode] = []
  for child_index, child in element.children {
    if child_index != index {
      children.push(child)
    }
  }
  xml_with_children(element, children)
}

///|
fn xml_node_element(
  name : String,
  attributes~ : Map[String, String] = Map([]),
  children~ : Array[@xml.XmlNode] = [],
) -> @xml.XmlNode {
  @xml.XmlElement(@xml.xml_element(name, attributes~, children~))
}

///|
fn tcpr_rank(name : String) -> Int32 {
  match name {
    "cnfStyle" => 0
    "tcW" => 1
    "gridSpan" => 2
    "hMerge" => 3
    "vMerge" => 4
    "tcBorders" => 5
    "shd" => 6
    "noWrap" => 7
    "tcMar" => 8
    "textDirection" => 9
    "tcFitText" => 10
    "vAlign" => 11
    "hideMark" => 12
    _ => 100
  }
}

///|
fn trpr_rank(name : String) -> Int32 {
  match name {
    "cnfStyle" => 0
    "divId" => 1
    "gridBefore" => 2
    "gridAfter" => 3
    "wBefore" => 4
    "wAfter" => 5
    "cantSplit" => 6
    "trHeight" => 7
    "tblHeader" => 8
    "tblCellSpacing" => 9
    "jc" => 10
    "hidden" => 11
    _ => 100
  }
}

///|
fn ppr_rank(name : String) -> Int32 {
  match name {
    "pStyle" => 0
    "keepNext" => 1
    "keepLines" => 2
    "pageBreakBefore" => 3
    "framePr" => 4
    "widowControl" => 5
    "numPr" => 6
    "suppressLineNumbers" => 7
    "pBdr" => 8
    "shd" => 9
    "tabs" => 10
    "suppressAutoHyphens" => 11
    "kinsoku" => 12
    "wordWrap" => 13
    "overflowPunct" => 14
    "topLinePunct" => 15
    "autoSpaceDE" => 16
    "autoSpaceDN" => 17
    "bidi" => 18
    "adjustRightInd" => 19
    "snapToGrid" => 20
    "spacing" => 21
    "ind" => 22
    "contextualSpacing" => 23
    "mirrorIndents" => 24
    "suppressOverlap" => 25
    "jc" => 26
    "textDirection" => 27
    _ => 100
  }
}

///|
fn set_ordered_child(
  element : @xml.XmlElement,
  name : String,
  rank : (String) -> Int32,
  child : @xml.XmlElement?,
) -> @xml.XmlElement {
  let children : Array[@xml.XmlNode] = []
  let target_rank = match child {
    Some(value) => rank(xml_local_name(value.name))
    None => -1
  }
  let mut emitted = false
  for existing in element.children {
    match existing {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == name {
          if !emitted {
            match child {
              Some(new_child) => children.push(@xml.XmlElement(new_child))
              None => ()
            }
            emitted = true
          }
        } else if child is Some(_) &&
          !emitted &&
          rank(xml_local_name(value.name)) > target_rank {
          match child {
            Some(new_child) => children.push(@xml.XmlElement(new_child))
            None => ()
          }
          emitted = true
          children.push(existing)
        } else {
          children.push(existing)
        }
      @xml.XmlText(_) => children.push(existing)
    }
  }
  if child is Some(_) && !emitted {
    match child {
      Some(new_child) => children.push(@xml.XmlElement(new_child))
      None => ()
    }
  }
  xml_with_children(element, children)
}

///|
fn set_tcpr_child(
  cell : @xml.XmlElement,
  name : String,
  child : @xml.XmlElement?,
) -> @xml.XmlElement {
  let properties = match xml_first_child(cell, "tcPr") {
    Some(value) => value
    None => {
      if child is None {
        return cell
      }
      let container = @xml.xml_element("w:tcPr")
      let cell_with_pr = insert_child_at(cell, 0, @xml.XmlElement(container))
      match xml_first_child(cell_with_pr, "tcPr") {
        Some(value) => value
        None => return cell
      }
    }
  }
  let updated = set_ordered_child(properties, name, tcpr_rank, child)
  let index = child_index_of(cell, "tcPr", 0)
  if index < 0 {
    insert_child_at(cell, 0, @xml.XmlElement(updated))
  } else {
    replace_child_at(cell, index, @xml.XmlElement(updated))
  }
}

///|
fn set_trpr_child(
  row : @xml.XmlElement,
  name : String,
  child : @xml.XmlElement?,
) -> @xml.XmlElement {
  let properties = match xml_first_child(row, "trPr") {
    Some(value) => value
    None => {
      if child is None {
        return row
      }
      let container = @xml.xml_element("w:trPr")
      let row_with_pr = insert_child_at(row, 0, @xml.XmlElement(container))
      match xml_first_child(row_with_pr, "trPr") {
        Some(value) => value
        None => return row
      }
    }
  }
  let updated = set_ordered_child(properties, name, trpr_rank, child)
  let index = child_index_of(row, "trPr", 0)
  if index < 0 {
    insert_child_at(row, 0, @xml.XmlElement(updated))
  } else {
    replace_child_at(row, index, @xml.XmlElement(updated))
  }
}

///|
fn set_table_property_child(
  table : @xml.XmlElement,
  name : String,
  child : @xml.XmlElement,
) -> @xml.XmlElement {
  let properties = match xml_first_child(table, "tblPr") {
    Some(value) => value
    None => {
      let container = @xml.xml_element("w:tblPr")
      let table_with_pr = insert_child_at(table, 0, @xml.XmlElement(container))
      match xml_first_child(table_with_pr, "tblPr") {
        Some(value) => value
        None => return table
      }
    }
  }
  let updated = set_ordered_child(
    properties,
    name,
    fn(local_name) {
      match local_name {
        "tblStyle" => 0
        "tblpPr" => 1
        "tblOverlap" => 2
        "bidiVisual" => 3
        "tblStyleRowBandSize" => 4
        "tblStyleColBandSize" => 5
        "tblW" => 6
        "jc" => 7
        "tblCellSpacing" => 8
        "tblInd" => 9
        "tblBorders" => 10
        "shd" => 11
        "tblLayout" => 12
        "tblCellMar" => 13
        "tblLook" => 14
        _ => 100
      }
    },
    Some(child),
  )
  let index = child_index_of(table, "tblPr", 0)
  if index < 0 {
    insert_child_at(table, 0, @xml.XmlElement(updated))
  } else {
    replace_child_at(table, index, @xml.XmlElement(updated))
  }
}

///|
fn set_grid_span(cell : @xml.XmlElement, span : Int32) -> @xml.XmlElement {
  if span <= 1 {
    set_tcpr_child(cell, "gridSpan", None)
  } else {
    set_tcpr_child(
      cell,
      "gridSpan",
      Some(
        @xml.xml_element("w:gridSpan", attributes={ "w:val": span.to_string() }),
      ),
    )
  }
}

///|
fn set_vmerge(cell : @xml.XmlElement, value : MoDocVMerge) -> @xml.XmlElement {
  match value {
    NotMerged => set_tcpr_child(cell, "vMerge", None)
    MergeStart =>
      set_tcpr_child(
        cell,
        "vMerge",
        Some(@xml.xml_element("w:vMerge", attributes={ "w:val": "restart" })),
      )
    MergeContinue =>
      set_tcpr_child(cell, "vMerge", Some(@xml.xml_element("w:vMerge")))
  }
}

///|
fn set_cell_width(cell : @xml.XmlElement, twips : Int32) -> @xml.XmlElement {
  set_tcpr_child(
    cell,
    "tcW",
    Some(
      @xml.xml_element("w:tcW", attributes={
        "w:w": twips.to_string(),
        "w:type": "dxa",
      }),
    ),
  )
}

///|
fn set_row_height_value(
  row : @xml.XmlElement,
  height_pt : Double,
  rule : MoDocHeightRule,
) -> @xml.XmlElement raise MoDocxError {
  if !height_pt.is_finite() || height_pt < 0.0 {
    raise Unsupported("行高必须是有限的非负数")
  }
  let twips = (height_pt * 20.0).round().to_int()
  if twips > 1_000_000 {
    raise Unsupported("行高超出 DOCX twip 安全范围")
  }
  set_trpr_child(
    row,
    "trHeight",
    Some(
      @xml.xml_element("w:trHeight", attributes={
        "w:val": twips.to_string(),
        "w:hRule": rule.to_ooxml(),
      }),
    ),
  )
}

///|
fn empty_paragraph() -> @xml.XmlElement {
  @xml.xml_element("w:p", children=[
    @xml.XmlElement(
      @xml.xml_element("w:r", children=[
        @xml.XmlElement(
          @xml.xml_element("w:t", attributes={ "xml:space": "preserve" }),
        ),
      ]),
    ),
  ])
}

///|
fn empty_cell() -> @xml.XmlElement {
  @xml.xml_element("w:tc", children=[@xml.XmlElement(empty_paragraph())])
}

///|
fn continuation_cell(span : Int32) -> @xml.XmlElement {
  let cell = empty_cell()
  let cell = set_grid_span(cell, span)
  set_vmerge(cell, MergeContinue)
}

///|
fn text_nodes_are_empty(element : @xml.XmlElement) -> Bool {
  for child in element.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == "t" {
          match value.children {
            [@xml.XmlText(text)] => if text != "" { return false }
            _ => ()
          }
        } else if !text_nodes_are_empty(value) {
          return false
        }
      @xml.XmlText(text) => if text != "" { return false }
    }
  }
  true
}

///|
fn cell_has_text(cell : @xml.XmlElement) -> Bool {
  !text_nodes_are_empty(cell)
}

///|
fn cell_paragraph_nodes(cell : @xml.XmlElement) -> Array[@xml.XmlNode] {
  let paragraphs : Array[@xml.XmlNode] = []
  for child in cell.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == "p" && !text_nodes_are_empty(value) {
          paragraphs.push(@xml.XmlElement(value))
        }
      @xml.XmlText(_) => ()
    }
  }
  paragraphs
}

///|
fn append_children(
  element : @xml.XmlElement,
  extra : Array[@xml.XmlNode],
) -> @xml.XmlElement {
  let children = element.children.copy()
  for node in extra {
    children.push(node)
  }
  xml_with_children(element, children)
}

///|
fn table_grid_widths_for_edit(raw : RawTable) -> Array[Int32] {
  let widths : Array[Int32] = []
  let mut known = 0
  for index in 0..<raw.columns {
    match raw.grid_twips.get(index.to_int()) {
      Some(value) if value > 0 => {
        widths.push(value)
        known = known + value
      }
      _ => widths.push(0)
    }
  }
  let fallback = if raw.columns > 0 {
    let average = known / raw.columns
    if average > 0 {
      average
    } else {
      1440
    }
  } else {
    1440
  }
  for index in 0..<raw.columns {
    if widths[index.to_int()] <= 0 {
      widths[index.to_int()] = fallback
    }
  }
  widths
}

///|
fn grid_child_node(width : Int32) -> @xml.XmlNode {
  xml_node_element("w:gridCol", attributes=Map([("w:w", width.to_string())]))
}

///|
fn set_table_grid(
  table : @xml.XmlElement,
  widths : Array[Int32],
) -> @xml.XmlElement {
  let children : Array[@xml.XmlNode] = []
  for width in widths {
    children.push(grid_child_node(width))
  }
  match xml_first_child(table, "tblGrid") {
    Some(grid) => {
      let index = child_index_of(table, "tblGrid", 0)
      let replacement = @xml.XmlElement(xml_with_children(grid, children))
      replace_child_at(table, index, replacement)
    }
    None => {
      let grid = @xml.xml_element("w:tblGrid", children~)
      let after = match xml_first_child(table, "tblPr") {
        Some(_) => child_index_of(table, "tblPr", 0) + 1
        None => 0
      }
      insert_child_at(table, after, @xml.XmlElement(grid))
    }
  }
}

///|
fn width_of_span(widths : Array[Int32], start : Int32, span : Int32) -> Int32 {
  let mut total = 0
  for offset in 0..<span {
    let index = start + offset
    if index >= 0 && index < widths.length() {
      total = total + widths[index.to_int()]
    }
  }
  total
}

///|
fn update_cell_widths(
  table : @xml.XmlElement,
  widths : Array[Int32],
) -> @xml.XmlElement {
  let rows = xml_direct_children(table, "tr")
  let mut updated = table
  for row_index, row in rows {
    let cells = xml_direct_children(row, "tc")
    let mut column = 0
    let new_cells : Array[@xml.XmlElement] = []
    for cell in cells {
      let span = cell_grid_span(cell)
      let cell_width = width_of_span(widths, column, span)
      new_cells.push(set_cell_width(cell, cell_width))
      column = column + span
    }
    let new_children : Array[@xml.XmlNode] = []
    let mut cell_cursor = 0
    for child in row.children {
      match child {
        @xml.XmlElement(value) =>
          if xml_local_name(value.name) == "tc" {
            if cell_cursor < new_cells.length() {
              new_children.push(
                @xml.XmlElement(new_cells[cell_cursor.to_int()]),
              )
              cell_cursor = cell_cursor + 1
            }
          } else {
            new_children.push(child)
          }
        @xml.XmlText(_) => new_children.push(child)
      }
    }
    updated = replace_child_at(
      updated,
      child_index_of(updated, "tr", row_index),
      @xml.XmlElement(xml_with_children(row, new_children)),
    )
  }
  let total = width_of_span(widths, 0, widths.length())
  let with_width = set_table_property_child(
    updated,
    "tblW",
    @xml.xml_element("w:tblW", attributes={
      "w:w": total.to_string(),
      "w:type": "dxa",
    }),
  )
  set_table_property_child(
    with_width,
    "tblLayout",
    @xml.xml_element("w:tblLayout", attributes={ "w:type": "fixed" }),
  )
}

///|
fn apply_table_metrics(
  table : @xml.XmlElement,
  widths : Array[Int32],
) -> @xml.XmlElement {
  update_cell_widths(set_table_grid(table, widths), widths)
}

///|
fn set_paragraph_alignment_xml(
  paragraph : @xml.XmlElement,
  align : MoDocAlign,
) -> @xml.XmlElement {
  let properties = match xml_first_child(paragraph, "pPr") {
    Some(value) => value
    None => {
      let container = @xml.xml_element("w:pPr")
      let paragraph = insert_child_at(paragraph, 0, @xml.XmlElement(container))
      match xml_first_child(paragraph, "pPr") {
        Some(value) => value
        None => return paragraph
      }
    }
  }
  let value = match align.to_ooxml() {
    Some(value) => value
    None => "left"
  }
  let updated = set_ordered_child(
    properties,
    "jc",
    ppr_rank,
    Some(@xml.xml_element("w:jc", attributes={ "w:val": value })),
  )
  let index = child_index_of(paragraph, "pPr", 0)
  if index < 0 {
    insert_child_at(paragraph, 0, @xml.XmlElement(updated))
  } else {
    replace_child_at(paragraph, index, @xml.XmlElement(updated))
  }
}

///|
fn raw_cell_at(raw : RawTable, row : Int32, column : Int32) -> RawTableCell? {
  for cell in raw.cells {
    if cell.row == row && cell.column == column {
      return Some(cell)
    }
  }
  None
}

///|
fn raw_origin_at(raw : RawTable, row : Int32, column : Int32) -> RawTableCell? {
  match raw_cell_at(raw, row, column) {
    Some(cell) =>
      if cell.covered {
        raw_cell_at(raw, cell.origin_row, cell.origin_col)
      } else {
        Some(cell)
      }
    None => None
  }
}

///|
fn replace_cell_in_row(
  row : @xml.XmlElement,
  column : Int32,
  replacement : @xml.XmlElement?,
) -> @xml.XmlElement {
  let cells = xml_direct_children(row, "tc")
  let mut tracked = 0
  let mut replaced = false
  let new_children : Array[@xml.XmlNode] = []
  for child in row.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == "tc" {
          if tracked == column && !replaced {
            replaced = true
            match replacement {
              Some(cell) => new_children.push(@xml.XmlElement(cell))
              None => ()
            }
          } else {
            new_children.push(child)
          }
          tracked = tracked + cell_grid_span(value)
        } else {
          new_children.push(child)
        }
      @xml.XmlText(_) => new_children.push(child)
    }
  }
  let _ = cells
  xml_with_children(row, new_children)
}

///|
fn replace_row_at(
  table : @xml.XmlElement,
  row_index : Int32,
  row : @xml.XmlElement,
) -> @xml.XmlElement {
  let index = child_index_of(table, "tr", row_index)
  replace_child_at(table, index, @xml.XmlElement(row))
}

///|
fn insert_row_at(
  table : @xml.XmlElement,
  row_index : Int32,
  row : @xml.XmlElement,
) -> @xml.XmlElement {
  let index = child_index_of(table, "tr", row_index)
  if index < 0 {
    let rows = xml_direct_children(table, "tr")
    let fallback = if rows.length() > 0 {
      child_index_of(table, "tr", rows.length() - 1)
    } else {
      table.children.length() - 1
    }
    insert_child_at(table, fallback + 1, @xml.XmlElement(row))
  } else {
    insert_child_at(table, index, @xml.XmlElement(row))
  }
}

///|
fn remove_row_at(table : @xml.XmlElement, row_index : Int32) -> @xml.XmlElement {
  remove_child_at(table, child_index_of(table, "tr", row_index))
}

///|
fn merge_crossing_row(
  raw : RawTable,
  insertion_row : Int32,
) -> Array[RawTableCell] {
  let crossings : Array[RawTableCell] = []
  for cell in raw.cells {
    if !cell.covered &&
      cell.row < insertion_row &&
      cell.row + cell.row_span > insertion_row {
      crossings.push(cell)
    }
  }
  crossings
}

///|
fn cells_for_inserted_row(
  raw : RawTable,
  insertion_row : Int32,
) -> Array[@xml.XmlElement] {
  let cells : Array[@xml.XmlElement] = []
  let crossings = merge_crossing_row(raw, insertion_row)
  let mut column = 0
  while column < raw.columns {
    let mut crossing : RawTableCell? = None
    for origin in crossings {
      if origin.column == column {
        crossing = Some(origin)
        break
      }
    }
    match crossing {
      Some(origin) => {
        cells.push(continuation_cell(origin.grid_span))
        column = column + origin.grid_span
      }
      None => {
        let mut covered = false
        for origin in crossings {
          if column > origin.column && column < origin.column + origin.grid_span {
            covered = true
            break
          }
        }
        if !covered {
          cells.push(empty_cell())
        }
        column = column + 1
      }
    }
  }
  cells
}

///|
fn row_xml_from_cells(cells : Array[@xml.XmlElement]) -> @xml.XmlElement {
  let children : Array[@xml.XmlNode] = []
  for cell in cells {
    children.push(@xml.XmlElement(cell))
  }
  @xml.xml_element("w:tr", children~)
}

///|
fn MoDoc::table_edit_context(
  self : MoDoc,
  table_id : String,
) -> TableEditContext raise MoDocxError {
  let table = match self.table_by_id(table_id) {
    Some(value) => value
    None => raise EditFailed("表格不存在：" + table_id)
  }
  if !table.editable {
    raise Unsupported(
      table_id +
      "：表格含嵌套表格或非矩形合并，M4 结构/格式编辑只读",
    )
  }
  let (part, data) = main_story_bytes(self.annotated, self.source_bytes)
  let spans = body_table_spans(data)
  let span = match spans.get(table.index.to_int()) {
    Some(value) => value
    None => raise Unsupported(table_id + "：缺少可寻址的表格 XML span")
  }
  let namespaces = root_namespace_map(data)
  let element = parse_table_fragment(data, span.0, span.1, namespaces) catch {
    error =>
      raise EditFailed(
        table_id + "：表格 XML 解析失败：" + error.to_string(),
      )
  }
  let raw = parse_raw_table(element)
  if !raw.editable {
    raise Unsupported(
      table_id +
      "：表格含嵌套表格或非矩形合并，M4 结构/格式编辑只读",
    )
  }
  { part, data, start: span.0, end: span.1, namespaces, raw, }
}

///|
fn MoDoc::apply_table_element(
  self : MoDoc,
  context : TableEditContext,
  element : @xml.XmlElement,
) -> MoDoc raise MoDocxError {
  let element = declark_element(element, context.namespaces)
  let replacement = @xml.write_xml_fragment(
    element,
    namespaces=context.namespaces,
  )
  let plan = @splice.SplicePlan::new()
  add_xml_edit(plan, context.part, context.start, context.end, replacement)
  let patched = apply_main_part_patch(
    self.source_bytes,
    context.part,
    context.data,
    plan,
  )
  MoDoc::load(patched)
}

///|
fn require_single_row_cell(
  raw : RawTable,
  table_id : String,
  row : Int32,
  column : Int32,
) -> RawTableCell raise MoDocxError {
  if row < 0 || row >= raw.rows.length() {
    raise EditFailed(
      table_id + "：行 \{row} 超出范围 0..\{raw.rows.length() - 1}",
    )
  }
  if column < 0 || column >= raw.columns {
    raise EditFailed(
      table_id + "：列 \{column} 超出范围 0..\{raw.columns - 1}",
    )
  }
  match raw_cell_at(raw, row, column) {
    Some(value) => value
    None =>
      raise EditFailed(
        table_id + "：第 \{row} 行第 \{column} 列没有可编辑单元格",
      )
  }
}

///|
fn require_origin_cell(
  raw : RawTable,
  table_id : String,
  row : Int32,
  column : Int32,
) -> RawTableCell raise MoDocxError {
  let cell = require_single_row_cell(raw, table_id, row, column)
  if cell.covered {
    raise Unsupported(
      table_id +
      "：第 \{row} 行第 \{column} 列被合并单元格覆盖；请编辑 origin 或先拆分",
    )
  }
  cell
}

///|
pub fn MoDoc::insert_table_row(
  self : MoDoc,
  table_id : String,
  row : Int32,
  before : Bool,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  if row < 0 || row >= raw.rows.length() {
    raise EditFailed(table_id + "：当前行索引超出范围")
  }
  let insertion = if before { row } else { row + 1 }
  let cells = cells_for_inserted_row(raw, insertion)
  if cells.length() == 0 {
    raise EditFailed(table_id + "：表格没有可插入的 grid 列")
  }
  let new_row = row_xml_from_cells(cells)
  let updated = insert_row_at(context.raw.element, insertion, new_row)
  let reopened = self.apply_table_element(context, updated)
  match reopened.table_by_id(table_id) {
    Some(table) if table.rows == raw.rows.length() + 1 => reopened
    _ => raise EditFailed("插入行后表格行数读回不一致")
  }
}

///|
pub fn MoDoc::delete_table_row(
  self : MoDoc,
  table_id : String,
  row : Int32,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  if row < 0 || row >= raw.rows.length() {
    raise EditFailed(table_id + "：当前行索引超出范围")
  }
  if raw.rows.length() <= 1 {
    raise Unsupported(table_id + "：不能删除表格最后一行")
  }
  let mut table = context.raw.element
  if row + 1 < raw.rows.length() {
    let mut next_row = raw.rows[(row + 1).to_int()].element
    let mut promoted_any = false
    for origin in raw.cells {
      if origin.covered ||
        origin.row != row ||
        origin.row_span <= 1 ||
        origin.vmerge != MergeStart {
        continue
      }
      let promoted = set_vmerge(origin.element, MergeStart)
      next_row = replace_cell_in_row(next_row, origin.column, Some(promoted))
      promoted_any = true
    }
    if promoted_any {
      table = replace_row_at(table, row + 1, next_row)
    }
  }
  let updated = remove_row_at(table, row)
  let reopened = self.apply_table_element(context, updated)
  match reopened.table_by_id(table_id) {
    Some(table) if table.rows == raw.rows.length() - 1 => reopened
    _ => raise EditFailed("删除行后表格行数读回不一致")
  }
}

///|
fn insert_cell_in_row(
  row : @xml.XmlElement,
  column : Int32,
) -> (@xml.XmlElement, Bool) {
  let mut tracked = 0
  let mut inserted = false
  let new_children : Array[@xml.XmlNode] = []
  for child in row.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == "tc" {
          let span = cell_grid_span(value)
          if !inserted && column == tracked {
            new_children.push(@xml.XmlElement(empty_cell()))
            inserted = true
          }
          if !inserted && column > tracked && column < tracked + span {
            let expanded = set_grid_span(value, span + 1)
            new_children.push(@xml.XmlElement(expanded))
            tracked = tracked + span + 1
            inserted = true
          } else {
            new_children.push(child)
            tracked = tracked + span
            if !inserted && column == tracked {
              new_children.push(@xml.XmlElement(empty_cell()))
              inserted = true
              tracked = tracked + 1
            }
          }
        } else if !inserted && column == tracked {
          new_children.push(@xml.XmlElement(empty_cell()))
          inserted = true
          new_children.push(child)
        } else {
          new_children.push(child)
        }
      @xml.XmlText(_) => new_children.push(child)
    }
  }
  if !inserted {
    new_children.push(@xml.XmlElement(empty_cell()))
    inserted = true
  }
  (xml_with_children(row, new_children), inserted)
}

///|
fn delete_cell_in_row(row : @xml.XmlElement, column : Int32) -> @xml.XmlElement {
  let mut tracked = 0
  let new_children : Array[@xml.XmlNode] = []
  for child in row.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == "tc" {
          let span = cell_grid_span(value)
          if column >= tracked && column < tracked + span {
            if span > 1 {
              let shrunk = set_grid_span(value, span - 1)
              new_children.push(@xml.XmlElement(shrunk))
              tracked = tracked + span - 1
            } else {
              tracked = tracked + 1
            }
          } else {
            new_children.push(child)
            tracked = tracked + span
          }
        } else {
          new_children.push(child)
        }
      @xml.XmlText(_) => new_children.push(child)
    }
  }
  xml_with_children(row, new_children)
}

///|
fn column_width_default(widths : Array[Int32]) -> Int32 {
  let mut total = 0
  for width in widths {
    total = total + width
  }
  if widths.length() == 0 {
    1440
  } else {
    let average = total / widths.length()
    if average > 0 {
      average
    } else {
      1440
    }
  }
}

///|
pub fn MoDoc::insert_table_column(
  self : MoDoc,
  table_id : String,
  column : Int32,
  before : Bool,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  if column < 0 || column >= raw.columns {
    raise EditFailed(table_id + "：当前列索引超出范围")
  }
  let insertion = if before { column } else { column + 1 }
  let widths = table_grid_widths_for_edit(raw)
  let new_width = column_width_default(widths)
  let new_widths : Array[Int32] = []
  for index in 0..<widths.length() {
    if index == insertion {
      new_widths.push(new_width)
    }
    new_widths.push(widths[index.to_int()])
  }
  if insertion == widths.length() {
    new_widths.push(new_width)
  }
  let mut table = context.raw.element
  for row_index, row in raw.rows {
    let (updated_row, inserted) = insert_cell_in_row(row.element, insertion)
    if !inserted {
      raise EditFailed("插入列时未找到可插入的单元格位置")
    }
    table = replace_row_at(table, row_index, updated_row)
  }
  let updated = apply_table_metrics(table, new_widths)
  let reopened = self.apply_table_element(context, updated)
  match reopened.table_by_id(table_id) {
    Some(table) if table.columns == raw.columns + 1 => reopened
    _ => raise EditFailed("插入列后表格列数读回不一致")
  }
}

///|
pub fn MoDoc::delete_table_column(
  self : MoDoc,
  table_id : String,
  column : Int32,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  if column < 0 || column >= raw.columns {
    raise EditFailed(table_id + "：当前列索引超出范围")
  }
  if raw.columns <= 1 {
    raise Unsupported(table_id + "：不能删除表格最后一列")
  }
  let widths = table_grid_widths_for_edit(raw)
  let new_widths : Array[Int32] = []
  for index in 0..<widths.length() {
    if index != column {
      new_widths.push(widths[index.to_int()])
    }
  }
  let mut table = context.raw.element
  for row_index, row in raw.rows {
    let updated_row = delete_cell_in_row(row.element, column)
    table = replace_row_at(table, row_index, updated_row)
  }
  let updated = apply_table_metrics(table, new_widths)
  let reopened = self.apply_table_element(context, updated)
  match reopened.table_by_id(table_id) {
    Some(table) if table.columns == raw.columns - 1 => reopened
    _ => raise EditFailed("删除列后表格列数读回不一致")
  }
}

///|
pub fn MoDoc::set_table_column_width(
  self : MoDoc,
  table_id : String,
  column : Int32,
  width_pt : Double,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  if column < 0 || column >= raw.columns {
    raise EditFailed(table_id + "：当前列索引超出范围")
  }
  if !width_pt.is_finite() || width_pt <= 0.0 {
    raise Unsupported("列宽必须是有限正数")
  }
  let twips = (width_pt * 20.0).round().to_int()
  if twips < 20 || twips > 1_000_000 {
    raise Unsupported("列宽超出 DOCX twip 安全范围")
  }
  let widths = table_grid_widths_for_edit(raw)
  widths[column.to_int()] = twips
  let updated = apply_table_metrics(raw.element, widths)
  let reopened = self.apply_table_element(context, updated)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.grid_widths_pt.get(column.to_int()) {
        Some(value) if (value - width_pt).abs() <= 0.6 => reopened
        _ => raise EditFailed("列宽写回后读回不一致")
      }
    None => raise EditFailed("列宽写回后表格消失")
  }
}

///|
pub fn MoDoc::set_table_row_height(
  self : MoDoc,
  table_id : String,
  row : Int32,
  height_pt : Double,
  rule : MoDocHeightRule,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  if row < 0 || row >= raw.rows.length() {
    raise EditFailed(table_id + "：当前行索引超出范围")
  }
  if rule == Exact {
    raise Unsupported(
      table_id +
      "：pagelayout 不支持 hRule=exact 的行高排版；请使用至少/自动",
    )
  }
  let updated_row = set_row_height_value(
    raw.rows[row.to_int()].element,
    height_pt,
    rule,
  )
  let updated = replace_row_at(raw.element, row, updated_row)
  let reopened = self.apply_table_element(context, updated)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.row_height_pt(row) {
        Some(value) if (value - height_pt).abs() <= 0.6 => reopened
        _ => raise EditFailed("行高写回后读回不一致")
      }
    None => raise EditFailed("行高写回后表格消失")
  }
}

///|
fn merge_rect_intersects(
  r1 : Int32,
  c1 : Int32,
  r2 : Int32,
  c2 : Int32,
  cell : RawTableCell,
) -> Bool {
  let cell_r2 = cell.row + cell.row_span - 1
  let cell_c2 = cell.column + cell.grid_span - 1
  !(cell_r2 < r1 || cell.row > r2 || cell_c2 < c1 || cell.column > c2)
}

///|
fn validate_merge_range(
  raw : RawTable,
  table_id : String,
  r1 : Int32,
  c1 : Int32,
  r2 : Int32,
  c2 : Int32,
) -> Unit raise MoDocxError {
  if r1 < 0 || c1 < 0 || r2 >= raw.rows.length() || c2 >= raw.columns {
    raise EditFailed(table_id + "：合并范围超出表格边界")
  }
  if r1 > r2 || c1 > c2 {
    raise EditFailed(table_id + "：合并范围必须是非空矩形")
  }
  if r1 == r2 && c1 == c2 {
    raise Unsupported(table_id + "：请选择至少两个单元格再合并")
  }
  for cell in raw.cells {
    if cell.covered {
      continue
    }
    if cell.grid_span <= 1 && cell.row_span <= 1 {
      continue
    }
    if !merge_rect_intersects(r1, c1, r2, c2, cell) {
      continue
    }
    let inside = cell.row >= r1 &&
      cell.column >= c1 &&
      cell.row + cell.row_span - 1 <= r2 &&
      cell.column + cell.grid_span - 1 <= c2
    if !inside {
      raise Unsupported(
        table_id +
        "：选择范围与既有合并单元格非矩形相交；请先拆分后再合并",
      )
    }
  }
}

///|
fn rebuild_row_for_merge(
  row : @xml.XmlElement,
  row_index : Int32,
  r1 : Int32,
  c1 : Int32,
  c2 : Int32,
  height : Int32,
  origin_cell : @xml.XmlElement,
) -> @xml.XmlElement {
  let mut tracked = 0
  let mut emitted = false
  let new_children : Array[@xml.XmlNode] = []
  for child in row.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == "tc" {
          let span = cell_grid_span(value)
          let in_range = tracked + span - 1 >= c1 && tracked <= c2
          if !emitted && in_range {
            let cell = if row_index == r1 {
              origin_cell
            } else {
              continuation_cell(c2 - c1 + 1)
            }
            new_children.push(@xml.XmlElement(cell))
            emitted = true
          }
          if !in_range {
            new_children.push(child)
          }
          tracked = tracked + span
          let _ = span
        } else {
          new_children.push(child)
        }
      @xml.XmlText(_) => new_children.push(child)
    }
  }
  if !emitted {
    let cell = if row_index == r1 {
      origin_cell
    } else {
      continuation_cell(c2 - c1 + 1)
    }
    new_children.push(@xml.XmlElement(cell))
  }
  let _ = height
  xml_with_children(row, new_children)
}

///|
pub fn MoDoc::merge_table_cells(
  self : MoDoc,
  table_id : String,
  r1 : Int32,
  c1 : Int32,
  r2 : Int32,
  c2 : Int32,
  policy : MoDocMergeContentPolicy,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  validate_merge_range(raw, table_id, r1, c1, r2, c2)
  let origin = match raw_origin_at(raw, r1, c1) {
    Some(value) => value
    None =>
      raise EditFailed(table_id + "：合并范围左上角没有单元格")
  }
  if origin.row != r1 || origin.column != c1 {
    raise Unsupported(
      table_id + "：合并范围左上角不是 origin，无法合并",
    )
  }
  let width = c2 - c1 + 1
  let height = r2 - r1 + 1
  let mut origin_cell = origin.element
  if width > 1 {
    origin_cell = set_grid_span(origin_cell, width)
  } else {
    origin_cell = set_grid_span(origin_cell, 1)
  }
  if height > 1 {
    origin_cell = set_vmerge(origin_cell, MergeStart)
  } else {
    origin_cell = set_vmerge(origin_cell, NotMerged)
  }
  match policy {
    KeepOrigin => ()
    AppendText => {
      let extra : Array[@xml.XmlNode] = []
      for cell in raw.cells {
        if cell.row < r1 || cell.row > r2 {
          continue
        }
        if cell.column < c1 || cell.column > c2 {
          continue
        }
        if cell.row == origin.row && cell.column == origin.column {
          continue
        }
        if cell_has_text(cell.element) {
          for node in cell_paragraph_nodes(cell.element) {
            extra.push(node)
          }
        }
      }
      origin_cell = append_children(origin_cell, extra)
    }
  }
  let mut table = raw.element
  for row_index in r1..<=r2 {
    let row = raw.rows[row_index.to_int()].element
    let updated = rebuild_row_for_merge(
      row, row_index, r1, c1, c2, height, origin_cell,
    )
    table = replace_row_at(table, row_index, updated)
  }
  let reopened = self.apply_table_element(context, table)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.origin_cell_at(r1, c1) {
        Some(cell) if cell.grid_span == width && cell.row_span == height =>
          reopened
        _ => raise EditFailed("合并后读回跨度不一致")
      }
    None => raise EditFailed("合并后表格消失")
  }
}

///|
pub fn MoDoc::split_table_cell(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let raw = context.raw
  let target = require_origin_cell(raw, table_id, row, column)
  if target.grid_span <= 1 && target.row_span <= 1 {
    raise Unsupported(table_id + "：目标单元格没有合并跨度")
  }
  let span = target.grid_span
  let row_span = target.row_span
  let origin_cell = set_vmerge(set_grid_span(target.element, 1), NotMerged)
  let mut table = raw.element
  let origin_row = {
    let row = raw.rows[target.row.to_int()].element
    let mut tracked = 0
    let new_children : Array[@xml.XmlNode] = []
    for child in row.children {
      match child {
        @xml.XmlElement(value) =>
          if xml_local_name(value.name) == "tc" {
            let cell_span = cell_grid_span(value)
            if tracked == target.column {
              new_children.push(@xml.XmlElement(origin_cell))
              for _ in 1..<span {
                new_children.push(@xml.XmlElement(empty_cell()))
              }
            } else {
              new_children.push(child)
            }
            tracked = tracked + cell_span
          } else {
            new_children.push(child)
          }
        @xml.XmlText(_) => new_children.push(child)
      }
    }
    xml_with_children(row, new_children)
  }
  table = replace_row_at(table, target.row, origin_row)
  if row_span > 1 {
    for row_index in (target.row + 1)..<(target.row + row_span) {
      let row = raw.rows[row_index.to_int()].element
      let mut tracked = 0
      let new_children : Array[@xml.XmlNode] = []
      for child in row.children {
        match child {
          @xml.XmlElement(value) =>
            if xml_local_name(value.name) == "tc" {
              let cell_span = cell_grid_span(value)
              if tracked == target.column {
                for _ in 0..<span {
                  new_children.push(@xml.XmlElement(empty_cell()))
                }
              } else {
                new_children.push(child)
              }
              tracked = tracked + cell_span
            } else {
              new_children.push(child)
            }
          @xml.XmlText(_) => new_children.push(child)
        }
      }
      table = replace_row_at(
        table,
        row_index,
        xml_with_children(row, new_children),
      )
    }
  }
  let reopened = self.apply_table_element(context, table)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.origin_cell_at(target.row, target.column) {
        Some(cell) if cell.grid_span == 1 && cell.row_span == 1 => reopened
        _ => raise EditFailed("拆分后读回跨度不一致")
      }
    None => raise EditFailed("拆分后表格消失")
  }
}

///|
fn MoDoc::set_cell_child(
  self : MoDoc,
  context : TableEditContext,
  cell : RawTableCell,
  child_name : String,
  child : @xml.XmlElement?,
) -> MoDoc raise MoDocxError {
  let updated_cell = set_tcpr_child(cell.element, child_name, child)
  let row = context.raw.rows[cell.row.to_int()].element
  let updated_row = replace_cell_in_row(row, cell.column, Some(updated_cell))
  let table = replace_row_at(context.raw.element, cell.row, updated_row)
  self.apply_table_element(context, table)
}

///|
pub fn MoDoc::set_table_cell_shading(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  color : MoDocColor?,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let cell = require_origin_cell(context.raw, table_id, row, column)
  let child = match color {
    Some(value) =>
      Some(
        @xml.xml_element("w:shd", attributes={
          "w:val": "clear",
          "w:color": "auto",
          "w:fill": value.to_hex(),
        }),
      )
    None => None
  }
  let reopened = self.set_cell_child(context, cell, "shd", child)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.origin_cell_at(row, column) {
        Some(after) if after.shading == color => reopened
        _ => raise EditFailed("单元格底纹写回后读回不一致")
      }
    None => raise EditFailed("底纹写回后表格消失")
  }
}

///|
fn border_child(side : String, border : MoDocBorder) -> @xml.XmlElement {
  let size = (border.width_pt * 8.0).round().to_int().clamp(min=1, max=96)
  @xml.xml_element("w:" + side, attributes={
    "w:val": "single",
    "w:sz": size.to_string(),
    "w:space": "0",
    "w:color": border.color.to_hex(),
  })
}

///|
fn border_nil_child(side : String) -> @xml.XmlElement {
  @xml.xml_element("w:" + side, attributes={ "w:val": "nil" })
}

///|
fn border_matches(actual : MoDocBorder?, expected : MoDocBorder?) -> Bool {
  match (actual, expected) {
    (None, None) => true
    (Some(left), Some(right)) =>
      (left.width_pt - right.width_pt).abs() <= 0.011 &&
      left.color == right.color
    _ => false
  }
}

///|
fn cell_borders_match(
  actual : MoDocCellBorders,
  expected : MoDocCellBorders,
) -> Bool {
  border_matches(actual.top, expected.top) &&
  border_matches(actual.bottom, expected.bottom) &&
  border_matches(actual.left, expected.left) &&
  border_matches(actual.right, expected.right)
}

///|
fn apply_border_choice(
  existing : @xml.XmlElement?,
  side : String,
  choice : MoDocBorderChoice,
) -> @xml.XmlElement? {
  match choice {
    Keep => existing
    Clear => Some(border_nil_child(side))
    Set(border) => Some(border_child(side, border))
  }
}

///|
pub fn MoDoc::set_table_cell_borders(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  update : MoDocCellBorderUpdate,
) -> MoDoc raise MoDocxError {
  let context = self.table_edit_context(table_id)
  let cell = require_origin_cell(context.raw, table_id, row, column)
  let existing = match xml_first_child(cell.element, "tcPr") {
    Some(properties) => xml_first_child(properties, "tcBorders")
    None => None
  }
  let children : Array[@xml.XmlNode] = []
  let top = apply_border_choice(
    match existing {
      Some(value) => xml_first_child(value, "top")
      None => None
    },
    "top",
    update.top,
  )
  let bottom = apply_border_choice(
    match existing {
      Some(value) => xml_first_child(value, "bottom")
      None => None
    },
    "bottom",
    update.bottom,
  )
  let left = apply_border_choice(
    match existing {
      Some(value) =>
        match xml_first_child(value, "left") {
          Some(left) => Some(left)
          None => xml_first_child(value, "start")
        }
      None => None
    },
    "left",
    update.left,
  )
  let right = apply_border_choice(
    match existing {
      Some(value) =>
        match xml_first_child(value, "right") {
          Some(right) => Some(right)
          None => xml_first_child(value, "end")
        }
      None => None
    },
    "right",
    update.right,
  )
  for candidate in [top, bottom, left, right] {
    match candidate {
      Some(value) => children.push(@xml.XmlElement(value))
      None => ()
    }
  }
  let child = if children.length() == 0 {
    None
  } else {
    Some(@xml.xml_element("w:tcBorders", children~))
  }
  let reopened = self.set_cell_child(context, cell, "tcBorders", child)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.origin_cell_at(row, column) {
        Some(after) => {
          let existing_dto = match self.table_by_id(table_id) {
            Some(table) =>
              match table.origin_cell_at(row, column) {
                Some(original) => original.borders
                None => MoDocCellBorders::none()
              }
            None => MoDocCellBorders::none()
          }
          let expected : MoDocCellBorders = {
            top: match update.top {
              Keep => existing_dto.top
              Clear => None
              Set(value) => Some(value)
            },
            bottom: match update.bottom {
              Keep => existing_dto.bottom
              Clear => None
              Set(value) => Some(value)
            },
            left: match update.left {
              Keep => existing_dto.left
              Clear => None
              Set(value) => Some(value)
            },
            right: match update.right {
              Keep => existing_dto.right
              Clear => None
              Set(value) => Some(value)
            },
          }
          if cell_borders_match(after.borders, expected) {
            reopened
          } else {
            raise EditFailed("单元格边框写回后读回不一致")
          }
        }
        None => raise EditFailed("边框写回后单元格消失")
      }
    None => raise EditFailed("边框写回后表格消失")
  }
}

///|
pub fn MoDoc::set_table_cell_horizontal_alignment(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  align : MoDocAlign,
) -> MoDoc raise MoDocxError {
  if align == Unknown {
    raise Unsupported(table_id + "：未知水平对齐不可写回")
  }
  let context = self.table_edit_context(table_id)
  let cell = require_origin_cell(context.raw, table_id, row, column)
  let paragraphs = xml_direct_children(cell.element, "p")
  if paragraphs.length() == 0 {
    raise Unsupported(table_id + "：单元格没有可设置对齐的段落")
  }
  let new_children : Array[@xml.XmlNode] = []
  for child in cell.element.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == "p" {
          new_children.push(
            @xml.XmlElement(set_paragraph_alignment_xml(value, align)),
          )
        } else {
          new_children.push(child)
        }
      @xml.XmlText(_) => new_children.push(child)
    }
  }
  let updated_cell = xml_with_children(cell.element, new_children)
  let updated_row = replace_cell_in_row(
    context.raw.rows[cell.row.to_int()].element,
    cell.column,
    Some(updated_cell),
  )
  let table = replace_row_at(context.raw.element, cell.row, updated_row)
  let reopened = self.apply_table_element(context, table)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.origin_cell_at(row, column) {
        Some(after) if after.horizontal_alignment == align => reopened
        _ => raise EditFailed("单元格水平对齐写回后读回不一致")
      }
    None => raise EditFailed("水平对齐写回后表格消失")
  }
}

///|
pub fn MoDoc::set_table_cell_vertical_alignment(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  align : MoDocVerticalAlign,
) -> MoDoc raise MoDocxError {
  let value = match align.to_ooxml() {
    Some(value) => value
    None => raise Unsupported(table_id + "：未知垂直对齐不可写回")
  }
  let context = self.table_edit_context(table_id)
  let cell = require_origin_cell(context.raw, table_id, row, column)
  let child = Some(@xml.xml_element("w:vAlign", attributes={ "w:val": value }))
  let reopened = self.set_cell_child(context, cell, "vAlign", child)
  match reopened.table_by_id(table_id) {
    Some(table) =>
      match table.origin_cell_at(row, column) {
        Some(after) if after.vertical_alignment == align => reopened
        _ => raise EditFailed("单元格垂直对齐写回后读回不一致")
      }
    None => raise EditFailed("垂直对齐写回后表格消失")
  }
}
