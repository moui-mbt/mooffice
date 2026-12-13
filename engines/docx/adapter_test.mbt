///|
test "demo DOCX loads real pages and direct body paragraphs" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  inspect(doc.page_count() >= 2, content="true")
  inspect(doc.page_count(), content="3")
  inspect(doc.paragraph_count(), content="14")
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
