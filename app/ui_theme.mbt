///|
/// Central MoOffice UI tokens. Business colors and renderer colors stay in
/// their engines; this module only owns application chrome, controls, and
/// semantic feedback colors.

///|
fn ui_bg() -> @core.Color {
  @core.Color::rgba(r=244.0 / 255.0, g=246.0 / 255.0, b=249.0 / 255.0)
}

///|
fn ui_surface() -> @core.Color {
  @core.Color::white()
}

///|
fn ui_surface_alt() -> @core.Color {
  @core.Color::rgba(r=248.0 / 255.0, g=250.0 / 255.0, b=252.0 / 255.0)
}

///|
fn ui_accent() -> @core.Color {
  @core.Color::rgba(r=13.0 / 255.0, g=122.0 / 255.0, b=199.0 / 255.0)
}

///|
fn ui_text() -> @core.Color {
  @core.Color::rgba(r=31.0 / 255.0, g=41.0 / 255.0, b=55.0 / 255.0)
}

///|
fn ui_text_muted() -> @core.Color {
  @core.Color::rgba(r=100.0 / 255.0, g=116.0 / 255.0, b=139.0 / 255.0)
}

///|
fn ui_border() -> @core.Color {
  @core.Color::rgba(r=229.0 / 255.0, g=234.0 / 255.0, b=240.0 / 255.0)
}

///|
fn ui_selected() -> @core.Color {
  @core.Color::rgba(r=234.0 / 255.0, g=243.0 / 255.0, b=251.0 / 255.0)
}

///|
fn ui_success_text() -> @core.Color {
  @core.Color::rgba(r=47.0 / 255.0, g=125.0 / 255.0, b=79.0 / 255.0)
}

///|
fn ui_success_bg() -> @core.Color {
  @core.Color::rgba(r=232.0 / 255.0, g=245.0 / 255.0, b=237.0 / 255.0)
}

///|
fn ui_warning_text() -> @core.Color {
  @core.Color::rgba(r=154.0 / 255.0, g=91.0 / 255.0, b=19.0 / 255.0)
}

///|
fn ui_warning_bg() -> @core.Color {
  @core.Color::rgba(r=255.0 / 255.0, g=244.0 / 255.0, b=229.0 / 255.0)
}

///|
fn ui_error_text() -> @core.Color {
  @core.Color::rgba(r=163.0 / 255.0, g=58.0 / 255.0, b=58.0 / 255.0)
}

///|
fn ui_error_bg() -> @core.Color {
  @core.Color::rgba(r=253.0 / 255.0, g=236.0 / 255.0, b=236.0 / 255.0)
}

///|
fn ui_border_style() -> @core.BorderStyle {
  @core.BorderStyle::new(brush=@core.Brush::Solid(ui_border()), width=1.0)
}

///|
fn ui_colored_border_style(color : @core.Color) -> @core.BorderStyle {
  @core.BorderStyle::new(brush=@core.Brush::Solid(color), width=1.0)
}

///|
fn ui_theme() -> @core.Theme {
  let palette = @core.ColorPalette::from_seed(
    primary=ui_accent(),
    @core.ColorScheme::Light,
    foreground=ui_text(),
    background=ui_bg(),
    surface=ui_surface(),
    surface_variant=ui_surface_alt(),
    outline=ui_border(),
    muted=ui_text_muted(),
  )
  @views.theme(base=@views.desktop_light_theme(), palette~)
}

///|
fn ui_compact(width : Double) -> Bool {
  width < 1100.0
}

///|
fn ui_narrow(width : Double) -> Bool {
  width < 900.0
}

///|
fn ui_toolbar_height() -> Double {
  44.0
}

///|
fn ui_secondary_toolbar_height() -> Double {
  40.0
}

///|
fn ui_details_visible(model : Model, width : Double) -> Bool {
  let _ = width
  model.ui_details_open
}

///|
fn ui_details_height(width : Double) -> Double {
  if width < 1000.0 {
    120.0
  } else if width < 1400.0 {
    82.0
  } else {
    44.0
  }
}

///|
fn sheet_details_height(width : Double) -> Double {
  let _ = width
  132.0
}

///|
fn write_details_height(width : Double) -> Double {
  let _ = width
  80.0
}

///|
fn ui_format_bar_height() -> Double {
  44.0
}

///|
fn write_format_bar_height(width : Double) -> Double {
  if ui_narrow(width) {
    80.0
  } else {
    ui_format_bar_height()
  }
}

///|
fn ui_title_height() -> Double {
  48.0
}

///|
fn ui_status_height() -> Double {
  28.0
}

///|
fn ui_sidebar_width(width : Double) -> Double {
  if ui_narrow(width) {
    132.0
  } else if ui_compact(width) {
    164.0
  } else {
    196.0
  }
}

///|
fn ui_inspector_width(width : Double) -> Double {
  if ui_narrow(width) {
    232.0
  } else if ui_compact(width) {
    264.0
  } else {
    304.0
  }
}

///|
fn ui_sheet_panel_width(width : Double) -> Double {
  if ui_narrow(width) {
    232.0
  } else if ui_compact(width) {
    264.0
  } else {
    304.0
  }
}

///|
fn ui_group_label(label : String, width : Double) -> @moui.View[Msg] {
  @views.text(
    label,
    role=@views.TextRole::Overline,
    width~,
    height=24.0,
    align=@core.TextAlign::TextStart,
  ).foreground(ui_text_muted())
}

///|
fn ui_group_divider() -> @moui.View[Msg] {
  @views.container(
    @views.text("", role=@views.TextRole::Caption, width=1.0, height=20.0),
    width=1.0,
    height=20.0,
    background=ui_border(),
    padding=0.0,
  )
}

///|
fn ui_panel_header(
  label : String,
  open : Bool,
  message : Msg,
  width : Double,
) -> @moui.View[Msg] {
  @views.container(
    @views.row(
      [
        @views.container(
          @views.text("", role=@views.TextRole::Caption, width=3.0, height=18.0),
          width=3.0,
          height=18.0,
          background=if open { ui_accent() } else { ui_border() },
          corner_radius=2.0,
          padding=0.0,
        ),
        @views.text(
          label,
          role=@views.TextRole::Overline,
          width=(width - 82.0).max(40.0),
          height=24.0,
          align=@core.TextAlign::TextStart,
        ),
        @views.text(
          if open {
            "收起 ▾"
          } else {
            "展开 ▸"
          },
          role=@views.TextRole::Caption,
          width=58.0,
          height=24.0,
          align=@core.TextAlign::TextEnd,
        ).foreground(ui_text_muted()),
      ],
      spacing=8.0,
      justify=@views.MainAlign::Between,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=32.0,
    background=if open { ui_surface() } else { ui_surface_alt() },
    corner_radius=6.0,
    padding=4.0,
  ).on_tap(message)
}

///|
fn ui_empty_note(label : String, width : Double) -> @moui.View[Msg] {
  @views.container(
    @views.text(
      label,
      role=@views.TextRole::Caption,
      width=(width - 16.0).max(40.0),
      height=34.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(ui_text_muted()),
    width~,
    background=ui_surface_alt(),
    corner_radius=6.0,
    padding=8.0,
  )
}

///|
fn ui_save_status_label(model : Model) -> String {
  let (dirty, status) = match model.kind {
    MoSlide => (model.dirty, model.status)
    MoSheet => (model.sheet_state.dirty, model.sheet_state.status)
    MoWrite => (model.write_state.dirty, model.write_state.status)
  }
  if status.contains("保存中") {
    "保存中"
  } else if status.contains("保存失败") ||
    status.contains("序列化失败") {
    "保存失败"
  } else if dirty {
    "未保存"
  } else {
    "已保存"
  }
}

///|
fn ui_save_status_color(model : Model) -> @core.Color {
  let label = ui_save_status_label(model)
  if label == "保存失败" {
    ui_error_text()
  } else if label == "未保存" || label == "保存中" {
    ui_warning_text()
  } else {
    ui_success_text()
  }
}

///|
fn ui_save_status_bg(model : Model) -> @core.Color {
  let label = ui_save_status_label(model)
  if label == "保存失败" {
    ui_error_bg()
  } else if label == "未保存" || label == "保存中" {
    ui_warning_bg()
  } else {
    ui_success_bg()
  }
}

///|
fn ui_basename(path : String) -> String {
  if path == "" {
    return ""
  }
  let mut name = ""
  for part in path.split("/") {
    let text = part.to_owned()
    if text != "" {
      name = text
    }
  }
  let mut result = ""
  for part in name.split("\\") {
    let text = part.to_owned()
    if text != "" {
      result = text
    }
  }
  if result != "" {
    result
  } else if name != "" {
    name
  } else {
    path
  }
}

///|
/// Clamp free-form status/preview text to a fixed character budget. MoUI text
/// boxes treat explicit widths as minimums, so status bars and compact lists
/// need the content itself to stay short.
fn ui_truncate_chars(text : String, max_chars : Int32) -> String {
  let chars = text.to_array()
  if chars.length() <= max_chars {
    text
  } else {
    String::from_array(chars[0:max_chars]) + "…"
  }
}

///|
fn ui_workspace_subtitle(model : Model) -> String {
  match model.kind {
    MoSlide =>
      "演示文稿 · 第 " +
      (model.selected + 1).to_string() +
      " 页 / " +
      document_slide_count(model).to_string()
    MoSheet => {
      let names = model.sheet_names()
      let active = model.active_sheet_index()
      let name = if active >= 0 && active < names.length() {
        names[active]
      } else {
        "未命名工作表"
      }
      "电子表格 · " + name
    }
    MoWrite =>
      "文档 · 第 " +
      (model.write_page_index() + 1).to_string() +
      " 页 / " +
      model.write_page_count().to_string()
  }
}

///|
fn ui_document_display_name(model : Model) -> String {
  let path = match model.kind {
    MoSlide => model.source_path
    MoSheet => model.sheet_state.source_path
    MoWrite => model.write_state.source_path
  }
  if path != "" {
    let name = ui_basename(path)
    if name != "" {
      return name
    }
  }
  match model.kind {
    MoSlide => "mooffice-demo.pptx"
    MoSheet => "mooffice-demo.xlsx"
    MoWrite => "mooffice-demo.docx"
  }
}

///|
fn ui_short_selection(model : Model) -> String {
  match model.kind {
    MoSlide =>
      match model.selected_shape() {
        Some(shape) => shape_kind_label(shape.kind)
        None => "未选择对象"
      }
    MoSheet => model.sheet_selection_address()
    MoWrite =>
      match model.write_selected_run_address() {
        Some(address) => address
        None =>
          match model.write_selected_paragraph_address() {
            Some(address) => address
            None => "未选择文本"
          }
      }
  }
}
