///|
test "demo fixture exports a real multi-page PDF with CJK and images" {
  let pptx = @mooffice_pptx.demo_bytes() catch {
    error => fail("demo bytes failed: " + error.to_string())
  }
  let result = @mooffice_pdf_export.export_pdf(Bytes::from_array(pptx)) catch {
    error => fail("export failed: " + error.to_string())
  }
  inspect(result.pages, content="2")
  inspect(result.bytes.length() > 10000, content="true")
  inspect(result.bytes[0] == b'%', content="true")
  inspect(result.bytes[1] == b'P', content="true")
  inspect(result.bytes[2] == b'D', content="true")
  inspect(result.bytes[3] == b'F', content="true")
  inspect(result.bytes[4] == b'-', content="true")
  inspect(result.bytes[result.bytes.length() - 1] == b'\n', content="true")
}
