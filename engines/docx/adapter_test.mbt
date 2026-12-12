///|
test "demo DOCX loads real pages and direct body paragraphs" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  inspect(doc.page_count() >= 2, content="true")
  inspect(doc.paragraph_count(), content="47")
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
  inspect(
    body.plain_text.has_prefix("华南办公室季度纪要"),
    content="true",
  )
  inspect(doc.page_for_paragraph(1) == Some(0), content="true")
  inspect(doc.page_for_paragraph(2) == Some(0), content="true")
}

///|
test "replace a CJK paragraph through the run splice and reopen it" {
  let doc = @mooffice_docx.MoDoc::demo() catch {
    error => fail("demo load failed: " + error.to_string())
  }
  let edited = doc.replace_paragraph_text(
    1, "CJK 段落替换 · 保存后必须保留",
  ) catch {
    error => fail("paragraph replacement failed: " + error.to_string())
  }
  let paragraph = match edited.paragraph_at(1) {
    Some(paragraph) => paragraph
    None => fail("edited paragraph missing")
  }
  inspect(
    paragraph.plain_text,
    content="CJK 段落替换 · 保存后必须保留",
  )
  inspect(paragraph.runs[0].address, content="p[2]/r[1]")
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
  inspect(
    reopened_paragraph.plain_text,
    content="CJK 段落替换 · 保存后必须保留",
  )
  inspect(reopened.page_count() >= 2, content="true")
}

///|
test "multi-run paragraphs are reported as unsupported rather than silently rewritten" {
  let paragraphs : Array[@document.DocumentElement] = [
    @docx2html.paragraph([
      @docx2html.run([@docx2html.text("第一段")]),
      @docx2html.run([@docx2html.text("第二段")]),
    ]),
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
  inspect(paragraph.editable, content="false")
  let reason = match paragraph.unsupported_reason {
    Some(reason) => reason
    None => fail("expected an unsupported reason")
  }
  inspect(reason.contains("2 个 run"), content="true")
}
