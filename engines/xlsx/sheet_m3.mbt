///|
/// MoSheet M3 engine boundary: charts, conditional formats and freeze panes.
/// Upstream `Chart`, `ConditionalFormatOptions`, `Panes` and chart XML are
/// consumed only here; every value returned to app/editor is a MoOffice DTO.

///|
let m3_emu_per_pixel : Double = 9525.0

///|
let m3_max_chart_series : Int32 = 32

///|
let m3_max_chart_points : Int32 = 256

///|
fn m3_char_at(text : String, index : Int32) -> Char {
  text[index].to_int().unsafe_to_char()
}

///|
fn m3_char_is_tag_delim(ch : Char) -> Bool {
  ch == '>' || ch == '/' || ch == ' ' || ch == '\t' || ch == '\n' || ch == '\r'
}

///|
fn m3_find_sub(text : String, needle : String, from : Int32) -> Int32? {
  if from < 0 || from >= text.length() {
    return None
  }
  match text[from:].find(needle) {
    Some(offset) => Some(from + offset)
    None => None
  }
}

///|
fn m3_find_tag_open(text : String, tag : String, from : Int32) -> Int32? {
  let open = "<" + tag
  let mut pos = from
  while pos < text.length() {
    let found = match m3_find_sub(text, open, pos) {
      Some(value) => value
      None => return None
    }
    let after = found + open.length()
    if after >= text.length() || m3_char_is_tag_delim(m3_char_at(text, after)) {
      return Some(found)
    }
    pos = found + 1
  }
  None
}

///|
/// Returns the index just past `>` plus whether the tag is self-closing.
fn m3_tag_end(text : String, from : Int32) -> (Int32, Bool)? {
  let mut quote = '\u{0}'
  let mut previous = '\u{0}'
  let mut index = from
  while index < text.length() {
    let ch = m3_char_at(text, index)
    if quote != '\u{0}' {
      if ch == quote {
        quote = '\u{0}'
      }
    } else if ch == '"' || ch == '\'' {
      quote = ch
      previous = ch
    } else if ch == '>' {
      return Some((index + 1, previous == '/'))
    } else if ch != ' ' && ch != '\t' && ch != '\n' && ch != '\r' {
      previous = ch
    }
    index = index + 1
  }
  None
}

///|
priv struct M3XmlElement {
  attrs : String
  body : String
}

///|
fn m3_xml_elements(xml : String, tag : String) -> Array[M3XmlElement] {
  let result : Array[M3XmlElement] = []
  let close = "</" + tag + ">"
  let mut from = 0
  while result.length() < 4096 {
    let open = match m3_find_tag_open(xml, tag, from) {
      Some(value) => value
      None => break
    }
    let after_name = open + tag.length() + 1
    let (end, self_closing) = match m3_tag_end(xml, after_name) {
      Some(value) => value
      None => break
    }
    let attrs = xml[after_name:end - 1].to_owned()
    if self_closing {
      result.push({ attrs, body: "", })
      from = end
      continue
    }
    let body_start = end
    let close_pos = match m3_find_sub(xml, close, body_start) {
      Some(value) => value
      None => {
        result.push({ attrs, body: xml[body_start:].to_owned(), })
        break
      }
    }
    result.push({ attrs, body: xml[body_start:close_pos].to_owned(), })
    from = close_pos + close.length()
  }
  result
}

///|
fn m3_attr(attrs : String, name : String) -> String? {
  let mut cursor = 0
  while cursor < attrs.length() {
    while cursor < attrs.length() &&
          (
            m3_char_at(attrs, cursor) == ' ' ||
            m3_char_at(attrs, cursor) == '\t' ||
            m3_char_at(attrs, cursor) == '\n' ||
            m3_char_at(attrs, cursor) == '\r' ||
            m3_char_at(attrs, cursor) == '/'
          ) {
      cursor = cursor + 1
    }
    if cursor >= attrs.length() {
      break
    }
    let name_start = cursor
    while cursor < attrs.length() &&
          m3_char_at(attrs, cursor) != '=' &&
          m3_char_at(attrs, cursor) != ' ' &&
          m3_char_at(attrs, cursor) != '\t' &&
          m3_char_at(attrs, cursor) != '\n' &&
          m3_char_at(attrs, cursor) != '\r' &&
          m3_char_at(attrs, cursor) != '/' {
      cursor = cursor + 1
    }
    let attr_name = attrs[name_start:cursor].to_owned()
    while cursor < attrs.length() &&
          (
            m3_char_at(attrs, cursor) == ' ' ||
            m3_char_at(attrs, cursor) == '\t' ||
            m3_char_at(attrs, cursor) == '\n' ||
            m3_char_at(attrs, cursor) == '\r'
          ) {
      cursor = cursor + 1
    }
    if cursor >= attrs.length() || m3_char_at(attrs, cursor) != '=' {
      continue
    }
    cursor = cursor + 1
    while cursor < attrs.length() &&
          (
            m3_char_at(attrs, cursor) == ' ' ||
            m3_char_at(attrs, cursor) == '\t' ||
            m3_char_at(attrs, cursor) == '\n' ||
            m3_char_at(attrs, cursor) == '\r'
          ) {
      cursor = cursor + 1
    }
    if cursor >= attrs.length() ||
      (m3_char_at(attrs, cursor) != '"' && m3_char_at(attrs, cursor) != '\'') {
      break
    }
    let quote = m3_char_at(attrs, cursor)
    cursor = cursor + 1
    let value_start = cursor
    while cursor < attrs.length() && m3_char_at(attrs, cursor) != quote {
      cursor = cursor + 1
    }
    if cursor >= attrs.length() {
      break
    }
    let value = attrs[value_start:cursor].to_owned()
    cursor = cursor + 1
    if attr_name == name {
      return Some(m3_unescape_xml(value))
    }
  }
  None
}

///|
fn m3_unescape_xml(text : String) -> String {
  let mut result = text
  result = result.replace_all(old="&quot;", new="\"")
  result = result.replace_all(old="&apos;", new="'")
  result = result.replace_all(old="&lt;", new="<")
  result = result.replace_all(old="&gt;", new=">")
  result = result.replace_all(old="&amp;", new="&")
  result
}

///|
fn m3_xml_attr_in(xml : String, tag : String, name : String) -> String? {
  let elements = m3_xml_elements(xml, tag)
  if elements.length() == 0 {
    return None
  }
  m3_attr(elements[0].attrs, name)
}

///|
fn m3_merge_diagnostic(current : String?, text : String) -> String? {
  match current {
    Some(existing) => Some(existing + "；" + text)
    None => Some(text)
  }
}

///|
fn m3_normalize_color(text : String) -> String? {
  let raw = text.replace_all(old="#", new="")
  if raw.length() == 8 {
    Some(raw[2:].to_owned().to_upper())
  } else if raw.length() == 6 {
    Some(raw.to_upper())
  } else {
    None
  }
}

///|
fn m3_chart_ref_parts(reference : String) -> (String, String)? {
  let mut separator : Int32 = -1
  let mut index = 0
  while index < reference.length() {
    if m3_char_at(reference, index) == '\'' {
      // Skip a quoted sheet name, honoring doubled apostrophes.
      index = index + 1
      while index < reference.length() {
        if m3_char_at(reference, index) == '\'' {
          if index + 1 < reference.length() &&
            m3_char_at(reference, index + 1) == '\'' {
            index = index + 2
            continue
          }
          break
        }
        index = index + 1
      }
    }
    if index < reference.length() && m3_char_at(reference, index) == '!' {
      if separator >= 0 || index == 0 {
        return None
      }
      separator = index
      break
    }
    index = index + 1
  }
  if separator >= 0 {
    let sheet_raw = reference[0:separator].to_owned()
    let sheet = if sheet_raw.length() >= 2 &&
      sheet_raw.has_prefix("'") &&
      sheet_raw.has_suffix("'") {
      sheet_raw[1:sheet_raw.length() - 1]
      .to_owned()
      .replace_all(old="''", new="'")
    } else {
      sheet_raw
    }
    let range = reference[separator + 1:]
      .to_owned()
      .replace_all(old="$", new="")
    if sheet == "" || range == "" {
      None
    } else {
      Some((sheet, range))
    }
  } else {
    let range = reference.replace_all(old="$", new="")
    if range == "" {
      None
    } else {
      Some(("", range))
    }
  }
}

///|
fn m3_chart_range_parts(
  default_sheet : String,
  reference : String,
) -> (String, String)? {
  match m3_chart_ref_parts(reference) {
    Some((sheet, range)) =>
      if sheet == "" {
        Some((default_sheet, range))
      } else {
        Some((sheet, range))
      }
    None =>
      // A bare literal such as a series display name is not a cell range.
      None
  }
}

///|
fn m3_sheet_exists(workbook : @xlsx.Workbook, name : String) -> Bool {
  match workbook.sheet(name) {
    Some(_) => true
    None => false
  }
}

///|
fn m3_cell_value_raw(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  reference : String,
) -> @xlsx.CellValue? {
  workbook.get_cell_value_raw(sheet_name, reference) catch {
    _ => None
  }
}

///|
fn m3_chart_numeric_range(
  workbook : @xlsx.Workbook,
  default_sheet : String,
  reference : String,
) -> (Array[Double], Array[Bool], Int32, Bool)? {
  let (sheet_name, range_text) = match
    m3_chart_range_parts(default_sheet, reference) {
    Some(value) => value
    None => return None
  }
  if !m3_sheet_exists(workbook, sheet_name) {
    return None
  }
  let parsed = Some(@inspect.parse_range(range_text)) catch { _ => None }
  let range = match parsed {
    Some(value) => value
    None => return None
  }
  let cells = range.cells() catch { _ => return None }
  let values : Array[Double] = []
  let present : Array[Bool] = []
  let mut skipped = 0
  let mut truncated = false
  for cell in cells {
    if values.length() >= m3_max_chart_points {
      truncated = true
      break
    }
    match m3_cell_value_raw(workbook, sheet_name, cell) {
      Some(@xlsx.Numeric(value)) =>
        if value.is_nan() || value.is_inf() {
          values.push(0.0)
          present.push(false)
          skipped = skipped + 1
        } else {
          values.push(value)
          present.push(true)
        }
      _ => {
        values.push(0.0)
        present.push(false)
        skipped = skipped + 1
      }
    }
  }
  Some((values, present, skipped, truncated))
}

///|
fn m3_chart_label_range(
  workbook : @xlsx.Workbook,
  default_sheet : String,
  reference : String,
) -> Array[String]? {
  let (sheet_name, range_text) = match
    m3_chart_range_parts(default_sheet, reference) {
    Some(value) => value
    None => return None
  }
  if !m3_sheet_exists(workbook, sheet_name) {
    return None
  }
  let parsed = Some(@inspect.parse_range(range_text)) catch { _ => None }
  let range = match parsed {
    Some(value) => value
    None => return None
  }
  let cells = range.cells() catch { _ => return None }
  let labels : Array[String] = []
  for cell in cells {
    if labels.length() >= m3_max_chart_points {
      break
    }
    let label = match m3_cell_value_raw(workbook, sheet_name, cell) {
      Some(@xlsx.String(text)) => text
      Some(@xlsx.Numeric(value)) =>
        if value == value.round() && value >= -1.0e15 && value <= 1.0e15 {
          value.round().to_int64().to_string()
        } else {
          value.to_string()
        }
      Some(@xlsx.Bool(flag)) => if flag { "TRUE" } else { "FALSE" }
      Some(@xlsx.Error(code)) => code
      None => ""
    }
    labels.push(label)
  }
  Some(labels)
}

///|
fn m3_chart_first_cell_text(
  workbook : @xlsx.Workbook,
  default_sheet : String,
  reference : String,
) -> String? {
  let labels = match m3_chart_label_range(workbook, default_sheet, reference) {
    Some(values) => values
    None => return None
  }
  if labels.length() == 0 {
    return None
  }
  Some(labels[0])
}

///|
fn m3_chart_groupings(xml : String) -> Array[String] {
  let result : Array[String] = []
  for element in m3_xml_elements(xml, "c:grouping") {
    match m3_attr(element.attrs, "val") {
      Some(value) => result.push(value)
      None => ()
    }
  }
  result
}

///|
fn m3_chart_bar_directions(xml : String) -> Array[String] {
  let result : Array[String] = []
  for element in m3_xml_elements(xml, "c:barDir") {
    match m3_attr(element.attrs, "val") {
      Some(value) => result.push(value)
      None => ()
    }
  }
  result
}

///|
fn m3_chart_kind(
  xml : String,
  kinds : Array[String],
) -> (MoSheetChartKind, String?) {
  if kinds.length() == 0 {
    return (
      MoSheetChartUnsupported("未知"),
      Some(
        "图表 XML 未包含可识别的 c:plotArea 类型，可能已损坏",
      ),
    )
  }
  if kinds.length() > 1 {
    return (
      MoSheetChartUnsupported("组合图"),
      Some("暂不支持组合图：" + kinds.join(",")),
    )
  }
  let kind = kinds[0]
  let stacked = {
    let mut found = false
    for grouping in m3_chart_groupings(xml) {
      if grouping == "stacked" || grouping == "percentStacked" {
        found = true
      }
    }
    found
  }
  match kind {
    "barChart" => {
      if stacked {
        return (
          MoSheetChartUnsupported("堆叠条形图"),
          Some("暂不支持堆叠/百分比条形图，保留图表锚点"),
        )
      }
      let mut horizontal = false
      for direction in m3_chart_bar_directions(xml) {
        if direction == "bar" {
          horizontal = true
        } else if direction != "col" {
          return (
            MoSheetChartUnsupported(kind),
            Some("未知的 c:barDir=" + direction),
          )
        }
      }
      if horizontal {
        (MoSheetChartBar, None)
      } else {
        (MoSheetChartCol, None)
      }
    }
    "lineChart" =>
      if stacked {
        (
          MoSheetChartUnsupported("堆叠折线图"),
          Some("暂不支持堆叠/百分比折线图，保留图表锚点"),
        )
      } else {
        (MoSheetChartLine, None)
      }
    "pieChart" => (MoSheetChartPie, None)
    _ =>
      (
        MoSheetChartUnsupported(kind),
        Some("暂不支持此图表类型：" + kind),
      )
  }
}

///|
fn m3_row_px(height_pt : Double) -> Double {
  (height_pt * 4.0 / 3.0).clamp(min=16.0, max=500.0)
}

///|
fn m3_col_px(width_chars : Double) -> Double {
  (width_chars * 8.0).clamp(min=20.0, max=500.0)
}

///|
fn m3_grid_row_offset(sheet : MoSheet, row : Int32) -> Double {
  let default_px = m3_row_px(sheet.default_row_height_pt)
  let mut offset = (row - 1).to_double() * default_px
  for entry_row, height in sheet.row_heights {
    if entry_row < row {
      offset = offset + m3_row_px(height) - default_px
    }
  }
  offset
}

///|
fn m3_grid_col_offset(sheet : MoSheet, col : Int32) -> Double {
  let default_px = m3_col_px(sheet.default_col_width_chars)
  let mut offset = (col - 1).to_double() * default_px
  for entry_col, width in sheet.col_widths {
    if entry_col < col {
      offset = offset + m3_col_px(width) - default_px
    }
  }
  offset
}

///|
fn m3_chart_frame(sheet : MoSheet, chart : @xlsx.Chart) -> MoSheetChartFrame {
  let parsed = Some(@inspect.parse_range(chart.reference)) catch { _ => None }
  let anchor = match parsed {
    Some(range) => { row: range.row_lo, col: range.col_lo, }
    None => { row: 1, col: 1, }
  }
  let width_px = if chart.width_emu > 0 {
    chart.width_emu.to_double() / m3_emu_per_pixel
  } else {
    480.0
  }
  let height_px = if chart.height_emu > 0 {
    chart.height_emu.to_double() / m3_emu_per_pixel
  } else {
    260.0
  }
  {
    anchor,
    offset_x: chart.offset_x.to_double(),
    offset_y: chart.offset_y.to_double(),
    width_px,
    height_px,
    grid_left_px: m3_grid_col_offset(sheet, anchor.col) +
    chart.offset_x.to_double(),
    grid_top_px: m3_grid_row_offset(sheet, anchor.row) +
    chart.offset_y.to_double(),
  }
}

///|
fn m3_chart_series_label(
  workbook : @xlsx.Workbook,
  default_sheet : String,
  name : String?,
  index : Int32,
) -> String {
  match name {
    Some(value) if value != "" =>
      if value.contains("!") {
        match m3_chart_first_cell_text(workbook, default_sheet, value) {
          Some(text) if text != "" => text
          _ => "系列 " + (index + 1).to_string()
        }
      } else {
        value
      }
    _ => "系列 " + (index + 1).to_string()
  }
}

///|
fn m3_parse_chart(
  workbook : @xlsx.Workbook,
  sheet : MoSheet,
  chart : @xlsx.Chart,
) -> MoSheetChart {
  let kinds = @inspect.chart_kinds(chart.xml)
  let (kind, initial_diagnostic) = m3_chart_kind(chart.xml, kinds)
  let mut diagnostic = initial_diagnostic
  let title = @inspect.chart_title(chart.xml)
  let metas = @inspect.chart_series(chart.xml)
  let categories : Array[String] = []
  let series : Array[MoSheetChartSeries] = []
  let source_ranges : Array[String] = []
  if metas.length() == 0 {
    diagnostic = m3_merge_diagnostic(
      diagnostic, "图表 XML 中没有可读取的系列",
    )
  }
  let mut category_ready = false
  for index, meta in metas {
    if series.length() >= m3_max_chart_series {
      diagnostic = m3_merge_diagnostic(
        diagnostic,
        "系列过多，只保留前 \{m3_max_chart_series} 个",
      )
      break
    }
    match meta.categories {
      Some(reference) =>
        if !category_ready {
          source_ranges.push(reference)
          match m3_chart_label_range(workbook, sheet.name, reference) {
            Some(labels) => {
              category_ready = true
              for label in labels {
                categories.push(label)
              }
            }
            None =>
              diagnostic = m3_merge_diagnostic(
                diagnostic,
                "类别范围无法解析：" + reference,
              )
          }
        }
      None => ()
    }
    let label = m3_chart_series_label(workbook, sheet.name, meta.name, index)
    let values : Array[Double] = []
    let present : Array[Bool] = []
    match meta.values {
      Some(reference) => {
        source_ranges.push(reference)
        match m3_chart_numeric_range(workbook, sheet.name, reference) {
          Some((numbers, flags, skipped, truncated)) => {
            for number in numbers {
              values.push(number)
            }
            for flag in flags {
              present.push(flag)
            }
            if skipped > 0 {
              diagnostic = m3_merge_diagnostic(
                diagnostic,
                "系列 " +
                (index + 1).to_string() +
                " 跳过 " +
                skipped.to_string() +
                " 个非数值/空值",
              )
            }
            if truncated {
              diagnostic = m3_merge_diagnostic(
                diagnostic,
                "系列 " +
                (index + 1).to_string() +
                " 超过 " +
                m3_max_chart_points.to_string() +
                " 点，已截断",
              )
            }
          }
          None =>
            diagnostic = m3_merge_diagnostic(
              diagnostic,
              "值范围无法解析：" + reference,
            )
        }
      }
      None =>
        diagnostic = m3_merge_diagnostic(
          diagnostic,
          "系列 " + (index + 1).to_string() + " 缺少 c:val 范围",
        )
    }
    series.push({ label, values, present, })
  }
  {
    kind,
    title,
    categories,
    series,
    frame: m3_chart_frame(sheet, chart),
    source_ranges,
    diagnostic,
  }
}

///|
fn m3_build_charts(
  workbook : @xlsx.Workbook,
  worksheet : @xlsx.Worksheet,
  sheet : MoSheet,
) -> Array[MoSheetChart] {
  let result : Array[MoSheetChart] = []
  for chart in worksheet.charts() {
    result.push(m3_parse_chart(workbook, sheet, chart))
  }
  result
}

///|
fn m3_threshold_kind(text : String) -> MoConditionalThresholdKind {
  match text {
    "num" => ConditionalThresholdNumber
    "percent" => ConditionalThresholdPercent
    "percentile" => ConditionalThresholdPercentile
    "min" => ConditionalThresholdMin
    "max" => ConditionalThresholdMax
    "autoMin" => ConditionalThresholdAutoMin
    "autoMax" => ConditionalThresholdAutoMax
    "" => ConditionalThresholdUnsupported("")
    _ => ConditionalThresholdUnsupported(text)
  }
}

///|
fn m3_parse_thresholds(body : String) -> Array[MoConditionalThreshold] {
  let result : Array[MoConditionalThreshold] = []
  for element in m3_xml_elements(body, "cfvo") {
    let kind_text = match m3_attr(element.attrs, "type") {
      Some(value) => value
      None => ""
    }
    let value_text = m3_attr(element.attrs, "val")
    let numeric = match value_text {
      Some(text) if text != "" =>
        Some(@string.parse_double(text)) catch {
          _ => None
        }
      _ => None
    }
    result.push({
      kind: m3_threshold_kind(kind_text),
      value: numeric,
      text: value_text,
    })
  }
  result
}

///|
fn m3_parse_rule_colors(body : String) -> Array[String] {
  let result : Array[String] = []
  for element in m3_xml_elements(body, "color") {
    let raw = match m3_attr(element.attrs, "rgb") {
      Some(value) => value
      None => ""
    }
    match m3_normalize_color(raw) {
      Some(value) => result.push(value)
      None => ()
    }
  }
  result
}

///|
fn m3_parse_formulas(body : String) -> Array[String] {
  let result : Array[String] = []
  for element in m3_xml_elements(body, "formula") {
    result.push(m3_unescape_xml(element.body))
  }
  result
}

///|
fn m3_conditional_style_summary(
  workbook : @xlsx.Workbook,
  dxf_id : Int32?,
) -> MoCellStyle {
  let id = match dxf_id {
    Some(value) => value
    None => return MoCellStyle::plain()
  }
  let style = workbook.get_conditional_style(id) catch {
    _ => return { ..MoCellStyle::plain(), style_id: Some(id), }
  }
  let mut result : MoCellStyle = { ..MoCellStyle::plain(), style_id: Some(id), }
  match style.font {
    Some(font) =>
      result = {
        ..result,
        bold: font.bold.unwrap_or(false),
        italic: font.italic.unwrap_or(false),
        font_size_pt: font.size,
        font_family: font.family,
        font_color_hex: font.color,
      }
    None => ()
  }
  match style.fill {
    Some(fill) =>
      match fill.colors {
        Some(colors) =>
          if colors.length() > 0 {
            result = { ..result, fill_hex: Some(colors[0]), }
          }
        None => ()
      }
    None => ()
  }
  result
}

///|
fn m3_cf_operator(text : String) -> MoConditionalOperator {
  match text {
    "greaterThan" => ConditionalGreaterThan
    "lessThan" => ConditionalLessThan
    "equal" => ConditionalEqual
    "greaterThanOrEqual" => ConditionalGreaterOrEqual
    "lessThanOrEqual" => ConditionalLessOrEqual
    "notEqual" => ConditionalNotEqual
    "between" => ConditionalBetween
    "notBetween" => ConditionalNotBetween
    _ => ConditionalNoOperator
  }
}

///|
fn m3_parse_sqref_ranges(sqref : String) -> (Array[MoCellRange], String?) {
  let result : Array[MoCellRange] = []
  let mut diagnostic : String? = None
  let cleaned = sqref
    .replace_all(old="\t", new=" ")
    .replace_all(old="\n", new=" ")
    .replace_all(old="\r", new=" ")
    .replace_all(old=",", new=" ")
  for part in cleaned.split(" ") {
    let token = part.to_owned().trim().to_owned()
    if token == "" {
      continue
    }
    let text = token.replace_all(old="$", new="")
    let parsed = Some(@inspect.parse_range(text)) catch { _ => None }
    match parsed {
      Some(range) =>
        result.push(
          MoCellRange::new(
            range.row_lo,
            range.col_lo,
            range.row_hi,
            range.col_hi,
          ),
        )
      None =>
        diagnostic = m3_merge_diagnostic(
          diagnostic,
          "无法解析条件格式范围：" + token,
        )
    }
  }
  if result.length() == 0 && diagnostic is None {
    diagnostic = Some("条件格式范围为空")
  }
  (result, diagnostic)
}

///|
fn m3_parse_cf_rule(
  workbook : @xlsx.Workbook,
  range_text : String,
  ranges : Array[MoCellRange],
  range_diagnostic : String?,
  rule : M3XmlElement,
) -> MoConditionalFormat {
  let rule_type = match m3_attr(rule.attrs, "type") {
    Some(value) => value
    None => ""
  }
  let operator = m3_cf_operator(
    match m3_attr(rule.attrs, "operator") {
      Some(value) => value
      None => ""
    },
  )
  let dxf_id = match m3_attr(rule.attrs, "dxfId") {
    Some(value) => Some(@string.parse_int(value)) catch { _ => None }
    None => None
  }
  let style = m3_conditional_style_summary(workbook, dxf_id)
  let thresholds = m3_parse_thresholds(rule.body)
  let colors = m3_parse_rule_colors(rule.body)
  let formulas = m3_parse_formulas(rule.body)
  let icon_style = m3_xml_attr_in(rule.body, "iconSet", "iconSet")
  let mut diagnostic = range_diagnostic
  let kind = match rule_type {
    "dataBar" => ConditionalDataBar
    "colorScale" => ConditionalColorScale
    "iconSet" => ConditionalIconSet
    "cellIs" => ConditionalCellIs
    "" => ConditionalUnsupported("未知")
    other => ConditionalUnsupported(other)
  }
  match kind {
    ConditionalUnsupported(name) =>
      diagnostic = m3_merge_diagnostic(
        diagnostic,
        "不支持的条件格式类型 " + name + "，规则已保留",
      )
    ConditionalDataBar =>
      if thresholds.length() < 2 {
        diagnostic = m3_merge_diagnostic(diagnostic, "数据条阈值不完整")
      }
    ConditionalColorScale =>
      if thresholds.length() < 2 {
        diagnostic = m3_merge_diagnostic(diagnostic, "色阶阈值不完整")
      }
    ConditionalIconSet =>
      match icon_style {
        Some(value) if value != "" => ()
        _ =>
          diagnostic = m3_merge_diagnostic(diagnostic, "图标集样式缺失")
      }
    ConditionalCellIs =>
      if formulas.length() == 0 {
        diagnostic = m3_merge_diagnostic(diagnostic, "cellIs 缺少比较值")
      }
  }
  let fill_hex = match style.fill_hex {
    Some(value) => m3_normalize_color(value)
    None => None
  }
  let font_color_hex = match style.font_color_hex {
    Some(value) => m3_normalize_color(value)
    None => None
  }
  {
    range: range_text,
    ranges,
    kind,
    thresholds,
    colors,
    icon_style,
    operator,
    values: formulas,
    fill_hex,
    font_color_hex,
    font_bold: style.bold,
    font_italic: style.italic,
    font_size_pt: style.font_size_pt,
    diagnostic,
  }
}

///|
fn m3_parse_cf_fragment(
  workbook : @xlsx.Workbook,
  fragment : String,
) -> Array[MoConditionalFormat] {
  let result : Array[MoConditionalFormat] = []
  let wrappers = m3_xml_elements(fragment, "conditionalFormatting")
  if wrappers.length() == 0 {
    return [
      {
        range: "",
        ranges: [],
        kind: ConditionalUnsupported("未知"),
        thresholds: [],
        colors: [],
        icon_style: None,
        operator: ConditionalNoOperator,
        values: [],
        fill_hex: None,
        font_color_hex: None,
        font_bold: false,
        font_italic: false,
        font_size_pt: None,
        diagnostic: Some("条件格式 XML 缺少 conditionalFormatting 节点"),
      },
    ]
  }
  for wrapper in wrappers {
    let range_text = match m3_attr(wrapper.attrs, "sqref") {
      Some(value) => value
      None => ""
    }
    let (ranges, range_diagnostic) = m3_parse_sqref_ranges(range_text)
    let rules = m3_xml_elements(wrapper.body, "cfRule")
    if rules.length() == 0 {
      result.push({
        range: range_text,
        ranges,
        kind: ConditionalUnsupported("空规则"),
        thresholds: [],
        colors: [],
        icon_style: None,
        operator: ConditionalNoOperator,
        values: [],
        fill_hex: None,
        font_color_hex: None,
        font_bold: false,
        font_italic: false,
        font_size_pt: None,
        diagnostic: m3_merge_diagnostic(
          range_diagnostic, "条件格式片段没有 cfRule",
        ),
      })
      continue
    }
    for rule in rules {
      result.push(
        m3_parse_cf_rule(workbook, range_text, ranges, range_diagnostic, rule),
      )
    }
  }
  result
}

///|
fn m3_build_conditional_formats(
  workbook : @xlsx.Workbook,
  worksheet : @xlsx.Worksheet,
) -> Array[MoConditionalFormat] {
  let result : Array[MoConditionalFormat] = []
  for fragment in worksheet.conditional_formats() {
    for item in m3_parse_cf_fragment(workbook, fragment) {
      result.push(item)
    }
  }
  result
}

///|
fn m3_build_freeze_panes(worksheet : @xlsx.Worksheet) -> MoFreezePanes {
  let panes = worksheet.get_panes()
  let selection : Array[MoPaneSelection] = []
  for item in panes.selection {
    selection.push({
      sqref: item.sqref,
      active_cell: item.active_cell,
      pane: item.pane,
    })
  }
  let split_mode = !panes.freeze && (panes.x_split != 0 || panes.y_split != 0)
  let diagnostic = if split_mode {
    Some(
      "仅支持冻结窗格；检测到 split panes（x/y split 已保留为 0 行/列）",
    )
  } else if panes.x_split < 0 || panes.y_split < 0 {
    Some("panes 的冻结行列数为负，已按 0 处理")
  } else {
    None
  }
  {
    frozen_rows: if panes.freeze {
      panes.y_split.max(0)
    } else {
      0
    },
    frozen_cols: if panes.freeze {
      panes.x_split.max(0)
    } else {
      0
    },
    top_left_cell: panes.top_left_cell,
    active_pane: panes.active_pane,
    selection,
    split_mode,
    diagnostic,
  }
}

///|
fn MoWorkbook::m3_refresh_sheet(self : MoWorkbook, sheet_index : Int32) -> Unit {
  if sheet_index < 0 || sheet_index >= self.sheets_data.length() {
    return ()
  }
  let previous = self.sheets_data[sheet_index]
  match self.workbook.sheet(previous.name) {
    Some(worksheet) =>
      self.sheets_data[sheet_index] = build_sheet(
        self.workbook,
        worksheet,
        previous.name,
        sheet_index,
        Some(previous),
      )
    None => ()
  }
}

///|
fn MoWorkbook::m3_worksheet(
  self : MoWorkbook,
  sheet_index : Int32,
) -> (@xlsx.Worksheet, MoSheet) raise MoXlsxError {
  if sheet_index < 0 || sheet_index >= self.sheets_data.length() {
    raise EditFailed("sheet index \{sheet_index} is out of range")
  }
  let sheet = self.sheets_data[sheet_index]
  let worksheet = match self.workbook.sheet(sheet.name) {
    Some(value) => value
    None => raise EditFailed("worksheet \{sheet.name} is no longer available")
  }
  (worksheet, sheet)
}

///|
fn m3_sheet_quoted(name : String) -> String {
  "'" + name.replace_all(old="'", new="''") + "'"
}

///|
fn m3_mo_range_ref(
  sheet_name : String,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> String {
  let prefix = m3_sheet_quoted(sheet_name) + "!"
  let first = MoCellAddress::new(first_row, first_col)
  let last = MoCellAddress::new(last_row, last_col)
  if first_row == last_row && first_col == last_col {
    let text = first.ref_name()
    let col_text = text.replace_all(old=first.row.to_string(), new="")
    "\{prefix}$\{col_text}$\{first_row}"
  } else {
    let first_text = first.ref_name()
    let last_text = last.ref_name()
    let first_col_text = first_text.replace_all(
      old=first_row.to_string(),
      new="",
    )
    let last_col_text = last_text.replace_all(old=last_row.to_string(), new="")
    "\{prefix}$\{first_col_text}$\{first_row}:$\{last_col_text}$\{last_row}"
  }
}

///|
fn m3_workbook_cell_text(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  row : Int32,
  col : Int32,
) -> String {
  let reference = MoCellAddress::new(row, col).ref_name()
  match m3_cell_value_raw(workbook, sheet_name, reference) {
    Some(@xlsx.String(text)) => text
    Some(@xlsx.Bool(flag)) => if flag { "TRUE" } else { "FALSE" }
    Some(@xlsx.Error(code)) => code
    _ => ""
  }
}

///|
fn m3_workbook_cell_numeric(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  row : Int32,
  col : Int32,
) -> Double? {
  let reference = MoCellAddress::new(row, col).ref_name()
  match m3_cell_value_raw(workbook, sheet_name, reference) {
    Some(@xlsx.Numeric(value)) =>
      if value.is_nan() || value.is_inf() {
        None
      } else {
        Some(value)
      }
    _ => None
  }
}

///|
fn m3_chart_type_of(kind : MoSheetChartKind) -> @xlsx.ChartType? {
  match kind {
    MoSheetChartCol => Some(@xlsx.Col)
    MoSheetChartBar => Some(@xlsx.Bar)
    MoSheetChartLine => Some(@xlsx.Line)
    MoSheetChartPie => Some(@xlsx.Pie)
    MoSheetChartUnsupported(_) => None
  }
}

///|
/// Inserts a real chart from the selected cell range. Text first row supplies
/// series labels, a text first column supplies categories, and numeric columns
/// become series. The engine validates the data shape and writes real chart
/// parts through `Worksheet::add_chart_with_options`.
pub fn MoWorkbook::insert_chart_from_selection(
  self : MoWorkbook,
  sheet_index : Int32,
  kind : MoSheetChartKind,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
  anchor_row : Int32,
  anchor_col : Int32,
) -> Unit raise MoXlsxError {
  let chart_type = match m3_chart_type_of(kind) {
    Some(value) => value
    None =>
      raise EditFailed("暂不支持插入此图表类型：" + kind.label())
  }
  let (worksheet, sheet) = self.m3_worksheet(sheet_index)
  if first_row > last_row || first_col > last_col {
    raise EditFailed("选区为空，无法插入图表")
  }
  if anchor_row < 1 || anchor_col < 1 {
    raise EditFailed("图表锚点必须位于工作表内")
  }
  if anchor_row >= first_row &&
    anchor_row <= last_row &&
    anchor_col >= first_col &&
    anchor_col <= last_col {
    raise EditFailed("图表锚点不能位于选区内部")
  }
  if last_row > sheet.row_count || last_col > sheet.col_count {
    raise EditFailed("选区超出工作表边界")
  }
  let rows = last_row - first_row + 1
  if rows < 1 {
    raise EditFailed("选区没有数据行")
  }
  let mut header = false
  if first_row < last_row {
    let mut col = first_col
    while col <= last_col {
      let text = m3_workbook_cell_text(
        self.workbook,
        sheet.name,
        first_row,
        col,
      ).trim()
      if text != "" &&
        m3_workbook_cell_numeric(self.workbook, sheet.name, first_row, col)
        is None {
        header = true
      }
      col = col + 1
    }
  }
  let data_first_row = if header { first_row + 1 } else { first_row }
  if data_first_row > last_row {
    raise EditFailed("选区只有标题行，没有数值数据")
  }
  let mut category_col : Int32? = None
  if first_col < last_col {
    let mut row = data_first_row
    while row <= last_row {
      let text = m3_workbook_cell_text(
        self.workbook,
        sheet.name,
        row,
        first_col,
      ).trim()
      if text != "" &&
        m3_workbook_cell_numeric(self.workbook, sheet.name, row, first_col)
        is None {
        category_col = Some(first_col)
        break
      }
      row = row + 1
    }
  }
  let series_first_col = match category_col {
    Some(_) => first_col + 1
    None => first_col
  }
  let mut series_count = 0
  let chart_series : Array[@xlsx.ChartSeries] = []
  let mut col = series_first_col
  while col <= last_col {
    let mut numeric_count = 0
    let mut row = data_first_row
    while row <= last_row {
      if m3_workbook_cell_numeric(self.workbook, sheet.name, row, col)
        is Some(_) {
        numeric_count = numeric_count + 1
      }
      row = row + 1
    }
    if numeric_count > 0 {
      let category_ref = match category_col {
        Some(category) =>
          m3_mo_range_ref(
            sheet.name,
            data_first_row,
            category,
            last_row,
            category,
          )
        None => m3_mo_range_ref(sheet.name, data_first_row, col, last_row, col)
      }
      let value_ref = m3_mo_range_ref(
        sheet.name,
        data_first_row,
        col,
        last_row,
        col,
      )
      let label = if header {
        let text = m3_workbook_cell_text(
            self.workbook,
            sheet.name,
            first_row,
            col,
          )
          .trim()
          .to_owned()
        if text == "" {
          "系列 " + (series_count + 1).to_string()
        } else {
          text
        }
      } else {
        let text = m3_workbook_cell_text(self.workbook, sheet.name, 1, col)
          .trim()
          .to_owned()
        if text == "" {
          "系列 " + (series_count + 1).to_string()
        } else {
          text
        }
      }
      let item = @xlsx.ChartSeries::new(category_ref, value_ref, name=label) catch {
        error => raise EditFailed(xlsx_error(error))
      }
      chart_series.push(item)
      series_count = series_count + 1
      if kind == MoSheetChartPie {
        break
      }
    }
    col = col + 1
  }
  if chart_series.length() == 0 {
    raise EditFailed("选区至少需要 1 个数值列才能插入图表")
  }
  let options = @xlsx.ChartOptions::new(chart_type)
  for item in chart_series {
    options.series.push(item)
  }
  options.title = match sheet.cell(first_row, first_col) {
    Some(cell) if header => cell.formatted_display
    _ => sheet.name + " 图表"
  }
  options.dimension = @xlsx.ChartDimension::with_values(480, 260) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  options.format = @xlsx.GraphicOptions::with_values(offset_x=0, offset_y=0)
  let anchor = MoCellAddress::new(anchor_row, anchor_col).ref_name()
  worksheet.add_chart_with_options(anchor, options) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m3_refresh_sheet(sheet_index)
}

///|
/// Deletes every chart anchored at the given cell. Cell data is untouched.
pub fn MoWorkbook::delete_chart_at(
  self : MoWorkbook,
  sheet_index : Int32,
  anchor_row : Int32,
  anchor_col : Int32,
) -> Unit raise MoXlsxError {
  let (worksheet, _sheet) = self.m3_worksheet(sheet_index)
  let anchor = MoCellAddress::new(anchor_row, anchor_col).ref_name()
  worksheet.delete_chart(anchor) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m3_refresh_sheet(sheet_index)
}

///|
fn m3_criteria_of_operator(operator : MoConditionalOperator) -> (String, Bool) {
  match operator {
    ConditionalGreaterThan => ("greaterThan", false)
    ConditionalLessThan => ("lessThan", false)
    ConditionalEqual => ("equal", false)
    ConditionalGreaterOrEqual => ("greaterThanOrEqual", false)
    ConditionalLessOrEqual => ("lessThanOrEqual", false)
    ConditionalNotEqual => ("notEqual", false)
    ConditionalBetween => ("between", true)
    ConditionalNotBetween => ("notBetween", true)
    ConditionalNoOperator => ("equal", false)
  }
}

///|
fn m3_range_ref(
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> String {
  MoCellRange::new(first_row, first_col, last_row, last_col).address()
}

///|
fn m3_cell_is_style(
  workbook : @xlsx.Workbook,
  fill_hex : String,
  font_color_hex : String?,
) -> Int32 {
  let mut style = @xlsx.Style::with_fill(
    @xlsx.Style::new(),
    @xlsx.Fill::solid(m3_normalize_color(fill_hex).unwrap_or("FFC7CE")),
  )
  let font = match font_color_hex {
    Some(color) =>
      @xlsx.Font::with_values(
        bold=true,
        color=m3_normalize_color(color).unwrap_or("9C0006"),
      )
    None => @xlsx.Font::with_values(bold=true, color="9C0006")
  }
  style = @xlsx.Style::with_font(style, font)
  workbook.new_conditional_style(style)
}

///|
/// Applies one real conditional-format rule to the selected range. Existing
/// rules on other ranges are preserved by upstream's append-only writer.
pub fn MoWorkbook::set_conditional_format_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
  request : MoConditionalFormatRequest,
) -> Unit raise MoXlsxError {
  let (worksheet, _sheet) = self.m3_worksheet(sheet_index)
  let range = m3_range_ref(first_row, first_col, last_row, last_col)
  let options = match request {
    MoApplyDataBar(color) => {
      let option = @xlsx.ConditionalFormatOptions::new("data_bar")
      option.set_bar_color(m3_normalize_color(color).unwrap_or("638EC6"))
      option.set_min_type("min")
      option.set_max_type("max")
      option
    }
    MoApplyColorScale(min_color, mid_color, max_color) => {
      let option = @xlsx.ConditionalFormatOptions::new("3_color_scale")
      option.set_min_type("min")
      option.set_mid_type("percentile")
      option.set_mid_value("50")
      option.set_max_type("max")
      option.set_min_color(m3_normalize_color(min_color).unwrap_or("F8696B"))
      option.set_mid_color(m3_normalize_color(mid_color).unwrap_or("FFEB84"))
      option.set_max_color(m3_normalize_color(max_color).unwrap_or("63BE7B"))
      option
    }
    MoApplyIconSet(icon_style) => {
      let option = @xlsx.ConditionalFormatOptions::new("icon_set")
      option.set_icon_style(
        if icon_style == "" {
          "3TrafficLights1"
        } else {
          icon_style
        },
      )
      option.set_percent(true)
      option
    }
    MoApplyCellIs(operator, values, fill_hex, font_color_hex) => {
      let option = @xlsx.ConditionalFormatOptions::new("cell")
      let (criteria, between) = m3_criteria_of_operator(operator)
      option.set_criteria(criteria)
      if between {
        if values.length() < 2 {
          raise EditFailed("介于规则需要两个阈值")
        }
        option.set_min_value(values[0].to_string())
        option.set_max_value(values[1].to_string())
      } else {
        if values.length() < 1 {
          raise EditFailed("单元格规则需要一个阈值")
        }
        option.set_value(values[0].to_string())
      }
      let dxf = m3_cell_is_style(self.workbook, fill_hex, font_color_hex)
      option.set_format(Some(dxf))
      option
    }
  }
  worksheet.set_conditional_format(range, [options]) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m3_refresh_sheet(sheet_index)
}

///|
/// Clears conditional-format coverage on the selected range only. Other ranges
/// remain in the worksheet XML.
pub fn MoWorkbook::clear_conditional_formats_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let (worksheet, _sheet) = self.m3_worksheet(sheet_index)
  let range = m3_range_ref(first_row, first_col, last_row, last_col)
  worksheet.unset_conditional_format(range) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m3_refresh_sheet(sheet_index)
}

///|
fn m3_active_pane(rows : Int32, cols : Int32) -> String {
  if rows > 0 && cols > 0 {
    "bottomRight"
  } else if rows > 0 {
    "bottomLeft"
  } else if cols > 0 {
    "topRight"
  } else {
    "topLeft"
  }
}

///|
/// Sets a real frozen pane. `frozen_rows` and `frozen_cols` are counts of
/// fixed top rows / left columns.
pub fn MoWorkbook::set_freeze_panes(
  self : MoWorkbook,
  sheet_index : Int32,
  frozen_rows : Int32,
  frozen_cols : Int32,
  top_left_cell : String,
  active_pane : String,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m3_worksheet(sheet_index)
  let rows = if frozen_rows < 0 {
    0
  } else if frozen_rows > sheet.row_count - 1 {
    sheet.row_count - 1
  } else {
    frozen_rows
  }
  let cols = if frozen_cols < 0 {
    0
  } else if frozen_cols > sheet.col_count - 1 {
    sheet.col_count - 1
  } else {
    frozen_cols
  }
  if rows == 0 && cols == 0 {
    worksheet.set_panes(@xlsx.Panes::new()) catch {
      error => raise EditFailed(xlsx_error(error))
    }
  } else {
    let top_left = if top_left_cell == "" {
      MoCellAddress::new(rows + 1, cols + 1).ref_name()
    } else {
      top_left_cell
    }
    let pane = if active_pane == "" {
      m3_active_pane(rows, cols)
    } else {
      active_pane
    }
    let panes = @xlsx.Panes::with_values(
      freeze=true,
      x_split=cols,
      y_split=rows,
      top_left_cell=top_left,
      active_pane=pane,
    )
    worksheet.set_panes(panes) catch {
      error => raise EditFailed(xlsx_error(error))
    }
  }
  self.m3_refresh_sheet(sheet_index)
}

///|
pub fn MoWorkbook::clear_freeze_panes(
  self : MoWorkbook,
  sheet_index : Int32,
) -> Unit raise MoXlsxError {
  let (worksheet, _sheet) = self.m3_worksheet(sheet_index)
  worksheet.set_panes(@xlsx.Panes::new()) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m3_refresh_sheet(sheet_index)
}
