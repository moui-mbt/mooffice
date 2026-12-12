///|
/// Reproducible MoSheet M0 screenshot state: switch to the sheet workspace,
/// select the CJK data sheet, commit an edited A4 cell, and leave A4 selected
/// so the grid frame and formula bar show the edited value. Everything goes
/// through the same public `Msg`/`update` path the app uses.
fn seeded_model() -> @app.Model {
  let model = @app.Model::new()
  let sheet = @app.update(model, @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let selected = @app.update(data, @app.SelectCell(4, 1))
  let editing = @app.update(selected, @app.StartCellEdit)
  let typed = @app.update(
    editing,
    @app.CellDraftChanged("CJK 已编辑 · MoSheet M0"),
  )
  @app.update(typed, @app.CommitCell)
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
