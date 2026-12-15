///|
/// Fast batch renderer for the v2 visual audit. It renders the same public
/// `@shots.program_for_mode` state used by the reproducible `moui agent
/// screenshot` harness, but keeps one native build for many modes/sizes.
/// Final evidence is still captured through `moui agent screenshot/inspect`.
///
/// Usage:
///   moon run tools/screenshot_ui_v2_batch --target native -- \
///     --mode slide --width 1440 --height 900 --scale 2 --out /tmp/shot
///
/// Writes `<out>.rgba`, `<out>.meta`, `<out>.semantics.json` and
/// `<out>.diagnostics.json`. Convert the RGBA frame with:
///   convert -size WxH -depth 8 rgba:<out>.rgba <out>.png

///|
#borrow(path, data)
extern "C" fn ui_v2_write(path : Bytes, data : Bytes) -> Int32 = "ui_v2_write"

///|
struct Shot {
  width : Int32
  height : Int32
  row_bytes : Int32
  pixels : Bytes
}

///|
fn arg_value(args : Array[String], flag : String) -> String? {
  let mut index = 0
  while index < args.length() {
    if args[index] == flag && index + 1 < args.length() {
      return Some(args[index + 1])
    }
    index = index + 1
  }
  None
}

///|
fn write_or_abort(path : String, data : Bytes) -> Unit {
  if ui_v2_write(@utf8.encode(path[:], bom=false) + b"\x00", data) != 0 {
    abort("ui-v2 batch: could not write " + path)
  }
}

///|
fn parse_double_or(value : String?, fallback : Double) -> Double {
  match value {
    Some(text) =>
      try @strings.parse_double(text) catch {
        _ => fallback
      } noraise {
        parsed => parsed
      }
    None => fallback
  }
}

///|
fn main {
  let args = @env.args()
  let mode = arg_value(args, "--mode").unwrap_or("slide")
  let out = arg_value(args, "--out").unwrap_or("/tmp/ui-v2-shot")
  let width = parse_double_or(arg_value(args, "--width"), 1440.0)
  let height = parse_double_or(arg_value(args, "--height"), 900.0)
  let scale = parse_double_or(arg_value(args, "--scale"), 2.0)
  let environment = @core.Environment::neutral().with_system_scheme(@core.Light)
  let runtime = @runtime.new_program_with_dimensions(
    program=@shots.program_for_mode(mode),
    width~,
    height~,
    environment~,
  )
  let captured : Ref[Shot?] = Ref(None)
  let metrics = @core.SurfaceMetrics::from_logical(
    size=@core.Size::new(width~, height~),
    scale_factor=scale,
  )
  let target = @render.SkiaPresentTarget::new(description="ui-v2-batch", present=frame => {
    captured.val = Some({
      width: frame.width(),
      height: frame.height(),
      row_bytes: frame.row_bytes(),
      pixels: frame.pixels(),
    })
    true
  })
  let renderer = try @render.create_with_present_target(metrics, target) catch {
    _ => abort("ui-v2 batch: could not create the skia renderer")
  } noraise {
    renderer => renderer
  }
  runtime.set_text_system(renderer.text_system())
  ignore(renderer.render_frame(runtime.draw_frame()))
  let shot = match captured.val {
    Some(value) => value
    None => abort("ui-v2 batch: the renderer presented no frame")
  }
  write_or_abort(out + ".rgba", shot.pixels)
  let meta : String = "width=" +
    shot.width.to_string() +
    "\nheight=" +
    shot.height.to_string() +
    "\nrowBytes=" +
    shot.row_bytes.to_string() +
    "\nmode=" +
    mode +
    "\nlogicalWidth=" +
    width.to_string() +
    "\nlogicalHeight=" +
    height.to_string() +
    "\n"
  write_or_abort(out + ".meta", @utf8.encode(meta[:], bom=false))
  let snapshot = runtime.inspector_snapshot()
  write_or_abort(
    out + ".semantics.json",
    @utf8.encode(snapshot.to_json().stringify(), bom=false),
  )
  let diagnostics = runtime.drain_diagnostics()
  write_or_abort(
    out + ".diagnostics.json",
    @utf8.encode(@json.to_json(diagnostics).stringify(), bom=false),
  )
  runtime.destroy()
  renderer.dispose()
}
