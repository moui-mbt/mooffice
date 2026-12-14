///|
/// Read the real `w:tbl` structure into MoOffice DTOs. The target table is
/// parsed from its own XML bytes; docx2html's projected table tree supplies
/// paragraph identities, while this parser owns grid geometry, merge
/// continuation cells, row heights, and cell properties.

///|
priv struct RawTableCell {
  element : @xml.XmlElement
  row : Int32
  column : Int32
  grid_span : Int32
  row_span : Int32
  covered : Bool
  origin_row : Int32
  origin_col : Int32
  vmerge : MoDocVMerge
}

///|
priv struct RawTableRow {
  element : @xml.XmlElement
  index : Int32
  height_pt : Double?
  height_rule : MoDocHeightRule
  is_header : Bool
  cells : Array[RawTableCell]
}

///|
priv struct RawTable {
  element : @xml.XmlElement
  grid_twips : Array[Int32]
  table_width_twips : Int32?
  rows : Array[RawTableRow]
  cells : Array[RawTableCell]
  columns : Int32
  nested_table_count : Int32
  diagnostics : Array[String]
  editable : Bool
}

///|
fn table_xml_budget() -> @xml.XmlReadBudget {
  @xml.xml_read_budget(
    max_source_units=4 * 1024 * 1024,
    max_tokens=1024 * 1024,
    max_materialized_chars=4 * 1024 * 1024,
    max_token_chars=1024 * 1024,
  )
}

///|
fn xml_direct_children(
  element : @xml.XmlElement,
  name : String,
) -> Array[@xml.XmlElement] {
  let result : Array[@xml.XmlElement] = []
  for child in element.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == name {
          result.push(value)
        }
      @xml.XmlText(_) => ()
    }
  }
  result
}

///|
fn xml_first_child(
  element : @xml.XmlElement,
  name : String,
) -> @xml.XmlElement? {
  for child in element.children {
    match child {
      @xml.XmlElement(value) =>
        if xml_local_name(value.name) == name {
          return Some(value)
        }
      @xml.XmlText(_) => ()
    }
  }
  None
}

///|
fn xml_attr(element : @xml.XmlElement, name : String) -> String? {
  match element.attributes.get(name) {
    Some(value) => Some(value)
    None => {
      let target = xml_local_name(name)
      let mut found : String? = None
      for key, value in element.attributes {
        if xml_local_name(key) == target {
          found = Some(value)
          break
        }
      }
      found
    }
  }
}

///|
fn xml_int_attr(element : @xml.XmlElement, name : String) -> Int32? {
  match xml_attr(element, name) {
    None => None
    Some(raw) => {
      let mut value = 0
      let mut seen = false
      let mut negative = false
      for ch in raw {
        if ch is ('0'..<='9') {
          value = value * 10 + (ch.to_int() - '0'.to_int())
          seen = true
        } else if ch == '-' && !seen {
          negative = true
        } else if ch == '+' && !seen {
          ()
        } else if ch == ' ' || ch == '\t' || ch == '\r' || ch == '\n' {
          if seen {
            break
          }
        } else {
          break
        }
      }
      if seen {
        Some(if negative { -value } else { value })
      } else {
        None
      }
    }
  }
}

///|
fn twips_to_pt(twips : Int32) -> Double {
  twips.to_double() / 20.0
}

///|
fn table_child_local(element : @xml.XmlElement, name : String) -> Bool {
  xml_local_name(element.name) == name
}

///|
fn has_nested_table(element : @xml.XmlElement) -> Bool {
  for child in element.children {
    match child {
      @xml.XmlElement(value) =>
        if table_child_local(value, "tbl") {
          return true
        } else if has_nested_table(value) {
          return true
        }
      @xml.XmlText(_) => ()
    }
  }
  false
}

///|
fn cell_grid_span(element : @xml.XmlElement) -> Int32 {
  match xml_first_child(element, "tcPr") {
    None => 1
    Some(properties) =>
      match xml_first_child(properties, "gridSpan") {
        Some(span) =>
          match xml_int_attr(span, "w:val") {
            Some(value) if value > 0 => value
            _ => 1
          }
        None => 1
      }
  }
}

///|
fn cell_vmerge(element : @xml.XmlElement) -> MoDocVMerge {
  match xml_first_child(element, "tcPr") {
    None => NotMerged
    Some(properties) =>
      match xml_first_child(properties, "vMerge") {
        None => NotMerged
        Some(merge) =>
          match xml_attr(merge, "w:val") {
            Some("restart") => MergeStart
            _ => MergeContinue
          }
      }
  }
}

///|
fn read_border_element(element : @xml.XmlElement) -> MoDocBorder? {
  match xml_attr(element, "w:val") {
    None => Some(MoDocBorder::new(0.5, MoDocColor::new(0, 0, 0)))
    Some("none") | Some("nil") => None
    Some(_) => {
      let eighth_points = match xml_int_attr(element, "w:sz") {
        Some(value) if value > 0 => value
        _ => 4
      }
      let color = match xml_attr(element, "w:color") {
        Some("auto") | None => MoDocColor::new(0, 0, 0)
        Some(hex) =>
          match MoDocColor::from_hex(hex) {
            Some(value) => value
            None => MoDocColor::new(0, 0, 0)
          }
      }
      Some(MoDocBorder::new(eighth_points.to_double() / 8.0, color))
    }
  }
}

///|
fn cell_explicit_borders(element : @xml.XmlElement) -> MoDocCellBorders {
  let result = MoDocCellBorders::none()
  match xml_first_child(element, "tcPr") {
    None => result
    Some(properties) =>
      match xml_first_child(properties, "tcBorders") {
        None => result
        Some(borders) => {
          let mut updated = result
          for child in borders.children {
            match child {
              @xml.XmlElement(side) => {
                let value = read_border_element(side)
                match xml_local_name(side.name) {
                  "top" => updated = { ..updated, top: value, }
                  "bottom" => updated = { ..updated, bottom: value, }
                  "left" | "start" => updated = { ..updated, left: value, }
                  "right" | "end" => updated = { ..updated, right: value, }
                  _ => ()
                }
              }
              @xml.XmlText(_) => ()
            }
          }
          updated
        }
      }
  }
}

///|
fn cell_shading(element : @xml.XmlElement) -> MoDocColor? {
  match xml_first_child(element, "tcPr") {
    None => None
    Some(properties) =>
      match xml_first_child(properties, "shd") {
        None => None
        Some(shading) =>
          match xml_attr(shading, "w:fill") {
            Some("auto") | None => None
            Some(hex) => MoDocColor::from_hex(hex)
          }
      }
  }
}

///|
fn cell_vertical_alignment(element : @xml.XmlElement) -> MoDocVerticalAlign {
  match xml_first_child(element, "tcPr") {
    None => Unknown
    Some(properties) =>
      match xml_first_child(properties, "vAlign") {
        None => Unknown
        Some(alignment) =>
          MoDocVerticalAlign::from_ooxml(xml_attr(alignment, "w:val"))
      }
  }
}

///|
fn paragraph_alignment(element : @xml.XmlElement) -> MoDocAlign {
  match xml_first_child(element, "pPr") {
    None => Unknown
    Some(properties) =>
      match xml_first_child(properties, "jc") {
        None => Unknown
        Some(alignment) => MoDocAlign::from_ooxml(xml_attr(alignment, "w:val"))
      }
  }
}

///|
fn cell_horizontal_alignment(element : @xml.XmlElement) -> MoDocAlign {
  for child in element.children {
    match child {
      @xml.XmlElement(value) =>
        if table_child_local(value, "p") {
          let alignment = paragraph_alignment(value)
          if alignment != Unknown {
            return alignment
          }
        }
      @xml.XmlText(_) => ()
    }
  }
  Unknown
}

///|
fn row_properties(element : @xml.XmlElement) -> @xml.XmlElement? {
  xml_first_child(element, "trPr")
}

///|
fn row_height(element : @xml.XmlElement) -> (Double?, MoDocHeightRule) {
  match row_properties(element) {
    None => (None, Auto)
    Some(properties) =>
      match xml_first_child(properties, "trHeight") {
        None => (None, Auto)
        Some(height) => {
          let rule = MoDocHeightRule::from_ooxml(xml_attr(height, "w:hRule"))
          let pt = match xml_int_attr(height, "w:val") {
            Some(value) if value >= 0 => Some(twips_to_pt(value))
            _ => None
          }
          (pt, rule)
        }
      }
  }
}

///|
fn row_is_header(element : @xml.XmlElement) -> Bool {
  match row_properties(element) {
    None => false
    Some(properties) => xml_first_child(properties, "tblHeader") is Some(_)
  }
}

///|
fn table_grid_widths(element : @xml.XmlElement) -> Array[Int32] {
  let widths : Array[Int32] = []
  match xml_first_child(element, "tblGrid") {
    None => ()
    Some(grid) =>
      for column in xml_direct_children(grid, "gridCol") {
        match xml_int_attr(column, "w:w") {
          Some(value) if value > 0 => widths.push(value)
          _ => widths.push(0)
        }
      }
  }
  widths
}

///|
fn table_width(element : @xml.XmlElement) -> Int32? {
  match xml_first_child(element, "tblPr") {
    None => None
    Some(properties) =>
      match xml_first_child(properties, "tblW") {
        None => None
        Some(width) =>
          match xml_attr(width, "w:type") {
            Some("dxa") | None => xml_int_attr(width, "w:w")
            _ => None
          }
      }
  }
}

///|
fn parse_raw_table(element : @xml.XmlElement) -> RawTable {
  let diagnostics : Array[String] = []
  let grid_twips = table_grid_widths(element)
  let table_width_twips = table_width(element)
  let rows : Array[RawTableRow] = []
  let cells : Array[RawTableCell] = []
  let mut open : Map[Int32, Int32] = Map([])
  let mut nested_table_count = 0
  let mut rectangular = true
  let mut expected_columns : Int32? = if grid_twips.length() > 0 {
    Some(grid_twips.length())
  } else {
    None
  }
  for row_element in xml_direct_children(element, "tr") {
    let row_index = rows.length()
    let row_cells : Array[RawTableCell] = []
    let (height_pt, height_rule) = row_height(row_element)
    let next_open : Map[Int32, Int32] = Map([])
    let mut column = 0
    for cell_element in xml_direct_children(row_element, "tc") {
      let span = cell_grid_span(cell_element)
      let vmerge = cell_vmerge(cell_element)
      if has_nested_table(cell_element) {
        nested_table_count = nested_table_count + 1
      }
      match vmerge {
        MergeContinue =>
          match open.get(column) {
            Some(origin_index) => {
              let origin = cells[origin_index.to_int()]
              if origin.grid_span != span {
                diagnostics.push(
                  "第 \{row_index + 1} 行第 \{column + 1} 列的竖合并跨度 \{span} 与前一行 origin 跨度 \{origin.grid_span} 不一致；按非矩形合并只读处理",
                )
                rectangular = false
              }
              cells[origin_index.to_int()] = {
                ..origin,
                row_span: origin.row_span + 1,
              }
              let covered = {
                element: cell_element,
                row: row_index,
                column,
                grid_span: span,
                row_span: 1,
                covered: true,
                origin_row: origin.row,
                origin_col: origin.column,
                vmerge: MergeContinue,
              }
              cells.push(covered)
              row_cells.push(covered)
              next_open[origin.column] = origin_index
            }
            None => {
              diagnostics.push(
                "第 \{row_index + 1} 行第 \{column + 1} 列出现无 origin 的 vMerge continuation；保留为可渲染 origin",
              )
              rectangular = false
              let origin = {
                element: cell_element,
                row: row_index,
                column,
                grid_span: span,
                row_span: 1,
                covered: false,
                origin_row: row_index,
                origin_col: column,
                vmerge: NotMerged,
              }
              cells.push(origin)
              row_cells.push(origin)
            }
          }
        _ => {
          let origin = {
            element: cell_element,
            row: row_index,
            column,
            grid_span: span,
            row_span: 1,
            covered: false,
            origin_row: row_index,
            origin_col: column,
            vmerge: if vmerge == MergeStart {
              MergeStart
            } else {
              NotMerged
            },
          }
          cells.push(origin)
          row_cells.push(origin)
          if vmerge == MergeStart {
            next_open[column] = cells.length() - 1
          }
        }
      }
      column = column + span
      if column > 128 {
        diagnostics.push(
          "表格行 \{row_index + 1} 的 grid 跨度超过 128 列安全上限；后续结构编辑已禁用",
        )
        rectangular = false
      }
    }
    rows.push({
      element: row_element,
      index: row_index,
      height_pt,
      height_rule,
      is_header: row_is_header(row_element),
      cells: row_cells,
    })
    let mut row_width = 0
    for cell in row_cells {
      row_width = row_width + cell.grid_span
    }
    match expected_columns {
      None => expected_columns = Some(row_width)
      Some(expected) =>
        if row_width != expected {
          diagnostics.push(
            "第 \{row_index + 1} 行 grid 跨度 \{row_width} 与表格列数 \{expected} 不一致；保留可渲染内容，结构编辑已禁用",
          )
          rectangular = false
        }
    }
    open = next_open
  }
  let mut columns = grid_twips.length()
  for row in rows {
    let mut width = 0
    for cell in row.cells {
      width = width + cell.grid_span
    }
    if width > columns {
      columns = width
    }
  }
  if grid_twips.length() == 0 && rows.length() > 0 {
    diagnostics.push(
      "表格缺少 w:tblGrid；使用行跨度推导列数，保存时会重建合法 grid",
    )
  }
  {
    element,
    grid_twips,
    table_width_twips,
    rows,
    cells,
    columns,
    nested_table_count,
    diagnostics,
    editable: rectangular && nested_table_count == 0,
  }
}

///|
fn resolved_grid_widths(
  raw : RawTable,
  content_width_pt : Double,
) -> Array[Double] {
  let widths : Array[Double] = []
  let target_columns = raw.columns.max(0)
  let fallback = if target_columns <= 0 {
    72.0
  } else {
    let table_width = match raw.table_width_twips {
      Some(value) if value > 0 => twips_to_pt(value)
      _ => content_width_pt.max(72.0)
    }
    (table_width / target_columns.to_double()).max(1.0)
  }
  let mut known_total = 0.0
  let mut known_count = 0
  for index in 0..<target_columns {
    match raw.grid_twips.get(index.to_int()) {
      Some(twips) if twips > 0 => {
        let width = twips_to_pt(twips)
        widths.push(width)
        known_total = known_total + width
        known_count = known_count + 1
      }
      _ => {
        widths.push(0.0)
        known_count = known_count + 1
      }
    }
  }
  for index in 0..<target_columns {
    if widths[index.to_int()] <= 0.0 {
      widths[index.to_int()] = if known_total > 0.0 && known_count > 0 {
        (known_total / known_count.to_double()).max(1.0)
      } else {
        fallback
      }
    }
  }
  widths
}

///|
fn source_cell_for_raw(
  source : MoDocTable,
  visible_index : Int32,
) -> MoDocTableCell? {
  match source.cells.get(visible_index.to_int()) {
    Some(cell) => Some(cell)
    _ => None
  }
}

///|
fn cell_unsupported_reason_for_raw(
  cell_element : @xml.XmlElement,
  source : MoDocTableCell?,
) -> String? {
  if has_nested_table(cell_element) {
    return Some("单元格含嵌套表格；M4 只读并保留原内容")
  }
  match source {
    None => Some("单元格未能映射到可编辑段落")
    Some(value) => value.unsupported_reason
  }
}

///|
fn raw_cell_to_dto(
  raw : RawTableCell,
  source : MoDocTable,
  table_index : Int32,
  visible_index : Int32,
) -> MoDocTableCell {
  let source_cell = source_cell_for_raw(source, visible_index)
  let paragraph_indexes = match source_cell {
    Some(cell) => cell.paragraph_indexes.copy()
    None => []
  }
  let merged = raw.grid_span > 1 || raw.row_span > 1
  let reason = if raw.covered {
    Some("被合并单元格覆盖；只写 origin")
  } else {
    cell_unsupported_reason_for_raw(raw.element, source_cell)
  }
  let editable = !raw.covered &&
    reason is None &&
    paragraph_indexes.length() > 0
  {
    table_index,
    row: raw.row,
    column: raw.column,
    address: source.address + "/tr[\{(raw.row + 1)}]/tc[\{(raw.column + 1)}]",
    grid_span: raw.grid_span,
    row_span: raw.row_span,
    vmerge: raw.vmerge,
    covered: raw.covered,
    origin_row: raw.origin_row,
    origin_col: raw.origin_col,
    merged,
    borders: cell_explicit_borders(raw.element),
    shading: cell_shading(raw.element),
    horizontal_alignment: cell_horizontal_alignment(raw.element),
    vertical_alignment: cell_vertical_alignment(raw.element),
    page_index: None,
    rect: { x_pt: 0.0, y_pt: 0.0, w_pt: 0.0, h_pt: 0.0, },
    paragraph_indexes,
    editable,
    unsupported_reason: reason,
  }
}

///|
fn build_table_dto(
  raw : RawTable,
  source : MoDocTable,
  table_index : Int32,
  content_width_pt : Double,
) -> MoDocTable {
  let _ = raw.element
  let grid_widths_pt = resolved_grid_widths(raw, content_width_pt)
  let cells : Array[MoDocTableCell] = []
  let mut visible_index = 0
  let mut merged_count = 0
  for cell in raw.cells {
    let dto = raw_cell_to_dto(cell, source, table_index, visible_index)
    if !cell.covered {
      visible_index = visible_index + 1
      if cell.grid_span > 1 || cell.row_span > 1 {
        merged_count = merged_count + 1
      }
    }
    cells.push(dto)
  }
  let rows : Array[MoDocTableRow] = []
  for raw_row in raw.rows {
    let _ = raw_row.element
    let row_cells : Array[MoDocTableCell] = []
    for cell in cells {
      if cell.row == raw_row.index {
        row_cells.push(cell)
      }
    }
    let row_diagnostics : Array[String] = []
    let mut spanned = 0
    for cell in raw_row.cells {
      spanned = spanned + cell.grid_span
    }
    if spanned != raw.columns {
      row_diagnostics.push(
        "该行 grid 跨度 \{spanned} 与表格列数 \{raw.columns} 不一致",
      )
    }
    rows.push({
      index: raw_row.index,
      address: source.address + "/tr[\{(raw_row.index + 1)}]",
      height_pt: raw_row.height_pt,
      height_rule: raw_row.height_rule,
      is_header: raw_row.is_header,
      cells: row_cells,
      editable: row_cells.any(fn(cell) { cell.editable }),
      diagnostics: row_diagnostics,
    })
  }
  let has_merged_cells = merged_count > 0 ||
    cells.any(fn(cell) { cell.covered })
  {
    index: table_index,
    id: source.address,
    address: source.address,
    rows: raw.rows.length(),
    columns: raw.columns,
    grid_widths_pt,
    row_items: rows,
    cells,
    has_merged_cells,
    merged_cell_count: merged_count,
    nested_table_count: raw.nested_table_count,
    editable: raw.editable,
    diagnostics: raw.diagnostics.copy(),
  }
}

///|
fn parse_table_fragment(
  data : BytesView,
  start : Int32,
  end : Int32,
  namespaces : Map[String, String],
) -> @xml.XmlElement raise MoDocxError {
  let source = @utf8.decode(data.clamped_view(start~, end~)) catch {
    _ => raise LoadFailed("表格 XML 不是 UTF-8")
  }
  @xml.read_xml_string_limited(
    source,
    table_xml_budget(),
    namespace_map=namespaces,
  ) catch {
    error =>
      raise LoadFailed("表格 XML 解析失败：" + @debug.to_string(error))
  }
}

///|
fn fallback_table(
  source : MoDocTable,
  diagnostics : Array[String],
) -> MoDocTable {
  let cells : Array[MoDocTableCell] = []
  for cell in source.cells {
    cells.push({
      ..cell,
      covered: false,
      origin_row: cell.row,
      origin_col: cell.column,
      row_span: 1,
      editable: false,
      unsupported_reason: Some(
        "表格结构 XML 不可用；M4 编辑已禁用",
      ),
    })
  }
  let rows : Array[MoDocTableRow] = []
  for row in source.row_items {
    let row_cells : Array[MoDocTableCell] = []
    for cell in cells {
      if cell.row == row.index {
        row_cells.push(cell)
      }
    }
    rows.push({ ..row, cells: row_cells, editable: false, })
  }
  {
    ..source,
    id: source.address,
    grid_widths_pt: Array::make(source.columns, 72.0),
    row_items: rows,
    cells,
    has_merged_cells: false,
    merged_cell_count: 0,
    nested_table_count: 0,
    editable: false,
    diagnostics,
  }
}

///|
fn enrich_tables_from_story(
  annotated : @docx.DocxAnnotatedResult,
  source_bytes : FixedArray[Byte],
  source_tables : Array[MoDocTable],
  content_width_pt : Double,
  unsupported : Array[String],
) -> Array[MoDocTable] {
  if source_tables.length() == 0 {
    return []
  }
  let (_part, data) = main_story_bytes(annotated, source_bytes) catch {
    error => {
      unsupported.push("表格 XML 读取失败：" + error.to_string())
      let result : Array[MoDocTable] = []
      for source in source_tables {
        result.push(fallback_table(source, ["表格 XML 读取失败"]))
      }
      return result
    }
  }
  let spans = body_table_spans(data)
  if spans.length() != source_tables.length() {
    unsupported.push(
      "表格 XML 数量不匹配：DTO 有 \{source_tables.length()} 个，正文 XML 有 \{spans.length()} 个表格；结构编辑已禁用",
    )
    let result : Array[MoDocTable] = []
    for source in source_tables {
      result.push(
        fallback_table(source, [
          "表格 XML span 数量不匹配；结构编辑已禁用",
        ]),
      )
    }
    return result
  }
  let namespaces = root_namespace_map(data)
  let result : Array[MoDocTable] = []
  for source in source_tables {
    let span = match spans.get(source.index.to_int()) {
      Some(value) => value
      None => {
        unsupported.push(
          source.address +
          "：缺少可寻址的表格 XML span；结构编辑已禁用",
        )
        result.push(fallback_table(source, ["缺少表格 XML span"]))
        continue
      }
    }
    let (start, end) = span
    let element = parse_table_fragment(data, start, end, namespaces) catch {
      error => {
        unsupported.push(
          source.address +
          "：表格 XML 不可解析，保留只读投影：" +
          error.to_string(),
        )
        result.push(fallback_table(source, ["表格 XML 不可解析"]))
        continue
      }
    }
    let raw = parse_raw_table(element)
    let table = build_table_dto(raw, source, source.index, content_width_pt)
    for note in table.diagnostics {
      unsupported.push(source.address + "： " + note)
    }
    if !table.editable {
      unsupported.push(
        source.address +
        "：表格含嵌套表格或非矩形合并，M4 结构/格式编辑只读",
      )
    }
    result.push(table)
  }
  result
}
