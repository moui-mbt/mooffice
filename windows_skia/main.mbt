///|
fn read_initial_bytes(path : String) -> Bytes? {
  if path == "" {
    return None
  }
  let bytes = @fs.read_file_to_bytes(path) catch {
    @fs.IOError(message) => {
      println("无法打开 \{path}: \{message}")
      return None
    }
  }
  Some(bytes)
}

///|
fn write_saved_bytes(
  path : String,
  bytes : FixedArray[Byte],
) -> Result[Unit, String] {
  @fs.write_bytes_to_file(path, Bytes::from_array(bytes)) catch {
    @fs.IOError(message) => return Err(message)
  }
  Ok(())
}

///|
fn main {
  let args = @env.args()
  let initial_path = if args.length() > 1 { args[1] } else { "" }
  let initial_bytes = read_initial_bytes(initial_path)
  let timer = @platform_host.windows_timer_source()
  let window_controls = @services.WindowControlSource::new()
  let runtime = @runtime.new_program_with_dimensions(
    program=@app.program_with_file(
      initial_path~,
      initial_bytes~,
      save=write_saved_bytes,
      timer=Some(timer),
      window_controls=Some(window_controls),
      environment=@platform_host.app_environment(),
    ),
    width=1200.0,
    height=760.0,
  )
  @apphost.run_app("MoOffice", runtime)
  .render_all(
    @render_skia.from_env(platform=@render_skia.NativeGpuPlatform::Windows),
  )
  .backend(
    @platform_host.entry(
      options=@platform_host.WindowsHostAppOptions::new(
        window_controls=Some(window_controls),
      ),
    ),
  )
  .run()
}
