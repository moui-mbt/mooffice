///|
/// Reproducible MoWrite M4 capture state. Load the checked-in fixture through
/// the CLI-shaped bytes path, navigate to the page carrying the real table,
/// select the merged header origin, and expand both table inspectors. Every
/// step goes through public `Msg`/`update`; no upstream DOCX type or XML is
/// touched.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-mowrite-m4.docx") catch {
    @fs.IOError(message) => abort("mowrite M4 fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m4.docx",
    initial_bytes=Some(bytes),
  )
  let table = match model.write_tables().get(0) {
    Some(table) => table
    None => abort("mowrite M4 fixture has no content table")
  }
  let cell = match table.origin_cell_at(2, 2) {
    Some(cell) => cell
    None => abort("mowrite M4 fixture merged origin is missing")
  }
  let page = match cell.page_index {
    Some(index) => index - 1
    None => 2
  }
  model = @app.update(model, @app.SelectWritePage(page))
  model = @app.update(model, @app.SelectWriteCell(0, 2, 2))
  model = @app.update(model, @app.ToggleWriteStructurePanel)
  model = @app.update(model, @app.ToggleWriteFormatPanel)
  model = @app.update(model, @app.WriteColumnWidthDraftChanged("128"))
  model = @app.update(model, @app.WriteRowHeightDraftChanged("36"))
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
