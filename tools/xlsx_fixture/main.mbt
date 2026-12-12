///|
fn main {
  let bytes = @engine.demo_bytes() catch {
    error => {
      println("fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-demo.xlsx",
    Bytes::from_array(bytes[:]),
  ) catch {
    @fs.IOError(message) => println("fixture write failed: " + message)
  }
  println("wrote fixtures/mooffice-demo.xlsx (\{bytes.length()} bytes)")
}
