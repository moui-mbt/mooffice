///|
test "cell rect and hit testing use headers, zoom, and scroll offsets" {
  let viewport = @mosheet.GridViewport::new(900.0, 520.0)
  let rect = @mosheet.cell_rect(viewport, 2, 2)
  inspect(rect.origin.x, content="158")
  inspect(rect.origin.y, content="50")
  inspect(rect.size.width, content="104")
  inspect(rect.size.height, content="24")

  let hit = @mosheet.hit_test_cell(
    viewport,
    100,
    20,
    rect.origin.x + 3.0,
    rect.origin.y + 3.0,
  )
  let hit = match hit {
    Some(address) => address
    None => fail("cell hit test missed")
  }
  inspect(hit.row, content="2")
  inspect(hit.col, content="2")

  let header = @mosheet.hit_test_cell(viewport, 100, 20, 10.0, 10.0)
  inspect(header is None, content="true")
  let outside = @mosheet.hit_test_cell(viewport, 100, 20, 950.0, 600.0)
  inspect(outside is None, content="true")

  let scrolled = @mosheet.GridViewport::new(
    900.0,
    520.0,
    scroll_x=208.0,
    scroll_y=240.0,
    zoom=1.5,
  )
  let scrolled_rect = @mosheet.cell_rect(scrolled, 3, 3)
  inspect(scrolled_rect.size.width, content="156")
  inspect(scrolled_rect.size.height, content="36")
}

///|
test "visible range is bounded by scroll and sheet dimensions" {
  let viewport = @mosheet.GridViewport::new(
    900.0,
    520.0,
    scroll_x=208.0,
    scroll_y=240.0,
  )
  let (first_row, _last_row, first_col, _last_col) = @mosheet.visible_range(
    viewport, 100, 20,
  )
  inspect(first_row, content="11")
  inspect(first_col, content="3")

  let (small_first_row, small_last_row, small_first_col, small_last_col) = @mosheet.visible_range(
    viewport, 5, 2,
  )
  inspect(small_first_row, content="5")
  inspect(small_last_row, content="5")
  inspect(small_first_col, content="2")
  inspect(small_last_col, content="2")
}

///|
test "move address clamps to the worksheet grid" {
  let address : @engine.MoCellAddress = { row: 2, col: 2, }
  let moved = @mosheet.move_address(address, 3, -5, 10, 10)
  inspect(moved.row, content="5")
  inspect(moved.col, content="1")
  let clamped = @mosheet.move_address({ row: 10, col: 10, }, 10, 10, 10, 10)
  inspect(clamped.row, content="10")
  inspect(clamped.col, content="10")
}

///|
test "ensure_visible scrolls in both directions and clamps" {
  let viewport = @mosheet.GridViewport::new(900.0, 520.0)
  let (scroll_x, scroll_y) = @mosheet.ensure_visible(viewport, 100, 12, 200, 30)
  inspect(scroll_y > 0.0, content="true")
  inspect(scroll_x > 0.0, content="true")
  let back = @mosheet.GridViewport::new(900.0, 520.0, scroll_x~, scroll_y~)
  let (back_x, back_y) = @mosheet.ensure_visible(back, 1, 1, 200, 30)
  inspect(back_x, content="0")
  inspect(back_y, content="0")
}

///|
test "zoom clamps and scale affects row and column size" {
  inspect(@mosheet.clamp_zoom(0.1), content="0.5")
  inspect(@mosheet.clamp_zoom(4.0), content="2.5")
  let viewport = @mosheet.GridViewport::new(900.0, 520.0, zoom=2.0)
  inspect(@mosheet.row_height(viewport), content="48")
  inspect(@mosheet.col_width(viewport), content="208")
}

///|
test "style fill parses six- and eight-digit hex colors" {
  let color = match @mosheet.style_fill("#1F4E79") {
    Some(color) => color
    None => fail("six-digit fill did not parse")
  }
  inspect((color.r * 255.0 + 0.5).to_int(), content="31")
  inspect((color.g * 255.0 + 0.5).to_int(), content="78")
  inspect((color.b * 255.0 + 0.5).to_int(), content="121")
  let bare = match @mosheet.style_fill("1F4E79") {
    Some(color) => color
    None => fail("storage fill did not parse")
  }
  inspect((bare.r * 255.0 + 0.5).to_int(), content="31")
  let argb = match @mosheet.style_fill("FF1F4E79") {
    Some(color) => color
    None => fail("eight-digit fill did not parse")
  }
  inspect((argb.r * 255.0 + 0.5).to_int(), content="31")
  inspect((argb.g * 255.0 + 0.5).to_int(), content="78")
  inspect((argb.b * 255.0 + 0.5).to_int(), content="121")
  inspect(@mosheet.style_fill("nope") is None, content="true")
}

///|
fn metric_test_sheet() -> @engine.MoSheet {
  {
    name: "metrics",
    index: 0,
    row_count: 100,
    col_count: 20,
    hidden: false,
    cells: Map([]),
    row_heights: Map([(1, 30.0), (2, 24.0)]),
    col_widths: Map([(1, 18.0), (2, 11.0)]),
    default_row_height_pt: 15.0,
    default_col_width_chars: 8.0,
    merged_ranges: [],
    used_range: {
      first_row: 0,
      first_col: 0,
      last_row: 0,
      last_col: 0,
      empty: true,
    },
    charts: [],
    conditional_formats: [],
    freeze_panes: @engine.MoFreezePanes::none(),
    merged_cells: [],
    data_validations: [],
    comments: [],
    m4_diagnostics: [],
  }
}

///|
test "sparse metrics convert points and character widths and invert offsets" {
  let metrics = @mosheet.SheetMetrics::new(metric_test_sheet(), 1.0)
  inspect(metrics.row_height(1), content="40")
  inspect(metrics.row_height(2), content="32")
  inspect(metrics.row_height(3), content="24")
  inspect(metrics.col_width(1), content="144")
  inspect(metrics.col_width(2), content="88")
  inspect(metrics.col_width(3), content="64")
  inspect(metrics.row_top(2), content="40")
  inspect(metrics.row_top(3), content="72")
  inspect(metrics.col_left(2), content="144")
  inspect(metrics.col_left(3), content="232")
  inspect(metrics.row_at(45.0), content="2")
  inspect(metrics.row_at(72.0), content="3")
  inspect(metrics.col_at(150.0), content="2")
  let rect = @mosheet.cell_rect_with(
    metrics,
    @mosheet.GridViewport::new(900.0, 520.0),
    3,
    2,
  )
  inspect(rect.origin.x, content="198")
  inspect(rect.origin.y, content="98")
  inspect(rect.size.width, content="88")
  inspect(rect.size.height, content="24")
  let hit = @mosheet.hit_test_cell_with(
    metrics,
    @mosheet.GridViewport::new(900.0, 520.0),
    200.0,
    100.0,
  )
  let hit = match hit {
    Some(address) => address
    None => fail("sheet-aware hit test missed")
  }
  inspect(hit.row, content="3")
  inspect(hit.col, content="2")
  let visible = @mosheet.visible_range_with(
    metrics,
    @mosheet.GridViewport::new(900.0, 520.0, scroll_x=144.0, scroll_y=72.0),
  )
  let (first_row, _, first_col, _) = visible
  inspect(first_row, content="3")
  inspect(first_col, content="2")
}

///|
test "resize hit testing finds row and column header boundaries" {
  let metrics = @mosheet.SheetMetrics::new(metric_test_sheet(), 1.0)
  let viewport = @mosheet.GridViewport::new(900.0, 520.0)
  let column = @mosheet.resize_hit_test(metrics, viewport, 198.0, 10.0)
  let column = match column {
    Some(hit) => hit
    None => fail("column resize boundary missed")
  }
  inspect(column.kind == @mosheet.SheetColResize, content="true")
  inspect(column.index, content="1")
  let row = @mosheet.resize_hit_test(metrics, viewport, 10.0, 66.0)
  let row = match row {
    Some(hit) => hit
    None => fail("row resize boundary missed")
  }
  inspect(row.kind == @mosheet.SheetRowResize, content="true")
  inspect(row.index, content="1")
  inspect(
    @mosheet.resize_hit_test(metrics, viewport, 400.0, 300.0) is None,
    content="true",
  )
}

///|
test "range bounds normalize, format addresses, and test membership" {
  let (first_row, first_col, last_row, last_col) = @mosheet.range_bounds(
    6, 4, 2, 2,
  )
  inspect(first_row, content="2")
  inspect(first_col, content="2")
  inspect(last_row, content="6")
  inspect(last_col, content="4")
  inspect(
    @mosheet.range_address(first_row, first_col, last_row, last_col),
    content="B2:D6",
  )
  inspect(
    @mosheet.range_size_label(first_row, first_col, last_row, last_col),
    content="5×3",
  )
  inspect(@mosheet.range_address(2, 2, 2, 2), content="B2")
  inspect(
    @mosheet.cell_in_range(3, 3, first_row, first_col, last_row, last_col),
    content="true",
  )
  inspect(
    @mosheet.cell_in_range(1, 3, first_row, first_col, last_row, last_col),
    content="false",
  )
}
