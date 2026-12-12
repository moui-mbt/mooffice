///|
/// Reproducible M1 screenshot state: select the body text shape on slide 2,
/// then open its in-place editor with a typed draft. Everything goes through
/// the same public `Msg`/`update` path the app uses.
fn seeded_model() -> @app.Model {
  let model = @app.Model::new()
  let on_slide = @app.update(model, @app.SelectSlide(1))
  let document = match on_slide.document_opt() {
    Some(document) => document
    None => return on_slide
  }
  let slide = document.slide_at(1) catch { _ => return on_slide }
  let mut target = None
  for shape in slide.shapes {
    if shape.id == 3 {
      target = Some(shape)
    }
  }
  let shape = match target {
    Some(shape) => shape
    None => return on_slide
  }
  let frame = @core.Rect::new(x=0.0, y=0.0, width=872.0, height=548.0)
  let scale = @renderer.fit_scale(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
    28.0,
  )
  let page = @renderer.slide_rect(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
  )
  let x = page.origin.x +
    (shape.frame.x_emu + shape.frame.cx_emu / 2L).to_double() * scale
  let y = page.origin.y +
    (shape.frame.y_emu + shape.frame.cy_emu / 2L).to_double() * scale
  let down = @app.update(
    on_slide,
    @app.CanvasPointer({
      x,
      y,
      width: 872.0,
      height: 548.0,
      phase: @core.Down,
      shift: false,
    }),
  )
  let selected = @app.update(
    down,
    @app.CanvasPointer({
      x,
      y,
      width: 872.0,
      height: 548.0,
      phase: @core.Up,
      shift: false,
    }),
  )
  let editing = @app.update(selected, @app.StartTextEditSelected)
  @app.update(
    editing,
    @app.TextDraftChanged("正文 M1 已编辑 · 选择框 + 文本编辑"),
  )
}

///|
pub fn program() -> @moui.Program[@app.Model, @app.Msg] {
  let initial = seeded_model()
  @moui.Program::new_with_environment(
    init=() => (initial, @moui.Effect::none()),
    update=(model, message) => {
      (@app.update(model, message), @moui.Effect::none())
    },
    view=(model, environment) => @app.view(model, environment.viewport_size()),
  )
}
