///|
/// Export the checked-in MoWrite M3 fixture through the real native DOCX PDF
/// seam. The fixture is saved and reopened first so PDF evidence proves the
/// persisted header/footer, page-break, table and media state. A second export
/// applies Letter landscape through `set_page_setup` to verify PDF page size.
fn write_pdf(path : String, doc : @engine.MoDoc) -> Bool {
  let result = doc.export_pdf() catch {
    error => {
      println("pdf export failed for " + path + ": " + error.to_string())
      return false
    }
  }
  @fs.write_bytes_to_file(path, result.bytes) catch {
    @fs.IOError(message) => {
      println("pdf write failed for " + path + ": " + message)
      return false
    }
  }
  println(
    "wrote " +
    path +
    " (" +
    result.bytes.length().to_string() +
    " bytes, " +
    result.pages.to_string() +
    " pages)",
  )
  true
}

///|
fn main {
  if !@engine.pdf_available() {
    let reason = match @engine.pdf_unavailable_reason() {
      Some(value) => value
      None => "PDF export is native-only"
    }
    println("pdf export unavailable: " + reason)
    return
  }
  let fixture = @fs.read_file_to_bytes("fixtures/mooffice-mowrite-m3.docx") catch {
    @fs.IOError(message) => {
      println("fixture read failed: " + message)
      return
    }
  }
  let loaded = @engine.MoDoc::load(fixture.to_fixedarray()) catch {
    error => {
      println("fixture load failed: " + error.to_string())
      return
    }
  }
  let saved = loaded.save() catch {
    error => {
      println("fixture save failed: " + error.to_string())
      return
    }
  }
  let reopened = @engine.MoDoc::load(saved) catch {
    error => {
      println("fixture reopen failed: " + error.to_string())
      return
    }
  }
  if !write_pdf("docs/evidence/mowrite-m3.pdf", reopened) {
    return
  }
  let setup = reopened.page_setup()
  let landscape = reopened.set_page_setup({
    ..setup,
    paper: @engine.Letter,
    orientation: @engine.Landscape,
    margin_top_pt: 54.0,
    margin_right_pt: 54.0,
    margin_bottom_pt: 54.0,
    margin_left_pt: 54.0,
    header_pt: 24.0,
    footer_pt: 24.0,
  }) catch {
    error => {
      println("page setup failed: " + error.to_string())
      return
    }
  }
  let _ = write_pdf("docs/evidence/mowrite-m3-letter-landscape.pdf", landscape)
}
