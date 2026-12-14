///|
test "M4 demo fixture carries a formatted 4x4 CJK table and M2/M3 content" {
  let doc = @mooffice_docx.MoDoc::demo_m4() catch {
    error => abort("M4 demo load failed: " + error.to_string())
  }
  if doc.page_count() < 3 {
    abort("M4 fixture must have at least three pages")
  }
  if doc.page_break_count() != 2 {
    abort("M4 fixture must keep two explicit page breaks")
  }
  if doc.page_setup().paper != @mooffice_docx.A4 ||
    doc.page_setup().orientation != @mooffice_docx.Portrait {
    abort("M4 fixture must keep A4 portrait")
  }
  if doc.furniture_degraded() {
    abort("M4 fixture furniture must not be degraded")
  }
  let table = match doc.table_by_id("tbl[1]") {
    Some(table) => table
    None => abort("M4 fixture table missing")
  }
  if table.rows != 4 || table.columns != 4 || table.cells.length() < 13 {
    abort("M4 fixture table must read back as a full 4x4 grid")
  }
  for row in table.row_items {
    let mut grid_span = 0
    for cell in row.cells {
      grid_span = grid_span + cell.grid_span
    }
    if grid_span != 4 {
      abort("M4 fixture row must cover exactly four grid columns")
    }
  }
  if !table.editable || table.nested_table_count != 0 {
    abort("M4 fixture table must be editable and non-nested")
  }
  if table.merged_cell_count < 2 {
    abort("M4 fixture must keep existing merged cells")
  }
  let header = match table.origin_cell_at(0, 0) {
    Some(cell) => cell
    None => abort("M4 fixture header origin missing")
  }
  if header.grid_span != 2 || !header.merged {
    abort("M4 fixture header must keep its 2-column merge")
  }
  if header.shading is None {
    abort("M4 fixture header must keep shading")
  }
  let merged = match table.origin_cell_at(2, 2) {
    Some(cell) => cell
    None => abort("M4 fixture vertical merge origin missing")
  }
  if merged.row_span != 2 ||
    merged.shading is None ||
    merged.vertical_alignment != @mooffice_docx.Center {
    abort("M4 fixture vertical merge must keep span, shading, and alignment")
  }
  let covered = match table.origin_cell_at(3, 2) {
    Some(cell) => cell
    None => abort("M4 fixture covered cell missing")
  }
  if covered.row != 2 || covered.column != 2 {
    abort("M4 fixture covered cell must resolve to its origin")
  }
  let aligned = match table.origin_cell_at(1, 2) {
    Some(cell) => cell
    None => abort("M4 fixture formatted cell missing")
  }
  if aligned.horizontal_alignment != @mooffice_docx.Center ||
    aligned.vertical_alignment != @mooffice_docx.Center ||
    aligned.borders.top is None ||
    aligned.borders.right is None {
    abort("M4 fixture cell must keep borders and both alignments")
  }
  let widths = [122.0, 108.0, 122.0, 108.0]
  for column, expected in widths {
    match table.grid_width_pt(column) {
      Some(actual) if (actual - expected).abs() <= 0.6 => ()
      _ => abort("M4 fixture column width does not round-trip")
    }
  }
  match table.row_height_pt(0) {
    Some(actual) if (actual - 30.0).abs() <= 0.6 => ()
    _ => abort("M4 fixture row height does not round-trip")
  }
  let mut sample_text = ""
  for cell in table.cells {
    if cell.row == 2 && cell.column == 2 {
      for paragraph_index in cell.paragraph_indexes {
        match doc.paragraph_at(paragraph_index) {
          Some(paragraph) => sample_text = paragraph.plain_text
          None => ()
        }
      }
    }
  }
  if sample_text != "阶段：验收（跨行）" {
    abort("M4 fixture merged cell CJK text was not preserved")
  }
  let mut image_count = 0
  for page in doc.pages() {
    for item in page.items {
      match item {
        @mooffice_docx.MoDocPageItem::Image(_) => image_count = image_count + 1
        _ => ()
      }
    }
  }
  if image_count < 1 {
    abort("M4 fixture must keep M2 media")
  }
  for
    variant in [
      @mooffice_docx.Default,
      @mooffice_docx.First,
      @mooffice_docx.Even,
    ] {
    match doc.header_footer(@mooffice_docx.Header, variant) {
      Some(story) if story.present => ()
      _ => abort("M4 fixture header variant missing")
    }
    match doc.header_footer(@mooffice_docx.Footer, variant) {
      Some(story) if story.present => ()
      _ => abort("M4 fixture footer variant missing")
    }
  }
}
