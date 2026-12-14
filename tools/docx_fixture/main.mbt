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

  let m3_bytes = @engine.demo_m3_bytes() catch {
    error => {
      println("M3 fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-mowrite-m3.docx",
    Bytes::from_array(m3_bytes),
  ) catch {
    @fs.IOError(message) => println("M3 fixture write failed: " + message)
  }
  println(
    "wrote fixtures/mooffice-mowrite-m3.docx (\{m3_bytes.length()} bytes)",
  )

  let m4_bytes = @engine.demo_m4_bytes() catch {
    error => {
      println("M4 fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-mowrite-m4.docx",
    Bytes::from_array(m4_bytes),
  ) catch {
    @fs.IOError(message) => println("M4 fixture write failed: " + message)
  }
  println(
    "wrote fixtures/mooffice-mowrite-m4.docx (\{m4_bytes.length()} bytes)",
  )

  let m5_bytes = @engine.demo_m5_bytes() catch {
    error => {
      println("M5 fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-mowrite-m5.docx",
    Bytes::from_array(m5_bytes),
  ) catch {
    @fs.IOError(message) => println("M5 fixture write failed: " + message)
  }
  println(
    "wrote fixtures/mooffice-mowrite-m5.docx (\{m5_bytes.length()} bytes)",
  )
}
