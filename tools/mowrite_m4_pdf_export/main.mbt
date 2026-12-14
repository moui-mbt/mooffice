///|
/// Export the checked-in MoWrite M4 fixture after a real table edit sequence:
/// append-merge two cells, restyle the merged origin, resize a column and a
/// row, save, reopen, then save again. PDF evidence therefore proves persisted
/// structure/format changes on top of the M2 media and M3 page furniture.
fn[A] die(message : String) -> A raise {
  println(message)
  raise @engine.EditFailed(message)
}

///|
fn load(path : String) -> @engine.MoDoc raise {
  let bytes = @fs.read_file_to_bytes(path) catch {
    @fs.IOError(message) => die("fixture read failed: " + message)
  }
  @engine.MoDoc::load(bytes.to_fixedarray()) catch {
    error => die("fixture load failed: " + error.to_string())
  }
}

///|
fn content_table(doc : @engine.MoDoc) -> @engine.MoDocTable raise {
  let tables = doc.tables()
  for table in tables {
    if table.rows >= 4 && table.columns >= 4 {
      return table
    }
  }
  die("M4 fixture content table missing")
}

///|
fn cell_text(
  doc : @engine.MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
) -> String raise {
  let cell = match doc.table_by_id(table_id) {
    Some(table) =>
      match table.origin_cell_at(row, column) {
        Some(cell) => cell
        None =>
          die(
            "cell missing: " +
            table_id +
            " " +
            row.to_string() +
            "," +
            column.to_string(),
          )
      }
    None => die("table missing: " + table_id)
  }
  let builder = StringBuilder()
  for paragraph_index in cell.paragraph_indexes {
    match doc.paragraph_at(paragraph_index) {
      Some(paragraph) => {
        builder.write_string(paragraph.plain_text)
        builder.write_string("\n")
      }
      None => ()
    }
  }
  builder.to_string()
}

///|
fn verify(doc : @engine.MoDoc, label : String) -> Unit raise {
  let table = content_table(doc)
  if table.rows != 4 || table.columns != 4 {
    die(label + ": table must stay 4x4")
  }
  if table.grid_widths_pt.length() != 4 {
    die(label + ": grid widths missing")
  }
  let merged = match table.origin_cell_at(1, 0) {
    Some(cell) => cell
    None => die(label + ": merged origin missing")
  }
  if merged.grid_span != 2 || !merged.merged {
    die(label + ": merged origin span did not persist")
  }
  match merged.shading {
    Some(color) if color.r == 226 && color.g == 239 && color.b == 218 => ()
    _ => die(label + ": merged origin shading did not persist")
  }
  let text = cell_text(doc, table.id, 1, 0)
  if !text.contains("项目 A") || !text.contains("负责人：张伟") {
    die(label + ": append-merge text did not persist")
  }
  match table.row_height_pt(1) {
    Some(value) if (value - 48.0).abs() <= 0.6 => ()
    _ => die(label + ": row height did not persist")
  }
  match table.grid_width_pt(1) {
    Some(value) if (value - 128.0).abs() <= 0.6 => ()
    _ => die(label + ": column width did not persist")
  }
  if doc.page_break_count() != 2 {
    die(label + ": explicit page breaks changed")
  }
  if doc.header_footers().length() != 6 {
    die(
      label +
      ": header/footer stories changed (" +
      doc.header_footers().length().to_string() +
      ")",
    )
  }
  if doc.furniture_degraded() {
    die(label + ": header/footer furniture degraded")
  }
  let setup = doc.page_setup()
  if setup.paper != @engine.A4 || setup.orientation != @engine.Portrait {
    die(label + ": page setup changed")
  }
  let pages = doc.page_count()
  if pages < 3 {
    die(label + ": document must stay at least three pages")
  }
  println(
    label +
    ": table " +
    table.id +
    " 4x4 merged=" +
    table.merged_cell_count.to_string() +
    " break=" +
    doc.page_break_count().to_string() +
    " hf=" +
    doc.header_footers().length().to_string() +
    " pages=" +
    pages.to_string(),
  )
}

///|
fn main {
  if !@engine.pdf_available() {
    let reason = match @engine.pdf_unavailable_reason() {
      Some(value) => value
      None => "PDF export is native-only"
    }
    die("pdf export unavailable: " + reason)
  }
  let doc = load("fixtures/mooffice-mowrite-m4.docx")
  let table = content_table(doc)
  let table_id = table.id
  let mut edited = doc.merge_table_cells(
    table_id,
    1,
    0,
    1,
    1,
    @engine.AppendText,
  ) catch {
    error => die("append merge failed: " + error.to_string())
  }
  edited = edited.set_table_cell_shading(
    table_id,
    1,
    0,
    Some(@engine.MoDocColor::new(226, 239, 218)),
  ) catch {
    error => die("shading failed: " + error.to_string())
  }
  edited = edited.set_table_column_width(table_id, 1, 128.0) catch {
    error => die("column width failed: " + error.to_string())
  }
  edited = edited.set_table_row_height(table_id, 1, 48.0, @engine.AtLeast) catch {
    error => die("row height failed: " + error.to_string())
  }
  let saved = edited.save() catch {
    error => die("first save failed: " + error.to_string())
  }
  let reopened = @engine.MoDoc::load(saved) catch {
    error => die("first reopen failed: " + error.to_string())
  }
  verify(reopened, "first reopen")
  let stable = reopened.save() catch {
    error => die("second save failed: " + error.to_string())
  }
  let reopened_again = @engine.MoDoc::load(stable) catch {
    error => die("second reopen failed: " + error.to_string())
  }
  verify(reopened_again, "second reopen")
  let result = reopened_again.export_pdf() catch {
    error => die("pdf export failed: " + error.to_string())
  }
  @fs.write_bytes_to_file("docs/evidence/mowrite-m4.pdf", result.bytes) catch {
    @fs.IOError(message) => die("pdf write failed: " + message)
  }
  println(
    "wrote docs/evidence/mowrite-m4.pdf (" +
    result.bytes.length().to_string() +
    " bytes, " +
    result.pages.to_string() +
    " pages)",
  )
  if result.pages != reopened_again.page_count() {
    die("PDF page count does not match pagelayout")
  }
}
