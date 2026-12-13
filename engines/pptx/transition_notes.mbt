///|
fn map_transition_side(side : @slide.TransitionSide) -> MoTransitionDirection {
  match side {
    @slide.TransitionSide::Left => Left
    @slide.TransitionSide::Right => Right
    @slide.TransitionSide::Up => Up
    @slide.TransitionSide::Down => Down
  }
}

///|
fn map_transition_speed(speed : @slide.TransitionSpeed) -> MoTransitionSpeed {
  match speed {
    @slide.TransitionSpeed::Slow => Slow
    @slide.TransitionSpeed::Medium => Medium
    @slide.TransitionSpeed::Fast => Fast
  }
}

///|
fn map_transition(transition : @slide.Transition?) -> MoTransition? {
  match transition {
    None => None
    Some(value) => {
      let (kind, direction) : (MoTransitionKind, MoTransitionDirection?) = match
        value.kind {
        @slide.TransitionKind::NoEffect =>
          (MoTransitionKind::NoTransition, None)
        @slide.TransitionKind::Fade(_) => (MoTransitionKind::Fade, None)
        @slide.TransitionKind::Push(side) =>
          (MoTransitionKind::Push, Some(map_transition_side(side)))
        @slide.TransitionKind::Wipe(side) =>
          (MoTransitionKind::Wipe, Some(map_transition_side(side)))
        other =>
          (MoTransitionKind::Unsupported(other.to_repr().to_string()), None)
      }
      Some({
        kind,
        direction,
        speed: map_transition_speed(value.speed),
        advance_after_ms: value.advance_after,
        advance_on_click: value.advance_on_click,
      })
    }
  }
}

///|
fn parse_notes_for_slide(
  prs : @presentation.Presentation,
  slide_part : String,
) -> MoNotes {
  if slide_part == "" {
    return { paragraphs: [], diagnostic: Some("幻灯片 part 缺失"), }
  }
  let pkg = prs.opc_package()
  let rels = pkg.relationships_for(slide_part) catch {
    error =>
      return {
        paragraphs: [],
        diagnostic: Some("备注关系读取失败: " + error.to_string()),
      }
  }
  let notes_rels = rels.by_type(@opc.rt_notes_slide)
  if notes_rels.length() == 0 {
    return MoNotes::empty()
  }
  let rel = notes_rels[0]
  let notes_name = @opc.resolve_target(slide_part, rel.target, rel.target_mode)
  let part = match pkg.part_by_name(notes_name) {
    Some(value) => value
    None =>
      return {
        paragraphs: [],
        diagnostic: Some("备注 part 缺失: " + notes_name),
      }
  }
  let notes = @notes.NotesSlide::parse(part.bytes()) catch {
    error =>
      return {
        paragraphs: [],
        diagnostic: Some("备注数据损坏: " + error.to_string()),
      }
  }
  let paragraphs : Array[String] = []
  match notes.body() {
    Some(body) =>
      match body.text_body {
        Some(text_body) =>
          for paragraph in text_body.paragraphs {
            paragraphs.push(paragraph.plain_text())
          }
        None => ()
      }
    None => ()
  }
  { paragraphs, diagnostic: None, }
}

///|
fn transition_direction_to_upstream(
  direction : MoTransitionDirection?,
) -> @slide.TransitionSide {
  match direction {
    Some(Left) => @slide.TransitionSide::Left
    Some(Right) => @slide.TransitionSide::Right
    Some(Up) => @slide.TransitionSide::Up
    Some(Down) | None => @slide.TransitionSide::Down
  }
}

///|
fn transition_to_upstream(
  transition : MoTransition,
) -> @slide.Transition raise MoOfficeError {
  let direction = transition_direction_to_upstream(transition.direction)
  let base = match transition.kind {
    MoTransitionKind::NoTransition => @slide.Transition::none()
    MoTransitionKind::Fade => @slide.Transition::fade()
    MoTransitionKind::Push => @slide.Transition::push(direction)
    MoTransitionKind::Wipe => @slide.Transition::wipe(direction)
    MoTransitionKind::Unsupported(label) =>
      raise EditFailed("未识别切换不可设置: " + label)
  }
  let speed : @slide.TransitionSpeed = match transition.speed {
    Slow => @slide.TransitionSpeed::Slow
    Medium => @slide.TransitionSpeed::Medium
    Fast => @slide.TransitionSpeed::Fast
  }
  let with_speed = base.with_speed(speed)
  let with_click = with_speed.with_on_click(transition.advance_on_click)
  match transition.advance_after_ms {
    Some(milliseconds) =>
      if milliseconds < 0 {
        raise EditFailed("自动换片时间不能为负")
      } else {
        with_click.with_advance_after(milliseconds)
      }
    None => with_click.without_advance_after()
  }
}

///|
pub fn PptxDocument::set_transition(
  self : PptxDocument,
  slide_index : Int32,
  transition : MoTransition?,
) -> PptxDocument raise MoOfficeError {
  let slide = self.prs.slides()[slide_index] catch {
      error => raise EditFailed(error.to_string())
    }
  let updated = match transition {
    Some(value) => slide.with_transition(transition_to_upstream(value))
    None => slide.without_transition()
  }
  self.prs.update_slide_mut(slide_index, updated) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(self)
}

///|
pub fn PptxDocument::set_notes(
  self : PptxDocument,
  slide_index : Int32,
  text : String,
) -> PptxDocument raise MoOfficeError {
  self.prs.set_notes_mut(slide_index, text) catch {
    error => raise EditFailed(error.to_string())
  }
  refresh_document(self)
}
