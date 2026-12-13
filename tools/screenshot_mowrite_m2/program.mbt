///|
/// Reproducible MoWrite M2 capture state. Load the checked-in programmatic
/// fixture, navigate to page 3, select the real 3x3 table cell
/// `tbl[1]/tr[2]/tc[2]`, edit its CJK run, then export the current in-memory
/// DOCX to a real PDF through the native engine seam. The PDF callback writes
/// both the demo output and the evidence copy, so the status bar path is real.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-demo.docx") catch {
    @fs.IOError(message) => abort("mowrite fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-demo.docx",
    initial_bytes=Some(bytes),
  )
  model = @app.update(model, @app.SelectWritePage(2))
  model = @app.update(model, @app.SelectWriteCell(0, 1, 1))
  model = @app.update(model, @app.StartWriteParagraphEdit)
  model = @app.update(
    model,
    @app.WriteDraftChanged("单元格2-2 已编辑 · M2 Skia"),
  )
  model = @app.update(model, @app.CommitWriteParagraph)
  model = @app.update(model, @app.WriteToggleBold)
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    let payload = Bytes::from_array(bytes)
    let evidence : Result[Unit, String] = try {
      @fs.write_bytes_to_file("docs/evidence/mowrite-m2.pdf", payload)
      Ok(())
    } catch {
      @fs.IOError(message) => Err(message)
    }
    match evidence {
      Ok(_) => ()
      Err(message) => return Err(message)
    }
    let output : Result[Unit, String] = try {
      @fs.write_bytes_to_file(path, payload)
      Ok(())
    } catch {
      @fs.IOError(message) => Err(message)
    }
    output
  }
  @app.update_with_save(model, @app.ExportPdf, save)
}

///|
pub fn program() -> @moui.Program[@app.Model, @app.Msg] {
  let initial = seeded_model()
  @moui.Program::new_with_environment(
    init=() => (initial, @moui.Effect::none()),
    update=(model, message) => {
      let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (
        path,
        bytes,
      ) => {
        let payload = Bytes::from_array(bytes)
        let result : Result[Unit, String] = try {
          @fs.write_bytes_to_file(path, payload)
          Ok(())
        } catch {
          @fs.IOError(message) => Err(message)
        }
        result
      }
      (@app.update_with_save(model, message, save), @moui.Effect::none())
    },
    view=(model, environment) => @app.view(model, environment.viewport_size()),
  )
}
