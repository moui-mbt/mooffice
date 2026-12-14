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
  let sheet_bytes = @engine.sheet_fixture_bytes() catch {
    error => {
      println("MoSheet M1 fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-sheet.xlsx",
    Bytes::from_array(sheet_bytes[:]),
  ) catch {
    @fs.IOError(message) => println("MoSheet fixture write failed: " + message)
  }
  println("wrote fixtures/mooffice-sheet.xlsx (\{sheet_bytes.length()} bytes)")
  let sheet_m3_bytes = @engine.sheet_m3_fixture_bytes() catch {
    error => {
      println("MoSheet M3 fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-sheet-m3.xlsx",
    Bytes::from_array(sheet_m3_bytes[:]),
  ) catch {
    @fs.IOError(message) =>
      println("MoSheet M3 fixture write failed: " + message)
  }
  println(
    "wrote fixtures/mooffice-sheet-m3.xlsx (\{sheet_m3_bytes.length()} bytes)",
  )
  let sheet_m4_bytes = @engine.sheet_m4_fixture_bytes() catch {
    error => {
      println("MoSheet M4 fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-sheet-m4.xlsx",
    Bytes::from_array(sheet_m4_bytes[:]),
  ) catch {
    @fs.IOError(message) =>
      println("MoSheet M4 fixture write failed: " + message)
  }
  println(
    "wrote fixtures/mooffice-sheet-m4.xlsx (\{sheet_m4_bytes.length()} bytes)",
  )
  let sheet_m5_bytes = @engine.sheet_m5_fixture_bytes() catch {
    error => {
      println("MoSheet M5 fixture generation failed: " + error.to_string())
      return
    }
  }
  @fs.write_bytes_to_file(
    "fixtures/mooffice-sheet-m5.xlsx",
    Bytes::from_array(sheet_m5_bytes[:]),
  ) catch {
    @fs.IOError(message) =>
      println("MoSheet M5 fixture write failed: " + message)
  }
  println(
    "wrote fixtures/mooffice-sheet-m5.xlsx (\{sheet_m5_bytes.length()} bytes)",
  )
}
