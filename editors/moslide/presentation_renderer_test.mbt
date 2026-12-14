///|
fn pr_test_document() -> @engine.PptxDocument raise {
  @engine.PptxDocument::demo() catch {
    error => fail("demo presentation failed: " + error.to_string())
  }
}

///|
fn pr_commands(
  slides : Array[@engine.MoSlide],
  state : @moslide.MoPresentationState,
  frame : @core.Rect,
) -> Array[@core.DrawCommand] {
  let ctx = @views.PaintContext::new()
  @moslide.draw_presentation(ctx, slides, 9144000L, 6858000L, state, frame)
  @views.PaintContext::finish(ctx)
}

///|
fn pr_opacity_count(
  commands : Array[@core.DrawCommand],
  value : Double,
) -> Int32 {
  let mut count = 0
  for command in commands {
    match command {
      @core.DrawCommand::PushOpacity(opacity) =>
        if opacity == value {
          count = count + 1
        }
      _ => ()
    }
  }
  count
}

///|
test "presentation page rect letterboxes without stretching" {
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=500.0)
  let page = @moslide.presentation_page_rect(9144000L, 6858000L, frame)
  assert_true(page.size.width > 660.0)
  assert_true(page.size.width < 670.0)
  assert_true(page.size.height > 495.0)
  assert_true(page.size.height < 500.5)
  assert_true(page.origin.x > 160.0)
  assert_true(page.origin.y < 3.0)
}

///|
test "presentation mid-cue paints Fade FlyIn and Wipe without editor chrome" {
  let document = pr_test_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 1)
  let mid = @moslide.MoPresentationState::seek(start, slides, 1, 0, 0.5)
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=750.0)
  let commands = pr_commands(slides, mid, frame)
  inspect(renderer_text_count(commands, "M0 vertical spike"), content="1")
  inspect(renderer_text_count(commands, "打开 PPTX · "), content="1")
  inspect(renderer_text_count(commands, "打开演示"), content="0")
  inspect(renderer_text_count(commands, "撤销"), content="0")
  inspect(renderer_text_count(commands, "幻灯片"), content="0")
  inspect(pr_opacity_count(commands, 0.5) >= 1, content="true")
  let mut fly_transform = false
  let mut clips = 0
  for command in commands {
    match command {
      @core.DrawCommand::PushTransform(transform) =>
        if transform.tx > 0.0 {
          fly_transform = true
        }
      @core.DrawCommand::PushClip(_) => clips = clips + 1
      _ => ()
    }
  }
  inspect(fly_transform, content="true")
  inspect(clips >= 2, content="true")

  let hidden = pr_commands(slides, start, frame)
  inspect(renderer_text_count(hidden, "M0 vertical spike"), content="0")
  inspect(renderer_text_count(hidden, "打开 PPTX · "), content="0")
}

///|
test "presentation Wipe Fade and Push transitions paint both slides" {
  let document = pr_test_document()
  let slides = document.slides()
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=750.0)

  let start0 = @moslide.MoPresentationState::start(slides, 0)
  let done0 = @moslide.MoPresentationState::seek(start0, slides, 0, 3, 1.0)
  let wiping = @moslide.MoPresentationState::advance(done0, slides)
  let wipe_half = @moslide.MoPresentationState::tick(wiping, slides, 150.0)
  let wipe_commands = pr_commands(slides, wipe_half, frame)
  inspect(renderer_text_count(wipe_commands, "MoOffice M0"), content="1")
  inspect(renderer_text_count(wipe_commands, "M0 vertical spike"), content="1")
  let mut wipe_clipped = false
  for command in wipe_commands {
    match command {
      @core.DrawCommand::PushClip(rect) =>
        if rect.size.height < 750.0 {
          wipe_clipped = true
        }
      _ => ()
    }
  }
  inspect(wipe_clipped, content="true")

  let start1 = @moslide.MoPresentationState::start(slides, 1)
  let done1 = @moslide.MoPresentationState::seek(start1, slides, 1, 2, 1.0)
  let fading = @moslide.MoPresentationState::advance(done1, slides)
  let fade_half = @moslide.MoPresentationState::tick(fading, slides, 300.0)
  let fade_commands = pr_commands(slides, fade_half, frame)
  inspect(renderer_text_count(fade_commands, "M0 vertical spike"), content="1")
  inspect(
    renderer_text_count(fade_commands, "柱状图 · 月度对比"),
    content="1",
  )
  inspect(pr_opacity_count(fade_commands, 0.5), content="2")

  let pushing = @moslide.MoPresentationState::back(
    @moslide.MoPresentationState::seek(start1, slides, 1, 0, 0.0),
    slides,
  )
  let push_half = @moslide.MoPresentationState::tick(pushing, slides, 300.0)
  let push_commands = pr_commands(slides, push_half, frame)
  inspect(renderer_text_count(push_commands, "M0 vertical spike"), content="1")
  inspect(renderer_text_count(push_commands, "MoOffice M0"), content="1")
  let mut positive = false
  let mut negative = false
  for command in push_commands {
    match command {
      @core.DrawCommand::PushTransform(transform) =>
        if transform.tx > 0.0 {
          positive = true
        } else if transform.tx < 0.0 {
          negative = true
        }
      _ => ()
    }
  }
  inspect(positive, content="true")
  inspect(negative, content="true")
}

///|
test "presentation black screen paints no slide or notes content" {
  let document = pr_test_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 1)
  let mid = @moslide.MoPresentationState::seek(start, slides, 1, 0, 0.5)
  let black = @moslide.MoPresentationState::toggle_black_screen(mid)
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=750.0)
  let commands = pr_commands(slides, black, frame)
  inspect(renderer_text_count(commands, "M0 vertical spike"), content="0")
  inspect(renderer_text_count(commands, "打开 PPTX · "), content="0")
  inspect(commands.length() > 0, content="true")
}

///|
test "presentation delayed After Previous stays invisible until its delay" {
  let shape2 : @engine.MoShape = {
    ..test_shape(2, 0L, 0L, 2000000L, 2000000L, @engine.Rect),
    fill: @engine.Solid(@engine.MoColor::white()),
  }
  let shape3 : @engine.MoShape = {
    ..test_shape(3, 3000000L, 0L, 2000000L, 2000000L, @engine.Rect),
    fill: @engine.Solid(@engine.MoColor::black()),
  }
  let delayed : @engine.MoAnimation = {
    step: 1,
    target_shape_id: 3,
    effect: @engine.MoAnimEffect::Fade,
    start: @engine.MoAnimStart::AfterPrevious,
    duration_ms: 100,
    delay_ms: 200,
    paragraph: None,
    diagnostic: None,
  }
  let slide : @engine.MoSlide = {
    title: Some("Delay"),
    background: @engine.NoFill,
    shapes: [shape2, shape3],
    transition: None,
    notes: @engine.MoNotes::empty(),
    animations: [
      {
        step: 0,
        target_shape_id: 2,
        effect: @engine.MoAnimEffect::Fade,
        start: @engine.MoAnimStart::OnClick,
        duration_ms: 100,
        delay_ms: 0,
        paragraph: None,
        diagnostic: None,
      },
      delayed,
    ],
    animation_diagnostic: None,
  }
  let slides = [slide]
  let frame = @core.Rect::new(x=0.0, y=0.0, width=1000.0, height=750.0)
  let start = @moslide.MoPresentationState::start(slides, 0)
  let running = @moslide.MoPresentationState::advance(start, slides)
  let auto = @moslide.MoPresentationState::tick(running, slides, 100.0)
  let waiting = @moslide.MoPresentationState::tick(auto, slides, 150.0)
  let before_delay = pr_commands(slides, waiting, frame)
  inspect(pr_opacity_count(before_delay, 0.5), content="0")
  let visible = @moslide.MoPresentationState::tick(waiting, slides, 100.0)
  let after_delay = pr_commands(slides, visible, frame)
  inspect(pr_opacity_count(after_delay, 0.5) >= 1, content="true")
}
