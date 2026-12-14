///|
test "ui_basename keeps only the final unix or windows path component" {
  inspect(ui_basename("/tmp/demo.pptx"), content="demo.pptx")
  inspect(ui_basename("C:\\Users\\demo\\report.docx"), content="report.docx")
  inspect(ui_basename("plain.xlsx"), content="plain.xlsx")
}

///|
test "ui_truncate_chars counts characters, not UTF-8 bytes" {
  inspect(ui_truncate_chars("short", 8), content="short")
  inspect(ui_truncate_chars("abcdef", 3), content="abc…")
  inspect(ui_truncate_chars("一二三四", 2), content="一二…")
}
