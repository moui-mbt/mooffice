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

///|
test "ribbon tab selection changes only presentation state" {
  let model = Model::new()
  let before_revision = model.revision_value()
  let selected = update(model, SelectRibbonTab(2))
  inspect(selected.ui_ribbon_tab, content="2")
  inspect(selected.revision_value(), content=before_revision.to_string())
  inspect(selected.is_dirty(), content="false")
  inspect(selected.current_slide_title(), content="MoOffice M0")
}

///|
test "ribbon selected tab clamps out-of-range values" {
  inspect(
    ui_ribbon_selected_tab(update(Model::new(), SelectRibbonTab(-5))),
    content="0",
  )
  inspect(
    ui_ribbon_selected_tab(update(Model::new(), SelectRibbonTab(99))),
    content="3",
  )
}

///|
test "switching workspace resets ribbon tab and hover" {
  let model = update(Model::new(), SelectRibbonTab(3))
  let hovered = update(model, RibbonHover("slide-present-all", true))
  inspect(hovered.ui_ribbon_hover, content="slide-present-all")
  let switched = update(hovered, SwitchDocument(MoSheet))
  inspect(switched.ui_ribbon_tab, content="0")
  inspect(switched.ui_ribbon_hover, content="")
}

///|
test "ribbon hover leave clears the active command id" {
  let entered = update(Model::new(), RibbonHover("slide-home-save", true))
  inspect(entered.ui_ribbon_hover, content="slide-home-save")
  let left = update(entered, RibbonHover("slide-home-save", false))
  inspect(left.ui_ribbon_hover, content="")
}

///|
test "compact ribbon and details thresholds match the responsive contract" {
  inspect(ui_compact_ribbon(720.0), content="true")
  inspect(ui_compact_ribbon(899.0), content="true")
  inspect(ui_compact_ribbon(900.0), content="true")
  inspect(ui_compact_ribbon(1099.0), content="true")
  inspect(ui_compact_ribbon(1100.0), content="false")
  inspect(ui_details_height(720.0), content="84")
  inspect(ui_title_height(), content="40")
  inspect(ui_toolbar_height(1440.0), content="117")
  inspect(ui_status_height(), content="26")
}

///|
test "lucide icon overrides use absolute moves for every subpath" {
  let expected_moves : Array[(String, Int32)] = [
    ("upload", 3),
    ("download", 3),
    ("arrow-right", 2),
    ("pencil", 2),
    ("image", 3),
    ("line-chart", 2),
    ("compass", 2),
    ("move", 6),
    ("x", 2),
  ]
  inspect(ui_lucide_icon_overrides.length(), content="9")
  for pair in expected_moves {
    let (name, expected) = pair
    let path = match ui_lucide_icon_override(name) {
      Some(path) => path
      None => fail("missing icon override: " + name)
    }
    let mut moves = 0
    for ch in path.to_array() {
      assert_true(ch != 'm')
      if ch == 'M' {
        moves = moves + 1
      }
    }
    inspect(moves, content=expected.to_string())
  }
}
