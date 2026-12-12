///|
fn demo_style(
  workbook : @xlsx.Workbook,
  bold~ : Bool = false,
  font_size~ : Double? = None,
  color~ : String? = None,
  fill~ : String? = None,
) -> Int32 {
  let mut style = @xlsx.Style::new()
  let font = match (font_size, color) {
    (Some(size), Some(color)) =>
      @xlsx.Font::with_values(bold~, size~, color~, family="Noto Sans CJK SC")
    (Some(size), None) =>
      @xlsx.Font::with_values(bold~, size~, family="Noto Sans CJK SC")
    (None, Some(color)) =>
      @xlsx.Font::with_values(bold~, color~, family="Noto Sans CJK SC")
    (None, None) => @xlsx.Font::with_values(bold~, family="Noto Sans CJK SC")
  }
  style = @xlsx.Style::with_font(style, font)
  match fill {
    Some(hex) => style = @xlsx.Style::with_fill(style, @xlsx.Fill::solid(hex))
    None => ()
  }
  workbook.add_style(style)
}

///|
pub fn MoWorkbook::demo() -> MoWorkbook raise MoXlsxError {
  let workbook = @mbtexcel.new_workbook()
  let summary = workbook.add_sheet("概览") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let data = workbook.add_sheet("数据") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  let title_style = demo_style(
    workbook,
    bold=true,
    font_size=Some(18.0),
    color=Some("1F4E79"),
  )
  let header_style = demo_style(
    workbook,
    bold=true,
    font_size=Some(12.0),
    color=Some("FFFFFF"),
    fill=Some("1F4E79"),
  )
  let accent_style = demo_style(workbook, bold=true, fill=Some("FFF2CC"))
  summary.set_cell("A1", "MoOffice MoSheet 演示") catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary.set_cell_style("A1", title_style) catch {
    error => raise BuildFailed(xlsx_error(error))
  }
  summary.set_cell("A3", "工作表") catch {
    _ => ()
  }
  summary.set_cell("B3", "说明") catch {
    _ => ()
  }
  summary.set_cell("A4", "数据") catch {
    _ => ()
  }
  summary.set_cell("B4", "CJK、数字、布尔、公式与样式") catch {
    _ => ()
  }
  summary.set_cell("A5", "提示") catch {
    _ => ()
  }
  summary.set_cell(
    "B5", "双击单元格编辑；公式栏可输入 =SUM(B2:C2)",
  ) catch {
    _ => ()
  }
  summary.set_cell_style("A3", accent_style) catch {
    _ => ()
  }
  summary.set_cell_style("A4", accent_style) catch {
    _ => ()
  }
  summary.set_cell_style("A5", accent_style) catch {
    _ => ()
  }

  let headers = ["项目", "一月", "二月", "合计"]
  for index, header in headers {
    let reference = match index {
      0 => "A1"
      1 => "B1"
      2 => "C1"
      _ => "D1"
    }
    data.set_cell(reference, header) catch {
      error => raise BuildFailed(xlsx_error(error))
    }
    data.set_cell_style(reference, header_style) catch {
      _ => ()
    }
  }
  data.set_cell("A2", "华东") catch {
    _ => ()
  }
  data.set_cell_value("B2", @xlsx.Numeric(120.0)) catch {
    _ => ()
  }
  data.set_cell_value("C2", @xlsx.Numeric(80.0)) catch {
    _ => ()
  }
  data.set_cell_formula("D2", "SUM(B2:C2)", value="200") catch {
    _ => ()
  }
  data.set_cell("A3", "华南") catch {
    _ => ()
  }
  data.set_cell_value("B3", @xlsx.Numeric(95.5)) catch {
    _ => ()
  }
  data.set_cell_value("C3", @xlsx.Numeric(104.5)) catch {
    _ => ()
  }
  data.set_cell_formula("D3", "SUM(B3:C3)", value="200") catch {
    _ => ()
  }
  data.set_cell("A4", "CJK 测试") catch {
    _ => ()
  }
  data.set_cell_value("B4", @xlsx.Numeric(42.0)) catch {
    _ => ()
  }
  data.set_cell_value("C4", @xlsx.Numeric(58.0)) catch {
    _ => ()
  }
  data.set_cell_formula("D4", "SUM(B4:C4)", value="100") catch {
    _ => ()
  }
  data.set_cell("A5", "总计") catch {
    _ => ()
  }
  data.set_cell_formula("B5", "SUM(B2:B4)", value="257.5") catch {
    _ => ()
  }
  data.set_cell_formula("C5", "SUM(C2:C4)", value="242.5") catch {
    _ => ()
  }
  data.set_cell_formula("D5", "SUM(D2:D4)", value="500") catch {
    _ => ()
  }
  data.set_cell("A6", "布尔") catch {
    _ => ()
  }
  data.set_cell_value("B6", @xlsx.Bool(true)) catch {
    _ => ()
  }
  data.set_cell("A7", "备注") catch {
    _ => ()
  }
  data.set_cell("B7", "公式 =SUM(B2:B4) 在公式栏中可见") catch {
    _ => ()
  }
  data.set_cell_style("A5", accent_style) catch {
    _ => ()
  }
  data.set_cell_style("B5", accent_style) catch {
    _ => ()
  }
  data.set_cell_style("C5", accent_style) catch {
    _ => ()
  }
  data.set_cell_style("D5", accent_style) catch {
    _ => ()
  }

  workbook.set_active_sheet(0)
  make_workbook(workbook)
}

///|
pub fn demo_bytes() -> FixedArray[Byte] raise MoXlsxError {
  let workbook = MoWorkbook::demo()
  workbook.save()
}
