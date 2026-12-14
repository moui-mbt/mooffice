///|
fn fixture_bytes() -> Bytes {
  @fs.read_file_to_bytes("fixtures/mooffice-mowrite-m5.docx") catch {
    @fs.IOError(message) =>
      abort("MoWrite M5 screenshot fixture read failed: " + message)
  }
}

///|
fn fixture_model() -> @app.Model {
  @app.Model::new(
    initial_path="fixtures/mooffice-mowrite-m5.docx",
    initial_bytes=Some(fixture_bytes()),
  )
}

///|
fn find_until_table_hit(
  model : @app.Model,
  query : String,
  replacement : String,
) -> @app.Model {
  let mut current = @app.update(model, @app.ToggleWriteFindPanel)
  current = @app.update(current, @app.WriteFindQueryChanged(query))
  current = @app.update(current, @app.WriteFindReplacementChanged(replacement))
  let hits = current.write_m5_find_hits()
  let mut target = -1
  let mut index = 0
  while index < hits.length() {
    let hit = hits[index]
    if hit.page_index is Some(1) && hit.cell_address is Some(_) {
      target = index
      break
    }
    index = index + 1
  }
  if target < 0 {
    abort("MoWrite M5 screenshot fixture has no table hit on page 2")
  }
  let mut step = 0
  while step <= target {
    current = @app.update(current, @app.WriteFindNext)
    step = step + 1
  }
  current
}

///|
fn find_shot() -> @app.Model {
  find_until_table_hit(fixture_model(), "MoOffice", "OfficeM5")
}

///|
fn replace_shot() -> @app.Model {
  let found = find_until_table_hit(fixture_model(), "MoOffice", "OfficeM5")
  @app.update(found, @app.WriteReplaceCurrent)
}

///|
fn stats_shot() -> @app.Model {
  @app.update(fixture_model(), @app.ToggleWriteStatsPanel)
}

///|
fn narrow_shot() -> @app.Model {
  let mut current = @app.update(fixture_model(), @app.ToggleWriteFindPanel)
  current = @app.update(current, @app.WriteFindQueryChanged("跨页检索"))
  current = @app.update(current, @app.WriteFindNext)
  current = @app.update(current, @app.WriteFindNext)
  current
}

///|
fn seeded_model() -> @app.Model {
  match @env.get_env_var("MOWRITE_M5_SHOT") {
    Some("replace") => replace_shot()
    Some("stats") => stats_shot()
    Some("narrow") => narrow_shot()
    _ => find_shot()
  }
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
