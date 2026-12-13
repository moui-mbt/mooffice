///|
/// Generate the checked-in MoWrite fixture from the public DOCX engine demo
/// builder. The builder uses `docx2html.write_docx`, writes real page breaks
/// into `word/document.xml`, keeps a three-run mixed-format CJK paragraph, and
/// asserts that pagelayout produces exactly three pages before writing bytes.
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
