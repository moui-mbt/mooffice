///|
fn bytes_view(bytes : FixedArray[Byte]) -> BytesView {
  Bytes::from_array(bytes[:]).exact_view()
}

///|
fn color_of(color : @pagelayout.Color) -> MoDocColor {
  MoDocColor::new(color.r, color.g, color.b)
}

///|
fn run_format_of(properties : @document.RunProperties) -> MoDocRunFormat {
  {
    bold: properties.is_bold,
    italic: properties.is_italic,
    underline: properties.is_underline,
    font_size_pt: properties.font_size,
    font_family: properties.font,
    color: match properties.color {
      Some(value) =>
        if value == "auto" {
          None
        } else {
          MoDocColor::from_hex(value)
        }
      None => None
    },
  }
}

///|
fn font_of(
  model : @pagelayout.PageModel,
  index : Int32,
) -> @pagelayout.FontSpec {
  if index >= 0 && index < model.fonts.length() {
    model.fonts[index]
  } else {
    { family: "Noto Sans CJK SC", bold: false, italic: false, }
  }
}

///|
priv struct DocxMediaPart {
  part_name : String
  mime : String
  data : Bytes
  relationship_id : String
  pixel_width : Int32
  pixel_height : Int32
}

///|
fn media_mime_for_name(name : String) -> String {
  let lower = name.to_lower()
  if lower.has_suffix(".png") {
    "image/png"
  } else if lower.has_suffix(".jpg") || lower.has_suffix(".jpeg") {
    "image/jpeg"
  } else {
    ""
  }
}

///|
fn be_u16(data : Bytes, offset : Int32) -> Int32 {
  (data[offset].to_int() << 8) | data[offset + 1].to_int()
}

///|
fn be_u32(data : Bytes, offset : Int32) -> Int32 {
  (data[offset].to_int() << 24) |
  (data[offset + 1].to_int() << 16) |
  (data[offset + 2].to_int() << 8) |
  data[offset + 3].to_int()
}

///|
fn png_pixel_size(data : Bytes) -> (Int32, Int32)? {
  if data.length() < 24 ||
    data[0].to_int() != 0x89 ||
    data[1].to_int() != 0x50 ||
    data[2].to_int() != 0x4E ||
    data[3].to_int() != 0x47 {
    return None
  }
  Some((be_u32(data, 16), be_u32(data, 20)))
}

///|
fn jpeg_pixel_size(data : Bytes) -> (Int32, Int32)? {
  if data.length() < 12 || data[0].to_int() != 0xFF || data[1].to_int() != 0xD8 {
    return None
  }
  let mut cursor = 2
  while cursor + 8 < data.length() {
    if data[cursor].to_int() != 0xFF {
      cursor = cursor + 1
      continue
    }
    let marker = data[cursor + 1].to_int()
    if marker == 0xD8 || marker == 0x01 || (marker >= 0xD0 && marker <= 0xD7) {
      cursor = cursor + 2
      continue
    }
    if marker == 0xD9 {
      return None
    }
    let segment_length = be_u16(data, cursor + 2)
    if segment_length < 2 {
      return None
    }
    let is_sof = marker >= 0xC0 &&
      marker <= 0xCF &&
      marker != 0xC4 &&
      marker != 0xC8 &&
      marker != 0xCC
    if is_sof && cursor + 8 < data.length() {
      let height = be_u16(data, cursor + 5)
      let width = be_u16(data, cursor + 7)
      return Some((width, height))
    }
    cursor = cursor + 2 + segment_length
  }
  None
}

///|
fn pixel_size_for_mime(mime : String, data : Bytes) -> (Int32, Int32) {
  let size = if mime == "image/png" {
    png_pixel_size(data)
  } else if mime == "image/jpeg" {
    jpeg_pixel_size(data)
  } else {
    None
  }
  match size {
    Some(value) => value
    None => (0, 0)
  }
}

///|
fn xml_attribute(tag : StringView, name : String) -> String? {
  let needle = name + "=\""
  match tag.find(needle) {
    Some(index) => {
      let start = index + needle.length()
      let tail = tag[start:]
      match tail.find("\"") {
        Some(end) => Some(tail[0:end].to_owned())
        None => None
      }
    }
    None => None
  }
}

///|
fn read_image_relationships(source : String) -> Array[(String, String)] {
  let relationships : Array[(String, String)] = []
  let mut cursor = 0
  while cursor < source.length() {
    let rest = source[cursor:]
    match rest.find("<Relationship") {
      Some(relative) => {
        let start = cursor + relative
        let tail = source[start:]
        match tail.find(">") {
          Some(end) => {
            let tag = tail[0:end + 1]
            let id = xml_attribute(tag, "Id")
            let target = xml_attribute(tag, "Target")
            match (id, target) {
              (Some(id_value), Some(target_value)) =>
                relationships.push((id_value, target_value))
              _ => ()
            }
            cursor = start + end + 1
          }
          None => break
        }
      }
      None => break
    }
  }
  relationships
}

///|
fn relationship_part(target : String) -> String {
  if target.has_prefix("/") {
    target[1:].to_owned()
  } else {
    "word/" + target
  }
}

///|
fn collect_media_parts(bytes : FixedArray[Byte]) -> Array[DocxMediaPart] {
  let media : Array[DocxMediaPart] = []
  let archive = @zip.read_all(Bytes::from_array(bytes[:]).exact_view()) catch {
    _ => return media
  }
  let relationships = match archive.get("word/_rels/document.xml.rels") {
    Some(data) => read_image_relationships(@utf8.decode(data) catch { _ => "" })
    None => []
  }
  for entry in archive.entries() {
    let name = entry.name()
    if !name.has_prefix("word/media/") {
      continue
    }
    let mime = media_mime_for_name(name)
    if mime == "" {
      continue
    }
    let data = entry.data().to_owned()
    let mut relationship_id = ""
    for relationship in relationships {
      let (id, target) = relationship
      if relationship_part(target) == name {
        relationship_id = id
        break
      }
    }
    let (pixel_width, pixel_height) = pixel_size_for_mime(mime, data)
    media.push({
      part_name: name,
      mime,
      data,
      relationship_id,
      pixel_width,
      pixel_height,
    })
  }
  media
}

///|
fn media_for_image(
  media : Array[DocxMediaPart],
  image : @pagelayout.ImageItem,
) -> DocxMediaPart? {
  for part in media {
    if part.data == image.data {
      return Some(part)
    }
  }
  None
}

///|
fn image_item(
  media : Array[DocxMediaPart],
  image : @pagelayout.ImageItem,
) -> MoDocImageItem {
  match media_for_image(media, image) {
    Some(part) => {
      let renderable = part.mime == "image/png" || part.mime == "image/jpeg"
      {
        x_pt: image.x_pt,
        y_pt: image.y_pt,
        w_pt: image.w_pt,
        h_pt: image.h_pt,
        mime: part.mime,
        data: part.data,
        pixel_width: part.pixel_width,
        pixel_height: part.pixel_height,
        relationship_id: part.relationship_id,
        part_name: part.part_name,
        renderable,
        unsupported_reason: if renderable {
          None
        } else {
          Some("未知图片 MIME：" + part.mime)
        },
      }
    }
    None => {
      let renderable = image.mime == "image/png" || image.mime == "image/jpeg"
      let (pixel_width, pixel_height) = pixel_size_for_mime(
        image.mime,
        image.data,
      )
      {
        x_pt: image.x_pt,
        y_pt: image.y_pt,
        w_pt: image.w_pt,
        h_pt: image.h_pt,
        mime: image.mime,
        data: image.data,
        pixel_width,
        pixel_height,
        relationship_id: "",
        part_name: "",
        renderable,
        unsupported_reason: if renderable {
          Some("图片 media part/relationship 未能映射到包内条目")
        } else {
          Some("未知图片 MIME：" + image.mime)
        },
      }
    }
  }
}

///|
fn border_item(border : @pagelayout_table.Border?) -> MoDocBorder? {
  match border {
    Some(value) =>
      Some({ width_pt: value.width.to_pt(), color: color_of(value.color), })
    None => None
  }
}

///|
fn cell_borders(borders : @pagelayout_table.Borders) -> MoDocCellBorders {
  {
    top: border_item(borders.top),
    bottom: border_item(borders.bottom),
    left: border_item(borders.left),
    right: border_item(borders.right),
  }
}

///|
fn table_layouts(
  bytes : FixedArray[Byte],
  unsupported : Array[String],
) -> Array[@pagelayout_table.TableLayoutResult] {
  let document = @pagelayout_docx.read_docx(Bytes::from_array(bytes[:])) catch {
    error => {
      unsupported.push("表格几何读取失败：" + @debug.to_string(error))
      return []
    }
  }
  let content_width = document.section.page_width_pt -
    document.section.margin_left_pt -
    document.section.margin_right_pt
  let layouts : Array[@pagelayout_table.TableLayoutResult] = []
  for block in document.blocks {
    match block {
      @pagelayout_paginate.Block::TableBlock(table~, ..) =>
        layouts.push(@pagelayout_table.layout_table(table, content_width))
      _ => ()
    }
  }
  for note in document.unsupported {
    unsupported.push("pagelayout： " + note)
  }
  layouts
}

///|
fn find_placed_cell(
  layout : @pagelayout_table.TableLayoutResult,
  row : Int32,
  column : Int32,
) -> (@pagelayout_table.PlacedRow, @pagelayout_table.PlacedCell)? {
  if row < 0 || row >= layout.rows.length() {
    return None
  }
  let placed_row = layout.rows[row]
  for cell in placed_row.cells {
    if column >= cell.column && column < cell.column + cell.grid_span {
      return Some((placed_row, cell))
    }
  }
  None
}

///|
fn find_placed_run(
  cell : @pagelayout_table.PlacedCell,
  text : String,
) -> (@pagelayout_paragraph.LineBox, @pagelayout_paragraph.PlacedRun)? {
  for line in cell.lines {
    for run in line.runs {
      if run.text == text || run.text.contains(text) || text.contains(run.text) {
        return Some((line, run))
      }
    }
  }
  None
}

///|
fn text_on_page_for_cell(
  pages : Array[MoDocPage],
  paragraph_indexes : Array[Int32],
) -> (Int32, MoDocTextItem)? {
  for page in pages {
    for item in page.items {
      match item {
        Text(text) =>
          match text.paragraph_index {
            Some(paragraph_index) =>
              for candidate in paragraph_indexes {
                if candidate == paragraph_index {
                  return Some((page.number - 1, text))
                }
              }
            None => ()
          }
        _ => ()
      }
    }
  }
  None
}

///|
fn populate_tables(
  tables : Array[MoDocTable],
  layouts : Array[@pagelayout_table.TableLayoutResult],
  pages : Array[MoDocPage],
) -> Array[MoDocTable] {
  let result : Array[MoDocTable] = []
  for table in tables {
    let cells = table.cells.copy()
    let layout = if table.index >= 0 && table.index < layouts.length() {
      Some(layouts[table.index])
    } else {
      None
    }
    for index, cell in cells {
      match layout {
        Some(value) =>
          match find_placed_cell(value, cell.row, cell.column) {
            Some(placed) => {
              let (placed_row, placed_cell) = placed
              cells[index] = {
                ..cell,
                borders: cell_borders(placed_cell.borders),
                shading: match placed_cell.shading {
                  Some(color) => Some(color_of(color))
                  None => None
                },
                rect: {
                  x_pt: placed_cell.x_pt,
                  y_pt: placed_row.y_pt,
                  w_pt: placed_cell.width_pt,
                  h_pt: placed_row.height_pt,
                },
              }
            }
            None => ()
          }
        None => ()
      }
    }
    let origins : Map[Int32, (Double, Double)] = Map([])
    let mut first_page : Int32? = None
    let mut first_origin : (Double, Double)? = None
    for index, cell in cells {
      if cell.paragraph_indexes.length() == 0 {
        continue
      }
      match text_on_page_for_cell(pages, cell.paragraph_indexes) {
        Some(found) => {
          let (page_index, text) = found
          if first_page is None {
            first_page = Some(page_index)
          }
          match layout {
            Some(value) =>
              match find_placed_cell(value, cell.row, cell.column) {
                Some(placed) => {
                  let (placed_row, placed_cell) = placed
                  match find_placed_run(placed_cell, text.text) {
                    Some(found_run) => {
                      let (line, run) = found_run
                      let origin_x = text.x_pt -
                        placed_cell.x_pt -
                        placed_cell.margins.left.to_pt() -
                        run.x_pt
                      let origin_y = text.baseline_pt -
                        placed_row.y_pt -
                        placed_cell.margins.top.to_pt() -
                        line.baseline_pt
                      if origins.get(page_index) is None {
                        origins[page_index] = (origin_x, origin_y)
                      }
                      if first_origin is None {
                        first_origin = Some((origin_x, origin_y))
                      }
                      let (base_x, base_y) = match origins.get(page_index) {
                        Some(value) => value
                        None => (origin_x, origin_y)
                      }
                      cells[index] = {
                        ..cells[index],
                        page_index: Some(page_index + 1),
                        rect: {
                          x_pt: base_x + placed_cell.x_pt,
                          y_pt: base_y + placed_row.y_pt,
                          w_pt: placed_cell.width_pt,
                          h_pt: placed_row.height_pt,
                        },
                      }
                    }
                    None => ()
                  }
                }
                None => ()
              }
            None => ()
          }
        }
        None => ()
      }
    }
    match (first_page, first_origin) {
      (Some(page_index), Some((base_x, base_y))) =>
        for index, cell in cells {
          if cell.page_index is None {
            match layout {
              Some(value) =>
                match find_placed_cell(value, cell.row, cell.column) {
                  Some(placed) => {
                    let (placed_row, placed_cell) = placed
                    cells[index] = {
                      ..cell,
                      page_index: Some(page_index + 1),
                      rect: {
                        x_pt: base_x + placed_cell.x_pt,
                        y_pt: base_y + placed_row.y_pt,
                        w_pt: placed_cell.width_pt,
                        h_pt: placed_row.height_pt,
                      },
                    }
                  }
                  None => ()
                }
              None => ()
            }
          }
        }
      _ => ()
    }
    result.push({ ..table, cells, })
  }
  result
}

///|
fn attach_table_items(
  pages : Array[MoDocPage],
  tables : Array[MoDocTable],
) -> Array[MoDocPage] {
  let result : Array[MoDocPage] = []
  for page in pages {
    let items = page.items.copy()
    for table in tables {
      let cells : Array[MoDocTableCell] = []
      for cell in table.cells {
        if cell.page_index == Some(page.number) {
          cells.push(cell)
        }
      }
      if cells.length() > 0 {
        items.push(
          Table({
            table_index: table.index,
            address: table.address,
            rows: table.rows,
            columns: table.columns,
            cells,
          }),
        )
      }
    }
    result.push({ ..page, items, })
  }
  result
}

///|
fn run_text(children : Array[@document.DocumentElement]) -> (String, Bool) {
  let builder = StringBuilder()
  let mut text_only = true
  for child in children {
    match child {
      @document.Text(value) => builder.write_string(value)
      _ => text_only = false
    }
  }
  (builder.to_string(), text_only)
}

///|
fn unsupported_paragraph_reason(
  run_count : Int32,
  non_text_run : Bool,
  non_run_child : Bool,
) -> String? {
  if non_run_child {
    Some("段落含超链接、域等非直接 run 内容")
  } else if run_count == 0 {
    Some("段落没有可直接编辑的 run")
  } else if non_text_run {
    Some("run 含 tab、换行、字段或图片等非纯文本内容")
  } else {
    None
  }
}

///|
fn collect_paragraph_element(
  element : @document.DocumentElement,
  address : String,
  paragraph_index : Int32,
  unsupported : Array[String],
) -> MoDocParagraph? {
  match element {
    @document.Paragraph(children=contents, properties~) => {
      let runs : Array[MoDocRun] = []
      let mut non_text_run = false
      let mut non_run_child = false
      for content in contents {
        match content {
          @document.Run(children=run_children, properties=run_properties) => {
            let (text, text_only) = run_text(run_children)
            if !text_only {
              non_text_run = true
            }
            let run_index = runs.length()
            runs.push({
              index: run_index,
              address: address + "/r[\{(run_index + 1)}]",
              text,
              format: run_format_of(run_properties),
            })
          }
          _ => non_run_child = true
        }
      }
      let builder = StringBuilder()
      for run in runs {
        builder.write_string(run.text)
      }
      let reason = unsupported_paragraph_reason(
        runs.length(),
        non_text_run,
        non_run_child,
      )
      let editable = reason is None
      match reason {
        Some(message) => unsupported.push(address + "： " + message)
        None => ()
      }
      Some({
        index: paragraph_index,
        address,
        plain_text: builder.to_string(),
        runs,
        alignment: MoDocAlign::from_ooxml(properties.alignment),
        editable,
        unsupported_reason: reason,
      })
    }
    _ => None
  }
}

///|
fn collect_document(
  document : @document.DocumentElement,
) -> (Array[MoDocParagraph], Array[MoDocTable], Array[String]) {
  let paragraphs : Array[MoDocParagraph] = []
  let tables : Array[MoDocTable] = []
  let unsupported : Array[String] = []
  let children = match document {
    @document.Document(children~, ..) => children
    _ => {
      unsupported.push("文档根不是 w:document，无法读取正文段落")
      return (paragraphs, tables, unsupported)
    }
  }
  let mut direct_paragraph_index = 0
  for child in children {
    match child {
      @document.Paragraph(..) => {
        let address = "p[\{(direct_paragraph_index + 1)}]"
        match
          collect_paragraph_element(
            child,
            address,
            paragraphs.length(),
            unsupported,
          ) {
          Some(paragraph) => paragraphs.push(paragraph)
          None => ()
        }
        direct_paragraph_index = direct_paragraph_index + 1
      }
      @document.Table(children=rows, ..) => {
        let table_index = tables.length()
        let table_address = "tbl[\{(table_index + 1)}]"
        let cells : Array[MoDocTableCell] = []
        let mut row_count = 0
        let mut column_count = 0
        for row in rows {
          match row {
            @document.TableRow(children=row_children, ..) => {
              let row_index = row_count
              let mut grid_column = 0
              let mut cell_ordinal = 0
              for cell_element in row_children {
                match cell_element {
                  @document.TableCell(
                    children=cell_children,
                    col_span~,
                    row_span~,
                  ) => {
                    cell_ordinal = cell_ordinal + 1
                    let address = table_address +
                      "/tr[\{(row_index + 1)}]/tc[\{(cell_ordinal)}]"
                    let paragraph_indexes : Array[Int32] = []
                    let mut cell_unsupported = false
                    let mut cell_paragraph_index = 0
                    for cell_child in cell_children {
                      match cell_child {
                        @document.Paragraph(..) => {
                          let paragraph_address = address +
                            "/p[\{(cell_paragraph_index + 1)}]"
                          match
                            collect_paragraph_element(
                              cell_child,
                              paragraph_address,
                              paragraphs.length(),
                              unsupported,
                            ) {
                            Some(paragraph) => {
                              paragraph_indexes.push(paragraph.index)
                              paragraphs.push(paragraph)
                            }
                            None => ()
                          }
                          cell_paragraph_index = cell_paragraph_index + 1
                        }
                        _ => cell_unsupported = true
                      }
                    }
                    let span = if col_span < 1 { 1 } else { col_span }
                    let row_span_value = if row_span < 1 { 1 } else { row_span }
                    let merged = span > 1 || row_span_value > 1
                    let vmerge = if row_span_value > 1 {
                      MergeStart
                    } else {
                      NotMerged
                    }
                    let editable = !merged &&
                      !cell_unsupported &&
                      paragraph_indexes.length() > 0
                    let reason = if merged {
                      Some(
                        "合并单元格仅只读几何；M2 不编辑合并/拆分 cell",
                      )
                    } else if cell_unsupported {
                      Some(
                        "单元格含嵌套表格、图片等非段落内容",
                      )
                    } else if paragraph_indexes.length() == 0 {
                      Some("单元格没有可直接编辑的段落")
                    } else {
                      None
                    }
                    match reason {
                      Some(message) =>
                        unsupported.push(address + "： " + message)
                      None => ()
                    }
                    cells.push({
                      table_index,
                      row: row_index,
                      column: grid_column,
                      address,
                      grid_span: span,
                      vmerge,
                      merged,
                      borders: MoDocCellBorders::none(),
                      shading: None,
                      page_index: None,
                      rect: { x_pt: 0.0, y_pt: 0.0, w_pt: 0.0, h_pt: 0.0, },
                      paragraph_indexes,
                      editable,
                      unsupported_reason: reason,
                    })
                    grid_column = grid_column + span
                  }
                  _ => ()
                }
              }
              row_count = row_count + 1
              if grid_column > column_count {
                column_count = grid_column
              }
            }
            _ => ()
          }
        }
        tables.push({
          index: table_index,
          address: table_address,
          rows: row_count,
          columns: column_count,
          cells,
        })
      }
      @document.Hyperlink(..) =>
        unsupported.push("正文含段落级超链接；M2 不编辑该内容")
      _ => ()
    }
  }
  (paragraphs, tables, unsupported)
}

///|
fn page_text_runs(model : @pagelayout.PageModel) -> Array[@pagelayout.GlyphRun] {
  let runs : Array[@pagelayout.GlyphRun] = []
  for page in model.pages {
    for item in page.items {
      match item {
        @pagelayout.PageItem::Text(run) => runs.push(run)
        _ => ()
      }
    }
  }
  runs
}

///|
fn run_source_indexes(
  paragraphs : Array[MoDocParagraph],
  model : @pagelayout.PageModel,
) -> (Array[Int32?], Array[Int32?], Array[String]) {
  let runs = page_text_runs(model)
  let run_starts : Array[Int32] = []
  let builder = StringBuilder()
  let mut cursor = 0
  for run in runs {
    run_starts.push(cursor)
    builder.write_string(run.text)
    cursor = cursor + run.text.length()
  }
  let stream = builder.to_string()
  let paragraph_starts : Array[Int32] = Array::make(paragraphs.length(), 0)
  let paragraph_ends : Array[Int32] = Array::make(paragraphs.length(), 0)
  let mut search_cursor = 0
  for paragraph in paragraphs {
    let text = paragraph.plain_text
    if text == "" {
      continue
    }
    let remaining = stream[search_cursor:]
    match remaining.find(text) {
      Some(relative) => {
        let start = search_cursor + relative
        let end = start + text.length()
        paragraph_starts[paragraph.index] = start
        paragraph_ends[paragraph.index] = end
        search_cursor = end
      }
      None => ()
    }
  }
  let result : Array[Int32?] = Array::make(runs.length(), None)
  let run_result : Array[Int32?] = Array::make(runs.length(), None)
  let mut run_index = 0
  let mut unmapped = false
  for _ in runs {
    let start = run_starts[run_index]
    for paragraph in paragraphs {
      let paragraph_start = paragraph_starts[paragraph.index]
      let paragraph_end = paragraph_ends[paragraph.index]
      if paragraph_end > paragraph_start &&
        start >= paragraph_start &&
        start < paragraph_end {
        result[run_index] = Some(paragraph.index)
        let relative = start - paragraph_start
        let mut run_cursor = 0
        for source_run in paragraph.runs {
          let run_end = run_cursor + source_run.text.length()
          if source_run.text != "" &&
            relative >= run_cursor &&
            relative < run_end {
            run_result[run_index] = Some(source_run.index)
            break
          }
          run_cursor = run_end
        }
        break
      }
    }
    if result[run_index] is None {
      unmapped = true
    }
    run_index = run_index + 1
  }
  let notes : Array[String] = []
  if unmapped {
    notes.push(
      "部分分页文字无法回映到源段落；点击高亮仅覆盖已映射行",
    )
  }
  (result, run_result, notes)
}

///|
fn text_item(
  model : @pagelayout.PageModel,
  run : @pagelayout.GlyphRun,
  paragraph_index : Int32?,
  run_index : Int32?,
) -> MoDocTextItem {
  let font = font_of(model, run.font)
  {
    paragraph_index,
    run_index,
    x_pt: run.x_pt,
    baseline_pt: run.baseline_pt,
    size_pt: run.size_pt,
    width_pt: run.width_pt(),
    text: run.text,
    font_family: font.family,
    bold: font.bold,
    italic: font.italic,
    color: color_of(run.color),
  }
}

///|
fn convert_pages(
  model : @pagelayout.PageModel,
  paragraphs : Array[MoDocParagraph],
  media : Array[DocxMediaPart],
) -> (Array[MoDocPage], Array[String]) {
  let (paragraph_indexes, run_indexes, mapping_notes) = run_source_indexes(
    paragraphs, model,
  )
  let pages : Array[MoDocPage] = []
  let notes : Array[String] = mapping_notes
  let mut text_run_index = 0
  let mut graphic_note = false
  for page_index, page in model.pages {
    let items : Array[MoDocPageItem] = []
    for item in page.items {
      match item {
        @pagelayout.PageItem::Text(run) => {
          let paragraph_index = if text_run_index < paragraph_indexes.length() {
            paragraph_indexes[text_run_index]
          } else {
            None
          }
          let run_index = if text_run_index < run_indexes.length() {
            run_indexes[text_run_index]
          } else {
            None
          }
          items.push(Text(text_item(model, run, paragraph_index, run_index)))
          if run.text.contains("\n") {
            items.push(
              LineBreak({
                x_pt: run.x_pt,
                baseline_pt: run.baseline_pt,
                width_pt: run.width_pt(),
              }),
            )
          }
          text_run_index = text_run_index + 1
        }
        @pagelayout.PageItem::Rect(rect) =>
          items.push(
            Rect({
              x_pt: rect.x_pt,
              y_pt: rect.y_pt,
              w_pt: rect.w_pt,
              h_pt: rect.h_pt,
              fill: match rect.fill {
                Some(color) => Some(color_of(color))
                None => None
              },
              stroke: match rect.stroke {
                Some(color) => Some(color_of(color))
                None => None
              },
              stroke_w_pt: rect.stroke_w_pt,
            }),
          )
        @pagelayout.PageItem::Image(image) => {
          let converted = image_item(media, image)
          if !converted.renderable {
            let reason = match converted.unsupported_reason {
              Some(message) => message
              None => "未知图片格式"
            }
            notes.push("页面含不可渲染图片： " + reason)
          }
          items.push(Image(converted))
        }
        @pagelayout.PageItem::Graphic(graphic) => {
          if !graphic_note {
            notes.push(
              "页面含矢量图形；M1 绘制占位框，不编辑图形",
            )
            graphic_note = true
          }
          items.push(
            Unsupported({
              x_pt: graphic.x_pt,
              y_pt: graphic.y_pt,
              w_pt: 140.0,
              h_pt: 24.0,
              label: "矢量图形（M1 占位）",
            }),
          )
        }
        @pagelayout.PageItem::Link(_) | @pagelayout.PageItem::Anchor(_) => ()
      }
    }
    pages.push({
      number: page_index + 1,
      width_pt: page.width_pt,
      height_pt: page.height_pt,
      items,
    })
  }
  (pages, notes)
}

///|
fn make_document(
  bytes : FixedArray[Byte],
  annotated : @docx.DocxAnnotatedResult,
  rendered : @pagelayout.PageModel,
) -> MoDoc raise MoDocxError {
  if rendered.pages.length() == 0 {
    raise RenderFailed("pagelayout returned no pages for this DOCX")
  }
  let (paragraphs, tables, paragraph_notes) = collect_document(
    annotated.result().document,
  )
  if paragraphs.length() == 0 {
    raise Unsupported(
      "DOCX has no direct body paragraphs; MoWrite needs a paragraph to edit",
    )
  }
  let unsupported : Array[String] = []
  for note in paragraph_notes {
    unsupported.push(note)
  }
  let media = collect_media_parts(bytes)
  let (base_pages, page_notes) = convert_pages(rendered, paragraphs, media)
  for note in page_notes {
    unsupported.push(note)
  }
  let layouts = table_layouts(bytes, unsupported)
  if tables.length() > 0 && layouts.length() != tables.length() {
    unsupported.push(
      "表格几何数量不匹配：DOCX 有 \{tables.length()} 个表格，pagelayout 返回 \{layouts.length()} 个 TableBlock",
    )
  }
  let tables = populate_tables(tables, layouts, base_pages)
  let pages = attach_table_items(base_pages, tables)
  {
    source_bytes: bytes,
    annotated,
    story: annotated.main_story_source(),
    paragraphs_data: paragraphs,
    tables_data: tables,
    pages_data: pages,
    unsupported_data: unsupported,
  }
}

///|
pub fn MoDoc::load(bytes : FixedArray[Byte]) -> MoDoc raise MoDocxError {
  if bytes.length() == 0 {
    raise LoadFailed("DOCX bytes are empty")
  }
  let view = bytes_view(bytes)
  let annotated = @docx.read_docx_annotated(view) catch {
    error => raise LoadFailed(@debug.to_string(error))
  }
  let rendered = @pagelayout_docx.render_docx(Bytes::from_array(bytes[:])) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  make_document(bytes, annotated, rendered)
}

///|
pub fn MoDoc::replace_paragraph_text(
  self : MoDoc,
  paragraph_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
    Some(value) => value
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    raise Unsupported(paragraph.address + "： " + reason)
  }
  match self.cell_for_paragraph(paragraph_index) {
    Some(cell) if !cell.editable => {
      let reason = match cell.unsupported_reason {
        Some(message) => message
        None => "cell is not editable"
      }
      raise Unsupported(cell.address + "： " + reason)
    }
    _ => ()
  }
  let run = match paragraph.runs {
    [run] => run
    _ =>
      raise Unsupported(
        paragraph.address +
        "： replace_paragraph_text only replaces a single-run paragraph",
      )
  }
  if run.text == text {
    return self
  }
  let (plan, _receipt) = @docx.plan_run_text_replacement(
    self.annotated,
    self.story,
    at_relative=run.address,
    expect=run.text,
    text~,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}

///|
pub fn MoDoc::replace_run_text(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let (paragraph, run) = self.require_editable_run(paragraph_index, run_index)
  if run.text == text {
    return self
  }
  let (plan, _receipt) = @docx.plan_run_text_replacement(
    self.annotated,
    self.story,
    at_relative=run.address,
    expect=run.text,
    text~,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let _ = paragraph
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}

///|
/// Replace one run inside a table cell. The cell address stays stable across
/// the splice; merged cells are refused before any mutation.
pub fn MoDoc::replace_cell_run_text(
  self : MoDoc,
  table_index : Int32,
  row : Int32,
  column : Int32,
  run_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let cell = match self.cell_at(table_index, row, column) {
    Some(value) => value
    None =>
      raise EditFailed(
        "table \{table_index} row \{row} column \{column} is out of range",
      )
  }
  if !cell.editable {
    let reason = match cell.unsupported_reason {
      Some(message) => message
      None => "cell is not editable"
    }
    raise Unsupported(cell.address + "： " + reason)
  }
  let paragraph_index = match cell.paragraph_indexes.get(0) {
    Some(value) => value
    None =>
      raise Unsupported(cell.address + "： 单元格没有可编辑段落")
  }
  self.replace_run_text(paragraph_index, run_index, text)
}

///|
pub fn MoDoc::format_cell_run(
  self : MoDoc,
  table_index : Int32,
  row : Int32,
  column : Int32,
  run_index : Int32,
  bold? : Bool,
  italic? : Bool,
  underline? : Bool,
  font_size_pt? : Double,
  color? : MoDocColor,
) -> MoDoc raise MoDocxError {
  let cell = match self.cell_at(table_index, row, column) {
    Some(value) => value
    None =>
      raise EditFailed(
        "table \{table_index} row \{row} column \{column} is out of range",
      )
  }
  if !cell.editable {
    let reason = match cell.unsupported_reason {
      Some(message) => message
      None => "cell is not editable"
    }
    raise Unsupported(cell.address + "： " + reason)
  }
  let paragraph_index = match cell.paragraph_indexes.get(0) {
    Some(value) => value
    None =>
      raise Unsupported(cell.address + "： 单元格没有可编辑段落")
  }
  self.format_run(
    paragraph_index,
    run_index,
    bold?,
    italic?,
    underline?,
    font_size_pt?,
    color?,
  )
}

///|
fn MoDoc::require_editable_run(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
) -> (MoDocParagraph, MoDocRun) raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    raise Unsupported(paragraph.address + "： " + reason)
  }
  match self.cell_for_paragraph(paragraph_index) {
    Some(cell) if !cell.editable => {
      let reason = match cell.unsupported_reason {
        Some(message) => message
        None => "cell is not editable"
      }
      raise Unsupported(cell.address + "： " + reason)
    }
    _ => ()
  }
  let run = match paragraph.run_at(run_index) {
    Some(value) => value
    None =>
      raise EditFailed(
        paragraph.address + " run index \{run_index} is out of range",
      )
  }
  (paragraph, run)
}

///|
pub fn MoDoc::format_run(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  bold? : Bool,
  italic? : Bool,
  underline? : Bool,
  font_size_pt? : Double,
  color? : MoDocColor,
) -> MoDoc raise MoDocxError {
  let _ = self.require_editable_run(paragraph_index, run_index)
  let mut updated = self
  match bold {
    Some(value) => {
      let format = @docx.docx_direct_format(bold=value) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  match italic {
    Some(value) => {
      let format = @docx.docx_direct_format(italic=value) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  match underline {
    Some(value) => {
      let format = @docx.docx_direct_format(underline=value) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  match color {
    Some(value) => {
      let format = @docx.docx_direct_format(color=value.to_hex()) catch {
        error => raise EditFailed(@debug.to_string(error))
      }
      updated = updated.apply_direct_run_format(
        paragraph_index, run_index, format,
      )
    }
    None => ()
  }
  if font_size_pt is Some(_) {
    let _ = match updated.paragraph_at(paragraph_index) {
      Some(paragraph) =>
        match paragraph.run_at(run_index) {
          Some(run) => run
          None => raise EditFailed("run disappeared during run formatting")
        }
      None => raise EditFailed("paragraph disappeared during run formatting")
    }
  }
  match font_size_pt {
    Some(size_pt) => {
      let clamped = size_pt.clamp(min=6.0, max=96.0)
      let paragraph_after = match updated.paragraph_at(paragraph_index) {
        Some(value) => value
        None => raise EditFailed("paragraph disappeared during run formatting")
      }
      let run_after = match paragraph_after.run_at(run_index) {
        Some(value) => value
        None => raise EditFailed("run disappeared during run formatting")
      }
      if !paragraph_after.editable {
        raise Unsupported(
          paragraph_after.address + "： 段落格式写回后不可编辑",
        )
      }
      let (part, data) = main_story_bytes(
        updated.annotated,
        updated.source_bytes,
      )
      let span = match updated.annotated.body_run_span(run_after.address) {
        Some(value) => value
        None => raise EditFailed("run byte span is missing")
      }
      let plan = patch_run_font_size_bytes(data, part, span, clamped)
      let patched = apply_main_part_patch(
        updated.source_bytes,
        part,
        data,
        plan,
      )
      updated = MoDoc::load(patched)
    }
    None => ()
  }
  updated
}

///|
fn MoDoc::apply_direct_run_format(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  format : @docx.DocxDirectFormat,
) -> MoDoc raise MoDocxError {
  let (paragraph, run) = self.require_editable_run(paragraph_index, run_index)
  let mut run_start = 0
  for source_run in paragraph.runs {
    if source_run.index == run.index {
      break
    }
    run_start = run_start + source_run.text.length()
  }
  let run_end = run_start + run.text.length()
  if run_end <= run_start {
    raise Unsupported(
      run.address +
      "： 空 run 不支持范围格式写回，请先编辑文本",
    )
  }
  let (plan, _receipt) = @docx.plan_docx_format(
    self.annotated,
    self.story,
    format~,
    range=(run_start, run_end),
    within=paragraph.address,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}

///|
pub fn MoDoc::set_paragraph_alignment(
  self : MoDoc,
  paragraph_index : Int32,
  align : MoDocAlign,
) -> MoDoc raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    raise Unsupported(paragraph.address + "： " + reason)
  }
  let align_value = match align.to_ooxml() {
    Some(value) => value
    None => raise Unsupported("unknown paragraph alignment is not writable")
  }
  if paragraph.alignment == align {
    return self
  }
  let (part, data) = main_story_bytes(self.annotated, self.source_bytes)
  let span = match self.annotated.body_paragraph_span(paragraph.address) {
    Some(value) => value
    None => raise EditFailed("paragraph byte span is missing")
  }
  let plan = patch_paragraph_alignment_bytes(data, part, span, align_value)
  let patched = apply_main_part_patch(self.source_bytes, part, data, plan)
  MoDoc::load(patched)
}

///|
pub fn MoDoc::insert_paragraph_after(
  self : MoDoc,
  paragraph_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  if paragraph.address.has_prefix("tbl[") {
    raise Unsupported(
      "表格单元格内不插入段落；M2 只编辑现有 cell run",
    )
  }
  if text == "" {
    raise Unsupported("新段落需要一个可编辑的非空 run")
  }
  let inherited = match paragraph.runs {
    [run, ..] => run.format
    [] => MoDocRunFormat::empty()
  }
  let content : @docx.DocxInsertContent = {
    style: None,
    runs: [
      {
        text,
        bold: inherited.bold,
        italic: inherited.italic,
        underline: inherited.underline,
      },
    ],
  }
  let (part, _data) = main_story_bytes(self.annotated, self.source_bytes)
  let used_para_ids = archive_para_id_values(self.source_bytes)
  let (plan, _receipt) = @docx.plan_docx_paragraph_insertion(
    self.annotated,
    at=paragraph.address,
    before=false,
    content~,
    used_para_ids~,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let _ = part
  MoDoc::load(spliced.to_fixedarray())
}

///|
pub fn MoDoc::delete_paragraph(
  self : MoDoc,
  paragraph_index : Int32,
) -> MoDoc raise MoDocxError {
  if self.paragraph_count() <= 1 {
    raise Unsupported(
      "不能删除最后一个段落：文档至少需要一个正文段落",
    )
  }
  let paragraph = match self.paragraph_at(paragraph_index) {
    Some(value) => value
    None =>
      raise EditFailed("paragraph index \{paragraph_index} is out of range")
  }
  if paragraph.address.has_prefix("tbl[") {
    raise Unsupported(
      "表格单元格内不删除段落；M2 不改变表格结构",
    )
  }
  let (plan, _receipt) = @docx.plan_docx_paragraph_deletion(
    self.annotated,
    at=paragraph.address,
  ) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  let spliced = @splice.splice_docx(bytes_view(self.source_bytes), plan) catch {
    error => raise EditFailed(@debug.to_string(error))
  }
  MoDoc::load(spliced.to_fixedarray())
}
