///|
#cfg(target="native")
priv struct FileDialogHarness {
  environment : @services.AppEnvironment
  open_options : Array[@services.FileDialogOptions]
  save_options : Array[@services.FileDialogOptions]
  read_paths : Array[String]
  written_paths : Array[String]
  written_bytes : Array[Bytes]
}

///|
#cfg(target="native")
fn[T] service_task_from_result(
  key~ : String,
  result~ : @services.ServiceTaskResult[T],
) -> @services.ServiceTask[T] {
  match result {
    Success(value) => @services.ServiceTask::succeed(key~, value~)
    Failure(error) => @services.ServiceTask::fail(key~, error~)
    Cancelled => @services.ServiceTask::cancelled(key~)
  }
}

///|
#cfg(target="native")
fn file_dialog_harness(
  open_result : @services.ServiceTaskResult[String],
  save_result : @services.ServiceTaskResult[String],
  read_result : (String) -> @services.ServiceTaskResult[Bytes],
  write_result : (String) -> @services.ServiceTaskResult[Unit],
) -> FileDialogHarness {
  let open_options : Array[@services.FileDialogOptions] = []
  let save_options : Array[@services.FileDialogOptions] = []
  let read_paths : Array[String] = []
  let written_paths : Array[String] = []
  let written_bytes : Array[Bytes] = []
  let files = @services.FileServices::new(
    open_file=options => {
      open_options.push(options)
      service_task_from_result(key="test:file:open", result=open_result)
    },
    save_file=options => {
      save_options.push(options)
      service_task_from_result(key="test:file:save", result=save_result)
    },
    read_bytes=path => {
      read_paths.push(path)
      service_task_from_result(
        key="test:file:read:" + path,
        result=read_result(path),
      )
    },
    write_bytes=(path, bytes) => {
      written_paths.push(path)
      written_bytes.push(bytes)
      service_task_from_result(
        key="test:file:write:" + path,
        result=write_result(path),
      )
    },
  )
  {
    environment: @services.AppEnvironment::new(
      services=@services.AppServices::new(files~),
    ),
    open_options,
    save_options,
    read_paths,
    written_paths,
    written_bytes,
  }
}

///|
#cfg(target="native")
fn collect_file_effect(
  effect : @moui.Effect[@app.Msg],
  messages : Array[@app.Msg],
) -> Unit {
  match effect {
    NoEffect => ()
    Batch(effects) =>
      for effect in effects {
        collect_file_effect(effect, messages)
      }
    Send(message) => messages.push(message)
    Dispatch(run) => run(message => messages.push(message))
    Run(_descriptor, run) => run(message => messages.push(message))
    Task(_descriptor, start) => ignore(start(message => messages.push(message)))
  }
}

///|
#cfg(target="native")
fn step_file_message(
  model : @app.Model,
  message : @app.Msg,
  environment : @services.AppEnvironment,
) -> (@app.Model, Array[@app.Msg]) {
  let messages : Array[@app.Msg] = []
  let (next, effect) = @app.update_with_services(
    model,
    message,
    (_path, _bytes) => Ok(()),
    environment.services(),
  )
  collect_file_effect(effect, messages)
  (next, messages)
}

///|
#cfg(target="native")
fn run_file_message(
  model : @app.Model,
  message : @app.Msg,
  environment : @services.AppEnvironment,
) -> @app.Model {
  let (first, pending) = step_file_message(model, message, environment)
  let mut current = first
  while pending.length() > 0 {
    let next_message = pending.remove(0)
    let (next, more) = step_file_message(current, next_message, environment)
    current = next
    for item in more {
      pending.push(item)
    }
  }
  current
}

///|
#cfg(target="native")
fn run_program_file_message(
  program : @moui.Program[@app.Model, @app.Msg],
  model : @app.Model,
  message : @app.Msg,
) -> @app.Model {
  let (initial_current, first_effect) = program.runtime_update(model, message)
  let mut current = initial_current
  let pending : Array[@app.Msg] = []
  collect_file_effect(first_effect, pending)
  while pending.length() > 0 {
    let next_message = pending.remove(0)
    let (next, effect) = program.runtime_update(current, next_message)
    current = next
    collect_file_effect(effect, pending)
  }
  current
}

///|
#cfg(target="native")
fn dirty_slide_model() -> @app.Model {
  let editing = @app.update(@app.Model::new(), @app.StartTitleEdit)
  let typed = @app.update(editing, @app.TitleDraftChanged("另存为标题"))
  @app.update(typed, @app.CommitTitle)
}

///|
#cfg(target="native")
fn dirty_sheet_model() -> @app.Model {
  let sheet = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoSheet))
  let data = @app.update(sheet, @app.SelectSheet(1))
  let cell = @app.update(data, @app.SelectCell(4, 1))
  let editing = @app.update(cell, @app.StartCellEdit)
  let typed = @app.update(editing, @app.CellDraftChanged("另存为单元格"))
  @app.update(typed, @app.CommitCell)
}

///|
#cfg(target="native")
fn dirty_write_model() -> @app.Model {
  let write = @app.update(@app.Model::new(), @app.SwitchDocument(@app.MoWrite))
  let body = @app.update(write, @app.SelectWriteParagraph(1))
  let editing = @app.update(body, @app.StartWriteParagraphEdit)
  let typed = @app.update(editing, @app.WriteDraftChanged("另存为段落"))
  @app.update(typed, @app.CommitWriteParagraph)
}

///|
#cfg(target="native")
test "program_with_file captures the supplied environment for open effects" {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-demo.pptx") catch {
    @fs.IOError(message) => fail("fixture read failed: " + message)
  }
  let path = "fixtures/program-open.pptx"
  let harness = file_dialog_harness(
    @services.Success(path),
    @services.Cancelled,
    _read_path => @services.Success(bytes),
    _path => @services.Success(()),
  )
  let program = @app.program_with_file(
    initial_path="",
    initial_bytes=None,
    save=(_path, _bytes) => Ok(()),
    environment=harness.environment,
  )
  let (initial, _) = program.runtime_init()
  let opened = run_program_file_message(
    program,
    initial,
    @app.OpenFileRequested,
  )
  inspect(opened.document_kind() == @app.MoSlide, content="true")
  inspect(opened.source_path_value(), content=path)
  inspect(opened.current_slide_title(), content="MoOffice M0")
  inspect(harness.open_options.length(), content="1")
  inspect(harness.read_paths == [path], content="true")
}

///|
#cfg(target="native")
test "open file service switches workspaces from real pptx xlsx and docx fixtures" {
  let fixtures : Array[(String, @app.DocKind)] = [
    ("fixtures/mooffice-demo.pptx", @app.MoSlide),
    ("fixtures/mooffice-demo.xlsx", @app.MoSheet),
    ("fixtures/mooffice-demo.docx", @app.MoWrite),
  ]
  for fixture in fixtures {
    let (path, expected_kind) = fixture
    let bytes = @fs.read_file_to_bytes(path) catch {
      @fs.IOError(message) => fail("fixture read failed: " + message)
    }
    let harness = file_dialog_harness(
      @services.Success(path),
      @services.Cancelled,
      read_path => {
        if read_path == path {
          @services.Success(bytes)
        } else {
          @services.Failure(
            @services.ServiceError::new(
              code="wrong-path",
              message="read unexpected path " + read_path,
            ),
          )
        }
      },
      _path => @services.Success(()),
    )
    let opened = run_file_message(
      @app.Model::new(),
      @app.OpenFileRequested,
      harness.environment,
    )
    inspect(opened.document_kind() == expected_kind, content="true")
    inspect(opened.source_path_value(), content=path)
    inspect(opened.save_path_value(), content=path)
    inspect(
      opened.active_status_value().contains("已打开 " + path),
      content="true",
    )
    inspect(opened.active_error_value() is None, content="true")
    inspect(opened.is_dirty(), content="false")
    inspect(harness.open_options.length(), content="1")
    inspect(harness.open_options[0].title, content="打开文件")
    inspect(
      harness.open_options[0].filters == ["pptx", "xlsx", "xlsm", "docx"],
      content="true",
    )
    inspect(harness.read_paths.length(), content="1")
    inspect(harness.read_paths[0], content=path)
    match expected_kind {
      MoSlide => {
        inspect(opened.slide_count(), content="5")
        inspect(opened.current_slide_title(), content="MoOffice M0")
      }
      MoSheet =>
        inspect(opened.sheet_names() == ["概览", "数据"], content="true")
      MoWrite => {
        inspect(opened.write_page_count() >= 2, content="true")
        inspect(opened.write_paragraph_count() > 0, content="true")
      }
    }
  }
}

///|
#cfg(target="native")
test "save after open and save-as reuses the dialog-selected path" {
  let bytes = @fs.read_file_to_bytes("fixtures/mooffice-demo.pptx") catch {
    @fs.IOError(message) => fail("fixture read failed: " + message)
  }
  let open_path = "fixtures/opened-save.pptx"
  let opened = run_file_message(
    @app.Model::new(),
    @app.OpenFileRequested,
    file_dialog_harness(
      @services.Success(open_path),
      @services.Cancelled,
      _path => @services.Success(bytes),
      _path => @services.Success(()),
    ).environment,
  )
  let saved_paths : Array[String] = []
  let save = (path : String, _bytes : FixedArray[Byte]) => {
    saved_paths.push(path)
    Ok(())
  }
  let saved = @app.update_with_save(opened, @app.Save, save)
  inspect(saved_paths.length(), content="1")
  inspect(saved_paths[0], content=open_path)
  inspect(saved.save_path_value(), content=open_path)

  let save_as_path = "/tmp/mooffice-save-after-open.pptx"
  let save_as = run_file_message(
    saved,
    @app.SaveFileAsRequested,
    file_dialog_harness(
      @services.Cancelled,
      @services.Success(save_as_path),
      _path => @services.Success(bytes),
      _path => @services.Success(()),
    ).environment,
  )
  inspect(save_as.save_path_value(), content=save_as_path)
  let saved_again = @app.update_with_save(save_as, @app.Save, save)
  inspect(saved_paths.length(), content="2")
  inspect(saved_paths[1], content=save_as_path)
  inspect(saved_again.save_path_value(), content=save_as_path)
}

///|
#cfg(target="native")
test "open cancellation read failure and unavailable service preserve document" {
  let model = @app.Model::new()
  let revision = model.revision_value()
  let cancelled = file_dialog_harness(
    @services.Cancelled,
    @services.Cancelled,
    _path => {
      @services.Failure(
        @services.ServiceError::new(code="unused", message="unused"),
      )
    },
    _path => @services.Success(()),
  )
  let after_cancel = run_file_message(
    model,
    @app.OpenFileRequested,
    cancelled.environment,
  )
  inspect(after_cancel.revision_value(), content=revision.to_string())
  inspect(after_cancel.current_slide_title(), content="MoOffice M0")
  inspect(
    after_cancel.active_error_value() is Some("文件选择已取消"),
    content="true",
  )

  let read_failed = file_dialog_harness(
    @services.Success("fixtures/read-failed.pptx"),
    @services.Cancelled,
    path => {
      @services.Failure(
        @services.ServiceError::new(
          code="permission-denied",
          message="cannot read " + path,
        ),
      )
    },
    _path => @services.Success(()),
  )
  let after_read_failure = run_file_message(
    model,
    @app.OpenFileRequested,
    read_failed.environment,
  )
  inspect(after_read_failure.revision_value(), content=revision.to_string())
  inspect(after_read_failure.current_slide_title(), content="MoOffice M0")
  match after_read_failure.active_error_value() {
    Some(message) =>
      inspect(message.contains("permission-denied"), content="true")
    None => fail("read failure was not visible")
  }

  let unavailable = @services.AppEnvironment::new()
  let after_unavailable = run_file_message(
    model,
    @app.OpenFileRequested,
    unavailable,
  )
  inspect(after_unavailable.revision_value(), content=revision.to_string())
  inspect(after_unavailable.current_slide_title(), content="MoOffice M0")
  match after_unavailable.active_error_value() {
    Some(message) => inspect(message.contains("unavailable"), content="true")
    None => fail("unavailable service was not visible")
  }
}

///|
#cfg(target="native")
test "save-as and write cancellation keep dirty content and the old path" {
  let model = dirty_slide_model()
  let original_path = model.save_path_value()
  let cancelled = run_file_message(
    model,
    @app.SaveFileAsRequested,
    file_dialog_harness(
      @services.Cancelled,
      @services.Cancelled,
      _path => @services.Success(Bytes::from_array([])),
      _path => @services.Success(()),
    ).environment,
  )
  inspect(cancelled.is_dirty(), content="true")
  inspect(cancelled.save_path_value(), content=original_path)
  match cancelled.active_error_value() {
    Some(message) => inspect(message.contains("已取消"), content="true")
    None => fail("save-as cancellation was not visible")
  }

  let write_cancelled = run_file_message(
    model,
    @app.SaveFileAsRequested,
    file_dialog_harness(
      @services.Cancelled,
      @services.Success("/tmp/mooffice-cancelled-write.pptx"),
      _path => @services.Success(Bytes::from_array([])),
      _path => @services.Cancelled,
    ).environment,
  )
  inspect(write_cancelled.is_dirty(), content="true")
  inspect(write_cancelled.save_path_value(), content=original_path)
  match write_cancelled.active_error_value() {
    Some(message) => inspect(message.contains("已取消"), content="true")
    None => fail("write cancellation was not visible")
  }
}

///|
#cfg(target="native")
test "unknown extension and parser failure keep the current document" {
  let model = @app.Model::new()
  let revision = model.revision_value()
  let bytes = Bytes::from_array([0x50, 0x4b, 0x00])
  let unknown = file_dialog_harness(
    @services.Success("fixtures/not-a-document.txt"),
    @services.Cancelled,
    _path => @services.Success(bytes),
    _path => @services.Success(()),
  )
  let after_unknown = run_file_message(
    model,
    @app.OpenFileRequested,
    unknown.environment,
  )
  inspect(after_unknown.revision_value(), content=revision.to_string())
  inspect(after_unknown.current_slide_title(), content="MoOffice M0")
  match after_unknown.active_error_value() {
    Some(message) =>
      inspect(message.contains("不支持的文件类型"), content="true")
    None => fail("unknown extension was not visible")
  }

  let corrupt = file_dialog_harness(
    @services.Success("fixtures/corrupt.pptx"),
    @services.Cancelled,
    _path => @services.Success(bytes),
    _path => @services.Success(()),
  )
  let after_corrupt = run_file_message(
    model,
    @app.OpenFileRequested,
    corrupt.environment,
  )
  inspect(after_corrupt.revision_value(), content=revision.to_string())
  inspect(after_corrupt.current_slide_title(), content="MoOffice M0")
  match after_corrupt.active_error_value() {
    Some(message) =>
      inspect(message.contains("PPTX 解析失败"), content="true")
    None => fail("parser failure was not visible")
  }
}

///|
#cfg(target="native")
test "save as slide serializes writes and clears dirty only after success" {
  let model = dirty_slide_model()
  inspect(model.is_dirty(), content="true")
  let path = "/tmp/mooffice-slide-save-as.pptx"
  let harness = file_dialog_harness(
    @services.Cancelled,
    @services.Success(path),
    _path => {
      @services.Failure(
        @services.ServiceError::new(code="unused", message="unused"),
      )
    },
    _path => @services.Success(()),
  )
  let (requested, dialog_messages) = step_file_message(
    model,
    @app.SaveFileAsRequested,
    harness.environment,
  )
  inspect(requested.is_dirty(), content="true")
  inspect(dialog_messages.length(), content="1")
  let (picked, write_messages) = step_file_message(
    requested,
    dialog_messages[0],
    harness.environment,
  )
  inspect(picked.is_dirty(), content="true")
  inspect(write_messages.length(), content="1")
  let saved = run_file_message(picked, write_messages[0], harness.environment)
  inspect(saved.is_dirty(), content="false")
  inspect(saved.save_path_value(), content=path)
  inspect(saved.active_status_value(), content="已另存为 " + path)
  inspect(saved.active_error_value() is None, content="true")
  inspect(harness.save_options.length(), content="1")
  inspect(harness.save_options[0].title, content="另存为")
  inspect(harness.save_options[0].filters == ["pptx"], content="true")
  match harness.save_options[0].default_name {
    Some(name) => inspect(name.has_suffix(".pptx"), content="true")
    None => fail("save-as dialog has no default file name")
  }
  inspect(harness.written_paths.length(), content="1")
  inspect(harness.written_paths[0], content=path)
  inspect(harness.written_bytes.length(), content="1")
  let reopened = @engine.PptxDocument::load(
    harness.written_bytes[0].to_fixedarray(),
  ) catch {
    error => fail("saved slide reopen failed: " + error.to_string())
  }
  let slide = reopened.slide_at(0) catch {
    error => fail("saved slide read failed: " + error.to_string())
  }
  inspect(shape_text(slide, 2), content="另存为标题")
}

///|
#cfg(target="native")
test "save as sheet serializes writes and clears dirty only after success" {
  let model = dirty_sheet_model()
  inspect(model.is_dirty(), content="true")
  let path = "/tmp/mooffice-sheet-save-as.xlsx"
  let harness = file_dialog_harness(
    @services.Cancelled,
    @services.Success(path),
    _path => {
      @services.Failure(
        @services.ServiceError::new(code="unused", message="unused"),
      )
    },
    _path => @services.Success(()),
  )
  let saved = run_file_message(
    model,
    @app.SaveFileAsRequested,
    harness.environment,
  )
  inspect(saved.is_dirty(), content="false")
  inspect(saved.save_path_value(), content=path)
  inspect(saved.active_status_value(), content="已另存为 " + path)
  inspect(harness.save_options.length(), content="1")
  inspect(harness.save_options[0].filters == ["xlsx"], content="true")
  match harness.save_options[0].default_name {
    Some(name) => inspect(name.has_suffix(".xlsx"), content="true")
    None => fail("save-as dialog has no default file name")
  }
  inspect(harness.written_bytes.length(), content="1")
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-save-as.xlsx",
    initial_bytes=Some(harness.written_bytes[0]),
  )
  inspect(reopened.document_kind() == @app.MoSheet, content="true")
  inspect(reopened.sheet_names() == ["概览", "数据"], content="true")
  let cell = match reopened.sheet_cell(1, 4, 1) {
    Some(cell) => cell
    None => fail("saved sheet cell is missing")
  }
  inspect(cell.display, content="另存为单元格")
}

///|
#cfg(target="native")
test "save as write serializes writes and clears dirty only after success" {
  let model = dirty_write_model()
  inspect(model.is_dirty(), content="true")
  let path = "/tmp/mooffice-write-save-as.docx"
  let harness = file_dialog_harness(
    @services.Cancelled,
    @services.Success(path),
    _path => {
      @services.Failure(
        @services.ServiceError::new(code="unused", message="unused"),
      )
    },
    _path => @services.Success(()),
  )
  let saved = run_file_message(
    model,
    @app.SaveFileAsRequested,
    harness.environment,
  )
  inspect(saved.is_dirty(), content="false")
  inspect(saved.save_path_value(), content=path)
  inspect(saved.active_status_value(), content="已另存为 " + path)
  inspect(harness.save_options.length(), content="1")
  inspect(harness.save_options[0].filters == ["docx"], content="true")
  match harness.save_options[0].default_name {
    Some(name) => inspect(name.has_suffix(".docx"), content="true")
    None => fail("save-as dialog has no default file name")
  }
  inspect(harness.written_bytes.length(), content="1")
  let reopened = @app.Model::new(
    initial_path="fixtures/mooffice-save-as.docx",
    initial_bytes=Some(harness.written_bytes[0]),
  )
  inspect(reopened.document_kind() == @app.MoWrite, content="true")
  inspect(reopened.write_page_count() >= 2, content="true")
  let body = @app.update(reopened, @app.SelectWriteParagraph(1))
  inspect(
    body.write_selected_paragraph_text().contains("另存为段落"),
    content="true",
  )
}

///|
#cfg(target="native")
test "save as write failures keep dirty content and report the service error" {
  let models : Array[@app.Model] = [
    dirty_slide_model(),
    dirty_sheet_model(),
    dirty_write_model(),
  ]
  for model in models {
    let original_path = model.save_path_value()
    let harness = file_dialog_harness(
      @services.Cancelled,
      @services.Success("/tmp/mooffice-write-failure"),
      _path => {
        @services.Failure(
          @services.ServiceError::new(code="unused", message="unused"),
        )
      },
      path => {
        @services.Failure(
          @services.ServiceError::new(
            code="disk-full",
            message="cannot write " + path,
          ),
        )
      },
    )
    let failed = run_file_message(
      model,
      @app.SaveFileAsRequested,
      harness.environment,
    )
    inspect(failed.is_dirty(), content="true")
    inspect(failed.save_path_value(), content=original_path)
    match failed.active_error_value() {
      Some(message) => inspect(message.contains("disk-full"), content="true")
      None => fail("write failure was not visible")
    }
  }
}
