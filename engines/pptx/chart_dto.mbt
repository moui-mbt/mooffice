///|
/// DTO-only chart parsing helpers. Chart parts are resolved through the
/// owning slide's relationships, then their inline literals / caches are
/// lifted into MoChart. No upstream chart type leaves this package.

///|
fn xml_attr(element : @xml.XmlElement, name : String) -> String? {
  for entry in element.attributes {
    let (qname, value) = entry
    if qname.local_name == name {
      return Some(value)
    }
  }
  None
}

///|
fn xml_child(element : @xml.XmlElement, name : String) -> @xml.XmlElement? {
  for node in element.children {
    match node {
      @xml.Element(child) =>
        if child.name.local_name == name {
          return Some(child)
        }
      _ => ()
    }
  }
  None
}

///|
fn xml_descendant(element : @xml.XmlElement, name : String) -> @xml.XmlElement? {
  for node in element.children {
    match node {
      @xml.Element(child) => {
        if child.name.local_name == name {
          return Some(child)
        }
        match xml_descendant(child, name) {
          Some(found) => return Some(found)
          None => ()
        }
      }
      _ => ()
    }
  }
  None
}

///|
fn xml_direct_text(element : @xml.XmlElement) -> String {
  let mut text = ""
  for node in element.children {
    match node {
      @xml.Text(value) => text = text + value
      @xml.CData(value) => text = text + value
      @xml.Element(_) => ()
    }
  }
  text
}

///|
fn xml_all_text_skip(element : @xml.XmlElement, skip : String) -> String {
  let mut text = ""
  for node in element.children {
    match node {
      @xml.Text(value) => text = text + value
      @xml.CData(value) => text = text + value
      @xml.Element(child) =>
        if child.name.local_name != skip {
          text = text + xml_all_text_skip(child, skip)
        }
    }
  }
  text
}

///|
fn parse_index(text : String) -> Int32 {
  @string.parse_int(text) catch {
    _ => 0
  }
}

///|
fn xml_points(element : @xml.XmlElement) -> Array[(Int32, String)] {
  let points : Array[(Int32, String)] = []
  let source = match xml_descendant(element, "strCache") {
    Some(value) => Some(value)
    None =>
      match xml_descendant(element, "strLit") {
        Some(value) => Some(value)
        None =>
          match xml_descendant(element, "numCache") {
            Some(value) => Some(value)
            None => xml_descendant(element, "numLit")
          }
      }
  }
  let source = match source {
    Some(value) => value
    None => return points
  }
  for node in source.children {
    match node {
      @xml.Element(point) =>
        if point.name.local_name == "pt" {
          let index = match xml_attr(point, "idx") {
            Some(value) => parse_index(value)
            None => points.length()
          }
          let value = match xml_child(point, "v") {
            Some(v) => xml_direct_text(v)
            None => ""
          }
          points.push((index, value))
        }
      _ => ()
    }
  }
  // Inline literals are normally idx-sorted; PowerPoint writes caches with
  // explicit idx values, including sparse points. Insertion sort keeps the
  // model deterministic without relying on cache ordering.
  let mut i = 1
  while i < points.length() {
    let current = points[i]
    let mut j = i - 1
    while j >= 0 && points[j].0 > current.0 {
      points[j + 1] = points[j]
      j = j - 1
    }
    points[j + 1] = current
    i = i + 1
  }
  points
}

///|
fn xml_point_labels(element : @xml.XmlElement) -> Array[String] {
  let labels : Array[String] = []
  for point in xml_points(element) {
    labels.push(point.1)
  }
  labels
}

///|
fn xml_point_values(
  element : @xml.XmlElement,
  diagnostic : String,
) -> (Array[Double], String?) {
  let values : Array[Double] = []
  let mut first_error : String? = None
  for point in xml_points(element) {
    let parsed = Some(@string.parse_double(point.1)) catch { _ => None }
    match parsed {
      Some(value) => values.push(value)
      None =>
        if first_error is None {
          first_error = Some(diagnostic + "：" + point.1)
        }
    }
  }
  (values, first_error)
}

///|
fn xml_label_text(element : @xml.XmlElement) -> String {
  let source = match xml_descendant(element, "strCache") {
    Some(value) => Some(value)
    None =>
      match xml_descendant(element, "strLit") {
        Some(value) => Some(value)
        None =>
          match xml_descendant(element, "numCache") {
            Some(value) => Some(value)
            None => xml_descendant(element, "numLit")
          }
      }
  }
  let cached = match source {
    Some(source) => {
      let mut text = ""
      for point in xml_points(source) {
        if text == "" {
          text = point.1
        }
      }
      text
    }
    None => ""
  }
  if cached != "" {
    cached
  } else {
    xml_all_text_skip(element, "f")
  }
}

///|
fn chart_title_text(chart : @chart.Chart) -> String? {
  match chart.chart.title {
    Some(title) =>
      match title.tx {
        Some(tx) => {
          let text = xml_label_text(tx)
          if text == "" {
            None
          } else {
            Some(text)
          }
        }
        None => None
      }
    None => None
  }
}

///|
fn chart_part_name_for_rid(
  prs : @presentation.Presentation,
  slide_part : String,
  rid : String,
) -> String? {
  if slide_part == "" || rid == "" {
    return None
  }
  let pkg = prs.opc_package()
  let rels = pkg.relationships_for(slide_part) catch { _ => return None }
  match rels.by_id(rid) {
    Some(rel) =>
      Some(@opc.resolve_target(slide_part, rel.target, rel.target_mode))
    None => None
  }
}

///|
fn chart_kind_of(chart : @chart.Chart) -> (MoChartKind, Bool) {
  let mut unsupported = ""
  for plot in chart.chart.plot_area.plots {
    match plot {
      @chart.BarChart(body) => return (Bar, body.bar_dir == @chart.Bar)
      @chart.LineChart(_) => return (Line, false)
      @chart.PieChart(_) => return (Pie, false)
      _ => if unsupported == "" { unsupported = plot.local_name() }
    }
  }
  (Unsupported(unsupported), false)
}

///|
fn chart_series_core(plot : @chart.Plot) -> Array[@chart.ChartSeriesCore] {
  match plot {
    @chart.BarChart(body) => body.series
    @chart.LineChart(body) => body.series
    @chart.PieChart(body) => body.series
    _ => []
  }
}

///|
fn chart_from_part(
  kind : MoChartKind,
  horizontal : Bool,
  chart : @chart.Chart,
  frame : MoFrame,
  part_name : String,
) -> MoChart {
  let plot_series : Array[@chart.ChartSeriesCore] = {
    let all : Array[@chart.ChartSeriesCore] = []
    for plot in chart.chart.plot_area.plots {
      for series in chart_series_core(plot) {
        all.push(series)
      }
    }
    all
  }
  let categories : Array[String] = []
  let series : Array[MoChartSeries] = []
  let mut diagnostic : String? = None
  for index, item in plot_series {
    let label = match item.tx {
      Some(tx) => xml_label_text(tx)
      None => ""
    }
    let cat_labels = match item.cat {
      Some(cat) => xml_point_labels(cat)
      None => []
    }
    if categories.length() == 0 && cat_labels.length() > 0 {
      for label in cat_labels {
        categories.push(label)
      }
    }
    let (values, value_error) = match item.val {
      Some(val) => xml_point_values(val, "图表数值无法读取")
      None => ([], Some("图表系列缺少数值"))
    }
    if diagnostic is None {
      diagnostic = value_error
    }
    series.push({ label, values, })
    let _ = index
  }
  if plot_series.length() == 0 && diagnostic is None {
    diagnostic = Some("图表没有系列数据")
  }
  {
    kind,
    title: chart_title_text(chart),
    categories,
    series,
    frame,
    horizontal_bars: horizontal,
    diagnostic,
    part_name,
  }
}

///|
fn parse_chart_shape(
  prs : @presentation.Presentation,
  slide_part : String,
  frame : MoFrame,
  rid : String,
) -> MoChart {
  let part_name = match chart_part_name_for_rid(prs, slide_part, rid) {
    Some(name) => name
    None =>
      return MoChart::unsupported(
        "chart-part",
        frame,
        "图表关系缺失: " + rid,
      )
  }
  let pkg = prs.opc_package()
  let part = match pkg.part_by_name(part_name) {
    Some(value) => value
    None =>
      return MoChart::unsupported(
        "chart-part",
        frame,
        "图表 part 缺失: " + part_name,
      )
  }
  let chart = @chart.Chart::parse(part.bytes()) catch {
    error =>
      return MoChart::unsupported(
        "chart-parse",
        frame,
        "图表数据损坏: " + error.to_string(),
      )
  }
  let (kind, horizontal) = chart_kind_of(chart)
  let result = chart_from_part(kind, horizontal, chart, frame, part_name)
  match kind {
    Unsupported(label) => {
      let message = "暂不支持此图表类型：" + label
      {
        ..result,
        diagnostic: match result.diagnostic {
          Some(existing) => Some(message + "（" + existing + "）")
          None => Some(message)
        },
      }
    }
    _ => result
  }
}

///|
fn supported_chart_data(
  kind : MoChartKind,
  categories : Array[String],
  series : Array[MoChartSeries],
) -> @chart.ChartData raise MoOfficeError {
  if series.length() == 0 {
    raise EditFailed("图表至少需要一个系列")
  }
  let mut data = @chart.ChartData::new()
  for category in categories {
    data = data.with_category(category)
  }
  for item in series {
    let values : Array[Double] = []
    for value in item.values {
      values.push(value)
    }
    data = data.with_series(item.label, values)
  }
  let _ = kind
  data
}

///|
fn chart_of_data(
  kind : MoChartKind,
  data : @chart.ChartData,
  title : String,
) -> @chart.Chart raise MoOfficeError {
  let options : Array[@chart.ChartOption] = []
  if title != "" {
    options.push(@chart.Title(title))
  }
  options.push(@chart.Legend(@chart.LegendBottom))
  match kind {
    Bar => @chart.Chart::of_bar(data).with_options(options)
    Line => @chart.Chart::of_line(data).with_options(options)
    Pie => @chart.Chart::of_pie(data).with_options(options)
    Unsupported(label) =>
      raise EditFailed("暂不支持插入此图表类型: " + label)
  }
}

///|
fn chart_part_referenced(
  prs : @presentation.Presentation,
  part_name : String,
) -> Bool raise MoOfficeError {
  let parts = slide_part_names(prs)
  for slide_part in parts {
    let pkg = prs.opc_package()
    let rels = pkg.relationships_for(slide_part) catch { _ => continue }
    for rel in rels.items() {
      let target = @opc.resolve_target(slide_part, rel.target, rel.target_mode)
      if target == part_name {
        return true
      }
    }
  }
  false
}

///|
fn remove_relationship_to(
  prs : @presentation.Presentation,
  source_part : String,
  target_part : String,
) -> Unit raise MoOfficeError {
  let pkg = prs.opc_package()
  let rels = pkg.relationships_for(source_part) catch {
    error => raise EditFailed(error.to_string())
  }
  let mut kept = @opc.Relationships::new(source_part)
  let mut changed = false
  for rel in rels.items() {
    let target = @opc.resolve_target(source_part, rel.target, rel.target_mode)
    if target == target_part {
      changed = true
    } else {
      kept = kept.with_relationship(rel) catch {
        error => raise EditFailed(error.to_string())
      }
    }
  }
  if changed {
    let bytes = kept.serialize() catch {
      error => raise EditFailed(error.to_string())
    }
    let rels_name = @opc.rels_path_for(source_part)
    let part = @opc.Part::new(rels_name, @opc.rels_content_type, bytes) catch {
      error => raise EditFailed(error.to_string())
    }
    if !pkg.replace_part(part) {
      pkg.add_part(part) catch {
        error => raise EditFailed(error.to_string())
      }
    }
  }
}

///|
fn remove_chart_part(
  prs : @presentation.Presentation,
  slide_part : String,
  chart_part : String,
) -> Unit raise MoOfficeError {
  if chart_part == "" || chart_part_referenced(prs, chart_part) {
    return
  }
  let pkg = prs.opc_package()
  let _ = pkg.remove_part(chart_part)
  let rels_name = @opc.rels_path_for(chart_part)
  let _ = pkg.remove_part(rels_name)
  remove_relationship_to(prs, slide_part, chart_part)
  // Keep embedded workbooks. They are referenced from the chart part we
  // removed, and proactively deleting one could break another chart that
  // shares the same workbook. An orphaned workbook is invisible and safe.
  let content_types = pkg.content_types().without_override(chart_part)
  pkg.set_content_types(content_types)
  pkg.regenerate_content_types_part() catch {
    error => raise EditFailed(error.to_string())
  }
}

///|
fn chart_shape_id_of(shape : @slide.Shape) -> Int32? {
  @slide.Shape::id(shape)
}

///|
fn chart_shape_rid_of(shape : @slide.Shape) -> String? {
  match shape {
    @slide.GraphicFrame(frame) =>
      match frame.content {
        @slide.ChartContent(rid) => Some(rid)
        _ => None
      }
    _ => None
  }
}

///|
fn chart_shape_frame(shape : @slide.Shape) -> MoFrame {
  match shape {
    @slide.GraphicFrame(frame) => frame_from_transform(frame.transform)
    _ => MoFrame::empty()
  }
}

///|
pub fn PptxDocument::insert_chart(
  self : PptxDocument,
  slide_index : Int32,
  kind : MoChartKind,
  title : String,
  categories : Array[String],
  series : Array[MoChartSeries],
  frame : MoFrame,
) -> (PptxDocument, Int32) raise MoOfficeError {
  let data = supported_chart_data(kind, categories, series)
  let chart = chart_of_data(kind, data, title)
  self.prs.add_chart_mut(
    slide_index,
    chart,
    x=@units.Emu(frame.x_emu),
    y=@units.Emu(frame.y_emu),
    cx=@units.Emu(frame.cx_emu),
    cy=@units.Emu(frame.cy_emu),
    embed_data=data,
  ) catch {
    error => raise EditFailed(error.to_string())
  }
  let slide = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let new_id = match slide.shapes[slide.shapes.length() - 1] {
    @slide.GraphicFrame(frame) =>
      match frame.content {
        @slide.ChartContent(_) => frame.id
        _ => raise EditFailed("inserted chart shape is not a chart")
      }
    _ => raise EditFailed("inserted chart shape is missing")
  }
  (refresh_document(self), new_id)
}

///|
pub fn PptxDocument::replace_chart_data(
  self : PptxDocument,
  slide_index : Int32,
  shape_id : Int32,
  kind : MoChartKind,
  title : String,
  categories : Array[String],
  series : Array[MoChartSeries],
) -> (PptxDocument, Int32) raise MoOfficeError {
  let old_dto = match dto_shape_at(self, slide_index, shape_id) {
    Some(shape) => shape
    None => raise EditFailed("chart shape not found: " + shape_id.to_string())
  }
  let old_chart = match old_dto.chart {
    Some(chart) => chart
    None => raise EditFailed("selected shape is not a chart")
  }
  let slide = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let slide_part = match slide_part_names(self.prs) {
    names =>
      if slide_index >= 0 && slide_index < names.length() {
        names[slide_index]
      } else {
        ""
      }
  }
  let mut old_index = -1
  let mut old_rid = ""
  let mut old_frame = old_chart.frame
  for index, shape in slide.shapes {
    match chart_shape_id_of(shape) {
      Some(id) if id == shape_id => {
        old_index = index
        old_rid = match chart_shape_rid_of(shape) {
          Some(rid) => rid
          None => ""
        }
        old_frame = chart_shape_frame(shape)
      }
      _ => ()
    }
  }
  if old_index < 0 {
    raise EditFailed("chart shape not found in slide: " + shape_id.to_string())
  }
  let trimmed = slide.without_shape_by_id(shape_id) catch {
    error => raise EditFailed(error.to_string())
  }
  self.prs.update_slide_mut(slide_index, trimmed) catch {
    error => raise EditFailed(error.to_string())
  }
  let data = supported_chart_data(kind, categories, series)
  let chart = chart_of_data(kind, data, title)
  self.prs.add_chart_mut(
    slide_index,
    chart,
    x=@units.Emu(old_frame.x_emu),
    y=@units.Emu(old_frame.y_emu),
    cx=@units.Emu(old_frame.cx_emu),
    cy=@units.Emu(old_frame.cy_emu),
    embed_data=data,
  ) catch {
    error => raise EditFailed(error.to_string())
  }
  let updated = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let inserted_shape = updated.shapes[updated.shapes.length() - 1]
  let new_id = match chart_shape_id_of(inserted_shape) {
    Some(id) => id
    None => raise EditFailed("rebuilt chart has no shape id")
  }
  // Restore rotation / flips and the original z-position.
  self.prs.update_shape_by_id_mut(slide_index, new_id, shape => {
    replace_shape_frame(shape, old_frame)
  }) catch {
    error => raise EditFailed(error.to_string())
  }
  let after_frame = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let shapes : Array[@slide.Shape] = []
  let mut reordered_shape : @slide.Shape? = None
  for shape in after_frame.shapes {
    match chart_shape_id_of(shape) {
      Some(id) if id == new_id => reordered_shape = Some(shape)
      _ => shapes.push(shape)
    }
  }
  let reordered_shape = match reordered_shape {
    Some(shape) => shape
    None => raise EditFailed("rebuilt chart shape disappeared")
  }
  let target = if old_index > shapes.length() {
    shapes.length()
  } else {
    old_index
  }
  shapes.insert(target, reordered_shape)
  self.prs.update_slide_mut(slide_index, { ..after_frame, shapes, }) catch {
    error => raise EditFailed(error.to_string())
  }
  let old_part = match old_chart.part_name {
    part if part != "" => part
    _ =>
      match chart_part_name_for_rid(self.prs, slide_part, old_rid) {
        Some(part) => part
        None => ""
      }
  }
  remove_chart_part(self.prs, slide_part, old_part) catch {
    error => raise EditFailed(error.to_string())
  }
  (refresh_document(self), new_id)
}
