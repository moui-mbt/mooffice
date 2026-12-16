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
/// Linux system clipboard bridge. MoUI's Linux backend exposes synchronous
/// text read/write against the active window context, so failures can be
/// reported to the sheet UI instead of pretending the write succeeded.
fn linux_clipboard_bridge() -> @app.ClipboardBridge {
  {
    available: () => @window_linux.clipboard_available(),
    read_text: () => {
      if !@window_linux.clipboard_available() {
        return Err("Linux 系统剪贴板不可用")
      }
      match @window_linux.read_clipboard_text() {
        Some(text) => Ok(text)
        None => Err("Linux 系统剪贴板没有文本")
      }
    },
    write_text: text => {
      if @window_linux.write_clipboard_text(text) {
        Ok(())
      } else {
        Err("Linux 系统剪贴板写入失败")
      }
    },
  }
}

///|
fn main {
  let args = @env.args()
  let initial_path = if args.length() > 1 { args[1] } else { "" }
  let initial_bytes = read_initial_bytes(initial_path)
  let clipboard = linux_clipboard_bridge()
  let timer = @platform_host.linux_timer_source()
  let window_controls = @services.WindowControlSource::new()
  let runtime = @runtime.new_program_with_dimensions(
    program=@app.program_with_file(
      initial_path~,
      initial_bytes~,
      save=write_saved_bytes,
      clipboard=Some(clipboard),
      timer=Some(timer),
      window_controls=Some(window_controls),
      environment=@platform_host.app_environment(),
    ),
    width=1200.0,
    height=760.0,
  )
  @apphost.run_app("MoOffice", runtime)
  .render_all(
    @render_skia.from_env(platform=@render_skia.NativeGpuPlatform::Linux),
  )
  .backend(
    @platform_host.entry(
      options=@platform_host.LinuxHostAppOptions::new(
        window_controls=Some(window_controls),
      ),
    ),
  )
  .run()
}
