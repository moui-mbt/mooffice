///|
fn subtitle_center(model : @app.Model) -> @core.Point? {
  let document = match model.document_opt() {
    Some(document) => document
    None => return None
  }
  let slide = document.slide_at(0) catch { _ => return None }
  let mut shape : @engine.MoShape? = None
  for candidate in slide.shapes {
    if candidate.id == 3 {
      shape = Some(candidate)
    }
  }
  let shape = match shape {
    Some(shape) => shape
    None => return None
  }
  let frame = @core.Rect::new(x=0.0, y=0.0, width=872.0, height=548.0)
  let scale = @renderer.fit_scale(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
    28.0,
  )
  let page = @renderer.slide_rect(
    document.slide_width_emu(),
    document.slide_height_emu(),
    frame,
  )
  Some(
    @core.Point::new(
      x=page.origin.x +
        (shape.frame.x_emu + shape.frame.cx_emu / 2L).to_double() * scale,
      y=page.origin.y +
        (shape.frame.y_emu + shape.frame.cy_emu / 2L).to_double() * scale,
    ),
  )
}

///|
/// Seed the M2 capture through public `Msg`/`update` only:
/// 1. click the mixed-run subtitle on slide 1 and select run 2 (`r2`, teal
///    italic), so the text inspector shows one concrete run;
/// 2. export the current in-memory presentation to a real PDF and keep the
///    status bar showing path/pages/bytes.
fn seeded_model() -> @app.Model {
  let model = @app.update(@app.Model::new(), @app.SelectSlide(0))
  let center = match subtitle_center(model) {
    Some(point) => point
    None => return model
  }
  let down = @app.update(
    model,
    @app.CanvasPointer({
      x: center.x,
      y: center.y,
      width: 872.0,
      height: 548.0,
      phase: @core.Down,
      shift: false,
    }),
  )
  let selected = @app.update(
    down,
    @app.CanvasPointer({
      x: center.x,
      y: center.y,
      width: 872.0,
      height: 548.0,
      phase: @core.Up,
      shift: false,
    }),
  )
  let run_selected = @app.update(selected, @app.SelectRun(0, 1))
  let save : (String, FixedArray[Byte]) -> Result[Unit, String] = (path, bytes) => {
    let pdf_bytes = Bytes::from_array(bytes)
    @fs.write_bytes_to_file(path, pdf_bytes) catch {
      @fs.IOError(message) => return Err(message)
    }
    @fs.write_bytes_to_file("docs/evidence/moslide-m2.pdf", pdf_bytes) catch {
      @fs.IOError(message) => return Err(message)
    }
    Ok(())
  }
  @app.update_with_save(run_selected, @app.ExportPdf, save)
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
