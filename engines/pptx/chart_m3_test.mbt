///|
fn m3_chart_shape(
  document : @mooffice_pptx.PptxDocument,
  slide_index : Int32,
) -> @mooffice_pptx.MoShape? {
  let slide = document.slide_at(slide_index) catch { _ => return None }
  for shape in slide.shapes {
    if shape.kind == @mooffice_pptx.Chart {
      return Some(shape)
    }
  }
  None
}

///|
fn m3_chart_count(
  document : @mooffice_pptx.PptxDocument,
  slide_index : Int32,
) -> Int32 {
  let slide = document.slide_at(slide_index) catch { _ => return 0 }
  let mut count = 0
  for shape in slide.shapes {
    if shape.kind == @mooffice_pptx.Chart {
      count = count + 1
    }
  }
  count
}

///|
fn m3_save(document : @mooffice_pptx.PptxDocument) -> FixedArray[Byte] raise {
  document.save() catch {
    error => fail("save failed: " + error.to_string())
  }
}

///|
test "demo maps bar line and pie chart parts through slide relationships" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  inspect(document.slide_count(), content="5")
  let bar_shape = match m3_chart_shape(document, 2) {
    Some(shape) => shape
    None => fail("bar chart shape missing")
  }
  let bar = match bar_shape.chart {
    Some(chart) => chart
    None => fail("bar chart DTO missing")
  }
  inspect(bar.kind == @mooffice_pptx.Bar, content="true")
  inspect(bar.categories == ["一月", "二月"], content="true")
  inspect(bar.series.length(), content="2")
  inspect(bar.series[0].label, content="收入")
  inspect(bar.series[0].values == [120.0, 180.0], content="true")
  inspect(bar.series[1].label, content="成本")
  inspect(bar.series[1].values == [80.0, 110.0], content="true")
  inspect(bar.part_name.has_prefix("/ppt/charts/chart"), content="true")
  match bar.title {
    Some(title) => inspect(title, content="月度对比")
    None => fail("bar chart title missing")
  }
  inspect(bar.frame.cx_emu > 0L, content="true")
  inspect(bar_shape.frame.cx_emu == bar.frame.cx_emu, content="true")

  let line_shape = match m3_chart_shape(document, 3) {
    Some(shape) => shape
    None => fail("line chart shape missing")
  }
  let line = match line_shape.chart {
    Some(chart) => chart
    None => fail("line chart DTO missing")
  }
  inspect(line.kind == @mooffice_pptx.Line, content="true")
  inspect(line.categories == ["Q1", "Q2", "Q3"], content="true")
  inspect(line.series.length(), content="1")
  inspect(line.series[0].values == [42.0, 68.0, 91.0], content="true")

  let pie_shape = match m3_chart_shape(document, 4) {
    Some(shape) => shape
    None => fail("pie chart shape missing")
  }
  let pie = match pie_shape.chart {
    Some(chart) => chart
    None => fail("pie chart DTO missing")
  }
  inspect(pie.kind == @mooffice_pptx.Pie, content="true")
  inspect(
    pie.categories == ["产品A", "产品B", "产品C", "产品D"],
    content="true",
  )
  inspect(pie.series.length(), content="1")
  inspect(pie.series[0].values == [35.0, 25.0, 20.0, 20.0], content="true")
}

///|
test "chart cache literals are preferred over inline fallbacks" {
  let prs = @presentation.Presentation::new() catch {
    error => fail("presentation failed: " + error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => fail("slide failed: " + error.to_string())
  }
  let data = @chart.ChartData::new()
    .with_category("甲")
    .with_category("乙")
    .with_series("缓存系列", [11.0, 22.0])
  prs.add_chart_mut(
    0,
    @chart.Chart::of_bar(data),
    x=prs.pct_w(10.0),
    y=prs.pct_h(10.0),
    cx=prs.pct_w(80.0),
    cy=prs.pct_h(70.0),
    embed_data=data,
  ) catch {
    error => fail("chart failed: " + error.to_string())
  }
  let pkg = prs.opc_package()
  let part = match pkg.part_by_name("/ppt/charts/chart1.xml") {
    Some(part) => part
    None => fail("chart part missing")
  }
  let xml = @oxml.bytes_to_string(part.bytes()) catch {
    error => fail("chart xml decode failed: " + error.to_string())
  }
  let cached = xml
    .replace_all(old="strLit", new="strCache")
    .replace_all(old="numLit", new="numCache")
  let replacement = @opc.Part::new(
    part.name,
    part.content_type,
    @oxml.string_to_bytes(cached),
  ) catch {
    error => fail("part replacement failed: " + error.to_string())
  }
  inspect(pkg.replace_part(replacement), content="true")
  let document = @mooffice_pptx.PptxDocument::load(m3_save_prs(prs)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let shape = match m3_chart_shape(document, 0) {
    Some(shape) => shape
    None => fail("cached chart shape missing")
  }
  let chart = match shape.chart {
    Some(chart) => chart
    None => fail("cached chart DTO missing")
  }
  inspect(chart.categories == ["甲", "乙"], content="true")
  inspect(chart.series[0].values == [11.0, 22.0], content="true")
}

///|
test "chart strRef and numRef wrappers read their caches" {
  let prs = @presentation.Presentation::new() catch {
    error => fail("presentation failed: " + error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => fail("slide failed: " + error.to_string())
  }
  let data = @chart.ChartData::new()
    .with_category("甲")
    .with_category("乙")
    .with_series("引用系列", [11.0, 22.0])
  prs.add_chart_mut(
    0,
    @chart.Chart::of_bar(data),
    x=prs.pct_w(10.0),
    y=prs.pct_h(10.0),
    cx=prs.pct_w(80.0),
    cy=prs.pct_h(70.0),
    embed_data=data,
  ) catch {
    error => fail("chart failed: " + error.to_string())
  }
  let pkg = prs.opc_package()
  let part = match pkg.part_by_name("/ppt/charts/chart1.xml") {
    Some(part) => part
    None => fail("chart part missing")
  }
  let xml = @oxml.bytes_to_string(part.bytes()) catch {
    error => fail("chart xml decode failed: " + error.to_string())
  }
  let referenced = xml
    .replace_all(
      old="<c:strLit>",
      new="<c:strRef><c:f>Sheet1!$A$2:$A$3</c:f><c:strCache>",
    )
    .replace_all(old="</c:strLit>", new="</c:strCache></c:strRef>")
    .replace_all(
      old="<c:numLit>",
      new="<c:numRef><c:f>Sheet1!$B$2:$B$3</c:f><c:numCache>",
    )
    .replace_all(old="</c:numLit>", new="</c:numCache></c:numRef>")
  inspect(referenced.contains("<c:strRef>"), content="true")
  inspect(referenced.contains("<c:numRef>"), content="true")
  let replacement = @opc.Part::new(
    part.name,
    part.content_type,
    @oxml.string_to_bytes(referenced),
  ) catch {
    error => fail("part replacement failed: " + error.to_string())
  }
  inspect(pkg.replace_part(replacement), content="true")
  let document = @mooffice_pptx.PptxDocument::load(m3_save_prs(prs)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let shape = match m3_chart_shape(document, 0) {
    Some(shape) => shape
    None => fail("referenced chart shape missing")
  }
  let chart = match shape.chart {
    Some(chart) => chart
    None => fail("referenced chart DTO missing")
  }
  inspect(chart.categories == ["甲", "乙"], content="true")
  inspect(chart.series[0].label, content="引用系列")
  inspect(chart.series[0].values == [11.0, 22.0], content="true")
}

///|
fn m3_save_prs(prs : @presentation.Presentation) -> FixedArray[Byte] raise {
  prs.save() catch {
    error => fail("presentation save failed: " + error.to_string())
  }
}

///|
test "insert chart selects a real frame and survives save reopen" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let added = document.add_blank_slide() catch {
    error => fail("add slide failed: " + error.to_string())
  }
  let (base, slide_index) = added
  let frame : @mooffice_pptx.MoFrame = {
    ..@mooffice_pptx.MoFrame::empty(),
    x_emu: 1000000L,
    y_emu: 800000L,
    cx_emu: 5000000L,
    cy_emu: 3000000L,
  }
  let series : Array[@mooffice_pptx.MoChartSeries] = [
    @mooffice_pptx.MoChartSeries::{ label: "销量", values: [3.0, 7.0], },
  ]
  let inserted = base.insert_chart(
    slide_index,
    @mooffice_pptx.Bar,
    "测试图表",
    ["东", "西"],
    series,
    frame,
  ) catch {
    error => fail("insert failed: " + error.to_string())
  }
  let (inserted_doc, shape_id) = inserted
  inspect(m3_chart_count(inserted_doc, slide_index), content="1")
  let shape = match m3_chart_shape(inserted_doc, slide_index) {
    Some(shape) => shape
    None => fail("inserted chart missing")
  }
  inspect(shape.id, content=shape_id.to_string())
  inspect(shape.frame.x_emu, content="1000000")
  inspect(shape.frame.cy_emu, content="3000000")
  let reopened = @mooffice_pptx.PptxDocument::load(m3_save(inserted_doc)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let roundtrip = match m3_chart_shape(reopened, slide_index) {
    Some(shape) => shape
    None => fail("roundtrip chart missing")
  }
  let chart = match roundtrip.chart {
    Some(chart) => chart
    None => fail("roundtrip chart DTO missing")
  }
  inspect(chart.kind == @mooffice_pptx.Bar, content="true")
  inspect(chart.title == Some("测试图表"), content="true")
  inspect(chart.categories == ["东", "西"], content="true")
  inspect(chart.series[0].label, content="销量")
  inspect(chart.series[0].values == [3.0, 7.0], content="true")
  inspect(roundtrip.frame.x_emu, content="1000000")
  inspect(roundtrip.frame.cx_emu, content="5000000")
}

///|
test "edit chart categories series values and keep one visible chart" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let shape = match m3_chart_shape(document, 2) {
    Some(shape) => shape
    None => fail("bar chart missing")
  }
  let original_frame = shape.frame
  let series : Array[@mooffice_pptx.MoChartSeries] = [
    @mooffice_pptx.MoChartSeries::{
      label: "新收入",
      values: [7.0, 9.0, 12.0],
    },
    @mooffice_pptx.MoChartSeries::{
      label: "新成本",
      values: [4.0, 6.0, 8.0],
    },
  ]
  let edited = document.replace_chart_data(
    2,
    shape.id,
    @mooffice_pptx.Bar,
    "重建标题",
    ["A", "B", "C"],
    series,
  ) catch {
    error => fail("replace failed: " + error.to_string())
  }
  let (edited_doc, new_id) = edited
  inspect(m3_chart_count(edited_doc, 2), content="1")
  let rebuilt = match m3_chart_shape(edited_doc, 2) {
    Some(shape) => shape
    None => fail("rebuilt chart missing")
  }
  inspect(rebuilt.id, content=new_id.to_string())
  inspect(rebuilt.frame.x_emu, content=original_frame.x_emu.to_string())
  inspect(rebuilt.frame.y_emu, content=original_frame.y_emu.to_string())
  inspect(rebuilt.frame.cx_emu, content=original_frame.cx_emu.to_string())
  inspect(rebuilt.frame.cy_emu, content=original_frame.cy_emu.to_string())
  let reopened = @mooffice_pptx.PptxDocument::load(m3_save(edited_doc)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let roundtrip = match m3_chart_shape(reopened, 2) {
    Some(shape) => shape
    None => fail("roundtrip chart missing")
  }
  let chart = match roundtrip.chart {
    Some(chart) => chart
    None => fail("roundtrip chart DTO missing")
  }
  inspect(chart.categories == ["A", "B", "C"], content="true")
  inspect(chart.series.length(), content="2")
  inspect(chart.series[0].label, content="新收入")
  inspect(chart.series[0].values == [7.0, 9.0, 12.0], content="true")
  inspect(chart.series[1].label, content="新成本")
  inspect(chart.series[1].values == [4.0, 6.0, 8.0], content="true")
  inspect(roundtrip.frame.cx_emu, content=original_frame.cx_emu.to_string())
}

///|
test "corrupt chart part keeps chart shape and diagnostic instead of failing deck" {
  let prs = @presentation.Presentation::new() catch {
    error => fail("presentation failed: " + error.to_string())
  }
  let _ = prs.add_slide_mut(0) catch {
    error => fail("slide failed: " + error.to_string())
  }
  let data = @chart.ChartData::new().with_category("A").with_series("S", [1.0])
  prs.add_chart_mut(
    0,
    @chart.Chart::of_bar(data),
    x=prs.pct_w(10.0),
    y=prs.pct_h(10.0),
    cx=prs.pct_w(80.0),
    cy=prs.pct_h(70.0),
  ) catch {
    error => fail("chart failed: " + error.to_string())
  }
  let pkg = prs.opc_package()
  let part = match pkg.part_by_name("/ppt/charts/chart1.xml") {
    Some(part) => part
    None => fail("chart part missing")
  }
  let broken = @opc.Part::new(
    part.name,
    part.content_type,
    FixedArray::make(12, b'x'),
  ) catch {
    error => fail("broken part failed: " + error.to_string())
  }
  inspect(pkg.replace_part(broken), content="true")
  let document = @mooffice_pptx.PptxDocument::load(m3_save_prs(prs)) catch {
    error => fail("deck failed to open: " + error.to_string())
  }
  let shape = match m3_chart_shape(document, 0) {
    Some(shape) => shape
    None => fail("broken chart shape was dropped")
  }
  let chart = match shape.chart {
    Some(chart) => chart
    None => fail("broken chart DTO missing")
  }
  inspect(chart.kind is @mooffice_pptx.Unsupported(_), content="true")
  inspect(chart.diagnostic is Some(_), content="true")
}

///|
test "transition reads fade timing and round-trips typed push wipe and none" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let slide = document.slide_at(2) catch {
    error => fail("slide failed: " + error.to_string())
  }
  let fade = match slide.transition {
    Some(value) => value
    None => fail("fade transition missing")
  }
  inspect(fade.kind == @mooffice_pptx.Fade, content="true")
  inspect(fade.speed == @mooffice_pptx.Medium, content="true")
  inspect(fade.advance_after_ms == Some(5000), content="true")
  inspect(fade.advance_on_click, content="false")

  let push : @mooffice_pptx.MoTransition = {
    kind: @mooffice_pptx.Push,
    direction: Some(@mooffice_pptx.Left),
    speed: @mooffice_pptx.Slow,
    advance_after_ms: Some(3000),
    advance_on_click: true,
  }
  let pushed = document.set_transition(2, Some(push)) catch {
    error => fail("set push failed: " + error.to_string())
  }
  let reopened = @mooffice_pptx.PptxDocument::load(m3_save(pushed)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_slide = reopened.slide_at(2) catch {
    error => fail("slide missing: " + error.to_string())
  }
  let roundtrip = match reopened_slide.transition {
    Some(value) => value
    None => fail("push transition missing after reopen")
  }
  inspect(roundtrip.kind == @mooffice_pptx.Push, content="true")
  inspect(roundtrip.direction == Some(@mooffice_pptx.Left), content="true")
  inspect(roundtrip.speed == @mooffice_pptx.Slow, content="true")
  inspect(roundtrip.advance_after_ms == Some(3000), content="true")

  let wipe : @mooffice_pptx.MoTransition = {
    kind: @mooffice_pptx.Wipe,
    direction: Some(@mooffice_pptx.Up),
    speed: @mooffice_pptx.Fast,
    advance_after_ms: None,
    advance_on_click: true,
  }
  let wiped = reopened.set_transition(2, Some(wipe)) catch {
    error => fail("set wipe failed: " + error.to_string())
  }
  let wiped_reopen = @mooffice_pptx.PptxDocument::load(m3_save(wiped)) catch {
    error => fail("wipe reopen failed: " + error.to_string())
  }
  let wiped_slide = wiped_reopen.slide_at(2) catch {
    error => fail("wiped slide missing: " + error.to_string())
  }
  let wiped_transition = match wiped_slide.transition {
    Some(value) => value
    None => fail("wipe transition missing")
  }
  inspect(wiped_transition.kind == @mooffice_pptx.Wipe, content="true")
  inspect(wiped_transition.direction == Some(@mooffice_pptx.Up), content="true")
  inspect(wiped_transition.speed == @mooffice_pptx.Fast, content="true")

  let none = wiped_reopen.set_transition(2, None) catch {
    error => fail("clear transition failed: " + error.to_string())
  }
  let none_reopen = @mooffice_pptx.PptxDocument::load(m3_save(none)) catch {
    error => fail("none reopen failed: " + error.to_string())
  }
  let none_slide = none_reopen.slide_at(2) catch {
    error => fail("none slide failed: " + error.to_string())
  }
  inspect(none_slide.transition is None, content="true")
}

///|
test "notes map through relationships and survive edit save reopen" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let notes_slide = document.slide_at(1) catch {
    _ => fail("notes slide missing")
  }
  inspect(
    notes_slide.notes.paragraphs ==
    [
      "第二页备注：Fade、FlyIn、Wipe 同组入场。", "After Previous 自动进入最后一步。",
    ],
    content="true",
  )
  let title_slide = document.slide_at(0) catch { _ => fail("title missing") }
  inspect(title_slide.notes.paragraphs.length(), content="0")
  let bar_slide = document.slide_at(2) catch { _ => fail("bar slide missing") }
  inspect(bar_slide.notes.paragraphs.length(), content="0")

  let edited = document.set_notes(3, "第一段\n第二段\n第三段") catch {
    error => fail("set notes failed: " + error.to_string())
  }
  let reopened = @mooffice_pptx.PptxDocument::load(m3_save(edited)) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let line_slide = reopened.slide_at(3) catch {
    _ => fail("line slide missing")
  }
  inspect(
    line_slide.notes.paragraphs == ["第一段", "第二段", "第三段"],
    content="true",
  )
  let reopened_notes = reopened.slide_at(1) catch {
    error => fail("notes slide missing: " + error.to_string())
  }
  inspect(reopened_notes.notes.paragraphs.length(), content="2")
  let reopened_bar = reopened.slide_at(2) catch {
    error => fail("bar slide missing: " + error.to_string())
  }
  inspect(reopened_bar.notes.paragraphs.length(), content="0")
}

///|
test "first notes on a deck without notes creates notes master" {
  let document = @mooffice_pptx.PptxDocument::load(
    @mooffice_pptx.demo_non_chart_bytes() catch {
      error => fail("base demo failed: " + error.to_string())
    },
  ) catch {
    error => fail("base load failed: " + error.to_string())
  }
  let noted = document.set_notes(0, "新备注") catch {
    error => fail("set notes failed: " + error.to_string())
  }
  let bytes = noted.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let pkg = @opc.Package::open(bytes) catch {
    error => fail("package open failed: " + error.to_string())
  }
  let mut found_master = false
  for part in pkg.parts() {
    if part.name.has_prefix("/ppt/notesMasters/notesMaster") {
      found_master = true
    }
  }
  inspect(found_master, content="true")
  let reopened = @mooffice_pptx.PptxDocument::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let title_slide = reopened.slide_at(0) catch {
    error => fail("slide missing: " + error.to_string())
  }
  inspect(title_slide.notes.paragraphs == ["新备注"], content="true")
}

///|
test "removing the first slide twice removes exactly two slides" {
  let document = @mooffice_pptx.PptxDocument::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let one = document.remove_slide(0) catch {
    error => fail("first remove failed: " + error.to_string())
  }
  inspect(one.slide_count(), content="4")
  let two = one.remove_slide(0) catch {
    error => fail("second remove failed: " + error.to_string())
  }
  inspect(two.slide_count(), content="3")
}
