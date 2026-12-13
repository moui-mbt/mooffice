///|
fn sheet_m3_screenshot_key(key : String, shift : Bool) -> @app.CanvasKeyInput {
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
/// Reproducible MoSheet M3 capture state. The fixture's fourth sheet is
/// active, exposing the real Col/Line/Pie chart parts, four conditional
/// format rules and a frozen first row/column. Anchor B2 and extend to C3 so
/// the dataBar range (B2:B3) and colorScale range (C2:C3) are both selected;
/// the CF panel shows the apply controls, 90% zoom keeps the full Col chart
/// frame inside the narrower canvas, and the frozen line stays at B2/C2.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-sheet-m3.xlsx") catch {
    @fs.IOError(message) => abort("M3 sheet fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m3.xlsx",
    initial_bytes=Some(bytes),
  )
  model = @app.update(model, @app.SelectSheet(3))
  model = @app.update(model, @app.SelectCell(2, 2))
  model = @app.update(
    model,
    @app.SheetKey(sheet_m3_screenshot_key("ArrowRight", true)),
  )
  model = @app.update(
    model,
    @app.SheetKey(sheet_m3_screenshot_key("ArrowDown", true)),
  )
  model = @app.update(model, @app.SheetToggleCfPanel(true))
  model = @app.update(model, @app.SheetZoomBy(-0.1))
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
