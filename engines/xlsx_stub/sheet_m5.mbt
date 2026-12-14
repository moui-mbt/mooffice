///|
/// wasm-gc mirror of the MoSheet M5 DTO surface. XLSX find/sort/filter
/// operations stay native-only; preview state still compiles against the same
/// app-facing types.

///|
#derive(Eq, Debug)
pub(all) enum MoFindScope {
  FindCurrentSheet
  FindCurrentSelection(MoCellRange)
}

///|
#derive(Eq, Debug)
pub(all) struct MoFindOptions {
  query : String
  replacement : String
  match_case : Bool
  whole_cell : Bool
  scope : MoFindScope
  include_formulas : Bool
}

///|
#derive(Eq, Debug)
pub(all) struct MoFindResult {
  address : MoCellAddress
  match_text : String
  display_text : String
  formula_text : String?
  is_formula : Bool
  replaceable : Bool
  diagnostic : String?
}

///|
#derive(Eq, Debug)
pub(all) struct MoReplaceSummary {
  matched_count : Int32
  replaced_count : Int32
  skipped_count : Int32
  diagnostic : String?
}

///|
#derive(Eq, Debug)
pub(all) enum MoSortTypeOrder {
  SortNumbersTextBoolBlank
}

///|
#derive(Eq, Debug)
pub(all) struct MoSortSpec {
  range : MoCellRange
  key_col : Int32
  ascending : Bool
  has_header : Bool
  type_ordering : MoSortTypeOrder
}

///|
#derive(Eq, Debug)
pub(all) enum MoFilterValueKind {
  FilterText
  FilterNumber
  FilterBool
  FilterBlank
}

///|
#derive(Eq, Debug)
pub(all) struct MoFilterValue {
  display_text : String
  value_type : MoFilterValueKind
  unique_count : Int32
}

///|
#derive(Eq, Debug)
pub(all) struct MoFilterState {
  header_row : Int32
  column : Int32
  allowed_values : Array[String]
  matching_rows : Array[Int32]
  hidden_rows : Array[Int32]
  active : Bool
  diagnostic : String?
}

///|
pub fn MoWorkbook::find_all(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
) -> Array[MoFindResult] raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = options
  raise EditFailed(wasm_gc_native_only("查找"))
}

///|
pub fn MoWorkbook::find_next(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
  start_row : Int32,
  start_col : Int32,
) -> MoFindResult? raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = options
  let _ = start_row
  let _ = start_col
  raise EditFailed(wasm_gc_native_only("查找下一处"))
}

///|
pub fn MoWorkbook::find_previous(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
  start_row : Int32,
  start_col : Int32,
) -> MoFindResult? raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = options
  let _ = start_row
  let _ = start_col
  raise EditFailed(wasm_gc_native_only("查找上一处"))
}

///|
pub fn MoWorkbook::replace_at(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
  row : Int32,
  col : Int32,
) -> MoReplaceSummary raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = options
  let _ = row
  let _ = col
  raise EditFailed(wasm_gc_native_only("替换单元格"))
}

///|
pub fn MoWorkbook::replace_all(
  self : MoWorkbook,
  sheet_index : Int32,
  options : MoFindOptions,
) -> MoReplaceSummary raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = options
  raise EditFailed(wasm_gc_native_only("全部替换"))
}

///|
pub fn MoWorkbook::sort_range(
  self : MoWorkbook,
  sheet_index : Int32,
  spec : MoSortSpec,
) -> Int32 raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = spec
  raise EditFailed(wasm_gc_native_only("范围排序"))
}

///|
pub fn MoWorkbook::filter_values(
  self : MoWorkbook,
  sheet_index : Int32,
  header_row : Int32,
  column : Int32,
  first_data_row : Int32,
  last_data_row : Int32,
) -> Array[MoFilterValue] raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = header_row
  let _ = column
  let _ = first_data_row
  let _ = last_data_row
  raise EditFailed(wasm_gc_native_only("筛选唯一值"))
}

///|
pub fn MoWorkbook::build_filter_state(
  self : MoWorkbook,
  sheet_index : Int32,
  header_row : Int32,
  column : Int32,
  first_data_row : Int32,
  last_data_row : Int32,
  allowed_values : Array[String],
) -> MoFilterState raise MoXlsxError {
  let _ = self
  let _ = sheet_index
  let _ = header_row
  let _ = column
  let _ = first_data_row
  let _ = last_data_row
  let _ = allowed_values
  raise EditFailed(wasm_gc_native_only("筛选视图"))
}
