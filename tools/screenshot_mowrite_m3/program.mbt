///|
/// Reproducible MoWrite M3 capture state. Load the checked-in fixture through
/// the CLI-shaped bytes path, navigate to page two so the even-page header and
/// footer are visible, and expand the page-setup inspector. Every step goes
/// through public `Msg`/`update`; no upstream DOCX type or XML is touched.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-mowrite-m3.docx") catch {
    @fs.IOError(message) => abort("mowrite M3 fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m3.docx",
    initial_bytes=Some(bytes),
  )
  model = @app.update(model, @app.SelectWritePage(1))
  model = @app.update(model, @app.ToggleWritePageSetup)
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
