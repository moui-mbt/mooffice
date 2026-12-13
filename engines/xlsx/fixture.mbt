///|
/// Programmatic MoSheet M1 fixture. It exercises styled CJK headers,
/// number/formula/boolean/text cells, explicit row and column dimensions,
/// merged cells and a border/number-format style that style edits must
/// preserve.
fn fixture_header_style(workbook : @xlsx.Workbook) -> Int32 {
  let style = @xlsx.Style::with_alignment(
    @xlsx.Style::with_fill(
      @xlsx.Style::with_font(
        @xlsx.Style::new(),
        @xlsx.Font::with_values(
          bold=true,
          size=12.0,
          color="FFFFFF",
          family="Noto Sans CJK SC",
        ),
      ),
      @xlsx.Fill::solid("1F4E79"),
    ),
    @xlsx.Alignment::with_values(horizontal="center", vertical="center"),
  )
  workbook.add_style(style)
}

///|
fn fixture_total_style(workbook : @xlsx.Workbook) -> Int32 {
  let border = @xlsx.Border::with_values("bottom", color="1F4E79", style=1)
  let style = @xlsx.Style::with_border(
    @xlsx.Style::with_fill(
      @xlsx.Style::with_font(
        @xlsx.Style::new(),
        @xlsx.Font::with_values(bold=true, size=12.0, family="Noto Sans CJK SC"),
      ),
      @xlsx.Fill::solid("FFF2CC"),
    ),
    [border],
  )
  let style = @xlsx.Style::with_builtin_number_format(style, 2)
  workbook.add_style(style)
}

///|
fn fixture_note_style(workbook : @xlsx.Workbook) -> Int32 {
  let style = @xlsx.Style::with_alignment(
    @xlsx.Style::with_font(
      @xlsx.Style::new(),
      @xlsx.Font::with_values(
        italic=true,
        size=10.0,
        color="5B6B82",
        family="Noto Sans CJK SC",
      ),
    ),
    @xlsx.Alignment::with_values(horizontal="left", vertical="center"),
  )
  workbook.add_style(style)
}

///|
pub fn sheet_fixture() -> MoWorkbook raise MoXlsxError {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("M1 证据") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let header_style = fixture_header_style(workbook)
  let total_style = fixture_total_style(workbook)
  let note_style = fixture_note_style(workbook)

  let headers = ["项目", "一月", "二月", "合计"]
  let header_refs = ["A1", "B1", "C1", "D1"]
  for index, header in headers {
    let reference = header_refs[index]
    sheet.set_cell(reference, header) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_style(reference, header_style) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
  }

  let rows : Array[(String, Double, Double)] = [
    ("华东", 120.0, 80.0),
    ("华南", 95.5, 104.5),
    ("华北", 42.0, 58.0),
  ]
  let mut row = 2
  for values in rows {
    let (name, january, february) = values
    let reference = "A\{row}"
    sheet.set_cell(reference, name) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_value("B\{row}", @xlsx.Numeric(january)) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_value("C\{row}", @xlsx.Numeric(february)) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_formula(
      "D\{row}",
      "SUM(B\{row}:C\{row})",
      value=(january + february).to_string(),
    ) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    row = row + 1
  }

  sheet.set_cell("A5", "合计") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_formula("B5", "SUM(B2:B4)", value="257.5") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_formula("C5", "SUM(C2:C4)", value="242.5") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_formula("D5", "SUM(D2:D4)", value="500") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  for reference in ["A5", "B5", "C5", "D5"] {
    sheet.set_cell_style(reference, total_style) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
  }

  // 2×3 paste source: B7:D8 = number/empty/formula then text/boolean/empty.
  sheet.set_cell_value("B7", @xlsx.Numeric(42.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_formula("D7", "SUM(B2:B4)", value="257.5") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("B8", "复制文本") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("C8", @xlsx.Bool(true)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("A7", "复制源 2×3") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A7", note_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  sheet.set_cell("A10", "合并标题") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.merge_cells("A10:C10") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A10", header_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell(
    "A11", "公式复制保留原始文本，不做相对引用翻译；样式编辑仅保证 M1 子集。",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A11", note_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  sheet.set_row_height(1, 30.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_row_height(2, 24.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_row_height(5, 28.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_row_height(10, 34.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(1, 18.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(2, 11.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(3, 13.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(4, 15.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  workbook.set_active_sheet(0)
  make_workbook(workbook)
}

///|
pub fn sheet_fixture_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = sheet_fixture()
  workbook.save()
}
