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

///|
pub fn MoDoc::replace_run_text(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  let _ = run_index
  let _ = text
  raise EditFailed(wasm_gc_native_only("DOCX run editing"))
}

///|
pub fn MoDoc::replace_cell_run_text(
  self : MoDoc,
  table_index : Int32,
  row : Int32,
  column : Int32,
  run_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_index
  let _ = row
  let _ = column
  let _ = run_index
  let _ = text
  raise EditFailed(wasm_gc_native_only("DOCX table cell editing"))
}

///|
pub fn MoDoc::format_cell_run(
  self : MoDoc,
  table_index : Int32,
  row : Int32,
  column : Int32,
  run_index : Int32,
  bold? : Bool,
  italic? : Bool,
  underline? : Bool,
  font_size_pt? : Double,
  color? : MoDocColor,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_index
  let _ = row
  let _ = column
  let _ = run_index
  let _ = bold
  let _ = italic
  let _ = underline
  let _ = font_size_pt
  let _ = color
  raise EditFailed(wasm_gc_native_only("DOCX table cell formatting"))
}

///|
pub fn MoDoc::format_run(
  self : MoDoc,
  paragraph_index : Int32,
  run_index : Int32,
  bold? : Bool,
  italic? : Bool,
  underline? : Bool,
  font_size_pt? : Double,
  color? : MoDocColor,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  let _ = run_index
  let _ = bold
  let _ = italic
  let _ = underline
  let _ = font_size_pt
  let _ = color
  raise EditFailed(wasm_gc_native_only("DOCX run formatting"))
}

///|
pub fn MoDoc::set_paragraph_alignment(
  self : MoDoc,
  paragraph_index : Int32,
  align : MoDocAlign,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  let _ = align
  raise EditFailed(wasm_gc_native_only("DOCX paragraph alignment"))
}

///|
pub fn MoDoc::insert_paragraph_after(
  self : MoDoc,
  paragraph_index : Int32,
  text : String,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  let _ = text
  raise EditFailed(wasm_gc_native_only("DOCX paragraph insertion"))
}

///|
pub fn MoDoc::delete_paragraph(
  self : MoDoc,
  paragraph_index : Int32,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  raise EditFailed(wasm_gc_native_only("DOCX paragraph deletion"))
}

///|
pub fn MoDoc::edit_header_footer(
  self : MoDoc,
  kind : MoHeaderFooterKind,
  variant : MoHeaderFooterVariant,
  paragraphs : Array[String],
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = kind
  let _ = variant
  let _ = paragraphs
  raise EditFailed(wasm_gc_native_only("DOCX header/footer editing"))
}

///|
pub fn MoDoc::insert_page_break_after(
  self : MoDoc,
  paragraph_index : Int32,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  raise EditFailed(wasm_gc_native_only("DOCX page break insertion"))
}

///|
pub fn MoDoc::delete_page_break(
  self : MoDoc,
  paragraph_index : Int32,
  ordinal : Int32,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = paragraph_index
  let _ = ordinal
  raise EditFailed(wasm_gc_native_only("DOCX page break deletion"))
}

///|
pub fn MoDoc::set_page_setup(
  self : MoDoc,
  setup : MoPageSetup,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = setup
  raise EditFailed(wasm_gc_native_only("DOCX page setup editing"))
}

///|
pub fn MoDoc::insert_table_row(
  self : MoDoc,
  table_id : String,
  row : Int32,
  before : Bool,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  let _ = before
  raise EditFailed(wasm_gc_native_only("DOCX table row insertion"))
}

///|
pub fn MoDoc::delete_table_row(
  self : MoDoc,
  table_id : String,
  row : Int32,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  raise EditFailed(wasm_gc_native_only("DOCX table row deletion"))
}

///|
pub fn MoDoc::insert_table_column(
  self : MoDoc,
  table_id : String,
  column : Int32,
  before : Bool,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = column
  let _ = before
  raise EditFailed(wasm_gc_native_only("DOCX table column insertion"))
}

///|
pub fn MoDoc::delete_table_column(
  self : MoDoc,
  table_id : String,
  column : Int32,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = column
  raise EditFailed(wasm_gc_native_only("DOCX table column deletion"))
}

///|
pub fn MoDoc::set_table_column_width(
  self : MoDoc,
  table_id : String,
  column : Int32,
  width_pt : Double,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = column
  let _ = width_pt
  raise EditFailed(wasm_gc_native_only("DOCX table column width editing"))
}

///|
pub fn MoDoc::set_table_row_height(
  self : MoDoc,
  table_id : String,
  row : Int32,
  height_pt : Double,
  rule : MoDocHeightRule,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  let _ = height_pt
  let _ = rule
  raise EditFailed(wasm_gc_native_only("DOCX table row height editing"))
}

///|
pub fn MoDoc::merge_table_cells(
  self : MoDoc,
  table_id : String,
  r1 : Int32,
  c1 : Int32,
  r2 : Int32,
  c2 : Int32,
  policy : MoDocMergeContentPolicy,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = r1
  let _ = c1
  let _ = r2
  let _ = c2
  let _ = policy
  raise EditFailed(wasm_gc_native_only("DOCX table cell merge"))
}

///|
pub fn MoDoc::split_table_cell(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  let _ = column
  raise EditFailed(wasm_gc_native_only("DOCX table cell split"))
}

///|
pub fn MoDoc::set_table_cell_shading(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  color : MoDocColor?,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  let _ = column
  let _ = color
  raise EditFailed(wasm_gc_native_only("DOCX table cell shading editing"))
}

///|
pub fn MoDoc::set_table_cell_borders(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  update : MoDocCellBorderUpdate,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  let _ = column
  let _ = update
  raise EditFailed(wasm_gc_native_only("DOCX table cell border editing"))
}

///|
pub fn MoDoc::set_table_cell_horizontal_alignment(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  align : MoDocAlign,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  let _ = column
  let _ = align
  raise EditFailed(wasm_gc_native_only("DOCX table cell horizontal alignment"))
}

///|
pub fn MoDoc::set_table_cell_vertical_alignment(
  self : MoDoc,
  table_id : String,
  row : Int32,
  column : Int32,
  align : MoDocVerticalAlign,
) -> MoDoc raise MoDocxError {
  let _ = self
  let _ = table_id
  let _ = row
  let _ = column
  let _ = align
  raise EditFailed(wasm_gc_native_only("DOCX table cell vertical alignment"))
}
