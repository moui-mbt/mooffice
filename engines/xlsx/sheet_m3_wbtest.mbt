///|
fn m3_test_raw_workbook() -> @xlsx.Workbook raise MoXlsxError {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("Sheet1") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("A1", "类别") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("B1", "一月") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("C1", "二月") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("A2", "华东") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell("A3", "华南") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("B2", @xlsx.Numeric(120.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("B3", @xlsx.Numeric(95.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("C2", @xlsx.Numeric(80.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  sheet.set_cell_value("C3", @xlsx.Numeric(105.0)) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  workbook
}

///|
fn m3_test_load(workbook : @xlsx.Workbook) -> MoWorkbook raise MoXlsxError {
  let bytes = @mbtexcel.write(workbook) catch {
    error => raise SaveFailed(xlsx_error(error))
  }
  MoWorkbook::load(bytes.to_fixedarray())
}

///|
fn m3_test_fixture_load() -> MoWorkbook raise MoXlsxError {
  MoWorkbook::load(sheet_m3_fixture_bytes())
}

///|
fn m3_chart_by_anchor(
  charts : Array[MoSheetChart],
  anchor : String,
) -> MoSheetChart? {
  for chart in charts {
    if chart.anchor_ref() == anchor {
      return Some(chart)
    }
  }
  None
}

///|
test "M3 fixture exposes charts, conditional formats and frozen panes" {
  let workbook = m3_test_fixture_load() catch {
    error => fail("fixture load failed: " + error.to_string())
  }
  assert_eq(workbook.sheet_count(), 4)
  let sheet = workbook.sheet_at(3) catch {
    error => fail("M3 sheet missing: " + error.to_string())
  }
  assert_eq(sheet.name, "M3 图表与条件格式")
  assert_eq(sheet.charts.length(), 3)
  assert_eq(sheet.conditional_formats.length(), 4)
  assert_eq(sheet.freeze_panes.frozen_rows, 1)
  assert_eq(sheet.freeze_panes.frozen_cols, 1)
  assert_eq(sheet.freeze_panes.top_left_cell, "B2")
  assert_false(sheet.freeze_panes.split_mode)

  let col = match m3_chart_by_anchor(sheet.charts, "E2") {
    Some(chart) => chart
    None => fail("Col chart anchor E2 missing")
  }
  assert_eq(col.kind, MoSheetChartCol)
  assert_eq(col.title, Some("双系列柱状图"))
  assert_eq(col.categories, ["华东", "华南"])
  assert_eq(col.series.length(), 2)
  assert_eq(col.series[0].label, "一月")
  assert_eq(col.series[0].values, [120.0, 95.0])
  assert_eq(col.series[1].label, "二月")
  assert_eq(col.series[1].values, [80.0, 105.0])
  assert_true(col.frame.width_px > 400.0)
  assert_true(col.frame.height_px > 200.0)

  let line = match m3_chart_by_anchor(sheet.charts, "E14") {
    Some(chart) => chart
    None => fail("Line chart anchor E14 missing")
  }
  assert_eq(line.kind, MoSheetChartLine)
  assert_eq(line.categories, ["Q1", "Q2", "Q3"])
  assert_eq(line.series.length(), 1)
  assert_eq(line.series[0].values, [40.0, 75.0, 110.0])

  let pie = match m3_chart_by_anchor(sheet.charts, "E31") {
    Some(chart) => chart
    None => fail("Pie chart anchor E31 missing")
  }
  assert_eq(pie.kind, MoSheetChartPie)
  assert_eq(pie.categories, ["线上", "线下", "伙伴", "直销"])
  assert_eq(pie.series[0].values, [45.0, 30.0, 15.0, 10.0])

  let data_bar = sheet.conditional_formats[0]
  assert_eq(data_bar.kind, ConditionalDataBar)
  assert_eq(data_bar.range, "B2:B3")
  assert_eq(data_bar.colors, ["638EC6"])
  assert_eq(data_bar.thresholds.length(), 2)
  let color_scale = sheet.conditional_formats[1]
  assert_eq(color_scale.kind, ConditionalColorScale)
  assert_eq(color_scale.colors.length(), 3)
  let icon_set = sheet.conditional_formats[2]
  assert_eq(icon_set.kind, ConditionalIconSet)
  assert_eq(icon_set.icon_style, Some("3TrafficLights1"))
  let cell_is = sheet.conditional_formats[3]
  assert_eq(cell_is.kind, ConditionalCellIs)
  assert_eq(cell_is.operator, ConditionalGreaterThan)
  assert_eq(cell_is.values, ["30"])
  assert_eq(cell_is.fill_hex, Some("FFC7CE"))
  assert_eq(cell_is.font_color_hex, Some("9C0006"))
  assert_true(cell_is.font_bold)
}

///|
test "M3 fixture round-trips chart, conditional-format and freeze DTOs" {
  let first = m3_test_fixture_load() catch {
    error => fail("fixture load failed: " + error.to_string())
  }
  let sheet = first.sheet_at(3) catch {
    error => fail("M3 sheet missing: " + error.to_string())
  }
  let bytes = first.save() catch {
    error => fail("fixture save failed: " + error.to_string())
  }
  let second = MoWorkbook::load(bytes) catch {
    error => fail("fixture reopen failed: " + error.to_string())
  }
  let reopened = second.sheet_at(3) catch {
    error => fail("reopened M3 sheet missing: " + error.to_string())
  }
  assert_eq(reopened.charts.length(), sheet.charts.length())
  for index in 0..<sheet.charts.length() {
    let before = sheet.charts[index]
    let after = reopened.charts[index]
    assert_eq(after.kind, before.kind)
    assert_eq(after.title, before.title)
    assert_eq(after.categories, before.categories)
    assert_eq(after.frame.anchor, before.frame.anchor)
    assert_eq(after.series.length(), before.series.length())
    for series_index in 0..<before.series.length() {
      assert_eq(
        after.series[series_index].label,
        before.series[series_index].label,
      )
      assert_eq(
        after.series[series_index].values,
        before.series[series_index].values,
      )
    }
  }
  assert_eq(
    reopened.conditional_formats.length(),
    sheet.conditional_formats.length(),
  )
  for index in 0..<sheet.conditional_formats.length() {
    let before = sheet.conditional_formats[index]
    let after = reopened.conditional_formats[index]
    assert_eq(after.kind, before.kind)
    assert_eq(after.range, before.range)
    assert_eq(after.colors, before.colors)
    assert_eq(after.operator, before.operator)
    assert_eq(after.values, before.values)
    assert_eq(after.fill_hex, before.fill_hex)
    assert_eq(after.font_color_hex, before.font_color_hex)
  }
  assert_eq(reopened.freeze_panes.frozen_rows, sheet.freeze_panes.frozen_rows)
  assert_eq(reopened.freeze_panes.frozen_cols, sheet.freeze_panes.frozen_cols)
  assert_eq(
    reopened.freeze_panes.top_left_cell,
    sheet.freeze_panes.top_left_cell,
  )
}

///|
test "M3 chart kind mapping covers Bar and reports unsupported stacks" {
  let (bar_kind, bar_diag) = m3_chart_kind(
    "<c:barChart><c:barDir val=\"bar\"/></c:barChart>",
    ["barChart"],
  )
  assert_eq(bar_kind, MoSheetChartBar)
  assert_eq(bar_diag, None)
  let (stacked, stacked_diag) = m3_chart_kind(
    "<c:barChart><c:barDir val=\"col\"/><c:grouping val=\"stacked\"/></c:barChart>",
    ["barChart"],
  )
  assert_eq(stacked, MoSheetChartUnsupported("堆叠条形图"))
  assert_true(stacked_diag is Some(_))
  let (mixed, mixed_diag) = m3_chart_kind("<c:plotArea/>", [
    "barChart", "lineChart",
  ])
  assert_eq(mixed, MoSheetChartUnsupported("组合图"))
  assert_true(mixed_diag is Some(_))
  let (scatter, scatter_diag) = m3_chart_kind("<c:scatterChart/>", [
    "scatterChart",
  ])
  assert_eq(scatter, MoSheetChartUnsupported("scatterChart"))
  assert_true(scatter_diag is Some(_))
}

///|
test "M3 chart missing range and malformed XML keep anchor with diagnostics" {
  let workbook = m3_test_raw_workbook() catch {
    error => fail("raw fixture failed: " + error.to_string())
  }
  let sheet = match workbook.sheet("Sheet1") {
    Some(sheet) => sheet
    None => abort("Sheet1 missing")
  }
  let series = @xlsx.ChartSeries::new(
    "Missing!$A$1:$A$2",
    "Missing!$B$1:$B$2",
    name="缺失",
  ) catch {
    error => fail("series build failed: " + xlsx_error(error))
  }
  let options = @xlsx.ChartOptions::new(@xlsx.Col)
  options.series.push(series)
  options.title = "缺失范围"
  sheet.add_chart_with_options("E2", options) catch {
    error => fail("chart build failed: " + xlsx_error(error))
  }
  sheet.add_chart("H2", "<c:chartSpace><c:chart></c:chart></c:chartSpace>") catch {
    error => fail("malformed chart build failed: " + xlsx_error(error))
  }
  // Exercise the DTO parser directly with a retained malformed chart part.
  // Upstream `read` rejects invalid XML before a workbook can open, so this
  // path pins the boundary behavior without pretending the reader recovered.
  let loaded = make_workbook(workbook)
  let sheet_dto = loaded.sheet_at(0) catch {
    error => fail("sheet missing: " + error.to_string())
  }
  assert_eq(sheet_dto.charts.length(), 2)
  let missing = match m3_chart_by_anchor(sheet_dto.charts, "E2") {
    Some(chart) => chart
    None => fail("missing-range chart anchor lost")
  }
  assert_true(missing.diagnostic is Some(_))
  let missing_diag = match missing.diagnostic {
    Some(text) => text
    None => ""
  }
  assert_true(missing_diag.contains("无法解析"))
  let broken = match m3_chart_by_anchor(sheet_dto.charts, "H2") {
    Some(chart) => chart
    None => fail("malformed chart anchor lost")
  }
  assert_eq(broken.kind, MoSheetChartUnsupported("未知"))
  assert_true(broken.diagnostic is Some(_))
}

///|
test "M3 cross-sheet chart series read real cells" {
  let workbook = m3_test_raw_workbook() catch {
    error => fail("raw fixture failed: " + error.to_string())
  }
  let other = workbook.add_sheet("其他") catch {
    error => fail("other sheet build failed: " + xlsx_error(error))
  }
  other.set_cell("A1", "甲") catch {
    _ => ()
  }
  other.set_cell("A2", "乙") catch {
    _ => ()
  }
  other.set_cell_value("B1", @xlsx.Numeric(11.0)) catch {
    _ => ()
  }
  other.set_cell_value("B2", @xlsx.Numeric(22.0)) catch {
    _ => ()
  }
  let sheet = match workbook.sheet("Sheet1") {
    Some(sheet) => sheet
    None => abort("Sheet1 missing")
  }
  let series = @xlsx.ChartSeries::new(
    "'其他'!$A$1:$A$2",
    "'其他'!$B$1:$B$2",
    name="跨表",
  ) catch {
    error => fail("series build failed: " + xlsx_error(error))
  }
  let options = @xlsx.ChartOptions::new(@xlsx.Line)
  options.series.push(series)
  sheet.add_chart_with_options("E2", options) catch {
    error => fail("chart build failed: " + xlsx_error(error))
  }
  let loaded = m3_test_load(workbook) catch {
    error => fail("load failed: " + error.to_string())
  }
  let sheet_dto = loaded.sheet_at(0) catch {
    error => fail("sheet missing: " + error.to_string())
  }
  let chart = sheet_dto.charts[0]
  assert_eq(chart.kind, MoSheetChartLine)
  assert_eq(chart.categories, ["甲", "乙"])
  assert_eq(chart.series[0].values, [11.0, 22.0])
}

///|
test "M3 chart insertion by selection validates data and round-trips" {
  let workbook = m3_test_raw_workbook() catch {
    error => fail("raw fixture failed: " + error.to_string())
  }
  let mo = m3_test_load(workbook) catch {
    error => fail("load failed: " + error.to_string())
  }
  mo.insert_chart_from_selection(0, MoSheetChartCol, 1, 1, 3, 3, 5, 5) catch {
    error => fail("insert chart failed: " + error.to_string())
  }
  let sheet = mo.sheet_at(0) catch {
    error => fail("sheet missing: " + error.to_string())
  }
  assert_eq(sheet.charts.length(), 1)
  let chart = sheet.charts[0]
  assert_eq(chart.kind, MoSheetChartCol)
  assert_eq(chart.categories, ["华东", "华南"])
  assert_eq(chart.series.length(), 2)
  assert_eq(chart.series[0].label, "一月")
  assert_eq(chart.series[0].values, [120.0, 95.0])
  assert_eq(chart.series[1].label, "二月")
  assert_eq(chart.series[1].values, [80.0, 105.0])
  let bytes = mo.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_sheet = reopened.sheet_at(0) catch {
    error => fail("reopened sheet missing: " + error.to_string())
  }
  assert_eq(reopened_sheet.charts.length(), 1)
  assert_eq(reopened_sheet.charts[0].frame.anchor.row, 5)
  assert_eq(reopened_sheet.charts[0].frame.anchor.col, 5)
  assert_eq(reopened_sheet.charts[0].categories, ["华东", "华南"])
  assert_eq(reopened_sheet.charts[0].series[1].values, [80.0, 105.0])

  reopened.delete_chart_at(0, 5, 5) catch {
    error => fail("delete chart failed: " + error.to_string())
  }
  let after_delete = reopened.sheet_at(0) catch {
    error => fail("sheet missing after delete: " + error.to_string())
  }
  assert_eq(after_delete.charts.length(), 0)
  let b2 = match after_delete.cell(2, 2) {
    Some(cell) => cell
    None => fail("adjacent cell B2 was removed with chart")
  }
  assert_eq(b2.value, MoValueNumber(120.0))
}

///|
test "M3 chart insertion rejects selections without numeric data" {
  let workbook = m3_test_raw_workbook() catch {
    error => fail("raw fixture failed: " + error.to_string())
  }
  let mo = m3_test_load(workbook) catch {
    error => fail("load failed: " + error.to_string())
  }
  let error = try {
    mo.insert_chart_from_selection(0, MoSheetChartPie, 1, 1, 1, 1, 5, 5)
    ""
  } catch {
    MoXlsxError::EditFailed(text) => text
    other => other.to_string()
  }
  assert_true(error.contains("数值"))
}

///|
test "M3 conditional formats apply, clear, preserve other ranges and reopen" {
  let workbook = m3_test_raw_workbook() catch {
    error => fail("raw fixture failed: " + error.to_string())
  }
  let mo = m3_test_load(workbook) catch {
    error => fail("load failed: " + error.to_string())
  }
  mo.set_conditional_format_range(0, 2, 2, 3, 2, MoApplyDataBar("638EC6")) catch {
    error => fail("data bar failed: " + error.to_string())
  }
  mo.set_conditional_format_range(
    0,
    2,
    3,
    3,
    3,
    MoApplyColorScale("F8696B", "FFEB84", "63BE7B"),
  ) catch {
    error => fail("color scale failed: " + error.to_string())
  }
  mo.set_conditional_format_range(
    0,
    2,
    2,
    3,
    2,
    MoApplyIconSet("3TrafficLights1"),
  ) catch {
    error => fail("icon set failed: " + error.to_string())
  }
  mo.set_conditional_format_range(
    0,
    2,
    2,
    3,
    2,
    MoApplyCellIs(ConditionalGreaterThan, [100.0], "FFC7CE", Some("9C0006")),
  ) catch {
    error => fail("cellIs failed: " + error.to_string())
  }
  let sheet = mo.sheet_at(0) catch {
    error => fail("sheet missing: " + error.to_string())
  }
  assert_eq(sheet.conditional_formats.length(), 4)
  let mut data_bar_count = 0
  let mut color_count = 0
  let mut icon_count = 0
  let mut cell_count = 0
  for rule in sheet.conditional_formats {
    match rule.kind {
      ConditionalDataBar => data_bar_count = data_bar_count + 1
      ConditionalColorScale => color_count = color_count + 1
      ConditionalIconSet => icon_count = icon_count + 1
      ConditionalCellIs => cell_count = cell_count + 1
      ConditionalUnsupported(_) => ()
    }
  }
  assert_eq(data_bar_count, 1)
  assert_eq(color_count, 1)
  assert_eq(icon_count, 1)
  assert_eq(cell_count, 1)
  let bytes = mo.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_sheet = reopened.sheet_at(0) catch {
    error => fail("reopened sheet missing: " + error.to_string())
  }
  assert_eq(reopened_sheet.conditional_formats.length(), 4)
  reopened.clear_conditional_formats_range(0, 2, 2, 3, 2) catch {
    error => fail("clear CF failed: " + error.to_string())
  }
  let cleared = reopened.sheet_at(0) catch {
    error => fail("cleared sheet missing: " + error.to_string())
  }
  assert_eq(cleared.conditional_formats.length(), 1)
  assert_eq(cleared.conditional_formats[0].kind, ConditionalColorScale)
  assert_eq(cleared.conditional_formats[0].range, "C2:C3")
}

///|
test "M3 freeze panes set, round-trip and clear" {
  let workbook = m3_test_raw_workbook() catch {
    error => fail("raw fixture failed: " + error.to_string())
  }
  let mo = m3_test_load(workbook) catch {
    error => fail("load failed: " + error.to_string())
  }
  mo.set_freeze_panes(0, 1, 1, "B2", "bottomRight") catch {
    error => fail("set freeze failed: " + error.to_string())
  }
  let bytes = mo.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let sheet = reopened.sheet_at(0) catch {
    error => fail("sheet missing: " + error.to_string())
  }
  assert_eq(sheet.freeze_panes.frozen_rows, 1)
  assert_eq(sheet.freeze_panes.frozen_cols, 1)
  assert_eq(sheet.freeze_panes.top_left_cell, "B2")
  assert_false(sheet.freeze_panes.split_mode)
  reopened.clear_freeze_panes(0) catch {
    error => fail("clear freeze failed: " + error.to_string())
  }
  let cleared = reopened.sheet_at(0) catch {
    error => fail("cleared sheet missing: " + error.to_string())
  }
  assert_eq(cleared.freeze_panes.frozen_rows, 0)
  assert_eq(cleared.freeze_panes.frozen_cols, 0)
}
