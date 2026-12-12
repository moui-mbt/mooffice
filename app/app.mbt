///|
/// MoSlide M0 application model. It stores MoOffice DTOs only; the platform
/// entrypoint injects file bytes and a save callback so this package remains
/// shared by native Skia and wasm-gc targets.

///|
pub struct Model {
  priv document : @engine.PptxDocument?
  priv selected : Int32
  priv zoom : Double
  priv dirty : Bool
  priv edit_open : Bool
  priv edit_draft : String
  priv editing_shape_id : Int32
  priv source_path : String
  priv save_path : String
  priv status : String
  priv error : String?
  priv history : Array[FixedArray[Byte]]
}

///|
pub(all) enum Msg {
  LoadDemo
  LoadBytes(Bytes)
  SelectSlide(Int32)
  StartTitleEdit
  TitleDraftChanged(String)
  CommitTitle
  CancelTitleEdit
  Save
  Undo
}

///|
fn default_save_path() -> String {
  "moslide-demo-edited.pptx"
}

///|
fn empty_model() -> Model {
  {
    document: None,
    selected: 0,
    zoom: 1.0,
    dirty: false,
    edit_open: false,
    edit_draft: "",
    editing_shape_id: 0,
    source_path: "",
    save_path: default_save_path(),
    status: "正在加载演示",
    error: None,
    history: [],
  }
}

///|
pub fn Model::new(
  initial_path~ : String = "",
  initial_bytes~ : Bytes? = None,
) -> Model {
  let base = empty_model()
  match initial_bytes {
    Some(bytes) => base.load_initial_bytes(bytes, initial_path)
    None => base.load_demo()
  }
}

///|
fn Model::load_demo(self : Model) -> Model {
  let document = @engine.PptxDocument::demo() catch {
    error =>
      return {
        ..self,
        status: "内置演示加载失败",
        error: Some(error.to_string()),
      }
  }
  {
    ..self,
    document: Some(document),
    selected: 0,
    dirty: false,
    edit_open: false,
    source_path: "",
    save_path: default_save_path(),
    status: "已加载内置演示",
    error: None,
    history: [],
  }
}

///|
fn Model::load_initial_bytes(
  self : Model,
  bytes : Bytes,
  source_path : String,
) -> Model {
  let document = @engine.PptxDocument::load(bytes.to_fixedarray()) catch {
    error =>
      return {
        ..self,
        source_path,
        status: "打开文件失败",
        error: Some(error.to_string()),
      }
  }
  {
    ..self,
    document: Some(document),
    selected: 0,
    dirty: false,
    edit_open: false,
    source_path,
    save_path: if source_path == "" {
      default_save_path()
    } else {
      source_path
    },
    status: if source_path == "" {
      "已从字节加载演示"
    } else {
      "已打开 " + source_path
    },
    error: None,
    history: [],
  }
}

///|
fn document_slide_count(model : Model) -> Int32 {
  match model.document {
    Some(document) => document.slide_count()
    None => 0
  }
}

///|
pub fn Model::slide_count(self : Model) -> Int32 {
  document_slide_count(self)
}

///|
pub fn Model::document_opt(self : Model) -> @engine.PptxDocument? {
  self.document
}

///|
pub fn Model::current_slide(self : Model) -> @engine.MoSlide? {
  match self.document {
    Some(document) => {
      let slide = document.slide_at(self.selected) catch { _ => return None }
      Some(slide)
    }
    None => None
  }
}

///|
pub fn Model::current_slide_title(self : Model) -> String {
  selected_slide_title(self)
}

///|
pub fn Model::is_dirty(self : Model) -> Bool {
  self.dirty
}

///|
pub fn Model::is_editing(self : Model) -> Bool {
  self.edit_open
}

///|
pub fn Model::editing_shape(self : Model) -> Int32 {
  self.editing_shape_id
}

///|
pub fn Model::history_length(self : Model) -> Int32 {
  self.history.length()
}

///|
pub fn Model::save_path_value(self : Model) -> String {
  self.save_path
}

///|
fn slide_title(slide : @engine.MoSlide, index : Int32) -> String {
  match slide.title {
    Some(title) if title != "" => title
    _ => {
      let mut result = "幻灯片 \{(index + 1).to_string()}"
      for shape in slide.shapes {
        let text = shape.plain_text()
        if shape.kind == @engine.Text && text != "" {
          result = text
          break
        }
      }
      result
    }
  }
}

///|
fn selected_slide_title(model : Model) -> String {
  match model.document {
    Some(document) => {
      let slide = document.slide_at(model.selected) catch {
        _ => return "无标题"
      }
      slide_title(slide, model.selected)
    }
    None => "无幻灯片"
  }
}

///|
fn document_label(model : Model) -> String {
  if model.source_path != "" {
    model.source_path
  } else {
    "内置演示 · mooffice-demo.pptx"
  }
}

///|
fn Model::select_slide(self : Model, index : Int32) -> Model {
  let count = document_slide_count(self)
  if index < 0 || index >= count {
    {
      ..self,
      status: "幻灯片索引超出范围",
      error: Some("slide index \{index} is out of range"),
    }
  } else {
    {
      ..self,
      selected: index,
      edit_open: false,
      status: "已选择第 \{(index + 1).to_string()} 页",
      error: None,
    }
  }
}

///|
fn Model::start_title_edit(self : Model) -> Model {
  match self.document {
    None =>
      {
        ..self,
        status: "没有可编辑的演示",
        error: Some("document is not loaded"),
      }
    Some(document) => {
      let slide = document.slide_at(self.selected) catch {
        error =>
          return {
            ..self,
            status: "无法定位当前页",
            error: Some(error.to_string()),
          }
      }
      for shape in slide.shapes {
        let text = shape.plain_text()
        if shape.kind == @engine.Text && text != "" {
          return {
            ..self,
            edit_open: true,
            edit_draft: text,
            editing_shape_id: shape.id,
            status: "正在编辑标题形状 #\{shape.id.to_string()}",
            error: None,
          }
        }
      }
      {
        ..self,
        status: "当前页没有可编辑文本",
        error: Some("no text shape on selected slide"),
      }
    }
  }
}

///|
fn Model::commit_title(self : Model) -> Model {
  if !self.edit_open {
    return self
  }
  if self.edit_draft.trim().is_empty() {
    return {
      ..self,
      status: "标题不能为空",
      error: Some("title text is empty"),
    }
  }
  match self.document {
    None =>
      {
        ..self,
        status: "没有可编辑的演示",
        error: Some("document is not loaded"),
      }
    Some(document) => {
      let snapshot = document.save() catch {
        error =>
          return {
            ..self,
            status: "撤销快照失败",
            error: Some(error.to_string()),
          }
      }
      let edited = document.edit_text(
        self.selected,
        self.editing_shape_id,
        self.edit_draft,
      ) catch {
        error =>
          return {
            ..self,
            status: "标题修改失败",
            error: Some(error.to_string()),
          }
      }
      let history = self.history.copy()
      history.push(snapshot)
      {
        ..self,
        document: Some(edited),
        dirty: true,
        edit_open: false,
        status: "标题已修改（未保存）",
        error: None,
        history,
      }
    }
  }
}

///|
fn save_document(
  model : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  match model.document {
    None =>
      {
        ..model,
        status: "没有可保存的演示",
        error: Some("document is not loaded"),
      }
    Some(document) => {
      let bytes = document.save() catch {
        error =>
          return {
            ..model,
            status: "序列化失败",
            error: Some(error.to_string()),
          }
      }
      let path = if model.save_path == "" {
        default_save_path()
      } else {
        model.save_path
      }
      match save(path, bytes) {
        Ok(_) =>
          {
            ..model,
            dirty: false,
            source_path: if model.source_path == "" {
              path
            } else {
              model.source_path
            },
            save_path: path,
            status: "已保存到 " + path,
            error: None,
          }
        Err(message) =>
          { ..model, status: "保存失败", error: Some(message), }
      }
    }
  }
}

///|
fn Model::undo(self : Model) -> Model {
  let history = self.history.copy()
  match history.pop() {
    Some(snapshot) => {
      let restored = @engine.PptxDocument::load(snapshot) catch {
        error =>
          return {
            ..self,
            status: "撤销失败",
            error: Some(error.to_string()),
          }
      }
      {
        ..self,
        document: Some(restored),
        dirty: true,
        edit_open: false,
        history,
        status: "已撤销标题修改（未保存）",
        error: None,
      }
    }
    None => { ..self, status: "没有可撤销的操作", error: None, }
  }
}

///|
pub fn update_with_save(
  model : Model,
  message : Msg,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  match message {
    LoadDemo => model.load_demo()
    LoadBytes(bytes) => model.load_initial_bytes(bytes, "")
    SelectSlide(index) => model.select_slide(index)
    StartTitleEdit => model.start_title_edit()
    TitleDraftChanged(text) => { ..model, edit_draft: text, }
    CommitTitle => model.commit_title()
    CancelTitleEdit =>
      {
        ..model,
        edit_open: false,
        edit_draft: "",
        status: "已取消标题编辑",
        error: None,
      }
    Save => save_document(model, save)
    Undo => model.undo()
  }
}

///|
pub fn update(model : Model, message : Msg) -> Model {
  update_with_save(model, message, (_path, _bytes) => {
    Err("当前程序没有配置文件写入器")
  })
}

///|
fn title_bar(model : Model, width : Double) -> @moui.View[Msg] {
  let dirty_label = if model.dirty { "● 未保存" } else { "● 已保存" }
  @views.container(
    @views.row(
      [
        @views.row(
          [
            @views.text(
              "MoSlide",
              role=@views.TextRole::Title,
              width=88.0,
              height=30.0,
              align=@core.TextAlign::TextStart,
            ).foreground(@core.Color::white()),
            @views.text(
              document_label(model),
              role=@views.TextRole::Body,
              width=if width > 520.0 { width - 320.0 } else { 260.0 },
              height=28.0,
              align=@core.TextAlign::TextStart,
              ellipsis=true,
            ).foreground(@core.Color::rgba(r=0.78, g=0.84, b=0.94)),
          ],
          spacing=10.0,
          align=@views.CrossAlign::Center,
        ),
        @views.text(
          dirty_label,
          role=@views.TextRole::Caption,
          width=84.0,
          height=24.0,
          align=@core.TextAlign::TextEnd,
        ).foreground(
          if model.dirty {
            @core.Color::rgba(r=1.0, g=0.77, b=0.38)
          } else {
            @core.Color::rgba(r=0.62, g=0.82, b=0.72)
          },
        ),
      ],
      justify=@views.MainAlign::Between,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=46.0,
    background=@core.Color::rgba(r=0.08, g=0.12, b=0.19),
    padding=12.0,
  )
}

///|
fn toolbar(model : Model, width : Double) -> @moui.View[Msg] {
  @views.container(
    @views.toolbar(
      [
        @views.button(
          "打开演示",
          on_click=LoadDemo,
          variant=@views.ButtonVariant::Outline,
          width=104.0,
          height=34.0,
        ),
        @views.button(
          "编辑标题",
          on_click=StartTitleEdit,
          variant=@views.ButtonVariant::Tonal,
          width=100.0,
          height=34.0,
        ),
        @views.button(
          "保存",
          on_click=Save,
          variant=@views.ButtonVariant::Primary,
          width=76.0,
          height=34.0,
        ),
        @views.button(
          "撤销",
          on_click=Undo,
          variant=@views.ButtonVariant::Ghost,
          width=72.0,
          height=34.0,
        ),
        @views.text(
          "第 \{(model.selected + 1).to_string()}/\{document_slide_count(model).to_string()} 页",
          role=@views.TextRole::Caption,
          width=96.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
        ),
      ],
      width=if width > 24.0 { width - 24.0 } else { width },
      height=44.0,
    ),
    width~,
    height=54.0,
    background=@core.Color::rgba(r=0.97, g=0.98, b=0.99),
    padding=10.0,
  )
}

///|
fn edit_bar(model : Model, width : Double) -> @moui.View[Msg] {
  let field_width = if width > 640.0 { 360.0 } else { 260.0 }
  @views.container(
    @views.row(
      [
        @views.text(
          "标题：",
          role=@views.TextRole::Label,
          width=54.0,
          height=30.0,
          align=@core.TextAlign::TextStart,
        ),
        @views.text_field(
          model.edit_draft,
          on_input=text => TitleDraftChanged(text),
          on_submit=Some(CommitTitle),
          on_cancel=CancelTitleEdit,
          key="mooffice-title-edit",
          placeholder="输入新的标题",
          variant=@views.TextFieldVariant::Outline,
          width=field_width,
          height=36.0,
        ),
        @views.button(
          "确定",
          on_click=CommitTitle,
          variant=@views.ButtonVariant::Primary,
          width=76.0,
          height=34.0,
        ),
        @views.button(
          "取消",
          on_click=CancelTitleEdit,
          variant=@views.ButtonVariant::Ghost,
          width=76.0,
          height=34.0,
        ),
      ],
      spacing=10.0,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=52.0,
    background=@core.Color::rgba(r=1.0, g=0.97, b=0.86),
    padding=8.0,
  )
}

///|
fn slide_list(model : Model) -> @moui.View[Msg] {
  let entries : Array[@moui.View[Msg]] = []
  let count = document_slide_count(model)
  match model.document {
    Some(document) =>
      for index in 0..<count {
        let slide = document.slide_at(index) catch { _ => continue }
        let label = "\{(index + 1).to_string()}. " + slide_title(slide, index)
        entries.push(
          @views.button(
            label,
            on_click=SelectSlide(index),
            variant=if index == model.selected {
              @views.ButtonVariant::Primary
            } else {
              @views.ButtonVariant::Ghost
            },
            width=184.0,
            height=42.0,
            label_align=@core.TextAlign::TextStart,
            ellipsis=true,
          ),
        )
      }
    None => ()
  }
  @views.container(
    @views.column(
      [
        @views.text(
          "幻灯片",
          role=@views.TextRole::Overline,
          width=184.0,
          height=22.0,
          align=@core.TextAlign::TextStart,
        ),
        ..entries,
      ],
      spacing=6.0,
      align=@views.CrossAlign::Stretch,
    ),
    width=208.0,
    background=@core.Color::rgba(r=0.93, g=0.95, b=0.98),
    padding=12.0,
  )
}

///|
fn draw_blank_canvas(ctx : @views.PaintContext, frame : @core.Rect) -> Unit {
  @views.fill_rect(ctx, frame, @core.Color::rgba(r=0.88, g=0.90, b=0.94))
}

///|
fn draw_current_slide(
  ctx : @views.PaintContext,
  model : Model,
  frame : @core.Rect,
) -> Unit {
  draw_blank_canvas(ctx, frame)
  match model.document {
    Some(document) => {
      let slide = document.slide_at(model.selected) catch { _ => return () }
      @renderer.draw_slide(
        ctx,
        slide,
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
      )
    }
    None => ()
  }
}

///|
fn canvas_area(model : Model) -> @moui.View[Msg] {
  @views.expanded(
    @views.measured_canvas(
      measure=(constraints, _text_system) => {
        constraints.constrain(
          @core.Size::new(
            width=constraints.max.width,
            height=constraints.max.height,
          ),
        )
      },
      draw=(ctx, frame) => draw_current_slide(ctx, model, frame),
      semantics_label="MoSlide 幻灯片画布",
    ),
    weight=1.0,
  )
}

///|
fn workspace(model : Model) -> @moui.View[Msg] {
  @views.row(
    [slide_list(model), canvas_area(model)],
    spacing=0.0,
    align=@views.CrossAlign::Stretch,
  )
}

///|
fn status_line(model : Model, width : Double) -> @moui.View[Msg] {
  let count = document_slide_count(model)
  let items : Array[String] = [
    "第 \{(model.selected + 1).to_string()}/\{count.to_string()} 页",
    if model.dirty {
      "未保存"
    } else {
      "已保存"
    },
    "缩放 \{(model.zoom * 100.0).to_int().to_string()}%",
    selected_slide_title(model),
  ]
  match model.error {
    Some(message) => items.push("错误：" + message)
    None => items.push(model.status)
  }
  @views.status_bar(items, width~, height=32.0)
}

///|
pub fn view(model : Model, viewport : @core.Size) -> @moui.View[Msg] {
  let width = viewport.width.max(720.0)
  let height = viewport.height.max(480.0)
  let children : Array[@moui.View[Msg]] = [
    title_bar(model, width),
    toolbar(model, width),
  ]
  if model.edit_open {
    children.push(edit_bar(model, width))
  }
  children.push(@views.expanded(workspace(model), weight=1.0))
  children.push(status_line(model, width))
  @views.container(
    @views.column(children, spacing=0.0, align=@views.CrossAlign::Stretch).frame(
      width~,
      height~,
    ),
    width~,
    height~,
    background=@core.Color::rgba(r=0.95, g=0.96, b=0.98),
    padding=0.0,
  )
}

///|
pub fn program_with_file(
  initial_path~ : String = "",
  initial_bytes~ : Bytes? = None,
  save~ : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> @moui.Program[Model, Msg] {
  let initial = Model::new(initial_path~, initial_bytes~)
  @moui.Program::new_with_environment(
    init=() => (initial, @moui.Effect::none()),
    update=(model, message) => {
      (update_with_save(model, message, save), @moui.Effect::none())
    },
    view=(model, environment) => view(model, environment.viewport_size()),
  )
}

///|
pub fn program() -> @moui.Program[Model, Msg] {
  program_with_file(initial_path="", initial_bytes=None, save=(_path, _bytes) => {
    Err("当前程序没有配置文件写入器")
  })
}
