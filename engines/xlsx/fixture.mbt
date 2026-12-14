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
fn fixture_raw_workbook() -> @xlsx.Workbook raise MoXlsxError {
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

  let calc = workbook.add_sheet("计算") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_value("A1", @xlsx.Numeric(2.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_value("A2", @xlsx.Numeric(3.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_formula("A3", "SUM(A1:A2)", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_formula("B1", "A3*2", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_formula("C1", "$A$3+10", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell("A5", "公式：A3=SUM(A1:A2), B1=A3*2, C1=$A$3+10") catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let base_number_style = @xlsx.Style::with_font(
    @xlsx.Style::with_fill(@xlsx.Style::new(), @xlsx.Fill::solid("E2EFDA")),
    @xlsx.Font::with_values(bold=true, family="Noto Sans CJK SC"),
  )
  let fixed2_style = @xlsx.Style::with_builtin_number_format(
    base_number_style, 2,
  )
  let percent_style = @xlsx.Style::with_builtin_number_format(
    base_number_style, 10,
  )
  let yen_style = @xlsx.Style::with_number_format(
    base_number_style, "\"¥\"#,##0.00",
  )
  let dollar_style = @xlsx.Style::with_number_format(
    base_number_style, "\"$\"#,##0.00",
  )
  let fixed2_id = workbook.add_style(fixed2_style)
  let percent_id = workbook.add_style(percent_style)
  let yen_id = workbook.add_style(yen_style)
  let dollar_id = workbook.add_style(dollar_style)
  calc.set_cell_value("D1", @xlsx.Numeric(1234.5)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_value("D2", @xlsx.Numeric(1234.5)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_style("D2", fixed2_id) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_value("D3", @xlsx.Numeric(0.1234)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_style("D3", percent_id) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_value("D4", @xlsx.Numeric(1234.5)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_style("D4", yen_id) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_value("E1", @xlsx.Numeric(1234.5)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell_style("E1", dollar_id) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  calc.set_cell("A7", "数字格式：General / 0.00 / 0.00% / ¥ / $") catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let summary_live = workbook.add_sheet("汇总") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell("A1", "跨表、错误与缓存对照") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell("A2", "跨表") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell_formula("B2", "'计算'!A3+1", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell("A3", "跨表绝对引用") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell_formula("B3", "'计算'!$A$3+2", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell("A4", "除零") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell_formula("B4", "1/0", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell("A5", "非法引用") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell_formula("B5", "'不存在'!A1", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell("C4", "循环") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell_formula("D4", "D4+1", value="0") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell("E1", "缓存 999 → 应显示 102") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary_live.set_cell_formula("E2", "'计算'!A1+100", value="999") catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  workbook.set_active_sheet(0)
  workbook
}

///|
pub fn sheet_fixture() -> MoWorkbook raise MoXlsxError {
  make_workbook(fixture_raw_workbook())
}

///|
pub fn sheet_fixture_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = fixture_raw_workbook()
  let bytes = @mbtexcel.write(workbook) catch {
    error => raise SaveFailed(xlsx_error(error))
  }
  bytes.to_fixedarray()
}

///|
/// Adds a real M3 evidence sheet to the M0/M1/M2 workbook. The sheet keeps
/// CJK labels, live numeric cells, three chart parts, four conditional-format
/// rules and a frozen first row/column.
fn fixture_m3_evidence_sheet(
  workbook : @xlsx.Workbook,
) -> Int32 raise MoXlsxError {
  let sheet = workbook.add_sheet("M3 图表与条件格式") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let index = workbook.sheets().length() - 1
  let header_style = fixture_header_style(workbook)
  let note_style = fixture_note_style(workbook)

  let table_rows : Array[(String, Double, Double)] = [
    ("华东", 120.0, 80.0),
    ("华南", 95.0, 105.0),
  ]
  let headers = [("A1", "类别"), ("B1", "一月"), ("C1", "二月")]
  for pair in headers {
    let (reference, text) = pair
    sheet.set_cell(reference, text) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_style(reference, header_style) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
  }
  let mut row = 2
  for values in table_rows {
    let (name, january, february) = values
    sheet.set_cell("A\{row}", name) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_value("B\{row}", @xlsx.Numeric(january)) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_value("C\{row}", @xlsx.Numeric(february)) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    row = row + 1
  }

  sheet.set_cell("A5", "趋势") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("B5", "销量") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let trends : Array[(String, Double)] = [
    ("Q1", 40.0),
    ("Q2", 75.0),
    ("Q3", 110.0),
  ]
  row = 6
  for values in trends {
    let (label, value) = values
    sheet.set_cell("A\{row}", label) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_value("B\{row}", @xlsx.Numeric(value)) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    row = row + 1
  }

  sheet.set_cell("A10", "渠道") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("B10", "占比") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let channels : Array[(String, Double)] = [
    ("线上", 45.0),
    ("线下", 30.0),
    ("伙伴", 15.0),
    ("直销", 10.0),
  ]
  row = 11
  for values in channels {
    let (label, value) = values
    sheet.set_cell("A\{row}", label) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_value("B\{row}", @xlsx.Numeric(value)) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    row = row + 1
  }
  sheet.set_cell(
    "A16", "真实 chart part、条件格式与冻结 1 行 + 1 列；无占位图。",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A16", note_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let col_series_one = @xlsx.ChartSeries::new(
    "'M3 图表与条件格式'!$A$2:$A$3",
    "'M3 图表与条件格式'!$B$2:$B$3",
    name="一月",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let col_series_two = @xlsx.ChartSeries::new(
    "'M3 图表与条件格式'!$A$2:$A$3",
    "'M3 图表与条件格式'!$C$2:$C$3",
    name="二月",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let col_options = @xlsx.ChartOptions::new(@xlsx.Col)
  col_options.series.push(col_series_one)
  col_options.series.push(col_series_two)
  col_options.title = "双系列柱状图"
  col_options.dimension = @xlsx.ChartDimension::with_values(480, 260) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.add_chart_with_options("E2", col_options) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let line_series = @xlsx.ChartSeries::new(
    "'M3 图表与条件格式'!$A$6:$A$8",
    "'M3 图表与条件格式'!$B$6:$B$8",
    name="销量趋势",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let line_options = @xlsx.ChartOptions::new(@xlsx.Line)
  line_options.series.push(line_series)
  line_options.title = "季度趋势"
  line_options.dimension = @xlsx.ChartDimension::with_values(480, 260) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.add_chart_with_options("E14", line_options) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let pie_series = @xlsx.ChartSeries::new(
    "'M3 图表与条件格式'!$A$11:$A$14",
    "'M3 图表与条件格式'!$B$11:$B$14",
    name="渠道占比",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let pie_options = @xlsx.ChartOptions::new(@xlsx.Pie)
  pie_options.series.push(pie_series)
  pie_options.title = "渠道占比"
  pie_options.dimension = @xlsx.ChartDimension::with_values(480, 260) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.add_chart_with_options("E31", pie_options) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let data_bar = @xlsx.ConditionalFormatOptions::new("data_bar")
  data_bar.set_min_type("num")
  data_bar.set_min_value("0")
  data_bar.set_max_type("num")
  data_bar.set_max_value("120")
  data_bar.set_bar_color("638EC6")
  sheet.set_conditional_format("B2:B3", [data_bar]) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let color_scale = @xlsx.ConditionalFormatOptions::new("3_color_scale")
  color_scale.set_min_type("num")
  color_scale.set_min_value("80")
  color_scale.set_mid_type("percentile")
  color_scale.set_mid_value("50")
  color_scale.set_max_type("num")
  color_scale.set_max_value("105")
  color_scale.set_min_color("F8696B")
  color_scale.set_mid_color("FFEB84")
  color_scale.set_max_color("63BE7B")
  sheet.set_conditional_format("C2:C3", [color_scale]) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let icon_set = @xlsx.ConditionalFormatOptions::new("icon_set")
  icon_set.set_icon_style("3TrafficLights1")
  icon_set.set_percent(true)
  sheet.set_conditional_format("B6:B8", [icon_set]) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let cell_style = workbook.new_conditional_style(
    @xlsx.Style::with_font(
      @xlsx.Style::with_fill(@xlsx.Style::new(), @xlsx.Fill::solid("FFC7CE")),
      @xlsx.Font::with_values(
        bold=true,
        color="9C0006",
        family="Noto Sans CJK SC",
      ),
    ),
  )
  let cell_is = @xlsx.ConditionalFormatOptions::new("cell")
  cell_is.set_criteria("greaterThan")
  cell_is.set_value("30")
  cell_is.set_format(Some(cell_style))
  sheet.set_conditional_format("B11:B14", [cell_is]) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  sheet.set_row_height(1, 28.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(1, 16.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(2, 12.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(3, 12.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let panes = @xlsx.Panes::with_values(
    freeze=true,
    x_split=1,
    y_split=1,
    top_left_cell="B2",
    active_pane="bottomRight",
  )
  sheet.set_panes(panes) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  index
}

///|
/// Full M3 fixture: all M0/M1/M2 evidence plus a real chart/conditional-format/
/// freeze sheet. Active sheet is the M3 sheet so screenshots open directly on
/// the new evidence.
pub fn sheet_m3_fixture_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = fixture_raw_workbook()
  let index = fixture_m3_evidence_sheet(workbook)
  workbook.set_active_sheet(index)
  let bytes = @mbtexcel.write(workbook) catch {
    error => raise SaveFailed(xlsx_error(error))
  }
  bytes.to_fixedarray()
}

///|
fn fixture_m4_evidence_sheet(
  workbook : @xlsx.Workbook,
) -> Int32 raise MoXlsxError {
  let sheet = workbook.add_sheet("M4 合并验证批注") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let index = workbook.sheets().length() - 1
  let header_style = fixture_header_style(workbook)
  let note_style = fixture_note_style(workbook)

  sheet.set_cell("A1", "MoOffice MoSheet M4 合并标题（CJK）") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A1", header_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.merge_cells("A1:C1") catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  let headers = [("A3", "项目"), ("B3", "状态"), ("C3", "负责人")]
  for pair in headers {
    let (reference, text) = pair
    sheet.set_cell(reference, text) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell_style(reference, header_style) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
  }
  let rows : Array[(String, String, String)] = [
    ("华东", "进行中", "林一"),
    ("华南", "未开始", "陈二"),
    ("华北", "已完成", "周三"),
  ]
  let mut row = 4
  for values in rows {
    let (project, status, owner) = values
    sheet.set_cell("A\{row}", project) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell("B\{row}", status) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    sheet.set_cell("C\{row}", owner) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    row = row + 1
  }

  sheet.add_data_validation_list(
    "B4:B6",
    ["未开始", "进行中", "已完成"],
    allow_blank=true,
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.add_data_validation_list("D4:D5", ["是", "否"], allow_blank=false) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let unsupported = @xlsx.DataValidation::new(true)
  unsupported.set_sqref("E4:E5") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  unsupported.set_sqref_drop_list("'M4 合并验证批注'!$A$1:$A$2")
  workbook.add_data_validation(sheet.name, unsupported) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  workbook.add_comment(sheet.name, {
    cell: "A4",
    author: "wzzc-dev",
    author_id: None,
    text: "华东项目首批交付。\n下周复核库存。",
    paragraph: [],
    width: None,
    height: None,
  }) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  workbook.add_comment(sheet.name, {
    cell: "C4",
    author: "reviewer",
    author_id: None,
    text: "负责人已确认，保留真实批注 round-trip。",
    paragraph: [],
    width: None,
    height: None,
  }) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  sheet.set_cell(
    "A8", "只支持矩形合并且 origin 文本跨区域居中绘制。",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A8", note_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell(
    "A9", "数据验证仅支持 inline list；批注为纯文本。",
  ) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_style("A9", note_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }

  sheet.set_row_height(1, 34.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_row_height(3, 28.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(1, 18.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(2, 14.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(3, 14.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_col_width(4, 12.0) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  index
}

///|
/// Full M4 fixture: M0-M3 evidence plus a fifth sheet with a real three-column
/// CJK merged title, two inline-list validations, and two classic comments.
/// The M3 chart/conditional-format/freeze sheet remains in the same workbook.
pub fn sheet_m4_fixture_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = fixture_raw_workbook()
  ignore(fixture_m3_evidence_sheet(workbook))
  let index = fixture_m4_evidence_sheet(workbook)
  workbook.set_active_sheet(index)
  let bytes = @mbtexcel.write(workbook) catch {
    error => raise SaveFailed(xlsx_error(error))
  }
  bytes.to_fixedarray()
}
