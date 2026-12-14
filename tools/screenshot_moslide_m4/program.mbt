///|
fn table_center(model : @app.Model) -> @core.Point? {
  let document = match model.document_opt() {
    Some(document) => document
    None => return None
  }
  let slide = document.slide_at(0) catch { _ => return None }
  let mut table : @engine.MoShape? = None
  for shape in slide.shapes {
    if shape.kind == @engine.Table {
      table = Some(shape)
    }
  }
  let shape = match table {
    Some(shape) => shape
    None => return None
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
  Some(
    @core.Point::new(
      x=page.origin.x +
        (shape.frame.x_emu + shape.frame.cx_emu / 2L).to_double() * scale,
      y=page.origin.y +
        (shape.frame.y_emu + shape.frame.cy_emu / 2L).to_double() * scale,
    ),
  )
}

///|
/// Reproducible MoSlide M4 capture state. Seed only through public
/// `Msg`/`update`: select slide 1, click the real merged table, close the text
/// inspector, expand the table and animation inspectors, then move the
/// paint-only preview to the completed FlyIn step so the table is fully visible
/// while the status line and inspector report the current step. No upstream PPTX
/// type or XML is touched here.
fn seeded_model() -> @app.Model {
  let model = @app.Model::new()
  let center = match table_center(model) {
    Some(point) => point
    None => return model
  }
  let down = @app.update(
    model,
    @app.CanvasPointer({
      x: center.x,
      y: center.y,
      width: 872.0,
      height: 548.0,
      phase: @core.Down,
      shift: false,
    }),
  )
  let selected = @app.update(
    down,
    @app.CanvasPointer({
      x: center.x,
      y: center.y,
      width: 872.0,
      height: 548.0,
      phase: @core.Up,
      shift: false,
    }),
  )
  let closed_text = @app.update(selected, @app.ToggleTextInspector)
  let table_open = @app.update(closed_text, @app.ToggleTableInspector)
  let animation_open = @app.update(table_open, @app.ToggleAnimationInspector)
  let preview = @app.update(animation_open, @app.StartAnimationPreview)
  let step1 = @app.update(preview, @app.AnimationPreviewAdvance)
  let step2 = @app.update(step1, @app.AnimationPreviewAdvance)
  let step3 = @app.update(step2, @app.AnimationPreviewAdvance)
  let step4 = @app.update(step3, @app.AnimationPreviewAdvance)
  let step5 = @app.update(step4, @app.AnimationPreviewAdvance)
  let step6 = @app.update(step5, @app.AnimationPreviewAdvance)
  @app.update(step6, @app.AnimationPreviewBack)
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
