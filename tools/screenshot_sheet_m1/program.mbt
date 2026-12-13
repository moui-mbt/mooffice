///|
fn sheet_screenshot_key(key : String) -> @app.CanvasKeyInput {
  {
    key,
    code: "",
    pressed: true,
    repeat: false,
    shift: true,
    control: false,
    alt: false,
    meta: false,
  }
}

///|
/// Reproducible MoSheet M1 capture state. Load the checked-in programmatic
/// fixture, anchor at D6, then extend the selection with Shift+arrows to B2.
/// The active cell B2, normalized B2:D6 range, styled Chinese headers,
/// formula cells, and fixture row/column dimensions all remain visible.
/// Every transition uses the same public `Msg`/`update` path as the app.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-sheet.xlsx") catch {
    @fs.IOError(message) => abort("sheet fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-sheet.xlsx",
    initial_bytes=Some(bytes),
  )
  model = @app.update(model, @app.SelectCell(6, 4))
  for _ in 0..<4 {
    model = @app.update(model, @app.SheetKey(sheet_screenshot_key("ArrowUp")))
  }
  for _ in 0..<2 {
    model = @app.update(model, @app.SheetKey(sheet_screenshot_key("ArrowLeft")))
  }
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
