///|
fn sheet_m5_screenshot_key(key : String, shift : Bool) -> @app.CanvasKeyInput {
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
fn select_rect(
  model : @app.Model,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> @app.Model {
  let mut current = @app.update(model, @app.SelectCell(last_row, last_col))
  let mut row = last_row
  while row > first_row {
    current = @app.update(
      current,
      @app.SheetKey(sheet_m5_screenshot_key("ArrowUp", true)),
    )
    row = row - 1
  }
  let mut col = last_col
  while col > first_col {
    current = @app.update(
      current,
      @app.SheetKey(sheet_m5_screenshot_key("ArrowLeft", true)),
    )
    col = col - 1
  }
  current
}

///|
/// Reproducible MoSheet M5 capture state. Everything is seeded through public
/// Msg/update: load the checked-in fixture (active M5 sheet), sort the real
/// A1:D5 CJK table ascending by key column B, find the CJK term 苹果派 at F6,
/// then re-select the table and apply a view-only filter on A that keeps 华东
/// and hides 3 rows. F6 is outside the filtered data rows, so the find hit,
/// the 华东 data row, and the filter state are visible together without
/// screenshot-only data.
fn seeded_model() -> @app.Model {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-sheet-m5.xlsx") catch {
    @fs.IOError(message) => abort("M5 sheet fixture read failed: " + message)
  }
  let mut model = @app.Model::new(
    initial_path="fixtures/mooffice-sheet-m5.xlsx",
    initial_bytes=Some(bytes),
  )
  model = select_rect(model, 1, 1, 5, 4)
  model = @app.update(model, @app.SheetToggleSortPanel(true))
  model = @app.update(model, @app.SheetSortKeyChanged(2))
  model = @app.update(model, @app.SheetSortAscending)
  model = @app.update(model, @app.SheetApplySort)
  model = @app.update(model, @app.SheetToggleFindPanel(true))
  model = @app.update(model, @app.SheetFindQueryChanged("苹果派"))
  model = @app.update(model, @app.SheetReplaceDraftChanged("橘子"))
  model = @app.update(model, @app.SheetFindNext)
  model = @app.update(model, @app.SheetFindNext)
  model = select_rect(model, 1, 1, 5, 4)
  model = @app.update(model, @app.SheetToggleFilterPanel(true))
  model = @app.update(model, @app.SheetFilterColumnChanged(1))
  model = @app.update(model, @app.SheetToggleFilterValue("华南"))
  model = @app.update(model, @app.SheetToggleFilterValue("华北"))
  model = @app.update(model, @app.SheetToggleFilterValue("西南"))
  model = @app.update(model, @app.SheetApplyFilter)
  model = @app.update(model, @app.SheetFilterPickerExpanded(true))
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
