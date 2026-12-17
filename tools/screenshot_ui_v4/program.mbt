///|
/// UI v4 captures reuse the committed v2 fixture/state builders and add the
/// v4-only ribbon overflow and data-tool states. Every transition goes through the
/// public @app.Msg/update path; there is no screenshot-only drawing.
pub fn seeded_model(mode : String) -> @app.Model {
  match mode {
    "sheet-tools-all" => {
      let mut model = @screenshot_ui_v2.seeded_model("sheet-advanced")
      model = @app.update(model, @app.SheetToggleFindPanel(true))
      model = @app.update(model, @app.SheetToggleSortPanel(true))
      @app.update(model, @app.SheetToggleFilterPanel(true))
    }
    "sheet-tools-data" => {
      let mut model = @screenshot_ui_v2.seeded_model("sheet-advanced")
      model = @app.update(model, @app.SheetToggleFindPanel(true))
      model = @app.update(model, @app.SheetToggleSortPanel(true))
      model = @app.update(model, @app.SheetToggleFilterPanel(true))
      @app.update(model, @app.SelectRibbonTab(2))
    }
    _ => @screenshot_ui_v2.seeded_model(mode)
  }
}

///|
pub fn program_for_mode(mode : String) -> @moui.Program[@app.Model, @app.Msg] {
  let initial = seeded_model(mode)
  @moui.Program::new_with_environment(
    init=() => (initial, @moui.Effect::none()),
    update=(model, message) => {
      (@app.update(model, message), @moui.Effect::none())
    },
    view=(model, environment) => @app.view(model, environment.viewport_size()),
  )
}

///|
pub fn program() -> @moui.Program[@app.Model, @app.Msg] {
  program_for_mode(@env.get_env_var("MOOFFICE_UI_SHOT").unwrap_or("slide"))
}
