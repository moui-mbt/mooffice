///|
/// MoSlide M5 presentation glue. The editor state machine lives in
/// `editors/moslide/presentation.mbt`; this file only maps public messages,
/// window controls, and app views onto that DTO-only state.

///|
fn m5_slides(model : Model) -> Array[@engine.MoSlide] {
  match model.document {
    Some(document) => document.slides()
    None => []
  }
}

///|
fn Model::start_presentation(self : Model, from_start : Bool) -> Model {
  if self.kind != MoSlide {
    return invalid_state(
      self, "演示模式仅在 MoSlide 可用", "presentation is only available for MoSlide",
    )
  }
  let undo_before = self.undo.copy()
  let redo_before = self.redo.copy()
  let committed_raw = self.commit_pending_edits()
  if committed_raw.has_pending_edit() {
    return committed_raw
  }
  // Entering presentation may flush pending text, but presentation is not a
  // document edit: do not leave an extra undo record or discard redo history.
  let committed = {
    ..committed_raw,
    undo: undo_before,
    redo: redo_before,
    selected_run: self.selected_run,
    selected_table_cell: self.selected_table_cell,
  }
  let slides = m5_slides(committed)
  let target = if from_start { 0 } else { committed.selected }
  let mut state = @renderer.MoPresentationState::start(slides, target)
  let mut fullscreen_requested = false
  match committed.window_controls {
    Some(controls) =>
      if controls.can_toggle_fullscreen() {
        controls.set_fullscreen(true)
        fullscreen_requested = true
      }
    None => ()
  }
  state = state.set_fullscreen_requested(fullscreen_requested)
  {
    ..committed,
    presentation: state,
    presentation_return_slide: committed.selected,
    presentation_return_shape: committed.selected_shape_id,
    status: if slides.length() == 0 {
      "演示为空：没有幻灯片"
    } else {
      "进入演示：第 " +
      (state.current_slide + 1).to_string() +
      "/" +
      slides.length().to_string() +
      " 页"
    },
    error: None,
  }
}

///|
fn Model::exit_presentation(self : Model) -> Model {
  if !self.presentation.active {
    return self
  }
  if self.presentation.fullscreen_requested {
    match self.window_controls {
      Some(controls) =>
        if controls.can_toggle_fullscreen() {
          controls.set_fullscreen(false)
        }
      None => ()
    }
  }
  let return_slide = if self.presentation_return_slide < 0 {
    0
  } else if self.presentation_return_slide >= document_slide_count(self) {
    (document_slide_count(self) - 1).max(0)
  } else {
    self.presentation_return_slide
  }
  {
    ..self,
    selected: return_slide,
    selected_shape_id: self.presentation_return_shape,
    thumbnail_revision: self.thumbnail_revision,
    presentation: @renderer.MoPresentationState::idle(),
    presentation_return_slide: return_slide,
    presentation_return_shape: self.presentation_return_shape,
    status: "已退出演示，回到进入前页面",
    error: None,
  }
}

///|
fn Model::presentation_tick(self : Model, delta_ms : Double) -> Model {
  if !self.presentation.active {
    return self
  }
  { ..self, presentation: self.presentation.tick(m5_slides(self), delta_ms), }
}

///|
fn Model::presentation_advance(self : Model) -> Model {
  if !self.presentation.active {
    return self
  }
  { ..self, presentation: self.presentation.advance(m5_slides(self)), }
}

///|
fn Model::presentation_backward(self : Model) -> Model {
  if !self.presentation.active {
    return self
  }
  { ..self, presentation: self.presentation.back(m5_slides(self)), }
}

///|
fn Model::presentation_home(self : Model, final_step : Bool) -> Model {
  if !self.presentation.active {
    return self
  }
  {
    ..self,
    presentation: self.presentation.jump(m5_slides(self), 0, final_step),
  }
}

///|
fn Model::presentation_end(self : Model, final_step : Bool) -> Model {
  if !self.presentation.active {
    return self
  }
  let slides = m5_slides(self)
  let last = (slides.length() - 1).max(0)
  { ..self, presentation: self.presentation.jump(slides, last, final_step), }
}

///|
fn Model::presentation_toggle_black(self : Model) -> Model {
  { ..self, presentation: self.presentation.toggle_black_screen(), }
}

///|
fn Model::presentation_toggle_notes(self : Model) -> Model {
  { ..self, presentation: self.presentation.toggle_notes(), }
}

///|
fn Model::presentation_toggle_fullscreen(self : Model) -> Model {
  if !self.presentation.active {
    return self
  }
  match self.window_controls {
    Some(controls) =>
      if controls.can_toggle_fullscreen() {
        let requested = !self.presentation.fullscreen_requested
        controls.set_fullscreen(requested)
        {
          ..self,
          presentation: self.presentation.set_fullscreen_requested(requested),
          status: if requested {
            "已请求原生全屏"
          } else {
            "已退出原生全屏，保持窗口内演示"
          },
        }
      } else {
        {
          ..self,
          presentation: {
            ..self.presentation,
            diagnostic: Some(
              "窗口内演示：当前宿主没有原生全屏 API",
            ),
          },
          status: "窗口内演示：原生全屏不可用",
        }
      }
    None =>
      {
        ..self,
        presentation: {
          ..self.presentation,
          diagnostic: Some(
            "窗口内演示：当前宿主没有原生全屏 API",
          ),
        },
        status: "窗口内演示：原生全屏不可用",
      }
  }
}

///|
fn Model::presentation_seek(
  self : Model,
  slide : Int32,
  step : Int32,
  progress : Double,
) -> Model {
  if !self.presentation.active {
    return self
  }
  {
    ..self,
    presentation: self.presentation.seek(m5_slides(self), slide, step, progress),
  }
}

///|
fn Model::presentation_keyboard(self : Model, key : CanvasKeyInput) -> Model {
  if !self.presentation.active || !key.pressed {
    return self
  }
  if key.control || key.meta || key.alt {
    return self
  }
  match key.key {
    "Escape" => self.exit_presentation()
    " " | "Space" | "Spacebar" | "ArrowRight" | "ArrowDown" | "PageDown" =>
      self.presentation_advance()
    "ArrowLeft" | "ArrowUp" | "PageUp" => self.presentation_backward()
    "Home" => self.presentation_home(key.shift)
    "End" => self.presentation_end(key.shift)
    "b" | "B" => self.presentation_toggle_black()
    "n" | "N" => self.presentation_toggle_notes()
    "f" | "F" => self.presentation_toggle_fullscreen()
    _ => self
  }
}

///|
fn presentation_key_message(event : @core.KeyboardEvent) -> Msg {
  PresentationKey({
    key: event.key,
    code: event.code,
    pressed: event.pressed,
    repeat: event.repeat,
    shift: event.modifiers.shift,
    control: event.modifiers.control,
    alt: event.modifiers.alt,
    meta: event.modifiers.meta,
  })
}

///|
fn presentation_subscriptions(
  model : Model,
  timer : @services.TimerSource?,
) -> @core.Subscription[Msg] {
  if !model.presentation_active() {
    return @core.Subscription::none()
  }
  match timer {
    Some(source) =>
      source.subscription(
        interval_ms=16.0,
        key="mooffice:presentation-tick",
        label="MoSlide presentation animation clock",
        map=frame => PresentationTick(frame.delta_ms),
      )
    None => @core.Subscription::none()
  }
}

///|
fn slide_global_key_message(event : @core.KeyboardEvent) -> Msg {
  if event.pressed && event.key == "F5" {
    StartPresentation(!event.modifiers.shift)
  } else {
    // Keep editor shortcuts on the established canvas path when the canvas
    // owns focus. Unknown root keys are intentionally ignored.
    PresentationKey({
      key: event.key,
      code: event.code,
      pressed: false,
      repeat: event.repeat,
      shift: event.modifiers.shift,
      control: event.modifiers.control,
      alt: event.modifiers.alt,
      meta: event.modifiers.meta,
    })
  }
}

///|
pub fn Model::presentation_state(self : Model) -> @renderer.MoPresentationState {
  self.presentation
}

///|
pub fn Model::presentation_active(self : Model) -> Bool {
  self.presentation.active
}

///|
pub fn Model::presentation_notes_text(self : Model) -> String {
  m5_current_notes(self)
}

///|
fn m5_elapsed_label(milliseconds : Double) -> String {
  let total = if milliseconds < 0.0 {
    0
  } else {
    (milliseconds / 1000.0).to_int()
  }
  let hours = total / 3600
  let minutes = total % 3600 / 60
  let seconds = total % 60
  if hours > 0 {
    hours.to_string() +
    ":" +
    (if minutes < 10 { "0" } else { "" }) +
    minutes.to_string() +
    ":" +
    (if seconds < 10 { "0" } else { "" }) +
    seconds.to_string()
  } else {
    (if minutes < 10 { "0" } else { "" }) +
    minutes.to_string() +
    ":" +
    (if seconds < 10 { "0" } else { "" }) +
    seconds.to_string()
  }
}

///|
fn m5_step_label(state : @renderer.MoPresentationState) -> String {
  let current = if state.running {
    state.running_cue + 1
  } else {
    state.current_step
  }
  current.to_string() + "/" + state.step_count.to_string()
}

///|
fn m5_fullscreen_available(model : Model) -> Bool {
  match model.window_controls {
    Some(controls) => controls.can_toggle_fullscreen()
    None => false
  }
}

///|
fn m5_fullscreen_label(model : Model) -> String {
  if !m5_fullscreen_available(model) {
    "窗口内演示"
  } else if model.presentation.fullscreen_requested {
    "原生全屏"
  } else {
    "窗口内演示 · F 全屏"
  }
}

///|
fn m5_current_notes(model : Model) -> String {
  let slides = m5_slides(model)
  let slide = match slides.get(model.presentation.current_slide) {
    Some(slide) => slide
    None => return ""
  }
  slide.notes.plain_text()
}

///|
fn m5_header(model : Model, width : Double) -> @moui.View[Msg] {
  let slides = m5_slides(model)
  let count = slides.length()
  let page = model.presentation.current_slide + 1
  let notes = if model.presentation.notes_visible {
    "备注开"
  } else {
    "备注关"
  }
  @views.container(
    @views.row(
      [
        @views.text(
          "MoSlide 演示",
          role=@views.TextRole::Title,
          width=124.0,
          height=28.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::white()),
        @views.text(
          "第 " +
          (if count == 0 { 0 } else { page }).to_string() +
          " / " +
          count.to_string() +
          " 页",
          role=@views.TextRole::Body,
          width=112.0,
          height=26.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::rgba(r=0.84, g=0.90, b=1.0)),
        @views.text(
          "计时 " + m5_elapsed_label(model.presentation.elapsed_ms),
          role=@views.TextRole::Caption,
          width=126.0,
          height=26.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::rgba(r=0.72, g=0.84, b=0.74)),
        @views.text(
          "Step " + m5_step_label(model.presentation),
          role=@views.TextRole::Caption,
          width=92.0,
          height=26.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::rgba(r=0.76, g=0.84, b=0.96)),
        @views.text(
          notes + " · " + m5_fullscreen_label(model),
          role=@views.TextRole::Caption,
          width=(width - 520.0).max(180.0),
          height=26.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(@core.Color::rgba(r=0.70, g=0.78, b=0.90)),
      ],
      spacing=12.0,
      align=@views.CrossAlign::Center,
    ).frame(width~, height=36.0),
    width~,
    height=44.0,
    background=@core.Color::rgba(r=0.045, g=0.06, b=0.09),
    padding=8.0,
  )
}

///|
fn m5_canvas(model : Model) -> @moui.View[Msg] {
  @views.measured_canvas(
    measure=(constraints, _text_system) => {
      constraints.constrain(
        @core.Size::new(
          width=constraints.max.width,
          height=constraints.max.height,
        ),
      )
    },
    draw=(ctx, frame) => {
      @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.0, g=0.0, b=0.0))
      if model.presentation.black_screen {
        return ()
      }
      let document = match model.document {
        Some(document) => document
        None => return ()
      }
      @renderer.draw_presentation(
        ctx,
        document.slides(),
        document.slide_width_emu(),
        document.slide_height_emu(),
        model.presentation,
        frame,
      )
    },
    semantics_label="MoSlide 演示画布",
  )
}

///|
fn m5_empty_overlay(model : Model) -> @moui.View[Msg] {
  let count = m5_slides(model).length()
  if count > 0 && model.document is Some(_) {
    return @views.text(
      "",
      role=@views.TextRole::Caption,
      width=1.0,
      height=1.0,
      align=@core.TextAlign::TextCenter,
    )
  }
  @views.container(
    @views.text(
      "演示为空：没有可播放的幻灯片\nEsc 退出演示",
      role=@views.TextRole::Title,
      width=520.0,
      height=92.0,
      align=@core.TextAlign::TextCenter,
      wrap=true,
    ).foreground(@core.Color::rgba(r=1.0, g=0.90, b=0.68)),
    width=560.0,
    height=120.0,
    background=@core.Color::rgba(r=0.10, g=0.12, b=0.16),
    padding=14.0,
  )
}

///|
fn m5_notes_panel(model : Model, height : Double) -> @moui.View[Msg] {
  let notes = m5_current_notes(model)
  let body = if notes == "" { "本页无备注" } else { notes }
  @views.container(
    @views.column(
      [
        @views.text(
          "演讲者备注 · 当前页",
          role=@views.TextRole::Overline,
          width=286.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::rgba(r=0.72, g=0.82, b=0.96)),
        @views.scroll_view(
          @views.text(
            body,
            role=@views.TextRole::Body,
            width=286.0,
            height=(height - 60.0).max(80.0),
            align=@core.TextAlign::TextStart,
            wrap=true,
          ).foreground(
            if notes == "" {
              @core.Color::rgba(r=0.62, g=0.68, b=0.78)
            } else {
              @core.Color::rgba(r=0.94, g=0.96, b=1.0)
            },
          ),
          width=286.0,
          height=(height - 48.0).max(80.0),
        ),
      ],
      spacing=8.0,
      align=@views.CrossAlign::Stretch,
    ),
    width=318.0,
    height~,
    background=@core.Color::rgba(r=0.07, g=0.09, b=0.13),
    padding=12.0,
  )
}

///|
fn m5_controls(model : Model, width : Double) -> @moui.View[Msg] {
  let fullscreen = m5_fullscreen_available(model)
  @views.container(
    @views.column(
      [
        @views.row(
          [
            action_button("← 上一步", PresentationBackward, 84.0),
            action_button(
              "下一步 →",
              PresentationAdvance,
              84.0,
              variant=@views.ButtonVariant::Primary,
            ),
            action_button("首页", PresentationHome(false), 58.0),
            action_button("末页", PresentationEnd(false), 58.0),
            action_button(
              if model.presentation.black_screen {
                "B 恢复"
              } else {
                "B 黑屏"
              },
              PresentationToggleBlack,
              76.0,
            ),
            action_button(
              if model.presentation.notes_visible {
                "N 备注开"
              } else {
                "N 备注关"
              },
              PresentationToggleNotes,
              86.0,
            ),
            action_button(
              if fullscreen {
                if model.presentation.fullscreen_requested {
                  "F 退出全屏"
                } else {
                  "F 全屏"
                }
              } else {
                "F 全屏不可用"
              },
              PresentationToggleFullscreen,
              if fullscreen {
                90.0
              } else {
                104.0
              },
              enabled=fullscreen,
            ),
            action_button("Esc 退出", ExitPresentation, 84.0),
          ],
          spacing=6.0,
          align=@views.CrossAlign::Center,
        ),
        @views.text(
          "Space/→ 下一步 · ← 上一步 · Home/End 首末页 · Shift+Home/End 首末页最后 step · B 黑屏 · N 备注 · F 全屏 · Esc 退出",
          role=@views.TextRole::Caption,
          width=(width - 24.0).max(320.0),
          height=20.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(@core.Color::rgba(r=0.62, g=0.72, b=0.84)),
        @views.text(
          match model.presentation.diagnostic {
            Some(message) => "诊断：" + message
            None =>
              if fullscreen {
                "原生全屏可用"
              } else {
                "窗口内演示：原生全屏不可用"
              }
          },
          role=@views.TextRole::Caption,
          width=(width - 24.0).max(320.0),
          height=20.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(
          if model.presentation.diagnostic is Some(_) {
            @core.Color::rgba(r=1.0, g=0.72, b=0.42)
          } else {
            @core.Color::rgba(r=0.48, g=0.64, b=0.58)
          },
        ),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    height=78.0,
    background=@core.Color::rgba(r=0.055, g=0.07, b=0.10),
    padding=10.0,
  )
}

///|
fn m5_workspace(model : Model) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [
    @views.expanded(
      @views.stack([m5_canvas(model), m5_empty_overlay(model)]),
      weight=1.0,
    ),
  ]
  if model.presentation.notes_visible {
    children.push(m5_notes_panel(model, 0.0))
  }
  @views.row(children, spacing=0.0, align=@views.CrossAlign::Stretch)
}

///|
fn presentation_view(model : Model, viewport : @core.Size) -> @moui.View[Msg] {
  let width = viewport.width.max(1.0)
  let height = viewport.height.max(1.0)
  @views.container(
    @views.column(
      [
        m5_header(model, width),
        @views.expanded(m5_workspace(model), weight=1.0),
        m5_controls(model, width),
      ],
      spacing=0.0,
      align=@views.CrossAlign::Stretch,
    ).frame(width~, height~),
    width~,
    height~,
    background=@core.Color::rgba(r=0.0, g=0.0, b=0.0),
    padding=0.0,
  )
  .on_key(presentation_key_message)
  .focus_trap()
}
