///|
fn wasm_gc_native_only(operation : String) -> String {
  operation +
  " requires the native MoOffice build: moonbitlang/mbtexcel@0.4.1 " +
  "only supports native, wasm and js targets, not wasm-gc."
}

///|
pub fn MoWorkbook::load(
  bytes : FixedArray[Byte],
) -> MoWorkbook raise MoXlsxError {
  let _ = bytes
  raise LoadFailed(wasm_gc_native_only("XLSX load"))
}

///|
pub fn MoWorkbook::load_path(path : String) -> MoWorkbook raise MoXlsxError {
  let _ = path
  raise LoadFailed(wasm_gc_native_only("XLSX load"))
}

///|
pub fn MoWorkbook::save(
  self : MoWorkbook,
) -> FixedArray[Byte] raise MoXlsxError {
  let _ = self
  raise SaveFailed(wasm_gc_native_only("XLSX save"))
}

///|
pub fn MoWorkbook::save_path(
  self : MoWorkbook,
  path : String,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = path
  raise SaveFailed(wasm_gc_native_only("XLSX save"))
}

///|
pub fn MoWorkbook::set_cell(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  text : String,
) -> Unit raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = row
  let _ = col
  let _ = text
  raise EditFailed(wasm_gc_native_only("XLSX cell editing"))
}

///|
pub fn MoWorkbook::set_cell_rc(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  text : String,
) -> Unit raise MoXlsxError {
  self.set_cell(sheet_index, row, col, text)
}
