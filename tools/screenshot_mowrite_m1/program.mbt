///|
/// Reproducible MoWrite M1 capture state. Load the checked-in programmatic
/// fixture, select the three-run paragraph on page 2, edit its middle run,
/// apply bold/underline/size/color/alignment through public messages, and
/// leave the page-2 selection and open inspector visible. Every transition
/// uses the same public `Msg`/`update` path as the app.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-demo.docx") catch {
    @fs.IOError(message) => abort("mowrite fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-demo.docx",
    initial_bytes=Some(bytes),
  )
  model = @app.update(model, @app.SelectWriteParagraph(8))
  model = @app.update(model, @app.SelectWriteRun(8, 1))
  model = @app.update(model, @app.StartWriteParagraphEdit)
  model = @app.update(
    model,
    @app.WriteDraftChanged("多 run 已编辑 · CJK 截图"),
  )
  model = @app.update(model, @app.CommitWriteParagraph)
  model = @app.update(model, @app.WriteToggleBold)
  model = @app.update(model, @app.WriteToggleUnderline)
  model = @app.update(model, @app.WriteSetFontSize(18.0))
  model = @app.update(
    model,
    @app.WriteSetColor(@docx.MoDocColor::new(197, 90, 17)),
  )
  @app.update(model, @app.WriteSetAlignment(@docx.MoDocAlign::Center))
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
