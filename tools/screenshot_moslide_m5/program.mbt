///|
/// Reproducible MoSlide M5 presentation capture. The model is seeded only
/// through public `Msg`/`update`: enter presentation from the first slide,
/// advance the real clock once for a stable timer label, seek page 2 into the
/// middle of the Fade/FlyIn/Wipe click group, and open the notes panel. The
/// renderer consumes only MoOffice slide DTOs and presentation state.
fn seeded_model() -> @app.Model {
  let model = @app.Model::new()
  let entered = @app.update(model, @app.StartPresentation(true))
  let timed = @app.update(entered, @app.PresentationTick(65000.0))
  let mid_cue = @app.update(timed, @app.PresentationSeek(1, 0, 0.5))
  @app.update(mid_cue, @app.PresentationToggleNotes)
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
