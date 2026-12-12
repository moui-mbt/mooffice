///|
/// Generate the checked-in MoWrite fixture from the public DOCX engine demo
/// builder. The builder uses `docx2html.write_docx` with one run per
/// paragraph, CJK title/body text, and asserts that pagelayout produces at
/// least two A4 pages before the bytes are written.
fn main {
  let bytes = @engine.demo_bytes() catch {
    error => {
      println("fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-demo.docx",
    Bytes::from_array(bytes),
  ) catch {
    @fs.IOError(message) => println("fixture write failed: " + message)
  }
  println("wrote fixtures/mooffice-demo.docx (\{bytes.length()} bytes)")
}
