///|
/// Export the MoWrite M2 fixture through the real native DOCX PDF seam for
/// `pdfinfo`/`pdftoppm`/`pdftotext` evidence. The document includes one edited
/// table cell, so the PDF proves that in-memory cell edits are rendered, not
/// only the pristine fixture.
fn main {
  if !@engine.pdf_available() {
    let reason = match @engine.pdf_unavailable_reason() {
      Some(value) => value
      None => "PDF export is native-only"
    }
    println("pdf export unavailable: " + reason)
    return
  }
  let doc = @engine.MoDoc::demo() catch {
    error => {
      println("demo fixture failed: " + error.to_string())
      return
    }
  }
  let edited = doc.replace_cell_run_text(
    0, 1, 1, 0, "单元格2-2 已编辑 · M2 Skia",
  ) catch {
    error => {
      println("cell edit failed: " + error.to_string())
      return
    }
  }
  let formatted = edited.format_cell_run(0, 1, 1, 0, bold=true) catch {
    error => {
      println("cell format failed: " + error.to_string())
      return
    }
  }
  let result = formatted.export_pdf() catch {
    error => {
      println("pdf export failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file("docs/evidence/mowrite-m2.pdf", result.bytes) catch {
    @fs.IOError(message) => println("pdf write failed: " + message)
  }
  println(
    "wrote docs/evidence/mowrite-m2.pdf (\{result.bytes.length()} bytes, \{result.pages} pages, \{result.font_substitutions.length()} font substitutions)",
  )
}
