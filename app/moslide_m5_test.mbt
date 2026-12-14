///|
fn m5_key(
  key : String,
  pressed : Bool,
  shift : Bool,
  control : Bool,
) -> @app.CanvasKeyInput {
  {
    key,
    code: key,
    pressed,
    repeat: false,
    shift,
    control,
    alt: false,
    meta: false,
  }
}

///|
fn m5_canvas_press(
  model : @app.Model,
  key : String,
  shift : Bool,
  control : Bool,
) -> @app.Model {
  @app.update(model, @app.CanvasKey(m5_key(key, true, shift, control)))
}

///|
fn m5_presentation_press(
  model : @app.Model,
  key : String,
  shift : Bool,
) -> @app.Model {
  @app.update(model, @app.PresentationKey(m5_key(key, true, shift, false)))
}

///|
fn m5_fullscreen_requests(
  controls : @services.WindowControlSource,
) -> Array[@services.WindowControlRequest] {
  controls.drain()
}

///|
test "M5 starts from first or current page and exits without dirty/undo" {
  let model = @app.Model::new()
  let entered = @app.update(model, @app.StartPresentation(true))
  let state = entered.presentation_state()
  inspect(state.active, content="true")
  inspect(state.start_slide, content="0")
  inspect(state.current_slide, content="0")
  inspect(entered.is_dirty(), content="false")
  inspect(entered.undo_length(), content="0")
  let exited = @app.update(entered, @app.ExitPresentation)
  inspect(exited.presentation_active(), content="false")
  inspect(exited.current_slide_title(), content="MoOffice M0")
  inspect(exited.is_dirty(), content="false")
  inspect(exited.undo_length(), content="0")

  let selected = @app.update(model, @app.SelectSlide(1))
  let clicked = click_shape(selected, 1, 3)
  inspect(clicked.selected_shape_id() == Some(3), content="true")
  let from_current = @app.update(clicked, @app.StartPresentation(false))
  let current_state = from_current.presentation_state()
  inspect(current_state.start_slide, content="1")
  inspect(current_state.current_slide, content="1")
  let back = @app.update(from_current, @app.ExitPresentation)
  inspect(back.current_slide_title(), content="M0 vertical spike")
  inspect(back.selected_shape_id() == Some(3), content="true")
  inspect(back.is_dirty(), content="false")
  inspect(back.undo_length(), content="0")
}

///|
test "M5 entry commits pending text without adding an undo record" {
  let selected = click_shape(@app.Model::new(), 1, 3)
  let editing = @app.update(selected, @app.StartTextEditSelected)
  let typed = @app.update(
    editing,
    @app.TextDraftChanged("演示前提交正文"),
  )
  let entered = @app.update(typed, @app.StartPresentation(false))
  inspect(entered.is_editing(), content="false")
  inspect(entered.is_dirty(), content="true")
  inspect(entered.undo_length(), content="0")
  let slide = match entered.current_slide() {
    Some(slide) => slide
    None => fail("slide disappeared after presentation entry")
  }
  inspect(
    shape_text(slide, 3).contains("演示前提交正文"),
    content="true",
  )
  let exited = @app.update(entered, @app.ExitPresentation)
  inspect(exited.is_dirty(), content="true")
  inspect(exited.undo_length(), content="0")
  inspect(exited.selected_shape_id() == Some(3), content="true")
}

///|
test "M5 F5 starts first and Shift F5 starts the selected page" {
  let selected = @app.update(@app.Model::new(), @app.SelectSlide(1))
  let first = m5_canvas_press(selected, "F5", false, false)
  inspect(first.presentation_active(), content="true")
  inspect(first.presentation_state().current_slide, content="0")
  let current = m5_canvas_press(selected, "F5", true, false)
  inspect(current.presentation_active(), content="true")
  inspect(current.presentation_state().current_slide, content="1")
  let escaped = m5_canvas_press(current, "Escape", false, false)
  inspect(escaped.presentation_active(), content="false")
  inspect(escaped.current_slide_title(), content="M0 vertical spike")
}

///|
test "M5 keyboard advances backs Home End B N and Esc" {
  let selected = @app.update(@app.Model::new(), @app.SelectSlide(1))
  let entered = @app.update(selected, @app.StartPresentation(false))
  let first = m5_presentation_press(entered, "Space", false)
  let first_state = first.presentation_state()
  inspect(first_state.running, content="true")
  inspect(first_state.running_cue, content="0")
  let first_done = @app.update(first, @app.PresentationTick(900.0))
  inspect(first_done.presentation_state().current_step, content="1")
  inspect(first_done.presentation_state().running, content="true")
  let completed = @app.update(first_done, @app.PresentationTick(400.0))
  inspect(completed.presentation_state().current_step, content="2")

  let back_step = m5_presentation_press(completed, "ArrowLeft", false)
  inspect(back_step.presentation_state().current_step, content="1")
  let back_zero = m5_presentation_press(back_step, "ArrowUp", false)
  inspect(back_zero.presentation_state().current_step, content="0")
  let previous = m5_presentation_press(back_zero, "PageUp", false)
  inspect(previous.presentation_state().transition_active, content="true")
  inspect(previous.presentation_state().transition_to_slide, content="0")
  let finalized = m5_presentation_press(previous, "ArrowLeft", false)
  inspect(finalized.presentation_state().current_slide, content="0")
  inspect(finalized.presentation_state().transition_active, content="false")

  let home = m5_presentation_press(completed, "Home", false)
  inspect(home.presentation_state().current_slide, content="0")
  inspect(home.presentation_state().current_step, content="0")
  let shift_home = m5_presentation_press(completed, "Home", true)
  inspect(shift_home.presentation_state().current_slide, content="0")
  inspect(shift_home.presentation_state().current_step, content="3")
  let end = m5_presentation_press(completed, "End", false)
  inspect(end.presentation_state().current_slide, content="4")
  inspect(end.presentation_state().current_step, content="0")
  let shift_end = m5_presentation_press(completed, "End", true)
  inspect(shift_end.presentation_state().current_slide, content="4")

  let black = m5_presentation_press(end, "b", false)
  inspect(black.presentation_state().black_screen, content="true")
  let restored = m5_presentation_press(black, "B", false)
  inspect(restored.presentation_state().black_screen, content="false")
  let notes = m5_presentation_press(end, "n", false)
  inspect(notes.presentation_state().notes_visible, content="true")
  let notes_off = m5_presentation_press(notes, "N", false)
  inspect(notes_off.presentation_state().notes_visible, content="false")
  let escaped = m5_presentation_press(end, "Escape", false)
  inspect(escaped.presentation_active(), content="false")
  inspect(escaped.current_slide_title(), content="M0 vertical spike")
}

///|
test "M5 notes text comes from the current slide and has an empty state" {
  let selected = @app.update(@app.Model::new(), @app.SelectSlide(1))
  let entered = @app.update(selected, @app.StartPresentation(false))
  inspect(
    entered.presentation_notes_text().contains("第二页备注"),
    content="true",
  )
  let page3 = @app.update(entered, @app.PresentationSeek(2, 0, 0.0))
  inspect(page3.presentation_notes_text(), content="")
}

///|
test "M5 presentation keys do not edit delete nudge or undo the document" {
  let selected = click_shape(@app.Model::new(), 1, 3)
  let before_frame = match selected.current_slide() {
    Some(slide) =>
      match shape_by_id(slide, 3) {
        Some(shape) => shape.frame
        None => fail("shape missing")
      }
    None => fail("slide missing")
  }
  let entered = @app.update(selected, @app.StartPresentation(false))
  let deleted = m5_canvas_press(entered, "Delete", false, false)
  let undone = m5_canvas_press(deleted, "z", false, true)
  let nudge = m5_canvas_press(undone, "ArrowRight", false, false)
  inspect(nudge.presentation_active(), content="true")
  inspect(nudge.is_dirty(), content="false")
  inspect(nudge.undo_length(), content="0")
  let shape = match nudge.current_slide() {
    Some(slide) =>
      match shape_by_id(slide, 3) {
        Some(shape) => shape
        None => fail("Delete must not remove the selected shape")
      }
    None => fail("slide missing")
  }
  inspect(
    shape.frame.x_emu == before_frame.x_emu &&
    shape.frame.y_emu == before_frame.y_emu,
    content="true",
  )
  let exited = m5_canvas_press(nudge, "Escape", false, false)
  inspect(exited.presentation_active(), content="false")
  inspect(exited.selected_shape_id() == Some(3), content="true")
  inspect(exited.is_dirty(), content="false")
  inspect(exited.undo_length(), content="0")
}

///|
test "M5 timer advances elapsed and resets on each presentation entry" {
  let entered = @app.update(@app.Model::new(), @app.StartPresentation(true))
  inspect(entered.presentation_state().elapsed_ms, content="0")
  let first = @app.update(entered, @app.PresentationTick(1234.0))
  inspect(first.presentation_state().elapsed_ms, content="1234")
  let second = @app.update(first, @app.PresentationTick(500.0))
  inspect(second.presentation_state().elapsed_ms, content="1734")
  let exited = @app.update(second, @app.ExitPresentation)
  let restarted = @app.update(exited, @app.StartPresentation(true))
  inspect(restarted.presentation_state().elapsed_ms, content="0")
}

///|
test "M5 native fullscreen is requested on entry toggled and restored" {
  let controls = @services.WindowControlSource::new()
  controls.set_capabilities(@services.WindowControlCapabilities::all())
  let model = @app.Model::new(window_controls=Some(controls))
  let entered = @app.update(model, @app.StartPresentation(true))
  inspect(entered.presentation_state().fullscreen_requested, content="true")
  let requested = m5_fullscreen_requests(controls)
  inspect(requested.length(), content="1")
  match requested[0] {
    @services.WindowControlRequest::SetFullscreen(value) =>
      inspect(value, content="true")
    _ => fail("entry should request native fullscreen")
  }
  let toggled = m5_presentation_press(entered, "F", false)
  inspect(toggled.presentation_state().fullscreen_requested, content="false")
  let toggle_requests = m5_fullscreen_requests(controls)
  inspect(toggle_requests.length(), content="1")
  match toggle_requests[0] {
    @services.WindowControlRequest::SetFullscreen(value) =>
      inspect(value, content="false")
    _ => fail("F should leave native fullscreen")
  }
  let exited = @app.update(entered, @app.ExitPresentation)
  let exit_requests = m5_fullscreen_requests(controls)
  inspect(exit_requests.length(), content="1")
  match exit_requests[0] {
    @services.WindowControlRequest::SetFullscreen(value) =>
      inspect(value, content="false")
    _ => fail("exit should restore windowed mode")
  }
  inspect(exited.presentation_state().fullscreen_requested, content="false")
}

///|
test "M5 presentation state does not affect static PDF export" {
  let bytes = @engine.demo_non_chart_bytes() catch {
    error => fail("demo failed: " + error.to_string())
  }
  let model = @app.Model::new(
    initial_path="non-chart.pptx",
    initial_bytes=Some(Bytes::from_array(bytes)),
  )
  let entered = @app.update(model, @app.StartPresentation(true))
  let ticked = @app.update(entered, @app.PresentationTick(5000.0))
  let payloads : Array[FixedArray[Byte]] = []
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (
    _path,
    payload,
  ) => {
    payloads.push(payload)
    Ok(())
  }
  let exported = @app.update_with_save(ticked, @app.ExportPdf, save)
  inspect(exported.presentation_active(), content="true")
  inspect(exported.pdf_pages_value(), content="2")
  inspect(exported.pdf_bytes_value() > 10000, content="true")
  inspect(payloads.length(), content="1")
  inspect(payloads[0].length() == exported.pdf_bytes_value(), content="true")
  inspect(exported.is_dirty(), content="false")
}
