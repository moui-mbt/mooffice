///|
fn sheet_m4_screenshot_key(key : String, shift : Bool) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift,
    control: false,
    alt: false,
    meta: false,
  }
}

///|
/// Reproducible MoSheet M4 capture state. The checked-in fixture's fifth sheet
/// is active. Select B4 (the three-item inline list rule) and extend left to
/// A4 so the selected A4:B4 range spans a real comment cell and a validated
/// cell. Open both M4 inspectors through public Msg/update only; the capture
/// therefore shows the real A1:C1 CJK merge, validation/comment markers,
/// inspector details and status line together.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-sheet-m4.xlsx") catch {
    @fs.IOError(message) => abort("M4 sheet fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m4.xlsx",
    initial_bytes=Some(bytes),
  )
  model = @app.update(model, @app.SelectCell(4, 2))
  model = @app.update(
    model,
    @app.SheetKey(sheet_m4_screenshot_key("ArrowLeft", true)),
  )
  model = @app.update(model, @app.SheetToggleValidationPanel(true))
  model = @app.update(model, @app.SheetToggleCommentPanel(true))
  model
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
