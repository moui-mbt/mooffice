///|
/// MoSlide M5 presentation state machine. This file consumes only MoOffice
/// DTOs. It never reads PPTX XML, never mutates a document, and never stores
/// presentation state in undo or dirty flags.

///|
pub(all) struct MoPresentationCue {
  start : @engine.MoAnimStart
  animations : Array[@engine.MoAnimation]
  delay_ms : Double
  duration_ms : Double
}

///|
pub(all) struct MoPresentationState {
  active : Bool
  start_slide : Int32
  current_slide : Int32
  current_step : Int32
  step_count : Int32
  step_target : Int32
  step_effect : @engine.MoAnimEffect
  transition_kind : @engine.MoTransitionKind
  transition_direction : @engine.MoTransitionDirection?
  transition_progress : Double
  elapsed_ms : Double
  notes_visible : Bool
  black_screen : Bool
  fullscreen_requested : Bool
  last_tick_ms : Double
  diagnostic : String?
  cues : Array[MoPresentationCue]
  running : Bool
  running_cue : Int32
  running_start_ms : Double
  running_duration_ms : Double
  step_progress : Double
  transition_active : Bool
  transition_from_slide : Int32
  transition_to_slide : Int32
  transition_start_ms : Double
  transition_duration_ms : Double
  transition_to_completed : Bool
  auto_cue : Int32
  auto_start_ms : Double
}

///|
pub fn MoPresentationState::idle() -> MoPresentationState {
  {
    active: false,
    start_slide: 0,
    current_slide: 0,
    current_step: 0,
    step_count: 0,
    step_target: 0,
    step_effect: @engine.MoAnimEffect::Appear,
    transition_kind: @engine.MoTransitionKind::NoTransition,
    transition_direction: None,
    transition_progress: 1.0,
    elapsed_ms: 0.0,
    notes_visible: false,
    black_screen: false,
    fullscreen_requested: false,
    last_tick_ms: 0.0,
    diagnostic: None,
    cues: [],
    running: false,
    running_cue: -1,
    running_start_ms: 0.0,
    running_duration_ms: 0.0,
    step_progress: 0.0,
    transition_active: false,
    transition_from_slide: 0,
    transition_to_slide: 0,
    transition_start_ms: 0.0,
    transition_duration_ms: 0.0,
    transition_to_completed: false,
    auto_cue: -1,
    auto_start_ms: 0.0,
  }
}

///|
fn presentation_int32_max(value : Int32) -> Int32 {
  if value < 0 {
    0
  } else {
    value
  }
}

///|
fn presentation_cue_duration(animations : Array[@engine.MoAnimation]) -> Double {
  let mut duration = 0.0
  for animation in animations {
    let value = presentation_int32_max(animation.delay_ms).to_double() +
      presentation_int32_max(animation.duration_ms).to_double()
    if value > duration {
      duration = value
    }
  }
  duration
}

///|
/// Build click/with-previous/after-previous cues from one slide's typed
/// timeline. A `WithPrevious` joins the preceding cue; the first
/// `WithPrevious` becomes a click cue so it still waits for the first advance.
pub fn presentation_cues(slide : @engine.MoSlide) -> Array[MoPresentationCue] {
  let cues : Array[MoPresentationCue] = []
  for animation in slide.animations {
    match animation.start {
      @engine.OnClick =>
        cues.push({
          start: @engine.OnClick,
          animations: [animation],
          delay_ms: 0.0,
          duration_ms: presentation_cue_duration([animation]),
        })
      @engine.WithPrevious =>
        if cues.length() == 0 {
          cues.push({
            start: @engine.OnClick,
            animations: [animation],
            delay_ms: 0.0,
            duration_ms: presentation_cue_duration([animation]),
          })
        } else {
          let index = cues.length() - 1
          let cue = cues[index]
          cue.animations.push(animation)
          cues[index] = {
            start: cue.start,
            animations: cue.animations,
            delay_ms: cue.delay_ms,
            duration_ms: presentation_cue_duration(cue.animations),
          }
        }
      @engine.AfterPrevious =>
        cues.push({
          start: @engine.AfterPrevious,
          animations: [animation],
          delay_ms: 0.0,
          duration_ms: presentation_cue_duration([animation]),
        })
    }
  }
  cues
}

///|
fn presentation_append_diagnostic(
  current : String?,
  message : String,
) -> String? {
  match current {
    Some(text) => Some(text + "；" + message)
    None => Some(message)
  }
}

///|
fn presentation_slide_diagnostic(
  slide : @engine.MoSlide,
  current : String?,
) -> String? {
  let mut diagnostic = current
  match slide.animation_diagnostic {
    Some(message) =>
      diagnostic = presentation_append_diagnostic(diagnostic, message)
    None => ()
  }
  for animation in slide.animations {
    match animation.effect {
      @engine.Unsupported(label) =>
        diagnostic = presentation_append_diagnostic(
          diagnostic,
          "动画 step " +
          (animation.step + 1).to_string() +
          " 未支持（" +
          label +
          "），演示按瞬时出现",
        )
      _ => ()
    }
  }
  diagnostic
}

///|
fn presentation_transition_duration(
  transition : @engine.MoTransition?,
) -> Double {
  match transition {
    None => 0.0
    Some(transition) =>
      match transition.kind {
        @engine.MoTransitionKind::NoTransition => 0.0
        @engine.MoTransitionKind::Unsupported(_) => 0.0
        _ =>
          match transition.speed {
            @engine.Slow => 900.0
            @engine.Medium => 600.0
            @engine.Fast => 300.0
          }
      }
  }
}

///|
fn presentation_slide_at(
  slides : Array[@engine.MoSlide],
  index : Int32,
) -> @engine.MoSlide? {
  if index < 0 || index >= slides.length() {
    None
  } else {
    Some(slides[index])
  }
}

///|
fn presentation_entry_state(
  state : MoPresentationState,
  slides : Array[@engine.MoSlide],
  target : Int32,
  completed : Bool,
) -> MoPresentationState {
  let slide = match presentation_slide_at(slides, target) {
    Some(slide) => slide
    None =>
      return {
        ..state,
        diagnostic: presentation_append_diagnostic(
          state.diagnostic,
          "演示页索引越界: " + target.to_string(),
        ),
      }
  }
  let cues = presentation_cues(slide)
  let step_count = cues.length()
  let diagnostic = presentation_slide_diagnostic(slide, state.diagnostic)
  {
    ..state,
    current_slide: target,
    current_step: if completed {
      step_count
    } else {
      0
    },
    step_count,
    step_target: 0,
    step_effect: @engine.MoAnimEffect::Appear,
    transition_kind: @engine.MoTransitionKind::NoTransition,
    transition_direction: None,
    transition_progress: 1.0,
    cues,
    running: false,
    running_cue: -1,
    running_start_ms: 0.0,
    running_duration_ms: 0.0,
    step_progress: if completed {
      1.0
    } else {
      0.0
    },
    transition_active: false,
    transition_from_slide: target,
    transition_to_slide: target,
    transition_start_ms: 0.0,
    transition_duration_ms: 0.0,
    transition_to_completed: false,
    auto_cue: -1,
    auto_start_ms: 0.0,
    diagnostic,
  }
}

///|
pub fn MoPresentationState::start(
  slides : Array[@engine.MoSlide],
  slide_index : Int32,
) -> MoPresentationState {
  let mut state = { ..MoPresentationState::idle(), active: true, }
  if slides.length() == 0 {
    return {
      ..state,
      diagnostic: Some("演示为空：没有幻灯片；Esc 退出"),
    }
  }
  let target = if slide_index < 0 {
    0
  } else if slide_index >= slides.length() {
    slides.length() - 1
  } else {
    slide_index
  }
  state = {
    ..presentation_entry_state(state, slides, target, false),
    active: true,
    start_slide: target,
    elapsed_ms: 0.0,
    last_tick_ms: 0.0,
  }
  state
}

///|
fn presentation_begin_transition(
  state : MoPresentationState,
  slides : Array[@engine.MoSlide],
  target : Int32,
  completed : Bool,
) -> MoPresentationState {
  let slide = match presentation_slide_at(slides, target) {
    Some(slide) => slide
    None => return state
  }
  let transition = slide.transition
  let duration = presentation_transition_duration(transition)
  let target_state = presentation_entry_state(state, slides, target, completed)
  if duration <= 0.0 {
    return {
      ..target_state,
      current_slide: target,
      diagnostic: match transition {
        Some(value) =>
          match value.kind {
            @engine.MoTransitionKind::Unsupported(label) =>
              presentation_append_diagnostic(
                target_state.diagnostic,
                "切换未支持（" + label + "），按直接切换",
              )
            _ => target_state.diagnostic
          }
        None => target_state.diagnostic
      },
    }
  }
  let kind = match transition {
    Some(value) => value.kind
    None => @engine.MoTransitionKind::NoTransition
  }
  let direction = match transition {
    Some(value) => value.direction
    None => None
  }
  let diagnostic = match (kind, direction) {
    (@engine.MoTransitionKind::Push, None) =>
      presentation_append_diagnostic(
        target_state.diagnostic,
        "Push 切换缺少方向，按 Left 播放",
      )
    (@engine.MoTransitionKind::Wipe, None) =>
      presentation_append_diagnostic(
        target_state.diagnostic,
        "Wipe 切换缺少方向，按 Left 播放",
      )
    _ => target_state.diagnostic
  }
  {
    ..target_state,
    current_slide: state.current_slide,
    transition_kind: kind,
    transition_direction: direction,
    transition_progress: 0.0,
    transition_active: true,
    transition_from_slide: state.current_slide,
    transition_to_slide: target,
    transition_start_ms: state.elapsed_ms,
    transition_duration_ms: duration,
    transition_to_completed: completed,
    diagnostic,
  }
}

///|
fn presentation_finish_transition(
  state : MoPresentationState,
) -> MoPresentationState {
  {
    ..state,
    current_slide: state.transition_to_slide,
    current_step: if state.transition_to_completed {
      state.step_count
    } else {
      0
    },
    transition_kind: @engine.MoTransitionKind::NoTransition,
    transition_direction: None,
    transition_progress: 1.0,
    transition_active: false,
    transition_from_slide: state.transition_to_slide,
    transition_start_ms: 0.0,
    transition_duration_ms: 0.0,
    transition_to_completed: false,
    running: false,
    running_cue: -1,
    running_start_ms: 0.0,
    running_duration_ms: 0.0,
    step_progress: if state.transition_to_completed {
      1.0
    } else {
      0.0
    },
    auto_cue: -1,
    auto_start_ms: 0.0,
  }
}

///|
fn presentation_start_cue(
  state : MoPresentationState,
  cue_index : Int32,
  now_ms : Double,
) -> MoPresentationState {
  if cue_index < 0 || cue_index >= state.cues.length() {
    return state
  }
  let cue = state.cues[cue_index]
  let first = match cue.animations.get(0) {
    Some(animation) => animation
    None => return state
  }
  let duration = if cue.duration_ms <= 0.0 { 1.0 } else { cue.duration_ms }
  {
    ..state,
    current_step: cue_index,
    step_target: first.target_shape_id,
    step_effect: first.effect,
    running: true,
    running_cue: cue_index,
    running_start_ms: now_ms,
    running_duration_ms: duration,
    step_progress: 0.0,
    auto_cue: -1,
    auto_start_ms: 0.0,
  }
}

///|
fn presentation_complete_cue(
  state : MoPresentationState,
) -> MoPresentationState {
  let completed = state.running_cue + 1
  let next = {
    ..state,
    current_step: completed,
    running: false,
    running_cue: -1,
    running_start_ms: 0.0,
    running_duration_ms: 0.0,
    step_progress: 1.0,
    auto_cue: -1,
    auto_start_ms: 0.0,
  }
  if completed < state.cues.length() &&
    state.cues[completed].start == @engine.AfterPrevious {
    { ..next, auto_cue: completed, auto_start_ms: state.elapsed_ms, }
  } else {
    next
  }
}

///|
pub fn MoPresentationState::tick(
  self : MoPresentationState,
  slides : Array[@engine.MoSlide],
  delta_ms : Double,
) -> MoPresentationState {
  if !self.active {
    return self
  }
  let delta = if delta_ms < 0.0 { 0.0 } else { delta_ms }
  let mut state = {
    ..self,
    elapsed_ms: self.elapsed_ms + delta,
    last_tick_ms: self.elapsed_ms + delta,
  }
  if state.transition_active {
    let duration = if state.transition_duration_ms <= 0.0 {
      1.0
    } else {
      state.transition_duration_ms
    }
    let progress = ((state.elapsed_ms - state.transition_start_ms) / duration).clamp(
      min=0.0,
      max=1.0,
    )
    if progress >= 1.0 {
      state = presentation_finish_transition(state)
    } else {
      return { ..state, transition_progress: progress, }
    }
  }
  if state.running {
    let duration = if state.running_duration_ms <= 0.0 {
      1.0
    } else {
      state.running_duration_ms
    }
    let progress = ((state.elapsed_ms - state.running_start_ms) / duration).clamp(
      min=0.0,
      max=1.0,
    )
    if progress >= 1.0 {
      state = presentation_complete_cue({ ..state, step_progress: 1.0, })
    } else {
      return { ..state, step_progress: progress, }
    }
  }
  if state.auto_cue >= 0 && state.elapsed_ms >= state.auto_start_ms {
    let cue_index = state.auto_cue
    state = presentation_start_cue(
      { ..state, auto_cue: -1, },
      cue_index,
      state.elapsed_ms,
    )
    return state
  }
  if state.current_step == 0 && state.step_count == 0 {
    return state
  }
  if state.current_step == 0 &&
    state.cues.length() > 0 &&
    state.cues[0].start == @engine.AfterPrevious {
    return presentation_start_cue(state, 0, state.elapsed_ms)
  }
  let _ = slides
  state
}

///|
pub fn MoPresentationState::advance(
  self : MoPresentationState,
  slides : Array[@engine.MoSlide],
) -> MoPresentationState {
  if !self.active {
    return self
  }
  if self.transition_active {
    let duration = if self.transition_duration_ms <= 0.0 {
      1.0
    } else {
      self.transition_duration_ms
    }
    let progress = ((self.elapsed_ms - self.transition_start_ms) / duration).clamp(
      min=0.0,
      max=1.0,
    )
    return presentation_finish_transition({
      ..self,
      transition_progress: progress,
    })
  }
  if self.running {
    return presentation_complete_cue(self)
  }
  if self.step_count == 0 || self.current_step >= self.step_count {
    let target = self.current_slide + 1
    if target >= slides.length() {
      return {
        ..self,
        diagnostic: presentation_append_diagnostic(
          self.diagnostic,
          "已在最后一页",
        ),
      }
    }
    return presentation_begin_transition(self, slides, target, false)
  }
  presentation_start_cue(self, self.current_step, self.elapsed_ms)
}

///|
pub fn MoPresentationState::back(
  self : MoPresentationState,
  slides : Array[@engine.MoSlide],
) -> MoPresentationState {
  if !self.active {
    return self
  }
  if self.transition_active {
    return presentation_finish_transition({ ..self, transition_progress: 1.0, })
  }
  if self.running {
    return {
      ..self,
      running: false,
      running_cue: -1,
      running_start_ms: 0.0,
      running_duration_ms: 0.0,
      step_progress: 0.0,
      auto_cue: -1,
      auto_start_ms: 0.0,
    }
  }
  if self.current_step > 0 {
    return { ..self, current_step: self.current_step - 1, step_progress: 0.0, }
  }
  if self.current_slide > 0 {
    return presentation_begin_transition(
      self,
      slides,
      self.current_slide - 1,
      true,
    )
  }
  {
    ..self,
    diagnostic: presentation_append_diagnostic(
      self.diagnostic,
      "已在第一页",
    ),
  }
}

///|
pub fn MoPresentationState::jump(
  self : MoPresentationState,
  slides : Array[@engine.MoSlide],
  slide_index : Int32,
  final_step : Bool,
) -> MoPresentationState {
  if !self.active || slides.length() == 0 {
    return self
  }
  let target = if slide_index < 0 {
    0
  } else if slide_index >= slides.length() {
    slides.length() - 1
  } else {
    slide_index
  }
  {
    ..presentation_entry_state(self, slides, target, final_step),
    elapsed_ms: self.elapsed_ms,
    last_tick_ms: self.last_tick_ms,
  }
}

///|
pub fn MoPresentationState::seek(
  self : MoPresentationState,
  slides : Array[@engine.MoSlide],
  slide_index : Int32,
  step : Int32,
  progress : Double,
) -> MoPresentationState {
  if !self.active {
    return self
  }
  let entry = presentation_entry_state(self, slides, slide_index, false)
  let count = entry.step_count
  let cue = if step < 0 { 0 } else if step > count { count } else { step }
  let p = progress.clamp(min=0.0, max=1.0)
  if cue >= count || p >= 1.0 {
    return {
      ..presentation_entry_state(self, slides, slide_index, true),
      elapsed_ms: self.elapsed_ms,
      last_tick_ms: self.last_tick_ms,
    }
  }
  if p <= 0.0 {
    return {
      ..entry,
      current_step: cue,
      elapsed_ms: self.elapsed_ms,
      last_tick_ms: self.last_tick_ms,
    }
  }
  let cue_value = entry.cues[cue]
  let first = match cue_value.animations.get(0) {
    Some(animation) => animation
    None => return entry
  }
  let duration = if cue_value.duration_ms <= 0.0 {
    1.0
  } else {
    cue_value.duration_ms
  }
  {
    ..entry,
    current_step: cue,
    step_target: first.target_shape_id,
    step_effect: first.effect,
    running: true,
    running_cue: cue,
    running_start_ms: self.elapsed_ms - duration * p,
    running_duration_ms: duration,
    step_progress: p,
    elapsed_ms: self.elapsed_ms,
    last_tick_ms: self.last_tick_ms,
  }
}

///|
pub fn MoPresentationState::toggle_black_screen(
  self : MoPresentationState,
) -> MoPresentationState {
  { ..self, black_screen: !self.black_screen, }
}

///|
pub fn MoPresentationState::toggle_notes(
  self : MoPresentationState,
) -> MoPresentationState {
  { ..self, notes_visible: !self.notes_visible, }
}

///|
pub fn MoPresentationState::set_fullscreen_requested(
  self : MoPresentationState,
  requested : Bool,
) -> MoPresentationState {
  { ..self, fullscreen_requested: requested, }
}

///|
pub fn MoPresentationState::transition_direction_or_left(
  self : MoPresentationState,
) -> @engine.MoTransitionDirection {
  match self.transition_direction {
    Some(direction) => direction
    None => @engine.Left
  }
}
