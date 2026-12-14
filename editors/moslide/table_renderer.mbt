///|
/// DTO-only table drawing and hit testing. Every coordinate below comes from
/// `MoTable` / `MoTableCell`; the renderer never sees PPTX table XML.

///|
fn table_track_emu(
  values : Array[Int64],
  count : Int32,
  fallback_total : Int64,
) -> Array[Int64] {
  let result : Array[Int64] = []
  if count <= 0 {
    return result
  }
  let mut positive_sum = 0L
  for value in values {
    if value > 0L {
      positive_sum = positive_sum + value
    }
  }
  if values.length() == count && positive_sum > 0L {
    for value in values {
      result.push(
        if value > 0L {
          value
        } else {
          (positive_sum / count.to_int64()).max(1L)
        },
      )
    }
  } else {
    let each = if fallback_total > 0L {
      (fallback_total / count.to_int64()).max(1L)
    } else {
      914400L
    }
    for _ in 0..<count {
      result.push(each)
    }
  }
  result
}

///|
fn table_tracks_px(
  values : Array[Int64],
  count : Int32,
  extent_px : Double,
  fallback_total : Int64,
) -> Array[Double] {
  let emu = table_track_emu(values, count, fallback_total)
  let mut sum = 0L
  for value in emu {
    sum = sum + value
  }
  let result : Array[Double] = []
  if sum <= 0L || extent_px <= 0.0 {
    let each = if count > 0 { extent_px / count.to_double() } else { 0.0 }
    for _ in 0..<count {
      result.push(each)
    }
  } else {
    for value in emu {
      result.push(extent_px * value.to_double() / sum.to_double())
    }
  }
  result
}

///|
fn table_col_offsets(
  table : @engine.MoTable,
  rect : @core.Rect,
) -> Array[Double] {
  let widths = table_tracks_px(
    table.col_widths_emu,
    table.cols,
    rect.size.width,
    table.frame.cx_emu,
  )
  let offsets : Array[Double] = []
  let mut cursor = rect.origin.x
  offsets.push(cursor)
  for width in widths {
    cursor = cursor + width
    offsets.push(cursor)
  }
  offsets
}

///|
fn table_row_offsets(
  table : @engine.MoTable,
  rect : @core.Rect,
) -> Array[Double] {
  let heights = table_tracks_px(
    table.row_heights_emu,
    table.rows,
    rect.size.height,
    table.frame.cy_emu,
  )
  let offsets : Array[Double] = []
  let mut cursor = rect.origin.y
  offsets.push(cursor)
  for height in heights {
    cursor = cursor + height
    offsets.push(cursor)
  }
  offsets
}

///|
fn cell_span_rect(
  col_offsets : Array[Double],
  row_offsets : Array[Double],
  row : Int32,
  col : Int32,
  col_span : Int32,
  row_span : Int32,
) -> @core.Rect {
  let last_col = (col + col_span.max(1)).min(col_offsets.length() - 1)
  let last_row = (row + row_span.max(1)).min(row_offsets.length() - 1)
  let x = col_offsets[col.clamp(min=0, max=col_offsets.length() - 1)]
  let y = row_offsets[row.clamp(min=0, max=row_offsets.length() - 1)]
  let right = col_offsets[last_col.clamp(min=0, max=col_offsets.length() - 1)]
  let bottom = row_offsets[last_row.clamp(min=0, max=row_offsets.length() - 1)]
  @core.Rect::new(
    x~,
    y~,
    width=(right - x).max(1.0),
    height=(bottom - y).max(1.0),
  )
}

///|
fn table_cell_span_rect(
  table : @engine.MoTable,
  rect : @core.Rect,
  row : Int32,
  col : Int32,
) -> @core.Rect? {
  if table.rows <= 0 ||
    table.cols <= 0 ||
    row < 0 ||
    row >= table.rows ||
    col < 0 ||
    col >= table.cols {
    return None
  }
  let cell = table.cell_at(row, col)
  let (col_span, row_span) = match cell {
    Some(cell) =>
      (
        if cell.covered {
          1
        } else {
          cell.grid_span.max(1)
        },
        if cell.covered {
          1
        } else {
          cell.row_span.max(1)
        },
      )
    None => (1, 1)
  }
  Some(
    cell_span_rect(
      table_col_offsets(table, rect),
      table_row_offsets(table, rect),
      row,
      col,
      col_span,
      row_span,
    ),
  )
}

///|
pub fn table_cell_px_rect(
  table : @engine.MoTable,
  row : Int32,
  col : Int32,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> @core.Rect? {
  let rect = @core.Rect::new(
    x=origin_x + px(table.frame.x_emu, scale),
    y=origin_y + px(table.frame.y_emu, scale),
    width=px(table.frame.cx_emu, scale),
    height=px(table.frame.cy_emu, scale),
  )
  table_cell_span_rect(table, rect, row, col)
}

///|
/// Hit-test a table cell. A merged region resolves to its origin cell so the
/// user edits the single visible text body, never a covered duplicate.
pub fn hit_test_table_cell(
  table : @engine.MoTable,
  x : Double,
  y : Double,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> (Int32, Int32)? {
  let frame = @core.Rect::new(
    x=origin_x + px(table.frame.x_emu, scale),
    y=origin_y + px(table.frame.y_emu, scale),
    width=px(table.frame.cx_emu, scale),
    height=px(table.frame.cy_emu, scale),
  )
  let point = @core.Point::new(x~, y~)
  if !frame.contains(point) {
    return None
  }
  let col_offsets = table_col_offsets(table, frame)
  let row_offsets = table_row_offsets(table, frame)
  for cell in table.cells {
    if cell.covered {
      continue
    }
    let cell_rect = cell_span_rect(
      col_offsets,
      row_offsets,
      cell.row,
      cell.col,
      cell.grid_span.max(1),
      cell.row_span.max(1),
    )
    if cell_rect.contains(point) {
      return Some((cell.row, cell.col))
    }
  }
  let col = table_col_index_at(col_offsets, x)
  let row = table_row_index_at(row_offsets, y)
  Some((row, col))
}

///|
fn table_col_index_at(offsets : Array[Double], x : Double) -> Int32 {
  let count = offsets.length() - 1
  if count <= 0 {
    return 0
  }
  let mut index = 0
  while index < count {
    if x < offsets[index + 1] {
      return index
    }
    index = index + 1
  }
  count - 1
}

///|
fn table_row_index_at(offsets : Array[Double], y : Double) -> Int32 {
  let count = offsets.length() - 1
  if count <= 0 {
    return 0
  }
  let mut index = 0
  while index < count {
    if y < offsets[index + 1] {
      return index
    }
    index = index + 1
  }
  count - 1
}

///|
fn vertical_grid_hidden(
  table : @engine.MoTable,
  boundary : Int32,
  row : Int32,
) -> Bool {
  for cell in table.cells {
    if cell.covered {
      continue
    }
    let span = cell.grid_span.max(1)
    if cell.col < boundary &&
      boundary < cell.col + span &&
      cell.row <= row &&
      row < cell.row + cell.row_span.max(1) {
      return true
    }
  }
  false
}

///|
fn horizontal_grid_hidden(
  table : @engine.MoTable,
  boundary : Int32,
  col : Int32,
) -> Bool {
  for cell in table.cells {
    if cell.covered {
      continue
    }
    let span = cell.row_span.max(1)
    if cell.row < boundary &&
      boundary < cell.row + span &&
      cell.col <= col &&
      col < cell.col + cell.grid_span.max(1) {
      return true
    }
  }
  false
}

///|
fn draw_cell_borders(
  ctx : @views.PaintContext,
  cell : @engine.MoTableCell,
  rect : @core.Rect,
  scale : Double,
) -> Unit {
  let sides = [
    (
      cell.border_left,
      rect.origin.x,
      rect.origin.y,
      rect.origin.x,
      rect.max_y(),
    ),
    (cell.border_right, rect.max_x(), rect.origin.y, rect.max_x(), rect.max_y()),
    (cell.border_top, rect.origin.x, rect.origin.y, rect.max_x(), rect.origin.y),
    (
      cell.border_bottom,
      rect.origin.x,
      rect.max_y(),
      rect.max_x(),
      rect.max_y(),
    ),
  ]
  for side in sides {
    let (line, x1, y1, x2, y2) = side
    match line {
      Some(line) => {
        let width = px(line.width_emu, scale).max(0.75)
        @views.draw_path(
          ctx,
          @core.PathSpec::new(
            verbs=[
              @core.PathVerb::MoveTo(@core.Point::new(x=x1, y=y1)),
              @core.PathVerb::LineTo(@core.Point::new(x=x2, y=y2)),
            ],
            stroke=Some(@core.Brush::solid(color_of(line.color))),
            stroke_width=width,
          ),
        )
      }
      None => ()
    }
  }
}

///|
fn table_cell_fill_color(
  table : @engine.MoTable,
  cell : @engine.MoTableCell,
  row : Int32,
) -> @core.Color? {
  match solid_color(cell.fill) {
    Some(color) => Some(color)
    None =>
      if row == 0 {
        Some(@core.Color::rgba(r=0.90, g=0.94, b=0.99, a=1.0))
      } else {
        match solid_color(table.fill) {
          Some(color) => Some(color)
          None => None
        }
      }
  }
}

///|
fn draw_table_text(
  ctx : @views.PaintContext,
  cell : @engine.MoTableCell,
  rect : @core.Rect,
  scale : Double,
) -> Unit {
  if cell.paragraphs.length() > 0 {
    draw_paragraphs_in_rect(
      ctx,
      cell.paragraphs,
      @core.Rect::new(
        x=rect.origin.x + 3.0,
        y=rect.origin.y + 2.0,
        width=(rect.size.width - 6.0).max(1.0),
        height=(rect.size.height - 4.0).max(1.0),
      ),
      scale,
      0.0,
    )
  } else if cell.text != "" {
    draw_text_in_rect(
      ctx,
      cell.text,
      @core.Rect::new(
        x=rect.origin.x + 3.0,
        y=rect.origin.y + 2.0,
        width=(rect.size.width - 6.0).max(1.0),
        height=(rect.size.height - 4.0).max(1.0),
      ),
      14.0 * scale * 12700.0,
      @core.Color::rgba(r=0.13, g=0.17, b=0.24),
      @core.TextAlign::TextStart,
      None,
    )
  } else {
    ()
  }
}

///|
fn draw_table(
  ctx : @views.PaintContext,
  table : @engine.MoTable,
  rect : @core.Rect,
  scale : Double,
) -> Unit {
  if table.rows <= 0 ||
    table.cols <= 0 ||
    (table.col_widths_emu.length() == 0 && table.cells.length() == 0) {
    draw_placeholder(ctx, "表格数据缺失或损坏", rect)
    return
  }
  @views.push_clip(ctx, rect)
  let col_offsets = table_col_offsets(table, rect)
  let row_offsets = table_row_offsets(table, rect)
  let grid_color = @core.Color::rgba(r=0.72, g=0.76, b=0.82, a=1.0)
  let grid_width = 1.0
  match solid_color(table.fill) {
    Some(color) => @views.fill_rect(ctx, rect, color)
    None => ()
  }
  for row in 0..<table.rows {
    for col in 0..<table.cols {
      let cell = match table.cell_at(row, col) {
        Some(cell) => cell
        None => continue
      }
      if cell.covered {
        continue
      }
      let cell_rect = cell_span_rect(
        col_offsets,
        row_offsets,
        row,
        col,
        cell.grid_span.max(1),
        cell.row_span.max(1),
      )
      match table_cell_fill_color(table, cell, row) {
        Some(color) => @views.fill_rect(ctx, cell_rect, color)
        None => ()
      }
    }
  }
  for boundary in 1..<table.cols {
    for row in 0..<table.rows {
      if !vertical_grid_hidden(table, boundary, row) {
        let x = col_offsets[boundary]
        @views.draw_path(
          ctx,
          @core.PathSpec::new(
            verbs=[
              @core.PathVerb::MoveTo(@core.Point::new(x~, y=row_offsets[row])),
              @core.PathVerb::LineTo(
                @core.Point::new(x~, y=row_offsets[row + 1]),
              ),
            ],
            stroke=Some(@core.Brush::solid(grid_color)),
            stroke_width=grid_width,
          ),
        )
      }
    }
  }
  for boundary in 1..<table.rows {
    for col in 0..<table.cols {
      if !horizontal_grid_hidden(table, boundary, col) {
        let y = row_offsets[boundary]
        @views.draw_path(
          ctx,
          @core.PathSpec::new(
            verbs=[
              @core.PathVerb::MoveTo(@core.Point::new(x=col_offsets[col], y~)),
              @core.PathVerb::LineTo(
                @core.Point::new(x=col_offsets[col + 1], y~),
              ),
            ],
            stroke=Some(@core.Brush::solid(grid_color)),
            stroke_width=grid_width,
          ),
        )
      }
    }
  }
  @views.stroke_rect(ctx, rect, grid_color, grid_width)
  for row in 0..<table.rows {
    for col in 0..<table.cols {
      let cell = match table.cell_at(row, col) {
        Some(cell) => cell
        None => continue
      }
      if cell.covered {
        continue
      }
      let cell_rect = cell_span_rect(
        col_offsets,
        row_offsets,
        row,
        col,
        cell.grid_span.max(1),
        cell.row_span.max(1),
      )
      draw_cell_borders(ctx, cell, cell_rect, scale)
      draw_table_text(ctx, cell, cell_rect, scale)
    }
  }
  @views.pop_clip(ctx)
}

///|
/// Draw the selected cell's real (merged-aware) border. Paint-only overlay.
pub fn draw_table_cell_selection(
  ctx : @views.PaintContext,
  table : @engine.MoTable,
  row : Int32,
  col : Int32,
  scale : Double,
  origin_x : Double,
  origin_y : Double,
) -> Unit {
  match table_cell_px_rect(table, row, col, scale, origin_x, origin_y) {
    Some(rect) => {
      let accent = @core.Color::rgba(r=0.95, g=0.55, b=0.12, a=1.0)
      @views.fill_rect(
        ctx,
        rect,
        @core.Color::rgba(r=0.95, g=0.55, b=0.12, a=0.08),
      )
      @views.stroke_rect(ctx, rect, accent, 2.0)
    }
    None => ()
  }
}
