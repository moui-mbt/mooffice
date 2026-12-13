///|
fn sheet_m2_screenshot_key(key : String, shift : Bool) -> @app.CanvasKeyInput {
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
/// Reproducible MoSheet M2 capture state. The fixture's second sheet is
/// active so the grid shows a live chain (`A3=SUM(A1:A2)`, `B1=A3*2`) next
/// to the 0.00 / 0.00% / ¥ / $ fixture formats. Anchor D5, then extend to
/// A3 so the active formula cell A3 drives the formula bar while the
/// normalized A3:D5 range, M1 bold/fill styles, three sheet tabs, and
/// workbook recalc/cycle status all stay visible.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-sheet.xlsx") catch {
    @fs.IOError(message) => abort("sheet fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-sheet.xlsx",
    initial_bytes=Some(bytes),
  )
  model = @app.update(model, @app.SelectSheet(1))
  model = @app.update(model, @app.SelectCell(5, 4))
  for _ in 0..<2 {
    model = @app.update(
      model,
      @app.SheetKey(sheet_m2_screenshot_key("ArrowUp", true)),
    )
  }
  for _ in 0..<3 {
    model = @app.update(
      model,
      @app.SheetKey(sheet_m2_screenshot_key("ArrowLeft", true)),
    )
  }
  model = @app.update(model, @app.SheetZoomBy(0.2))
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
