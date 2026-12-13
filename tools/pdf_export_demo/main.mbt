///|
/// Write the preserved M2 non-chart demo presentation through the native PDF
/// seam for `pdfinfo`/`pdftoppm` evidence. M3 chart decks deliberately return
/// an Unsupported graphic-frame error, so they cannot be used as PDF evidence.
/// This is not a mock exporter: the bytes come from
/// `@engine.demo_non_chart_bytes()` and the PDF comes from pagelayout.
fn main {
  if !@pdf_export.pdf_available() {
    let reason = match @pdf_export.unavailable_reason() {
      Some(value) => value
      None => "PDF export is native-only"
    }
    println("pdf export unavailable: " + reason)
    return
  }
  let pptx = @engine.demo_non_chart_bytes() catch {
    error => {
      println("demo fixture failed: " + error.to_string())
      return
    }
  }
  let result = @pdf_export.export_pdf(Bytes::from_array(pptx)) catch {
    error => {
      println("pdf export failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file("docs/evidence/moslide-m2.pdf", result.bytes) catch {
    @fs.IOError(message) => println("pdf write failed: " + message)
  }
  println(
    "wrote docs/evidence/moslide-m2.pdf (\{result.bytes.length()} bytes, \{result.pages} pages, \{result.font_substitutions.length()} font substitutions)",
  )
}
