///|
#cfg(target="native")
test "page fit, zoom, scroll, and paragraph hit testing use real layout coordinates" {
  let doc = @engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let page = match doc.page_at(0) {
    Some(page) => page
    None => fail("first page missing")
  }
  let viewport = @mowrite.WritePageViewport::new(900.0, 620.0)
  let scale = @mowrite.page_scale(page.width_pt, page.height_pt, viewport)
  let rect = @mowrite.page_rect(page.width_pt, page.height_pt, viewport)
  inspect(scale > 0.0, content="true")
  inspect(rect.size.width <= 900.0, content="true")
  inspect(rect.size.height <= 620.0, content="true")
  let zoomed = @mowrite.WritePageViewport::new(900.0, 620.0, zoom=2.0)
  let (content_width, _) = @mowrite.content_size(
    page.width_pt,
    page.height_pt,
    zoomed,
  )
  inspect(content_width > 900.0, content="true")
  let scrolled = @mowrite.WritePageViewport::new(
    900.0,
    620.0,
    scroll_x=150.0,
    zoom=2.0,
  )
  let (scroll_x, _) = @mowrite.clamp_scroll(
    page.width_pt,
    page.height_pt,
    scrolled,
  )
  inspect(scroll_x >= 0.0, content="true")

  let mut first : @engine.MoDocTextItem? = None
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Text(text) => {
        first = Some(text)
        break
      }
      _ => ()
    }
  }
  let first = match first {
    Some(text) => text
    None => fail("first text item missing")
  }
  let text_rect = @mowrite.text_rect(first, scale, rect.origin.x, rect.origin.y)
  let hit = @mowrite.hit_test_paragraph(
    page,
    viewport,
    text_rect.origin.x + 2.0,
    text_rect.origin.y + 2.0,
  )
  inspect(hit == first.paragraph_index, content="true")
}

///|
test "zoom clamps to the M1 range" {
  inspect(@mowrite.clamp_zoom(0.1), content="0.5")
  inspect(@mowrite.clamp_zoom(9.0), content="2.5")
}

///|
#cfg(target="native")
test "mixed-format paragraph stays as separate laid-out runs with per-run styles" {
  let doc = @engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let page = match doc.page_at(0) {
    Some(page) => page
    None => fail("first page missing")
  }
  let seen = [false, false, false]
  let mut bold_prefix = false
  let mut italic_prefix = false
  let mut underline_prefix = false
  let sizes = [0, 0, 0]
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Text(text) =>
        match (text.paragraph_index, text.run_index) {
          (Some(1), Some(run_index)) if run_index >= 0 && run_index < 3 => {
            seen[run_index.to_int()] = true
            sizes[run_index.to_int()] = text.size_pt.to_int()
            if run_index == 0 && text.text.has_prefix("粗体纪要") {
              bold_prefix = text.bold
            }
            if run_index == 1 && text.text.has_prefix("斜体说明") {
              italic_prefix = text.italic
            }
            if run_index == 2 && text.text.has_prefix("下划线强调") {
              underline_prefix = !text.bold && !text.italic
            }
          }
          _ => ()
        }
      _ => ()
    }
  }
  inspect(seen[0] && seen[1] && seen[2], content="true")
  inspect(bold_prefix, content="true")
  inspect(italic_prefix, content="true")
  inspect(underline_prefix, content="true")
  inspect(sizes[0], content="16")
  inspect(sizes[1], content="14")
  inspect(sizes[2], content="12")
}

///|
#cfg(target="native")
test "hit_test_text returns paragraph and run for every mixed run" {
  let doc = @engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let page = match doc.page_at(0) {
    Some(page) => page
    None => fail("first page missing")
  }
  let viewport = @mowrite.WritePageViewport::new(900.0, 620.0)
  let rect = @mowrite.page_rect(page.width_pt, page.height_pt, viewport)
  let scale = @mowrite.page_scale(page.width_pt, page.height_pt, viewport)
  let seen = [false, false, false]
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Text(text) =>
        match (text.paragraph_index, text.run_index) {
          (Some(1), Some(run_index)) if run_index >= 0 &&
            run_index < 3 &&
            (
              text.text.has_prefix("粗体纪要") ||
              text.text.has_prefix("斜体说明") ||
              text.text.has_prefix("下划线强调")
            ) => {
            let text_rect = @mowrite.text_rect(
              text,
              scale,
              rect.origin.x,
              rect.origin.y,
            )
            let hit = @mowrite.hit_test_text(
              page,
              viewport,
              text_rect.origin.x + 2.0,
              text_rect.origin.y + 2.0,
            )
            let hit_matches = match hit {
              Some(hit) =>
                hit.paragraph_index == 1 && hit.run_index == Some(run_index)
              None => false
            }
            inspect(hit_matches, content="true")
            seen[run_index.to_int()] = true
          }
          _ => ()
        }
      _ => ()
    }
  }
  inspect(seen[0] && seen[1] && seen[2], content="true")
}

///|
#cfg(target="native")
test "every demo page has real text and a selectable paragraph" {
  let doc = @engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  inspect(doc.page_count(), content="3")
  for page_index in 0..<doc.page_count() {
    let page = match doc.page_at(page_index) {
      Some(page) => page
      None => fail("page missing")
    }
    let viewport = @mowrite.WritePageViewport::new(900.0, 620.0)
    let rect = @mowrite.page_rect(page.width_pt, page.height_pt, viewport)
    let scale = @mowrite.page_scale(page.width_pt, page.height_pt, viewport)
    let mut hit_some = false
    for item in page.items {
      match item {
        @engine.MoDocPageItem::Text(text) =>
          match text.paragraph_index {
            Some(_) => {
              let text_rect = @mowrite.text_rect(
                text,
                scale,
                rect.origin.x,
                rect.origin.y,
              )
              if @mowrite.hit_test_paragraph(
                  page,
                  viewport,
                  text_rect.origin.x + 2.0,
                  text_rect.origin.y + 2.0,
                )
                is Some(_) {
                hit_some = true
              }
            }
            None => ()
          }
        _ => ()
      }
    }
    inspect(hit_some, content="true")
  }
}

///|
#cfg(target="native")
test "hit_test_cell selects the real page-three table cell" {
  let doc = @engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let page = match doc.page_at(2) {
    Some(page) => page
    None => fail("page three missing")
  }
  let viewport = @mowrite.WritePageViewport::new(900.0, 620.0)
  let rect = @mowrite.page_rect(page.width_pt, page.height_pt, viewport)
  let scale = @mowrite.page_scale(page.width_pt, page.height_pt, viewport)
  let mut target : @engine.MoDocTableCell? = None
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Table(table) =>
        if target is None && table.cells.length() > 0 {
          target = Some(table.cells[0])
        }
      _ => ()
    }
  }
  let cell = match target {
    Some(cell) => cell
    None => fail("table cell missing on page three")
  }
  let x = rect.origin.x + (cell.rect.x_pt + cell.rect.w_pt / 2.0) * scale
  let y = rect.origin.y + (cell.rect.y_pt + cell.rect.h_pt / 2.0) * scale
  let hit = match @mowrite.hit_test_cell(page, viewport, x, y) {
    Some(hit) => hit
    None => fail("cell hit missing")
  }
  inspect(hit.table_index, content="0")
  inspect(hit.row, content="0")
  inspect(hit.column, content="0")
}

///|
#cfg(target="native")
test "page model carries renderable PNG and JPEG image items" {
  let doc = @engine.MoDoc::demo() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let page = match doc.page_at(2) {
    Some(page) => page
    None => fail("page three missing")
  }
  let mut png = false
  let mut jpeg = false
  for item in page.items {
    match item {
      @engine.MoDocPageItem::Image(image) => {
        inspect(image.renderable, content="true")
        inspect(image.data.length() > 1000, content="true")
        inspect(image.w_pt > 0.0 && image.h_pt > 0.0, content="true")
        if image.mime == "image/png" {
          png = true
        }
        if image.mime == "image/jpeg" {
          jpeg = true
        }
      }
      _ => ()
    }
  }
  inspect(png, content="true")
  inspect(jpeg, content="true")
}
