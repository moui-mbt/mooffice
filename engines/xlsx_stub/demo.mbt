///|
fn stub_cell(
  row : Int32,
  col : Int32,
  raw : String,
  kind : MoCellKind,
) -> MoCell {
  let value = match kind {
    Empty => MoValueEmpty
    Text => MoValueText(raw)
    Number => {
      let numeric = Some(@string.parse_double(raw)) catch { _ => None }
      match numeric {
        Some(number) => MoValueNumber(number)
        None => MoValueText(raw)
      }
    }
    Bool => MoValueBool(raw.to_upper() == "TRUE")
    Formula =>
      if raw.has_prefix("=") {
        MoValueFormula(raw)
      } else {
        MoValueFormula("=" + raw)
      }
    ErrorCell => MoValueText(raw)
  }
  {
    address: { row, col, },
    raw,
    display: raw,
    formatted_display: raw,
    cached_display: None,
    error: None,
    formula: None,
    kind,
    style: MoCellStyle::plain(),
    value,
  }
}

///|
fn stub_sheet(name : String, index : Int32, cells : Array[MoCell]) -> MoSheet {
  let sparse : Map[String, MoCell] = Map([])
  for cell in cells {
    sparse[cell.address.ref_name()] = cell
  }
  {
    name,
    index,
    row_count: excel_max_rows,
    col_count: excel_max_cols,
    hidden: false,
    cells: sparse,
    row_heights: Map([]),
    col_widths: Map([]),
    default_row_height_pt: 15.0,
    default_col_width_chars: 8.0,
    merged_ranges: [],
    used_range: stub_used_range_of(sparse),
    charts: [],
    conditional_formats: [],
    freeze_panes: MoFreezePanes::none(),
    merged_cells: [],
    data_validations: [],
    comments: [],
    m4_diagnostics: [],
  }
}

///|
pub fn MoWorkbook::demo() -> MoWorkbook raise MoXlsxError {
  if excel_max_rows < 1 {
    raise BuildFailed("invalid spreadsheet grid")
  }
  let result : MoWorkbook = {
    sheets_data: [
      stub_sheet("概览", 0, [
        stub_cell(1, 1, "MoOffice MoSheet · Web 预览", Text),
        stub_cell(3, 1, "提示", Text),
        stub_cell(
          4,
          1,
          "当前 wasm-gc 构建只提供网格预览；XLSX 打开与保存需要 native 目标。",
          Text,
        ),
      ]),
      stub_sheet("数据", 1, [
        stub_cell(1, 1, "项目", Text),
        stub_cell(1, 2, "一月", Text),
        stub_cell(1, 3, "二月", Text),
        stub_cell(1, 4, "合计", Text),
        stub_cell(2, 1, "Web 示例", Text),
        stub_cell(2, 2, "120", Number),
        stub_cell(2, 3, "80", Number),
        stub_cell(2, 4, "=SUM(B2:C2)（native 计算）", Formula),
        stub_cell(4, 1, "CJK 字体预览", Text),
      ]),
    ],
    active_index: 0,
    recalc_info: {
      formula_count: 1,
      evaluated_count: 0,
      cycle_count: 0,
      error_count: 0,
      limit_hit: false,
      limit: 4096,
    },
  }
  result
}

///|
pub fn demo_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = MoWorkbook::demo()
  workbook.save()
}
