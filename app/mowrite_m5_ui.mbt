///|
/// M5 chrome reuses the unified MoOffice tokens. The find/stats panel is a
/// floating layer over the canvas so opening it never shrinks the document
/// paper; the panel itself scrolls in 720x480 windows.

///|
fn write_m5_stats_full(stats : @docx_engine.MoWriteTextStats) -> String {
  "字符 " +
  stats.characters.to_string() +
  " · 汉字 " +
  stats.cjk_characters.to_string() +
  " · 词 " +
  stats.words.to_string() +
  " · 段落 " +
  stats.paragraphs.to_string() +
  " · 表格 " +
  stats.tables.to_string() +
  " · 页 " +
  stats.pages.to_string()
}

///|
fn write_m5_stats_status_summary(model : Model, width : Double) -> String {
  let stats = model.write_m5_text_stats()
  if ui_narrow(width) {
    "字 " +
    stats.characters.to_string() +
    " · 汉 " +
    stats.cjk_characters.to_string() +
    " · 页 " +
    stats.pages.to_string()
  } else if width < 1180.0 {
    "字符 " +
    stats.characters.to_string() +
    " · 汉字 " +
    stats.cjk_characters.to_string() +
    " · 页 " +
    stats.pages.to_string()
  } else {
    write_m5_stats_full(stats)
  }
}

///|
fn write_m5_find_position_text(model : Model) -> String {
  let count = model.write_m5_find_hit_count()
  let current = model.write_m5_find_current_index()
  if count == 0 {
    "0 / 0"
  } else if current < 0 {
    "— / " + count.to_string()
  } else {
    (current + 1).to_string() + " / " + count.to_string()
  }
}

///|
fn write_m5_find_section(model : Model, width : Double) -> @moui.View[Msg] {
  let field_width = (width - 16.0).max(120.0)
  let current = match model.write_m5_find_current_hit() {
    Some(hit) => {
      let page_text = match hit.page_index {
        Some(page) => "第 " + (page + 1).to_string() + " 页"
        None => "页未知"
      }
      let target_text = match hit.cell_address {
        Some(address) => " · " + address
        None => " · " + hit.paragraph_address
      }
      page_text + target_text
    }
    None => "尚未定位命中"
  }
  let error = match model.write_m5_find_error() {
    Some(message) =>
      @views.text(
        "诊断：" + message,
        role=@views.TextRole::Caption,
        width=field_width,
        height=28.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_error_text())
    None =>
      @views.text(
        "范围：正文段落 + 表格 cell；页眉页脚/公式/文本框不在正文查找范围。",
        role=@views.TextRole::Caption,
        width=field_width,
        height=30.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_text_muted())
  }
  let count = model.write_m5_replace_count()
  let count_text = if count > 0 {
    "最近替换 " + count.to_string() + " 处"
  } else {
    "替换计数 0"
  }
  @views.column(
    [
      @views.row(
        [
          @views.text(
            "查找替换",
            role=@views.TextRole::Overline,
            width=(field_width - 54.0).max(60.0),
            height=24.0,
            align=@core.TextAlign::TextStart,
          ),
          action_button("收起", ToggleWriteFindPanel, 50.0),
        ],
        spacing=4.0,
        justify=@views.MainAlign::Between,
        align=@views.CrossAlign::Center,
      ),
      @views.text_field(
        model.write_m5_find_query(),
        on_input=text => WriteFindQueryChanged(text),
        on_submit=Some(WriteFindNext),
        key="mooffice-write-m5-find-query",
        placeholder="查找内容（CJK/emoji 安全）",
        variant=@views.TextFieldVariant::Outline,
        width=field_width,
        height=34.0,
      ),
      @views.text_field(
        model.write_m5_find_replacement(),
        on_input=text => WriteFindReplacementChanged(text),
        on_submit=Some(WriteReplaceCurrent),
        key="mooffice-write-m5-find-replacement",
        placeholder="替换为",
        variant=@views.TextFieldVariant::Outline,
        width=field_width,
        height=34.0,
      ),
      @views.wrap(
        [
          format_button(
            "大小写",
            WriteToggleFindMatchCase,
            62.0,
            model.write_m5_find_match_case(),
          ),
          format_button(
            "整词",
            WriteToggleFindWholeWord,
            48.0,
            model.write_m5_find_whole_word(),
          ),
          format_button(
            "当前段",
            WriteToggleFindScopeSelection,
            56.0,
            model.write_m5_find_scope_selection(),
          ),
          format_button(
            "含表格",
            WriteToggleFindIncludeTables,
            58.0,
            model.write_m5_find_include_tables(),
          ),
        ],
        width=field_width,
        spacing=4.0,
        row_spacing=4.0,
      ),
      @views.wrap(
        [
          action_button("上一处", WriteFindPrevious, 62.0),
          action_button(
            "下一处",
            WriteFindNext,
            62.0,
            variant=@views.ButtonVariant::Primary,
          ),
          action_button(
            "替换当前",
            WriteReplaceCurrent,
            78.0,
            enabled=model.write_m5_find_hit_count() > 0,
          ),
          action_button(
            "全部替换",
            WriteReplaceAll,
            78.0,
            enabled=model.write_m5_find_hit_count() > 0,
          ),
        ],
        width=field_width,
        spacing=4.0,
        row_spacing=4.0,
      ),
      @views.row(
        [
          @views.text(
            "位置 " + write_m5_find_position_text(model),
            role=@views.TextRole::Caption,
            width=78.0,
            height=22.0,
            align=@core.TextAlign::TextStart,
          ).foreground(ui_accent()),
          @views.text(
            count_text,
            role=@views.TextRole::Caption,
            width=(field_width - 86.0).max(60.0),
            height=22.0,
            align=@core.TextAlign::TextEnd,
            ellipsis=true,
          ).foreground(ui_text_muted()),
        ],
        spacing=4.0,
        justify=@views.MainAlign::Between,
        align=@views.CrossAlign::Center,
      ),
      @views.text(
        model.write_m5_find_status(),
        role=@views.TextRole::Caption,
        width=field_width,
        height=28.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_text()),
      @views.text(
        current,
        role=@views.TextRole::Caption,
        width=field_width,
        height=22.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_text_muted()),
      error,
      @views.text(
        "CJK 在无空格边界时整词按子串规则；替换保留首个受影响 run 的格式。",
        role=@views.TextRole::Caption,
        width=field_width,
        height=28.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_text_muted()),
    ],
    spacing=5.0,
    align=@views.CrossAlign::Stretch,
  )
}

///|
fn write_m5_stats_section(model : Model, width : Double) -> @moui.View[Msg] {
  let field_width = (width - 16.0).max(120.0)
  let stats = model.write_m5_text_stats()
  let page_count = model.write_page_count()
  let page_index = model.write_page_index()
  @views.column(
    [
      @views.row(
        [
          @views.text(
            "字数统计",
            role=@views.TextRole::Overline,
            width=(field_width - 54.0).max(60.0),
            height=24.0,
            align=@core.TextAlign::TextStart,
          ),
          action_button("收起", ToggleWriteStatsPanel, 50.0),
        ],
        spacing=4.0,
        justify=@views.MainAlign::Between,
        align=@views.CrossAlign::Center,
      ),
      @views.text(
        "字符 " + stats.characters.to_string(),
        role=@views.TextRole::Title,
        width=field_width,
        height=32.0,
        align=@core.TextAlign::TextStart,
      ).foreground(ui_accent()),
      @views.wrap(
        [
          @views.text(
            "汉字 " + stats.cjk_characters.to_string(),
            role=@views.TextRole::Caption,
            width=88.0,
            height=22.0,
            align=@core.TextAlign::TextStart,
          ),
          @views.text(
            "词/标量 " +
            stats.words.to_string() +
            "/" +
            stats.unicode_scalars.to_string(),
            role=@views.TextRole::Caption,
            width=122.0,
            height=22.0,
            align=@core.TextAlign::TextStart,
          ),
          @views.text(
            "段 " + stats.paragraphs.to_string(),
            role=@views.TextRole::Caption,
            width=58.0,
            height=22.0,
            align=@core.TextAlign::TextStart,
          ),
          @views.text(
            "表 " + stats.tables.to_string(),
            role=@views.TextRole::Caption,
            width=48.0,
            height=22.0,
            align=@core.TextAlign::TextStart,
          ),
          @views.text(
            "页 " + stats.pages.to_string(),
            role=@views.TextRole::Caption,
            width=48.0,
            height=22.0,
            align=@core.TextAlign::TextStart,
          ),
        ],
        width=field_width,
        spacing=4.0,
        row_spacing=2.0,
      ),
      @views.text(
        "计数覆盖正文与表格 cell；排除页眉页脚、不可见 XML 字段。",
        role=@views.TextRole::Caption,
        width=field_width,
        height=28.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_text_muted()),
      @views.wrap(
        [
          @views.text(
            "页码",
            role=@views.TextRole::Caption,
            width=30.0,
            height=24.0,
            align=@core.TextAlign::TextStart,
          ),
          @views.text_field(
            model.write_m5_page_jump_draft(),
            on_input=text => WritePageJumpDraftChanged(text),
            on_submit=Some(WriteJumpPage),
            key="mooffice-write-m5-page-jump",
            placeholder="1..N",
            variant=@views.TextFieldVariant::Outline,
            width=58.0,
            height=30.0,
          ),
          action_button("跳转", WriteJumpPage, 48.0),
          action_button(
            "上一页",
            SelectWritePage((page_index - 1).max(0)),
            58.0,
            enabled=page_index > 0,
          ),
          action_button(
            "下一页",
            SelectWritePage(page_index + 1),
            58.0,
            enabled=page_index + 1 < page_count,
          ),
        ],
        width=field_width,
        spacing=4.0,
        row_spacing=4.0,
      ),
      @views.text(
        "当前第 " +
        (page_index + 1).to_string() +
        "/" +
        page_count.to_string() +
        " 页 · 查找命中会自动同步页码与段落/cell 选择",
        role=@views.TextRole::Caption,
        width=field_width,
        height=28.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_text_muted()),
    ],
    spacing=5.0,
    align=@views.CrossAlign::Stretch,
  )
}

///|
fn write_m5_overlay_panel(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let sections : Array[@moui.View[Msg]] = []
  if model.write_m5_find_open() {
    sections.push(write_m5_find_section(model, width))
  }
  if model.write_m5_stats_open() {
    if sections.length() > 0 {
      sections.push(
        @views.container(
          @views.text("", role=@views.TextRole::Caption, width=1.0, height=1.0),
          width=(width - 16.0).max(120.0),
          height=1.0,
          background=ui_border(),
          padding=0.0,
        ),
      )
    }
    sections.push(write_m5_stats_section(model, width))
  }
  @views.container(
    @views.scroll_view(
      @views.column(sections, spacing=8.0, align=@views.CrossAlign::Stretch),
      width=(width - 16.0).max(120.0),
      height=(height - 16.0).max(100.0),
    ),
    width~,
    height~,
    background=ui_surface(),
    corner_radius=8.0,
    border=Some(ui_colored_border_style(ui_accent())),
    padding=8.0,
  )
}

///|
fn write_m5_canvas_area(
  model : Model,
  canvas_width : Double,
  canvas_height : Double,
) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [write_canvas_surface(model)]
  if model.write_m5_find_open() || model.write_m5_stats_open() {
    let available_width = (canvas_width - 24.0).max(160.0)
    let panel_width = available_width.min(360.0)
    let panel_height = (canvas_height - 24.0).max(120.0).min(430.0)
    children.push(
      @views.container(
        @views.row(
          [write_m5_overlay_panel(model, panel_width, panel_height)],
          spacing=0.0,
          justify=@views.MainAlign::End,
          align=@views.CrossAlign::Start,
        ),
        width=canvas_width,
        height=canvas_height,
        padding=12.0,
      ),
    )
  }
  @views.stack(children)
}
