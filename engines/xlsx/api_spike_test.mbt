///|
test "mbtexcel 0.4.1 chart, conditional-format, and pane APIs are reachable" {
  let workbook = @mbtexcel.new_workbook()
  let sheet = workbook.add_sheet("Sheet1") catch {
    error => fail("add_sheet failed: " + @debug.to_string(error))
  }
  sheet.set_cell("A1", "一月") catch {
    _ => ()
  }
  sheet.set_cell("A2", "二月") catch {
    _ => ()
  }
  sheet.set_cell_value("B1", @xlsx.Numeric(10.0)) catch {
    _ => ()
  }
  sheet.set_cell_value("B2", @xlsx.Numeric(20.0)) catch {
    _ => ()
  }
  let series = @xlsx.ChartSeries::new(
    "Sheet1!$A$1:$A$2",
    "Sheet1!$B$1:$B$2",
    name="销量",
  ) catch {
    error => fail("ChartSeries::new failed: " + @debug.to_string(error))
  }
  let options = @xlsx.ChartOptions::new(@xlsx.Col)
  options.series.push(series)
  options.title = "真实图表"
  options.dimension = @xlsx.ChartDimension::with_values(480, 260) catch {
    error =>
      fail("ChartDimension::with_values failed: " + @debug.to_string(error))
  }
  options.format = @xlsx.GraphicOptions::with_values(offset_x=12, offset_y=8)
  sheet.add_chart_with_options("D2", options) catch {
    error => fail("add_chart_with_options failed: " + @debug.to_string(error))
  }
  let charts = sheet.charts()
  assert_eq(charts.length(), 1)
  let chart = charts[0]
  assert_eq(chart.reference, "D2")
  assert_eq(chart.offset_x, 12)
  assert_eq(chart.offset_y, 8)
  assert_true(chart.width_emu > 0)
  assert_true(chart.height_emu > 0)
  let kinds = @inspect.chart_kinds(chart.xml)
  assert_eq(kinds, ["barChart"])
  let metas = @inspect.chart_series(chart.xml)
  assert_eq(metas.length(), 1)
  assert_eq(metas[0].categories, Some("Sheet1!$A$1:$A$2"))
  assert_eq(metas[0].values, Some("Sheet1!$B$1:$B$2"))
  assert_eq(@inspect.chart_title(chart.xml), Some("真实图表"))
  let data_bar = @xlsx.ConditionalFormatOptions::new("data_bar")
  data_bar.set_bar_color("638EC6")
  data_bar.set_min_type("min")
  data_bar.set_max_type("max")
  sheet.set_conditional_format("B1:B2", [data_bar]) catch {
    error => fail("set_conditional_format failed: " + @debug.to_string(error))
  }
  let formats = sheet.get_conditional_formats() catch {
    error => fail("get_conditional_formats failed: " + @debug.to_string(error))
  }
  assert_true(formats.get("B1:B2") is Some(_))
  let dxf = workbook.new_conditional_style(
    @xlsx.Style::with_fill(@xlsx.Style::new(), @xlsx.Fill::solid("FFC7CE")),
  )
  let style = workbook.get_conditional_style(dxf) catch {
    error => fail("get_conditional_style failed: " + @debug.to_string(error))
  }
  assert_true(style.fill is Some(_))
  let panes = @xlsx.Panes::with_values(
    freeze=true,
    x_split=1,
    y_split=1,
    top_left_cell="B2",
    active_pane="bottomRight",
  )
  sheet.set_panes(panes) catch {
    error => fail("set_panes failed: " + @debug.to_string(error))
  }
  let read = sheet.get_panes()
  assert_true(read.freeze)
  assert_eq(read.x_split, 1)
  assert_eq(read.y_split, 1)
  assert_eq(read.top_left_cell, "B2")
  sheet.delete_chart("D2") catch {
    error => fail("delete_chart failed: " + @debug.to_string(error))
  }
  assert_eq(sheet.charts().length(), 0)
}
