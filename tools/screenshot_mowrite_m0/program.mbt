///|
/// Reproducible MoWrite M0 screenshot state: switch to the DOCX workspace,
/// commit a CJK edit in the first body paragraph, then select the next body
/// paragraph and start its editor. Every transition goes through the public
/// `Msg`/`update` path used by the real app.
fn seeded_model() -> @app.Model {
  let model = @app.Model::new()
  let write = @app.update(model, @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(write, @app.SelectWriteParagraph(1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(
    editing,
    @app.WriteDraftChanged(
      "华南办公室季度纪要：CJK 段落已编辑 · MoWrite M0",
    ),
  )
  let committed = @app.update(typed, @app.CommitWriteParagraph)
  let next = @app.update(committed, @app.SelectWriteParagraph(2))
  let next_editing = @app.update(next, @app.StartWriteParagraphEdit)
  @app.update(
    next_editing,
    @app.WriteDraftChanged(
      "第二段 CJK 编辑中 · 真实 pagelayout 首页",
    ),
  )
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
