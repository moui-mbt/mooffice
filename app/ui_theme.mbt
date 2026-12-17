///|
/// Central MoOffice UI tokens. Business colors and renderer colors stay in
/// their engines; this module only owns application chrome, controls, and
/// semantic feedback colors.

///|
fn ui_bg() -> @core.Color {
  @core.Color::rgba(r=243.0 / 255.0, g=243.0 / 255.0, b=243.0 / 255.0)
}

///|
fn ui_surface() -> @core.Color {
  @core.Color::white()
}

///|
fn ui_surface_alt() -> @core.Color {
  @core.Color::rgba(r=250.0 / 255.0, g=250.0 / 255.0, b=250.0 / 255.0)
}

///|
fn ui_accent() -> @core.Color {
  @core.Color::rgba(r=15.0 / 255.0, g=108.0 / 255.0, b=189.0 / 255.0)
}

///|
fn ui_text() -> @core.Color {
  @core.Color::rgba(r=32.0 / 255.0, g=31.0 / 255.0, b=30.0 / 255.0)
}

///|
fn ui_text_muted() -> @core.Color {
  @core.Color::rgba(r=96.0 / 255.0, g=94.0 / 255.0, b=92.0 / 255.0)
}

///|
fn ui_border() -> @core.Color {
  @core.Color::rgba(r=217.0 / 255.0, g=217.0 / 255.0, b=217.0 / 255.0)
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
fn ui_warning_text() -> @core.Color {
  @core.Color::rgba(r=154.0 / 255.0, g=91.0 / 255.0, b=19.0 / 255.0)
}

///|
fn ui_error_text() -> @core.Color {
  @core.Color::rgba(r=163.0 / 255.0, g=58.0 / 255.0, b=58.0 / 255.0)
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
fn ui_toolbar_height(width : Double) -> Double {
  ui_ribbon_tab_height() + ui_ribbon_band_height(width) + 1.0
}

///|
fn ui_details_visible(model : Model, width : Double) -> Bool {
  let _ = width
  model.ui_details_open
}

///|
fn ui_details_height(width : Double) -> Double {
  let _ = width
  84.0
}

///|
fn write_details_height(width : Double) -> Double {
  let _ = width
  84.0
}

///|
fn ui_formula_bar_height() -> Double {
  36.0
}

///|
fn ui_title_height() -> Double {
  40.0
}

///|
fn ui_status_height() -> Double {
  26.0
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
    @views.text("", role=@views.TextRole::Caption, width=1.0, height=40.0),
    width=1.0,
    height=40.0,
    background=ui_border(),
    padding=0.0,
  )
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

///|
fn ui_accent_soft() -> @core.Color {
  @core.Color::rgba(r=234.0 / 255.0, g=243.0 / 255.0, b=251.0 / 255.0)
}

///|
fn ui_canvas_desk() -> @core.Color {
  @core.Color::rgba(r=230.0 / 255.0, g=230.0 / 255.0, b=230.0 / 255.0)
}

///|
fn ui_transparent() -> @core.Color {
  @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)
}

///|
/// Shared desktop spacing scale. New chrome, task panes, and controls use
/// these values instead of one-off 3/5/7/9 paddings.
fn ui_gap_xs() -> Double {
  4.0
}

///|
fn ui_gap_sm() -> Double {
  8.0
}

///|
fn ui_gap_md() -> Double {
  12.0
}

///|
fn ui_gap_2xl() -> Double {
  24.0
}

///|
fn ui_radius_control() -> Double {
  4.0
}

///|
fn ui_control_height() -> Double {
  28.0
}

///|
fn ui_ribbon_tab_height() -> Double {
  32.0
}

///|
fn ui_ribbon_band_height(width : Double) -> Double {
  if ui_compact_ribbon(width) {
    64.0
  } else {
    84.0
  }
}

///|
fn ui_vertical_divider(height : Double) -> @moui.View[Msg] {
  @views.container(
    @views.text("", role=@views.TextRole::Caption, width=1.0, height=1.0),
    width=1.0,
    height=height.max(1.0),
    background=ui_border(),
    padding=0.0,
  )
}

///|
fn ui_section_divider(width : Double) -> @moui.View[Msg] {
  @views.divider(
    axis=@core.Axis::Horizontal,
    thickness=1.0,
    color=ui_border(),
    inset=0.0,
  ).frame(width=width.max(1.0), max_height=1.0)
}

///|
/// A quiet navigation row. Selection is a pale surface plus a 2 DIP accent
/// stripe; there is no repeated full card border.
fn ui_rail_row(
  child : @moui.View[Msg],
  width : Double,
  height : Double,
  selected : Bool,
  message : Msg,
  padding~ : Double = 4.0,
) -> @moui.View[Msg] {
  let stripe_height = (height - padding * 2.0).max(12.0)
  @views.container(
    @views.row(
      [
        @views.container(
          @views.text("", role=@views.TextRole::Caption, width=2.0, height=1.0),
          width=2.0,
          height=stripe_height,
          background=if selected { ui_accent() } else { ui_transparent() },
          corner_radius=1.0,
          padding=0.0,
        ),
        @views.container(child, width=(width - 14.0).max(40.0), padding=0.0),
      ],
      spacing=4.0,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height~,
    background=if selected { ui_selected() } else { ui_transparent() },
    corner_radius=0.0,
    padding~,
  )
  .on_tap(message)
  .semantics_selected(selected~)
}

///|
fn ui_disabled_text() -> @core.Color {
  ui_text_muted().multiply_alpha(0.48)
}

///|
fn ui_compact_ribbon(width : Double) -> Bool {
  width < 1100.0
}

///|
/// MoUI 0.10.7 joins Lucide path elements without resetting the current
/// point. These overrides keep the vendored dependency untouched while
/// restoring the absolute move before each polyline tail.
let ui_lucide_icon_overrides : Array[(String, String)] = [
  (
    "upload", "M12 3v12 M17 8l-5-5-5 5 M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4",
  ),
  (
    "download", "M12 15V3 M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4 M7 10l5 5 5-5",
  ),
  ("arrow-right", "M5 12h14 M12 5l7 7-7 7"),
  (
    "pencil", "M21.174 6.812a1 1 0 0 0-3.986-3.987L3.842 16.174a2 2 0 0 0-.5.83l-1.321 4.352a.5.5 0 0 0 .623.622l4.353-1.32a2 2 0 0 0 .83-.497z M15 5l4 4",
  ),
  (
    "image", "M5 3H19A2 2 0 0 1 21 5V19A2 2 0 0 1 19 21H5A2 2 0 0 1 3 19V5A2 2 0 0 1 5 3Z M7 9a2 2 0 1 0 4 0a2 2 0 1 0 -4 0 M21 15l-3.086-3.086a2 2 0 0 0-2.828 0L6 21",
  ),
  ("line-chart", "M3 3v16a2 2 0 0 0 2 2h16 M19 9l-5 5-4-4-3 3"),
  (
    "compass", "M2 12a10 10 0 1 0 20 0a10 10 0 1 0 -20 0 M16.24 7.76l-1.804 5.411a2 2 0 0 1-1.265 1.265L7.76 16.24l1.804-5.411a2 2 0 0 1 1.265-1.265z",
  ),
  (
    "move", "M12 2v20 M15 19l-3 3-3-3 M19 9l3 3-3 3 M2 12h20 M5 9l-3 3 3 3 M9 5l3-3 3 3",
  ),
  ("x", "M18 6 6 18 M6 6l12 12"),
]

///|
fn ui_lucide_icon_override(name : String) -> String? {
  for pair in ui_lucide_icon_overrides {
    if pair.0 == name {
      return Some(pair.1)
    }
  }
  None
}

///|
fn ui_icon(
  name : String,
  size~ : Double = 18.0,
  color~ : @core.Color = ui_text(),
  stroke_width~ : Double = 1.6,
  label~ : String = "",
) -> @moui.View[Msg] {
  match ui_lucide_icon_override(name) {
    Some(path) => {
      let markup = "<svg viewBox=\"0 0 24 24\"><path d=\"" + path + "\"/></svg>"
      let resolved_label = if label == "" { name } else { label }
      @views.icon_svg(
        markup,
        size~,
        color~,
        stroke_width~,
        label=resolved_label,
      )
    }
    None => @views.lucide_icon(name, size~, color~, stroke_width~, label~)
  }
}

///|
fn ui_ribbon_command(
  model : Model,
  id : String,
  label : String,
  icon : String,
  message : Msg,
  width~ : Double = 62.0,
  compact~ : Bool = false,
  compact_label~ : Bool = false,
  enabled~ : Bool = true,
  selected~ : Bool = false,
  primary~ : Bool = false,
  large~ : Bool = false,
) -> @moui.View[Msg] {
  let hovered = model.ui_ribbon_hover == id
  let command_width = if compact {
    if compact_label {
      48.0
    } else {
      34.0
    }
  } else if large {
    64.0
  } else {
    width
  }
  let command_height = if compact { 34.0 } else if large { 54.0 } else { 40.0 }
  let foreground = if !enabled {
    ui_disabled_text()
  } else if primary {
    ui_accent()
  } else if selected {
    ui_accent()
  } else {
    ui_text()
  }
  let background = if !enabled {
    @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)
  } else if primary {
    ui_accent_soft()
  } else if selected {
    ui_accent_soft()
  } else if hovered {
    ui_surface_alt()
  } else {
    @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)
  }
  let content = if compact && compact_label {
    @views.column(
      [
        ui_icon(icon, size=15.0, color=foreground, label~),
        @views.text(
          label,
          role=@views.TextRole::Overline,
          width=(command_width - 4.0).max(20.0),
          height=13.0,
          align=@core.TextAlign::TextCenter,
          ellipsis=true,
        ).foreground(foreground),
      ],
      spacing=0.0,
      align=@views.CrossAlign::Center,
    )
  } else if compact {
    @views.container(
      ui_icon(icon, size=17.0, color=foreground, label~),
      width=command_width,
      height=command_height,
      corner_radius=ui_radius_control(),
      padding=2.0,
    )
  } else if large {
    @views.column(
      [
        ui_icon(icon, size=26.0, color=foreground, label~),
        @views.text(
          label,
          role=@views.TextRole::Caption,
          width=(command_width - 6.0).max(20.0),
          height=14.0,
          align=@core.TextAlign::TextCenter,
          ellipsis=true,
        ).foreground(foreground),
      ],
      spacing=2.0,
      align=@views.CrossAlign::Center,
    )
  } else {
    @views.column(
      [
        ui_icon(icon, size=20.0, color=foreground, label~),
        @views.text(
          label,
          role=@views.TextRole::Caption,
          width=(command_width - 6.0).max(20.0),
          height=13.0,
          align=@core.TextAlign::TextCenter,
          ellipsis=true,
        ).foreground(foreground),
      ],
      spacing=1.0,
      align=@views.CrossAlign::Center,
    )
  }
  @views.container(
    content,
    width=command_width,
    height=command_height,
    background~,
    corner_radius=ui_radius_control(),
    padding=2.0,
  )
  .on_tap(message)
  .on_hover(hovered => RibbonHover(id, hovered))
  .semantics_selected(selected~)
  .semantics_description(label)
  .disabled(disabled=!enabled)
}

///|
/// Office-style small command: 16 px linear icon at the left and a single
/// 12 px label. Used for stacked secondary commands next to a large command.
fn ui_ribbon_command_small(
  model : Model,
  id : String,
  label : String,
  icon : String,
  message : Msg,
  width~ : Double = 104.0,
  enabled~ : Bool = true,
  selected~ : Bool = false,
  primary~ : Bool = false,
) -> @moui.View[Msg] {
  let hovered = model.ui_ribbon_hover == id
  let foreground = if !enabled {
    ui_disabled_text()
  } else if primary || selected {
    ui_accent()
  } else {
    ui_text()
  }
  let background = if !enabled {
    ui_transparent()
  } else if primary || selected {
    ui_accent_soft()
  } else if hovered {
    ui_surface_alt()
  } else {
    ui_transparent()
  }
  @views.container(
    @views.row(
      [
        ui_icon(icon, size=16.0, color=foreground, stroke_width=1.6, label~),
        @views.text(
          label,
          role=@views.TextRole::Caption,
          width=(width - 30.0).max(28.0),
          height=18.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(foreground),
      ],
      spacing=6.0,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=20.0,
    background~,
    corner_radius=ui_radius_control(),
    padding=2.0,
  )
  .on_tap(message)
  .on_hover(hovered => RibbonHover(id, hovered))
  .semantics_selected(selected~)
  .semantics_description(label)
  .disabled(disabled=!enabled)
}

///|
fn ui_ribbon_small_stack(
  commands : Array[@moui.View[Msg]],
  width : Double,
) -> @moui.View[Msg] {
  @views.container(
    @views.column(commands, spacing=0.0, align=@views.CrossAlign::Start),
    width~,
    padding=0.0,
  )
}

///|
fn ui_ribbon_group(
  title : String,
  commands : Array[@moui.View[Msg]],
  width : Double,
) -> @moui.View[Msg] {
  @views.column(
    [
      @views.row(
        commands,
        spacing=2.0,
        justify=@views.MainAlign::Center,
        align=@views.CrossAlign::Center,
      ),
      @views.text(
        title,
        role=@views.TextRole::Overline,
        width=(width - 8.0).max(30.0),
        height=12.0,
        align=@core.TextAlign::TextCenter,
        ellipsis=true,
      ).foreground(ui_text_muted()),
    ],
    spacing=0.0,
    align=@views.CrossAlign::Center,
  )
}

///|
fn ui_format_toggle(
  model : Model,
  id : String,
  label : String,
  message : Msg,
  width~ : Double = 30.0,
  active~ : Bool = false,
  enabled~ : Bool = true,
) -> @moui.View[Msg] {
  let hovered = model.ui_ribbon_hover == id
  @views.container(
    @views.text(
      label,
      role=@views.TextRole::Control,
      width=(width - 4.0).max(18.0),
      height=24.0,
      align=@core.TextAlign::TextCenter,
      ellipsis=true,
    ).foreground(
      if !enabled {
        ui_disabled_text()
      } else if active {
        ui_accent()
      } else {
        ui_text()
      },
    ),
    width~,
    height=30.0,
    background=if active {
      ui_accent_soft()
    } else if hovered && enabled {
      ui_surface_alt()
    } else {
      @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)
    },
    corner_radius=ui_radius_control(),
    padding=2.0,
  )
  .on_tap(message)
  .on_hover(hovered => RibbonHover(id, hovered))
  .semantics_selected(selected=active)
  .semantics_description(label)
  .disabled(disabled=!enabled)
}

///|
fn ui_color_toggle(
  model : Model,
  id : String,
  label : String,
  color : @core.Color,
  message : Msg,
  width~ : Double = 28.0,
  active~ : Bool = false,
  enabled~ : Bool = true,
) -> @moui.View[Msg] {
  let hovered = model.ui_ribbon_hover == id
  @views.container(
    @views.container(
      @views.text("", role=@views.TextRole::Caption, width=14.0, height=14.0),
      width=16.0,
      height=16.0,
      background=if enabled { color } else { color.multiply_alpha(0.4) },
      corner_radius=8.0,
      border=Some(
        ui_colored_border_style(if active { ui_accent() } else { ui_border() }),
      ),
      padding=0.0,
    ),
    width~,
    height=30.0,
    background=if active {
      ui_accent_soft()
    } else if hovered && enabled {
      ui_surface_alt()
    } else {
      @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)
    },
    corner_radius=ui_radius_control(),
    padding=2.0,
  )
  .on_tap(message)
  .on_hover(hovered => RibbonHover(id, hovered))
  .semantics_selected(selected=active)
  .semantics_description(label)
  .disabled(disabled=!enabled)
}

///|
fn ui_icon_toggle(
  model : Model,
  id : String,
  icon : String,
  label : String,
  message : Msg,
  width~ : Double = 30.0,
  active~ : Bool = false,
  enabled~ : Bool = true,
) -> @moui.View[Msg] {
  let hovered = model.ui_ribbon_hover == id
  @views.container(
    ui_icon(
      icon,
      size=16.0,
      color=if !enabled {
        ui_disabled_text()
      } else if active {
        ui_accent()
      } else {
        ui_text()
      },
      label~,
    ),
    width~,
    height=30.0,
    background=if active {
      ui_accent_soft()
    } else if hovered && enabled {
      ui_surface_alt()
    } else {
      @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.0)
    },
    corner_radius=5.0,
    padding=2.0,
  )
  .on_tap(message)
  .on_hover(hovered => RibbonHover(id, hovered))
  .semantics_selected(selected=active)
  .semantics_description(label)
  .disabled(disabled=!enabled)
}

///|
fn ui_ribbon_tab_count() -> Int32 {
  4
}

///|
fn ui_ribbon_selected_tab(model : Model) -> Int32 {
  if model.ui_ribbon_tab < 0 {
    0
  } else if model.ui_ribbon_tab >= ui_ribbon_tab_count() {
    ui_ribbon_tab_count() - 1
  } else {
    model.ui_ribbon_tab
  }
}

///|
fn ui_ribbon_tabs(
  model : Model,
  labels : Array[String],
  width : Double,
) -> @moui.View[Msg] {
  let selected = ui_ribbon_selected_tab(model)
  let compact = ui_compact_ribbon(width)
  let tab_width = if compact { 64.0 } else { 78.0 }
  let tabs : Array[@moui.View[Msg]] = []
  for index in 0..<labels.length() {
    let active = index == selected
    let label = labels[index]
    tabs.push(
      @views.container(
        @views.column(
          [
            @views.text(
              label,
              role=@views.TextRole::Control,
              width=(tab_width - 10.0).max(40.0),
              height=26.0,
              align=@core.TextAlign::TextCenter,
              ellipsis=true,
            ).foreground(if active { ui_accent() } else { ui_text_muted() }),
            @views.container(
              @views.text(
                "",
                role=@views.TextRole::Caption,
                width=(tab_width - 14.0).max(20.0),
                height=2.0,
              ),
              width=(tab_width - 14.0).max(20.0),
              height=2.0,
              background=if active { ui_accent() } else { ui_transparent() },
              corner_radius=0.0,
              padding=0.0,
            ),
          ],
          spacing=2.0,
          justify=@views.MainAlign::End,
          align=@views.CrossAlign::Center,
        ),
        width=tab_width,
        height=30.0,
        background=ui_transparent(),
        corner_radius=0.0,
        padding=0.0,
      )
      .on_tap(SelectRibbonTab(index))
      .semantics_role(@core.SemanticsRole::Tab)
      .semantics_selected(selected=active),
    )
  }
  let more_active = model.ui_details_open
  let more = @views.container(
      @views.row(
        [
          ui_icon(
            "more-horizontal",
            size=16.0,
            color=if more_active { ui_accent() } else { ui_text_muted() },
            label="更多工具",
          ),
          if compact {
            @views.text(
              "",
              role=@views.TextRole::Caption,
              width=0.0,
              height=0.0,
            )
          } else {
            @views.text(
              if more_active {
                "收起"
              } else {
                "更多"
              },
              role=@views.TextRole::Caption,
              width=40.0,
              height=18.0,
              align=@core.TextAlign::TextStart,
            ).foreground(
              if more_active {
                ui_accent()
              } else {
                ui_text_muted()
              },
            )
          },
        ],
        spacing=4.0,
        align=@views.CrossAlign::Center,
      ),
      width=if compact { 32.0 } else { 64.0 },
      height=30.0,
      background=if more_active { ui_accent_soft() } else { ui_transparent() },
      corner_radius=ui_radius_control(),
      padding=2.0,
    )
    .on_tap(ToggleUiDetails)
    .semantics_selected(selected=more_active)
    .semantics_description("更多工具")
  @views.row(
    [
      @views.row(tabs, spacing=0.0, align=@views.CrossAlign::Center),
      @views.spacer(min_length=8.0, weight=1.0),
      more,
    ],
    spacing=4.0,
    justify=@views.MainAlign::Start,
    align=@views.CrossAlign::End,
  ).frame(width=(width - 4.0).max(100.0), max_height=30.0)
}

///|
fn ui_ribbon_band(
  groups : Array[@moui.View[Msg]],
  width : Double,
) -> @moui.View[Msg] {
  let band_height = ui_ribbon_band_height(width)
  let row_children : Array[@moui.View[Msg]] = []
  for index in 0..<groups.length() {
    if index > 0 {
      row_children.push(ui_group_divider())
    }
    row_children.push(groups[index])
  }
  @views.container(
    @views.row(
      row_children,
      spacing=6.0,
      justify=@views.MainAlign::Start,
      align=@views.CrossAlign::Center,
    ).frame(
      width=(width - 8.0).max(100.0),
      max_height=(band_height - 8.0).max(1.0),
    ),
    width~,
    height=band_height,
    padding=4.0,
  )
}

///|
fn ui_ribbon(
  model : Model,
  labels : Array[String],
  groups : Array[@moui.View[Msg]],
  width : Double,
) -> @moui.View[Msg] {
  let band_height = ui_ribbon_band_height(width)
  @views.container(
    @views.column(
      [
        @views.container(
          ui_ribbon_tabs(model, labels, width),
          width~,
          height=ui_ribbon_tab_height(),
          padding=0.0,
        ),
        @views.container(
          ui_ribbon_band(groups, width),
          width~,
          height=band_height,
          padding=0.0,
        ),
        @views.divider(
          axis=@core.Axis::Horizontal,
          thickness=1.0,
          color=ui_border(),
          inset=0.0,
        ),
      ],
      spacing=0.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    background=ui_surface(),
    padding=0.0,
  )
}

///|
fn ui_status_item_width(label : String) -> Double {
  (label.to_array().length().to_double() * 7.5 + 18.0).max(42.0).min(150.0)
}

///|
fn ui_status_text_item(
  label : String,
  width : Double,
  ellipsis~ : Bool = true,
) -> @moui.View[Msg] {
  let item_width = if ellipsis {
    ui_status_item_width(label).min(width)
  } else {
    width
  }
  @views.text(
    label,
    role=@views.TextRole::Caption,
    width=item_width,
    height=18.0,
    align=@core.TextAlign::TextStart,
    ellipsis~,
  ).foreground(ui_text_muted())
}

///|
fn ui_status_bar_views(
  left : Array[@moui.View[Msg]],
  right : Array[@moui.View[Msg]],
  width : Double,
) -> @moui.View[Msg] {
  @views.container(
    @views.column(
      [
        @views.divider(
          axis=@core.Axis::Horizontal,
          thickness=1.0,
          color=ui_border(),
          inset=0.0,
        ),
        @views.row(
          [
            @views.row(left, spacing=10.0, align=@views.CrossAlign::Center),
            @views.spacer(min_length=8.0, weight=1.0),
            @views.row(right, spacing=4.0, align=@views.CrossAlign::Center),
          ],
          spacing=0.0,
          justify=@views.MainAlign::Start,
          align=@views.CrossAlign::Center,
        ).frame(width=(width - 16.0).max(100.0), max_height=22.0),
      ],
      spacing=1.0,
      justify=@views.MainAlign::End,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    height=ui_status_height(),
    background=ui_surface(),
    padding=2.0,
  )
}

///|
fn ui_status_zoom(
  model : Model,
  zoom : Double,
  minus : Msg,
  reset : Msg,
  plus : Msg,
  width : Double,
) -> @moui.View[Msg] {
  let percent = (zoom * 100.0).to_int().to_string() + "%"
  @views.row(
    [
      ui_status_button(
        model,
        "status-zoom-out",
        "minus",
        "缩小",
        minus,
        width=22.0,
      ),
      @views.container(
        @views.text(
          percent,
          role=@views.TextRole::Caption,
          width=48.0,
          height=18.0,
          align=@core.TextAlign::TextCenter,
          ellipsis=true,
        ).foreground(ui_text_muted()),
        width=48.0,
        height=20.0,
        background=ui_transparent(),
        corner_radius=0.0,
        padding=0.0,
      ).on_tap(reset),
      ui_status_button(
        model,
        "status-zoom-in",
        "plus",
        "放大",
        plus,
        width=22.0,
      ),
      @views.text(
        "适应窗口",
        role=@views.TextRole::Caption,
        width=(width - 112.0).max(40.0),
        height=18.0,
        align=@core.TextAlign::TextStart,
        ellipsis=true,
      ).foreground(ui_text_muted()),
    ],
    spacing=2.0,
    align=@views.CrossAlign::Center,
  )
}

///|
fn ui_status_button(
  model : Model,
  id : String,
  icon : String,
  label : String,
  message : Msg,
  width~ : Double = 22.0,
) -> @moui.View[Msg] {
  let hovered = model.ui_ribbon_hover == id
  @views.container(
    ui_icon(icon, size=14.0, color=ui_text_muted(), stroke_width=1.7, label~),
    width~,
    height=20.0,
    background=if hovered { ui_surface_alt() } else { ui_transparent() },
    corner_radius=ui_radius_control(),
    padding=0.0,
  )
  .on_tap(message)
  .on_hover(hovered => RibbonHover(id, hovered))
  .semantics_description(label)
}

///|
fn ui_inspector_card(
  title : String,
  open : Bool,
  message : Msg,
  content : @moui.View[Msg],
  width : Double,
) -> @moui.View[Msg] {
  let inner_width = (width - 20.0).max(100.0)
  @views.container(
    @views.column(
      [
        @views.row(
          [
            @views.text(
              title,
              role=@views.TextRole::Control,
              width=(inner_width - 54.0).max(40.0),
              height=24.0,
              align=@core.TextAlign::TextStart,
              ellipsis=true,
            ).foreground(if open { ui_text() } else { ui_text_muted() }),
            @views.container(
              ui_icon(
                "chevron-down",
                size=14.0,
                color=ui_text_muted(),
                label=if open { "收起" } else { "展开" },
              ),
              width=22.0,
              height=24.0,
              padding=0.0,
            ),
          ],
          justify=@views.MainAlign::Between,
          align=@views.CrossAlign::Center,
        )
        .on_tap(message)
        .semantics_expanded(expanded=open),
        ui_section_divider(inner_width),
        if open {
          content
        } else {
          @views.text("", role=@views.TextRole::Caption, width=0.0, height=0.0)
        },
      ],
      spacing=ui_gap_sm(),
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    background=ui_surface(),
    corner_radius=0.0,
    padding=ui_gap_sm(),
  )
}
