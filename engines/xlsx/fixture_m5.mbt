///|
fn fixture_m5_evidence_sheet(
  workbook : @xlsx.Workbook,
) -> Int32 raise MoXlsxError {
  let sheet = workbook.add_sheet("M5 查找排序筛选") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let index = workbook.sheets().length() - 1
  let header_style = fixture_header_style(workbook)
  let note_style = fixture_note_style(workbook)
  let fixed2_style = @xlsx.Style::with_builtin_number_format(
    @xlsx.Style::with_font(
      @xlsx.Style::new(),
      @xlsx.Font::with_values(family="Noto Sans CJK SC"),
    ),
    2,
  )
  let fixed2_id = workbook.add_style(fixed2_style)

  // 5×4 pure-value table: CJK text, numbers, booleans and blanks. The first
  // row is a real header and the remaining four rows can be sorted as a rect.
  let headers : Array[(String, String)] = [
    ("A1", "地区"),
    ("B1", "数量"),
    ("C1", "状态"),
    ("D1", "优先级"),
  ]
  for pair in headers {
    let (reference, text) = pair
    sheet.set_cell(reference, text) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_style(reference, header_style) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
  }
  sheet.set_cell("A2", "华东") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("B2", @xlsx.Numeric(30.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("C2", @xlsx.Bool(true)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("D2", "高") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("A3", "华南") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("B3", @xlsx.Numeric(10.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("C3", @xlsx.Bool(false)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("D3", "低") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("A4", "华北") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("C4", @xlsx.Bool(true)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("D4", "中") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("A5", "西南") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("B5", @xlsx.Numeric(10.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("D5", "中") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  for reference in ["B2", "B3", "B4", "B5"] {
    sheet.set_cell_style(reference, fixed2_id) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
  }

  // Find/replace evidence: ASCII case variants, substring and whole-cell CJK
  // matches, plus one real formula whose cached value is distinct from its raw
  // formula source.
  let find_headers : Array[(String, String)] = [
    ("F1", "查找词"),
    ("G1", "说明"),
    ("H1", "公式区"),
  ]
  for pair in find_headers {
    let (reference, text) = pair
    sheet.set_cell(reference, text) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_style(reference, header_style) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
  }
  let find_rows : Array[(String, String)] = [
    ("Alpha", "大小写差异"),
    ("alpha", "大小写差异"),
    ("Apple pie", "子串 Apple"),
    ("苹果派", "CJK 子串"),
    ("苹果派", "CJK 整格"),
  ]
  let mut row = 2
  for pair in find_rows {
    let (text, note) = pair
    sheet.set_cell("F\{row}", text) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell("G\{row}", note) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    row = row + 1
  }
  sheet.set_cell_formula("H6", "UPPER(F2)", value="ALPHA") catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  sheet.set_cell(
    "A7", "M5：A1:D5 纯值排序；F1:H6 查找替换；公式保留在 H6。",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A7", note_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell(
    "A8", "M4 合并/验证/批注与 M3 图表/条件格式/冻结仍在同一工作簿。",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A8", note_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  sheet.set_row_height(1, 28.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(1, 14.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(2, 12.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(3, 12.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(4, 12.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(6, 16.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(7, 16.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(8, 16.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  index
}

///|
/// Full M5 fixture: all M0-M4 evidence remains; the sixth sheet adds the M5
/// sort/find table and formula evidence, and is active on open.
pub fn sheet_m5_fixture_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = fixture_raw_workbook()
  ignore(fixture_m3_evidence_sheet(workbook))
  ignore(fixture_m4_evidence_sheet(workbook))
  let index = fixture_m5_evidence_sheet(workbook)
  workbook.set_active_sheet(index)
  let bytes = @mbtexcel.write(workbook) catch {
    error => raise SaveFailed(xlsx_error(error))
  }
  bytes.to_fixedarray()
}
