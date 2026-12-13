///|
fn wasm_gc_native_only(operation : String) -> String {
  operation +
  " requires the native MoOffice build: moonbitlang/docx2html@0.8.1 and " +
  "moonbitlang/pagelayout@0.8.5 are wired only in the native adapters, not " +
  "in the wasm-gc preview package."
}

///|
pub fn MoDoc::load(bytes : FixedArray[Byte]) -> MoDoc raise MoDocxError {
  let _ = bytes
  raise LoadFailed(wasm_gc_native_only("DOCX load"))
}

///|
pub fn MoDoc::replace_paragraph_text(
  self : MoDoc,
  paragraph_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  let _ = text
  raise EditFailed(wasm_gc_native_only("DOCX paragraph editing"))
}
