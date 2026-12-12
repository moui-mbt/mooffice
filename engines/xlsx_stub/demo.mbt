///|
fn stub_cell(
  row : Int32,
  col : Int32,
  raw : String,
  kind : MoCellKind,
) -> MoCell {
  {
    address: { row, col, },
    raw,
    display: raw,
    formula: None,
    kind,
    style: MoCellStyle::plain(),
  }
}

///|
fn stub_sheet(name : String, cells : Array[MoCell]) -> MoSheet {
  let sparse : Map[String, MoCell] = Map([])
  for cell in cells {
    sparse[cell.address.ref_name()] = cell
  }
  {
    name,
    row_count: excel_max_rows,
    col_count: excel_max_cols,
    hidden: false,
    cells: sparse,
  }
}

///|
pub fn MoWorkbook::demo() -> MoWorkbook raise MoXlsxError {
  if excel_max_rows < 1 {
    raise BuildFailed("invalid spreadsheet grid")
  }
  {
    sheets_data: [
      stub_sheet("概览", [
        stub_cell(1, 1, "MoOffice MoSheet · Web 预览", Text),
        stub_cell(3, 1, "提示", Text),
        stub_cell(
          4,
          1,
          "当前 wasm-gc 构建只提供网格预览；XLSX 打开与保存需要 native 目标。",
          Text,
        ),
      ]),
      stub_sheet("数据", [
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
  }
}

///|
pub fn demo_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = MoWorkbook::demo()
  workbook.save()
}
