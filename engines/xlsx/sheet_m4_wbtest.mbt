///|
fn m4_load_fixture() -> MoWorkbook raise {
  MoWorkbook::load_path("../../fixtures/mooffice-sheet-m4.xlsx") catch {
    error => fail("M4 fixture load failed: " + error.to_string())
  }
}

///|
fn m4_sheet_index(workbook : MoWorkbook, name : String) -> Int32 raise {
  for index, candidate in workbook.sheet_names() {
    if candidate == name {
      return index
    }
  }
  fail("sheet not found: " + name)
}

///|
fn m4_sheet(workbook : MoWorkbook, name : String) -> MoSheet raise {
  let index = m4_sheet_index(workbook, name)
  workbook.sheet_at(index) catch {
    error => fail("sheet read failed: " + error.to_string())
  }
}

///|
test "M4 fixture exposes merge validation comments and retains M3 state" {
  let workbook = m4_load_fixture()
  inspect(workbook.sheet_count(), content="5")
  let sheet = m4_sheet(workbook, "M4 合并验证批注")
  inspect(sheet.merged_cells.length(), content="1")
  inspect(sheet.merged_ranges.contains("A1:C1"), content="true")
  let merged = sheet.merged_cells[0]
  inspect(merged.address(), content="A1:C1")
  inspect(
    merged.origin_text is Some("MoOffice MoSheet M4 合并标题（CJK）"),
    content="true",
  )
  inspect(sheet.cell_is_covered(1, 2), content="true")
  inspect(sheet.merge_origin(1, 3).unwrap().ref_name(), content="A1")

  inspect(sheet.data_validations.length(), content="3")
  let status = sheet.validation_at(4, 2).unwrap()
  inspect(status.kind == DataValidationList, content="true")
  inspect(
    status.items == ["未开始", "进行中", "已完成"],
    content="true",
  )
  inspect(status.allow_blank, content="true")
  let owner_flag = sheet.validation_at(4, 4).unwrap()
  inspect(owner_flag.items == ["是", "否"], content="true")
  inspect(owner_flag.allow_blank, content="false")
  let unsupported = sheet.validation_at(4, 5).unwrap()
  inspect(unsupported.kind == DataValidationUnsupported, content="true")
  inspect(unsupported.has_diagnostic(), content="true")

  inspect(sheet.comments.length(), content="2")
  let east = sheet.comment_at(4, 1).unwrap()
  inspect(east.author, content="wzzc-dev")
  inspect(east.text.contains("下周复核库存"), content="true")
  let c4 = sheet.comment_at(4, 3).unwrap()
  inspect(c4.author, content="reviewer")
  inspect(c4.text.contains("round-trip"), content="true")

  let m3 = m4_sheet(workbook, "M3 图表与条件格式")
  inspect(m3.chart_count(), content="3")
  inspect(m3.conditional_format_count(), content="4")
  inspect(m3.freeze_rows(), content="1")
  inspect(m3.freeze_cols(), content="1")
}

///|
test "M4 merge validation and comment DTOs round-trip through XLSX bytes" {
  let workbook = m4_load_fixture()
  let index = m4_sheet_index(workbook, "M4 合并验证批注")
  workbook.unmerge_range(index, 1, 1, 1, 3) catch {
    error => fail("unmerge failed: " + error.to_string())
  }
  workbook.set_cell(index, 11, 1, "合并标题 CJK") catch {
    error => fail("merge origin setup failed: " + error.to_string())
  }
  workbook.merge_range(index, 11, 1, 11, 3) catch {
    error => fail("merge failed: " + error.to_string())
  }
  workbook.apply_list_validation(
    index,
    7,
    5,
    8,
    5,
    ["甲", "乙", "丙"],
    false,
  ) catch {
    error => fail("validation apply failed: " + error.to_string())
  }
  workbook.add_cell_comment(index, 7, 5, "", "首条批注\n保留换行") catch {
    error => fail("comment add failed: " + error.to_string())
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let sheet = m4_sheet(reopened, "M4 合并验证批注")
  inspect(sheet.merged_cells.length(), content="1")
  inspect(sheet.merged_cells[0].address(), content="A11:C11")
  inspect(
    sheet.merged_cells[0].origin_text == Some("合并标题 CJK"),
    content="true",
  )
  let validation = sheet.validation_at(7, 5).unwrap()
  inspect(validation.items == ["甲", "乙", "丙"], content="true")
  inspect(validation.allow_blank, content="false")
  let comment = sheet.comment_at(7, 5).unwrap()
  inspect(comment.author, content="wzzc-dev")
  inspect(comment.text.contains("保留换行"), content="true")
  inspect(sheet.comments.length(), content="3")
}

///|
test "M4 merge rejects single cell conflict partial unmerge and covered data" {
  let workbook = m4_load_fixture()
  let index = m4_sheet_index(workbook, "M4 合并验证批注")
  let single : Result[Unit, String] = Ok(
    workbook.merge_range(index, 2, 2, 2, 2),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(single is Err(_), content="true")
  let conflict : Result[Unit, String] = Ok(
    workbook.merge_range(index, 1, 2, 1, 4),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(
    match conflict {
      Err(message) => message.contains("A1:C1")
      Ok(_) => false
    },
    content="true",
  )
  let nonempty : Result[Unit, String] = Ok(
    workbook.merge_range(index, 3, 1, 3, 3),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(
    match nonempty {
      Err(message) => message.contains("请先清空")
      Ok(_) => false
    },
    content="true",
  )
  let partial : Result[Unit, String] = Ok(
    workbook.unmerge_range(index, 1, 2, 1, 2),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(partial is Err(_), content="true")

  workbook.merge_range(index, 13, 2, 14, 3) catch {
    error => fail("empty merge failed: " + error.to_string())
  }
  workbook.set_cell(index, 14, 3, "隐藏内容") catch {
    error => fail("covered setup failed: " + error.to_string())
  }
  let hidden : Result[Unit, String] = Ok(
    workbook.unmerge_range(index, 13, 2, 14, 3),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(hidden is Err(_), content="true")
}

///|
test "M4 merge coexists with M3 chart CF and freeze round-trip" {
  let workbook = m4_load_fixture()
  let index = m4_sheet_index(workbook, "M3 图表与条件格式")
  let before = m4_sheet(workbook, "M3 图表与条件格式")
  let anchors : Array[String] = []
  for chart in before.charts {
    anchors.push(chart.anchor_ref())
  }
  workbook.set_cell(index, 20, 1, "M3 合并共存") catch {
    error => fail("merge origin setup failed: " + error.to_string())
  }
  workbook.merge_range(index, 20, 1, 20, 3) catch {
    error => fail("merge failed: " + error.to_string())
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let sheet = m4_sheet(reopened, "M3 图表与条件格式")
  inspect(sheet.merged_cells.length(), content="1")
  inspect(sheet.merged_cells[0].address(), content="A20:C20")
  inspect(
    sheet.merged_cells[0].origin_text == Some("M3 合并共存"),
    content="true",
  )
  inspect(sheet.chart_count(), content="3")
  inspect(sheet.conditional_format_count(), content="4")
  inspect(sheet.freeze_rows(), content="1")
  inspect(sheet.freeze_cols(), content="1")
  for chart_index, chart in sheet.charts {
    inspect(chart.anchor_ref(), content=anchors[chart_index])
  }
}

///|
test "M4 merge over chart anchor keeps chart CF freeze and reopens" {
  let workbook = m4_load_fixture()
  let index = m4_sheet_index(workbook, "M3 图表与条件格式")
  let before = m4_sheet(workbook, "M3 图表与条件格式")
  let anchors : Array[String] = []
  for chart in before.charts {
    anchors.push(chart.anchor_ref())
  }
  // E2 is the Col chart anchor. The rectangle is otherwise empty, so a real
  // merge can overlap the drawing without relocating or dropping it.
  workbook.merge_range(index, 2, 5, 2, 7) catch {
    error => fail("anchor-overlap merge failed: " + error.to_string())
  }
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let sheet = m4_sheet(reopened, "M3 图表与条件格式")
  inspect(sheet.merged_cells.length(), content="1")
  inspect(sheet.merged_cells[0].address(), content="E2:G2")
  inspect(sheet.chart_count(), content="3")
  for chart_index, chart in sheet.charts {
    inspect(chart.anchor_ref(), content=anchors[chart_index])
  }
  inspect(sheet.conditional_format_count(), content="4")
  inspect(sheet.freeze_rows(), content="1")
  inspect(sheet.freeze_cols(), content="1")
}

///|
test "M4 merge preserves comment in covered cell through unmerge" {
  let workbook = m4_load_fixture()
  let index = m4_sheet_index(workbook, "M4 合并验证批注")
  workbook.add_cell_comment(index, 8, 8, "reviewer", "covered comment") catch {
    error => fail("comment add failed: " + error.to_string())
  }
  workbook.merge_range(index, 8, 7, 8, 9) catch {
    error => fail("merge over comment failed: " + error.to_string())
  }
  let merged = m4_sheet(workbook, "M4 合并验证批注")
  inspect(merged.comment_at(8, 8).unwrap().text, content="covered comment")
  inspect(merged.cell_is_covered(8, 8), content="true")
  let bytes = workbook.save() catch {
    error => fail("save failed: " + error.to_string())
  }
  let reopened = MoWorkbook::load(bytes) catch {
    error => fail("reopen failed: " + error.to_string())
  }
  let sheet = m4_sheet(reopened, "M4 合并验证批注")
  inspect(sheet.comment_at(8, 8).unwrap().text, content="covered comment")
  workbook.unmerge_range(index, 8, 7, 8, 9) catch {
    error => fail("unmerge failed: " + error.to_string())
  }
  let unmerged = m4_sheet(workbook, "M4 合并验证批注")
  inspect(unmerged.comment_at(8, 8).unwrap().text, content="covered comment")
  inspect(unmerged.cell_is_covered(8, 8), content="false")
}

///|
test "M4 clear list validation only targets requested range and preserves others" {
  let workbook = m4_load_fixture()
  let index = m4_sheet_index(workbook, "M4 合并验证批注")
  workbook.clear_list_validations(index, 4, 4, 4, 4) catch {
    error => fail("clear failed: " + error.to_string())
  }
  let sheet = workbook.sheet_at(index) catch {
    error => fail("sheet failed: " + error.to_string())
  }
  inspect(sheet.validation_at(4, 4) is None, content="true")
  let remaining_d = sheet.validation_at(5, 4).unwrap()
  inspect(remaining_d.items == ["是", "否"], content="true")
  let b = sheet.validation_at(4, 2).unwrap()
  inspect(b.items == ["未开始", "进行中", "已完成"], content="true")
  inspect(
    sheet.validation_at(4, 5).unwrap().kind == DataValidationUnsupported,
    content="true",
  )

  let duplicate : Result[Unit, String] = Ok(
    workbook.apply_list_validation(index, 7, 5, 7, 5, ["甲", "甲"], true),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(duplicate is Err(_), content="true")
  let empty : Result[Unit, String] = Ok(
    workbook.apply_list_validation(index, 7, 5, 7, 5, [], true),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(empty is Err(_), content="true")
}

///|
test "M4 inline parser distinguishes quoted inline lists from ranges" {
  let inline = m4_parse_inline_items("\"甲,乙,丙\"")
  inspect(inline is Some(_), content="true")
  let range = m4_parse_inline_items("'M4 合并验证批注'!$A$1:$A$3")
  inspect(range is None, content="true")
  let duplicate = m4_parse_inline_items("\"A,A,B\"")
  match duplicate {
    Some((items, diagnostic)) => {
      inspect(items == ["A", "A", "B"], content="true")
      inspect(diagnostic is Some(_), content="true")
    }
    None => fail("quoted duplicate inline list did not parse")
  }
}

///|
test "M4 comments add edit delete covered origin and damaged diagnostic" {
  let workbook = m4_load_fixture()
  let index = m4_sheet_index(workbook, "M4 合并验证批注")
  let empty : Result[Unit, String] = Ok(
    workbook.add_cell_comment(index, 7, 5, "", "   "),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(empty is Err(_), content="true")
  workbook.add_cell_comment(index, 7, 5, "", "第一条") catch {
    error => fail("comment add failed: " + error.to_string())
  }
  let duplicate : Result[Unit, String] = Ok(
    workbook.add_cell_comment(index, 7, 5, "", "重复"),
  ) catch {
    error => Err(error.to_string())
  }
  inspect(duplicate is Err(_), content="true")
  workbook.replace_cell_comment(index, 7, 5, "reviewer", "已编辑") catch {
    error => fail("comment replace failed: " + error.to_string())
  }
  let sheet = workbook.sheet_at(index) catch {
    error => fail("sheet failed: " + error.to_string())
  }
  let edited = sheet.comment_at(7, 5).unwrap()
  inspect(edited.author, content="reviewer")
  inspect(edited.text, content="已编辑")
  workbook.delete_cell_comment(index, 7, 5) catch {
    error => fail("comment delete failed: " + error.to_string())
  }
  let after_delete = workbook.sheet_at(index) catch {
    error => fail("sheet failed: " + error.to_string())
  }
  inspect(after_delete.comment_at(7, 5) is None, content="true")

  workbook.add_cell_comment(index, 1, 2, "", "covered origin") catch {
    error => fail("covered comment add failed: " + error.to_string())
  }
  let covered = workbook.sheet_at(index) catch {
    error => fail("sheet failed: " + error.to_string())
  }
  inspect(covered.comment_at(1, 1).unwrap().text, content="covered origin")
  workbook.delete_cell_comment(index, 1, 3) catch {
    error => fail("covered comment delete failed: " + error.to_string())
  }
  let damaged = m4_comment_dto("not-a-cell", "author", "text", None, None)
  inspect(damaged.has_diagnostic(), content="true")
  inspect(damaged.cell_ref, content="not-a-cell")
}
