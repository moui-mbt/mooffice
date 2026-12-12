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
test "zoom clamps to the M0 range" {
  inspect(@mowrite.clamp_zoom(0.1), content="0.5")
  inspect(@mowrite.clamp_zoom(9.0), content="2.5")
}
