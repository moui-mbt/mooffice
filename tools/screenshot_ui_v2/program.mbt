///|
/// Reproducible UI-overhaul captures. The desired workspace/panel is selected
/// with `MOOFFICE_UI_SHOT`; every state transition goes through the public
/// `Msg`/`update` path. No screenshot-only drawing or placeholder data is used.
fn read_fixture(path : String) -> Bytes {
  @fs.read_file_to_bytes(path) catch {
    @fs.IOError(message) =>
      abort("UI screenshot fixture read failed: " + message)
  }
}

///|
fn seeded_sheet(path : String) -> @app.Model {
  @app.Model::new(initial_path=path, initial_bytes=Some(read_fixture(path)))
}

///|
fn seeded_write(path : String) -> @app.Model {
  @app.Model::new(initial_path=path, initial_bytes=Some(read_fixture(path)))
}

///|
fn slide_shape_center(model : @app.Model, shape_id : Int32) -> @core.Point? {
  let document = match model.document_opt() {
    Some(document) => document
    None => return None
  }
  let slide = document.slide_at(0) catch { _ => return None }
  let mut shape : @engine.MoShape? = None
  for candidate in slide.shapes {
    if candidate.id == shape_id {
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
fn select_slide_subtitle(model : @app.Model) -> @app.Model {
  let center = match slide_shape_center(model, 3) {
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
  @app.update(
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
}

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
fn seeded_m5_sheet(open_details : Bool) -> @app.Model {
  let mut model = seeded_sheet("fixtures/mooffice-sheet-m5.xlsx")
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
  if @env.get_env_var("MOOFFICE_UI_M5_PICKER").unwrap_or("") == "open" {
    model = @app.update(model, @app.SheetFilterPickerExpanded(true))
  }
  if open_details {
    model = @app.update(model, @app.ToggleUiDetails)
  }
  model
}

///|
pub fn seeded_model(mode : String) -> @app.Model {
  match mode {
    "slide" => @app.Model::new()
    "slide-inspector" => select_slide_subtitle(@app.Model::new())
    "slide-details" =>
      @app.update(
        select_slide_subtitle(@app.Model::new()),
        @app.ToggleUiDetails,
      )
    "slide-insert" => @app.update(@app.Model::new(), @app.SelectRibbonTab(1))
    "slide-animation" => {
      let mut model = select_slide_subtitle(@app.Model::new())
      model = @app.update(model, @app.ToggleAnimationInspector)
      @app.update(model, @app.SelectRibbonTab(2))
    }
    "slide-transition" => {
      let mut model = @app.Model::new()
      model = @app.update(model, @app.ToggleTransitionInspector)
      @app.update(model, @app.SelectRibbonTab(2))
    }
    "slide-present" => @app.update(@app.Model::new(), @app.SelectRibbonTab(3))
    "sheet" => {
      let mut model = @app.update(
        @app.Model::new(),
        @app.SwitchDocument(@app.MoSheet),
      )
      model = @app.update(model, @app.SelectSheet(1))
      @app.update(model, @app.SelectCell(4, 1))
    }
    "sheet-advanced" => {
      let mut model = seeded_sheet("fixtures/mooffice-sheet-m4.xlsx")
      model = @app.update(model, @app.SelectCell(4, 2))
      model = @app.update(
        model,
        @app.SheetKey(sheet_m5_screenshot_key("ArrowLeft", true)),
      )
      model = @app.update(model, @app.ToggleUiDetails)
      model = @app.update(model, @app.SheetToggleCfPanel(true))
      model = @app.update(model, @app.SheetToggleFreezePanel(true))
      model = @app.update(model, @app.SheetToggleValidationPanel(true))
      @app.update(model, @app.SheetToggleCommentPanel(true))
    }
    "sheet-data" => {
      let mut model = seeded_sheet("fixtures/mooffice-sheet-m4.xlsx")
      model = @app.update(model, @app.SelectCell(4, 2))
      model = @app.update(model, @app.SheetToggleCfPanel(true))
      model = @app.update(model, @app.SheetToggleFreezePanel(true))
      @app.update(model, @app.SelectRibbonTab(2))
    }
    "sheet-data-validation" => {
      let mut model = seeded_sheet("fixtures/mooffice-sheet-m4.xlsx")
      model = @app.update(model, @app.SelectCell(4, 2))
      model = @app.update(model, @app.SheetToggleValidationPanel(true))
      @app.update(model, @app.SelectRibbonTab(2))
    }
    "sheet-m5" => seeded_m5_sheet(true)
    "sheet-m5-data" =>
      @app.update(seeded_m5_sheet(false), @app.SelectRibbonTab(2))
    "sheet-view" => {
      let mut model = @app.update(
        @app.Model::new(),
        @app.SwitchDocument(@app.MoSheet),
      )
      model = @app.update(model, @app.SelectSheet(1))
      @app.update(model, @app.SelectRibbonTab(3))
    }
    "write" => seeded_write("fixtures/mooffice-demo.docx")
    "write-details" =>
      @app.update(
        seeded_write("fixtures/mooffice-demo.docx"),
        @app.ToggleUiDetails,
      )
    "write-tables" => {
      let mut model = seeded_write("fixtures/mooffice-mowrite-m4.docx")
      let table = match model.write_tables().get(0) {
        Some(table) => table
        None => abort("MoWrite table fixture has no content table")
      }
      let cell = match table.origin_cell_at(2, 2) {
        Some(cell) => cell
        None => abort("MoWrite table fixture merged origin is missing")
      }
      let page = match cell.page_index {
        Some(index) => index - 1
        None => 2
      }
      model = @app.update(model, @app.SelectWritePage(page))
      model = @app.update(model, @app.SelectWriteCell(0, 2, 2))
      model = @app.update(model, @app.ToggleWriteStructurePanel)
      model = @app.update(model, @app.ToggleWriteFormatPanel)
      @app.update(model, @app.SelectRibbonTab(1))
    }
    "write-page" => {
      let mut model = seeded_write("fixtures/mooffice-demo.docx")
      model = @app.update(model, @app.ToggleWritePageSetup)
      @app.update(model, @app.SelectRibbonTab(2))
    }
    "write-header-footer" => {
      let mut model = seeded_write("fixtures/mooffice-demo.docx")
      model = @app.update(model, @app.ToggleWriteHeaderFooter)
      @app.update(model, @app.SelectRibbonTab(1))
    }
    "write-find" => {
      let mut model = seeded_write("fixtures/mooffice-demo.docx")
      model = @app.update(model, @app.ToggleWriteFindPanel)
      model = @app.update(model, @app.WriteFindQueryChanged("MoOffice"))
      @app.update(model, @app.WriteFindNext)
    }
    "write-stats" => {
      let model = seeded_write("fixtures/mooffice-demo.docx")
      @app.update(model, @app.ToggleWriteStatsPanel)
    }
    "write-insert" =>
      @app.update(
        seeded_write("fixtures/mooffice-demo.docx"),
        @app.SelectRibbonTab(1),
      )
    "write-layout" =>
      @app.update(
        seeded_write("fixtures/mooffice-demo.docx"),
        @app.SelectRibbonTab(2),
      )
    "write-view" =>
      @app.update(
        seeded_write("fixtures/mooffice-demo.docx"),
        @app.SelectRibbonTab(3),
      )
    _ => @app.Model::new()
  }
}

///|
pub fn program_for_mode(mode : String) -> @moui.Program[@app.Model, @app.Msg] {
  let initial = seeded_model(mode)
  @moui.Program::new_with_environment(
    init=() => (initial, @moui.Effect::none()),
    update=(model, message) => {
      (@app.update(model, message), @moui.Effect::none())
    },
    view=(model, environment) => @app.view(model, environment.viewport_size()),
  )
}

///|
pub fn program() -> @moui.Program[@app.Model, @app.Msg] {
  program_for_mode(@env.get_env_var("MOOFFICE_UI_SHOT").unwrap_or("slide"))
}
