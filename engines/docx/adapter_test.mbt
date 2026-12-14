///|
test "demo DOCX loads real pages and direct body paragraphs" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  inspect(doc.page_count() >= 2, content="true")
  inspect(doc.page_count(), content="3")
  inspect(doc.paragraph_count(), content="23")
  let title = match doc.paragraph_at(0) {
    Some(paragraph) => paragraph
    None => fail("title paragraph missing")
  }
  inspect(title.address, content="p[1]")
  inspect(title.runs.length(), content="1")
  inspect(title.editable, content="true")
  let body = match doc.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("body paragraph missing")
  }
  inspect(body.runs[0].address, content="p[2]/r[1]")
  inspect(body.plain_text.has_prefix("粗体纪要"), content="true")
  inspect(body.runs.length(), content="3")
  inspect(body.runs[0].format.bold, content="true")
  inspect(body.runs[1].format.italic, content="true")
  inspect(body.runs[2].format.underline, content="true")
  inspect(doc.page_for_paragraph(1) == Some(0), content="true")
  inspect(doc.page_for_paragraph(2) == Some(0), content="true")
}

///|
test "demo pages are numbered, sized, and non-empty" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  inspect(doc.page_count(), content="3")
  let pages = doc.pages()
  for index in 0..<pages.length() {
    let page = pages[index]
    inspect(page.number == index + 1, content="true")
    inspect(page.width_pt > 0.0, content="true")
    inspect(page.height_pt > 0.0, content="true")
    inspect(page.items.length() > 0, content="true")
    let mut text_items = 0
    let mut mapped_items = 0
    for item in page.items {
      match item {
        @mooffice_docx.MoDocPageItem::Text(text) => {
          text_items = text_items + 1
          if text.paragraph_index is Some(_) && text.run_index is Some(_) {
            mapped_items = mapped_items + 1
          }
        }
        _ => ()
      }
    }
    inspect(text_items > 0, content="true")
    inspect(mapped_items > 0, content="true")
  }
}

///|
test "a document with one paragraph cannot delete it" {
  let paragraphs : Array[@document.DocumentElement] = [
    @docx2html.paragraph([@docx2html.run([@docx2html.text("唯一段落")])]),
  ]
  let bytes = @docx2html.write_docx(paragraphs) catch {
    error => fail("fixture write failed: " + @debug.to_string(error))
  }
  let doc = @mooffice_docx.MoDoc::load(bytes.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let rejected = try {
    let _ = doc.delete_paragraph(0)
    false
  } catch {
    @mooffice_docx.Unsupported(_) => true
    _ => false
  }
  inspect(rejected, content="true")
  inspect(doc.paragraph_count(), content="1")
}

///|
test "replace a CJK run through the splice and reopen it" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let edited = doc.replace_run_text(
    1, 1, "斜体 run 替换 · 保存后必须保留",
  ) catch {
    error => fail("run replacement failed: " + error.to_string())
  }
  let paragraph = match edited.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("edited paragraph missing")
  }
  inspect(paragraph.runs.length(), content="3")
  inspect(paragraph.runs[0].text, content="粗体纪要")
  inspect(
    paragraph.runs[1].text,
    content="斜体 run 替换 · 保存后必须保留",
  )
  inspect(paragraph.runs[2].text, content=" · 下划线强调")
  inspect(paragraph.runs[1].address, content="p[2]/r[2]")
  let bytes = edited.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_paragraph = match reopened.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("reopened paragraph missing")
  }
  inspect(reopened_paragraph.runs.length(), content="3")
  inspect(
    reopened_paragraph.runs[1].text,
    content="斜体 run 替换 · 保存后必须保留",
  )
  inspect(reopened_paragraph.runs[1].format.italic, content="true")
  inspect(reopened.page_count() >= 2, content="true")
}

///|
test "splice save preserves an unknown archive part byte-for-byte" {
  let demo = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let demo_bytes = demo.save() catch {
    error => fail("demo save failed: " + error.to_string())
  }
  let archive = @zip.read_all(Bytes::from_array(demo_bytes[:]).exact_view()) catch {
    error => fail("zip read failed: " + error.to_string())
  }
  let unknown_part = "customXml/mowrite-m1-unknown.bin"
  let unknown_payload = "unknown MoOffice M1 part · must survive splice"
  archive.insert(unknown_part, @utf8.encode(unknown_payload).exact_view())
  let with_unknown = @zip.write(archive, preserve=true) catch {
    error => fail("zip write failed: " + error.to_string())
  }
  let doc = @mooffice_docx.MoDoc::load(with_unknown.to_fixedarray()) catch {
    error => fail("load with unknown part failed: " + error.to_string())
  }
  let edited = doc.replace_run_text(1, 1, "保留未知 part 的中间 run") catch {
    error => fail("run edit failed: " + error.to_string())
  }
  let saved = edited.save() catch {
    error => fail("saved splice failed: " + error.to_string())
  }
  let reopened = @zip.read_all(Bytes::from_array(saved[:]).exact_view()) catch {
    error => fail("reopened zip read failed: " + error.to_string())
  }
  let preserved = match reopened.get(unknown_part) {
    Some(value) => value
    None => fail("unknown archive part disappeared after splice save")
  }
  inspect(@utf8.decode(preserved), content=unknown_payload)
  for part_name in ["word/styles.xml", "word/_rels/document.xml.rels"] {
    let before = match archive.get(part_name) {
      Some(value) => value
      None => fail("baseline part missing: " + part_name)
    }
    let after = match reopened.get(part_name) {
      Some(value) => value
      None => fail("unmodified part disappeared: " + part_name)
    }
    inspect(@utf8.decode(before) == @utf8.decode(after), content="true")
  }
}

///|
test "multi-run DTO preserves run sequence and format subset" {
  let paragraphs : Array[@document.DocumentElement] = [
    @docx2html.paragraph(
      [
        @docx2html.run(
          [@docx2html.text("粗体片段")],
          properties=@document.run_properties(
            is_bold=true,
            font_size=Some(18.0),
            color=Some("1F4E79"),
          ),
        ),
        @docx2html.run(
          [@docx2html.text("斜体片段")],
          properties=@document.run_properties(
            is_italic=true,
            font_size=Some(14.0),
            color=Some("008080"),
          ),
        ),
        @docx2html.run(
          [@docx2html.text("下划线片段")],
          properties=@document.run_properties(
            is_underline=true,
            font_size=Some(12.0),
            color=Some("C55A11"),
          ),
        ),
      ],
      properties=@document.paragraph_properties(alignment=Some("center")),
    ),
  ]
  let bytes = @docx2html.write_docx(paragraphs) catch {
    error => fail("fixture write failed: " + @debug.to_string(error))
  }
  let doc = @mooffice_docx.MoDoc::load(bytes.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let paragraph = match doc.paragraph_at(0) {
    Some(paragraph) => paragraph
    None => fail("paragraph missing")
  }
  inspect(paragraph.editable, content="true")
  inspect(
    paragraph.alignment == @mooffice_docx.MoDocAlign::Center,
    content="true",
  )
  inspect(paragraph.runs.length(), content="3")
  inspect(
    paragraph.plain_text,
    content="粗体片段斜体片段下划线片段",
  )
  inspect(paragraph.runs[0].format.bold, content="true")
  inspect(paragraph.runs[1].format.italic, content="true")
  inspect(paragraph.runs[2].format.underline, content="true")
  inspect(paragraph.runs[0].format.font_size_pt == Some(18.0), content="true")
  inspect(
    paragraph.runs[1].format.color ==
    Some(@mooffice_docx.MoDocColor::new(0, 128, 128)),
    content="true",
  )
}

///|
test "edit one run, format it, align paragraph, and preserve other runs" {
  let paragraphs : Array[@document.DocumentElement] = [
    @docx2html.paragraph([@docx2html.run([@docx2html.text("第一段")])]),
    @docx2html.paragraph([
      @docx2html.run(
        [@docx2html.text("粗体片段")],
        properties=@document.run_properties(is_bold=true),
      ),
      @docx2html.run(
        [@docx2html.text("斜体片段")],
        properties=@document.run_properties(is_italic=true),
      ),
      @docx2html.run(
        [@docx2html.text("下划线片段")],
        properties=@document.run_properties(is_underline=true),
      ),
    ]),
    @docx2html.paragraph([@docx2html.run([@docx2html.text("第三段")])]),
  ]
  let bytes = @docx2html.write_docx(paragraphs) catch {
    error => fail("fixture write failed: " + @debug.to_string(error))
  }
  let doc = @mooffice_docx.MoDoc::load(bytes.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let edited = doc.replace_run_text(1, 1, "中间 run 已编辑") catch {
    error => fail("run edit failed: " + error.to_string())
  }
  let mixed = match edited.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("mixed paragraph missing")
  }
  inspect(mixed.runs.length(), content="3")
  inspect(mixed.runs[0].text, content="粗体片段")
  inspect(mixed.runs[1].text, content="中间 run 已编辑")
  inspect(mixed.runs[2].text, content="下划线片段")
  inspect(mixed.runs[0].format.bold, content="true")
  inspect(mixed.runs[1].format.italic, content="true")
  inspect(mixed.runs[2].format.underline, content="true")

  let formatted = edited.format_run(
    1,
    1,
    bold=true,
    underline=true,
    font_size_pt=16.0,
    color=@mooffice_docx.MoDocColor::new(197, 90, 17),
  ) catch {
    error => fail("run format failed: " + error.to_string())
  }
  let centered = formatted.set_paragraph_alignment(
    1,
    @mooffice_docx.MoDocAlign::Center,
  ) catch {
    error => fail("alignment failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(
    centered.save() catch {
      error => fail("save failed: " + error.to_string())
    },
  ) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let final_paragraph = match reopened.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("reopened paragraph missing")
  }
  inspect(reopened.paragraph_count(), content="3")
  inspect(final_paragraph.runs.length(), content="3")
  inspect(
    final_paragraph.alignment == @mooffice_docx.MoDocAlign::Center,
    content="true",
  )
  inspect(final_paragraph.runs[0].text, content="粗体片段")
  inspect(final_paragraph.runs[0].format.bold, content="true")
  inspect(final_paragraph.runs[1].text, content="中间 run 已编辑")
  inspect(final_paragraph.runs[1].format.bold, content="true")
  inspect(final_paragraph.runs[1].format.italic, content="true")
  inspect(final_paragraph.runs[1].format.underline, content="true")
  inspect(
    final_paragraph.runs[1].format.font_size_pt == Some(16.0),
    content="true",
  )
  inspect(
    final_paragraph.runs[1].format.color ==
    Some(@mooffice_docx.MoDocColor::new(197, 90, 17)),
    content="true",
  )
  inspect(final_paragraph.runs[2].text, content="下划线片段")
  inspect(final_paragraph.runs[2].format.underline, content="true")
}

///|
test "paragraph insertion, deletion, and alignment survive save/reopen" {
  let paragraphs : Array[@document.DocumentElement] = [
    @docx2html.paragraph([@docx2html.run([@docx2html.text("第一段")])]),
    @docx2html.paragraph([@docx2html.run([@docx2html.text("第二段")])]),
    @docx2html.paragraph([@docx2html.run([@docx2html.text("第三段")])]),
  ]
  let bytes = @docx2html.write_docx(paragraphs) catch {
    error => fail("fixture write failed: " + @debug.to_string(error))
  }
  let doc = @mooffice_docx.MoDoc::load(bytes.to_fixedarray()) catch {
    error => fail("load failed: " + error.to_string())
  }
  let inserted = doc.insert_paragraph_after(0, "插入的 CJK 段落") catch {
    error => fail("insert failed: " + error.to_string())
  }
  inspect(inserted.paragraph_count(), content="4")
  let inserted_paragraph = match inserted.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("inserted paragraph missing")
  }
  inspect(inserted_paragraph.plain_text, content="插入的 CJK 段落")
  inspect(inserted_paragraph.editable, content="true")
  let deleted = inserted.delete_paragraph(1) catch {
    error => fail("delete failed: " + error.to_string())
  }
  inspect(deleted.paragraph_count(), content="3")
  inspect(
    match deleted.paragraph_at(1) {
      Some(paragraph) => paragraph.plain_text
      None => "<missing>"
    },
    content="第二段",
  )
  let aligned = deleted.set_paragraph_alignment(
    1,
    @mooffice_docx.MoDocAlign::Right,
  ) catch {
    error => fail("alignment failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(
    aligned.save() catch {
      error => fail("save failed: " + error.to_string())
    },
  ) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.paragraph_count(), content="3")
  let second = match reopened.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("second paragraph missing")
  }
  inspect(second.plain_text, content="第二段")
  inspect(second.alignment == @mooffice_docx.MoDocAlign::Right, content="true")
}

///|
test "table DTO exposes 3x3 pagelayout geometry and editable cell addresses" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  inspect(doc.table_count(), content="1")
  let table = match doc.table_at(0) {
    Some(table) => table
    None => fail("table missing")
  }
  inspect(table.address, content="tbl[1]")
  inspect(table.rows, content="3")
  inspect(table.columns, content="3")
  inspect(table.cells.length(), content="9")
  let header = match doc.cell_at(0, 0, 0) {
    Some(cell) => cell
    None => fail("header cell missing")
  }
  inspect(header.address, content="tbl[1]/tr[1]/tc[1]")
  inspect(header.editable, content="true")
  inspect(header.paragraph_indexes.length(), content="1")
  inspect(header.page_index == Some(3), content="true")
  inspect(header.rect.w_pt > 0.0, content="true")
  inspect(header.rect.h_pt > 0.0, content="true")
  inspect(header.rect.x_pt >= 0.0, content="true")
  inspect(header.rect.y_pt > 0.0, content="true")
  inspect(header.borders.top is Some(_), content="true")
  inspect(header.borders.bottom is Some(_), content="true")
  inspect(header.borders.left is Some(_), content="true")
  inspect(header.borders.right is Some(_), content="true")
  let data_cell = match doc.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("data cell missing")
  }
  inspect(data_cell.address, content="tbl[1]/tr[2]/tc[2]")
  inspect(data_cell.row, content="1")
  inspect(data_cell.column, content="1")
  inspect(data_cell.editable, content="true")
  inspect(data_cell.merged, content="false")
  let paragraph_index = match data_cell.paragraph_indexes.get(0) {
    Some(index) => index
    None => fail("cell paragraph missing")
  }
  let paragraph = match doc.paragraph_at(paragraph_index) {
    Some(paragraph) => paragraph
    None => fail("cell paragraph DTO missing")
  }
  inspect(paragraph.address, content="tbl[1]/tr[2]/tc[2]/p[1]")
  inspect(paragraph.runs.length(), content="1")
  inspect(paragraph.runs[0].address, content="tbl[1]/tr[2]/tc[2]/p[1]/r[1]")
  inspect(paragraph.plain_text, content="单元格2-2")
  let mut table_items = 0
  let page_three = match doc.page_at(2) {
    Some(page) => page
    None => fail("page 3 missing")
  }
  for item in page_three.items {
    match item {
      @mooffice_docx.MoDocPageItem::Table(table) => {
        table_items = table_items + 1
        inspect(table.cells.length() > 0, content="true")
        inspect(table.table_index, content="0")
      }
      _ => ()
    }
  }
  inspect(table_items, content="1")
}

///|
test "table cell text edit and run format survive save/reopen" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let edited = doc.replace_cell_run_text(
    0, 1, 1, 0, "单元格2-2 已编辑 · CJK",
  ) catch {
    error => fail("cell text edit failed: " + error.to_string())
  }
  let formatted = edited.format_cell_run(
    0,
    1,
    1,
    0,
    bold=true,
    underline=true,
    color=@mooffice_docx.MoDocColor::new(31, 78, 121),
  ) catch {
    error => fail("cell format failed: " + error.to_string())
  }
  let bytes = formatted.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.page_count(), content="3")
  inspect(reopened.table_count(), content="1")
  let table = match reopened.table_at(0) {
    Some(table) => table
    None => fail("reopened table missing")
  }
  inspect(table.rows, content="3")
  inspect(table.columns, content="3")
  inspect(table.cells.length(), content="9")
  let cell = match reopened.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("reopened cell missing")
  }
  inspect(cell.address, content="tbl[1]/tr[2]/tc[2]")
  inspect(cell.editable, content="true")
  let paragraph_index = match cell.paragraph_indexes.get(0) {
    Some(index) => index
    None => fail("reopened cell paragraph missing")
  }
  let paragraph = match reopened.paragraph_at(paragraph_index) {
    Some(paragraph) => paragraph
    None => fail("reopened cell paragraph DTO missing")
  }
  inspect(paragraph.plain_text, content="单元格2-2 已编辑 · CJK")
  inspect(paragraph.runs.length(), content="1")
  inspect(paragraph.runs[0].format.bold, content="true")
  inspect(paragraph.runs[0].format.underline, content="true")
  inspect(
    paragraph.runs[0].format.color ==
    Some(@mooffice_docx.MoDocColor::new(31, 78, 121)),
    content="true",
  )
  let neighbor = match reopened.cell_at(0, 2, 2) {
    Some(cell) => cell
    None => fail("neighbor cell missing")
  }
  let neighbor_paragraph = match neighbor.paragraph_indexes.get(0) {
    Some(index) => reopened.paragraph_at(index)
    None => None
  }
  inspect(
    match neighbor_paragraph {
      Some(paragraph) => paragraph.plain_text
      None => "<missing>"
    },
    content="单元格3-3",
  )
}

///|
test "table cell paragraphs reject structural insertion and deletion" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let cell = match doc.cell_at(0, 1, 1) {
    Some(cell) => cell
    None => fail("cell missing")
  }
  let paragraph_index = match cell.paragraph_indexes.get(0) {
    Some(index) => index
    None => fail("cell paragraph missing")
  }
  let insert_rejected = try {
    let _ = doc.insert_paragraph_after(paragraph_index, "不应插入")
    false
  } catch {
    @mooffice_docx.Unsupported(_) => true
    _ => false
  }
  inspect(insert_rejected, content="true")
  let delete_rejected = try {
    let _ = doc.delete_paragraph(paragraph_index)
    false
  } catch {
    @mooffice_docx.Unsupported(_) => true
    _ => false
  }
  inspect(delete_rejected, content="true")
  inspect(doc.table_count(), content="1")
}

///|
test "demo page model exposes real PNG and JPEG media with frames" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let mut png : @mooffice_docx.MoDocImageItem? = None
  let mut jpeg : @mooffice_docx.MoDocImageItem? = None
  let mut images = 0
  for page in doc.pages() {
    for item in page.items {
      match item {
        @mooffice_docx.MoDocPageItem::Image(image) => {
          images = images + 1
          if image.mime == "image/png" {
            png = Some(image)
          } else if image.mime == "image/jpeg" {
            jpeg = Some(image)
          }
        }
        _ => ()
      }
    }
  }
  inspect(images, content="2")
  let png_image = match png {
    Some(image) => image
    None => fail("PNG image missing")
  }
  inspect(png_image.data.length() > 1000, content="true")
  inspect(png_image.pixel_width, content="240")
  inspect(png_image.pixel_height, content="135")
  inspect(png_image.w_pt > 0.0, content="true")
  inspect(png_image.h_pt > 0.0, content="true")
  inspect(png_image.relationship_id.has_prefix("rId"), content="true")
  inspect(png_image.part_name.has_prefix("word/media/"), content="true")
  inspect(png_image.renderable, content="true")
  let jpeg_image = match jpeg {
    Some(image) => image
    None => fail("JPEG image missing")
  }
  inspect(jpeg_image.data.length() > 1000, content="true")
  inspect(jpeg_image.pixel_width, content="240")
  inspect(jpeg_image.pixel_height, content="135")
  inspect(jpeg_image.w_pt > 0.0, content="true")
  inspect(jpeg_image.h_pt > 0.0, content="true")
  inspect(jpeg_image.relationship_id.has_prefix("rId"), content="true")
  inspect(jpeg_image.part_name.has_prefix("word/media/"), content="true")
  inspect(jpeg_image.renderable, content="true")
  inspect(png_image.part_name != jpeg_image.part_name, content="true")
}

///|
test "cell edit preserves image media parts byte-for-byte" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let before_bytes = doc.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let before = @zip.read_all(Bytes::from_array(before_bytes[:]).exact_view()) catch {
    error => fail("zip read failed: " + error.to_string())
  }
  let media_names : Array[String] = []
  for entry in before.entries() {
    let name = entry.name()
    if name.has_prefix("word/media/") {
      media_names.push(name)
    }
  }
  inspect(media_names.length(), content="2")
  let edited = doc.replace_cell_run_text(0, 2, 0, 0, "单元格3-1 已编辑") catch {
    error => fail("cell edit failed: " + error.to_string())
  }
  let after_bytes = edited.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let after = @zip.read_all(Bytes::from_array(after_bytes[:]).exact_view()) catch {
    error => fail("reopened zip read failed: " + error.to_string())
  }
  for name in media_names {
    let before_data = match before.get(name) {
      Some(data) => data.to_owned()
      None => fail("media part missing before edit: " + name)
    }
    let after_data = match after.get(name) {
      Some(data) => data.to_owned()
      None => fail("media part missing after edit: " + name)
    }
    inspect(before_data == after_data, content="true")
  }
  let rels_before = match before.get("word/_rels/document.xml.rels") {
    Some(data) => data.to_owned()
    None => fail("document relationships missing before edit")
  }
  let rels_after = match after.get("word/_rels/document.xml.rels") {
    Some(data) => data.to_owned()
    None => fail("document relationships missing after edit")
  }
  inspect(rels_before == rels_after, content="true")
  let reopened = @mooffice_docx.MoDoc::load(after_bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let mut image_count = 0
  for page in reopened.pages() {
    for item in page.items {
      match item {
        @mooffice_docx.MoDocPageItem::Image(image) if image.renderable =>
          image_count = image_count + 1
        _ => ()
      }
    }
  }
  inspect(image_count, content="2")
  inspect(reopened.page_count(), content="3")
}

///|
test "cell edit preserves an unknown archive part byte-for-byte" {
  let demo = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let demo_bytes = demo.save() catch {
    error => fail("demo save failed: " + error.to_string())
  }
  let archive = @zip.read_all(Bytes::from_array(demo_bytes[:]).exact_view()) catch {
    error => fail("zip read failed: " + error.to_string())
  }
  let unknown_part = "customXml/mowrite-m2-unknown.bin"
  let unknown_payload = "unknown MoOffice M2 part · must survive cell splice"
  archive.insert(unknown_part, @utf8.encode(unknown_payload).exact_view())
  let with_unknown = @zip.write(archive, preserve=true) catch {
    error => fail("zip write failed: " + error.to_string())
  }
  let doc = @mooffice_docx.MoDoc::load(with_unknown.to_fixedarray()) catch {
    error => fail("load with unknown part failed: " + error.to_string())
  }
  let edited = doc.replace_cell_run_text(
    0, 2, 0, 0, "保留未知 part 的表格 cell",
  ) catch {
    error => fail("cell edit failed: " + error.to_string())
  }
  let saved = edited.save() catch {
    error => fail("saved splice failed: " + error.to_string())
  }
  let reopened = @zip.read_all(Bytes::from_array(saved[:]).exact_view()) catch {
    error => fail("reopened zip read failed: " + error.to_string())
  }
  let preserved = match reopened.get(unknown_part) {
    Some(value) => value
    None => fail("unknown archive part disappeared after cell save")
  }
  inspect(@utf8.decode(preserved), content=unknown_payload)
}

///|
test "native export_pdf renders the in-memory DOCX as a full PDF" {
  inspect(@mooffice_docx.pdf_available(), content="true")
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let committed = doc.replace_cell_run_text(
    0, 1, 1, 0, "PDF 前单元格编辑",
  ) catch {
    error => fail("cell edit failed: " + error.to_string())
  }
  let result = committed.export_pdf() catch {
    error => fail("PDF export failed: " + error.to_string())
  }
  inspect(result.pages, content="3")
  inspect(result.bytes.length() > 10000, content="true")
  inspect(result.bytes[0] == b'%', content="true")
  inspect(result.bytes[1] == b'P', content="true")
  inspect(result.bytes[2] == b'D', content="true")
  inspect(result.bytes[3] == b'F', content="true")
  inspect(result.bytes[4] == b'-', content="true")
  inspect(result.bytes[result.bytes.length() - 1] == b'\n', content="true")
}

///|
fn m3_page_text(page : @mooffice_docx.MoDocPage) -> String {
  let builder = StringBuilder()
  for item in page.items {
    match item {
      @mooffice_docx.MoDocPageItem::Text(text) =>
        builder.write_string(text.text)
      _ => ()
    }
  }
  builder.to_string()
}

///|
test "M3 fixture reads header/footer variants, page setup, and explicit breaks" {
  let doc = @mooffice_docx.MoDoc::demo_m3() catch {
    error => fail("M3 demo load failed: " + error.to_string())
  }
  inspect(doc.page_count() >= 3, content="true")
  let header = match
    doc.header_footer(@mooffice_docx.Header, @mooffice_docx.Default) {
    Some(value) => value
    None => fail("default header missing")
  }
  inspect(header.present, content="true")
  inspect(header.plain_text(), content="MoOffice 机密")
  let first_header = match
    doc.header_footer(@mooffice_docx.Header, @mooffice_docx.First) {
    Some(value) => value
    None => fail("first header missing")
  }
  inspect(first_header.present, content="true")
  inspect(first_header.plain_text(), content="MoOffice 首页机密")
  let even_footer = match
    doc.header_footer(@mooffice_docx.Footer, @mooffice_docx.Even) {
    Some(value) => value
    None => fail("even footer missing")
  }
  inspect(even_footer.present, content="true")
  inspect(even_footer.plain_text(), content="偶数页内部文档")
  let setup = doc.page_setup()
  inspect(setup.paper == @mooffice_docx.A4, content="true")
  inspect(setup.orientation == @mooffice_docx.Portrait, content="true")
  inspect((setup.page_width_pt - 595.3).abs() < 0.01, content="true")
  inspect((setup.page_height_pt - 841.9).abs() < 0.01, content="true")
  inspect((setup.margin_top_pt - 72.0).abs() < 0.01, content="true")
  inspect((setup.margin_right_pt - 54.0).abs() < 0.01, content="true")
  inspect((setup.margin_bottom_pt - 63.0).abs() < 0.01, content="true")
  inspect((setup.margin_left_pt - 81.0).abs() < 0.01, content="true")
  inspect((setup.header_pt - 30.0).abs() < 0.01, content="true")
  inspect((setup.footer_pt - 27.0).abs() < 0.01, content="true")
  inspect(setup.multi_section, content="false")
  inspect(setup.editable, content="true")
  inspect(doc.page_break_count(), content="2")
  for page in doc.pages() {
    let text = m3_page_text(page)
    let page_number = page.number
    let expected_header = if page_number == 1 {
      "MoOffice 首页机密"
    } else if page_number % 2 == 0 {
      "MoOffice 偶数页机密"
    } else {
      "MoOffice 机密"
    }
    let expected_footer = if page_number == 1 {
      "首页内部文档"
    } else if page_number % 2 == 0 {
      "偶数页内部文档"
    } else {
      "内部文档"
    }
    inspect(text.contains(expected_header), content="true")
    inspect(text.contains(expected_footer), content="true")
  }
}

///|
test "M3 header/footer edit undo round-trip save and empty text" {
  let doc = @mooffice_docx.MoDoc::demo_m3() catch {
    error => fail("M3 demo load failed: " + error.to_string())
  }
  let edited = doc.edit_header_footer(
    @mooffice_docx.Header,
    @mooffice_docx.Default,
    ["MoOffice 机密 · 已编辑"],
  ) catch {
    error => fail("header edit failed: " + error.to_string())
  }
  let header = match
    edited.header_footer(@mooffice_docx.Header, @mooffice_docx.Default) {
    Some(value) => value
    None => fail("header disappeared")
  }
  inspect(header.plain_text(), content="MoOffice 机密 · 已编辑")
  let saved = edited.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(saved) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reopened_header = match
    reopened.header_footer(@mooffice_docx.Header, @mooffice_docx.Default) {
    Some(value) => value
    None => fail("reopened header missing")
  }
  inspect(reopened_header.plain_text(), content="MoOffice 机密 · 已编辑")
  let cleared = reopened.edit_header_footer(
    @mooffice_docx.Footer,
    @mooffice_docx.Default,
    [""],
  ) catch {
    error => fail("footer clear failed: " + error.to_string())
  }
  let footer = match
    cleared.header_footer(@mooffice_docx.Footer, @mooffice_docx.Default) {
    Some(value) => value
    None => fail("footer disappeared")
  }
  inspect(footer.plain_text(), content="")
  inspect(footer.present, content="true")
  let resaved = cleared.save() catch {
    error => fail("clear save failed: " + error.to_string())
  }
  let rereopened = @mooffice_docx.MoDoc::load(resaved) catch {
    error => fail("clear reopen failed: " + error.to_string())
  }
  let rereopened_footer = match
    rereopened.header_footer(@mooffice_docx.Footer, @mooffice_docx.Default) {
    Some(value) => value
    None => fail("rereopened footer missing")
  }
  inspect(rereopened_footer.paragraphs.length(), content="1")
  inspect(rereopened_footer.plain_text(), content="")
}

///|
test "M3 page break insert/delete/save/reopen changes break count" {
  let doc = @mooffice_docx.MoDoc::demo_m3() catch {
    error => fail("M3 demo load failed: " + error.to_string())
  }
  let before = doc.page_break_count()
  let pages_before = doc.page_count()
  let inserted = doc.insert_page_break_after(0) catch {
    error => fail("break insert failed: " + error.to_string())
  }
  inspect(inserted.page_break_count(), content="3")
  inspect(inserted.page_count() >= pages_before, content="true")
  let saved = inserted.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(saved) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  inspect(reopened.page_break_count(), content="3")
  let deleted = reopened.delete_page_break(0, 0) catch {
    error => fail("break delete failed: " + error.to_string())
  }
  inspect(deleted.page_break_count(), content=before.to_string())
  let resaved = deleted.save() catch {
    error => fail("delete save failed: " + error.to_string())
  }
  let reread = @mooffice_docx.MoDoc::load(resaved) catch {
    error => fail("delete reopen failed: " + error.to_string())
  }
  inspect(reread.page_break_count(), content="2")
}

///|
test "M3 page setup A4 and Letter landscape update and reflow" {
  let doc = @mooffice_docx.MoDoc::demo_m3() catch {
    error => fail("M3 demo load failed: " + error.to_string())
  }
  let setup = doc.page_setup()
  let letter = {
    ..setup,
    paper: @mooffice_docx.Letter,
    orientation: @mooffice_docx.Landscape,
    margin_top_pt: 60.0,
    margin_right_pt: 48.0,
    margin_bottom_pt: 60.0,
    margin_left_pt: 48.0,
    header_pt: 24.0,
    footer_pt: 24.0,
  }
  let changed = doc.set_page_setup(letter) catch {
    error => fail("page setup failed: " + error.to_string())
  }
  let after = changed.page_setup()
  inspect(after.paper == @mooffice_docx.Letter, content="true")
  inspect(after.orientation == @mooffice_docx.Landscape, content="true")
  inspect((after.page_width_pt - 792.0).abs() < 0.01, content="true")
  inspect((after.page_height_pt - 612.0).abs() < 0.01, content="true")
  inspect((after.margin_left_pt - 48.0).abs() < 0.01, content="true")
  let first_page = match changed.page_at(0) {
    Some(value) => value
    None => fail("page missing")
  }
  inspect((first_page.width_pt - 792.0).abs() < 0.01, content="true")
  inspect((first_page.height_pt - 612.0).abs() < 0.01, content="true")
  let saved = changed.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = @mooffice_docx.MoDoc::load(saved) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let reread = reopened.page_setup()
  inspect(reread.paper == @mooffice_docx.Letter, content="true")
  inspect(reread.orientation == @mooffice_docx.Landscape, content="true")
  inspect((reread.page_width_pt - 792.0).abs() < 0.01, content="true")
  let back_to_a4 = reopened.set_page_setup({
    ..reread,
    paper: @mooffice_docx.A4,
    orientation: @mooffice_docx.Portrait,
    margin_top_pt: 72.0,
    margin_right_pt: 54.0,
    margin_bottom_pt: 63.0,
    margin_left_pt: 81.0,
    header_pt: 30.0,
    footer_pt: 27.0,
  }) catch {
    error => fail("A4 restore failed: " + error.to_string())
  }
  inspect(back_to_a4.page_setup().paper == @mooffice_docx.A4, content="true")
}

///|
test "M3 multi-section detection disables page setup and preserves sectPr" {
  let bytes = @mooffice_docx.demo_m3_bytes() catch {
    error => fail("M3 fixture failed: " + error.to_string())
  }
  let archive = @zip.read_all(Bytes::from_array(bytes[:]).exact_view()) catch {
    error => fail("zip read failed: " + error.to_string())
  }
  let document = match archive.get("word/document.xml") {
    Some(value) => value
    None => fail("document part missing")
  }
  let source = @utf8.decode(document) catch {
    _ => fail("document part is not UTF-8")
  }
  let first_close = match source.find("</w:p>") {
    Some(value) => value
    None => fail("first paragraph close missing")
  }
  let section_break = "</w:p><w:p><w:pPr><w:sectPr><w:pgSz w:w=\"12240\" w:h=\"15840\"/><w:pgMar w:top=\"1440\" w:right=\"1440\" w:bottom=\"1440\" w:left=\"1440\" w:header=\"720\" w:footer=\"720\"/></w:sectPr></w:pPr><w:r><w:t>分节符</w:t></w:r></w:p>"
  let patched = source[0:first_close].to_owned() +
    section_break +
    source[first_close + "</w:p>".length():].to_owned()
  if !archive.replace("word/document.xml", @utf8.encode(patched).exact_view()) {
    fail("document replace failed")
  }
  let with_section = @zip.write(archive, preserve=true) catch {
    error => fail("zip write failed: " + error.to_string())
  }
  let doc = @mooffice_docx.MoDoc::load(with_section.to_fixedarray()) catch {
    error => fail("multi-section load failed: " + error.to_string())
  }
  let setup = doc.page_setup()
  inspect(setup.multi_section, content="true")
  inspect(setup.section_count, content="2")
  inspect(setup.editable, content="false")
  let refused = try {
    let _ = doc.set_page_setup({
      ..setup,
      paper: @mooffice_docx.Letter,
      orientation: @mooffice_docx.Landscape,
    })
    false
  } catch {
    @mooffice_docx.Unsupported(_) => true
    _ => false
  }
  inspect(refused, content="true")
  let saved = doc.save() catch {
    error => fail("multi-section save failed: " + error.to_string())
  }
  let saved_archive = @zip.read_all(Bytes::from_array(saved[:]).exact_view()) catch {
    error => fail("saved zip read failed: " + error.to_string())
  }
  let saved_doc = match saved_archive.get("word/document.xml") {
    Some(value) => value
    None => fail("saved document part missing")
  }
  let saved_text = @utf8.decode(saved_doc) catch {
    _ => fail("saved document part is not UTF-8")
  }
  let mut section_count = 0
  let mut cursor = 0
  while true {
    match saved_text[cursor:].find("<w:sectPr") {
      Some(relative) => {
        section_count = section_count + 1
        cursor = cursor + relative + "<w:sectPr".length()
      }
      None => break
    }
  }
  inspect(section_count, content="2")
}

///|
test "M3 corrupt header part keeps body pages and exposes diagnostic" {
  let bytes = @mooffice_docx.demo_m3_bytes() catch {
    error => fail("M3 fixture failed: " + error.to_string())
  }
  let archive = @zip.read_all(Bytes::from_array(bytes[:]).exact_view()) catch {
    error => fail("zip read failed: " + error.to_string())
  }
  let broken = "<w:hdr><w:p><w:r><w:t>broken header"
  if !archive.replace("word/header1.xml", @utf8.encode(broken).exact_view()) {
    fail("header replace failed")
  }
  let corrupted = @zip.write(archive, preserve=true) catch {
    error => fail("zip write failed: " + error.to_string())
  }
  let doc = @mooffice_docx.MoDoc::load(corrupted.to_fixedarray()) catch {
    error => fail("corrupt header load failed: " + error.to_string())
  }
  inspect(doc.furniture_degraded(), content="true")
  inspect(doc.page_count() >= 3, content="true")
  inspect(doc.paragraph_count() > 0, content="true")
  let header = match
    doc.header_footer(@mooffice_docx.Header, @mooffice_docx.Default) {
    Some(value) => value
    None => fail("degraded header DTO missing")
  }
  inspect(header.present, content="true")
  inspect(header.diagnostic is Some(_), content="true")
  let rejected = try {
    let _ = doc.edit_header_footer(
      @mooffice_docx.Header,
      @mooffice_docx.Default,
      ["x"],
    )
    false
  } catch {
    @mooffice_docx.Unsupported(_) => true
    _ => false
  }
  inspect(rejected, content="true")
}

///|
test "M3 PDF export uses the same page count and furniture path" {
  let doc = @mooffice_docx.MoDoc::demo_m3() catch {
    error => fail("M3 demo load failed: " + error.to_string())
  }
  let result = doc.export_pdf() catch {
    error => fail("M3 PDF export failed: " + error.to_string())
  }
  inspect(result.pages, content=doc.page_count().to_string())
  inspect(result.bytes.length() > 10000, content="true")
  inspect(result.bytes[0] == b'%', content="true")
  inspect(result.bytes[1] == b'P', content="true")
  inspect(result.bytes[2] == b'D', content="true")
  inspect(result.bytes[3] == b'F', content="true")
}
