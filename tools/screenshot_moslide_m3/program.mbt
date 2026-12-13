///|
fn chart_center(model : @app.Model, slide_index : Int32) -> @core.Point? {
  let document = match model.document_opt() {
    Some(document) => document
    None => return None
  }
  let slide = document.slide_at(slide_index) catch { _ => return None }
  let mut chart : @engine.MoShape? = None
  for shape in slide.shapes {
    if shape.kind == @engine.Chart {
      chart = Some(shape)
    }
  }
  let shape = match chart {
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
/// Reproducible MoSlide M3 capture state. Seed only through public
/// `Msg`/`update`: select the real bar-chart slide, click the chart frame so
/// the DTO renderer draws its eight handles, then expand the transition and
/// notes inspectors. The chart-data section stays collapsed so the
/// fixed-height inspector can show both transition and notes controls at once
/// while the chart keeps its selection frame. No upstream PPTX type is
/// touched here.
fn seeded_model() -> @app.Model {
  let model = @app.update(@app.Model::new(), @app.SelectSlide(2))
  let center = match chart_center(model, 2) {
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
  let transition_open = @app.update(closed_text, @app.ToggleTransitionInspector)
  @app.update(transition_open, @app.ToggleNotesInspector)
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
