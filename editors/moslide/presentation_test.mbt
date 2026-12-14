///|
fn ptest_document() -> @engine.PptxDocument raise {
  @engine.PptxDocument::demo() catch {
    error => fail("demo presentation failed: " + error.to_string())
  }
}

///|
test "presentation cue order groups On Click With Previous and After Previous" {
  let document = ptest_document()
  let slide = document.slide_at(1) catch { error => fail(error.to_string()) }
  inspect(slide.animations.length(), content="4")
  let cues = @moslide.presentation_cues(slide)
  inspect(cues.length(), content="2")
  inspect(cues[0].start is @engine.OnClick, content="true")
  inspect(cues[0].animations.length(), content="3")
  inspect(cues[0].animations[0].target_shape_id, content="2")
  inspect(cues[0].animations[0].start is @engine.OnClick, content="true")
  inspect(cues[0].animations[1].start is @engine.WithPrevious, content="true")
  inspect(cues[1].start is @engine.AfterPrevious, content="true")
  inspect(cues[1].animations.length(), content="1")
  inspect(cues[1].animations[0].target_shape_id, content="5")
  inspect(cues[0].duration_ms, content="800")
}

///|
test "presentation ticks progress entrance cues and auto-start After Previous" {
  let document = ptest_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 1)
  inspect(start.active, content="true")
  inspect(start.current_slide, content="1")
  inspect(start.current_step, content="0")
  inspect(start.step_count, content="2")
  inspect(start.running, content="false")
  let ticking = @moslide.MoPresentationState::tick(start, slides, 100.0)
  inspect(ticking.elapsed_ms, content="100")
  inspect(ticking.running, content="false")
  let first = @moslide.MoPresentationState::advance(ticking, slides)
  inspect(first.running, content="true")
  inspect(first.running_cue, content="0")
  inspect(first.step_target, content="2")
  inspect(first.step_effect is @engine.MoAnimEffect::Fade, content="true")
  let half = @moslide.MoPresentationState::tick(first, slides, 400.0)
  inspect(half.running, content="true")
  inspect(half.step_progress, content="0.5")
  let complete = @moslide.MoPresentationState::tick(half, slides, 400.0)
  inspect(complete.running, content="true")
  inspect(complete.current_step, content="1")
  inspect(complete.running_cue, content="1")
  inspect(complete.step_target, content="5")
  inspect(complete.auto_cue, content="-1")
  let completed = @moslide.MoPresentationState::tick(complete, slides, 300.0)
  inspect(completed.running, content="false")
  inspect(completed.current_step, content="2")
  inspect(completed.auto_cue, content="-1")
}

///|
test "presentation After Previous honors the typed delay before its effect" {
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
    shapes: [],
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
  let start = @moslide.MoPresentationState::start(slides, 0)
  let first = @moslide.MoPresentationState::advance(start, slides)
  let after_first = @moslide.MoPresentationState::tick(first, slides, 100.0)
  inspect(after_first.running, content="true")
  inspect(after_first.running_cue, content="1")
  inspect(after_first.elapsed_ms, content="100")
  let waiting = @moslide.MoPresentationState::tick(after_first, slides, 150.0)
  inspect(waiting.running, content="true")
  let effect_started = @moslide.MoPresentationState::tick(waiting, slides, 50.0)
  inspect(effect_started.elapsed_ms, content="300")
  let halfway = @moslide.MoPresentationState::tick(effect_started, slides, 50.0)
  inspect(halfway.running, content="true")
}

///|
test "presentation back walks steps before crossing to the previous slide" {
  let document = ptest_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 1)
  let done = @moslide.MoPresentationState::seek(start, slides, 1, 2, 1.0)
  inspect(done.current_step, content="2")
  let one_back = @moslide.MoPresentationState::back(done, slides)
  inspect(one_back.current_step, content="1")
  inspect(one_back.current_slide, content="1")
  let zero = @moslide.MoPresentationState::back(one_back, slides)
  inspect(zero.current_step, content="0")
  let previous = @moslide.MoPresentationState::back(zero, slides)
  inspect(previous.transition_active, content="true")
  inspect(previous.transition_to_slide, content="0")
  inspect(
    previous.transition_kind is @engine.MoTransitionKind::Push,
    content="true",
  )
  inspect(previous.transition_to_completed, content="true")
  let finished = @moslide.MoPresentationState::tick(previous, slides, 600.0)
  inspect(finished.current_slide, content="0")
  inspect(finished.current_step, content="3")
  inspect(finished.transition_active, content="false")
}

///|
test "presentation Fade Push and Wipe transitions use typed direction and durations" {
  let document = ptest_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 0)
  let slide0_done = @moslide.MoPresentationState::seek(start, slides, 0, 3, 1.0)
  let to_slide1 = @moslide.MoPresentationState::advance(slide0_done, slides)
  inspect(to_slide1.transition_active, content="true")
  inspect(
    to_slide1.transition_kind is @engine.MoTransitionKind::Wipe,
    content="true",
  )
  inspect(to_slide1.transition_direction is Some(@engine.Up), content="true")
  inspect(to_slide1.transition_duration_ms, content="300")
  let wipe_half = @moslide.MoPresentationState::tick(to_slide1, slides, 150.0)
  inspect(wipe_half.transition_progress, content="0.5")
  let slide1 = @moslide.MoPresentationState::tick(wipe_half, slides, 150.0)
  inspect(slide1.current_slide, content="1")
  inspect(slide1.transition_active, content="false")
  let idle_after_transition = @moslide.MoPresentationState::tick(
    slide1, slides, 100.0,
  )
  inspect(idle_after_transition.running, content="false")
  let first_entrance = @moslide.MoPresentationState::advance(
    idle_after_transition, slides,
  )
  inspect(first_entrance.running, content="true")
  inspect(first_entrance.running_cue, content="0")

  let slide1_done = @moslide.MoPresentationState::seek(
    slide1, slides, 1, 2, 1.0,
  )
  let to_slide2 = @moslide.MoPresentationState::advance(slide1_done, slides)
  inspect(
    to_slide2.transition_kind is @engine.MoTransitionKind::Fade,
    content="true",
  )
  inspect(to_slide2.transition_duration_ms, content="600")
  let slide2 = @moslide.MoPresentationState::tick(to_slide2, slides, 600.0)
  inspect(slide2.current_slide, content="2")
  inspect(slide2.transition_active, content="false")
  inspect(slide2.current_step, content="0")
}

///|
test "presentation rapid key finalizes one transition before starting the next" {
  let document = ptest_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 0)
  let done = @moslide.MoPresentationState::seek(start, slides, 0, 3, 1.0)
  let transition = @moslide.MoPresentationState::advance(done, slides)
  let halfway = @moslide.MoPresentationState::tick(transition, slides, 150.0)
  inspect(halfway.transition_active, content="true")
  let finalized = @moslide.MoPresentationState::advance(halfway, slides)
  inspect(finalized.transition_active, content="false")
  inspect(finalized.current_slide, content="1")
  inspect(finalized.current_step, content="0")
  let next_cue = @moslide.MoPresentationState::advance(finalized, slides)
  inspect(next_cue.running, content="true")
  inspect(next_cue.current_slide, content="1")
  inspect(next_cue.running_cue, content="0")
}

///|
test "presentation seek exposes a precise mid-cue progress for evidence" {
  let document = ptest_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 1)
  let ticking = @moslide.MoPresentationState::tick(start, slides, 65000.0)
  let mid = @moslide.MoPresentationState::seek(ticking, slides, 1, 0, 0.5)
  inspect(mid.active, content="true")
  inspect(mid.current_slide, content="1")
  inspect(mid.current_step, content="0")
  inspect(mid.running, content="true")
  inspect(mid.running_cue, content="0")
  inspect(mid.step_progress, content="0.5")
  inspect(mid.elapsed_ms, content="65000")
  inspect(mid.running_start_ms, content="64600")
  inspect(mid.step_target, content="2")
}

///|
test "presentation Home End black notes and empty deck are bounded" {
  let document = ptest_document()
  let slides = document.slides()
  let start = @moslide.MoPresentationState::start(slides, 1)
  let last = @moslide.MoPresentationState::jump(start, slides, 99, false)
  inspect(last.current_slide, content="4")
  let first = @moslide.MoPresentationState::jump(last, slides, -5, false)
  inspect(first.current_slide, content="0")
  let final_step = @moslide.MoPresentationState::jump(first, slides, 1, true)
  inspect(final_step.current_step, content="2")
  inspect(final_step.step_progress, content="1")
  let black = @moslide.MoPresentationState::toggle_black_screen(first)
  inspect(black.black_screen, content="true")
  let restored = @moslide.MoPresentationState::toggle_black_screen(black)
  inspect(restored.black_screen, content="false")
  let notes = @moslide.MoPresentationState::toggle_notes(first)
  inspect(notes.notes_visible, content="true")

  let empty = @moslide.MoPresentationState::start([], 0)
  inspect(empty.active, content="true")
  match empty.diagnostic {
    Some(message) => inspect(message.contains("演示为空"), content="true")
    None => fail("empty deck should carry a readable diagnostic")
  }
  let advanced = @moslide.MoPresentationState::advance(empty, [])
  inspect(advanced.active, content="true")
  let backed = @moslide.MoPresentationState::back(empty, [])
  inspect(backed.active, content="true")
  let ticked = @moslide.MoPresentationState::tick(empty, [], 100.0)
  inspect(ticked.elapsed_ms, content="100")
}

///|
test "presentation unsupported animation keeps the step and records a diagnostic" {
  let slide : @engine.MoSlide = {
    title: Some("Unsupported"),
    background: @engine.NoFill,
    shapes: [],
    transition: None,
    notes: @engine.MoNotes::empty(),
    animations: [
      {
        step: 0,
        target_shape_id: 2,
        effect: @engine.MoAnimEffect::Unsupported("spin"),
        start: @engine.MoAnimStart::OnClick,
        duration_ms: 0,
        delay_ms: 0,
        paragraph: None,
        diagnostic: Some("未识别动画：spin"),
      },
    ],
    animation_diagnostic: Some("未识别动画：spin（原 XML 已保留）"),
  }
  let state = @moslide.MoPresentationState::start([slide], 0)
  inspect(state.step_count, content="1")
  match state.diagnostic {
    Some(message) => inspect(message.contains("spin"), content="true")
    None => fail("unsupported animation should be diagnosed")
  }
  let running = @moslide.MoPresentationState::advance(state, [slide])
  inspect(running.running, content="true")
  inspect(
    running.step_effect is @engine.MoAnimEffect::Unsupported(_),
    content="true",
  )
}
