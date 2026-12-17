///|
/// MoSlide M1 application model. The model owns only MoOffice DTOs. Every
/// mutation enters through `Msg` -> `update`, so undo and later agent commands
/// share one command path.

///|
priv struct ChartDraftSeries {
  label : String
  values : Array[String]
}

///|
priv struct ChartDraft {
  shape_id : Int32
  ready : Bool
  kind : @engine.MoChartKind
  title : String
  categories : Array[String]
  series : Array[ChartDraftSeries]
  error : String?
}

///|
fn empty_chart_draft() -> ChartDraft {
  {
    shape_id: 0,
    ready: false,
    kind: @engine.MoChartKind::Bar,
    title: "",
    categories: [],
    series: [],
    error: None,
  }
}

///|
pub struct Model {
  priv document : @engine.PptxDocument?
  priv kind : DocKind
  priv sheet_state : SheetState
  priv write_state : WriteState
  priv selected : Int32
  priv selected_shape_id : Int32?
  priv zoom : Double
  priv dirty : Bool
  priv edit_open : Bool
  priv edit_draft : String
  priv editing_shape_id : Int32
  priv edit_run_mode : Bool
  priv edit_paragraph : Int32
  priv edit_run : Int32
  priv selected_run : (Int32, Int32)?
  priv run_draft : String
  priv inspector_open : Bool
  priv ui_details_open : Bool
  priv ui_ribbon_tab : Int32
  priv ui_ribbon_hover : String
  priv chart_inspector_open : Bool
  priv transition_inspector_open : Bool
  priv notes_inspector_open : Bool
  priv chart_draft : ChartDraft
  priv chart_draft_dirty : Bool
  priv notes_draft : String
  priv notes_draft_slide : Int32
  priv notes_draft_dirty : Bool
  priv table_inspector_open : Bool
  priv animation_inspector_open : Bool
  priv selected_table_cell : (Int32, Int32)?
  priv cell_edit_open : Bool
  priv cell_edit_draft : String
  priv cell_edit_shape_id : Int32
  priv cell_edit_row : Int32
  priv cell_edit_col : Int32
  priv table_col_width_draft : String
  priv animation_effect : @engine.MoAnimEffect
  priv animation_start : @engine.MoAnimStart
  priv animation_duration_draft : String
  priv preview_active : Bool
  priv preview_step : Int32
  priv preview_progress : Double
  priv source_path : String
  priv save_path : String
  priv pending_save_path : String
  priv pending_save_kind : DocKind?
  priv status : String
  priv error : String?
  priv pdf_path : String
  priv pdf_pages : Int32
  priv pdf_bytes : Int32
  priv pdf_error : String?
  priv undo : Array[FixedArray[Byte]]
  priv redo : Array[FixedArray[Byte]]
  priv drag : DragState?
  priv revision : Int32
  priv thumbnail_revision : Int32
  priv thumbnail_slides : Array[@engine.MoSlide]
  priv presentation : @renderer.MoPresentationState
  priv presentation_return_slide : Int32
  priv presentation_return_shape : Int32?
  priv window_controls : @services.WindowControlSource?
}

///|
#derive(Eq, Debug)
pub(all) enum DocKind {
  MoSlide
  MoSheet
  MoWrite
}

///|
priv struct SheetState {
  workbook : @xlsx_engine.MoWorkbook?
  active_sheet : Int32
  selected_row : Int32
  selected_col : Int32
  anchor_row : Int32
  anchor_col : Int32
  zoom : Double
  scroll_x : Double
  scroll_y : Double
  grid_width : Double
  grid_height : Double
  dirty : Bool
  edit_open : Bool
  edit_draft : String
  formula_draft : String
  number_format_open : Bool
  rename_open : Bool
  rename_draft : String
  source_path : String
  save_path : String
  status : String
  error : String?
  undo : Array[FixedArray[Byte]]
  redo : Array[FixedArray[Byte]]
  drag_select : Bool
  resize : SheetResizeState?
  resize_hover : @sheet_renderer.SheetResizeHit?
  clipboard : SheetClipboard?
  system_clipboard : ClipboardBridge?
  selected_chart : Int32?
  cf_panel_open : Bool
  freeze_panel_open : Bool
  cf_threshold_draft : String
  cf_threshold2_draft : String
  cf_fill_draft : String
  cf_font_draft : String
  validation_panel_open : Bool
  comment_panel_open : Bool
  validation_items_draft : String
  validation_allow_blank : Bool
  comment_author_draft : String
  comment_text_draft : String
  comment_draft_ref : String
  m5 : SheetM5State
}

///|
priv struct SheetResizeState {
  hit : @sheet_renderer.SheetResizeHit
  start_x : Double
  start_y : Double
  start_size : Double
  current_size : Double
  snapshot : FixedArray[Byte]
  changed : Bool
}

///|
priv struct SheetClipboard {
  rows : Int32
  cols : Int32
  values : Array[Array[@xlsx_engine.MoCellValue]]
  tsv : String
  cut : Bool
}

///|
/// Optional native clipboard bridge. Implementations must complete
/// synchronously; an unfinished or failed task is reported as unavailable
/// instead of pretending the system clipboard was written.
pub(all) struct ClipboardBridge {
  available : () -> Bool
  read_text : () -> Result[String, String]
  write_text : (String) -> Result[Unit, String]
}

///|
priv struct WriteState {
  doc : @docx_engine.MoDoc?
  page_index : Int32
  selected_paragraph : Int32?
  selected_run : Int32?
  selected_table : Int32?
  selected_cell_row : Int32?
  selected_cell_column : Int32?
  zoom : Double
  scroll_x : Double
  scroll_y : Double
  canvas_width : Double
  canvas_height : Double
  dirty : Bool
  edit_open : Bool
  edit_draft : String
  inspector_open : Bool
  source_path : String
  save_path : String
  status : String
  error : String?
  pdf_path : String
  pdf_pages : Int32
  pdf_bytes : Int32
  pdf_error : String?
  undo : Array[FixedArray[Byte]]
  redo : Array[FixedArray[Byte]]
  m3_panel : WriteM3Panel
  hf_kind : @docx_engine.MoHeaderFooterKind
  hf_variant : @docx_engine.MoHeaderFooterVariant
  hf_editing : Bool
  hf_draft : String
  setup_top_draft : String
  setup_right_draft : String
  setup_bottom_draft : String
  setup_left_draft : String
  setup_header_draft : String
  setup_footer_draft : String
  selected_page_break : Int32?
  m4_structure_open : Bool
  m4_format_open : Bool
  col_width_draft : String
  row_height_draft : String
  row_height_rule : @docx_engine.MoDocHeightRule
  merge_anchor_table : Int32?
  merge_anchor_row : Int32?
  merge_anchor_col : Int32?
  merge_policy : @docx_engine.MoDocMergeContentPolicy
  m5_find_open : Bool
  m5_find_query : String
  m5_find_replacement : String
  m5_find_match_case : Bool
  m5_find_whole_word : Bool
  m5_find_scope_selection : Bool
  m5_find_include_tables : Bool
  m5_find_hits : Array[@docx_engine.MoWriteFindHit]
  m5_find_current : Int32
  m5_replace_count : Int32
  m5_find_status : String
  m5_find_error : String?
  m5_stats_open : Bool
  m5_page_jump_draft : String
}

///|
#derive(Eq)
priv enum WriteM3Panel {
  WriteM3Closed
  WriteM3PageSetup
  WriteM3HeaderFooter
}

///|
pub(all) enum WriteBorderSide {
  WriteBorderTop
  WriteBorderBottom
  WriteBorderLeft
  WriteBorderRight
}

///|
pub(all) enum WritePageSetupField {
  WriteSetupTop
  WriteSetupRight
  WriteSetupBottom
  WriteSetupLeft
  WriteSetupHeader
  WriteSetupFooter
}

///|
priv enum DragKind {
  MoveDrag
  ResizeDrag
}

///|
priv struct DragState {
  kind : DragKind
  handle : @renderer.MoHandle?
  shape_id : Int32
  start_x : Double
  start_y : Double
  initial_frame : @engine.MoFrame
  snapshot : FixedArray[Byte]
  pushed : Bool
}

///|
pub(all) struct CanvasPointerInput {
  x : Double
  y : Double
  width : Double
  height : Double
  phase : @core.PointerPhase
  shift : Bool
}

///|
pub(all) struct CanvasKeyInput {
  key : String
  code : String
  pressed : Bool
  repeat : Bool
  shift : Bool
  control : Bool
  alt : Bool
  meta : Bool
}

///|
pub(all) struct SheetPointerInput {
  x : Double
  y : Double
  width : Double
  height : Double
  phase : @core.PointerPhase
  wheel_x : Double
  wheel_y : Double
  control : Bool
  shift : Bool
}

///|
pub(all) struct WritePointerInput {
  x : Double
  y : Double
  width : Double
  height : Double
  phase : @core.PointerPhase
  wheel_x : Double
  wheel_y : Double
  control : Bool
  shift : Bool
}

///|
pub(all) enum Msg {
  LoadDemo
  LoadBytes(Bytes)
  LoadSheetDemo
  LoadSheetBytes(Bytes)
  LoadWriteDemo
  LoadWriteM3Demo
  LoadWriteM4Demo
  LoadWriteM5Demo
  LoadWriteBytes(Bytes)
  SwitchDocument(DocKind)
  ToggleUiDetails
  SelectRibbonTab(Int32)
  RibbonHover(String, Bool)
  SelectSheet(Int32)
  SelectCell(Int32, Int32)
  SheetPointer(SheetPointerInput)
  SheetKey(CanvasKeyInput)
  SheetScroll(Double, Double)
  SheetZoomBy(Double)
  SheetCopy
  SheetCut
  SheetPaste
  SheetFormat(@xlsx_engine.MoStyleEdit)
  SheetSetNumberFormat(@xlsx_engine.MoNumberFormat)
  SheetNumberFormatExpanded(Bool)
  SheetAddSheet
  SheetDeleteSheet
  StartSheetRename
  SheetRenameDraftChanged(String)
  CommitSheetRename
  CancelSheetRename
  SheetSetRowHeight(Int32, Double)
  SheetSetColWidth(Int32, Double)
  SheetInsertChart(@xlsx_engine.MoSheetChartKind)
  SheetSelectChart(Int32)
  SheetDeleteChart
  SheetToggleCfPanel(Bool)
  SheetToggleFreezePanel(Bool)
  SheetCfThresholdDraftChanged(String)
  SheetCfThreshold2DraftChanged(String)
  SheetCfFillDraftChanged(String)
  SheetCfFontDraftChanged(String)
  SheetApplyDataBar
  SheetApplyColorScale
  SheetApplyIconSet
  SheetApplyCellIs(@xlsx_engine.MoConditionalOperator)
  SheetClearConditionalFormats
  SheetFreezeRows
  SheetFreezeCols
  SheetFreezeAtCell
  SheetUnfreezePanes
  SheetMergeCells
  SheetUnmergeCells
  SheetToggleValidationPanel(Bool)
  SheetToggleCommentPanel(Bool)
  SheetValidationItemsDraftChanged(String)
  SheetToggleValidationAllowBlank
  SheetApplyListValidation
  SheetClearListValidation
  SheetCommentAuthorDraftChanged(String)
  SheetCommentTextDraftChanged(String)
  SheetAddComment
  SheetReplaceComment
  SheetDeleteComment
  SheetToggleFindPanel(Bool)
  SheetFindQueryChanged(String)
  SheetReplaceDraftChanged(String)
  SheetToggleFindMatchCase
  SheetToggleFindWholeCell
  SheetToggleFindIncludeFormulas
  SheetToggleFindScope
  SheetFindNext
  SheetFindPrevious
  SheetReplaceCurrent
  SheetReplaceAll
  SheetToggleSortPanel(Bool)
  SheetSortPickerExpanded(Bool)
  SheetSortKeyChanged(Int32)
  SheetToggleSortHeader
  SheetSortAscending
  SheetSortDescending
  SheetApplySort
  SheetToggleFilterPanel(Bool)
  SheetFilterPickerExpanded(Bool)
  SheetFilterColumnChanged(Int32)
  SheetToggleFilterValue(String)
  SheetSelectAllFilterValues
  SheetApplyFilter
  SheetClearFilter
  SelectWritePage(Int32)
  SelectWriteParagraph(Int32)
  SelectWriteRun(Int32, Int32)
  SelectWriteCell(Int32, Int32, Int32)
  WritePointer(WritePointerInput)
  WriteKey(CanvasKeyInput)
  WriteZoomBy(Double)
  StartWriteParagraphEdit
  WriteDraftChanged(String)
  CommitWriteParagraph
  CancelWriteParagraphEdit
  WriteToggleBold
  WriteToggleItalic
  WriteToggleUnderline
  WriteSetFontSize(Double)
  WriteSetColor(@docx_engine.MoDocColor)
  WriteSetAlignment(@docx_engine.MoDocAlign)
  InsertWriteParagraph
  DeleteWriteParagraph
  ToggleWriteTextInspector
  ToggleWritePageSetup
  ToggleWriteHeaderFooter
  WriteSelectHeaderFooterKind(@docx_engine.MoHeaderFooterKind)
  WriteSelectHeaderFooterVariant(@docx_engine.MoHeaderFooterVariant)
  StartWriteHeaderFooterEdit
  WriteHeaderFooterDraftChanged(String)
  CommitWriteHeaderFooter
  CancelWriteHeaderFooterEdit
  WriteSetPaper(@docx_engine.MoPaper)
  WriteSetOrientation(@docx_engine.MoOrientation)
  WritePageSetupDraftChanged(WritePageSetupField, String)
  WriteApplyPageSetup
  InsertWritePageBreak
  DeleteWritePageBreak
  SelectWritePageBreak(Int32)
  ToggleWriteStructurePanel
  ToggleWriteFormatPanel
  WriteInsertRowAbove
  WriteInsertRowBelow
  WriteInsertColumnLeft
  WriteInsertColumnRight
  WriteDeleteRow
  WriteDeleteColumn
  WriteColumnWidthDraftChanged(String)
  WriteRowHeightDraftChanged(String)
  WriteRowHeightRuleChanged(@docx_engine.MoDocHeightRule)
  WriteApplyColumnWidth
  WriteApplyRowHeight
  WriteSetMergeAnchor
  WriteMergeCells
  WriteSplitCell
  WriteSetMergePolicy(@docx_engine.MoDocMergeContentPolicy)
  WriteSetCellShading(@docx_engine.MoDocColor?)
  WriteSetCellBorders(@docx_engine.MoDocCellBorderUpdate)
  WriteSetCellBorderSide(WriteBorderSide)
  WriteClearCellBorders
  WriteSetCellHorizontalAlignment(@docx_engine.MoDocAlign)
  WriteSetCellVerticalAlignment(@docx_engine.MoDocVerticalAlign)
  ToggleWriteFindPanel
  ToggleWriteStatsPanel
  WriteFindQueryChanged(String)
  WriteFindReplacementChanged(String)
  WriteToggleFindMatchCase
  WriteToggleFindWholeWord
  WriteToggleFindScopeSelection
  WriteToggleFindIncludeTables
  WriteFindNext
  WriteFindPrevious
  WriteReplaceCurrent
  WriteReplaceAll
  WritePageJumpDraftChanged(String)
  WriteJumpPage
  StartCellEdit
  CellDraftChanged(String)
  CommitCell
  CancelCellEdit
  FormulaDraftChanged(String)
  CommitFormula
  SelectSlide(Int32)
  CanvasPointer(CanvasPointerInput)
  CanvasKey(CanvasKeyInput)
  CanvasDoubleTap
  ClearSelection
  DeleteSelected
  NudgeSelected(Int64, Int64)
  DuplicateShape
  BringForward
  SendBackward
  StartTitleEdit
  StartTextEditSelected
  StartRunEditSelected
  TextDraftChanged(String)
  TitleDraftChanged(String)
  CommitTitle
  CommitText
  CommitTextAndNewParagraph
  CancelTitleEdit
  CancelTextEdit
  SelectRun(Int32, Int32)
  RunDraftChanged(String)
  CommitRunDraft
  CancelRunDraft
  ToggleTextInspector
  ToggleBold
  ToggleItalic
  ToggleUnderline
  ChangeFontSize(Double)
  SetTextColor(Int32)
  SetAlignment(@engine.MoAlign)
  InsertShape(@engine.MoInsertKind)
  InsertPicture
  InsertChart(@engine.MoChartKind)
  ToggleChartInspector
  ToggleTransitionInspector
  ToggleNotesInspector
  ChartTitleDraftChanged(String)
  ChartCategoryDraftChanged(Int32, String)
  ChartSeriesLabelDraftChanged(Int32, String)
  ChartSeriesValueDraftChanged(Int32, Int32, String)
  AddChartCategory
  DeleteChartCategory(Int32)
  AddChartSeries
  DeleteChartSeries(Int32)
  CommitChartData
  CancelChartData
  SetTransition(@engine.MoTransitionKind)
  SetTransitionDirection(@engine.MoTransitionDirection)
  SetTransitionSpeed(@engine.MoTransitionSpeed)
  SetTransitionAdvance(Int32?)
  ToggleTransitionClick
  NotesDraftChanged(String)
  CommitNotes
  CancelNotes
  InsertTable
  ToggleTableInspector
  ToggleAnimationInspector
  SelectTableCell(Int32, Int32)
  StartTableCellEdit
  TableCellDraftChanged(String)
  CommitTableCell
  CancelTableCellEdit
  InsertTableRow
  DeleteTableRow
  InsertTableColumn
  DeleteTableColumn
  TableColumnWidthDraftChanged(String)
  ApplyTableColumnWidth
  AnimationEffectChanged(@engine.MoAnimEffect)
  AnimationStartChanged(@engine.MoAnimStart)
  AnimationDurationDraftChanged(String)
  AddAnimation
  RemoveShapeAnimations
  StartAnimationPreview
  ExitAnimationPreview
  AnimationPreviewAdvance
  AnimationPreviewBack
  AnimationPreviewRestart
  StartPresentation(Bool)
  ExitPresentation
  PresentationKey(CanvasKeyInput)
  PresentationTick(Double)
  PresentationAdvance
  PresentationBackward
  PresentationHome(Bool)
  PresentationEnd(Bool)
  PresentationToggleBlack
  PresentationToggleNotes
  PresentationToggleFullscreen
  PresentationSeek(Int32, Int32, Double)
  ExportPdf
  AddSlide
  DuplicateSlide
  DeleteSlide
  MoveSlideUp
  MoveSlideDown
  Undo
  Redo
  Save
  OpenFileRequested
  SaveFileAsRequested
  FileOpenPicked(@services.ServiceTaskResult[String])
  FileReadCompleted(String, @services.ServiceTaskResult[Bytes])
  FileSavePicked(@services.ServiceTaskResult[String])
  FileWriteCompleted(String, @services.ServiceTaskResult[Unit])
}

///|
fn default_save_path() -> String {
  "moslide-demo-edited.pptx"
}

///|
fn default_sheet_save_path() -> String {
  "mosheet-demo-edited.xlsx"
}

///|
fn default_write_save_path() -> String {
  "mowrite-demo-edited.docx"
}

///|
fn empty_sheet_state() -> SheetState {
  {
    workbook: None,
    active_sheet: 0,
    selected_row: 1,
    selected_col: 1,
    anchor_row: 1,
    anchor_col: 1,
    zoom: 1.0,
    scroll_x: 0.0,
    scroll_y: 0.0,
    grid_width: 900.0,
    grid_height: 520.0,
    dirty: false,
    edit_open: false,
    edit_draft: "",
    formula_draft: "",
    number_format_open: false,
    rename_open: false,
    rename_draft: "",
    source_path: "",
    save_path: default_sheet_save_path(),
    status: "正在加载 MoSheet 演示",
    error: None,
    undo: [],
    redo: [],
    drag_select: false,
    resize: None,
    resize_hover: None,
    clipboard: None,
    system_clipboard: None,
    selected_chart: None,
    cf_panel_open: false,
    freeze_panel_open: false,
    cf_threshold_draft: "30",
    cf_threshold2_draft: "80",
    cf_fill_draft: "FFC7CE",
    cf_font_draft: "9C0006",
    validation_panel_open: false,
    comment_panel_open: false,
    validation_items_draft: "",
    validation_allow_blank: true,
    comment_author_draft: "wzzc-dev",
    comment_text_draft: "",
    comment_draft_ref: "",
    m5: empty_sheet_m5_state(),
  }
}

///|
fn empty_write_state() -> WriteState {
  {
    doc: None,
    page_index: 0,
    selected_paragraph: None,
    selected_run: None,
    selected_table: None,
    selected_cell_row: None,
    selected_cell_column: None,
    zoom: 1.0,
    scroll_x: 0.0,
    scroll_y: 0.0,
    canvas_width: 900.0,
    canvas_height: 520.0,
    dirty: false,
    edit_open: false,
    edit_draft: "",
    inspector_open: true,
    source_path: "",
    save_path: default_write_save_path(),
    status: "正在加载 MoWrite 演示",
    error: None,
    pdf_path: "",
    pdf_pages: 0,
    pdf_bytes: 0,
    pdf_error: None,
    undo: [],
    redo: [],
    m3_panel: WriteM3Closed,
    hf_kind: @docx_engine.Header,
    hf_variant: @docx_engine.Default,
    hf_editing: false,
    hf_draft: "",
    setup_top_draft: "72",
    setup_right_draft: "72",
    setup_bottom_draft: "72",
    setup_left_draft: "72",
    setup_header_draft: "36",
    setup_footer_draft: "36",
    selected_page_break: None,
    m4_structure_open: false,
    m4_format_open: false,
    col_width_draft: "",
    row_height_draft: "",
    row_height_rule: @docx_engine.MoDocHeightRule::AtLeast,
    merge_anchor_table: None,
    merge_anchor_row: None,
    merge_anchor_col: None,
    merge_policy: @docx_engine.MoDocMergeContentPolicy::KeepOrigin,
    m5_find_open: false,
    m5_find_query: "",
    m5_find_replacement: "",
    m5_find_match_case: false,
    m5_find_whole_word: false,
    m5_find_scope_selection: false,
    m5_find_include_tables: true,
    m5_find_hits: [],
    m5_find_current: -1,
    m5_replace_count: 0,
    m5_find_status: "查找面板已关闭",
    m5_find_error: None,
    m5_stats_open: false,
    m5_page_jump_draft: "1",
  }
}

///|
fn empty_model() -> Model {
  {
    document: None,
    kind: MoSlide,
    sheet_state: empty_sheet_state(),
    write_state: empty_write_state(),
    selected: 0,
    selected_shape_id: None,
    zoom: 1.0,
    dirty: false,
    edit_open: false,
    edit_draft: "",
    editing_shape_id: 0,
    edit_run_mode: false,
    edit_paragraph: 0,
    edit_run: 0,
    selected_run: None,
    run_draft: "",
    inspector_open: true,
    ui_details_open: false,
    ui_ribbon_tab: 0,
    ui_ribbon_hover: "",
    chart_inspector_open: false,
    transition_inspector_open: false,
    notes_inspector_open: false,
    chart_draft: empty_chart_draft(),
    chart_draft_dirty: false,
    notes_draft: "",
    notes_draft_slide: -2,
    notes_draft_dirty: false,
    table_inspector_open: false,
    animation_inspector_open: false,
    selected_table_cell: None,
    cell_edit_open: false,
    cell_edit_draft: "",
    cell_edit_shape_id: 0,
    cell_edit_row: 0,
    cell_edit_col: 0,
    table_col_width_draft: "",
    animation_effect: @engine.MoAnimEffect::Fade,
    animation_start: @engine.MoAnimStart::OnClick,
    animation_duration_draft: "600",
    preview_active: false,
    preview_step: 0,
    preview_progress: 0.0,
    source_path: "",
    save_path: default_save_path(),
    pending_save_path: "",
    pending_save_kind: None,
    status: "正在加载演示",
    error: None,
    pdf_path: "",
    pdf_pages: 0,
    pdf_bytes: 0,
    pdf_error: None,
    undo: [],
    redo: [],
    drag: None,
    revision: 0,
    thumbnail_revision: -1,
    thumbnail_slides: [],
    presentation: @renderer.MoPresentationState::idle(),
    presentation_return_slide: 0,
    presentation_return_shape: None,
    window_controls: None,
  }
}

///|
fn revision_with(model : Model, document : @engine.PptxDocument) -> Model {
  let revision = model.revision + 1
  {
    ..model,
    revision,
    thumbnail_revision: revision,
    thumbnail_slides: document.slides(),
  }
}

///|
fn load_document(
  model : Model,
  document : @engine.PptxDocument,
  source_path : String,
  save_path : String,
  status : String,
) -> Model {
  let base : Model = {
    ..model,
    kind: MoSlide,
    document: Some(document),
    selected: 0,
    selected_shape_id: None,
    dirty: false,
    edit_open: false,
    edit_draft: "",
    editing_shape_id: 0,
    edit_run_mode: false,
    edit_paragraph: 0,
    edit_run: 0,
    selected_run: None,
    run_draft: "",
    chart_inspector_open: false,
    transition_inspector_open: false,
    notes_inspector_open: false,
    chart_draft: empty_chart_draft(),
    chart_draft_dirty: false,
    notes_draft: "",
    notes_draft_slide: -2,
    notes_draft_dirty: false,
    table_inspector_open: false,
    animation_inspector_open: false,
    selected_table_cell: None,
    cell_edit_open: false,
    cell_edit_draft: "",
    cell_edit_shape_id: 0,
    cell_edit_row: 0,
    cell_edit_col: 0,
    table_col_width_draft: "",
    animation_effect: @engine.MoAnimEffect::Fade,
    animation_start: @engine.MoAnimStart::OnClick,
    animation_duration_draft: "600",
    preview_active: false,
    preview_step: 0,
    preview_progress: 0.0,
    source_path,
    save_path,
    status,
    error: None,
    pdf_path: "",
    pdf_pages: 0,
    pdf_bytes: 0,
    pdf_error: None,
    undo: [],
    redo: [],
    drag: None,
    presentation: @renderer.MoPresentationState::idle(),
    presentation_return_slide: 0,
    presentation_return_shape: None,
  }
  revision_with(base, document)
}

///|
pub fn Model::new(
  initial_path~ : String = "",
  initial_bytes~ : Bytes? = None,
  clipboard~ : ClipboardBridge? = None,
  window_controls~ : @services.WindowControlSource? = None,
) -> Model {
  let base = {
    ..empty_model(),
    sheet_state: { ..empty_sheet_state(), system_clipboard: clipboard, },
    window_controls,
  }
  match initial_bytes {
    Some(bytes) =>
      if is_docx_path(initial_path) {
        base.load_write_initial_bytes(bytes, initial_path)
      } else if is_xlsx_path(initial_path) {
        base.load_sheet_initial_bytes(bytes, initial_path)
      } else {
        base.load_initial_bytes(bytes, initial_path)
      }
    None =>
      if is_docx_path(initial_path) {
        {
          ..base,
          kind: MoWrite,
          write_state: {
            ..empty_write_state(),
            source_path: initial_path,
            save_path: initial_path,
            status: "打开文件失败",
            error: Some("CLI 路径没有提供文件字节"),
          },
        }
      } else if is_xlsx_path(initial_path) {
        {
          ..base,
          kind: MoSheet,
          sheet_state: {
            ..empty_sheet_state(),
            system_clipboard: clipboard,
            source_path: initial_path,
            save_path: initial_path,
            status: "打开文件失败",
            error: Some("CLI 路径没有提供文件字节"),
          },
        }
      } else {
        base.load_demo()
      }
  }
}

///|
fn is_xlsx_path(path : String) -> Bool {
  let lower = path.to_lower()
  lower.has_suffix(".xlsx") || lower.has_suffix(".xlsm")
}

///|
fn is_docx_path(path : String) -> Bool {
  let lower = path.to_lower()
  lower.has_suffix(".docx")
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
  load_document(
    self,
    document,
    "",
    default_save_path(),
    "已加载内置演示",
  )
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
  load_document(
    self,
    document,
    source_path,
    if source_path == "" {
      default_save_path()
    } else {
      source_path
    },
    if source_path == "" {
      "已从字节加载演示"
    } else {
      "已打开 " + source_path
    },
  )
}

///|
fn sheet_state_for_document(
  workbook : @xlsx_engine.MoWorkbook,
  source_path : String,
  save_path : String,
  status : String,
) -> SheetState {
  let max_sheet = (workbook.sheet_count() - 1).max(0)
  let active = @sheet_renderer.clamp_i32(
    workbook.active_sheet_index(),
    0,
    max_sheet,
  )
  let result : SheetState = {
    ..empty_sheet_state(),
    workbook: Some(workbook),
    active_sheet: active,
    source_path,
    save_path,
    status,
    error: None,
  }
  result
}

///|
fn load_sheet_document(
  model : Model,
  workbook : @xlsx_engine.MoWorkbook,
  source_path : String,
  save_path : String,
  status : String,
) -> Model {
  let sheet_state = sheet_state_for_document(
    workbook, source_path, save_path, status,
  )
  let sheet_state = refresh_formula_draft({
    ..sheet_state,
    system_clipboard: model.sheet_state.system_clipboard,
  })
  { ..model, kind: MoSheet, sheet_state, }
}

///|
fn Model::load_sheet_demo(self : Model) -> Model {
  let workbook = @xlsx_engine.MoWorkbook::demo() catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..empty_sheet_state(),
          status: "内置 MoSheet 演示加载失败",
          error: Some(error.to_string()),
        },
      }
  }
  load_sheet_document(
    self,
    workbook,
    "",
    default_sheet_save_path(),
    "已加载 MoSheet 内置演示",
  )
}

///|
fn Model::load_sheet_initial_bytes(
  self : Model,
  bytes : Bytes,
  source_path : String,
) -> Model {
  let workbook = @xlsx_engine.MoWorkbook::load(bytes.to_fixedarray()) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..empty_sheet_state(),
          system_clipboard: self.sheet_state.system_clipboard,
          source_path,
          save_path: if source_path == "" {
            default_sheet_save_path()
          } else {
            source_path
          },
          status: "打开 XLSX 文件失败",
          error: Some(error.to_string()),
        },
      }
  }
  load_sheet_document(
    self,
    workbook,
    source_path,
    if source_path == "" {
      default_sheet_save_path()
    } else {
      source_path
    },
    if source_path == "" {
      "已从字节加载 MoSheet 演示"
    } else {
      "已打开 " + source_path
    },
  )
}

///|
fn write_state_for_document(
  doc : @docx_engine.MoDoc,
  source_path : String,
  save_path : String,
  status : String,
) -> WriteState {
  let setup = doc.page_setup()
  let (selected_paragraph, page_index) = match doc.first_editable_paragraph() {
    Some(index) => {
      let page = match doc.page_for_paragraph(index) {
        Some(page) => page
        None => 0
      }
      (Some(index), page)
    }
    None => (None, 0)
  }
  let selected_run = match selected_paragraph {
    Some(index) =>
      match doc.paragraph_at(index) {
        Some(paragraph) =>
          if paragraph.runs.length() > 0 {
            Some(0)
          } else {
            None
          }
        None => None
      }
    None => None
  }
  let edit_draft = match selected_paragraph {
    Some(index) =>
      match doc.paragraph_at(index) {
        Some(paragraph) =>
          match selected_run {
            Some(run_index) =>
              match paragraph.run_at(run_index) {
                Some(run) => run.text
                None => ""
              }
            None => paragraph.plain_text
          }
        None => ""
      }
    None => ""
  }
  {
    ..empty_write_state(),
    doc: Some(doc),
    page_index,
    selected_paragraph,
    selected_run,
    edit_draft,
    source_path,
    save_path,
    status,
    error: None,
    setup_top_draft: setup.margin_top_pt.to_string(),
    setup_right_draft: setup.margin_right_pt.to_string(),
    setup_bottom_draft: setup.margin_bottom_pt.to_string(),
    setup_left_draft: setup.margin_left_pt.to_string(),
    setup_header_draft: setup.header_pt.to_string(),
    setup_footer_draft: setup.footer_pt.to_string(),
  }
}

///|
fn load_write_document(
  model : Model,
  doc : @docx_engine.MoDoc,
  source_path : String,
  save_path : String,
  status : String,
) -> Model {
  {
    ..model,
    kind: MoWrite,
    write_state: write_state_for_document(doc, source_path, save_path, status),
  }
}

///|
fn write_demo_error(model : Model, message : String) -> Model {
  {
    ..model,
    kind: MoWrite,
    write_state: {
      ..empty_write_state(),
      status: "内置 MoWrite 演示加载失败",
      error: Some(message),
    },
  }
}

///|
#cfg(target="native")
fn write_demo_result() -> Result[@docx_engine.MoDoc, String] {
  let doc = @docx_engine.MoDoc::demo() catch {
    error => return Err(error.to_string())
  }
  Ok(doc)
}

///|
#cfg(target="wasm-gc")
fn write_demo_result() -> Result[@docx_engine.MoDoc, String] {
  Ok(@docx_engine.MoDoc::demo())
}

///|
fn Model::load_write_demo(self : Model) -> Model {
  match write_demo_result() {
    Ok(doc) =>
      load_write_document(
        self,
        doc,
        "",
        default_write_save_path(),
        "已加载 MoWrite 内置演示",
      )
    Err(message) => write_demo_error(self, message)
  }
}

///|
#cfg(target="native")
fn write_m3_demo_result() -> Result[@docx_engine.MoDoc, String] {
  let doc = @docx_engine.MoDoc::demo_m3() catch {
    error => return Err(error.to_string())
  }
  Ok(doc)
}

///|
#cfg(target="wasm-gc")
fn write_m3_demo_result() -> Result[@docx_engine.MoDoc, String] {
  Ok(@docx_engine.MoDoc::demo_m3())
}

///|
fn Model::load_write_m3_demo(self : Model) -> Model {
  match write_m3_demo_result() {
    Ok(doc) =>
      load_write_document(
        self,
        doc,
        "",
        default_write_save_path(),
        "已加载 MoWrite M3 演示（页眉页脚/分页符/页面设置）",
      )
    Err(message) => write_demo_error(self, message)
  }
}

///|
#cfg(target="native")
fn write_m4_demo_result() -> Result[@docx_engine.MoDoc, String] {
  let doc = @docx_engine.MoDoc::demo_m4() catch {
    error => return Err(error.to_string())
  }
  Ok(doc)
}

///|
#cfg(target="wasm-gc")
fn write_m4_demo_result() -> Result[@docx_engine.MoDoc, String] {
  Ok(@docx_engine.MoDoc::demo_m4())
}

///|
fn Model::load_write_m4_demo(self : Model) -> Model {
  match write_m4_demo_result() {
    Ok(doc) =>
      load_write_document(
        self,
        doc,
        "",
        default_write_save_path(),
        "已加载 MoWrite M4 演示（表格结构/格式）",
      )
    Err(message) => write_demo_error(self, message)
  }
}

///|
#cfg(target="native")
fn write_m5_demo_result() -> Result[@docx_engine.MoDoc, String] {
  let doc = @docx_engine.MoDoc::demo_m5() catch {
    error => return Err(error.to_string())
  }
  Ok(doc)
}

///|
#cfg(target="wasm-gc")
fn write_m5_demo_result() -> Result[@docx_engine.MoDoc, String] {
  Ok(@docx_engine.MoDoc::demo_m5())
}

///|
fn Model::load_write_m5_demo(self : Model) -> Model {
  match write_m5_demo_result() {
    Ok(doc) =>
      load_write_document(
        self,
        doc,
        "",
        default_write_save_path(),
        "已加载 MoWrite M5 演示（查找替换/字数统计/跨页导航）",
      )
    Err(message) => write_demo_error(self, message)
  }
}

///|
fn Model::load_write_initial_bytes(
  self : Model,
  bytes : Bytes,
  source_path : String,
) -> Model {
  let doc = @docx_engine.MoDoc::load(bytes.to_fixedarray()) catch {
    error =>
      return {
        ..self,
        kind: MoWrite,
        write_state: {
          ..empty_write_state(),
          source_path,
          save_path: if source_path == "" {
            default_write_save_path()
          } else {
            source_path
          },
          status: "打开 DOCX 文件失败",
          error: Some(error.to_string()),
        },
      }
  }
  load_write_document(
    self,
    doc,
    source_path,
    if source_path == "" {
      default_write_save_path()
    } else {
      source_path
    },
    if source_path == "" {
      "已从字节加载 MoWrite 演示"
    } else {
      "已打开 " + source_path
    },
  )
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
pub fn Model::selected_shape_id(self : Model) -> Int32? {
  self.selected_shape_id
}

///|
pub fn Model::selected_shape(self : Model) -> @engine.MoShape? {
  match self.current_slide() {
    Some(slide) =>
      match self.selected_shape_id {
        Some(id) => find_shape(slide, id)
        None => None
      }
    None => None
  }
}

///|
pub fn Model::selected_run_address(self : Model) -> (Int32, Int32)? {
  self.selected_run
}

///|
pub fn Model::selected_run_value(self : Model) -> @engine.MoRun? {
  let (paragraph_index, run_index) = match self.selected_run {
    Some(value) => value
    None => return None
  }
  match self.selected_shape() {
    Some(shape) =>
      if paragraph_index < 0 || paragraph_index >= shape.paragraphs.length() {
        None
      } else {
        let paragraph = shape.paragraphs[paragraph_index]
        if run_index < 0 || run_index >= paragraph.runs.length() {
          None
        } else {
          Some(paragraph.runs[run_index])
        }
      }
    None => None
  }
}

///|
pub fn Model::editing_run_mode(self : Model) -> Bool {
  self.edit_run_mode
}

///|
pub fn Model::editing_run_address(self : Model) -> (Int32, Int32) {
  (self.edit_paragraph, self.edit_run)
}

///|
pub fn Model::run_draft_value(self : Model) -> String {
  self.run_draft
}

///|
pub fn Model::text_inspector_open(self : Model) -> Bool {
  self.inspector_open
}

///|
pub fn Model::pdf_path_value(self : Model) -> String {
  self.pdf_path
}

///|
pub fn Model::pdf_pages_value(self : Model) -> Int32 {
  self.pdf_pages
}

///|
pub fn Model::pdf_bytes_value(self : Model) -> Int32 {
  self.pdf_bytes
}

///|
pub fn Model::pdf_error_value(self : Model) -> String? {
  self.pdf_error
}

///|
pub fn Model::status_value(self : Model) -> String {
  self.status
}

///|
pub fn Model::error_value(self : Model) -> String? {
  self.error
}

///|
pub fn Model::pdf_available_value(_self : Model) -> Bool {
  @pdf_engine.pdf_available()
}

///|
pub fn Model::pdf_unavailable_value(_self : Model) -> String? {
  @pdf_engine.unavailable_reason()
}

///|
pub fn Model::current_slide_title(self : Model) -> String {
  selected_slide_title(self)
}

///|
pub fn Model::is_dirty(self : Model) -> Bool {
  match self.kind {
    MoSlide => self.dirty
    MoSheet => self.sheet_state.dirty
    MoWrite => self.write_state.dirty
  }
}

///|
pub fn Model::is_editing(self : Model) -> Bool {
  match self.kind {
    MoSlide => self.edit_open
    MoSheet => self.sheet_state.edit_open
    MoWrite => self.write_state.edit_open || self.write_state.hf_editing
  }
}

///|
pub fn Model::editing_shape(self : Model) -> Int32 {
  self.editing_shape_id
}

///|
pub fn Model::history_length(self : Model) -> Int32 {
  match self.kind {
    MoSlide => self.undo.length()
    MoSheet => self.sheet_state.undo.length()
    MoWrite => self.write_state.undo.length()
  }
}

///|
pub fn Model::undo_length(self : Model) -> Int32 {
  match self.kind {
    MoSlide => self.undo.length()
    MoSheet => self.sheet_state.undo.length()
    MoWrite => self.write_state.undo.length()
  }
}

///|
pub fn Model::redo_length(self : Model) -> Int32 {
  match self.kind {
    MoSlide => self.redo.length()
    MoSheet => self.sheet_state.redo.length()
    MoWrite => self.write_state.redo.length()
  }
}

///|
pub fn Model::save_path_value(self : Model) -> String {
  match self.kind {
    MoSlide => self.save_path
    MoSheet => self.sheet_state.save_path
    MoWrite => self.write_state.save_path
  }
}

///|
pub fn Model::source_path_value(self : Model) -> String {
  match self.kind {
    MoSlide => self.source_path
    MoSheet => self.sheet_state.source_path
    MoWrite => self.write_state.source_path
  }
}

///|
pub fn Model::active_status_value(self : Model) -> String {
  match self.kind {
    MoSlide => self.status
    MoSheet => self.sheet_state.status
    MoWrite => self.write_state.status
  }
}

///|
pub fn Model::active_error_value(self : Model) -> String? {
  match self.kind {
    MoSlide => self.error
    MoSheet => self.sheet_state.error
    MoWrite => self.write_state.error
  }
}

///|
pub fn Model::revision_value(self : Model) -> Int32 {
  self.revision
}

///|
pub fn Model::thumbnail_cache_revision(self : Model) -> Int32 {
  self.thumbnail_revision
}

///|
pub fn Model::thumbnail_slide(self : Model, index : Int32) -> @engine.MoSlide? {
  if self.thumbnail_revision == self.revision &&
    index >= 0 &&
    index < self.thumbnail_slides.length() {
    return Some(self.thumbnail_slides[index])
  }
  match self.document {
    Some(document) => {
      let slide = document.slide_at(index) catch { _ => return None }
      Some(slide)
    }
    None => None
  }
}

///|
pub fn Model::document_kind(self : Model) -> DocKind {
  self.kind
}

///|
pub fn Model::sheet_count(self : Model) -> Int32 {
  match self.sheet_state.workbook {
    Some(workbook) => workbook.sheet_count()
    None => 0
  }
}

///|
pub fn Model::sheet_names(self : Model) -> Array[String] {
  match self.sheet_state.workbook {
    Some(workbook) => workbook.sheet_names()
    None => []
  }
}

///|
pub fn Model::active_sheet_index(self : Model) -> Int32 {
  self.sheet_state.active_sheet
}

///|
pub fn Model::selected_cell(self : Model) -> @xlsx_engine.MoCellAddress {
  { row: self.sheet_state.selected_row, col: self.sheet_state.selected_col, }
}

///|
pub fn Model::selected_cell_value(self : Model) -> @xlsx_engine.MoCell? {
  match self.sheet_state.workbook {
    Some(workbook) =>
      workbook.cell_at(
        self.sheet_state.active_sheet,
        self.sheet_state.selected_row,
        self.sheet_state.selected_col,
      )
    None => None
  }
}

///|
pub fn Model::selected_cell_edit_text(self : Model) -> String {
  match self.selected_cell_value() {
    Some(cell) => cell.edit_text()
    None => ""
  }
}

///|
pub fn Model::sheet_is_editing(self : Model) -> Bool {
  self.sheet_state.edit_open
}

///|
pub fn Model::sheet_formula_draft(self : Model) -> String {
  self.sheet_state.formula_draft
}

///|
pub fn Model::sheet_cell(
  self : Model,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
) -> @xlsx_engine.MoCell? {
  match self.sheet_state.workbook {
    Some(workbook) => workbook.cell_at(sheet_index, row, col)
    None => None
  }
}

///|
pub fn Model::sheet_cell_style(
  self : Model,
  row : Int32,
  col : Int32,
) -> @xlsx_engine.MoCellStyle? {
  match self.sheet_state.workbook {
    Some(workbook) =>
      Some(workbook.cell_style_at(self.sheet_state.active_sheet, row, col))
    None => None
  }
}

///|
pub fn Model::sheet_selection_address(self : Model) -> String {
  sheet_selection_address(self.sheet_state)
}

///|
pub fn Model::sheet_selection_size(self : Model) -> String {
  sheet_selection_size(self.sheet_state)
}

///|
pub fn Model::sheet_row_height(self : Model, row : Int32) -> Double {
  match self.sheet_state.workbook {
    Some(workbook) =>
      workbook.row_height(self.sheet_state.active_sheet, row) catch {
        _ => 0.0
      }
    None => 0.0
  }
}

///|
pub fn Model::sheet_col_width(self : Model, col : Int32) -> Double {
  match self.sheet_state.workbook {
    Some(workbook) =>
      workbook.col_width(self.sheet_state.active_sheet, col) catch {
        _ => 0.0
      }
    None => 0.0
  }
}

///|
pub fn Model::sheet_clipboard_text(self : Model) -> String? {
  match self.sheet_state.clipboard {
    Some(clipboard) => Some(clipboard.tsv)
    None => None
  }
}

///|
pub fn Model::sheet_state_status_contains(self : Model, text : String) -> Bool {
  self.sheet_state.status.contains(text)
}

///|
pub fn Model::sheet_error(self : Model) -> String? {
  self.sheet_state.error
}

///|
pub fn Model::sheet_error_contains(self : Model, text : String) -> Bool {
  match self.sheet_state.error {
    Some(message) => message.contains(text)
    None => false
  }
}

///|
pub fn Model::sheet_clipboard_cut(self : Model) -> Bool {
  match self.sheet_state.clipboard {
    Some(clipboard) => clipboard.cut
    None => false
  }
}

///|
pub fn Model::sheet_has_system_clipboard(self : Model) -> Bool {
  match self.sheet_state.system_clipboard {
    Some(bridge) => (bridge.available)()
    None => false
  }
}

///|
pub fn Model::sheet_style_label(self : Model) -> String {
  let style = self.sheet_cell_style(
    self.sheet_state.selected_row,
    self.sheet_state.selected_col,
  )
  let label = sheet_style_label(style)
  if sheet_range_style_mixed(self.sheet_state) {
    "混合（活动单元格：" + label + "）"
  } else {
    label
  }
}

///|
pub fn Model::sheet_number_format(self : Model) -> @xlsx_engine.MoNumberFormat {
  match
    self.sheet_cell_style(
      self.sheet_state.selected_row,
      self.sheet_state.selected_col,
    ) {
    Some(style) => style.number_format_kind
    None => @xlsx_engine.General
  }
}

///|
pub fn Model::sheet_number_format_mixed(self : Model) -> Bool {
  sheet_range_number_format_mixed(self.sheet_state)
}

///|
pub fn Model::sheet_number_format_label(self : Model) -> String {
  if self.sheet_number_format_mixed() {
    "混合"
  } else {
    self.sheet_number_format().label()
  }
}

///|
pub fn Model::sheet_number_format_open(self : Model) -> Bool {
  self.sheet_state.number_format_open
}

///|
pub fn Model::sheet_rename_open(self : Model) -> Bool {
  self.sheet_state.rename_open
}

///|
pub fn Model::sheet_rename_draft(self : Model) -> String {
  self.sheet_state.rename_draft
}

///|
pub fn Model::sheet_recalc_info(self : Model) -> @xlsx_engine.MoRecalcInfo? {
  match self.sheet_state.workbook {
    Some(workbook) => Some(workbook.recalc_info())
    None => None
  }
}

///|
pub fn Model::sheet_recalc_message(self : Model) -> String {
  match self.sheet_recalc_info() {
    Some(info) => info.message()
    None => "未加载工作簿"
  }
}

///|
pub fn Model::sheet_used_range(self : Model) -> @xlsx_engine.MoUsedRange? {
  let workbook = match self.sheet_state.workbook {
    None => return None
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(self.sheet_state.active_sheet) catch {
    _ => return None
  }
  Some(sheet.used_range)
}

///|
pub fn Model::sheet_zoom(self : Model) -> Double {
  self.sheet_state.zoom
}

///|
pub fn Model::sheet_charts(self : Model) -> Array[@xlsx_engine.MoSheetChart] {
  match self.sheet_state.workbook {
    Some(workbook) => {
      let sheet = workbook.sheet_at(self.sheet_state.active_sheet) catch {
        _ => return []
      }
      sheet.charts
    }
    None => []
  }
}

///|
pub fn Model::sheet_conditional_formats(
  self : Model,
) -> Array[@xlsx_engine.MoConditionalFormat] {
  match self.sheet_state.workbook {
    Some(workbook) => {
      let sheet = workbook.sheet_at(self.sheet_state.active_sheet) catch {
        _ => return []
      }
      sheet.conditional_formats
    }
    None => []
  }
}

///|
pub fn Model::sheet_freeze_panes(self : Model) -> @xlsx_engine.MoFreezePanes {
  match self.sheet_state.workbook {
    Some(workbook) => {
      let sheet = workbook.sheet_at(self.sheet_state.active_sheet) catch {
        _ => return @xlsx_engine.MoFreezePanes::none()
      }
      sheet.freeze_panes
    }
    None => @xlsx_engine.MoFreezePanes::none()
  }
}

///|
pub fn Model::sheet_selected_chart(self : Model) -> Int32? {
  self.sheet_state.selected_chart
}

///|
pub fn Model::sheet_cf_panel_open(self : Model) -> Bool {
  self.sheet_state.cf_panel_open
}

///|
pub fn Model::sheet_freeze_panel_open(self : Model) -> Bool {
  self.sheet_state.freeze_panel_open
}

///|
pub fn Model::sheet_cf_threshold_draft(self : Model) -> String {
  self.sheet_state.cf_threshold_draft
}

///|
pub fn Model::sheet_cf_threshold2_draft(self : Model) -> String {
  self.sheet_state.cf_threshold2_draft
}

///|
pub fn Model::sheet_cf_fill_draft(self : Model) -> String {
  self.sheet_state.cf_fill_draft
}

///|
pub fn Model::sheet_cf_font_draft(self : Model) -> String {
  self.sheet_state.cf_font_draft
}

///|
pub fn Model::sheet_chart_diagnostic_count(self : Model) -> Int32 {
  let mut count = 0
  for chart in self.sheet_charts() {
    if chart.has_diagnostic() {
      count = count + 1
    }
  }
  count
}

///|
fn active_m4_sheet(state : SheetState) -> @xlsx_engine.MoSheet? {
  match state.workbook {
    None => None
    Some(workbook) => {
      let sheet = workbook.sheet_at(state.active_sheet) catch {
        _ => return None
      }
      Some(sheet)
    }
  }
}

///|
pub fn Model::sheet_merged_cells(
  self : Model,
) -> Array[@xlsx_engine.MoMergedRange] {
  match active_m4_sheet(self.sheet_state) {
    Some(sheet) => sheet.merged_cells
    None => []
  }
}

///|
pub fn Model::sheet_data_validations(
  self : Model,
) -> Array[@xlsx_engine.MoDataValidation] {
  match active_m4_sheet(self.sheet_state) {
    Some(sheet) => sheet.data_validations
    None => []
  }
}

///|
pub fn Model::sheet_comments(self : Model) -> Array[@xlsx_engine.MoCellComment] {
  match active_m4_sheet(self.sheet_state) {
    Some(sheet) => sheet.comments
    None => []
  }
}

///|
pub fn Model::sheet_selected_validation(
  self : Model,
) -> @xlsx_engine.MoDataValidation? {
  selected_sheet_validation(self.sheet_state)
}

///|
pub fn Model::sheet_selected_comment(
  self : Model,
) -> @xlsx_engine.MoCellComment? {
  selected_sheet_comment(self.sheet_state)
}

///|
pub fn Model::sheet_merge_count(self : Model) -> Int32 {
  self.sheet_merged_cells().length()
}

///|
pub fn Model::sheet_validation_count(self : Model) -> Int32 {
  self.sheet_data_validations().length()
}

///|
pub fn Model::sheet_comment_count(self : Model) -> Int32 {
  self.sheet_comments().length()
}

///|
pub fn Model::sheet_validation_panel_open(self : Model) -> Bool {
  self.sheet_state.validation_panel_open
}

///|
pub fn Model::sheet_comment_panel_open(self : Model) -> Bool {
  self.sheet_state.comment_panel_open
}

///|
pub fn Model::sheet_validation_items_draft(self : Model) -> String {
  self.sheet_state.validation_items_draft
}

///|
pub fn Model::sheet_validation_allow_blank(self : Model) -> Bool {
  self.sheet_state.validation_allow_blank
}

///|
pub fn Model::sheet_comment_author_draft(self : Model) -> String {
  self.sheet_state.comment_author_draft
}

///|
pub fn Model::sheet_comment_text_draft(self : Model) -> String {
  self.sheet_state.comment_text_draft
}

///|
pub fn Model::sheet_comment_draft_ref(self : Model) -> String {
  self.sheet_state.comment_draft_ref
}

///|
pub fn Model::sheet_m4_diagnostics(self : Model) -> Array[String] {
  match active_m4_sheet(self.sheet_state) {
    Some(sheet) => sheet.m4_diagnostics
    None => []
  }
}

///|
pub fn Model::sheet_m4_summary(self : Model) -> String {
  let merged = self.sheet_merge_count()
  let validations = self.sheet_validation_count()
  let comments = self.sheet_comment_count()
  let mut diagnostics = self.sheet_m4_diagnostics().length()
  for range in self.sheet_merged_cells() {
    if range.is_read_only() {
      diagnostics = diagnostics + 1
    }
  }
  "合并 " +
  merged.to_string() +
  " · 验证 " +
  validations.to_string() +
  " · 批注 " +
  comments.to_string() +
  (if diagnostics > 0 { " · 诊断 " + diagnostics.to_string() } else { "" })
}

///|
pub fn Model::write_page_count(self : Model) -> Int32 {
  match self.write_state.doc {
    Some(doc) => doc.page_count()
    None => 0
  }
}

///|
pub fn Model::write_page_index(self : Model) -> Int32 {
  self.write_state.page_index
}

///|
pub fn Model::write_paragraph_count(self : Model) -> Int32 {
  match self.write_state.doc {
    Some(doc) => doc.paragraph_count()
    None => 0
  }
}

///|
pub fn Model::write_selected_paragraph(self : Model) -> Int32? {
  self.write_state.selected_paragraph
}

///|
pub fn Model::write_selected_paragraph_address(self : Model) -> String? {
  let index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return None
  }
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(index) {
        Some(paragraph) => Some(paragraph.address)
        None => None
      }
    None => None
  }
}

///|
pub fn Model::write_selected_run_address(self : Model) -> String? {
  let index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return None
  }
  let run_index = match self.write_state.selected_run {
    Some(index) => index
    None => return None
  }
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(index) {
        Some(paragraph) =>
          match paragraph.run_at(run_index) {
            Some(run) => Some(run.address)
            None => None
          }
        None => None
      }
    None => None
  }
}

///|
pub fn Model::write_selected_run_index(self : Model) -> Int32? {
  self.write_state.selected_run
}

///|
pub fn Model::write_selected_run(self : Model) -> @docx_engine.MoDocRun? {
  let paragraph_index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return None
  }
  let run_index = match self.write_state.selected_run {
    Some(index) => index
    None => return None
  }
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(paragraph_index) {
        Some(paragraph) => paragraph.run_at(run_index)
        None => None
      }
    None => None
  }
}

///|
pub fn Model::write_selected_run_text(self : Model) -> String {
  match self.write_selected_run() {
    Some(run) => run.text
    None => ""
  }
}

///|
pub fn Model::write_selected_run_format(
  self : Model,
) -> @docx_engine.MoDocRunFormat? {
  match self.write_selected_run() {
    Some(run) => Some(run.format)
    None => None
  }
}

///|
pub fn Model::write_selected_paragraph_runs(
  self : Model,
) -> Array[@docx_engine.MoDocRun] {
  let index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return []
  }
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(index) {
        Some(paragraph) => paragraph.runs.copy()
        None => []
      }
    None => []
  }
}

///|
pub fn Model::write_paragraphs(
  self : Model,
) -> Array[@docx_engine.MoDocParagraph] {
  match self.write_state.doc {
    Some(doc) => doc.paragraphs()
    None => []
  }
}

///|
pub fn Model::write_selected_alignment(
  self : Model,
) -> @docx_engine.MoDocAlign? {
  let index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return None
  }
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(index) {
        Some(paragraph) => Some(paragraph.alignment)
        None => None
      }
    None => None
  }
}

///|
pub fn Model::write_selected_paragraph_editable(self : Model) -> Bool {
  let index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return false
  }
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(index) {
        Some(paragraph) => {
          let cell_editable = match doc.cell_for_paragraph(index) {
            Some(cell) => cell.editable
            None => true
          }
          paragraph.editable && cell_editable
        }
        None => false
      }
    None => false
  }
}

///|
pub fn Model::write_selected_unsupported_reason(self : Model) -> String? {
  let index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return None
  }
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(index) {
        Some(paragraph) => paragraph.unsupported_reason
        None => None
      }
    None => None
  }
}

///|
pub fn Model::write_selected_paragraph_text(self : Model) -> String {
  match
    self.write_paragraph_text_value(
      match self.write_state.selected_paragraph {
        Some(index) => index
        None => -1
      },
    ) {
    Some(text) => text
    None => ""
  }
}

///|
fn Model::write_paragraph_text_value(self : Model, index : Int32) -> String? {
  match self.write_state.doc {
    Some(doc) =>
      match doc.paragraph_at(index) {
        Some(paragraph) => Some(paragraph.plain_text)
        None => None
      }
    None => None
  }
}

///|
pub fn Model::write_paragraph_text(self : Model, index : Int32) -> String? {
  self.write_paragraph_text_value(index)
}

///|
pub fn Model::write_edit_draft(self : Model) -> String {
  self.write_state.edit_draft
}

///|
pub fn Model::write_is_editing(self : Model) -> Bool {
  self.write_state.edit_open
}

///|
pub fn Model::write_text_inspector_open(self : Model) -> Bool {
  self.write_state.inspector_open
}

///|
pub fn Model::write_page_setup_panel_open(self : Model) -> Bool {
  self.write_state.m3_panel == WriteM3PageSetup
}

///|
pub fn Model::write_header_footer_panel_open(self : Model) -> Bool {
  self.write_state.m3_panel == WriteM3HeaderFooter
}

///|
pub fn Model::write_header_footer_kind(
  self : Model,
) -> @docx_engine.MoHeaderFooterKind {
  self.write_state.hf_kind
}

///|
pub fn Model::write_header_footer_variant(
  self : Model,
) -> @docx_engine.MoHeaderFooterVariant {
  self.write_state.hf_variant
}

///|
pub fn Model::write_header_footer(
  self : Model,
  kind : @docx_engine.MoHeaderFooterKind,
  variant : @docx_engine.MoHeaderFooterVariant,
) -> @docx_engine.MoHeaderFooter? {
  match self.write_state.doc {
    Some(doc) => doc.header_footer(kind, variant)
    None => None
  }
}

///|
pub fn Model::write_header_footer_can_edit(self : Model) -> Bool {
  match
    self.write_header_footer(
      self.write_state.hf_kind,
      self.write_state.hf_variant,
    ) {
    Some(story) =>
      match self.write_state.doc {
        Some(doc) => write_header_footer_is_editable(doc, story)
        None => false
      }
    None => false
  }
}

///|
pub fn Model::write_header_footer_reason(self : Model) -> String {
  match
    self.write_header_footer(
      self.write_state.hf_kind,
      self.write_state.hf_variant,
    ) {
    Some(story) =>
      match self.write_state.doc {
        Some(doc) => write_header_footer_reason(doc, story)
        None => "document is not loaded"
      }
    None => "header/footer story is missing"
  }
}

///|
pub fn Model::write_header_footer_is_editing(self : Model) -> Bool {
  self.write_state.hf_editing
}

///|
pub fn Model::write_header_footer_draft(self : Model) -> String {
  self.write_state.hf_draft
}

///|
pub fn Model::write_page_setup(self : Model) -> @docx_engine.MoPageSetup {
  write_current_page_setup(self.write_state)
}

///|
pub fn Model::write_page_setup_draft(
  self : Model,
  field : WritePageSetupField,
) -> String {
  match field {
    WriteSetupTop => self.write_state.setup_top_draft
    WriteSetupRight => self.write_state.setup_right_draft
    WriteSetupBottom => self.write_state.setup_bottom_draft
    WriteSetupLeft => self.write_state.setup_left_draft
    WriteSetupHeader => self.write_state.setup_header_draft
    WriteSetupFooter => self.write_state.setup_footer_draft
  }
}

///|
pub fn Model::write_page_breaks(
  self : Model,
) -> Array[@docx_engine.MoPageBreak] {
  match self.write_state.doc {
    Some(doc) => doc.page_breaks()
    None => []
  }
}

///|
pub fn Model::write_page_break_count(self : Model) -> Int32 {
  match self.write_state.doc {
    Some(doc) => doc.page_break_count()
    None => 0
  }
}

///|
pub fn Model::write_selected_page_break(self : Model) -> Int32? {
  self.write_state.selected_page_break
}

///|
pub fn Model::write_editable(self : Model) -> Bool {
  match self.write_state.doc {
    Some(doc) => doc.editable()
    None => false
  }
}

///|
pub fn Model::write_zoom(self : Model) -> Double {
  self.write_state.zoom
}

///|
pub fn Model::write_unsupported(self : Model) -> Array[String] {
  match self.write_state.doc {
    Some(doc) => doc.unsupported()
    None => []
  }
}

///|
pub fn Model::write_error(self : Model) -> String? {
  self.write_state.error
}

///|
pub fn Model::write_selected_page(self : Model) -> Int32? {
  let index = match self.write_state.selected_paragraph {
    Some(index) => index
    None => return None
  }
  match self.write_state.doc {
    Some(doc) => doc.page_for_paragraph(index)
    None => None
  }
}

///|
pub fn Model::write_selected_cell(self : Model) -> @docx_engine.MoDocTableCell? {
  let table_index = match self.write_state.selected_table {
    Some(value) => value
    None => return None
  }
  let row = match self.write_state.selected_cell_row {
    Some(value) => value
    None => return None
  }
  let column = match self.write_state.selected_cell_column {
    Some(value) => value
    None => return None
  }
  match self.write_state.doc {
    Some(doc) => doc.cell_at(table_index, row, column)
    None => None
  }
}

///|
pub fn Model::write_selected_cell_address(self : Model) -> String? {
  match self.write_selected_cell() {
    Some(cell) => Some(cell.address)
    None => None
  }
}

///|
pub fn Model::write_selected_cell_editable(self : Model) -> Bool {
  match self.write_selected_cell() {
    Some(cell) => cell.editable
    None => false
  }
}

///|
pub fn Model::write_selected_cell_reason(self : Model) -> String? {
  match self.write_selected_cell() {
    Some(cell) => cell.unsupported_reason
    None => None
  }
}

///|
pub fn Model::write_tables(self : Model) -> Array[@docx_engine.MoDocTable] {
  match self.write_state.doc {
    Some(doc) => doc.tables()
    None => []
  }
}

///|
pub fn Model::write_structure_panel_open(self : Model) -> Bool {
  self.write_state.m4_structure_open
}

///|
pub fn Model::write_format_panel_open(self : Model) -> Bool {
  self.write_state.m4_format_open
}

///|
pub fn Model::write_selected_table(self : Model) -> @docx_engine.MoDocTable? {
  write_active_table_state(self.write_state)
}

///|
pub fn Model::write_selected_origin_cell(
  self : Model,
) -> @docx_engine.MoDocTableCell? {
  write_active_origin_cell_state(self.write_state)
}

///|
pub fn Model::write_merge_policy(
  self : Model,
) -> @docx_engine.MoDocMergeContentPolicy {
  self.write_state.merge_policy
}

///|
pub fn Model::write_merge_anchor_label(self : Model) -> String? {
  let row = match self.write_state.merge_anchor_row {
    None => return None
    Some(value) => value
  }
  let column = match self.write_state.merge_anchor_col {
    None => return None
    Some(value) => value
  }
  Some("第 \{(row + 1).to_string()} 行第 \{(column + 1).to_string()} 列")
}

///|
pub fn Model::write_m4_diagnostics(self : Model) -> Array[String] {
  let table = match self.write_selected_table() {
    None => return []
    Some(table) => table
  }
  let notes : Array[String] = []
  match write_table_readonly_reason(table) {
    Some(reason) => notes.push(reason)
    None => ()
  }
  for note in table.diagnostics {
    notes.push(note)
  }
  for row in table.row_items {
    for note in row.diagnostics {
      notes.push("第 \{(row.index + 1).to_string()} 行：" + note)
    }
  }
  notes
}

///|
pub fn Model::write_image_count(self : Model) -> Int32 {
  let doc = match self.write_state.doc {
    None => return 0
    Some(doc) => doc
  }
  let mut count = 0
  for page in doc.pages() {
    for item in page.items {
      match item {
        @docx_engine.MoDocPageItem::Image(_) => count = count + 1
        _ => ()
      }
    }
  }
  count
}

///|
pub fn Model::write_pdf_path(self : Model) -> String {
  self.write_state.pdf_path
}

///|
pub fn Model::write_pdf_available(_self : Model) -> Bool {
  @docx_engine.pdf_available()
}

///|
pub fn Model::write_pdf_pages(self : Model) -> Int32 {
  self.write_state.pdf_pages
}

///|
pub fn Model::write_pdf_bytes(self : Model) -> Int32 {
  self.write_state.pdf_bytes
}

///|
pub fn Model::write_pdf_error(self : Model) -> String? {
  self.write_state.pdf_error
}

///|
fn selected_sheet_cell(state : SheetState) -> @xlsx_engine.MoCell? {
  match state.workbook {
    Some(workbook) =>
      workbook.cell_at(
        state.active_sheet,
        state.selected_row,
        state.selected_col,
      )
    None => None
  }
}

///|
fn cell_edit_text(state : SheetState) -> String {
  match selected_sheet_cell(state) {
    Some(cell) => cell.edit_text()
    None => ""
  }
}

///|
fn refresh_formula_draft(state : SheetState) -> SheetState {
  { ..state, formula_draft: cell_edit_text(state), }
}

///|
fn selected_sheet_validation(
  state : SheetState,
) -> @xlsx_engine.MoDataValidation? {
  let workbook = match state.workbook {
    None => return None
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch { _ => return None }
  sheet.validation_at(state.selected_row, state.selected_col)
}

///|
fn selected_sheet_comment(state : SheetState) -> @xlsx_engine.MoCellComment? {
  let workbook = match state.workbook {
    None => return None
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch { _ => return None }
  sheet.comment_for_cell(state.selected_row, state.selected_col)
}

///|
fn refresh_m4_panel_drafts(state : SheetState) -> SheetState {
  let validation = selected_sheet_validation(state)
  let validation_items = match validation {
    Some(rule) if rule.is_list() => rule.items.join(", ")
    _ => ""
  }
  let validation_allow_blank = match validation {
    Some(rule) => rule.allow_blank
    None => state.validation_allow_blank
  }
  let comment = selected_sheet_comment(state)
  let comment_author = match comment {
    Some(value) => value.author
    None => "wzzc-dev"
  }
  let comment_text = match comment {
    Some(value) => value.text
    None => ""
  }
  let comment_ref = match comment {
    Some(value) => value.anchor_ref()
    None => ""
  }
  {
    ..state,
    validation_items_draft: validation_items,
    validation_allow_blank,
    comment_author_draft: comment_author,
    comment_text_draft: comment_text,
    comment_draft_ref: comment_ref,
  }
}

///|
fn find_shape(slide : @engine.MoSlide, shape_id : Int32) -> @engine.MoShape? {
  for shape in slide.shapes {
    if shape.id == shape_id {
      return Some(shape)
    }
  }
  None
}

///|
fn chart_number_text(value : Double) -> String {
  if value == value.to_int().to_double() {
    value.to_int().to_string()
  } else {
    value.to_string()
  }
}

///|
fn chart_draft_from_chart(
  shape_id : Int32,
  chart : @engine.MoChart,
) -> ChartDraft {
  let categories : Array[String] = []
  for category in chart.categories {
    categories.push(category)
  }
  let series : Array[ChartDraftSeries] = []
  for item in chart.series {
    let values : Array[String] = []
    for value in item.values {
      values.push(chart_number_text(value))
    }
    series.push({ label: item.label, values, })
  }
  {
    shape_id,
    ready: true,
    kind: chart.kind,
    title: match chart.title {
      Some(value) => value
      None => ""
    },
    categories,
    series,
    error: chart.diagnostic,
  }
}

///|
fn selected_chart_shape_id(model : Model) -> Int32 {
  match model.selected_shape() {
    Some(shape) if shape.kind == @engine.Chart => shape.id
    _ => -1
  }
}

///|
fn sync_chart_draft(model : Model) -> Model {
  let draft = match model.selected_shape() {
    Some(shape) =>
      match shape.chart {
        Some(chart) => chart_draft_from_chart(shape.id, chart)
        None => { ..empty_chart_draft(), shape_id: shape.id, ready: false, }
      }
    None => { ..empty_chart_draft(), shape_id: -1, ready: false, }
  }
  { ..model, chart_draft: draft, chart_draft_dirty: false, }
}

///|
fn sync_notes_draft(model : Model) -> Model {
  match model.document {
    Some(document) => {
      let slide = document.slide_at(model.selected) catch {
        error =>
          return {
            ..model,
            notes_draft: "",
            notes_draft_slide: model.selected,
            notes_draft_dirty: false,
            error: Some("备注读取失败: " + error.to_string()),
          }
      }
      {
        ..model,
        notes_draft: slide.notes.plain_text(),
        notes_draft_slide: model.selected,
        notes_draft_dirty: false,
      }
    }
    None =>
      {
        ..model,
        notes_draft: "",
        notes_draft_slide: -2,
        notes_draft_dirty: false,
      }
  }
}

///|
fn sync_editor_context(model : Model) -> Model {
  if model.kind != MoSlide {
    return model
  }
  let chart_shape_id = selected_chart_shape_id(model)
  let model = if model.chart_draft.shape_id != chart_shape_id ||
    (chart_shape_id >= 0 && !model.chart_draft.ready) {
    sync_chart_draft(model)
  } else {
    model
  }
  if model.notes_draft_slide != model.selected {
    sync_notes_draft(model)
  } else {
    model
  }
}

///|
fn first_run(shape : @engine.MoShape) -> @engine.MoRun? {
  for paragraph in shape.paragraphs {
    if paragraph.runs.length() > 0 {
      return Some(paragraph.runs[0])
    }
  }
  None
}

///|
fn shape_is_text(shape : @engine.MoShape) -> Bool {
  shape.paragraphs.length() > 0 || shape.kind == @engine.Text
}

///|
fn shape_kind_label(kind : @engine.MoShapeKind) -> String {
  match kind {
    @engine.Text => "文本"
    @engine.Rect => "矩形"
    @engine.RoundRect => "圆角矩形"
    @engine.Ellipse => "椭圆"
    @engine.Line => "线条"
    @engine.Image => "图片"
    @engine.Chart => "图表"
    @engine.Table => "表格"
    @engine.Unsupported(name) => "不支持(" + name + ")"
  }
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
fn invalid_state(model : Model, status : String, error : String) -> Model {
  { ..model, status, error: Some(error), }
}

///|
fn push_bounded(
  stack : Array[FixedArray[Byte]],
  snapshot : FixedArray[Byte],
) -> Array[FixedArray[Byte]] {
  let result = stack.copy()
  result.push(snapshot)
  while result.length() > 50 {
    let _ = result.remove(0)
  }
  result
}

///|
fn commit_document(
  model : Model,
  snapshot : FixedArray[Byte],
  document : @engine.PptxDocument,
  status : String,
  selected_shape_id : Int32?,
) -> Model {
  let keep_run = match (model.selected_shape_id, selected_shape_id) {
    (Some(previous), Some(next)) => previous == next
    _ => false
  }
  let next = {
    ..model,
    document: Some(document),
    selected_shape_id,
    selected_run: if keep_run {
      model.selected_run
    } else {
      None
    },
    run_draft: if keep_run {
      model.run_draft
    } else {
      ""
    },
    dirty: true,
    edit_open: false,
    edit_draft: "",
    selected_table_cell: None,
    cell_edit_open: false,
    cell_edit_draft: "",
    drag: None,
    undo: push_bounded(model.undo, snapshot),
    redo: [],
    status,
    error: None,
  }
  sync_editor_context(revision_with(next, document))
}

///|
fn clamp_selected_slide(
  document : @engine.PptxDocument,
  index : Int32,
) -> Int32 {
  if index < 0 {
    0
  } else if index >= document.slide_count() {
    document.slide_count() - 1
  } else {
    index
  }
}

///|
fn valid_shape_id(
  document : @engine.PptxDocument,
  slide_index : Int32,
  shape_id : Int32?,
) -> Int32? {
  match shape_id {
    None => None
    Some(id) => {
      let slide = document.slide_at(slide_index) catch { _ => return None }
      match find_shape(slide, id) {
        Some(_) => Some(id)
        None => None
      }
    }
  }
}

///|
fn Model::select_slide(self : Model, index : Int32) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let count = document_slide_count(self)
  if index < 0 || index >= count {
    invalid_state(
      self,
      "幻灯片索引超出范围",
      "slide index \{index} is out of range",
    )
  } else {
    sync_editor_context({
      ..self,
      selected: index,
      selected_shape_id: None,
      selected_run: None,
      run_draft: "",
      selected_table_cell: None,
      cell_edit_open: false,
      cell_edit_draft: "",
      preview_active: false,
      edit_open: false,
      edit_draft: "",
      edit_run_mode: false,
      drag: None,
      status: "已选择第 \{(index + 1).to_string()} 页",
      error: None,
    })
  }
}

///|
fn Model::clear_selection(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  sync_editor_context({
    ..self,
    selected_shape_id: None,
    selected_run: None,
    run_draft: "",
    selected_table_cell: None,
    cell_edit_open: false,
    cell_edit_draft: "",
    preview_active: false,
    edit_run_mode: false,
    status: "已清除形状选择",
    error: None,
  })
}

///|
fn start_edit_for(model : Model, preferred_id : Int32?) -> Model {
  let model = model.commit_pending_edits()
  match model.document {
    None =>
      invalid_state(model, "没有可编辑的演示", "document is not loaded")
    Some(document) => {
      let slide = document.slide_at(model.selected) catch {
        error =>
          return invalid_state(
            model,
            "无法定位当前页",
            error.to_string(),
          )
      }
      let target = match preferred_id {
        Some(id) => find_shape(slide, id)
        None => None
      }
      let target = match target {
        Some(shape) if shape_is_text(shape) => Some(shape)
        _ => {
          let mut found : @engine.MoShape? = None
          for shape in slide.shapes {
            if shape_is_text(shape) {
              found = Some(shape)
              break
            }
          }
          found
        }
      }
      match target {
        Some(shape) =>
          {
            ..model,
            selected_shape_id: Some(shape.id),
            edit_open: true,
            edit_draft: shape.plain_text(),
            editing_shape_id: shape.id,
            edit_run_mode: false,
            selected_run: None,
            run_draft: "",
            status: "正在编辑形状 #\{shape.id.to_string()}",
            error: None,
          }
        None =>
          invalid_state(
            model, "当前页没有可编辑文本", "no text shape on selected slide",
          )
      }
    }
  }
}

///|
fn Model::start_text_edit_selected(self : Model) -> Model {
  let self = self.commit_pending_edits()
  let selected_has_runs = match self.selected_shape() {
    Some(shape) if shape_is_text(shape) => first_run_address(shape) is Some(_)
    _ => false
  }
  if selected_has_runs {
    return self.start_run_edit_selected()
  }
  let slide_has_runs = match self.current_slide() {
    Some(slide) => {
      let mut found = false
      for shape in slide.shapes {
        if shape_is_text(shape) && first_run_address(shape) is Some(_) {
          found = true
          break
        }
      }
      found
    }
    None => false
  }
  if slide_has_runs {
    self.start_run_edit_selected()
  } else {
    start_edit_for(self, self.selected_shape_id)
  }
}

///|
fn first_run_address(shape : @engine.MoShape) -> (Int32, Int32)? {
  let mut paragraph_index = 0
  while paragraph_index < shape.paragraphs.length() {
    if shape.paragraphs[paragraph_index].runs.length() > 0 {
      return Some((paragraph_index, 0))
    }
    paragraph_index = paragraph_index + 1
  }
  None
}

///|
fn valid_run_address(
  shape : @engine.MoShape,
  paragraph_index : Int32,
  run_index : Int32,
) -> Bool {
  paragraph_index >= 0 &&
  paragraph_index < shape.paragraphs.length() &&
  run_index >= 0 &&
  run_index < shape.paragraphs[paragraph_index].runs.length()
}

///|
fn Model::start_run_edit_selected(self : Model) -> Model {
  let self = self.commit_pending_edits()
  let shape = match self.selected_shape() {
    Some(shape) if shape_is_text(shape) => shape
    _ =>
      match self.current_slide() {
        Some(slide) => {
          let mut found : @engine.MoShape? = None
          for candidate in slide.shapes {
            if shape_is_text(candidate) {
              found = Some(candidate)
              break
            }
          }
          match found {
            Some(shape) => shape
            None =>
              return invalid_state(
                self, "当前页没有可编辑文本", "no text shape on selected slide",
              )
          }
        }
        None =>
          return invalid_state(
            self, "没有选中的形状", "no shape selected",
          )
      }
  }
  let address = match self.selected_run {
    Some((paragraph_index, run_index)) =>
      if valid_run_address(shape, paragraph_index, run_index) {
        Some((paragraph_index, run_index))
      } else {
        first_run_address(shape)
      }
    None => first_run_address(shape)
  }
  let (paragraph_index, run_index) = match address {
    Some(value) => value
    None =>
      return invalid_state(
        self, "选中文本框没有 run，可用整框文本编辑", "selected text shape has no runs",
      )
  }
  let run = shape.paragraphs[paragraph_index].runs[run_index]
  {
    ..self,
    selected_shape_id: Some(shape.id),
    selected_run: Some((paragraph_index, run_index)),
    edit_open: true,
    edit_draft: run.text,
    run_draft: run.text,
    editing_shape_id: shape.id,
    edit_run_mode: true,
    edit_paragraph: paragraph_index,
    edit_run: run_index,
    status: "正在编辑 run p\{(paragraph_index + 1).to_string()}/r\{(run_index + 1).to_string()}",
    error: None,
  }
}

///|
fn Model::select_run(
  self : Model,
  paragraph_index : Int32,
  run_index : Int32,
) -> Model {
  let self = self.commit_pending_edits()
  let shape = match self.selected_shape() {
    Some(shape) => shape
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
  }
  if !valid_run_address(shape, paragraph_index, run_index) {
    return invalid_state(
      self, "run 索引超出范围", "run address is out of range",
    )
  }
  let run = shape.paragraphs[paragraph_index].runs[run_index]
  {
    ..self,
    selected_run: Some((paragraph_index, run_index)),
    run_draft: run.text,
    status: "已选择 run p\{(paragraph_index + 1).to_string()}/r\{(run_index + 1).to_string()}",
    error: None,
  }
}

///|
fn Model::run_draft_is_dirty(self : Model) -> Bool {
  match self.selected_run_value() {
    Some(run) => run.text != self.run_draft
    None => false
  }
}

///|
fn Model::has_pending_edit(self : Model) -> Bool {
  self.edit_open ||
  self.run_draft_is_dirty() ||
  self.chart_draft_dirty ||
  self.notes_draft_dirty ||
  self.cell_edit_open
}

///|
/// Commit whichever edit surface owns pending text: the inline editor or the
/// text inspector's run field. Switching shapes/slides, formatting, saving,
/// inserting, and exporting all call this first so typed text is never lost.
fn Model::commit_pending_edits(self : Model) -> Model {
  let mut model = self
  if model.cell_edit_open {
    model = model.commit_table_cell()
    if model.cell_edit_open {
      return model
    }
  }
  if model.edit_open {
    model = model.commit_text()
    if model.edit_open {
      return model
    }
  }
  if model.run_draft_is_dirty() {
    model = model.commit_run_draft()
    if model.run_draft_is_dirty() {
      return model
    }
  }
  model = if model.chart_draft_dirty {
    model.commit_chart_data()
  } else {
    model
  }
  if model.chart_draft_dirty {
    return model
  }
  if model.notes_draft_dirty {
    return model.commit_notes()
  }
  model
}

///|
fn Model::commit_run_draft(self : Model) -> Model {
  let (paragraph_index, run_index) = match self.selected_run {
    Some(value) => value
    None => return invalid_state(self, "没有选中的 run", "no run selected")
  }
  let shape_id = match self.selected_shape_id {
    Some(id) => id
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
  }
  let shape = match self.selected_shape() {
    Some(shape) => shape
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
  }
  if !valid_run_address(shape, paragraph_index, run_index) {
    return invalid_state(
      self, "run 索引超出范围", "run address is out of range",
    )
  }
  let current = shape.paragraphs[paragraph_index].runs[run_index].text
  if current == self.run_draft {
    return { ..self, status: "run 文本未变化", error: None, }
  }
  let document = match self.document {
    Some(document) => document
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let edited = document.edit_run(
    self.selected,
    shape_id,
    paragraph_index,
    run_index,
    self.run_draft,
  ) catch {
    error =>
      return invalid_state(self, "run 文本修改失败", error.to_string())
  }
  let committed = commit_document(
    self,
    snapshot,
    edited,
    "run 文本已修改（未保存）",
    Some(shape_id),
  )
  {
    ..committed,
    selected_run: Some((paragraph_index, run_index)),
    edit_open: false,
    edit_draft: "",
  }
}

///|
fn Model::cancel_run_draft(self : Model) -> Model {
  match self.selected_run_value() {
    Some(run) =>
      {
        ..self,
        run_draft: run.text,
        status: "已取消 run 文本修改",
        error: None,
      }
    None => self
  }
}

///|
fn Model::toggle_text_inspector(self : Model) -> Model {
  { ..self, inspector_open: !self.inspector_open, }
}

///|
fn Model::toggle_chart_inspector(self : Model) -> Model {
  let opening = !self.chart_inspector_open
  let model = if opening && !self.chart_draft_dirty {
    sync_chart_draft(self)
  } else {
    self
  }
  { ..model, chart_inspector_open: opening, }
}

///|
fn Model::toggle_transition_inspector(self : Model) -> Model {
  { ..self, transition_inspector_open: !self.transition_inspector_open, }
}

///|
fn Model::toggle_notes_inspector(self : Model) -> Model {
  let opening = !self.notes_inspector_open
  let model = if opening && !self.notes_draft_dirty {
    sync_notes_draft(self)
  } else {
    self
  }
  { ..model, notes_inspector_open: opening, }
}

///|
fn Model::start_title_edit_compat(self : Model) -> Model {
  start_edit_for(self, self.selected_shape_id)
}

///|
fn Model::cancel_text_edit(self : Model) -> Model {
  if !self.edit_open {
    return self
  }
  {
    ..self,
    edit_open: false,
    edit_draft: "",
    edit_run_mode: false,
    status: "已取消文本编辑",
    error: None,
  }
}

///|
fn Model::commit_text(self : Model) -> Model {
  if !self.edit_open {
    return self
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let shape_id = self.editing_shape_id
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let edited = if self.edit_run_mode {
    document.edit_run(
      self.selected,
      shape_id,
      self.edit_paragraph,
      self.edit_run,
      self.edit_draft,
    ) catch {
      error =>
        return invalid_state(self, "run 文本修改失败", error.to_string())
    }
  } else {
    document.edit_text(self.selected, shape_id, self.edit_draft) catch {
      error =>
        return invalid_state(self, "文本修改失败", error.to_string())
    }
  }
  let status = if self.edit_run_mode {
    "run 文本已修改（未保存）"
  } else {
    "文本已修改（未保存）"
  }
  let committed = commit_document(
    self,
    snapshot,
    edited,
    status,
    Some(shape_id),
  )
  {
    ..committed,
    edit_open: false,
    edit_draft: "",
    edit_run_mode: false,
    selected_run: if self.edit_run_mode {
      Some((self.edit_paragraph, self.edit_run))
    } else {
      None
    },
    run_draft: if self.edit_run_mode {
      self.edit_draft
    } else {
      ""
    },
  }
}

///|
/// Commit the current run text and append an empty paragraph after it in one
/// undo step. The editor stays open on the new paragraph's first run so Enter
/// behaves like a normal text editor. Run-less legacy shapes fall back to a
/// plain commit; that limitation is documented in the README.
fn Model::commit_text_and_new_paragraph(self : Model) -> Model {
  if !self.edit_open {
    return self
  }
  if !self.edit_run_mode {
    return self.commit_text()
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let shape_id = self.editing_shape_id
  let paragraph_index = self.edit_paragraph
  let run_index = self.edit_run
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let edited = document.edit_run(
    self.selected,
    shape_id,
    paragraph_index,
    run_index,
    self.edit_draft,
  ) catch {
    error =>
      return invalid_state(self, "run 文本修改失败", error.to_string())
  }
  let inserted = edited.insert_paragraph_after(
    self.selected,
    shape_id,
    paragraph_index,
    run_index,
    "",
  ) catch {
    error => return invalid_state(self, "新建段落失败", error.to_string())
  }
  let next_paragraph = paragraph_index + 1
  let committed = commit_document(
    self,
    snapshot,
    inserted,
    "已提交 run 文本并新建段落（未保存）",
    Some(shape_id),
  )
  {
    ..committed,
    selected_run: Some((next_paragraph, 0)),
    edit_open: true,
    edit_draft: "",
    run_draft: "",
    edit_run_mode: true,
    editing_shape_id: shape_id,
    edit_paragraph: next_paragraph,
    edit_run: 0,
    status: "正在编辑新段落 p\{(next_paragraph + 1).to_string()}/r1",
    error: None,
  }
}

///|
fn round_emu(value : Double) -> Int64 {
  let rounded = if value >= 0.0 { value + 0.5 } else { value - 0.5 }
  rounded.to_int64()
}

///|
fn clamp_i64(value : Int64, minimum : Int64, maximum : Int64) -> Int64 {
  if value < minimum {
    minimum
  } else if value > maximum {
    maximum
  } else {
    value
  }
}

///|
pub fn move_frame(
  initial : @engine.MoFrame,
  dx_emu : Int64,
  dy_emu : Int64,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
) -> @engine.MoFrame {
  let max_x = (slide_width_emu - initial.cx_emu).max(0L)
  let max_y = (slide_height_emu - initial.cy_emu).max(0L)
  {
    ..initial,
    x_emu: clamp_i64(initial.x_emu + dx_emu, 0L, max_x),
    y_emu: clamp_i64(initial.y_emu + dy_emu, 0L, max_y),
  }
}

///|
/// Resize math for the eight handles. The selected edge moves, the opposite
/// edge stays fixed, and the minimum size is enforced. Corner drags preserve
/// the initial aspect ratio when `preserve_aspect` is true.
pub fn resize_frame(
  initial : @engine.MoFrame,
  handle : @renderer.MoHandle,
  dx_emu : Int64,
  dy_emu : Int64,
  min_width_emu : Int64,
  min_height_emu : Int64,
  preserve_aspect : Bool,
) -> @engine.MoFrame {
  let mut x1 = initial.x_emu
  let mut y1 = initial.y_emu
  let mut x2 = initial.x_emu + initial.cx_emu
  let mut y2 = initial.y_emu + initial.cy_emu
  match handle {
    TopLeft => {
      x1 = x1 + dx_emu
      y1 = y1 + dy_emu
    }
    Top => y1 = y1 + dy_emu
    TopRight => {
      x2 = x2 + dx_emu
      y1 = y1 + dy_emu
    }
    Right => x2 = x2 + dx_emu
    BottomRight => {
      x2 = x2 + dx_emu
      y2 = y2 + dy_emu
    }
    Bottom => y2 = y2 + dy_emu
    BottomLeft => {
      x1 = x1 + dx_emu
      y2 = y2 + dy_emu
    }
    Left => x1 = x1 + dx_emu
  }
  let mut width = (x2 - x1).max(min_width_emu)
  let mut height = (y2 - y1).max(min_height_emu)
  if preserve_aspect && initial.cx_emu > 0L && initial.cy_emu > 0L {
    match handle {
      TopLeft | TopRight | BottomLeft | BottomRight => {
        let ratio = initial.cy_emu.to_double() / initial.cx_emu.to_double()
        let width_change = if width > initial.cx_emu {
          width - initial.cx_emu
        } else {
          initial.cx_emu - width
        }
        let height_change = if height > initial.cy_emu {
          height - initial.cy_emu
        } else {
          initial.cy_emu - height
        }
        if width_change >= height_change {
          height = (width.to_double() * ratio).to_int64()
        } else {
          width = (height.to_double() / ratio).to_int64()
        }
        width = width.max(min_width_emu)
        height = height.max(min_height_emu)
      }
      _ => ()
    }
  }
  match handle {
    TopLeft | BottomLeft | Left => x1 = x2 - width
    _ => x2 = x1 + width
  }
  match handle {
    TopLeft | TopRight | Top => y1 = y2 - height
    _ => y2 = y1 + height
  }
  {
    ..initial,
    x_emu: x1,
    y_emu: y1,
    cx_emu: (x2 - x1).max(0L),
    cy_emu: (y2 - y1).max(0L),
  }
}

///|
fn clamp_frame_to_slide(
  frame : @engine.MoFrame,
  slide_width_emu : Int64,
  slide_height_emu : Int64,
) -> @engine.MoFrame {
  let width = if frame.cx_emu < 1L {
    1L
  } else if frame.cx_emu > slide_width_emu {
    slide_width_emu
  } else {
    frame.cx_emu
  }
  let height = if frame.cy_emu < 0L {
    0L
  } else if frame.cy_emu > slide_height_emu {
    slide_height_emu
  } else {
    frame.cy_emu
  }
  {
    ..frame,
    x_emu: clamp_i64(frame.x_emu, 0L, (slide_width_emu - width).max(0L)),
    y_emu: clamp_i64(frame.y_emu, 0L, (slide_height_emu - height).max(0L)),
    cx_emu: width,
    cy_emu: height,
  }
}

///|
fn canvas_page(model : Model, input : CanvasPointerInput) -> @core.Rect {
  let frame = @core.Rect::new(
    x=0.0,
    y=0.0,
    width=input.width.max(1.0),
    height=input.height.max(1.0),
  )
  match model.document {
    Some(document) =>
      @renderer.slide_rect(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
      )
    None => frame
  }
}

///|
fn canvas_scale(model : Model, input : CanvasPointerInput) -> Double {
  let frame = @core.Rect::new(
    x=0.0,
    y=0.0,
    width=input.width.max(1.0),
    height=input.height.max(1.0),
  )
  match model.document {
    Some(document) =>
      @renderer.fit_scale(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
        28.0,
      )
    None => 1.0
  }
}

///|
fn begin_drag(
  model : Model,
  kind : DragKind,
  handle : @renderer.MoHandle?,
  shape_id : Int32,
  input : CanvasPointerInput,
) -> Model {
  let document = match model.document {
    None => return model
    Some(document) => document
  }
  let slide = document.slide_at(model.selected) catch {
    error =>
      return invalid_state(model, "无法开始拖动", error.to_string())
  }
  let shape = match find_shape(slide, shape_id) {
    Some(shape) => shape
    None => return model
  }
  let snapshot = document.save() catch {
    error =>
      return invalid_state(model, "撤销快照失败", error.to_string())
  }
  let keep_run = model.selected_shape_id == Some(shape_id)
  let keep_cell = model.selected_shape_id == Some(shape_id) &&
    shape.kind == @engine.Table
  sync_editor_context({
    ..model,
    selected_shape_id: Some(shape_id),
    selected_table_cell: if keep_cell {
      model.selected_table_cell
    } else {
      None
    },
    cell_edit_open: false,
    cell_edit_draft: "",
    selected_run: if keep_run {
      model.selected_run
    } else {
      None
    },
    run_draft: if keep_run {
      model.run_draft
    } else {
      ""
    },
    drag: Some({
      kind,
      handle,
      shape_id,
      start_x: input.x,
      start_y: input.y,
      initial_frame: shape.frame,
      snapshot,
      pushed: false,
    }),
    status: match kind {
      MoveDrag => "拖动移动形状"
      ResizeDrag => "拖动缩放形状"
    },
    error: None,
  })
}

///|
fn Model::pointer_down(self : Model, input : CanvasPointerInput) -> Model {
  let model = self.commit_pending_edits()
  if model.has_pending_edit() {
    return model
  }
  let document = match model.document {
    None => return model
    Some(document) => document
  }
  let slide = document.slide_at(model.selected) catch {
    error =>
      return invalid_state(model, "无法定位当前页", error.to_string())
  }
  let page = canvas_page(model, input)
  let scale = canvas_scale(model, input)
  match model.selected_shape() {
    Some(shape) =>
      match
        @renderer.hit_test_handle(
          shape,
          input.x,
          input.y,
          scale,
          page.origin.x,
          page.origin.y,
        ) {
        Some(handle) =>
          begin_drag(model, ResizeDrag, Some(handle), shape.id, input)
        None => select_shape_or_cell(model, slide, shape, input, page, scale)
      }
    None =>
      match
        @renderer.hit_test_shape(
          slide,
          input.x,
          input.y,
          scale,
          page.origin.x,
          page.origin.y,
        ) {
        Some(shape_id) => {
          let started = begin_drag(model, MoveDrag, None, shape_id, input)
          select_cell_after_begin(started, slide, shape_id, input, page, scale)
        }
        None => { ..model.clear_selection(), drag: None, }
      }
  }
}

///|
fn Model::apply_drag(self : Model, input : CanvasPointerInput) -> Model {
  let drag = match self.drag {
    None => return self
    Some(drag) => drag
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let scale = canvas_scale(self, input)
  if scale <= 0.0 {
    return self
  }
  let dx = round_emu((input.x - drag.start_x) / scale)
  let dy = round_emu((input.y - drag.start_y) / scale)
  let slide = document.slide_at(self.selected) catch {
    error => return invalid_state(self, "无法拖动", error.to_string())
  }
  let shape = match find_shape(slide, drag.shape_id) {
    Some(shape) => shape
    None => return self
  }
  let frame = match drag.kind {
    MoveDrag =>
      move_frame(
        drag.initial_frame,
        dx,
        dy,
        document.slide_width_emu(),
        document.slide_height_emu(),
      )
    ResizeDrag => {
      let handle = match drag.handle {
        Some(handle) => handle
        None => return self
      }
      let min_width = 127000L
      let min_height = if shape.kind == @engine.Line { 0L } else { 127000L }
      let resized = resize_frame(
        drag.initial_frame,
        handle,
        dx,
        dy,
        min_width,
        min_height,
        shape.kind == @engine.Image,
      )
      clamp_frame_to_slide(
        resized,
        document.slide_width_emu(),
        document.slide_height_emu(),
      )
    }
  }
  if frame == drag.initial_frame {
    return self
  }
  let updated = document.set_shape_frame(self.selected, drag.shape_id, frame) catch {
    error => return invalid_state(self, "拖动失败", error.to_string())
  }
  let pushed = drag.pushed || frame != drag.initial_frame
  let undo = if drag.pushed {
    self.undo
  } else {
    push_bounded(self.undo, drag.snapshot)
  }
  let next = {
    ..self,
    document: Some(updated),
    dirty: true,
    undo,
    redo: [],
    drag: Some({ ..drag, pushed, }),
    status: match drag.kind {
      MoveDrag => "正在移动形状（未保存）"
      ResizeDrag => "正在缩放形状（未保存）"
    },
    error: None,
  }
  revision_with(next, updated)
}

///|
fn Model::pointer_up(self : Model, input : CanvasPointerInput) -> Model {
  let _ = input
  match self.drag {
    None => self
    Some(drag) => {
      let status = if drag.pushed {
        match drag.kind {
          MoveDrag => "形状已移动（未保存）"
          ResizeDrag => "形状已缩放（未保存）"
        }
      } else {
        "已选择形状"
      }
      { ..self, drag: None, status, error: None, }
    }
  }
}

///|
fn Model::pointer(self : Model, input : CanvasPointerInput) -> Model {
  match input.phase {
    @core.PointerPhase::Down => self.pointer_down(input)
    @core.PointerPhase::Move => self.apply_drag(input)
    @core.PointerPhase::Up | @core.PointerPhase::Cancel =>
      self.pointer_up(input)
    @core.PointerPhase::Exit => self
  }
}

///|
fn Model::nudge(self : Model, dx : Int64, dy : Int64) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let slide = document.slide_at(self.selected) catch {
    error => return invalid_state(self, "无法移动形状", error.to_string())
  }
  let shape = match find_shape(slide, shape_id) {
    Some(shape) => shape
    None => return self
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let frame = move_frame(
    shape.frame,
    dx,
    dy,
    document.slide_width_emu(),
    document.slide_height_emu(),
  )
  let updated = document.set_shape_frame(self.selected, shape_id, frame) catch {
    error => return invalid_state(self, "移动形状失败", error.to_string())
  }
  commit_document(
    self,
    snapshot,
    updated,
    "形状已移动（未保存）",
    Some(shape_id),
  )
}

///|
fn Model::delete_selected(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.delete_shape(self.selected, shape_id) catch {
    error => return invalid_state(self, "删除形状失败", error.to_string())
  }
  commit_document(
    self,
    snapshot,
    updated,
    "形状已删除（未保存）",
    None,
  )
}

///|
fn Model::duplicate_selected(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.duplicate_shape(self.selected, shape_id) catch {
    error => return invalid_state(self, "复制形状失败", error.to_string())
  }
  let (updated, new_id) = result
  commit_document(
    self,
    snapshot,
    updated,
    "形状已复制（未保存）",
    Some(new_id),
  )
}

///|
fn Model::change_z(self : Model, forward : Bool) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let slide = document.slide_at(self.selected) catch {
    error => return invalid_state(self, "无法调整层级", error.to_string())
  }
  let shape = match find_shape(slide, shape_id) {
    Some(shape) => shape
    None => return self
  }
  let target = if forward { shape.z + 1 } else { shape.z - 1 }
  if target < 0 || target >= slide.shapes.length() {
    return {
      ..self,
      status: if forward {
        "已在最前层"
      } else {
        "已在最后层"
      },
      error: None,
    }
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.move_shape_to_index(self.selected, shape_id, target) catch {
    error => return invalid_state(self, "调整层级失败", error.to_string())
  }
  commit_document(
    self,
    snapshot,
    updated,
    if forward {
      "形状已前移（未保存）"
    } else {
      "形状已后移（未保存）"
    },
    Some(shape_id),
  )
}

///|
fn Model::apply_format(
  self : Model,
  format : @engine.MoRunFormat,
  status : String,
) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let shape_id = match self.selected_shape_id {
    None =>
      return invalid_state(self, "没有选中的形状", "no shape selected")
    Some(id) => id
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let run_address = match self.selected_run_value() {
    Some(_) => self.selected_run
    None => None
  }
  let updated = match run_address {
    Some((paragraph_index, run_index)) =>
      document.format_run(
        self.selected,
        shape_id,
        paragraph_index,
        run_index,
        format,
      ) catch {
        error =>
          return invalid_state(
            self,
            "run 格式修改失败",
            error.to_string(),
          )
      }
    None =>
      document.format_shape(self.selected, shape_id, format) catch {
        error =>
          return invalid_state(
            self,
            "文本格式修改失败",
            error.to_string(),
          )
      }
  }
  commit_document(self, snapshot, updated, status, Some(shape_id))
}

///|
fn Model::current_format_run(self : Model) -> @engine.MoRun? {
  match self.selected_run_value() {
    Some(run) => Some(run)
    None =>
      match self.selected_shape() {
        Some(shape) => first_run(shape)
        None => None
      }
  }
}

///|
fn Model::toggle_bold(self : Model) -> Model {
  let bold = match self.current_format_run() {
    Some(run) => !run.bold
    None => true
  }
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), bold: Some(bold), },
    if bold {
      "已设为粗体（未保存）"
    } else {
      "已取消粗体（未保存）"
    },
  )
}

///|
fn Model::toggle_italic(self : Model) -> Model {
  let italic = match self.current_format_run() {
    Some(run) => !run.italic
    None => true
  }
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), italic: Some(italic), },
    if italic {
      "已设为斜体（未保存）"
    } else {
      "已取消斜体（未保存）"
    },
  )
}

///|
fn Model::toggle_underline(self : Model) -> Model {
  let underline = match self.current_format_run() {
    Some(run) => !run.underline
    None => true
  }
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), underline: Some(underline), },
    if underline {
      "已设为下划线（未保存）"
    } else {
      "已取消下划线（未保存）"
    },
  )
}

///|
fn Model::change_font_size(self : Model, delta : Double) -> Model {
  let current = match self.current_format_run() {
    Some(run) => run.font_size_pt
    None => 18.0
  }
  let next = (current + delta).clamp(min=6.0, max=96.0)
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), font_size_pt: Some(next), },
    "字号已修改（未保存）",
  )
}

///|
fn color_preset(index : Int32) -> @engine.MoColor {
  match index {
    1 => @engine.MoColor::new(0.78, 0.13, 0.18)
    2 => @engine.MoColor::new(0.05, 0.38, 0.78)
    3 => @engine.MoColor::new(0.05, 0.55, 0.34)
    _ => @engine.MoColor::new(0.12, 0.16, 0.22)
  }
}

///|
fn Model::set_text_color(self : Model, preset : Int32) -> Model {
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), color: Some(color_preset(preset)), },
    "文字颜色已修改（未保存）",
  )
}

///|
fn Model::set_alignment(self : Model, align : @engine.MoAlign) -> Model {
  self.apply_format(
    { ..@engine.MoRunFormat::empty(), align: Some(align), },
    "段落对齐已修改（未保存）",
  )
}

///|
fn Model::insert_shape(self : Model, kind : @engine.MoInsertKind) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let width = document.slide_width_emu()
  let height = document.slide_height_emu()
  let frame = match kind {
    @engine.InsertTextBox =>
      {
        ..@engine.MoFrame::empty(),
        x_emu: width / 10L,
        y_emu: height / 10L,
        cx_emu: width * 6L / 10L,
        cy_emu: height * 15L / 100L,
      }
    @engine.InsertRectangle | @engine.InsertEllipse =>
      {
        ..@engine.MoFrame::empty(),
        x_emu: width * 35L / 100L,
        y_emu: height * 30L / 100L,
        cx_emu: width * 30L / 100L,
        cy_emu: height * 30L / 100L,
      }
    @engine.InsertLine =>
      {
        ..@engine.MoFrame::empty(),
        x_emu: width * 20L / 100L,
        y_emu: height / 2L,
        cx_emu: width * 60L / 100L,
        cy_emu: 0L,
      }
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.insert_shape(
    self.selected,
    kind,
    frame,
    "双击编辑文本",
  ) catch {
    error => return invalid_state(self, "插入形状失败", error.to_string())
  }
  let (updated, new_id) = result
  commit_document(
    self,
    snapshot,
    updated,
    "已插入形状（未保存）",
    Some(new_id),
  )
}

///|
/// Insert the built-in real PNG fixture. Document open/save flows use the
/// native FileServices dialogs; this image command remains deterministic and
/// offline because the current UI does not expose an image picker.
fn Model::insert_picture(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let width = document.slide_width_emu()
  let height = document.slide_height_emu()
  let frame : @engine.MoFrame = {
    ..@engine.MoFrame::empty(),
    x_emu: width * 20L / 100L,
    y_emu: height * 34L / 100L,
    cx_emu: width * 34L / 100L,
    cy_emu: height * 20L / 100L,
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.insert_picture(
    self.selected,
    @engine.demo_png_bytes(),
    frame,
  ) catch {
    error => return invalid_state(self, "插入图片失败", error.to_string())
  }
  let (updated, new_id) = result
  commit_document(
    self,
    snapshot,
    updated,
    "已插入内置 PNG 图片（未保存）",
    Some(new_id),
  )
}

///|
fn chart_kind_label(kind : @engine.MoChartKind) -> String {
  match kind {
    @engine.MoChartKind::Bar => "柱状图"
    @engine.MoChartKind::Line => "折线图"
    @engine.MoChartKind::Pie => "饼图"
    @engine.MoChartKind::Unsupported(name) => "不支持(" + name + ")"
  }
}

///|
fn builtin_chart_data(
  kind : @engine.MoChartKind,
) -> (String, Array[String], Array[@engine.MoChartSeries]) {
  match kind {
    @engine.MoChartKind::Line =>
      (
        "季度趋势",
        ["Q1", "Q2", "Q3"],
        [
          @engine.MoChartSeries::{
            label: "完成量",
            values: [42.0, 68.0, 91.0],
          },
        ],
      )
    @engine.MoChartKind::Pie =>
      (
        "产品占比",
        ["产品A", "产品B", "产品C", "产品D"],
        [
          @engine.MoChartSeries::{
            label: "销量",
            values: [35.0, 25.0, 20.0, 20.0],
          },
        ],
      )
    @engine.MoChartKind::Bar =>
      (
        "月度对比",
        ["一月", "二月"],
        [
          @engine.MoChartSeries::{ label: "收入", values: [120.0, 180.0], },
          @engine.MoChartSeries::{ label: "成本", values: [80.0, 110.0], },
        ],
      )
    @engine.MoChartKind::Unsupported(_) => ("", [], [])
  }
}

///|
fn Model::insert_chart(self : Model, kind : @engine.MoChartKind) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let (title, categories, series) = builtin_chart_data(kind)
  if categories.length() == 0 || series.length() == 0 {
    return invalid_state(
      self, "不支持的图表类型", "unsupported chart kind for insert",
    )
  }
  let slide_width = document.slide_width_emu()
  let slide_height = document.slide_height_emu()
  let frame : @engine.MoFrame = {
    ..@engine.MoFrame::empty(),
    x_emu: slide_width * 20L / 100L,
    y_emu: slide_height * 20L / 100L,
    cx_emu: slide_width * 60L / 100L,
    cy_emu: slide_height * 48L / 100L,
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.insert_chart(
    self.selected,
    kind,
    title,
    categories,
    series,
    frame,
  ) catch {
    error => return invalid_state(self, "插入图表失败", error.to_string())
  }
  let (updated, new_id) = result
  let committed = commit_document(
    self,
    snapshot,
    updated,
    "已插入" + chart_kind_label(kind) + "（未保存）",
    Some(new_id),
  )
  {
    ..committed,
    chart_inspector_open: true,
    status: "已插入" +
    chart_kind_label(kind) +
    "，可编辑数据（未保存）",
  }
}

///|
fn chart_draft_series_copy(
  series : Array[ChartDraftSeries],
) -> Array[ChartDraftSeries] {
  let result : Array[ChartDraftSeries] = []
  for item in series {
    result.push({ label: item.label, values: item.values.copy(), })
  }
  result
}

///|
fn chart_draft_invalid(model : Model, message : String) -> Model {
  let draft = { ..model.chart_draft, error: Some(message), }
  {
    ..model,
    chart_draft: draft,
    dirty: true,
    status: "图表数据输入无效",
    error: Some(message),
  }
}

///|
fn parse_chart_draft_series(
  draft : ChartDraft,
) -> Result[Array[@engine.MoChartSeries], String] {
  if draft.categories.length() == 0 {
    return Err("图表至少需要一个类别")
  }
  if draft.series.length() == 0 {
    return Err("图表至少需要一个系列")
  }
  let result : Array[@engine.MoChartSeries] = []
  for series_index, item in draft.series {
    if item.values.length() != draft.categories.length() {
      return Err(
        "系列 " +
        (series_index + 1).to_string() +
        " 的数值个数与类别数不一致",
      )
    }
    let values : Array[Double] = []
    for value_index, text in item.values {
      let parsed = Some(@string.parse_double(text)) catch { _ => None }
      match parsed {
        Some(value) => values.push(value)
        None =>
          return Err(
            "系列 " +
            (series_index + 1).to_string() +
            " 第 " +
            (value_index + 1).to_string() +
            " 个数值不是合法数字：" +
            text,
          )
      }
    }
    let label = if item.label == "" {
      "系列 " + (series_index + 1).to_string()
    } else {
      item.label
    }
    result.push(@engine.MoChartSeries::{ label, values, })
  }
  Ok(result)
}

///|
fn Model::commit_chart_data(self : Model) -> Model {
  if !self.chart_draft_dirty {
    return { ..self, status: "图表数据未变化", error: None, }
  }
  let draft = self.chart_draft
  if !draft.ready || draft.shape_id < 0 {
    return invalid_state(
      self, "没有可编辑的图表", "no ready chart draft",
    )
  }
  match draft.kind {
    @engine.MoChartKind::Unsupported(name) =>
      return invalid_state(
        self,
        "暂不支持编辑此图表类型",
        "unsupported chart kind: " + name,
      )
    _ => ()
  }
  let series = match parse_chart_draft_series(draft) {
    Ok(values) => values
    Err(message) => return chart_draft_invalid(self, message)
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.replace_chart_data(
    self.selected,
    draft.shape_id,
    draft.kind,
    draft.title,
    draft.categories,
    series,
  ) catch {
    error =>
      return invalid_state(self, "图表数据修改失败", error.to_string())
  }
  let (updated, new_id) = result
  let committed = commit_document(
    self,
    snapshot,
    updated,
    "图表数据已修改，图表已重建（未保存）",
    Some(new_id),
  )
  let committed = {
    ..committed,
    chart_inspector_open: true,
    status: "图表数据已修改；重建会重置图表样式（未保存）",
  }
  sync_chart_draft(committed)
}

///|
fn Model::cancel_chart_data(self : Model) -> Model {
  let model = sync_chart_draft(self)
  { ..model, status: "已取消图表数据修改", error: None, }
}

///|
fn Model::chart_draft_set_dirty(self : Model, draft : ChartDraft) -> Model {
  {
    ..self,
    chart_draft: { ..draft, error: None, },
    chart_draft_dirty: true,
    dirty: true,
    status: "图表数据已修改（未提交）",
    error: None,
  }
}

///|
fn Model::update_chart_title(self : Model, title : String) -> Model {
  self.chart_draft_set_dirty({ ..self.chart_draft, title, })
}

///|
fn Model::update_chart_category(
  self : Model,
  index : Int32,
  value : String,
) -> Model {
  if index < 0 || index >= self.chart_draft.categories.length() {
    return chart_draft_invalid(self, "类别索引超出范围")
  }
  let categories = self.chart_draft.categories.copy()
  categories[index] = value
  self.chart_draft_set_dirty({ ..self.chart_draft, categories, })
}

///|
fn Model::update_chart_series_label(
  self : Model,
  index : Int32,
  value : String,
) -> Model {
  if index < 0 || index >= self.chart_draft.series.length() {
    return chart_draft_invalid(self, "系列索引超出范围")
  }
  let series = chart_draft_series_copy(self.chart_draft.series)
  series[index] = { ..series[index], label: value, }
  self.chart_draft_set_dirty({ ..self.chart_draft, series, })
}

///|
fn Model::update_chart_series_value(
  self : Model,
  series_index : Int32,
  value_index : Int32,
  value : String,
) -> Model {
  if series_index < 0 || series_index >= self.chart_draft.series.length() {
    return chart_draft_invalid(self, "系列索引超出范围")
  }
  let series = chart_draft_series_copy(self.chart_draft.series)
  if value_index < 0 || value_index >= series[series_index].values.length() {
    return chart_draft_invalid(self, "数值索引超出范围")
  }
  let values = series[series_index].values.copy()
  values[value_index] = value
  series[series_index] = { ..series[series_index], values, }
  self.chart_draft_set_dirty({ ..self.chart_draft, series, })
}

///|
fn Model::add_chart_category(self : Model) -> Model {
  let draft = self.chart_draft
  if !draft.ready {
    return invalid_state(
      self, "没有可编辑的图表", "no ready chart draft",
    )
  }
  let categories = draft.categories.copy()
  categories.push("新类别")
  let series = chart_draft_series_copy(draft.series)
  for index in 0..<series.length() {
    let values = series[index].values.copy()
    values.push("0")
    series[index] = { ..series[index], values, }
  }
  self.chart_draft_set_dirty({ ..draft, categories, series, })
}

///|
fn Model::delete_chart_category(self : Model, index : Int32) -> Model {
  let draft = self.chart_draft
  if index < 0 || index >= draft.categories.length() {
    return chart_draft_invalid(self, "类别索引超出范围")
  }
  if draft.categories.length() <= 1 {
    return chart_draft_invalid(self, "图表至少需要保留一个类别")
  }
  let categories = draft.categories.copy()
  let _ = categories.remove(index)
  let series = chart_draft_series_copy(draft.series)
  for series_index in 0..<series.length() {
    let values = series[series_index].values.copy()
    if index < values.length() {
      let _ = values.remove(index)
    }
    series[series_index] = { ..series[series_index], values, }
  }
  self.chart_draft_set_dirty({ ..draft, categories, series, })
}

///|
fn Model::add_chart_series(self : Model) -> Model {
  let draft = self.chart_draft
  if !draft.ready {
    return invalid_state(
      self, "没有可编辑的图表", "no ready chart draft",
    )
  }
  let series = chart_draft_series_copy(draft.series)
  let values : Array[String] = []
  for _ in draft.categories {
    values.push("0")
  }
  series.push({ label: "系列 " + (series.length() + 1).to_string(), values, })
  self.chart_draft_set_dirty({ ..draft, series, })
}

///|
fn Model::delete_chart_series(self : Model, index : Int32) -> Model {
  let draft = self.chart_draft
  if index < 0 || index >= draft.series.length() {
    return chart_draft_invalid(self, "系列索引超出范围")
  }
  if draft.series.length() <= 1 {
    return chart_draft_invalid(self, "图表至少需要保留一个系列")
  }
  let series = chart_draft_series_copy(draft.series)
  let _ = series.remove(index)
  self.chart_draft_set_dirty({ ..draft, series, })
}

///|
fn transition_kind_label(kind : @engine.MoTransitionKind) -> String {
  match kind {
    @engine.MoTransitionKind::NoTransition => "无"
    @engine.MoTransitionKind::Fade => "淡入"
    @engine.MoTransitionKind::Push => "推入"
    @engine.MoTransitionKind::Wipe => "擦除"
    @engine.MoTransitionKind::Unsupported(name) => "未识别(" + name + ")"
  }
}

///|
fn transition_direction_label(
  direction : @engine.MoTransitionDirection?,
) -> String {
  match direction {
    Some(@engine.Left) => "左"
    Some(@engine.Right) => "右"
    Some(@engine.Up) => "上"
    Some(@engine.Down) => "下"
    None => "—"
  }
}

///|
fn transition_speed_label(speed : @engine.MoTransitionSpeed) -> String {
  match speed {
    @engine.Slow => "慢"
    @engine.Medium => "中"
    @engine.Fast => "快"
  }
}

///|
fn transition_summary(transition : @engine.MoTransition?) -> String {
  match transition {
    None => "无切换"
    Some(value) => {
      let direction = match value.kind {
        @engine.MoTransitionKind::Push | @engine.MoTransitionKind::Wipe =>
          " · " + transition_direction_label(value.direction)
        _ => ""
      }
      let advance = match value.advance_after_ms {
        Some(milliseconds) =>
          " · 自动 " + (milliseconds / 1000).to_string() + "s"
        None => ""
      }
      transition_kind_label(value.kind) +
      direction +
      " · " +
      transition_speed_label(value.speed) +
      advance
    }
  }
}

///|
fn Model::current_transition(self : Model) -> @engine.MoTransition? {
  match self.current_slide() {
    Some(slide) => slide.transition
    None => None
  }
}

///|
fn Model::apply_transition(
  self : Model,
  transition : @engine.MoTransition?,
) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.set_transition(self.selected, transition) catch {
    error => return invalid_state(self, "切换设置失败", error.to_string())
  }
  let status = match transition {
    None => "已清除当前页切换（未保存）"
    Some(value) =>
      "切换已设为" + transition_summary(Some(value)) + "（未保存）"
  }
  commit_document(self, snapshot, updated, status, self.selected_shape_id)
}

///|
fn Model::set_transition_kind(
  self : Model,
  kind : @engine.MoTransitionKind,
) -> Model {
  let current = self.current_transition()
  let (direction, speed, advance, click) = match current {
    Some(value) =>
      (
        value.direction,
        value.speed,
        value.advance_after_ms,
        value.advance_on_click,
      )
    None => (None, @engine.Medium, None, true)
  }
  let transition = match kind {
    @engine.MoTransitionKind::NoTransition => None
    @engine.MoTransitionKind::Unsupported(name) =>
      return invalid_state(
        self,
        "未识别切换不可设置",
        "unsupported transition: " + name,
      )
    _ =>
      Some(@engine.MoTransition::{
        kind,
        direction: match kind {
          @engine.MoTransitionKind::Push | @engine.MoTransitionKind::Wipe =>
            match direction {
              Some(value) => Some(value)
              None => Some(@engine.Down)
            }
          _ => None
        },
        speed,
        advance_after_ms: advance,
        advance_on_click: click,
      })
  }
  self.apply_transition(transition)
}

///|
fn Model::set_transition_direction(
  self : Model,
  direction : @engine.MoTransitionDirection,
) -> Model {
  let current = match self.current_transition() {
    Some(value) => value
    None =>
      return invalid_state(
        self, "请先选择推入或擦除切换", "no transition selected",
      )
  }
  match current.kind {
    @engine.MoTransitionKind::Push | @engine.MoTransitionKind::Wipe =>
      self.apply_transition(Some({ ..current, direction: Some(direction), }))
    _ =>
      invalid_state(
        self, "方向仅适用于推入或擦除切换", "direction is only valid for push/wipe",
      )
  }
}

///|
fn Model::set_transition_speed(
  self : Model,
  speed : @engine.MoTransitionSpeed,
) -> Model {
  let current = match self.current_transition() {
    Some(value) => value
    None =>
      return invalid_state(self, "请先设置切换", "no transition selected")
  }
  self.apply_transition(Some({ ..current, speed, }))
}

///|
fn Model::set_transition_advance(self : Model, seconds : Int32?) -> Model {
  let current = match self.current_transition() {
    Some(value) => value
    None =>
      return invalid_state(self, "请先设置切换", "no transition selected")
  }
  if seconds is Some(value) && value < 0 {
    return invalid_state(
      self, "自动换片时间不能为负", "advance seconds must be non-negative",
    )
  }
  let milliseconds = match seconds {
    Some(value) => Some(value * 1000)
    None => None
  }
  self.apply_transition(Some({ ..current, advance_after_ms: milliseconds, }))
}

///|
fn Model::toggle_transition_click(self : Model) -> Model {
  let current = match self.current_transition() {
    Some(value) => value
    None =>
      return invalid_state(self, "请先设置切换", "no transition selected")
  }
  self.apply_transition(
    Some({ ..current, advance_on_click: !current.advance_on_click, }),
  )
}

///|
fn Model::current_notes(self : Model) -> @engine.MoNotes {
  match self.current_slide() {
    Some(slide) => slide.notes
    None => @engine.MoNotes::empty()
  }
}

///|
fn Model::commit_notes(self : Model) -> Model {
  if !self.notes_draft_dirty {
    return { ..self, status: "备注未变化", error: None, }
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可编辑的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.set_notes(self.selected, self.notes_draft) catch {
    error => return invalid_state(self, "备注修改失败", error.to_string())
  }
  let committed = commit_document(
    self,
    snapshot,
    updated,
    "演讲者备注已修改（未保存）",
    self.selected_shape_id,
  )
  let committed = { ..committed, notes_draft_dirty: false, }
  sync_notes_draft(committed)
}

///|
fn Model::cancel_notes(self : Model) -> Model {
  let model = sync_notes_draft(self)
  { ..model, status: "已取消备注修改", error: None, }
}

///|
fn Model::add_slide(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.add_blank_slide() catch {
    error =>
      return invalid_state(self, "添加幻灯片失败", error.to_string())
  }
  let (updated, index) = result
  let next = commit_document(
    self,
    snapshot,
    updated,
    "已添加空白幻灯片",
    None,
  )
  sync_editor_context({ ..next, selected: index, })
}

///|
fn Model::duplicate_slide(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let result = document.duplicate_slide(self.selected) catch {
    error =>
      return invalid_state(self, "复制幻灯片失败", error.to_string())
  }
  let (updated, index) = result
  let next = commit_document(
    self,
    snapshot,
    updated,
    "已复制幻灯片",
    None,
  )
  sync_editor_context({ ..next, selected: index, })
}

///|
fn Model::delete_slide(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  if document.slide_count() <= 1 {
    return invalid_state(
      self, "不能删除最后一页", "cannot remove the last slide",
    )
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.remove_slide(self.selected) catch {
    error =>
      return invalid_state(self, "删除幻灯片失败", error.to_string())
  }
  let next = commit_document(
    self,
    snapshot,
    updated,
    "已删除幻灯片",
    None,
  )
  let selected = clamp_selected_slide(updated, self.selected)
  sync_editor_context({ ..next, selected, })
}

///|
fn Model::move_slide(self : Model, delta : Int32) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let document = match self.document {
    None => return self
    Some(document) => document
  }
  let target = self.selected + delta
  if target < 0 || target >= document.slide_count() {
    return {
      ..self,
      status: if delta < 0 {
        "已是第一页"
      } else {
        "已是最后一页"
      },
      error: None,
    }
  }
  let snapshot = document.save() catch {
    error => return invalid_state(self, "撤销快照失败", error.to_string())
  }
  let updated = document.move_slide(self.selected, target) catch {
    error =>
      return invalid_state(self, "移动幻灯片失败", error.to_string())
  }
  let next = commit_document(
    self,
    snapshot,
    updated,
    "幻灯片顺序已调整",
    None,
  )
  sync_editor_context({ ..next, selected: target, })
}

///|
fn Model::undo_command(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let stack = self.undo.copy()
  match stack.pop() {
    None => { ..self, status: "没有可撤销的操作", error: None, }
    Some(snapshot) => {
      let restored = @engine.PptxDocument::load(snapshot) catch {
        error => return invalid_state(self, "撤销失败", error.to_string())
      }
      let current = match self.document {
        Some(document) =>
          document.save() catch {
            error =>
              return invalid_state(self, "撤销失败", error.to_string())
          }
        None => FixedArray::make(0, b'\x00')
      }
      let selected = clamp_selected_slide(restored, self.selected)
      let next = {
        ..self,
        document: Some(restored),
        selected,
        selected_shape_id: valid_shape_id(
          restored,
          selected,
          self.selected_shape_id,
        ),
        dirty: true,
        edit_open: false,
        edit_draft: "",
        edit_run_mode: false,
        edit_paragraph: 0,
        edit_run: 0,
        selected_run: None,
        run_draft: "",
        selected_table_cell: None,
        cell_edit_open: false,
        cell_edit_draft: "",
        preview_active: false,
        drag: None,
        undo: stack,
        redo: push_bounded(self.redo, current),
        status: "已撤销（未保存）",
        error: None,
      }
      sync_editor_context(revision_with(next, restored))
    }
  }
}

///|
fn Model::redo_command(self : Model) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  let stack = self.redo.copy()
  match stack.pop() {
    None => { ..self, status: "没有可重做的操作", error: None, }
    Some(snapshot) => {
      let restored = @engine.PptxDocument::load(snapshot) catch {
        error => return invalid_state(self, "重做失败", error.to_string())
      }
      let current = match self.document {
        Some(document) =>
          document.save() catch {
            error =>
              return invalid_state(self, "重做失败", error.to_string())
          }
        None => FixedArray::make(0, b'\x00')
      }
      let selected = clamp_selected_slide(restored, self.selected)
      let next = {
        ..self,
        document: Some(restored),
        selected,
        selected_shape_id: valid_shape_id(
          restored,
          selected,
          self.selected_shape_id,
        ),
        dirty: true,
        edit_open: false,
        edit_draft: "",
        edit_run_mode: false,
        edit_paragraph: 0,
        edit_run: 0,
        selected_run: None,
        run_draft: "",
        selected_table_cell: None,
        cell_edit_open: false,
        cell_edit_draft: "",
        preview_active: false,
        drag: None,
        undo: push_bounded(self.undo, current),
        redo: stack,
        status: "已重做（未保存）",
        error: None,
      }
      sync_editor_context(revision_with(next, restored))
    }
  }
}

///|
fn Model::keyboard(self : Model, key : CanvasKeyInput) -> Model {
  if !key.pressed {
    return self
  }
  if self.presentation.active {
    return self.presentation_keyboard(key)
  }
  if key.key == "F5" {
    return self.start_presentation(!key.shift)
  }
  let command = key.control || key.meta
  if command && (key.key == "z" || key.key == "Z") {
    return if key.shift { self.redo_command() } else { self.undo_command() }
  }
  if command && (key.key == "y" || key.key == "Y") {
    return self.redo_command()
  }
  if command && (key.key == "d" || key.key == "D") {
    return self.duplicate_selected()
  }
  if self.cell_edit_open {
    if key.key == "Escape" {
      return self.cancel_table_cell_edit()
    }
    if key.key == "Enter" {
      return self.commit_table_cell()
    }
    return self
  }
  if self.edit_open {
    if key.key == "Escape" {
      return self.cancel_text_edit()
    }
    return self
  }
  match key.key {
    "Delete" | "Backspace" => self.delete_selected()
    "Escape" => self.clear_selection()
    "Enter" =>
      match self.selected_shape() {
        Some(shape) if shape.kind == @engine.Table =>
          self.start_table_cell_edit()
        _ => self.start_text_edit_selected()
      }
    "ArrowLeft" => self.nudge(if key.shift { -635000L } else { -127000L }, 0L)
    "ArrowRight" => self.nudge(if key.shift { 635000L } else { 127000L }, 0L)
    "ArrowUp" => self.nudge(0L, if key.shift { -635000L } else { -127000L })
    "ArrowDown" => self.nudge(0L, if key.shift { 635000L } else { 127000L })
    _ => self
  }
}

///|
fn Model::switch_document(self : Model, kind : DocKind) -> Model {
  let self = match self.kind {
    MoSheet => {
      let committed = commit_formula_if_dirty(
        commit_cell_edit(self.sheet_state),
      )
      {
        ..self,
        sheet_state: {
          ..committed,
          m5: sheet_m5_after_workbook_change(committed.m5),
        },
      }
    }
    MoWrite =>
      { ..self, write_state: commit_all_write_edits_state(self.write_state), }
    MoSlide => self
  }
  let self = if self.kind == MoSlide {
    self.commit_pending_edits()
  } else {
    self
  }
  if self.kind == MoSlide && self.has_pending_edit() {
    return self
  }
  if self.kind == MoWrite &&
    (self.write_state.edit_open || self.write_state.hf_editing) {
    return self
  }
  match kind {
    MoSlide =>
      if self.document is None {
        self.load_demo()
      } else {
        { ..self, kind: MoSlide, status: "已切换到 MoSlide", error: None, }
      }
    MoSheet =>
      if self.sheet_state.workbook is None {
        self.load_sheet_demo()
      } else {
        {
          ..self,
          kind: MoSheet,
          sheet_state: { ..self.sheet_state, error: None, },
        }
      }
    MoWrite =>
      if self.write_state.doc is None {
        self.load_write_demo()
      } else {
        {
          ..self,
          kind: MoWrite,
          write_state: { ..self.write_state, error: None, },
        }
      }
  }
}

///|
fn sheet_metrics(state : SheetState) -> @sheet_renderer.SheetMetrics? {
  let workbook = match state.workbook {
    None => return None
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch { _ => return None }
  Some(@sheet_renderer.SheetMetrics::new(sheet, state.zoom))
}

///|
fn sheet_selection_bounds(state : SheetState) -> (Int32, Int32, Int32, Int32) {
  @sheet_renderer.range_bounds(
    state.anchor_row,
    state.anchor_col,
    state.selected_row,
    state.selected_col,
  )
}

///|
fn sheet_selection_address(state : SheetState) -> String {
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  @sheet_renderer.range_address(first_row, first_col, last_row, last_col)
}

///|
fn sheet_selection_size(state : SheetState) -> String {
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  @sheet_renderer.range_size_label(first_row, first_col, last_row, last_col)
}

///|
fn sheet_value_from_text(text : String) -> @xlsx_engine.MoCellValue {
  if text.has_prefix("=") {
    @xlsx_engine.MoValueFormula(text)
  } else if text == "" {
    @xlsx_engine.MoValueEmpty
  } else {
    let upper = text.to_upper()
    if upper == "TRUE" {
      @xlsx_engine.MoValueBool(true)
    } else if upper == "FALSE" {
      @xlsx_engine.MoValueBool(false)
    } else {
      let numeric = Some(@string.parse_double(text)) catch { _ => None }
      match numeric {
        Some(number) => @xlsx_engine.MoValueNumber(number)
        None => @xlsx_engine.MoValueText(text)
      }
    }
  }
}

///|
fn sheet_capture_clipboard(state : SheetState, cut : Bool) -> SheetClipboard? {
  let workbook = match state.workbook {
    Some(workbook) => workbook
    None => return None
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let rows = last_row - first_row + 1
  let cols = last_col - first_col + 1
  let values : Array[Array[@xlsx_engine.MoCellValue]] = []
  let lines : Array[String] = []
  let mut row = first_row
  while row <= last_row {
    let row_values : Array[@xlsx_engine.MoCellValue] = []
    let cells : Array[String] = []
    let mut col = first_col
    while col <= last_col {
      let value = workbook.cell_value_at(state.active_sheet, row, col)
      row_values.push(value)
      cells.push(
        value
        .text()
        .replace_all(old="\t", new=" ")
        .replace_all(old="\n", new=" "),
      )
      col = col + 1
    }
    values.push(row_values)
    lines.push(cells.join("\t"))
    row = row + 1
  }
  Some({ rows, cols, values, tsv: lines.join("\n"), cut, })
}

///|
fn sheet_clipboard_from_tsv(text : String, cut : Bool) -> SheetClipboard? {
  if text == "" {
    return None
  }
  let values : Array[Array[@xlsx_engine.MoCellValue]] = []
  let mut cols = 0
  for line_view in text.split("\n") {
    let line = match line_view.to_owned() {
      value =>
        if value.has_suffix("\r") {
          value[0:value.length() - 1].to_owned()
        } else {
          value
        }
    }
    let row_values : Array[@xlsx_engine.MoCellValue] = []
    for cell_view in line.split("\t") {
      row_values.push(sheet_value_from_text(cell_view.to_owned()))
    }
    cols = cols.max(row_values.length())
    values.push(row_values)
  }
  // A trailing newline is a terminator, not an extra blank matrix row.
  if values.length() > 1 {
    let last = values[values.length() - 1]
    if last.length() == 1 && last[0].is_empty() {
      ignore(values.pop())
    }
  }
  if values.length() == 0 {
    return None
  }
  let rows = values.length()
  Some({ rows, cols: cols.max(1), values, tsv: text, cut, })
}

///|
fn sheet_status_with_clipboard(note : String, has_bridge : Bool) -> String {
  if has_bridge {
    note + "（系统 TSV + 应用内矩阵）"
  } else {
    note + "（仅应用内剪贴板）"
  }
}

///|
fn sheet_style_edit_label(edit : @xlsx_engine.MoStyleEdit) -> String {
  match edit {
    Bold(value) => if value { "粗体" } else { "取消粗体" }
    Italic(value) => if value { "斜体" } else { "取消斜体" }
    FontSize(size) => "字号 " + size.to_string() + "pt"
    FontColor(hex) => "字体颜色 #" + hex
    FillColor(hex) => "填充颜色 #" + hex
    HorizontalAlign(value) =>
      "对齐 " +
      (if value == "center" {
        "居中"
      } else if value == "right" {
        "右"
      } else if value == "left" {
        "左"
      } else {
        value
      })
    NumberFormat(format) => "数字格式 " + format.label()
  }
}

///|
fn sheet_align_label(value : String?) -> String {
  match value {
    Some("center") => "居中"
    Some("right") => "右"
    Some("left") => "左"
    Some(other) => other
    None => "默认"
  }
}

///|
fn sheet_style_label(style : @xlsx_engine.MoCellStyle?) -> String {
  match style {
    None => "无样式"
    Some(style) => {
      let items : Array[String] = []
      if style.bold {
        items.push("粗体")
      }
      if style.italic {
        items.push("斜体")
      }
      match style.font_size_pt {
        Some(size) => items.push("字号 " + size.to_string() + "pt")
        None => ()
      }
      match style.font_color_hex {
        Some(hex) => items.push("字色 #" + hex)
        None => ()
      }
      match style.fill_hex {
        Some(hex) => items.push("填充 #" + hex)
        None => ()
      }
      match style.align {
        Some(align) => items.push("对齐 " + sheet_align_label(Some(align)))
        None => ()
      }
      match style.number_format_kind {
        @xlsx_engine.General => ()
        format => items.push("格式 " + format.label())
      }
      if items.length() == 0 {
        "无显式样式"
      } else {
        items.join(" · ")
      }
    }
  }
}

///|
fn sheet_styles_equal(
  left : @xlsx_engine.MoCellStyle,
  right : @xlsx_engine.MoCellStyle,
) -> Bool {
  left.bold == right.bold &&
  left.italic == right.italic &&
  left.font_size_pt == right.font_size_pt &&
  left.font_color_hex == right.font_color_hex &&
  left.fill_hex == right.fill_hex &&
  left.align == right.align &&
  left.number_format_kind == right.number_format_kind
}

///|
fn sheet_range_number_format_mixed(state : SheetState) -> Bool {
  let workbook = match state.workbook {
    None => return false
    Some(workbook) => workbook
  }
  let _sheet = workbook.sheet_at(state.active_sheet) catch { _ => return false }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  if first_row == last_row && first_col == last_col {
    return false
  }
  let reference = workbook.cell_style_at(
    state.active_sheet,
    first_row,
    first_col,
  )
  let mut row = first_row
  let mut inspected = 0
  while row <= last_row && inspected < 1024 {
    let mut col = first_col
    while col <= last_col && inspected < 1024 {
      let style = workbook.cell_style_at(state.active_sheet, row, col)
      if style.number_format_kind != reference.number_format_kind {
        return true
      }
      inspected = inspected + 1
      col = col + 1
    }
    row = row + 1
  }
  false
}

///|
fn sheet_range_style_mixed(state : SheetState) -> Bool {
  let workbook = match state.workbook {
    None => return false
    Some(workbook) => workbook
  }
  let _sheet = workbook.sheet_at(state.active_sheet) catch { _ => return false }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  if first_row == last_row && first_col == last_col {
    return false
  }
  let reference = workbook.cell_style_at(
    state.active_sheet,
    first_row,
    first_col,
  )
  let mut row = first_row
  let mut inspected = 0
  while row <= last_row && inspected < 1024 {
    let mut col = first_col
    while col <= last_col && inspected < 1024 {
      let style = workbook.cell_style_at(state.active_sheet, row, col)
      if !sheet_styles_equal(style, reference) {
        return true
      }
      inspected = inspected + 1
      col = col + 1
    }
    row = row + 1
  }
  false
}

///|
fn Model::sheet_copy_or_cut(self : Model, cut : Bool) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let clipboard = match sheet_capture_clipboard(state, cut) {
    Some(clipboard) => clipboard
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可复制的内容",
          error: Some("workbook is not loaded"),
        },
      }
  }
  let address = sheet_selection_address(state)
  let mut next = { ..state, clipboard: Some(clipboard), error: None, }
  let bridge = state.system_clipboard
  let mut system_ok = true
  let mut system_note = ""
  match bridge {
    Some(bridge) =>
      match (bridge.write_text)(clipboard.tsv) {
        Ok(_) => ()
        Err(message) => {
          system_ok = false
          system_note = " · 系统剪贴板不可用：" + message
        }
      }
    None => system_ok = false
  }
  if cut {
    match next.workbook {
      Some(workbook) => {
        let snapshot = workbook.save() catch {
          error =>
            return {
              ..self,
              kind: MoSheet,
              sheet_state: {
                ..next,
                status: "剪切失败",
                error: Some(error.to_string()),
              },
            }
        }
        let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(
          next,
        )
        workbook.clear_range(
          next.active_sheet,
          first_row,
          first_col,
          last_row,
          last_col,
        ) catch {
          error =>
            return {
              ..self,
              kind: MoSheet,
              sheet_state: {
                ..next,
                status: "剪切失败",
                error: Some(error.to_string()),
              },
            }
        }
        next = {
          ..next,
          dirty: true,
          undo: push_bounded(next.undo, snapshot),
          redo: [],
          status: if system_ok {
            "已剪切 \{address}（系统 TSV + 应用内矩阵）"
          } else {
            "已剪切 \{address}（仅应用内剪贴板）" + system_note
          },
        }
      }
      None => ()
    }
  } else {
    next = {
      ..next,
      status: sheet_status_with_clipboard("已复制 " + address, system_ok) +
      system_note,
    }
  }
  { ..self, kind: MoSheet, sheet_state: next, }
}

///|
fn sheet_paste_state(
  state : SheetState,
  clipboard : SheetClipboard,
  target_row : Int32,
  target_col : Int32,
) -> SheetState {
  let workbook = match state.workbook {
    Some(workbook) => workbook
    None =>
      return {
        ..state,
        status: "没有可粘贴的 XLSX 文档",
        error: Some("workbook is not loaded"),
      }
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    error =>
      return {
        ..state,
        status: "无法定位工作表",
        error: Some(error.to_string()),
      }
  }
  let available_rows = (sheet.row_count - target_row + 1).max(0)
  let available_cols = (sheet.col_count - target_col + 1).max(0)
  let paste_rows = clipboard.rows.min(available_rows)
  let paste_cols = clipboard.cols.min(available_cols)
  if paste_rows <= 0 || paste_cols <= 0 {
    return {
      ..state,
      status: "粘贴位置超出工作表边界",
      error: Some("paste target is outside the worksheet"),
    }
  }
  let clipped = paste_rows < clipboard.rows || paste_cols < clipboard.cols
  let clipped_values : Array[Array[@xlsx_engine.MoCellValue]] = []
  let mut row_index = 0
  while row_index < paste_rows {
    let source_row = clipboard.values[row_index.to_int()]
    let row_values : Array[@xlsx_engine.MoCellValue] = []
    let mut col_index = 0
    while col_index < paste_cols {
      if col_index.to_int() < source_row.length() {
        row_values.push(source_row[col_index.to_int()])
      } else {
        row_values.push(@xlsx_engine.MoValueEmpty)
      }
      col_index = col_index + 1
    }
    clipped_values.push(row_values)
    row_index = row_index + 1
  }
  let snapshot = workbook.save() catch {
    error =>
      return {
        ..state,
        status: "粘贴快照失败",
        error: Some(error.to_string()),
      }
  }
  workbook.set_range(state.active_sheet, target_row, target_col, clipped_values) catch {
    error =>
      return {
        ..state,
        status: "粘贴失败",
        error: Some(error.to_string()),
      }
  }
  let end_row = target_row + paste_rows - 1
  let end_col = target_col + paste_cols - 1
  let target_address = @sheet_renderer.range_address(
    target_row, target_col, end_row, end_col,
  )
  let note = if clipped {
    "已按工作表边界裁剪并粘贴到 " + target_address
  } else {
    "已粘贴到 " + target_address
  }
  let mut has_formula = false
  for row_values in clipboard.values {
    for value in row_values {
      if value.kind() == @xlsx_engine.Formula {
        has_formula = true
      }
    }
  }
  let formula_note = if has_formula {
    " · 公式保留原始文本（不做相对引用翻译）"
  } else {
    ""
  }
  let cut_note = if clipboard.cut { " · 剪切矩阵" } else { "" }
  refresh_formula_draft({
    ..state,
    dirty: true,
    anchor_row: target_row,
    anchor_col: target_col,
    selected_row: end_row,
    selected_col: end_col,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: note + formula_note + cut_note,
    error: None,
  })
}

///|
fn Model::sheet_paste(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let clipboard = match state.clipboard {
    Some(clipboard) => clipboard
    None =>
      match state.system_clipboard {
        Some(bridge) =>
          match (bridge.read_text)() {
            Ok(text) =>
              match sheet_clipboard_from_tsv(text, false) {
                Some(clipboard) => clipboard
                None =>
                  return {
                    ..self,
                    kind: MoSheet,
                    sheet_state: {
                      ..state,
                      status: "系统剪贴板没有可粘贴的文本（仅应用内剪贴板）",
                      error: None,
                    },
                  }
              }
            Err(message) =>
              return {
                ..self,
                kind: MoSheet,
                sheet_state: {
                  ..state,
                  status: "系统剪贴板不可用（仅应用内剪贴板）：" +
                  message,
                  error: None,
                },
              }
          }
        None =>
          return {
            ..self,
            kind: MoSheet,
            sheet_state: {
              ..state,
              status: "剪贴板为空（仅应用内剪贴板）",
              error: None,
            },
          }
      }
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let selection_rows = last_row - first_row + 1
  let selection_cols = last_col - first_col + 1
  let (target_row, target_col) = if selection_rows == clipboard.rows &&
    selection_cols == clipboard.cols {
    (first_row, first_col)
  } else {
    (state.selected_row, state.selected_col)
  }
  let next = sheet_paste_state(state, clipboard, target_row, target_col)
  { ..self, kind: MoSheet, sheet_state: next, }
}

///|
fn Model::sheet_apply_style(
  self : Model,
  edit : @xlsx_engine.MoStyleEdit,
  label : String,
) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可格式化的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "格式快照失败",
          error: Some(error.to_string()),
        },
      }
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  workbook.set_style_range(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
    edit,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "格式应用失败",
          error: Some(error.to_string()),
        },
      }
  }
  let address = sheet_selection_address(state)
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_formula_draft({
      ..state,
      dirty: true,
      undo: push_bounded(state.undo, snapshot),
      redo: [],
      status: "已应用 " + label + " 到 " + address + "（未保存）",
      error: None,
    }),
  }
}

///|
fn Model::sheet_set_number_format(
  self : Model,
  format : @xlsx_engine.MoNumberFormat,
) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可格式化的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "数字格式快照失败",
          error: Some(error.to_string()),
        },
      }
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  workbook.set_number_format_range(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
    format,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "数字格式应用失败",
          error: Some(error.to_string()),
        },
      }
  }
  let address = sheet_selection_address(state)
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_formula_draft({
      ..state,
      dirty: true,
      number_format_open: false,
      undo: push_bounded(state.undo, snapshot),
      redo: [],
      status: "已应用数字格式 " +
      format.label() +
      " 到 " +
      address +
      "（未保存）",
      error: None,
    }),
  }
}

///|
fn Model::sheet_merge_cells(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法合并单元格", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "合并快照失败", error.to_string())
  }
  workbook.merge_range(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "合并失败：" + error.to_string(),
          error: Some(error.to_string()),
        },
      }
  }
  let address = @sheet_renderer.range_address(
    first_row, first_col, last_row, last_col,
  )
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已合并 " + address + " · origin 保留（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_unmerge_cells(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法取消合并", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(
        self,
        "取消合并快照失败",
        error.to_string(),
      )
  }
  workbook.unmerge_range(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "取消合并失败：" + error.to_string(),
          error: Some(error.to_string()),
        },
      }
  }
  let address = @sheet_renderer.range_address(
    first_row, first_col, last_row, last_col,
  )
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已取消合并 " +
    address +
    " · covered cell 为空（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_apply_list_validation(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法应用数据验证", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let raw = state.validation_items_draft
    .replace_all(old="，", new=",")
    .replace_all(old="\n", new=",")
  if raw.trim() == "" {
    return {
      ..self,
      kind: MoSheet,
      sheet_state: {
        ..state,
        status: "数据验证列表不能为空",
        error: Some("请输入以逗号分隔的列表项"),
      },
    }
  }
  let items : Array[String] = []
  for part in raw.split(",") {
    items.push(part.trim().to_owned())
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(
        self,
        "数据验证快照失败",
        error.to_string(),
      )
  }
  workbook.apply_list_validation(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
    items,
    state.validation_allow_blank,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "应用数据验证失败：" + error.to_string(),
          error: Some(error.to_string()),
        },
      }
  }
  let address = @sheet_renderer.range_address(
    first_row, first_col, last_row, last_col,
  )
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已应用列表验证 " +
    address +
    " · " +
    items.join(" / ") +
    (if state.validation_allow_blank {
      " · 允许空值"
    } else {
      " · 不允许空值"
    }) +
    "（同范围规则按上游追加；未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_clear_list_validations(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法清除数据验证", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(
        self,
        "清除验证快照失败",
        error.to_string(),
      )
  }
  workbook.clear_list_validations(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "清除数据验证失败：" + error.to_string(),
          error: Some(error.to_string()),
        },
      }
  }
  let address = @sheet_renderer.range_address(
    first_row, first_col, last_row, last_col,
  )
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已清除 " +
    address +
    " 的列表验证（其他范围保留；未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_add_comment(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法添加批注", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "批注快照失败", error.to_string())
  }
  workbook.add_cell_comment(
    state.active_sheet,
    state.selected_row,
    state.selected_col,
    state.comment_author_draft,
    state.comment_text_draft,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "添加批注失败：" + error.to_string(),
          error: Some(error.to_string()),
        },
      }
  }
  let anchor = @xlsx_engine.MoCellAddress::new(
    state.selected_row,
    state.selected_col,
  ).ref_name()
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已添加批注到 " + anchor + "（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(refresh_formula_draft(next)),
  }
}

///|
fn Model::sheet_replace_comment(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法编辑批注", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "批注快照失败", error.to_string())
  }
  workbook.replace_cell_comment(
    state.active_sheet,
    state.selected_row,
    state.selected_col,
    state.comment_author_draft,
    state.comment_text_draft,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "编辑批注失败：" + error.to_string(),
          error: Some(error.to_string()),
        },
      }
  }
  let anchor = @xlsx_engine.MoCellAddress::new(
    state.selected_row,
    state.selected_col,
  ).ref_name()
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已更新 " + anchor + " 的批注（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(refresh_formula_draft(next)),
  }
}

///|
fn Model::sheet_delete_comment(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法删除批注", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "批注快照失败", error.to_string())
  }
  workbook.delete_cell_comment(
    state.active_sheet,
    state.selected_row,
    state.selected_col,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "删除批注失败：" + error.to_string(),
          error: Some(error.to_string()),
        },
      }
  }
  let anchor = @xlsx_engine.MoCellAddress::new(
    state.selected_row,
    state.selected_col,
  ).ref_name()
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已删除 " + anchor + " 的批注（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(refresh_formula_draft(next)),
  }
}

///|
fn m3_chart_anchor_blocked(
  sheet : @xlsx_engine.MoSheet,
  row : Int32,
  col : Int32,
) -> Bool {
  for chart in sheet.charts {
    let anchor = chart.frame.anchor
    if row <= anchor.row + 11 &&
      row + 11 >= anchor.row &&
      col <= anchor.col + 5 &&
      col + 5 >= anchor.col {
      return true
    }
  }
  false
}

///|
fn m3_find_chart_anchor(
  sheet : @xlsx_engine.MoSheet,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> (Int32, Int32)? {
  let mut col = last_col + 1
  while col <= sheet.col_count {
    if !m3_chart_anchor_blocked(sheet, first_row, col) {
      return Some((first_row, col))
    }
    col = col + 1
  }
  let mut row = last_row + 1
  while row <= sheet.row_count {
    if !m3_chart_anchor_blocked(sheet, row, first_col) {
      return Some((row, first_col))
    }
    row = row + 1
  }
  None
}

///|
fn Model::sheet_insert_chart(
  self : Model,
  kind : @xlsx_engine.MoSheetChartKind,
) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可插入图表的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    error =>
      return invalid_sheet_state(
        self,
        "无法定位工作表",
        error.to_string(),
      )
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  let (anchor_row, anchor_col) = match
    m3_find_chart_anchor(sheet, first_row, first_col, last_row, last_col) {
    Some(value) => value
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "插入图表失败",
          error: Some("选区右侧和下方都没有可用空位"),
        },
      }
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "图表快照失败", error.to_string())
  }
  workbook.insert_chart_from_selection(
    state.active_sheet,
    kind,
    first_row,
    first_col,
    last_row,
    last_col,
    anchor_row,
    anchor_col,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "插入图表失败",
          error: Some(error.to_string()),
        },
      }
  }
  let refreshed = workbook.sheet_at(state.active_sheet) catch {
    error =>
      return invalid_sheet_state(self, "无法刷新图表", error.to_string())
  }
  let selected_chart = if refreshed.charts.length() > 0 {
    Some(refreshed.charts.length() - 1)
  } else {
    None
  }
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    selected_chart,
    status: "已插入" +
    kind.label() +
    "，锚点 " +
    @xlsx_engine.MoCellAddress::new(anchor_row, anchor_col).ref_name() +
    "（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_select_chart(self : Model, index : Int32) -> Model {
  let state = self.sheet_state
  let workbook = match state.workbook {
    None => return { ..self, kind: MoSheet, sheet_state: state, }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    _ => return { ..self, kind: MoSheet, sheet_state: state, }
  }
  if index < 0 || index >= sheet.charts.length() {
    return {
      ..self,
      kind: MoSheet,
      sheet_state: {
        ..state,
        selected_chart: None,
        status: "图表索引不存在",
        error: Some("chart index out of range"),
      },
    }
  }
  let chart = sheet.charts[index]
  {
    ..self,
    kind: MoSheet,
    sheet_state: {
      ..state,
      selected_chart: Some(index),
      status: "已选择图表 " +
      (index + 1).to_string() +
      " · " +
      chart.kind.label() +
      " · 锚点 " +
      chart.anchor_ref(),
      error: None,
    },
  }
}

///|
fn Model::sheet_delete_chart(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可删除图表的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  let index = match state.selected_chart {
    Some(index) => index
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "请先在画布上选择图表",
          error: None,
        },
      }
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    error =>
      return invalid_sheet_state(
        self,
        "无法定位工作表",
        error.to_string(),
      )
  }
  if index < 0 || index >= sheet.charts.length() {
    return {
      ..self,
      kind: MoSheet,
      sheet_state: {
        ..state,
        selected_chart: None,
        status: "图表索引不存在",
        error: Some("chart index out of range"),
      },
    }
  }
  let chart = sheet.charts[index]
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "图表快照失败", error.to_string())
  }
  workbook.delete_chart_at(
    state.active_sheet,
    chart.frame.anchor.row,
    chart.frame.anchor.col,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "删除图表失败",
          error: Some(error.to_string()),
        },
      }
  }
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    selected_chart: None,
    status: "已删除图表 " +
    (index + 1).to_string() +
    "，单元格数据未改动（未保存）",
    error: None,
  }
  { ..self, kind: MoSheet, sheet_state: refresh_formula_draft(next), }
}

///|
fn Model::sheet_apply_conditional_format(
  self : Model,
  request : @xlsx_engine.MoConditionalFormatRequest,
  label : String,
) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可应用条件格式的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(
        self,
        "条件格式快照失败",
        error.to_string(),
      )
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  workbook.set_conditional_format_range(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
    request,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "应用条件格式失败",
          error: Some(error.to_string()),
        },
      }
  }
  let address = sheet_selection_address(state)
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已追加" +
    label +
    " 到 " +
    address +
    "（同范围规则按上游顺序叠加；未保存）",
    error: None,
  }
  { ..self, kind: MoSheet, sheet_state: refresh_formula_draft(next), }
}

///|
fn Model::sheet_clear_conditional_formats(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可清除条件格式的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(
        self,
        "条件格式快照失败",
        error.to_string(),
      )
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  workbook.clear_conditional_formats_range(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
  ) catch {
    error =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "清除条件格式失败",
          error: Some(error.to_string()),
        },
      }
  }
  let address = sheet_selection_address(state)
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已清除所选范围 " +
    address +
    " 覆盖的条件格式规则（其他范围保留；未保存）",
    error: None,
  }
  { ..self, kind: MoSheet, sheet_state: refresh_formula_draft(next), }
}

///|
fn Model::sheet_apply_cell_is(
  self : Model,
  operator : @xlsx_engine.MoConditionalOperator,
) -> Model {
  let first = Some(
    @string.parse_double(self.sheet_state.cf_threshold_draft.trim().to_owned()),
  ) catch {
    _ => None
  }
  let second = Some(
    @string.parse_double(self.sheet_state.cf_threshold2_draft.trim().to_owned()),
  ) catch {
    _ => None
  }
  let between = operator == @xlsx_engine.ConditionalBetween ||
    operator == @xlsx_engine.ConditionalNotBetween
  let values : Array[Double] = []
  match first {
    Some(value) => values.push(value)
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..self.sheet_state,
          status: "请输入有效的数值阈值",
          error: Some("cellIs threshold is not numeric"),
        },
      }
  }
  if between {
    match second {
      Some(value) => values.push(value)
      None =>
        return {
          ..self,
          kind: MoSheet,
          sheet_state: {
            ..self.sheet_state,
            status: "介于规则需要两个有效阈值",
            error: Some("cellIs upper threshold is not numeric"),
          },
        }
    }
  }
  let fill = if self.sheet_state.cf_fill_draft.trim() == "" {
    "FFC7CE"
  } else {
    self.sheet_state.cf_fill_draft.trim().to_owned()
  }
  let font = if self.sheet_state.cf_font_draft.trim() == "" {
    None
  } else {
    Some(self.sheet_state.cf_font_draft.trim().to_owned())
  }
  self.sheet_apply_conditional_format(
    @xlsx_engine.MoApplyCellIs(operator, values, fill, font),
    operator.label() + " 规则",
  )
}

///|
fn Model::sheet_apply_freeze(
  self : Model,
  frozen_rows : Int32,
  frozen_cols : Int32,
  top_left_cell : String,
  label : String,
) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可冻结窗格的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    error =>
      return invalid_sheet_state(
        self,
        "无法定位工作表",
        error.to_string(),
      )
  }
  let rows = @sheet_renderer.clamp_i32(
    frozen_rows,
    0,
    (sheet.row_count - 1).max(0),
  )
  let cols = @sheet_renderer.clamp_i32(
    frozen_cols,
    0,
    (sheet.col_count - 1).max(0),
  )
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "冻结快照失败", error.to_string())
  }
  if rows == 0 && cols == 0 {
    workbook.clear_freeze_panes(state.active_sheet) catch {
      error =>
        return {
          ..self,
          kind: MoSheet,
          sheet_state: {
            ..state,
            status: "取消冻结失败",
            error: Some(error.to_string()),
          },
        }
    }
  } else {
    workbook.set_freeze_panes(state.active_sheet, rows, cols, top_left_cell, "") catch {
      error =>
        return {
          ..self,
          kind: MoSheet,
          sheet_state: {
            ..state,
            status: "设置冻结失败",
            error: Some(error.to_string()),
          },
        }
    }
  }
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    selected_chart: None,
    status: if rows == 0 && cols == 0 {
      "已取消冻结窗格（未保存）"
    } else {
      label +
      "：冻结 " +
      rows.to_string() +
      " 行 / " +
      cols.to_string() +
      " 列（未保存）"
    },
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_add(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法新增工作表", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(
        self,
        "新增工作表快照失败",
        error.to_string(),
      )
  }
  let index = workbook.add_sheet_default() catch {
    error =>
      return invalid_sheet_state(
        self,
        "新增工作表失败",
        error.to_string(),
      )
  }
  let sheet = workbook.sheet_at(index) catch {
    error =>
      return invalid_sheet_state(
        self,
        "新增工作表失败",
        error.to_string(),
      )
  }
  let next : SheetState = {
    ..state,
    active_sheet: index,
    selected_row: 1,
    selected_col: 1,
    anchor_row: 1,
    anchor_col: 1,
    selected_chart: None,
    edit_open: false,
    edit_draft: "",
    number_format_open: false,
    rename_open: false,
    rename_draft: "",
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已新增工作表 " + sheet.name + "（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_delete(self : Model) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return invalid_sheet_state(
        self, "无法删除工作表", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  if workbook.sheet_count() <= 1 {
    return invalid_sheet_state(
      self, "不能删除最后一个工作表", "至少需要保留一个工作表",
    )
  }
  let target = @sheet_renderer.clamp_i32(
    state.active_sheet,
    0,
    workbook.sheet_count() - 1,
  )
  let removed = workbook.sheet_at(target) catch {
    error =>
      return invalid_sheet_state(
        self,
        "删除工作表失败",
        error.to_string(),
      )
  }
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(
        self,
        "删除工作表快照失败",
        error.to_string(),
      )
  }
  workbook.delete_sheet(target) catch {
    error =>
      return invalid_sheet_state(
        self,
        "删除工作表失败",
        error.to_string(),
      )
  }
  let max_sheet = (workbook.sheet_count() - 1).max(0)
  let active = @sheet_renderer.clamp_i32(
    workbook.active_sheet_index(),
    0,
    max_sheet,
  )
  let sheet = workbook.sheet_at(active) catch {
    error =>
      return invalid_sheet_state(
        self,
        "删除工作表失败",
        error.to_string(),
      )
  }
  let next : SheetState = {
    ..state,
    active_sheet: active,
    selected_row: 1,
    selected_col: 1,
    anchor_row: 1,
    anchor_col: 1,
    selected_chart: None,
    edit_open: false,
    edit_draft: "",
    number_format_open: false,
    rename_open: false,
    rename_draft: "",
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已删除工作表 " +
    removed.name +
    "，当前 " +
    sheet.name +
    "（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn start_sheet_rename_state(state : SheetState) -> SheetState {
  let committed = commit_formula_if_dirty(commit_cell_edit(state))
  let workbook = match committed.workbook {
    None =>
      return {
        ..committed,
        status: "没有可重命名的工作表",
        error: Some("workbook is not loaded"),
      }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(committed.active_sheet) catch {
    error =>
      return {
        ..committed,
        status: "无法定位工作表",
        error: Some(error.to_string()),
      }
  }
  {
    ..committed,
    anchor_row: committed.selected_row,
    anchor_col: committed.selected_col,
    edit_open: false,
    edit_draft: "",
    rename_open: true,
    rename_draft: sheet.name,
    status: "正在重命名工作表 " + sheet.name,
    error: None,
  }
}

///|
fn commit_sheet_rename(state : SheetState) -> SheetState {
  if !state.rename_open {
    return state
  }
  let workbook = match state.workbook {
    None =>
      return {
        ..state,
        status: "没有可重命名的工作表",
        error: Some("workbook is not loaded"),
      }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    error =>
      return {
        ..state,
        status: "无法定位工作表",
        error: Some(error.to_string()),
      }
  }
  let new_name = state.rename_draft.trim().to_owned()
  if new_name == sheet.name {
    return {
      ..state,
      rename_open: false,
      rename_draft: "",
      status: "工作表名未变化",
      error: None,
    }
  }
  let snapshot = workbook.save() catch {
    error =>
      return {
        ..state,
        status: "重命名快照失败",
        error: Some(error.to_string()),
      }
  }
  workbook.rename_sheet(state.active_sheet, new_name) catch {
    error =>
      return {
        ..state,
        status: "重命名工作表失败",
        error: Some(error.to_string()),
      }
  }
  {
    ..state,
    dirty: true,
    rename_open: false,
    rename_draft: "",
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已重命名工作表 " +
    sheet.name +
    " → " +
    new_name +
    "（未保存）",
    error: None,
  }
}

///|
fn sheet_clamp_row_pt(value : Double) -> Double {
  value.clamp(min=12.0, max=375.0)
}

///|
fn sheet_clamp_col_chars(value : Double) -> Double {
  value.clamp(min=2.5, max=62.5)
}

///|
fn Model::sheet_set_row_height(
  self : Model,
  row : Int32,
  height_pt : Double,
) -> Model {
  let state = self.sheet_state
  let workbook = match state.workbook {
    None => return { ..self, kind: MoSheet, sheet_state: state, }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    _ => return { ..self, kind: MoSheet, sheet_state: state, }
  }
  if row < 1 || row > sheet.row_count {
    return { ..self, kind: MoSheet, sheet_state: state, }
  }
  let height_pt = sheet_clamp_row_pt(height_pt)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "行高快照失败", error.to_string())
  }
  workbook.set_row_height(state.active_sheet, row, height_pt) catch {
    error =>
      return invalid_sheet_state(self, "行高修改失败", error.to_string())
  }
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "第 \{row.to_string()} 行行高 " +
    height_pt.to_string() +
    " pt（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::sheet_set_col_width(
  self : Model,
  col : Int32,
  width_chars : Double,
) -> Model {
  let state = self.sheet_state
  let workbook = match state.workbook {
    None => return { ..self, kind: MoSheet, sheet_state: state, }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    _ => return { ..self, kind: MoSheet, sheet_state: state, }
  }
  if col < 1 || col > sheet.col_count {
    return { ..self, kind: MoSheet, sheet_state: state, }
  }
  let width_chars = sheet_clamp_col_chars(width_chars)
  let snapshot = workbook.save() catch {
    error =>
      return invalid_sheet_state(self, "列宽快照失败", error.to_string())
  }
  workbook.set_col_width(state.active_sheet, col, width_chars) catch {
    error =>
      return invalid_sheet_state(self, "列宽修改失败", error.to_string())
  }
  let next : SheetState = {
    ..state,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "第 \{col.to_string()} 列列宽 " +
    width_chars.to_string() +
    " 字符（未保存）",
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn ensure_selection_visible(state : SheetState) -> SheetState {
  match state.workbook {
    None => state
    Some(workbook) => {
      let sheet = workbook.sheet_at(state.active_sheet) catch {
        _ => return state
      }
      let viewport = @sheet_renderer.GridViewport::new(
        state.grid_width,
        state.grid_height,
        scroll_x=state.scroll_x,
        scroll_y=state.scroll_y,
        zoom=state.zoom,
      )
      let metrics = @sheet_renderer.SheetMetrics::new(sheet, state.zoom)
      let (scroll_x, scroll_y) = @sheet_renderer.ensure_visible_frozen(
        metrics,
        viewport,
        sheet,
        state.selected_row,
        state.selected_col,
      )
      { ..state, scroll_x, scroll_y, }
    }
  }
}

///|
fn sheet_range_status(
  anchor_row : Int32,
  anchor_col : Int32,
  active_row : Int32,
  active_col : Int32,
) -> String {
  let (first_row, first_col, last_row, last_col) = @sheet_renderer.range_bounds(
    anchor_row, anchor_col, active_row, active_col,
  )
  let address = @sheet_renderer.range_address(
    first_row, first_col, last_row, last_col,
  )
  if first_row == last_row && first_col == last_col {
    "已选择单元格 " + address
  } else {
    "已选择范围 " +
    address +
    " · " +
    @sheet_renderer.range_size_label(first_row, first_col, last_row, last_col)
  }
}

///|
fn select_sheet_state_target(
  state : SheetState,
  row : Int32,
  col : Int32,
  extend_range : Bool,
) -> SheetState {
  let committed = commit_formula_if_dirty(commit_cell_edit(state))
  let workbook = match committed.workbook {
    None =>
      return {
        ..committed,
        status: "没有可选择的 XLSX 文档",
        error: Some("workbook is not loaded"),
      }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(committed.active_sheet) catch {
    error =>
      return {
        ..committed,
        status: "无法定位工作表",
        error: Some(error.to_string()),
      }
  }
  let clamped_row = @sheet_renderer.clamp_i32(row, 1, sheet.row_count)
  let clamped_col = @sheet_renderer.clamp_i32(col, 1, sheet.col_count)
  let clamped_row = sheet_m5_visible_row(
    committed.m5,
    clamped_row,
    sheet.row_count,
    1,
  )
  let merged = sheet.merge_at(clamped_row, clamped_col)
  let anchor_row = if extend_range {
    @sheet_renderer.clamp_i32(committed.anchor_row, 1, sheet.row_count)
  } else {
    match merged {
      Some(range) => range.end_row
      None => clamped_row
    }
  }
  let anchor_col = if extend_range {
    @sheet_renderer.clamp_i32(committed.anchor_col, 1, sheet.col_count)
  } else {
    match merged {
      Some(range) => range.end_col
      None => clamped_col
    }
  }
  let selected_row = match merged {
    Some(range) => range.start_row
    None => clamped_row
  }
  let selected_col = match merged {
    Some(range) => range.start_col
    None => clamped_col
  }
  let next : SheetState = {
    ..committed,
    anchor_row,
    anchor_col,
    selected_row,
    selected_col,
    selected_chart: None,
    edit_open: false,
    edit_draft: "",
    status: sheet_range_status(
      anchor_row, anchor_col, selected_row, selected_col,
    ),
    error: None,
  }
  refresh_m4_panel_drafts(refresh_formula_draft(ensure_selection_visible(next)))
}

///|
fn select_sheet_state_cell(
  state : SheetState,
  row : Int32,
  col : Int32,
) -> SheetState {
  select_sheet_state_target(state, row, col, false)
}

///|
fn move_sheet_selection(
  state : SheetState,
  delta_row : Int32,
  delta_col : Int32,
  extend_range : Bool,
) -> SheetState {
  let workbook = match state.workbook {
    None => return state
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch { _ => return state }
  let address : @xlsx_engine.MoCellAddress = {
    row: state.selected_row,
    col: state.selected_col,
  }
  let moved = @sheet_renderer.move_address(
    address,
    delta_row,
    delta_col,
    sheet.row_count,
    sheet.col_count,
  )
  let direction = if delta_row < 0 { -1 } else if delta_row > 0 { 1 } else { 1 }
  let visible_row = sheet_m5_visible_row(
    state.m5,
    moved.row,
    sheet.row_count,
    direction,
  )
  select_sheet_state_target(state, visible_row, moved.col, extend_range)
}

///|
fn clear_sheet_selection(state : SheetState) -> SheetState {
  let state = commit_formula_if_dirty(commit_cell_edit(state))
  let workbook = match state.workbook {
    None =>
      return {
        ..state,
        status: "没有可编辑的 XLSX 文档",
        error: Some("workbook is not loaded"),
      }
    Some(workbook) => workbook
  }
  let snapshot = workbook.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(state)
  workbook.clear_range(
    state.active_sheet,
    first_row,
    first_col,
    last_row,
    last_col,
  ) catch {
    error =>
      return {
        ..state,
        status: "清空范围失败",
        error: Some(error.to_string()),
      }
  }
  let address = @sheet_renderer.range_address(
    first_row, first_col, last_row, last_col,
  )
  let next : SheetState = {
    ..state,
    dirty: true,
    edit_open: false,
    edit_draft: "",
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已清空 " + address + "（未保存）",
    error: None,
  }
  refresh_formula_draft(ensure_selection_visible(next))
}

///|
fn apply_cell_edit(
  state : SheetState,
  text : String,
  status : String,
) -> SheetState {
  let workbook = match state.workbook {
    None =>
      return {
        ..state,
        status: "没有可编辑的 XLSX 文档",
        error: Some("workbook is not loaded"),
      }
    Some(workbook) => workbook
  }
  let validation = selected_sheet_validation(state)
  let snapshot = workbook.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  workbook.set_cell(
    state.active_sheet,
    state.selected_row,
    state.selected_col,
    text,
  ) catch {
    error =>
      return {
        ..state,
        status: "单元格修改失败",
        error: Some(error.to_string()),
      }
  }
  let accepted = match validation {
    None => true
    Some(rule) => {
      let display = match
        workbook.cell_at(
          state.active_sheet,
          state.selected_row,
          state.selected_col,
        ) {
        Some(cell) => cell.formatted_display
        None => ""
      }
      rule.accepts(display)
    }
  }
  if !accepted {
    let restored = @xlsx_engine.MoWorkbook::load(snapshot) catch {
      error =>
        return {
          ..state,
          edit_open: true,
          edit_draft: text,
          status: "值不在列表中，且恢复原单元格失败",
          error: Some(error.to_string()),
        }
    }
    let allowed = match validation {
      Some(rule) => rule.items.join(" / ")
      None => ""
    }
    let message = if text == "" {
      "该单元格不允许空值；值必须在列表中（" + allowed + "）"
    } else {
      "值必须在列表中（" + allowed + "）"
    }
    let restored_state : SheetState = {
      ..state,
      workbook: Some(restored),
      edit_open: true,
      edit_draft: text,
      status: message + " · 草稿已保留",
      error: Some(message),
    }
    return refresh_m4_panel_drafts(refresh_formula_draft(restored_state))
  }
  let next = {
    ..state,
    dirty: true,
    edit_open: false,
    edit_draft: "",
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status,
    error: None,
    m5: sheet_m5_after_workbook_change(state.m5),
  }
  refresh_m4_panel_drafts(refresh_formula_draft(next))
}

///|
fn commit_cell_edit(state : SheetState) -> SheetState {
  if !state.edit_open {
    return state
  }
  apply_cell_edit(state, state.edit_draft, "单元格已修改（未保存）")
}

///|
fn commit_formula_edit(state : SheetState) -> SheetState {
  if state.formula_draft == cell_edit_text(state) {
    state
  } else {
    apply_cell_edit(
      state,
      state.formula_draft,
      "公式栏已提交（未保存）",
    )
  }
}

///|
fn commit_formula_if_dirty(state : SheetState) -> SheetState {
  commit_formula_edit(state)
}

///|
fn start_cell_edit_state(state : SheetState, initial : String) -> SheetState {
  let state = commit_formula_if_dirty(state)
  match state.workbook {
    None =>
      {
        ..state,
        status: "没有可编辑的 XLSX 文档",
        error: Some("workbook is not loaded"),
      }
    Some(workbook) => {
      let sheet = workbook.sheet_at(state.active_sheet) catch {
        error =>
          return {
            ..state,
            status: "无法定位工作表",
            error: Some(error.to_string()),
          }
      }
      if sheet.cell_is_covered(state.selected_row, state.selected_col) {
        return {
          ..state,
          status: "covered cell 只读；请编辑合并区域左上角 origin",
          error: Some("merged covered cell is read-only"),
        }
      }
      match sheet.merge_at(state.selected_row, state.selected_col) {
        Some(merged) if merged.is_read_only() =>
          return {
            ..state,
            status: "该合并范围包含不支持的重叠/嵌套结构，当前只读",
            error: Some(
              match merged.diagnostic {
                Some(message) => message
                None => "unsupported merge diagnostic"
              },
            ),
          }
        _ => ()
      }
      let draft = if initial == "" { cell_edit_text(state) } else { initial }
      {
        ..state,
        anchor_row: state.selected_row,
        anchor_col: state.selected_col,
        edit_open: true,
        edit_draft: draft,
        status: "正在编辑单元格 " +
        @xlsx_engine.MoCellAddress::new(state.selected_row, state.selected_col).ref_name(),
        error: None,
      }
    }
  }
}

///|
fn Model::select_sheet(self : Model, index : Int32) -> Model {
  let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
  let workbook = match state.workbook {
    None =>
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          status: "没有可选择的 XLSX 文档",
          error: Some("workbook is not loaded"),
        },
      }
    Some(workbook) => workbook
  }
  if index < 0 || index >= workbook.sheet_count() {
    return invalid_sheet_state(
      self, "工作表索引超出范围", "sheet index out of range",
    )
  }
  let sheet = workbook.sheet_at(index) catch {
    error =>
      return invalid_sheet_state(
        self,
        "工作表索引超出范围",
        error.to_string(),
      )
  }
  workbook.set_active_sheet(index) catch {
    error =>
      return invalid_sheet_state(
        self,
        "切换工作表失败",
        error.to_string(),
      )
  }
  let row = @sheet_renderer.clamp_i32(state.selected_row, 1, sheet.row_count)
  let col = @sheet_renderer.clamp_i32(state.selected_col, 1, sheet.col_count)
  let next = {
    ..state,
    active_sheet: index,
    selected_row: row,
    selected_col: col,
    anchor_row: row,
    anchor_col: col,
    selected_chart: None,
    edit_open: false,
    edit_draft: "",
    drag_select: false,
    resize: None,
    resize_hover: None,
    m5: sheet_m5_after_workbook_change(state.m5),
    status: "已切换到工作表 " + sheet.name,
    error: None,
  }
  {
    ..self,
    kind: MoSheet,
    sheet_state: refresh_m4_panel_drafts(
      refresh_formula_draft(ensure_selection_visible(next)),
    ),
  }
}

///|
fn Model::select_sheet_cell(self : Model, row : Int32, col : Int32) -> Model {
  let state = commit_cell_edit(self.sheet_state)
  {
    ..self,
    kind: MoSheet,
    sheet_state: select_sheet_state_cell(state, row, col),
  }
}

///|
fn invalid_sheet_state(model : Model, status : String, error : String) -> Model {
  {
    ..model,
    kind: MoSheet,
    sheet_state: { ..model.sheet_state, status, error: Some(error), },
  }
}

///|
fn sheet_drag_hit(
  metrics : @sheet_renderer.SheetMetrics,
  viewport : @sheet_renderer.GridViewport,
  sheet : @xlsx_engine.MoSheet,
  x : Double,
  y : Double,
) -> @xlsx_engine.MoCellAddress {
  match @sheet_renderer.hit_test_cell_frozen(metrics, viewport, sheet, x, y) {
    Some(address) => return address
    None => ()
  }
  let offset_x = (x - @sheet_renderer.header_width_px + viewport.scroll_x).max(
    0.0,
  )
  let offset_y = (y - @sheet_renderer.header_height_px + viewport.scroll_y).max(
    0.0,
  )
  { row: metrics.row_at(offset_y), col: metrics.col_at(offset_x), }
}

///|
fn sheet_resize_status(
  hit : @sheet_renderer.SheetResizeHit,
  size : Double,
) -> String {
  match hit.kind {
    SheetRowResize =>
      "第 " + hit.index.to_string() + " 行行高 " + size.to_string() + " pt"
    SheetColResize =>
      "第 " +
      hit.index.to_string() +
      " 列列宽 " +
      size.to_string() +
      " 字符"
  }
}

///|
fn Model::sheet_pointer(self : Model, input : SheetPointerInput) -> Model {
  let mut state = {
    ..self.sheet_state,
    grid_width: input.width.max(1.0),
    grid_height: input.height.max(1.0),
  }
  let workbook = match state.workbook {
    None => return { ..self, kind: MoSheet, sheet_state: state, }
    Some(workbook) => workbook
  }
  let sheet = workbook.sheet_at(state.active_sheet) catch {
    _ => return { ..self, kind: MoSheet, sheet_state: state, }
  }
  let metrics = @sheet_renderer.SheetMetrics::new(sheet, state.zoom)
  if input.wheel_x != 0.0 || input.wheel_y != 0.0 {
    if input.control {
      let step = if input.wheel_y > 0.0 { 0.1 } else { -0.1 }
      let zoom = @sheet_renderer.clamp_zoom(state.zoom + step)
      let viewport = @sheet_renderer.GridViewport::new(
        state.grid_width,
        state.grid_height,
        scroll_x=state.scroll_x,
        scroll_y=state.scroll_y,
        zoom~,
      )
      let next_metrics = @sheet_renderer.SheetMetrics::new(sheet, zoom)
      let (scroll_x, scroll_y) = @sheet_renderer.clamp_scroll_frozen(
        next_metrics, viewport, sheet,
      )
      state = {
        ..state,
        zoom,
        scroll_x,
        scroll_y,
        status: "缩放 " + (zoom * 100.0).to_int().to_string() + "%",
        error: None,
      }
      return {
        ..self,
        kind: MoSheet,
        sheet_state: ensure_selection_visible(state),
      }
    }
    let delta_x = if input.shift { input.wheel_y } else { input.wheel_x }
    let delta_y = if input.shift { 0.0 } else { input.wheel_y }
    let viewport = @sheet_renderer.GridViewport::new(
      state.grid_width,
      state.grid_height,
      scroll_x=(state.scroll_x - delta_x * 48.0).max(0.0),
      scroll_y=(state.scroll_y - delta_y * 48.0).max(0.0),
      zoom=state.zoom,
    )
    let (scroll_x, scroll_y) = @sheet_renderer.clamp_scroll_frozen(
      metrics, viewport, sheet,
    )
    state = { ..state, scroll_x, scroll_y, }
    return { ..self, kind: MoSheet, sheet_state: state, }
  }
  match input.phase {
    @core.Down => {
      let viewport = @sheet_renderer.GridViewport::new(
        state.grid_width,
        state.grid_height,
        scroll_x=state.scroll_x,
        scroll_y=state.scroll_y,
        zoom=state.zoom,
      )
      let committed = commit_formula_if_dirty(commit_cell_edit(state))
      let resize = @sheet_renderer.resize_hit_test(
        metrics,
        viewport,
        input.x,
        input.y,
      )
      match resize {
        Some(hit) => {
          let snapshot = workbook.save() catch {
            error =>
              return invalid_sheet_state(
                self,
                "尺寸快照失败",
                error.to_string(),
              )
          }
          let start_size = match hit.kind {
            SheetRowResize => sheet.row_height(hit.index)
            SheetColResize => sheet.col_width(hit.index)
          }
          let next : SheetState = {
            ..committed,
            drag_select: false,
            resize: Some({
              hit,
              start_x: input.x,
              start_y: input.y,
              start_size,
              current_size: start_size,
              snapshot,
              changed: false,
            }),
            resize_hover: Some(hit),
            status: sheet_resize_status(hit, start_size) + " · 拖动以调整",
            error: None,
          }
          { ..self, kind: MoSheet, sheet_state: next, }
        }
        None => {
          match
            @sheet_renderer.hit_test_chart(
              metrics,
              viewport,
              sheet,
              input.x,
              input.y,
            ) {
            Some(index) => {
              let chart = sheet.charts[index]
              return {
                ..self,
                kind: MoSheet,
                sheet_state: {
                  ..committed,
                  selected_chart: Some(index),
                  drag_select: false,
                  resize: None,
                  resize_hover: None,
                  edit_open: false,
                  edit_draft: "",
                  status: "已选择图表 " +
                  (index + 1).to_string() +
                  " · " +
                  chart.kind.label() +
                  " · 锚点 " +
                  chart.anchor_ref(),
                  error: None,
                },
              }
            }
            None => ()
          }
          let hit = @sheet_renderer.hit_test_cell_frozen(
            metrics,
            viewport,
            sheet,
            input.x,
            input.y,
          )
          let next = match hit {
            Some(address) =>
              select_sheet_state_target(
                committed,
                address.row,
                address.col,
                input.shift,
              )
            None => committed
          }
          {
            ..self,
            kind: MoSheet,
            sheet_state: {
              ..next,
              drag_select: hit is Some(_),
              resize: None,
              resize_hover: None,
            },
          }
        }
      }
    }
    @core.Move => {
      let viewport = @sheet_renderer.GridViewport::new(
        state.grid_width,
        state.grid_height,
        scroll_x=state.scroll_x,
        scroll_y=state.scroll_y,
        zoom=state.zoom,
      )
      match state.resize {
        Some(resize_state) => {
          let delta = match resize_state.hit.kind {
            SheetRowResize => input.y - resize_state.start_y
            SheetColResize => input.x - resize_state.start_x
          }
          let raw = match resize_state.hit.kind {
            SheetRowResize =>
              resize_state.start_size + delta * 0.75 / state.zoom
            SheetColResize =>
              resize_state.start_size + delta / (8.0 * state.zoom)
          }
          let size = match resize_state.hit.kind {
            SheetRowResize => sheet_clamp_row_pt(raw)
            SheetColResize => sheet_clamp_col_chars(raw)
          }
          match resize_state.hit.kind {
            SheetRowResize =>
              workbook.set_row_height(
                state.active_sheet,
                resize_state.hit.index,
                size,
              ) catch {
                error =>
                  return invalid_sheet_state(
                    self,
                    "行高修改失败",
                    error.to_string(),
                  )
              }
            SheetColResize =>
              workbook.set_col_width(
                state.active_sheet,
                resize_state.hit.index,
                size,
              ) catch {
                error =>
                  return invalid_sheet_state(
                    self,
                    "列宽修改失败",
                    error.to_string(),
                  )
              }
          }
          let change = size - resize_state.start_size
          let changed = if change < 0.0 {
            -change > 0.01
          } else {
            change > 0.01
          }
          state = {
            ..state,
            resize: Some({ ..resize_state, current_size: size, changed, }),
            resize_hover: Some(resize_state.hit),
            dirty: state.dirty || changed,
            status: sheet_resize_status(resize_state.hit, size) +
            "（拖动中）",
            error: None,
          }
          { ..self, kind: MoSheet, sheet_state: state, }
        }
        None =>
          if state.drag_select {
            let hit = sheet_drag_hit(metrics, viewport, sheet, input.x, input.y)
            let next = select_sheet_state_target(state, hit.row, hit.col, true)
            {
              ..self,
              kind: MoSheet,
              sheet_state: { ..next, drag_select: true, resize_hover: None, },
            }
          } else {
            let hover = @sheet_renderer.resize_hit_test(
              metrics,
              viewport,
              input.x,
              input.y,
            )
            {
              ..self,
              kind: MoSheet,
              sheet_state: { ..state, resize_hover: hover, },
            }
          }
      }
    }
    @core.Up | @core.Cancel | @core.Exit =>
      match state.resize {
        Some(resize_state) =>
          if resize_state.changed {
            {
              ..self,
              kind: MoSheet,
              sheet_state: {
                ..state,
                resize: None,
                resize_hover: Some(resize_state.hit),
                dirty: true,
                undo: push_bounded(state.undo, resize_state.snapshot),
                redo: [],
                status: sheet_resize_status(
                  resize_state.hit,
                  resize_state.current_size,
                ) +
                "（未保存）",
                error: None,
              },
            }
          } else {
            {
              ..self,
              kind: MoSheet,
              sheet_state: {
                ..state,
                resize: None,
                resize_hover: Some(resize_state.hit),
                drag_select: false,
                status: "尺寸未改变",
                error: None,
              },
            }
          }
        None =>
          {
            ..self,
            kind: MoSheet,
            sheet_state: {
              ..state,
              drag_select: false,
              resize: None,
              resize_hover: None,
            },
          }
      }
  }
}

///|
fn Model::sheet_scroll(
  self : Model,
  delta_x : Double,
  delta_y : Double,
) -> Model {
  let mut state = { ..self.sheet_state, }
  match state.workbook {
    None => ()
    Some(workbook) => {
      let sheet = workbook.sheet_at(state.active_sheet) catch {
        _ => return { ..self, kind: MoSheet, sheet_state: state, }
      }
      let viewport = @sheet_renderer.GridViewport::new(
        state.grid_width,
        state.grid_height,
        scroll_x=(state.scroll_x + delta_x).max(0.0),
        scroll_y=(state.scroll_y + delta_y).max(0.0),
        zoom=state.zoom,
      )
      let (scroll_x, scroll_y) = @sheet_renderer.clamp_scroll_frozen(
        @sheet_renderer.SheetMetrics::new(sheet, state.zoom),
        viewport,
        sheet,
      )
      state = { ..state, scroll_x, scroll_y, }
    }
  }
  { ..self, kind: MoSheet, sheet_state: state, }
}

///|
fn Model::sheet_zoom_by(self : Model, delta : Double) -> Model {
  let state = {
    ..self.sheet_state,
    zoom: @sheet_renderer.clamp_zoom(self.sheet_state.zoom + delta),
    status: "缩放 " +
    (@sheet_renderer.clamp_zoom(self.sheet_state.zoom + delta) * 100.0)
    .to_int()
    .to_string() +
    "%",
    error: None,
  }
  { ..self, kind: MoSheet, sheet_state: ensure_selection_visible(state), }
}

///|
fn Model::sheet_keyboard(self : Model, key : CanvasKeyInput) -> Model {
  if !key.pressed {
    return self
  }
  let command = key.control || key.meta
  let state = self.sheet_state
  if command && (key.key == "z" || key.key == "Z") {
    return if key.shift { self.redo_sheet() } else { self.undo_sheet() }
  }
  if command && (key.key == "y" || key.key == "Y") {
    return self.redo_sheet()
  }
  if command && (key.key == "f" || key.key == "F") {
    return self.sheet_m5_toggle_find_panel(true)
  }
  if state.edit_open {
    if key.key == "Escape" {
      return {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..state,
          edit_open: false,
          edit_draft: "",
          status: "已取消单元格编辑",
          error: None,
        },
      }
    }
    if key.key == "Enter" || key.key == "Tab" {
      return { ..self, kind: MoSheet, sheet_state: commit_cell_edit(state), }
    }
    return self
  }
  let state = commit_formula_if_dirty(state)
  let lower_key = key.key.to_lower()
  if command && lower_key == "c" {
    return { ..self, kind: MoSheet, sheet_state: state, }.sheet_copy_or_cut(
      false,
    )
  }
  if command && lower_key == "x" {
    return { ..self, kind: MoSheet, sheet_state: state, }.sheet_copy_or_cut(
      true,
    )
  }
  if command && lower_key == "v" {
    return { ..self, kind: MoSheet, sheet_state: state, }.sheet_paste()
  }
  match key.key {
    "ArrowLeft" | "ArrowRight" | "ArrowUp" | "ArrowDown" => {
      let (dr, dc) = match key.key {
        "ArrowLeft" => (0, -1)
        "ArrowRight" => (0, 1)
        "ArrowUp" => (-1, 0)
        _ => (1, 0)
      }
      {
        ..self,
        kind: MoSheet,
        sheet_state: move_sheet_selection(state, dr, dc, key.shift),
      }
    }
    "Enter" | "F2" =>
      { ..self, kind: MoSheet, sheet_state: start_cell_edit_state(state, ""), }
    "Delete" | "Backspace" =>
      {
        ..self,
        kind: MoSheet,
        sheet_state: {
          let (first_row, first_col, last_row, last_col) = sheet_selection_bounds(
            state,
          )
          if first_row == last_row && first_col == last_col {
            apply_cell_edit(state, "", "已清空单元格（未保存）")
          } else {
            clear_sheet_selection(state)
          }
        },
      }
    "Escape" =>
      {
        ..self,
        kind: MoSheet,
        sheet_state: select_sheet_state_cell(
          state,
          state.selected_row,
          state.selected_col,
        ),
      }
    _ =>
      if !command && !key.alt && key.key.length() == 1 && key.key != " " {
        {
          ..self,
          kind: MoSheet,
          sheet_state: start_cell_edit_state(state, key.key),
        }
      } else {
        self
      }
  }
}

///|
fn Model::undo_sheet(self : Model) -> Model {
  let stack = self.sheet_state.undo.copy()
  match stack.pop() {
    None =>
      {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..self.sheet_state,
          status: "没有可撤销的操作",
          error: None,
        },
      }
    Some(snapshot) => {
      let restored = @xlsx_engine.MoWorkbook::load(snapshot) catch {
        error =>
          return invalid_sheet_state(self, "撤销失败", error.to_string())
      }
      let current = match self.sheet_state.workbook {
        Some(workbook) =>
          workbook.save() catch {
            error =>
              return invalid_sheet_state(
                self,
                "撤销失败",
                error.to_string(),
              )
          }
        None => FixedArray::make(0, b'\x00')
      }
      let max_sheet = (restored.sheet_count() - 1).max(0)
      let active = @sheet_renderer.clamp_i32(
        restored.active_sheet_index(),
        0,
        max_sheet,
      )
      let sheet = restored.sheet_at(active) catch {
        _ =>
          restored.sheet_at(0) catch {
            error =>
              return invalid_sheet_state(
                self,
                "撤销失败",
                error.to_string(),
              )
          }
      }
      let row = @sheet_renderer.clamp_i32(
        self.sheet_state.selected_row,
        1,
        sheet.row_count,
      )
      let col = @sheet_renderer.clamp_i32(
        self.sheet_state.selected_col,
        1,
        sheet.col_count,
      )
      let next : SheetState = {
        ..self.sheet_state,
        workbook: Some(restored),
        active_sheet: active,
        selected_row: row,
        selected_col: col,
        anchor_row: row,
        anchor_col: col,
        selected_chart: None,
        dirty: true,
        edit_open: false,
        edit_draft: "",
        undo: stack,
        redo: push_bounded(self.sheet_state.redo, current),
        status: "已撤销（未保存）",
        error: None,
        m5: sheet_m5_after_workbook_change(self.sheet_state.m5),
      }
      {
        ..self,
        kind: MoSheet,
        sheet_state: refresh_m4_panel_drafts(
          refresh_formula_draft(ensure_selection_visible(next)),
        ),
      }
    }
  }
}

///|
fn Model::redo_sheet(self : Model) -> Model {
  let stack = self.sheet_state.redo.copy()
  match stack.pop() {
    None =>
      {
        ..self,
        kind: MoSheet,
        sheet_state: {
          ..self.sheet_state,
          status: "没有可重做的操作",
          error: None,
        },
      }
    Some(snapshot) => {
      let restored = @xlsx_engine.MoWorkbook::load(snapshot) catch {
        error =>
          return invalid_sheet_state(self, "重做失败", error.to_string())
      }
      let current = match self.sheet_state.workbook {
        Some(workbook) =>
          workbook.save() catch {
            error =>
              return invalid_sheet_state(
                self,
                "重做失败",
                error.to_string(),
              )
          }
        None => FixedArray::make(0, b'\x00')
      }
      let max_sheet = (restored.sheet_count() - 1).max(0)
      let active = @sheet_renderer.clamp_i32(
        restored.active_sheet_index(),
        0,
        max_sheet,
      )
      let sheet = restored.sheet_at(active) catch {
        _ =>
          restored.sheet_at(0) catch {
            error =>
              return invalid_sheet_state(
                self,
                "重做失败",
                error.to_string(),
              )
          }
      }
      let row = @sheet_renderer.clamp_i32(
        self.sheet_state.selected_row,
        1,
        sheet.row_count,
      )
      let col = @sheet_renderer.clamp_i32(
        self.sheet_state.selected_col,
        1,
        sheet.col_count,
      )
      let next : SheetState = {
        ..self.sheet_state,
        workbook: Some(restored),
        active_sheet: active,
        selected_row: row,
        selected_col: col,
        anchor_row: row,
        anchor_col: col,
        selected_chart: None,
        dirty: true,
        edit_open: false,
        edit_draft: "",
        undo: push_bounded(self.sheet_state.undo, current),
        redo: stack,
        status: "已重做（未保存）",
        error: None,
        m5: sheet_m5_after_workbook_change(self.sheet_state.m5),
      }
      {
        ..self,
        kind: MoSheet,
        sheet_state: refresh_m4_panel_drafts(
          refresh_formula_draft(ensure_selection_visible(next)),
        ),
      }
    }
  }
}

///|
fn invalid_write_state(model : Model, status : String, error : String) -> Model {
  {
    ..model,
    kind: MoWrite,
    write_state: { ..model.write_state, status, error: Some(error), },
  }
}

///|
fn write_clamp_page(doc : @docx_engine.MoDoc, page_index : Int32) -> Int32 {
  if doc.page_count() == 0 {
    0
  } else if page_index < 0 {
    0
  } else if page_index >= doc.page_count() {
    doc.page_count() - 1
  } else {
    page_index
  }
}

///|
fn write_selected_text(
  doc : @docx_engine.MoDoc,
  selected_paragraph : Int32?,
  selected_run : Int32?,
) -> String {
  let paragraph_index = match selected_paragraph {
    Some(index) => index
    None => return ""
  }
  let run_index = match selected_run {
    Some(index) => index
    None => return ""
  }
  match doc.paragraph_at(paragraph_index) {
    Some(paragraph) =>
      match paragraph.run_at(run_index) {
        Some(run) => run.text
        None => ""
      }
    None => ""
  }
}

///|
fn write_selected_run_index(
  doc : @docx_engine.MoDoc,
  paragraph_index : Int32,
  preferred : Int32?,
) -> Int32? {
  match doc.paragraph_at(paragraph_index) {
    Some(paragraph) => {
      let candidate = match preferred {
        Some(index) => index
        None => 0
      }
      if candidate >= 0 && candidate < paragraph.runs.length() {
        Some(candidate)
      } else if paragraph.runs.length() > 0 {
        Some(0)
      } else {
        None
      }
    }
    None => None
  }
}

///|
fn commit_write_edit_state(state : WriteState) -> WriteState {
  if !state.edit_open {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let selected = match state.selected_paragraph {
    None =>
      return {
        ..state,
        status: "没有可编辑的段落",
        error: Some("select a paragraph before editing"),
      }
    Some(index) => index
  }
  let paragraph = match doc.paragraph_at(selected) {
    Some(paragraph) => paragraph
    None =>
      return {
        ..state,
        status: "段落索引超出范围",
        error: Some("paragraph index \{selected} is out of range"),
      }
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    return {
      ..state,
      status: "该段落暂不支持编辑",
      error: Some(paragraph.address + "： " + reason),
    }
  }
  let run_index = match state.selected_run {
    Some(index) => index
    None =>
      return {
        ..state,
        status: "请先选择一个 run",
        error: Some("select a run before editing its text"),
      }
  }
  let run = match paragraph.run_at(run_index) {
    Some(run) => run
    None =>
      return {
        ..state,
        status: "run 索引超出范围",
        error: Some(
          paragraph.address + " run index \{run_index} is out of range",
        ),
      }
  }
  if state.edit_draft == run.text {
    return {
      ..state,
      edit_open: false,
      edit_draft: run.text,
      status: "run 文本未改变",
      error: None,
    }
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let edited = doc.replace_run_text(selected, run_index, state.edit_draft) catch {
    error =>
      return {
        ..state,
        status: "run 文本修改失败",
        error: Some(error.to_string()),
      }
  }
  let selected_paragraph = if selected < edited.paragraph_count() {
    Some(selected)
  } else {
    None
  }
  let selected_run = match selected_paragraph {
    Some(index) => write_selected_run_index(edited, index, Some(run_index))
    None => None
  }
  let page_index = match selected_paragraph {
    Some(index) =>
      match edited.page_for_paragraph(index) {
        Some(page) => page
        None => write_clamp_page(edited, state.page_index)
      }
    None => write_clamp_page(edited, state.page_index)
  }
  {
    ..state,
    doc: Some(edited),
    page_index,
    selected_paragraph,
    selected_run,
    dirty: true,
    edit_open: false,
    edit_draft: write_selected_text(edited, selected_paragraph, selected_run),
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "run " + run.address + " 已修改（未保存）",
    error: None,
  }
}

///|
fn start_write_edit_state(state : WriteState) -> WriteState {
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let index = match state.selected_paragraph {
    None =>
      return {
        ..state,
        status: "请先选择一个段落",
        error: Some("select a paragraph before editing"),
      }
    Some(index) => index
  }
  let paragraph = match doc.paragraph_at(index) {
    None =>
      return {
        ..state,
        status: "段落索引超出范围",
        error: Some("paragraph index \{index} is out of range"),
      }
    Some(paragraph) => paragraph
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    return {
      ..state,
      status: "该段落暂不支持编辑",
      error: Some(paragraph.address + "： " + reason),
    }
  }
  let run_index = match state.selected_run {
    Some(index) => index
    None =>
      return {
        ..state,
        status: "请先选择一个 run",
        error: Some("select a run before editing its text"),
      }
  }
  let run = match paragraph.run_at(run_index) {
    Some(run) => run
    None =>
      return {
        ..state,
        status: "run 索引超出范围",
        error: Some(
          paragraph.address + " run index \{run_index} is out of range",
        ),
      }
  }
  let page_index = match doc.page_for_paragraph(index) {
    Some(page) => page
    None => state.page_index
  }
  {
    ..state,
    page_index,
    edit_open: true,
    edit_draft: run.text,
    status: "正在编辑 run " + run.address,
    error: None,
  }
}

///|
fn cancel_write_edit_state(state : WriteState) -> WriteState {
  let draft = match state.doc {
    Some(doc) =>
      write_selected_text(doc, state.selected_paragraph, state.selected_run)
    None => ""
  }
  {
    ..state,
    edit_open: false,
    edit_draft: draft,
    status: "已取消 run 文本编辑",
    error: None,
  }
}

///|
fn select_write_text_state(
  state : WriteState,
  paragraph_index : Int32,
  run_index : Int32?,
  status_prefix : String,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可选择的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let paragraph = match doc.paragraph_at(paragraph_index) {
    None =>
      return {
        ..state,
        status: "段落索引超出范围",
        error: Some("paragraph index \{paragraph_index} is out of range"),
      }
    Some(paragraph) => paragraph
  }
  let selected_run = write_selected_run_index(doc, paragraph_index, run_index)
  let page_index = match doc.page_for_paragraph(paragraph_index) {
    Some(page) => page
    None => state.page_index
  }
  let run_label = match selected_run {
    Some(index) =>
      match paragraph.run_at(index) {
        Some(run) => " · " + run.address
        None => ""
      }
    None => ""
  }
  let cell = doc.cell_for_paragraph(paragraph_index)
  let status = if paragraph.editable {
    status_prefix + paragraph.address + run_label
  } else {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    status_prefix + paragraph.address + "（不可编辑：" + reason + "）"
  }
  {
    ..state,
    page_index,
    selected_paragraph: Some(paragraph_index),
    selected_run,
    selected_table: match cell {
      Some(value) => Some(value.table_index)
      None => None
    },
    selected_cell_row: match cell {
      Some(value) => Some(value.row)
      None => None
    },
    selected_cell_column: match cell {
      Some(value) => Some(value.column)
      None => None
    },
    selected_page_break: None,
    edit_open: false,
    edit_draft: write_selected_text(doc, Some(paragraph_index), selected_run),
    status,
    error: None,
  }
}

///|
fn select_write_cell_state(
  state : WriteState,
  table_index : Int32,
  row : Int32,
  column : Int32,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可选择的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let exact = match doc.cell_at(table_index, row, column) {
    None =>
      return {
        ..state,
        status: "单元格超出范围",
        error: Some("table cell is out of range"),
      }
    Some(cell) => cell
  }
  let cell = match doc.table_at(table_index) {
    Some(table) =>
      match table.origin_cell_at(row, column) {
        Some(origin) => origin
        None => exact
      }
    None => exact
  }
  let covered_note = if exact.covered {
    "（合并覆盖，已解析到 origin）"
  } else {
    ""
  }
  let readonly_note = if cell.editable {
    ""
  } else {
    let reason = match cell.unsupported_reason {
      Some(message) => message
      None => "单元格只读"
    }
    "（只读：" + reason + "）"
  }
  let next = match cell.paragraph_indexes.get(0) {
    Some(paragraph_index) =>
      select_write_text_state(
        state,
        paragraph_index,
        Some(0),
        "已选择单元格 ",
      )
    None => state
  }
  {
    ..next,
    selected_table: Some(table_index),
    selected_cell_row: Some(cell.row),
    selected_cell_column: Some(cell.column),
    status: "已选择单元格 " + cell.address + covered_note + readonly_note,
    error: None,
  }
}

///|
fn select_write_paragraph_state(
  state : WriteState,
  index : Int32,
) -> WriteState {
  select_write_text_state(state, index, None, "已选择段落 ")
}

///|
fn select_write_run_state(
  state : WriteState,
  paragraph_index : Int32,
  run_index : Int32,
) -> WriteState {
  select_write_text_state(
    state,
    paragraph_index,
    Some(run_index),
    "已选择 run ",
  )
}

///|
priv enum WriteRunFormatChange {
  Bold(Bool)
  Italic(Bool)
  Underline(Bool)
  FontSize(Double)
  Color(@docx_engine.MoDocColor)
}

///|
fn write_apply_run_format_state(
  state : WriteState,
  change : WriteRunFormatChange,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let paragraph_index = match state.selected_paragraph {
    None =>
      return {
        ..state,
        status: "请先选择一个段落",
        error: Some("select a paragraph before formatting"),
      }
    Some(index) => index
  }
  let run_index = match state.selected_run {
    None =>
      return {
        ..state,
        status: "请先选择一个 run",
        error: Some("select a run before formatting"),
      }
    Some(index) => index
  }
  let paragraph = match doc.paragraph_at(paragraph_index) {
    None =>
      return {
        ..state,
        status: "段落索引超出范围",
        error: Some("paragraph index \{paragraph_index} is out of range"),
      }
    Some(paragraph) => paragraph
  }
  let run = match paragraph.run_at(run_index) {
    None =>
      return {
        ..state,
        status: "run 索引超出范围",
        error: Some(
          paragraph.address + " run index \{run_index} is out of range",
        ),
      }
    Some(run) => run
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = match change {
    Bold(value) =>
      doc.format_run(paragraph_index, run_index, bold=value) catch {
        error =>
          return {
            ..state,
            status: "run 粗体修改失败",
            error: Some(error.to_string()),
          }
      }
    Italic(value) =>
      doc.format_run(paragraph_index, run_index, italic=value) catch {
        error =>
          return {
            ..state,
            status: "run 斜体修改失败",
            error: Some(error.to_string()),
          }
      }
    Underline(value) =>
      doc.format_run(paragraph_index, run_index, underline=value) catch {
        error =>
          return {
            ..state,
            status: "run 下划线修改失败",
            error: Some(error.to_string()),
          }
      }
    FontSize(value) =>
      doc.format_run(
        paragraph_index,
        run_index,
        font_size_pt=value.clamp(min=6.0, max=96.0),
      ) catch {
        error =>
          return {
            ..state,
            status: "run 字号修改失败",
            error: Some(error.to_string()),
          }
      }
    Color(value) =>
      doc.format_run(paragraph_index, run_index, color=value) catch {
        error =>
          return {
            ..state,
            status: "run 颜色修改失败",
            error: Some(error.to_string()),
          }
      }
  }
  let selected_paragraph = if paragraph_index < updated.paragraph_count() {
    Some(paragraph_index)
  } else {
    None
  }
  let selected_run = match selected_paragraph {
    Some(index) => write_selected_run_index(updated, index, Some(run_index))
    None => None
  }
  let page_index = match selected_paragraph {
    Some(index) =>
      match updated.page_for_paragraph(index) {
        Some(page) => page
        None => write_clamp_page(updated, state.page_index)
      }
    None => write_clamp_page(updated, state.page_index)
  }
  let label = match change {
    Bold(_) => "粗体"
    Italic(_) => "斜体"
    Underline(_) => "下划线"
    FontSize(_) => "字号"
    Color(_) => "颜色"
  }
  {
    ..state,
    doc: Some(updated),
    page_index,
    selected_paragraph,
    selected_run,
    dirty: true,
    edit_open: false,
    edit_draft: write_selected_text(updated, selected_paragraph, selected_run),
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "run " + run.address + " " + label + "已修改（未保存）",
    error: None,
  }
}

///|
fn set_write_alignment_state(
  state : WriteState,
  align : @docx_engine.MoDocAlign,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let paragraph_index = match state.selected_paragraph {
    None =>
      return {
        ..state,
        status: "请先选择一个段落",
        error: Some("select a paragraph before aligning"),
      }
    Some(index) => index
  }
  let paragraph = match doc.paragraph_at(paragraph_index) {
    None =>
      return {
        ..state,
        status: "段落索引超出范围",
        error: Some("paragraph index \{paragraph_index} is out of range"),
      }
    Some(paragraph) => paragraph
  }
  if !paragraph.editable {
    let reason = match paragraph.unsupported_reason {
      Some(message) => message
      None => "paragraph is not editable"
    }
    return {
      ..state,
      status: "该段落暂不支持对齐写回",
      error: Some(paragraph.address + "： " + reason),
    }
  }
  if paragraph.alignment == align {
    return { ..state, status: "段落已是 " + align.label(), error: None, }
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = doc.set_paragraph_alignment(paragraph_index, align) catch {
    error =>
      return {
        ..state,
        status: "段落对齐修改失败",
        error: Some(error.to_string()),
      }
  }
  let page_index = match updated.page_for_paragraph(paragraph_index) {
    Some(page) => page
    None => write_clamp_page(updated, state.page_index)
  }
  {
    ..state,
    doc: Some(updated),
    page_index,
    dirty: true,
    edit_open: false,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "段落 " +
    paragraph.address +
    " 已设为 " +
    align.label() +
    "（未保存）",
    error: None,
  }
}

///|
fn insert_write_paragraph_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let paragraph_index = match state.selected_paragraph {
    None =>
      return {
        ..state,
        status: "请先选择一个段落",
        error: Some("select a paragraph before inserting"),
      }
    Some(index) => index
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = doc.insert_paragraph_after(
    paragraph_index, "新段落（CJK 可编辑）",
  ) catch {
    error =>
      return {
        ..state,
        status: "插入段落失败",
        error: Some(error.to_string()),
      }
  }
  let inserted = paragraph_index + 1
  let selected_paragraph = if inserted < updated.paragraph_count() {
    Some(inserted)
  } else {
    updated.first_editable_paragraph()
  }
  let selected_run = match selected_paragraph {
    Some(index) => write_selected_run_index(updated, index, Some(0))
    None => None
  }
  let page_index = match selected_paragraph {
    Some(index) =>
      match updated.page_for_paragraph(index) {
        Some(page) => page
        None => write_clamp_page(updated, state.page_index)
      }
    None => write_clamp_page(updated, state.page_index)
  }
  {
    ..state,
    doc: Some(updated),
    page_index,
    selected_paragraph,
    selected_run,
    dirty: true,
    edit_open: false,
    edit_draft: write_selected_text(updated, selected_paragraph, selected_run),
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已在段落后插入新段落（未保存）",
    error: None,
  }
}

///|
fn delete_write_paragraph_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let paragraph_index = match state.selected_paragraph {
    None =>
      return {
        ..state,
        status: "请先选择一个段落",
        error: Some("select a paragraph before deleting"),
      }
    Some(index) => index
  }
  if doc.paragraph_count() <= 1 {
    return {
      ..state,
      status: "不能删除最后一个段落",
      error: Some("a DOCX document needs at least one paragraph"),
    }
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = doc.delete_paragraph(paragraph_index) catch {
    error =>
      return {
        ..state,
        status: "删除段落失败",
        error: Some(error.to_string()),
      }
  }
  let next = if paragraph_index < updated.paragraph_count() {
    paragraph_index
  } else {
    (updated.paragraph_count() - 1).max(0)
  }
  let selected_paragraph = if next < updated.paragraph_count() {
    Some(next)
  } else {
    updated.first_editable_paragraph()
  }
  let selected_run = match selected_paragraph {
    Some(index) => write_selected_run_index(updated, index, Some(0))
    None => None
  }
  let page_index = match selected_paragraph {
    Some(index) =>
      match updated.page_for_paragraph(index) {
        Some(page) => page
        None => write_clamp_page(updated, state.page_index)
      }
    None => write_clamp_page(updated, state.page_index)
  }
  {
    ..state,
    doc: Some(updated),
    page_index,
    selected_paragraph,
    selected_run,
    dirty: true,
    edit_open: false,
    edit_draft: write_selected_text(updated, selected_paragraph, selected_run),
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已删除段落并选择下一段（未保存）",
    error: None,
  }
}

///|
fn toggle_write_inspector_state(state : WriteState) -> WriteState {
  {
    ..state,
    inspector_open: !state.inspector_open,
    status: if state.inspector_open {
      "已折叠文本检查器"
    } else {
      "已展开文本检查器"
    },
  }
}

///|
fn write_pt_close(left : Double, right : Double) -> Bool {
  (left - right).abs() <= 0.05
}

///|
fn parse_write_pt(text : String, label : String) -> Result[Double, String] {
  let trimmed = text.trim().to_owned()
  let lower = trimmed.to_lower()
  let number_text = if lower.has_suffix("cm") {
    trimmed[0:trimmed.length() - 2].trim()
  } else if lower.has_suffix("pt") {
    trimmed[0:trimmed.length() - 2].trim()
  } else {
    trimmed
  }
  let factor = if lower.has_suffix("cm") { 28.3464567 } else { 1.0 }
  let parsed = Some(@string.parse_double(number_text)) catch { _ => None }
  match parsed {
    Some(value) if value >= 0.0 => Ok(value * factor)
    Some(_) => Err(label + "必须是非负数")
    None => Err(label + "不是合法数字：" + text)
  }
}

///|
fn write_header_footer_is_editable(
  doc : @docx_engine.MoDoc,
  story : @docx_engine.MoHeaderFooter,
) -> Bool {
  !doc.furniture_degraded() && story.present && story.paragraphs.length() > 0
}

///|
fn write_header_footer_reason(
  doc : @docx_engine.MoDoc,
  story : @docx_engine.MoHeaderFooter,
) -> String {
  if doc.furniture_degraded() {
    "页眉/页脚 part 损坏，当前会话只读"
  } else if !story.present {
    match story.diagnostic {
      Some(message) => message
      None => "当前文档无该页眉/页脚"
    }
  } else if story.paragraphs.length() == 0 {
    match story.diagnostic {
      Some(message) => message
      None => "该页眉/页脚仅含表格或图片，M3 不编辑"
    }
  } else {
    match story.diagnostic {
      Some(message) => message
      None => ""
    }
  }
}

///|
fn write_header_footer_for_state(
  state : WriteState,
) -> @docx_engine.MoHeaderFooter? {
  match state.doc {
    Some(doc) => doc.header_footer(state.hf_kind, state.hf_variant)
    None => None
  }
}

///|
fn write_sync_setup_drafts(state : WriteState) -> WriteState {
  let setup = match state.doc {
    Some(doc) => doc.page_setup()
    None => @docx_engine.MoPageSetup::default()
  }
  {
    ..state,
    setup_top_draft: setup.margin_top_pt.to_string(),
    setup_right_draft: setup.margin_right_pt.to_string(),
    setup_bottom_draft: setup.margin_bottom_pt.to_string(),
    setup_left_draft: setup.margin_left_pt.to_string(),
    setup_header_draft: setup.header_pt.to_string(),
    setup_footer_draft: setup.footer_pt.to_string(),
  }
}

///|
fn write_current_page_setup(state : WriteState) -> @docx_engine.MoPageSetup {
  match state.doc {
    Some(doc) => doc.page_setup()
    None => @docx_engine.MoPageSetup::default()
  }
}

///|
fn write_header_footer_paragraphs(
  draft : String,
  paragraph_count : Int32,
) -> Result[Array[String], String] {
  if paragraph_count <= 0 {
    return Err("该页眉/页脚没有可替换的段落")
  }
  if draft == "" {
    let blank : Array[String] = []
    for _ in 0..<paragraph_count {
      blank.push("")
    }
    return Ok(blank)
  }
  let lines : Array[String] = []
  let mut remaining = draft
  while true {
    match remaining.find("\n") {
      Some(index) => {
        lines.push(remaining[0:index].to_owned())
        remaining = remaining[index + 1:].to_owned()
      }
      None => {
        lines.push(remaining)
        break
      }
    }
  }
  if lines.length() > 1 && lines[lines.length() - 1] == "" {
    ignore(lines.pop())
  }
  if lines.length() != paragraph_count {
    return Err(
      "M3 保留原有段数：当前 " +
      paragraph_count.to_string() +
      " 段，草稿 " +
      lines.length().to_string() +
      " 段",
    )
  }
  Ok(lines)
}

///|
fn write_string_arrays_equal(
  left : Array[String],
  right : Array[String],
) -> Bool {
  if left.length() != right.length() {
    return false
  }
  for index, value in left {
    if right[index] != value {
      return false
    }
  }
  true
}

///|
fn commit_header_footer_edit_state(state : WriteState) -> WriteState {
  if !state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let story = match doc.header_footer(state.hf_kind, state.hf_variant) {
    None =>
      return {
        ..state,
        status: "页眉/页脚不存在",
        error: Some("header/footer story is missing"),
      }
    Some(story) => story
  }
  if !write_header_footer_is_editable(doc, story) {
    return {
      ..state,
      status: "该页眉/页脚不可编辑",
      error: Some(write_header_footer_reason(doc, story)),
    }
  }
  let paragraphs = match
    write_header_footer_paragraphs(state.hf_draft, story.paragraphs.length()) {
    Ok(value) => value
    Err(message) =>
      return {
        ..state,
        status: "页眉/页脚文本无效",
        error: Some(message),
      }
  }
  if write_string_arrays_equal(paragraphs, story.paragraphs) {
    return {
      ..state,
      hf_editing: false,
      hf_draft: story.plain_text(),
      status: "页眉/页脚文本未改变",
      error: None,
    }
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = doc.edit_header_footer(
    state.hf_kind,
    state.hf_variant,
    paragraphs,
  ) catch {
    error =>
      return {
        ..state,
        status: "页眉/页脚保存失败",
        error: Some(error.to_string()),
      }
  }
  let updated_story = match
    updated.header_footer(state.hf_kind, state.hf_variant) {
    Some(value) => value
    None =>
      return {
        ..state,
        status: "页眉/页脚写回后缺失",
        error: Some("header/footer story disappeared after edit"),
      }
  }
  let page_index = write_clamp_page(updated, state.page_index)
  {
    ..state,
    doc: Some(updated),
    page_index,
    hf_editing: false,
    hf_draft: updated_story.plain_text(),
    dirty: true,
    edit_open: false,
    edit_draft: write_selected_text(
      updated,
      state.selected_paragraph,
      state.selected_run,
    ),
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: state.hf_kind.label() +
    "(" +
    state.hf_variant.label() +
    ") 已修改（未保存）",
    error: None,
  }
}

///|
fn commit_all_write_edits_state(state : WriteState) -> WriteState {
  let state = commit_write_edit_state(state)
  if state.edit_open {
    return state
  }
  commit_header_footer_edit_state(state)
}

///|
fn toggle_write_m3_panel_state(
  state : WriteState,
  panel : WriteM3Panel,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open {
    return state
  }
  let open = state.m3_panel != panel
  let status = if open {
    match panel {
      WriteM3PageSetup => "已展开页面设置"
      WriteM3HeaderFooter => "已展开页眉页脚"
      WriteM3Closed => "已折叠 M3 面板"
    }
  } else {
    "已折叠 M3 面板"
  }
  {
    ..state,
    m3_panel: if open {
      panel
    } else {
      WriteM3Closed
    },
    hf_editing: false,
    status,
    error: None,
  }
}

///|
fn toggle_write_structure_panel_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  let open = !state.m4_structure_open
  {
    ..state,
    m4_structure_open: open,
    status: if open {
      "已展开表格结构面板"
    } else {
      "已折叠表格结构面板"
    },
    error: None,
  }
}

///|
fn toggle_write_format_panel_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  let open = !state.m4_format_open
  {
    ..state,
    m4_format_open: open,
    status: if open {
      "已展开单元格格式面板"
    } else {
      "已折叠单元格格式面板"
    },
    error: None,
  }
}

///|
fn write_active_table_state(state : WriteState) -> @docx_engine.MoDocTable? {
  match state.doc {
    None => None
    Some(doc) =>
      match state.selected_table {
        None => None
        Some(index) => doc.table_at(index)
      }
  }
}

///|
fn write_active_origin_cell_state(
  state : WriteState,
) -> @docx_engine.MoDocTableCell? {
  let table = match write_active_table_state(state) {
    None => return None
    Some(table) => table
  }
  let row = match state.selected_cell_row {
    None => return None
    Some(value) => value
  }
  let column = match state.selected_cell_column {
    None => return None
    Some(value) => value
  }
  table.origin_cell_at(row, column)
}

///|
fn write_table_readonly_reason(table : @docx_engine.MoDocTable) -> String? {
  if table.editable {
    None
  } else if table.nested_table_count > 0 {
    Some("表格含嵌套表格；M4 结构/格式编辑只读")
  } else {
    let mut reason : String? = None
    for note in table.diagnostics {
      if reason is None {
        reason = Some(note)
      }
    }
    match reason {
      Some(note) => Some("表格结构只读：" + note)
      None => Some("表格含非矩形合并或未知结构；M4 编辑只读")
    }
  }
}

///|
priv struct WriteEditTarget {
  doc : @docx_engine.MoDoc
  table_id : String
  table_index : Int32
  row : Int32
  column : Int32
  snapshot : FixedArray[Byte]
}

///|
fn write_edit_target(state : WriteState) -> Result[WriteEditTarget, String] {
  let doc = match state.doc {
    None => return Err("document is not loaded")
    Some(doc) => doc
  }
  let table_index = match state.selected_table {
    None => return Err("请先选择一个表格单元格")
    Some(index) => index
  }
  let row = match state.selected_cell_row {
    None => return Err("请先选择一个表格单元格")
    Some(value) => value
  }
  let column = match state.selected_cell_column {
    None => return Err("请先选择一个表格单元格")
    Some(value) => value
  }
  let table = match doc.table_at(table_index) {
    None => return Err("表格索引超出范围")
    Some(table) => table
  }
  match write_table_readonly_reason(table) {
    Some(reason) => return Err(reason)
    None => ()
  }
  let cell = match table.origin_cell_at(row, column) {
    None => return Err("单元格超出范围或无法解析 origin")
    Some(cell) => cell
  }
  let snapshot = doc.save() catch {
    error => return Err("撤销快照失败：" + error.to_string())
  }
  Ok({
    doc,
    table_id: table.id,
    table_index,
    row: cell.row,
    column: cell.column,
    snapshot,
  })
}

///|
fn finish_write_table_edit(
  state : WriteState,
  snapshot : FixedArray[Byte],
  doc : @docx_engine.MoDoc,
  table_index : Int32,
  row_hint : Int32,
  column_hint : Int32,
  label : String,
  clear_anchor : Bool,
) -> WriteState {
  let table = match doc.table_at(table_index) {
    None =>
      return {
        ..state,
        doc: Some(doc),
        dirty: true,
        undo: push_bounded(state.undo, snapshot),
        redo: [],
        status: label + "后表格消失",
        error: Some("table disappeared after edit"),
      }
    Some(table) => table
  }
  let row = row_hint.clamp(min=0, max=(table.rows - 1).max(0))
  let column = column_hint.clamp(min=0, max=(table.columns - 1).max(0))
  let cell = match table.origin_cell_at(row, column) {
    Some(cell) => cell
    None =>
      match table.cells.get(0) {
        Some(cell) => cell
        None =>
          return {
            ..state,
            doc: Some(doc),
            dirty: true,
            undo: push_bounded(state.undo, snapshot),
            redo: [],
            status: label + "后没有可选单元格",
            error: Some("table has no cells"),
          }
      }
  }
  match cell.paragraph_indexes.get(0) {
    Some(index) => {
      let selected_run = write_selected_run_index(doc, index, Some(0))
      let page_index = match cell.page_index {
        Some(page) => (page - 1).clamp(min=0, max=(doc.page_count() - 1).max(0))
        None => write_clamp_page(doc, state.page_index)
      }
      let next = {
        ..state,
        doc: Some(doc),
        page_index,
        selected_table: Some(table_index),
        selected_cell_row: Some(cell.row),
        selected_cell_column: Some(cell.column),
        selected_paragraph: Some(index),
        selected_run,
        edit_open: false,
        edit_draft: write_selected_text(doc, Some(index), selected_run),
        dirty: true,
        undo: push_bounded(state.undo, snapshot),
        redo: [],
        status: label + "（未保存）",
        error: None,
        merge_anchor_table: if clear_anchor {
          None
        } else {
          state.merge_anchor_table
        },
        merge_anchor_row: if clear_anchor {
          None
        } else {
          state.merge_anchor_row
        },
        merge_anchor_col: if clear_anchor {
          None
        } else {
          state.merge_anchor_col
        },
      }
      return next
    }
    None => ()
  }
  {
    ..state,
    doc: Some(doc),
    page_index: match cell.page_index {
      Some(page) => (page - 1).clamp(min=0, max=(doc.page_count() - 1).max(0))
      None => write_clamp_page(doc, state.page_index)
    },
    selected_table: Some(table_index),
    selected_cell_row: Some(cell.row),
    selected_cell_column: Some(cell.column),
    selected_paragraph: None,
    selected_run: None,
    edit_open: false,
    edit_draft: "",
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: label + "（未保存；该单元格暂无可编辑段落）",
    error: None,
    merge_anchor_table: if clear_anchor {
      None
    } else {
      state.merge_anchor_table
    },
    merge_anchor_row: if clear_anchor {
      None
    } else {
      state.merge_anchor_row
    },
    merge_anchor_col: if clear_anchor {
      None
    } else {
      state.merge_anchor_col
    },
  }
}

///|
fn write_table_edit_error(
  state : WriteState,
  label : String,
  message : String,
) -> WriteState {
  { ..state, status: label + "失败", error: Some(message), }
}

///|
fn write_insert_row_state(state : WriteState, before : Bool) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) => return write_table_edit_error(state, "插入行", message)
  }
  let edited = target.doc.insert_table_row(target.table_id, target.row, before) catch {
    error =>
      return write_table_edit_error(state, "插入行", error.to_string())
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    if before {
      "已在当前 cell 上方插入行"
    } else {
      "已在当前 cell 下方插入行"
    },
    true,
  )
}

///|
fn write_delete_row_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) => return write_table_edit_error(state, "删除行", message)
  }
  let edited = target.doc.delete_table_row(target.table_id, target.row) catch {
    error =>
      return write_table_edit_error(state, "删除行", error.to_string())
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已删除当前行",
    true,
  )
}

///|
fn write_insert_column_state(state : WriteState, before : Bool) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) => return write_table_edit_error(state, "插入列", message)
  }
  let edited = target.doc.insert_table_column(
    target.table_id,
    target.column,
    before,
  ) catch {
    error =>
      return write_table_edit_error(state, "插入列", error.to_string())
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    if before {
      "已在当前 cell 左侧插入列"
    } else {
      "已在当前 cell 右侧插入列"
    },
    true,
  )
}

///|
fn write_delete_column_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) => return write_table_edit_error(state, "删除列", message)
  }
  let edited = target.doc.delete_table_column(target.table_id, target.column) catch {
    error =>
      return write_table_edit_error(state, "删除列", error.to_string())
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已删除当前列",
    true,
  )
}

///|
fn write_apply_column_width_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let width = match parse_write_pt(state.col_width_draft, "列宽") {
    Ok(value) => value
    Err(message) =>
      return write_table_edit_error(state, "设置列宽", message)
  }
  if width <= 0.0 {
    return write_table_edit_error(
      state, "设置列宽", "列宽必须是有限正数",
    )
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "设置列宽", message)
  }
  let edited = target.doc.set_table_column_width(
    target.table_id,
    target.column,
    width,
  ) catch {
    error =>
      return write_table_edit_error(state, "设置列宽", error.to_string())
  }
  let next = finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已设置第 \{(target.column + 1).to_string()} 列宽度为 \{(width).to_string()} pt",
    false,
  )
  { ..next, col_width_draft: width.to_string(), }
}

///|
fn write_apply_row_height_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let height = match parse_write_pt(state.row_height_draft, "行高") {
    Ok(value) => value
    Err(message) =>
      return write_table_edit_error(state, "设置行高", message)
  }
  if height <= 0.0 {
    return write_table_edit_error(
      state, "设置行高", "行高必须是有限正数",
    )
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "设置行高", message)
  }
  let edited = target.doc.set_table_row_height(
    target.table_id,
    target.row,
    height,
    state.row_height_rule,
  ) catch {
    error =>
      return write_table_edit_error(state, "设置行高", error.to_string())
  }
  let next = finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已设置第 \{(target.row + 1).to_string()} 行高度为 \{(height).to_string()} pt（" +
    state.row_height_rule.label() +
    "）",
    false,
  )
  { ..next, row_height_draft: height.to_string(), }
}

///|
fn write_set_row_height_rule_state(
  state : WriteState,
  rule : @docx_engine.MoDocHeightRule,
) -> WriteState {
  {
    ..state,
    row_height_rule: rule,
    status: "行高规则已选择：" + rule.label(),
    error: None,
  }
}

///|
fn write_set_merge_anchor_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let table_index = match state.selected_table {
    None =>
      return write_table_edit_error(
        state, "设置合并起点", "请先选择表格 cell",
      )
    Some(index) => index
  }
  let table = match write_active_table_state(state) {
    None =>
      return write_table_edit_error(
        state, "设置合并起点", "表格不存在",
      )
    Some(table) => table
  }
  match write_table_readonly_reason(table) {
    Some(reason) =>
      return write_table_edit_error(state, "设置合并起点", reason)
    None => ()
  }
  let cell = match write_active_origin_cell_state(state) {
    None =>
      return write_table_edit_error(
        state, "设置合并起点", "当前 cell 无法解析 origin",
      )
    Some(cell) => cell
  }
  {
    ..state,
    merge_anchor_table: Some(table_index),
    merge_anchor_row: Some(cell.row),
    merge_anchor_col: Some(cell.column),
    status: "已设为合并起点 " +
    cell.address +
    "；再选择另一矩形 cell 后点击合并",
    error: None,
  }
}

///|
fn write_merge_cells_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "合并单元格", message)
  }
  let anchor_table = match state.merge_anchor_table {
    None =>
      return write_table_edit_error(
        state, "合并单元格", "请先设置合并起点",
      )
    Some(value) => value
  }
  if anchor_table != target.table_index {
    return write_table_edit_error(
      state, "合并单元格", "合并起点与当前 cell 不在同一表格",
    )
  }
  let anchor_row = match state.merge_anchor_row {
    None =>
      return write_table_edit_error(
        state, "合并单元格", "请先设置合并起点",
      )
    Some(value) => value
  }
  let anchor_col = match state.merge_anchor_col {
    None =>
      return write_table_edit_error(
        state, "合并单元格", "请先设置合并起点",
      )
    Some(value) => value
  }
  let r1 = anchor_row.min(target.row)
  let r2 = anchor_row.max(target.row)
  let c1 = anchor_col.min(target.column)
  let c2 = anchor_col.max(target.column)
  let edited = target.doc.merge_table_cells(
    target.table_id,
    r1,
    c1,
    r2,
    c2,
    state.merge_policy,
  ) catch {
    error =>
      return write_table_edit_error(state, "合并单元格", error.to_string())
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    r1,
    c1,
    "已合并 " +
    (r2 - r1 + 1).to_string() +
    "×" +
    (c2 - c1 + 1).to_string() +
    " 单元格；策略：" +
    state.merge_policy.label(),
    true,
  )
}

///|
fn write_split_cell_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "拆分单元格", message)
  }
  let edited = target.doc.split_table_cell(
    target.table_id,
    target.row,
    target.column,
  ) catch {
    error =>
      return write_table_edit_error(state, "拆分单元格", error.to_string())
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已拆分当前合并单元格；origin 文本保留在左上",
    true,
  )
}

///|
fn write_set_merge_policy_state(
  state : WriteState,
  policy : @docx_engine.MoDocMergeContentPolicy,
) -> WriteState {
  {
    ..state,
    merge_policy: policy,
    status: "合并内容策略：" + policy.label(),
    error: None,
  }
}

///|
fn write_set_cell_shading_state(
  state : WriteState,
  color : @docx_engine.MoDocColor?,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "设置单元格底纹", message)
  }
  let edited = target.doc.set_table_cell_shading(
    target.table_id,
    target.row,
    target.column,
    color,
  ) catch {
    error =>
      return write_table_edit_error(
        state,
        "设置单元格底纹",
        error.to_string(),
      )
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    match color {
      Some(value) => "已设置单元格底纹 #" + value.to_hex()
      None => "已清除单元格底纹"
    },
    false,
  )
}

///|
fn write_set_cell_borders_state(
  state : WriteState,
  update : @docx_engine.MoDocCellBorderUpdate,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "设置单元格边框", message)
  }
  let edited = target.doc.set_table_cell_borders(
    target.table_id,
    target.row,
    target.column,
    update,
  ) catch {
    error =>
      return write_table_edit_error(
        state,
        "设置单元格边框",
        error.to_string(),
      )
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已更新单元格边框",
    false,
  )
}

///|
fn write_set_cell_border_side_state(
  state : WriteState,
  side : WriteBorderSide,
) -> WriteState {
  let border = @docx_engine.MoDocBorder::new(
    1.0,
    @docx_engine.MoDocColor::new(31, 78, 121),
  )
  let keep = @docx_engine.MoDocBorderChoice::Keep
  let set = @docx_engine.MoDocBorderChoice::Set(border)
  let update : @docx_engine.MoDocCellBorderUpdate = match side {
    WriteBorderTop => { top: set, bottom: keep, left: keep, right: keep, }
    WriteBorderBottom => { top: keep, bottom: set, left: keep, right: keep, }
    WriteBorderLeft => { top: keep, bottom: keep, left: set, right: keep, }
    WriteBorderRight => { top: keep, bottom: keep, left: keep, right: set, }
  }
  write_set_cell_borders_state(state, update)
}

///|
fn write_clear_cell_borders_state(state : WriteState) -> WriteState {
  write_set_cell_borders_state(
    state,
    @docx_engine.MoDocCellBorderUpdate::all(
      @docx_engine.MoDocBorderChoice::Clear,
    ),
  )
}

///|
fn write_set_cell_horizontal_alignment_state(
  state : WriteState,
  align : @docx_engine.MoDocAlign,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "设置水平对齐", message)
  }
  let edited = target.doc.set_table_cell_horizontal_alignment(
    target.table_id,
    target.row,
    target.column,
    align,
  ) catch {
    error =>
      return write_table_edit_error(
        state,
        "设置水平对齐",
        error.to_string(),
      )
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已设置单元格水平对齐：" + align.label(),
    false,
  )
}

///|
fn write_set_cell_vertical_alignment_state(
  state : WriteState,
  align : @docx_engine.MoDocVerticalAlign,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let target = match write_edit_target(state) {
    Ok(target) => target
    Err(message) =>
      return write_table_edit_error(state, "设置垂直对齐", message)
  }
  let edited = target.doc.set_table_cell_vertical_alignment(
    target.table_id,
    target.row,
    target.column,
    align,
  ) catch {
    error =>
      return write_table_edit_error(
        state,
        "设置垂直对齐",
        error.to_string(),
      )
  }
  finish_write_table_edit(
    state,
    target.snapshot,
    edited,
    target.table_index,
    target.row,
    target.column,
    "已设置单元格垂直对齐：" + align.label(),
    false,
  )
}

///|
fn select_write_hf_kind_state(
  state : WriteState,
  kind : @docx_engine.MoHeaderFooterKind,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let next = { ..state, hf_kind: kind, }
  let draft = match write_header_footer_for_state(next) {
    Some(story) => story.plain_text()
    None => ""
  }
  { ..next, hf_draft: draft, status: "已选择 " + kind.label(), error: None, }
}

///|
fn select_write_hf_variant_state(
  state : WriteState,
  variant : @docx_engine.MoHeaderFooterVariant,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let next = { ..state, hf_variant: variant, }
  let draft = match write_header_footer_for_state(next) {
    Some(story) => story.plain_text()
    None => ""
  }
  {
    ..next,
    hf_draft: draft,
    status: "已选择 " + variant.label() + "页眉/页脚",
    error: None,
  }
}

///|
fn start_write_header_footer_edit_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let story = match doc.header_footer(state.hf_kind, state.hf_variant) {
    None =>
      return {
        ..state,
        status: "页眉/页脚不存在",
        error: Some("header/footer story is missing"),
      }
    Some(story) => story
  }
  if !write_header_footer_is_editable(doc, story) {
    return {
      ..state,
      status: "该页眉/页脚不可编辑",
      error: Some(write_header_footer_reason(doc, story)),
    }
  }
  {
    ..state,
    hf_editing: true,
    hf_draft: story.plain_text(),
    status: "正在编辑 " +
    state.hf_kind.label() +
    "(" +
    state.hf_variant.label() +
    ")",
    error: None,
  }
}

///|
fn cancel_write_header_footer_edit_state(state : WriteState) -> WriteState {
  let draft = match write_header_footer_for_state(state) {
    Some(story) => story.plain_text()
    None => ""
  }
  {
    ..state,
    hf_editing: false,
    hf_draft: draft,
    status: "已取消页眉/页脚编辑",
    error: None,
  }
}

///|
fn write_setup_matches(
  setup : @docx_engine.MoPageSetup,
  target : @docx_engine.MoPageSetup,
) -> Bool {
  setup.paper == target.paper &&
  setup.orientation == target.orientation &&
  write_pt_close(setup.page_width_pt, target.page_width_pt) &&
  write_pt_close(setup.page_height_pt, target.page_height_pt) &&
  write_pt_close(setup.margin_top_pt, target.margin_top_pt) &&
  write_pt_close(setup.margin_right_pt, target.margin_right_pt) &&
  write_pt_close(setup.margin_bottom_pt, target.margin_bottom_pt) &&
  write_pt_close(setup.margin_left_pt, target.margin_left_pt) &&
  write_pt_close(setup.header_pt, target.header_pt) &&
  write_pt_close(setup.footer_pt, target.footer_pt)
}

///|
fn apply_write_page_setup_state(
  state : WriteState,
  paper : @docx_engine.MoPaper,
  orientation : @docx_engine.MoOrientation,
  use_drafts : Bool,
) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let setup = doc.page_setup()
  if !setup.editable || setup.multi_section {
    let reason = match setup.diagnostic {
      Some(message) => message
      None => "多节文档页面设置只读，M3 只允许单节编辑"
    }
    return { ..state, status: "页面设置不可编辑", error: Some(reason), }
  }
  let (width, height) = match paper.size_pt(orientation) {
    Some(value) => value
    None => (setup.page_width_pt, setup.page_height_pt)
  }
  let (top, right, bottom, left, header, footer) = if use_drafts {
    let top = match parse_write_pt(state.setup_top_draft, "上边距") {
      Ok(value) => value
      Err(message) =>
        return { ..state, status: "页边距无效", error: Some(message), }
    }
    let right = match parse_write_pt(state.setup_right_draft, "右边距") {
      Ok(value) => value
      Err(message) =>
        return { ..state, status: "页边距无效", error: Some(message), }
    }
    let bottom = match parse_write_pt(state.setup_bottom_draft, "下边距") {
      Ok(value) => value
      Err(message) =>
        return { ..state, status: "页边距无效", error: Some(message), }
    }
    let left = match parse_write_pt(state.setup_left_draft, "左边距") {
      Ok(value) => value
      Err(message) =>
        return { ..state, status: "页边距无效", error: Some(message), }
    }
    let header = match
      parse_write_pt(state.setup_header_draft, "页眉距离") {
      Ok(value) => value
      Err(message) =>
        return {
          ..state,
          status: "页眉/页脚距离无效",
          error: Some(message),
        }
    }
    let footer = match
      parse_write_pt(state.setup_footer_draft, "页脚距离") {
      Ok(value) => value
      Err(message) =>
        return {
          ..state,
          status: "页眉/页脚距离无效",
          error: Some(message),
        }
    }
    (top, right, bottom, left, header, footer)
  } else {
    (
      setup.margin_top_pt,
      setup.margin_right_pt,
      setup.margin_bottom_pt,
      setup.margin_left_pt,
      setup.header_pt,
      setup.footer_pt,
    )
  }
  let target : @docx_engine.MoPageSetup = {
    ..setup,
    paper,
    orientation,
    page_width_pt: width,
    page_height_pt: height,
    margin_top_pt: top,
    margin_right_pt: right,
    margin_bottom_pt: bottom,
    margin_left_pt: left,
    header_pt: header,
    footer_pt: footer,
  }
  if write_setup_matches(setup, target) {
    return { ..state, status: "页面设置未改变", error: None, }
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = doc.set_page_setup(target) catch {
    error =>
      return {
        ..state,
        status: "页面设置保存失败",
        error: Some(error.to_string()),
      }
  }
  let next = write_sync_setup_drafts({
    ..state,
    doc: Some(updated),
    page_index: write_clamp_page(updated, state.page_index),
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "页面设置已更新，重新分页（未保存）",
    error: None,
  })
  next
}

///|
fn insert_write_page_break_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let paragraph_index = match state.selected_paragraph {
    None =>
      return {
        ..state,
        status: "请先选择一个正文段落",
        error: Some("select a paragraph before inserting a page break"),
      }
    Some(index) => index
  }
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = doc.insert_page_break_after(paragraph_index) catch {
    error =>
      return {
        ..state,
        status: "插入分页符失败",
        error: Some(error.to_string()),
      }
  }
  let mut selected_break : Int32? = None
  for index, page_break in updated.page_breaks() {
    if page_break.paragraph_index == paragraph_index {
      selected_break = Some(index)
    }
  }
  let page_index = match updated.page_for_paragraph(paragraph_index) {
    Some(page) => page
    None => write_clamp_page(updated, state.page_index)
  }
  {
    ..state,
    doc: Some(updated),
    page_index,
    selected_page_break: selected_break,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已插入显式分页符（未保存）",
    error: None,
  }
}

///|
fn delete_write_page_break_state(state : WriteState) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可编辑的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let breaks = doc.page_breaks()
  if breaks.length() == 0 {
    return {
      ..state,
      status: "当前文档没有显式分页符",
      error: Some("the document has no explicit page breaks"),
    }
  }
  let chosen = match state.selected_page_break {
    Some(index) if index >= 0 && index < breaks.length() => Some(index)
    _ =>
      match state.selected_paragraph {
        Some(paragraph_index) => {
          let mut found : Int32? = None
          for index, page_break in breaks {
            if page_break.paragraph_index == paragraph_index {
              found = Some(index)
            }
          }
          found
        }
        None => None
      }
  }
  let break_index = match chosen {
    None =>
      return {
        ..state,
        status: "未选中分页符",
        error: Some("select an explicit page break or a paragraph ending one"),
      }
    Some(index) => index
  }
  let page_break = breaks[break_index]
  let snapshot = doc.save() catch {
    error =>
      return {
        ..state,
        status: "撤销快照失败",
        error: Some(error.to_string()),
      }
  }
  let updated = doc.delete_page_break(
    page_break.paragraph_index,
    page_break.ordinal,
  ) catch {
    error =>
      return {
        ..state,
        status: "删除分页符失败",
        error: Some(error.to_string()),
      }
  }
  let page_index = match
    updated.page_for_paragraph(page_break.paragraph_index) {
    Some(page) => page
    None => write_clamp_page(updated, state.page_index)
  }
  {
    ..state,
    doc: Some(updated),
    page_index,
    selected_page_break: None,
    dirty: true,
    undo: push_bounded(state.undo, snapshot),
    redo: [],
    status: "已删除显式分页符（未保存）",
    error: None,
  }
}

///|
fn select_write_page_break_state(
  state : WriteState,
  index : Int32,
) -> WriteState {
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可选择的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  let breaks = doc.page_breaks()
  if index < 0 || index >= breaks.length() {
    return {
      ..state,
      status: "分页符索引超出范围",
      error: Some("page break index \{index} is out of range"),
    }
  }
  let page_break = breaks[index]
  let page_index = match doc.page_for_paragraph(page_break.paragraph_index) {
    Some(page) => page
    None => state.page_index
  }
  {
    ..state,
    selected_page_break: Some(index),
    page_index,
    status: "已选择显式分页符 " +
    page_break.anchor_address +
    " #\{page_break.ordinal + 1}",
    error: None,
  }
}

///|
fn select_write_page_state(state : WriteState, index : Int32) -> WriteState {
  let state = commit_all_write_edits_state(state)
  if state.edit_open || state.hf_editing {
    return state
  }
  let doc = match state.doc {
    None =>
      return {
        ..state,
        status: "没有可选择的 DOCX 文档",
        error: Some("document is not loaded"),
      }
    Some(doc) => doc
  }
  if index < 0 || index >= doc.page_count() {
    return {
      ..state,
      status: "页码超出范围",
      error: Some("page index \{index} is out of range"),
    }
  }
  {
    ..state,
    page_index: index,
    scroll_x: 0.0,
    scroll_y: 0.0,
    status: "已切换到第 \{(index + 1).to_string()} 页",
    error: None,
  }
}

///|
fn write_page_viewport(
  state : WriteState,
  width : Double,
  height : Double,
) -> @write_renderer.WritePageViewport {
  @write_renderer.WritePageViewport::new(
    width,
    height,
    scroll_x=state.scroll_x,
    scroll_y=state.scroll_y,
    zoom=state.zoom,
  )
}

///|
fn write_clamped_scroll(
  state : WriteState,
  width : Double,
  height : Double,
  scroll_x : Double,
  scroll_y : Double,
) -> (Double, Double) {
  let doc = match state.doc {
    None => return (scroll_x.max(0.0), scroll_y.max(0.0))
    Some(doc) => doc
  }
  let page = match doc.page_at(state.page_index) {
    None => return (scroll_x.max(0.0), scroll_y.max(0.0))
    Some(page) => page
  }
  let viewport = @write_renderer.WritePageViewport::new(
    width,
    height,
    scroll_x~,
    scroll_y~,
    zoom=state.zoom,
  )
  @write_renderer.clamp_scroll(page.width_pt, page.height_pt, viewport)
}

///|
fn write_zoom_state(state : WriteState, delta : Double) -> WriteState {
  let zoom = @write_renderer.clamp_zoom(state.zoom + delta)
  let (scroll_x, scroll_y) = write_clamped_scroll(
    { ..state, zoom, },
    state.canvas_width,
    state.canvas_height,
    state.scroll_x,
    state.scroll_y,
  )
  {
    ..state,
    zoom,
    scroll_x,
    scroll_y,
    status: "缩放 \{(zoom * 100.0).to_int().to_string()}%",
    error: None,
  }
}

///|
fn write_pointer_state(
  state : WriteState,
  input : WritePointerInput,
) -> WriteState {
  let width = input.width.max(1.0)
  let height = input.height.max(1.0)
  let mut state = { ..state, canvas_width: width, canvas_height: height, }
  if input.wheel_x != 0.0 || input.wheel_y != 0.0 {
    if input.control {
      let step = if input.wheel_y > 0.0 { 0.1 } else { -0.1 }
      return write_zoom_state(state, step)
    }
    let delta_x = if input.shift { input.wheel_y } else { input.wheel_x }
    let delta_y = if input.shift { 0.0 } else { input.wheel_y }
    let (scroll_x, scroll_y) = write_clamped_scroll(
      state,
      width,
      height,
      (state.scroll_x - delta_x * 48.0).max(0.0),
      (state.scroll_y - delta_y * 48.0).max(0.0),
    )
    return { ..state, scroll_x, scroll_y, }
  }
  match input.phase {
    @core.Down => {
      state = commit_all_write_edits_state(state)
      if state.edit_open || state.hf_editing {
        return state
      }
      let doc = match state.doc {
        None => return state
        Some(doc) => doc
      }
      let page = match doc.page_at(state.page_index) {
        None => return state
        Some(page) => page
      }
      let viewport = write_page_viewport(state, width, height)
      match @write_renderer.hit_test_cell(page, viewport, input.x, input.y) {
        Some(hit) =>
          select_write_cell_state(state, hit.table_index, hit.row, hit.column)
        None =>
          match
            @write_renderer.hit_test_text(page, viewport, input.x, input.y) {
            Some(hit) =>
              select_write_text_state(
                state,
                hit.paragraph_index,
                hit.run_index,
                "已选择 ",
              )
            None =>
              {
                ..state,
                status: "未命中可映射的正文段落",
                error: None,
              }
          }
      }
    }
    @core.Up | @core.Move | @core.Cancel | @core.Exit => state
  }
}

///|
fn Model::undo_write(self : Model) -> Model {
  let state = commit_all_write_edits_state(self.write_state)
  if state.edit_open || state.hf_editing {
    return { ..self, kind: MoWrite, write_state: state, }
  }
  let stack = state.undo.copy()
  match stack.pop() {
    None =>
      {
        ..self,
        kind: MoWrite,
        write_state: {
          ..state,
          status: "没有可撤销的操作",
          error: None,
        },
      }
    Some(snapshot) => {
      let current = match state.doc {
        Some(doc) =>
          doc.save() catch {
            error =>
              return invalid_write_state(
                { ..self, write_state: state, },
                "撤销失败",
                error.to_string(),
              )
          }
        None =>
          return invalid_write_state(
            { ..self, write_state: state, },
            "撤销失败",
            "document is not loaded",
          )
      }
      let restored = @docx_engine.MoDoc::load(snapshot) catch {
        error =>
          return invalid_write_state(
            { ..self, write_state: state, },
            "撤销失败",
            error.to_string(),
          )
      }
      let selected_paragraph = match state.selected_paragraph {
        Some(index) if index < restored.paragraph_count() => Some(index)
        _ => restored.first_editable_paragraph()
      }
      let selected_run = match selected_paragraph {
        Some(index) =>
          write_selected_run_index(restored, index, state.selected_run)
        None => None
      }
      let page_index = match selected_paragraph {
        Some(index) =>
          match restored.page_for_paragraph(index) {
            Some(page) => page
            None => write_clamp_page(restored, state.page_index)
          }
        None => write_clamp_page(restored, state.page_index)
      }
      let next = write_m5_sync_find_state(
        write_sync_setup_drafts({
          ..state,
          doc: Some(restored),
          page_index,
          selected_paragraph,
          selected_run,
          dirty: true,
          edit_open: false,
          hf_editing: false,
          selected_page_break: None,
          edit_draft: write_selected_text(
            restored, selected_paragraph, selected_run,
          ),
          undo: stack,
          redo: push_bounded(state.redo, current),
          status: "已撤销（未保存）",
          error: None,
        }),
      )
      { ..self, kind: MoWrite, write_state: next, }
    }
  }
}

///|
fn Model::redo_write(self : Model) -> Model {
  let state = commit_all_write_edits_state(self.write_state)
  if state.edit_open || state.hf_editing {
    return { ..self, kind: MoWrite, write_state: state, }
  }
  let stack = state.redo.copy()
  match stack.pop() {
    None =>
      {
        ..self,
        kind: MoWrite,
        write_state: {
          ..state,
          status: "没有可重做的操作",
          error: None,
        },
      }
    Some(snapshot) => {
      let current = match state.doc {
        Some(doc) =>
          doc.save() catch {
            error =>
              return invalid_write_state(
                { ..self, write_state: state, },
                "重做失败",
                error.to_string(),
              )
          }
        None =>
          return invalid_write_state(
            { ..self, write_state: state, },
            "重做失败",
            "document is not loaded",
          )
      }
      let restored = @docx_engine.MoDoc::load(snapshot) catch {
        error =>
          return invalid_write_state(
            { ..self, write_state: state, },
            "重做失败",
            error.to_string(),
          )
      }
      let selected_paragraph = match state.selected_paragraph {
        Some(index) if index < restored.paragraph_count() => Some(index)
        _ => restored.first_editable_paragraph()
      }
      let selected_run = match selected_paragraph {
        Some(index) =>
          write_selected_run_index(restored, index, state.selected_run)
        None => None
      }
      let page_index = match selected_paragraph {
        Some(index) =>
          match restored.page_for_paragraph(index) {
            Some(page) => page
            None => write_clamp_page(restored, state.page_index)
          }
        None => write_clamp_page(restored, state.page_index)
      }
      let next = write_m5_sync_find_state(
        write_sync_setup_drafts({
          ..state,
          doc: Some(restored),
          page_index,
          selected_paragraph,
          selected_run,
          dirty: true,
          edit_open: false,
          hf_editing: false,
          selected_page_break: None,
          edit_draft: write_selected_text(
            restored, selected_paragraph, selected_run,
          ),
          undo: push_bounded(state.undo, current),
          redo: stack,
          status: "已重做（未保存）",
          error: None,
        }),
      )
      { ..self, kind: MoWrite, write_state: next, }
    }
  }
}

///|
fn Model::write_keyboard(self : Model, key : CanvasKeyInput) -> Model {
  if !key.pressed {
    return self
  }
  let command = key.control || key.meta
  if command && (key.key == "z" || key.key == "Z") {
    return if key.shift { self.redo_write() } else { self.undo_write() }
  }
  if command && (key.key == "y" || key.key == "Y") {
    return self.redo_write()
  }
  let state = self.write_state
  if command && (key.key == "f" || key.key == "F") {
    return {
      ..self,
      kind: MoWrite,
      write_state: write_set_find_panel_open_state(state, true),
    }
  }
  if state.edit_open {
    if key.key == "Escape" {
      return {
        ..self,
        kind: MoWrite,
        write_state: cancel_write_edit_state(state),
      }
    }
    if key.key == "Enter" || key.key == "Tab" {
      return {
        ..self,
        kind: MoWrite,
        write_state: commit_write_edit_state(state),
      }
    }
    return self
  }
  if state.hf_editing {
    if key.key == "Escape" {
      return {
        ..self,
        kind: MoWrite,
        write_state: cancel_write_header_footer_edit_state(state),
      }
    }
    if command && key.key == "Enter" {
      return {
        ..self,
        kind: MoWrite,
        write_state: commit_header_footer_edit_state(state),
      }
    }
    return self
  }
  if state.m5_find_open || state.m5_stats_open {
    if key.key == "Escape" {
      return {
        ..self,
        kind: MoWrite,
        write_state: {
          ..state,
          m5_find_open: false,
          m5_stats_open: false,
          m5_find_status: "已关闭查找/字数面板",
          m5_find_error: None,
        },
      }
    }
  }
  match key.key {
    "PageUp" => {
      let index = (state.page_index - 1).max(0)
      {
        ..self,
        kind: MoWrite,
        write_state: select_write_page_state(state, index),
      }
    }
    "PageDown" => {
      let index = state.page_index + 1
      {
        ..self,
        kind: MoWrite,
        write_state: select_write_page_state(state, index),
      }
    }
    "Enter" | "F2" =>
      { ..self, kind: MoWrite, write_state: start_write_edit_state(state), }
    "Escape" =>
      {
        ..self,
        kind: MoWrite,
        write_state: {
          ..state,
          selected_paragraph: None,
          selected_run: None,
          selected_table: None,
          selected_cell_row: None,
          selected_cell_column: None,
          edit_open: false,
          edit_draft: "",
          status: "已清除段落与 run 选择",
          error: None,
        },
      }
    _ => self
  }
}

///|
fn Model::select_write_page(self : Model, index : Int32) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: select_write_page_state(self.write_state, index),
  }
}

///|
fn Model::select_write_paragraph(self : Model, index : Int32) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: select_write_paragraph_state(self.write_state, index),
  }
}

///|
fn Model::select_write_cell(
  self : Model,
  table_index : Int32,
  row : Int32,
  column : Int32,
) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: select_write_cell_state(
      self.write_state,
      table_index,
      row,
      column,
    ),
  }
}

///|
fn Model::select_write_run(
  self : Model,
  paragraph_index : Int32,
  run_index : Int32,
) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: select_write_run_state(
      self.write_state,
      paragraph_index,
      run_index,
    ),
  }
}

///|
fn Model::write_toggle_bold(self : Model) -> Model {
  let value = match self.write_selected_run_format() {
    Some(format) => !format.bold
    None => false
  }
  {
    ..self,
    kind: MoWrite,
    write_state: write_apply_run_format_state(self.write_state, Bold(value)),
  }
}

///|
fn Model::write_toggle_italic(self : Model) -> Model {
  let value = match self.write_selected_run_format() {
    Some(format) => !format.italic
    None => false
  }
  {
    ..self,
    kind: MoWrite,
    write_state: write_apply_run_format_state(self.write_state, Italic(value)),
  }
}

///|
fn Model::write_toggle_underline(self : Model) -> Model {
  let value = match self.write_selected_run_format() {
    Some(format) => !format.underline
    None => false
  }
  {
    ..self,
    kind: MoWrite,
    write_state: write_apply_run_format_state(
      self.write_state,
      Underline(value),
    ),
  }
}

///|
fn Model::write_set_font_size(self : Model, size_pt : Double) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: write_apply_run_format_state(
      self.write_state,
      FontSize(size_pt),
    ),
  }
}

///|
fn Model::write_set_color(
  self : Model,
  color : @docx_engine.MoDocColor,
) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: write_apply_run_format_state(self.write_state, Color(color)),
  }
}

///|
fn Model::write_set_alignment(
  self : Model,
  align : @docx_engine.MoDocAlign,
) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: set_write_alignment_state(self.write_state, align),
  }
}

///|
fn Model::insert_write_paragraph(self : Model) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: insert_write_paragraph_state(self.write_state),
  }
}

///|
fn Model::delete_write_paragraph(self : Model) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: delete_write_paragraph_state(self.write_state),
  }
}

///|
fn Model::toggle_write_text_inspector(self : Model) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: toggle_write_inspector_state(self.write_state),
  }
}

///|
fn Model::write_pointer(self : Model, input : WritePointerInput) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: write_pointer_state(self.write_state, input),
  }
}

///|
fn Model::write_zoom_by(self : Model, delta : Double) -> Model {
  {
    ..self,
    kind: MoWrite,
    write_state: write_zoom_state(self.write_state, delta),
  }
}

///|
fn path_directory(path : String) -> String {
  let slash = path.rev_find("/")
  let backslash = path.rev_find("\\")
  let last = match (slash, backslash) {
    (Some(forward), Some(backward)) =>
      Some(if forward > backward { forward } else { backward })
    (Some(forward), None) => Some(forward)
    (None, Some(backward)) => Some(backward)
    (None, None) => None
  }
  match last {
    Some(index) => path[0:index + 1].to_owned()
    None => ""
  }
}

///|
fn pdf_output_path(model : Model) -> String {
  if model.source_path == "" {
    "moslide-demo.pdf"
  } else {
    path_directory(model.source_path) + "moslide-demo.pdf"
  }
}

///|
/// Export the current in-memory presentation through the native-only
/// pagelayout seam. `save_bytes()` is used instead of the last file on disk so
/// unsaved edits are included. The wasm-gc stub reports an explicit error and
/// never fabricates a PDF.
fn Model::export_slide_pdf(
  self : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  let self = self.commit_pending_edits()
  if self.has_pending_edit() {
    return self
  }
  if !@pdf_engine.pdf_available() {
    let reason = match @pdf_engine.unavailable_reason() {
      Some(value) => value
      None => "PDF 导出仅 native"
    }
    return {
      ..self,
      pdf_path: "",
      pdf_pages: 0,
      pdf_bytes: 0,
      pdf_error: Some(reason),
      status: "PDF 导出不可用（仅 native）",
      error: Some(reason),
    }
  }
  let document = match self.document {
    None =>
      return invalid_state(
        self, "没有可导出的演示", "document is not loaded",
      )
    Some(document) => document
  }
  let pptx_bytes = document.save_bytes() catch {
    error => {
      let detail = "序列化内存 PPTX 失败：" + error.to_string()
      return {
        ..self,
        pdf_error: Some(detail),
        status: "PDF 导出失败",
        error: Some(detail),
      }
    }
  }
  let result = @pdf_engine.export_pdf(pptx_bytes) catch {
    error => {
      let message = error.to_string()
      let unsupported = message.contains("不支持图表") ||
        message.contains("不支持表格") ||
        message.contains("graphicFrame")
      return {
        ..self,
        pdf_path: "",
        pdf_pages: 0,
        pdf_bytes: 0,
        pdf_error: Some(message),
        status: if unsupported {
          "PDF 导出不支持图表/表格"
        } else {
          "PDF 导出失败"
        },
        error: Some(message),
      }
    }
  }
  let path = pdf_output_path(self)
  match save(path, result.bytes.to_fixedarray()) {
    Ok(_) => {
      let substitution_note = if result.font_substitutions.length() > 0 {
        " · 字体替换 " + result.font_substitutions.length().to_string()
      } else {
        ""
      }
      let status = "PDF 已导出到 " +
        path +
        " · " +
        result.pages.to_string() +
        " 页 · " +
        result.bytes.length().to_string() +
        " 字节" +
        substitution_note
      {
        ..self,
        pdf_path: path,
        pdf_pages: result.pages,
        pdf_bytes: result.bytes.length(),
        pdf_error: None,
        status,
        error: None,
      }
    }
    Err(message) => {
      let detail = "写入 PDF 失败：" + message
      {
        ..self,
        pdf_path: path,
        pdf_pages: result.pages,
        pdf_bytes: result.bytes.length(),
        pdf_error: Some(detail),
        status: "PDF 写入失败",
        error: Some(detail),
      }
    }
  }
}

///|
fn write_pdf_output_path(state : WriteState) -> String {
  if state.source_path == "" {
    "mowrite-demo.pdf"
  } else {
    path_directory(state.source_path) + "mowrite-demo.pdf"
  }
}

///|
/// Export the current in-memory DOCX through the native-only
/// `docx2html` + `pagelayout` seam. The document is committed and serialized
/// first, so unsaved cell edits are included; the file is written only after
/// the renderer returns a complete PDF. Export does not clear the dirty flag.
fn Model::export_write_pdf(
  self : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  let committed = commit_all_write_edits_state(self.write_state)
  if committed.edit_open || committed.hf_editing {
    let detail = match committed.error {
      Some(message) => message
      None => "commit the pending run edit before exporting PDF"
    }
    return {
      ..self,
      kind: MoWrite,
      write_state: {
        ..committed,
        pdf_error: Some(detail),
        status: "PDF 导出前提交编辑失败",
        error: Some(detail),
      },
    }
  }
  if !@docx_engine.pdf_available() {
    let reason = match @docx_engine.pdf_unavailable_reason() {
      Some(value) => value
      None => "PDF 导出仅 native"
    }
    return {
      ..self,
      kind: MoWrite,
      write_state: {
        ..committed,
        pdf_path: "",
        pdf_pages: 0,
        pdf_bytes: 0,
        pdf_error: Some(reason),
        status: "PDF 导出不可用（仅 native）",
        error: Some(reason),
      },
    }
  }
  let doc = match committed.doc {
    None =>
      return {
        ..self,
        kind: MoWrite,
        write_state: {
          ..committed,
          pdf_error: Some("document is not loaded"),
          status: "没有可导出的 DOCX 文档",
          error: Some("document is not loaded"),
        },
      }
    Some(doc) => doc
  }
  let document_bytes = doc.save() catch {
    error =>
      return {
        ..self,
        kind: MoWrite,
        write_state: {
          ..committed,
          pdf_error: Some(error.to_string()),
          status: "PDF 导出失败（DOCX 序列化）",
          error: Some(error.to_string()),
        },
      }
  }
  let _ = document_bytes
  let result = doc.export_pdf() catch {
    error =>
      return {
        ..self,
        kind: MoWrite,
        write_state: {
          ..committed,
          pdf_path: "",
          pdf_pages: 0,
          pdf_bytes: 0,
          pdf_error: Some(error.to_string()),
          status: "PDF 导出失败",
          error: Some(error.to_string()),
        },
      }
  }
  let path = write_pdf_output_path(committed)
  match save(path, result.bytes.to_fixedarray()) {
    Ok(_) => {
      let substitution_note = if result.font_substitutions.length() > 0 {
        " · 字体替换 " + result.font_substitutions.length().to_string()
      } else {
        ""
      }
      let status = "PDF 已导出到 " +
        path +
        " · " +
        result.pages.to_string() +
        " 页 · " +
        result.bytes.length().to_string() +
        " 字节" +
        substitution_note
      {
        ..self,
        kind: MoWrite,
        write_state: {
          ..committed,
          pdf_path: path,
          pdf_pages: result.pages,
          pdf_bytes: result.bytes.length(),
          pdf_error: None,
          status,
          error: None,
        },
      }
    }
    Err(message) => {
      let detail = "写入 PDF 失败：" + message
      {
        ..self,
        kind: MoWrite,
        write_state: {
          ..committed,
          pdf_path: path,
          pdf_pages: result.pages,
          pdf_bytes: result.bytes.length(),
          pdf_error: Some(detail),
          status: "PDF 写入失败",
          error: Some(detail),
        },
      }
    }
  }
}

///|
fn Model::export_pdf(
  self : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  match self.kind {
    MoSlide => self.export_slide_pdf(save)
    MoWrite => self.export_write_pdf(save)
    MoSheet =>
      invalid_sheet_state(
        self, "MoSheet 没有 PDF 导出按钮", "sheet PDF export is not exposed",
      )
  }
}

///|
fn save_sheet_document(
  model : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  let workbook = match model.sheet_state.workbook {
    None =>
      return invalid_sheet_state(
        model, "没有可保存的 XLSX 文档", "workbook is not loaded",
      )
    Some(workbook) => workbook
  }
  let bytes = workbook.save() catch {
    error =>
      return invalid_sheet_state(model, "序列化失败", error.to_string())
  }
  let path = if model.sheet_state.save_path == "" {
    default_sheet_save_path()
  } else {
    model.sheet_state.save_path
  }
  match save(path, bytes) {
    Ok(_) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          dirty: false,
          source_path: if model.sheet_state.source_path == "" {
            path
          } else {
            model.sheet_state.source_path
          },
          save_path: path,
          status: "已保存到 " + path,
          error: None,
        },
      }
    Err(message) => invalid_sheet_state(model, "保存失败", message)
  }
}

///|
fn save_write_document(
  model : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  let committed = commit_all_write_edits_state(model.write_state)
  if committed.edit_open || committed.hf_editing {
    let commit_status = match committed.error {
      Some(_) => "段落提交失败，未保存"
      None => "段落仍在编辑中，未保存"
    }
    let commit_error = match committed.error {
      Some(message) => message
      None => "commit the pending paragraph edit before saving"
    }
    return invalid_write_state(
      { ..model, write_state: committed, },
      commit_status,
      commit_error,
    )
  }
  let doc = match committed.doc {
    None =>
      return invalid_write_state(
        model, "没有可保存的 DOCX 文档", "document is not loaded",
      )
    Some(doc) => doc
  }
  let bytes = doc.save() catch {
    error =>
      return invalid_write_state(
        { ..model, write_state: committed, },
        "序列化失败",
        error.to_string(),
      )
  }
  let path = if committed.save_path == "" {
    default_write_save_path()
  } else {
    committed.save_path
  }
  match save(path, bytes) {
    Ok(_) =>
      {
        ..model,
        kind: MoWrite,
        write_state: {
          ..committed,
          dirty: false,
          source_path: if committed.source_path == "" {
            path
          } else {
            committed.source_path
          },
          save_path: path,
          status: "已保存到 " + path,
          error: None,
        },
      }
    Err(message) =>
      invalid_write_state(
        { ..model, write_state: committed, },
        "保存失败",
        message,
      )
  }
}

///|
fn save_active_document(
  model : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  match model.kind {
    MoSlide => save_document(model, save)
    MoSheet =>
      save_sheet_document(
        {
          ..model,
          sheet_state: commit_formula_if_dirty(
            commit_cell_edit(model.sheet_state),
          ),
        },
        save,
      )
    MoWrite => save_write_document(model, save)
  }
}

///|
fn save_document(
  model : Model,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
) -> Model {
  let model = model.commit_pending_edits()
  if model.has_pending_edit() {
    return model
  }
  match model.document {
    None =>
      invalid_state(model, "没有可保存的演示", "document is not loaded")
    Some(document) => {
      let bytes = document.save() catch {
        error =>
          return invalid_state(model, "序列化失败", error.to_string())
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
        Err(message) => invalid_state(model, "保存失败", message)
      }
    }
  }
}

///|
fn Model::clear_pending_save(self : Model) -> Model {
  { ..self, pending_save_path: "", pending_save_kind: None, }
}

///|
fn Model::set_file_status(self : Model, status : String) -> Model {
  match self.kind {
    MoSlide => { ..self, status, error: None, }
    MoSheet =>
      { ..self, sheet_state: { ..self.sheet_state, status, error: None, }, }
    MoWrite =>
      { ..self, write_state: { ..self.write_state, status, error: None, }, }
  }
}

///|
fn Model::set_file_error(
  self : Model,
  status : String,
  error : String,
) -> Model {
  match self.kind {
    MoSlide => invalid_state(self, status, error)
    MoSheet => invalid_sheet_state(self, status, error)
    MoWrite => invalid_write_state(self, status, error)
  }
}

///|
fn service_error_text(error : @services.ServiceError) -> String {
  if error.code == "" {
    error.message
  } else {
    error.code + ": " + error.message
  }
}

///|
fn save_as_extension(kind : DocKind) -> String {
  match kind {
    MoSlide => "pptx"
    MoSheet => "xlsx"
    MoWrite => "docx"
  }
}

///|
fn replace_file_extension(name : String, extension : String) -> String {
  let chars = name.to_array()
  let mut dot = -1
  for index, ch in chars {
    if ch == '/' || ch == '\\' {
      dot = -1
    } else if ch == '.' {
      dot = index
    }
  }
  let stem = if dot > 0 { String::from_array(chars[0:dot]) } else { name }
  let stem = if stem == "" { "mooffice-file" } else { stem }
  stem + "." + extension
}

///|
fn Model::save_as_default_name(self : Model) -> String {
  let name = ui_basename(self.save_path_value())
  replace_file_extension(name, save_as_extension(self.kind))
}

///|
fn Model::open_document_bytes(
  self : Model,
  path : String,
  bytes : Bytes,
) -> Result[Model, String] {
  let lower = path.to_lower()
  if lower.has_suffix(".pptx") {
    let document = @engine.PptxDocument::load(bytes.to_fixedarray()) catch {
      error => return Err("PPTX 解析失败：" + error.to_string())
    }
    return Ok(load_document(self, document, path, path, "已打开 " + path))
  }
  if lower.has_suffix(".xlsx") || lower.has_suffix(".xlsm") {
    let workbook = @xlsx_engine.MoWorkbook::load(bytes.to_fixedarray()) catch {
      error => return Err("XLSX 解析失败：" + error.to_string())
    }
    return Ok(
      load_sheet_document(self, workbook, path, path, "已打开 " + path),
    )
  }
  if lower.has_suffix(".docx") {
    let doc = @docx_engine.MoDoc::load(bytes.to_fixedarray()) catch {
      error => return Err("DOCX 解析失败：" + error.to_string())
    }
    return Ok(load_write_document(self, doc, path, path, "已打开 " + path))
  }
  Err(
    "不支持的文件类型：" +
    path +
    "（仅支持 pptx、xlsx、xlsm、docx）",
  )
}

///|
fn Model::serialize_for_save_as(
  self : Model,
) -> (Model, Result[FixedArray[Byte], String]) {
  match self.kind {
    MoSlide => {
      let committed = self.commit_pending_edits()
      if committed.has_pending_edit() {
        return (
          committed,
          Err("当前文本编辑尚未提交，无法另存为"),
        )
      }
      let document = match committed.document {
        None => return (committed, Err("没有可保存的演示"))
        Some(document) => document
      }
      let bytes = document.save() catch {
        error => return (committed, Err(error.to_string()))
      }
      (committed, Ok(bytes))
    }
    MoSheet => {
      let state = commit_formula_if_dirty(commit_cell_edit(self.sheet_state))
      let committed = { ..self, sheet_state: state, }
      let workbook = match state.workbook {
        None => return (committed, Err("没有可保存的 XLSX 文档"))
        Some(workbook) => workbook
      }
      let bytes = workbook.save() catch {
        error => return (committed, Err(error.to_string()))
      }
      (committed, Ok(bytes))
    }
    MoWrite => {
      let state = commit_all_write_edits_state(self.write_state)
      let committed = { ..self, write_state: state, }
      if state.edit_open {
        return (committed, Err("段落仍在编辑中，无法另存为"))
      }
      if state.hf_editing {
        return (committed, Err("页眉页脚仍在编辑中，无法另存为"))
      }
      let doc = match state.doc {
        None => return (committed, Err("没有可保存的 DOCX 文档"))
        Some(doc) => doc
      }
      let bytes = doc.save() catch {
        error => return (committed, Err(error.to_string()))
      }
      (committed, Ok(bytes))
    }
  }
}

///|
fn Model::pending_save_matches(self : Model, path : String) -> Bool {
  if self.pending_save_path != path {
    false
  } else {
    match self.pending_save_kind {
      Some(kind) => kind == self.kind
      None => false
    }
  }
}

///|
fn Model::finish_pending_save(self : Model, path : String) -> Model {
  let next = match self.kind {
    MoSlide =>
      {
        ..self,
        dirty: false,
        source_path: if self.source_path == "" {
          path
        } else {
          self.source_path
        },
        save_path: path,
        status: "已另存为 " + path,
        error: None,
      }
    MoSheet =>
      {
        ..self,
        sheet_state: {
          ..self.sheet_state,
          dirty: false,
          source_path: if self.sheet_state.source_path == "" {
            path
          } else {
            self.sheet_state.source_path
          },
          save_path: path,
          status: "已另存为 " + path,
          error: None,
        },
      }
    MoWrite =>
      {
        ..self,
        write_state: {
          ..self.write_state,
          dirty: false,
          source_path: if self.write_state.source_path == "" {
            path
          } else {
            self.write_state.source_path
          },
          save_path: path,
          status: "已另存为 " + path,
          error: None,
        },
      }
  }
  next.clear_pending_save()
}

///|
fn open_file_requested(
  model : Model,
  services : @services.AppServices,
) -> (Model, @moui.Effect[Msg]) {
  let next = model
    .clear_pending_save()
    .set_file_status("请选择要打开的文件…")
  let effect = services
    .files()
    .open_file(
      options=@services.FileDialogOptions::new(title="打开文件", filters=[
        "pptx", "xlsx", "xlsm", "docx",
      ]),
    )
    .effect(map=result => FileOpenPicked(result))
  (next, effect)
}

///|
fn file_open_picked(
  model : Model,
  result : @services.ServiceTaskResult[String],
  services : @services.AppServices,
) -> (Model, @moui.Effect[Msg]) {
  match result {
    Success(path) =>
      if path == "" {
        (
          model.set_file_error(
            "打开文件失败", "文件对话框返回了空路径",
          ),
          @moui.Effect::none(),
        )
      } else {
        let next = model.set_file_status("正在读取 " + path + "…")
        let effect = services
          .files()
          .read_bytes(path)
          .effect(map=result => FileReadCompleted(path, result))
        (next, effect)
      }
    Failure(error) =>
      (
        model.set_file_error(
          "打开文件对话框不可用",
          service_error_text(error),
        ),
        @moui.Effect::none(),
      )
    Cancelled =>
      (
        model.set_file_error("已取消打开", "文件选择已取消"),
        @moui.Effect::none(),
      )
  }
}

///|
fn file_read_completed(
  model : Model,
  path : String,
  result : @services.ServiceTaskResult[Bytes],
) -> (Model, @moui.Effect[Msg]) {
  match result {
    Success(bytes) =>
      match model.open_document_bytes(path, bytes) {
        Ok(opened) => (opened, @moui.Effect::none())
        Err(message) =>
          (
            model.set_file_error("打开文件失败", message),
            @moui.Effect::none(),
          )
      }
    Failure(error) =>
      (
        model.set_file_error("读取文件失败", service_error_text(error)),
        @moui.Effect::none(),
      )
    Cancelled =>
      (
        model.set_file_error("已取消读取", "读取 " + path + " 已取消"),
        @moui.Effect::none(),
      )
  }
}

///|
fn save_file_as_requested(
  model : Model,
  services : @services.AppServices,
) -> (Model, @moui.Effect[Msg]) {
  let extension = save_as_extension(model.kind)
  let next = model
    .clear_pending_save()
    .set_file_status("请选择另存为位置…")
  let effect = services
    .files()
    .save_file(
      options=@services.FileDialogOptions::new(
        title="另存为",
        filters=[extension],
        default_name=Some(model.save_as_default_name()),
      ),
    )
    .effect(map=result => FileSavePicked(result))
  (next, effect)
}

///|
fn file_save_picked(
  model : Model,
  result : @services.ServiceTaskResult[String],
  services : @services.AppServices,
) -> (Model, @moui.Effect[Msg]) {
  match result {
    Success(path) =>
      if path == "" {
        (
          model.set_file_error(
            "另存为失败", "文件对话框返回了空路径",
          ),
          @moui.Effect::none(),
        )
      } else {
        let (committed, payload) = model.serialize_for_save_as()
        match payload {
          Err(message) =>
            (
              committed.set_file_error("序列化失败", message),
              @moui.Effect::none(),
            )
          Ok(bytes) => {
            let next = {
              ..committed.set_file_status("正在写入 " + path + "…"),
              pending_save_path: path,
              pending_save_kind: Some(committed.kind),
            }
            let effect = services
              .files()
              .write_bytes(path, Bytes::from_array(bytes))
              .effect(map=result => FileWriteCompleted(path, result))
            (next, effect)
          }
        }
      }
    Failure(error) =>
      (
        model.set_file_error(
          "另存为对话框不可用",
          service_error_text(error),
        ),
        @moui.Effect::none(),
      )
    Cancelled =>
      (
        model.set_file_error(
          "已取消另存为", "保存位置选择已取消",
        ),
        @moui.Effect::none(),
      )
  }
}

///|
fn file_write_completed(
  model : Model,
  path : String,
  result : @services.ServiceTaskResult[Unit],
) -> (Model, @moui.Effect[Msg]) {
  let matches_pending = model.pending_save_matches(path)
  match result {
    Success(_) =>
      if matches_pending {
        (model.finish_pending_save(path), @moui.Effect::none())
      } else {
        (
          model
          .clear_pending_save()
          .set_file_status(
            "文件已写入 " + path + "，当前文档未改变保存状态",
          ),
          @moui.Effect::none(),
        )
      }
    Failure(error) => {
      let next = model.clear_pending_save()
      (
        next.set_file_error("另存为失败", service_error_text(error)),
        @moui.Effect::none(),
      )
    }
    Cancelled => {
      let next = model.clear_pending_save()
      (
        next.set_file_error("已取消写入", "写入 " + path + " 已取消"),
        @moui.Effect::none(),
      )
    }
  }
}

///|
pub fn update_with_services(
  model : Model,
  message : Msg,
  save : (String, FixedArray[Byte]) -> Result[Unit, String],
  services : @services.AppServices,
) -> (Model, @moui.Effect[Msg]) {
  match message {
    OpenFileRequested => open_file_requested(model, services)
    FileOpenPicked(result) => file_open_picked(model, result, services)
    FileReadCompleted(path, result) => file_read_completed(model, path, result)
    SaveFileAsRequested => save_file_as_requested(model, services)
    FileSavePicked(result) => file_save_picked(model, result, services)
    FileWriteCompleted(path, result) =>
      file_write_completed(model, path, result)
    _ => (update_with_save(model, message, save), @moui.Effect::none())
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
    LoadSheetDemo => model.load_sheet_demo()
    LoadSheetBytes(bytes) => model.load_sheet_initial_bytes(bytes, "")
    LoadWriteDemo => model.load_write_demo()
    LoadWriteM3Demo => model.load_write_m3_demo()
    LoadWriteM4Demo => model.load_write_m4_demo()
    LoadWriteM5Demo => model.load_write_m5_demo()
    LoadWriteBytes(bytes) => model.load_write_initial_bytes(bytes, "")
    SwitchDocument(kind) =>
      { ..model.switch_document(kind), ui_ribbon_tab: 0, ui_ribbon_hover: "", }
    ToggleUiDetails => { ..model, ui_details_open: !model.ui_details_open, }
    SelectRibbonTab(tab) => { ..model, ui_ribbon_tab: tab, }
    RibbonHover(id, hovered) =>
      {
        ..model,
        ui_ribbon_hover: if hovered {
          id
        } else if model.ui_ribbon_hover == id {
          ""
        } else {
          model.ui_ribbon_hover
        },
      }
    SelectSheet(index) => model.select_sheet(index)
    SelectCell(row, col) => model.select_sheet_cell(row, col)
    SheetPointer(input) => model.sheet_pointer(input)
    SheetKey(input) => model.sheet_keyboard(input)
    SheetScroll(dx, dy) => model.sheet_scroll(dx, dy)
    SheetZoomBy(delta) => model.sheet_zoom_by(delta)
    SheetCopy => model.sheet_copy_or_cut(false)
    SheetCut => model.sheet_copy_or_cut(true)
    SheetPaste => model.sheet_paste()
    SheetFormat(edit) =>
      model.sheet_apply_style(edit, sheet_style_edit_label(edit))
    SheetSetNumberFormat(format) => model.sheet_set_number_format(format)
    SheetNumberFormatExpanded(open) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, number_format_open: open, },
      }
    SheetAddSheet => model.sheet_add()
    SheetDeleteSheet => model.sheet_delete()
    StartSheetRename =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: start_sheet_rename_state(model.sheet_state),
      }
    SheetRenameDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, rename_draft: text, },
      }
    CommitSheetRename =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: commit_sheet_rename(model.sheet_state),
      }
    CancelSheetRename =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          rename_open: false,
          rename_draft: "",
          status: "已取消工作表重命名",
          error: None,
        },
      }
    SheetSetRowHeight(row, height) => model.sheet_set_row_height(row, height)
    SheetSetColWidth(col, width) => model.sheet_set_col_width(col, width)
    SheetInsertChart(kind) => model.sheet_insert_chart(kind)
    SheetSelectChart(index) => model.sheet_select_chart(index)
    SheetDeleteChart => model.sheet_delete_chart()
    SheetToggleCfPanel(open) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, cf_panel_open: open, },
      }
    SheetToggleFreezePanel(open) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, freeze_panel_open: open, },
      }
    SheetCfThresholdDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, cf_threshold_draft: text, },
      }
    SheetCfThreshold2DraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, cf_threshold2_draft: text, },
      }
    SheetCfFillDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, cf_fill_draft: text, },
      }
    SheetCfFontDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, cf_font_draft: text, },
      }
    SheetApplyDataBar =>
      model.sheet_apply_conditional_format(
        @xlsx_engine.MoApplyDataBar("638EC6"),
        "数据条",
      )
    SheetApplyColorScale =>
      model.sheet_apply_conditional_format(
        @xlsx_engine.MoApplyColorScale("F8696B", "FFEB84", "63BE7B"),
        "红-黄-绿色阶",
      )
    SheetApplyIconSet =>
      model.sheet_apply_conditional_format(
        @xlsx_engine.MoApplyIconSet("3TrafficLights1"),
        "三级图标集",
      )
    SheetApplyCellIs(operator) => model.sheet_apply_cell_is(operator)
    SheetClearConditionalFormats => model.sheet_clear_conditional_formats()
    SheetFreezeRows =>
      model.sheet_apply_freeze(
        model.sheet_state.selected_row - 1,
        model.sheet_freeze_panes().frozen_cols,
        "",
        "冻结当前行以上",
      )
    SheetFreezeCols =>
      model.sheet_apply_freeze(
        model.sheet_freeze_panes().frozen_rows,
        model.sheet_state.selected_col - 1,
        "",
        "冻结当前列以左",
      )
    SheetFreezeAtCell =>
      model.sheet_apply_freeze(
        model.sheet_state.selected_row - 1,
        model.sheet_state.selected_col - 1,
        @xlsx_engine.MoCellAddress::new(
          model.sheet_state.selected_row,
          model.sheet_state.selected_col,
        ).ref_name(),
        "冻结到当前单元格",
      )
    SheetUnfreezePanes => model.sheet_apply_freeze(0, 0, "", "取消冻结")
    SheetMergeCells => model.sheet_merge_cells()
    SheetUnmergeCells => model.sheet_unmerge_cells()
    SheetToggleValidationPanel(open) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: refresh_m4_panel_drafts({
          ..model.sheet_state,
          validation_panel_open: open,
        }),
      }
    SheetToggleCommentPanel(open) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: refresh_m4_panel_drafts({
          ..model.sheet_state,
          comment_panel_open: open,
        }),
      }
    SheetValidationItemsDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, validation_items_draft: text, },
      }
    SheetToggleValidationAllowBlank =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          validation_allow_blank: !model.sheet_state.validation_allow_blank,
        },
      }
    SheetApplyListValidation => model.sheet_apply_list_validation()
    SheetClearListValidation => model.sheet_clear_list_validations()
    SheetCommentAuthorDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, comment_author_draft: text, },
      }
    SheetCommentTextDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, comment_text_draft: text, },
      }
    SheetAddComment => model.sheet_add_comment()
    SheetReplaceComment => model.sheet_replace_comment()
    SheetDeleteComment => model.sheet_delete_comment()
    SheetToggleFindPanel(open) => model.sheet_m5_toggle_find_panel(open)
    SheetFindQueryChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: {
            ..model.sheet_state.m5,
            find_query: text,
            find_results: [],
            find_count: 0,
            find_status: if text == "" {
              "请输入查找内容"
            } else {
              "查找内容已更新；点击下一处开始"
            },
          },
          status: "查找内容已更新",
          error: None,
        },
      }
    SheetReplaceDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: { ..model.sheet_state.m5, find_replacement: text, },
        },
      }
    SheetToggleFindMatchCase =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: {
            ..model.sheet_state.m5,
            find_match_case: !model.sheet_state.m5.find_match_case,
          },
          status: "查找匹配大小写已切换",
          error: None,
        },
      }
    SheetToggleFindWholeCell =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: {
            ..model.sheet_state.m5,
            find_whole_cell: !model.sheet_state.m5.find_whole_cell,
          },
          status: "查找整格匹配已切换",
          error: None,
        },
      }
    SheetToggleFindIncludeFormulas =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: {
            ..model.sheet_state.m5,
            find_include_formulas: !model.sheet_state.m5.find_include_formulas,
          },
          status: "查找公式文本开关已切换",
          error: None,
        },
      }
    SheetToggleFindScope =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: {
            ..model.sheet_state.m5,
            find_scope_selection: !model.sheet_state.m5.find_scope_selection,
          },
          status: if !model.sheet_state.m5.find_scope_selection {
            "查找范围：当前选区"
          } else {
            "查找范围：当前表 used range"
          },
          error: None,
        },
      }
    SheetFindNext => model.sheet_m5_find_next(true)
    SheetFindPrevious => model.sheet_m5_find_next(false)
    SheetReplaceCurrent => model.sheet_m5_replace_current()
    SheetReplaceAll => model.sheet_m5_replace_all()
    SheetToggleSortPanel(open) => model.sheet_m5_toggle_sort_panel(open)
    SheetSortPickerExpanded(open) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: { ..model.sheet_state.m5, sort_picker_open: open, },
        },
      }
    SheetSortKeyChanged(column) => model.sheet_m5_select_sort_key(column)
    SheetToggleSortHeader =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: {
            ..model.sheet_state.m5,
            sort_has_header: !model.sheet_state.m5.sort_has_header,
          },
          status: "排序表头开关已切换",
          error: None,
        },
      }
    SheetSortAscending =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: { ..model.sheet_state.m5, sort_ascending: true, },
          status: "排序方向：升序",
          error: None,
        },
      }
    SheetSortDescending =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: { ..model.sheet_state.m5, sort_ascending: false, },
          status: "排序方向：降序",
          error: None,
        },
      }
    SheetApplySort => model.sheet_m5_sort(model.sheet_state.m5.sort_ascending)
    SheetToggleFilterPanel(open) => model.sheet_m5_toggle_filter_panel(open)
    SheetFilterPickerExpanded(open) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          m5: { ..model.sheet_state.m5, filter_picker_open: open, },
        },
      }
    SheetFilterColumnChanged(column) =>
      model.sheet_m5_select_filter_column(column)
    SheetToggleFilterValue(value) => model.sheet_m5_toggle_filter_value(value)
    SheetSelectAllFilterValues => model.sheet_m5_select_all_filter_values()
    SheetApplyFilter => model.sheet_m5_apply_filter()
    SheetClearFilter => model.sheet_m5_clear_filter()
    SelectWritePage(index) => model.select_write_page(index)
    SelectWriteParagraph(index) => model.select_write_paragraph(index)
    SelectWriteCell(table_index, row, column) =>
      model.select_write_cell(table_index, row, column)
    SelectWriteRun(paragraph_index, run_index) =>
      model.select_write_run(paragraph_index, run_index)
    WritePointer(input) => model.write_pointer(input)
    WriteKey(input) => model.write_keyboard(input)
    WriteZoomBy(delta) => model.write_zoom_by(delta)
    StartWriteParagraphEdit =>
      {
        ..model,
        kind: MoWrite,
        write_state: start_write_edit_state(model.write_state),
      }
    WriteDraftChanged(text) =>
      {
        ..model,
        kind: MoWrite,
        write_state: { ..model.write_state, edit_draft: text, },
      }
    CommitWriteParagraph =>
      {
        ..model,
        kind: MoWrite,
        write_state: commit_write_edit_state(model.write_state),
      }
    CancelWriteParagraphEdit =>
      {
        ..model,
        kind: MoWrite,
        write_state: cancel_write_edit_state(model.write_state),
      }
    WriteToggleBold => model.write_toggle_bold()
    WriteToggleItalic => model.write_toggle_italic()
    WriteToggleUnderline => model.write_toggle_underline()
    WriteSetFontSize(size_pt) => model.write_set_font_size(size_pt)
    WriteSetColor(color) => model.write_set_color(color)
    WriteSetAlignment(align) => model.write_set_alignment(align)
    InsertWriteParagraph => model.insert_write_paragraph()
    DeleteWriteParagraph => model.delete_write_paragraph()
    ToggleWriteTextInspector => model.toggle_write_text_inspector()
    ToggleWritePageSetup =>
      {
        ..model,
        kind: MoWrite,
        write_state: toggle_write_m3_panel_state(
          model.write_state,
          WriteM3PageSetup,
        ),
      }
    ToggleWriteHeaderFooter =>
      {
        ..model,
        kind: MoWrite,
        write_state: toggle_write_m3_panel_state(
          model.write_state,
          WriteM3HeaderFooter,
        ),
      }
    WriteSelectHeaderFooterKind(kind) =>
      {
        ..model,
        kind: MoWrite,
        write_state: select_write_hf_kind_state(model.write_state, kind),
      }
    WriteSelectHeaderFooterVariant(variant) =>
      {
        ..model,
        kind: MoWrite,
        write_state: select_write_hf_variant_state(model.write_state, variant),
      }
    StartWriteHeaderFooterEdit =>
      {
        ..model,
        kind: MoWrite,
        write_state: start_write_header_footer_edit_state(model.write_state),
      }
    WriteHeaderFooterDraftChanged(text) =>
      {
        ..model,
        kind: MoWrite,
        write_state: { ..model.write_state, hf_draft: text, },
      }
    CommitWriteHeaderFooter =>
      {
        ..model,
        kind: MoWrite,
        write_state: commit_header_footer_edit_state(model.write_state),
      }
    CancelWriteHeaderFooterEdit =>
      {
        ..model,
        kind: MoWrite,
        write_state: cancel_write_header_footer_edit_state(model.write_state),
      }
    WriteSetPaper(paper) =>
      {
        ..model,
        kind: MoWrite,
        write_state: apply_write_page_setup_state(
          model.write_state,
          paper,
          write_current_page_setup(model.write_state).orientation,
          false,
        ),
      }
    WriteSetOrientation(orientation) =>
      {
        ..model,
        kind: MoWrite,
        write_state: apply_write_page_setup_state(
          model.write_state,
          write_current_page_setup(model.write_state).paper,
          orientation,
          false,
        ),
      }
    WritePageSetupDraftChanged(field, text) => {
      let state = model.write_state
      let next = match field {
        WriteSetupTop => { ..state, setup_top_draft: text, }
        WriteSetupRight => { ..state, setup_right_draft: text, }
        WriteSetupBottom => { ..state, setup_bottom_draft: text, }
        WriteSetupLeft => { ..state, setup_left_draft: text, }
        WriteSetupHeader => { ..state, setup_header_draft: text, }
        WriteSetupFooter => { ..state, setup_footer_draft: text, }
      }
      { ..model, kind: MoWrite, write_state: next, }
    }
    WriteApplyPageSetup => {
      let setup = match model.write_state.doc {
        Some(doc) => doc.page_setup()
        None => @docx_engine.MoPageSetup::default()
      }
      {
        ..model,
        kind: MoWrite,
        write_state: apply_write_page_setup_state(
          model.write_state,
          setup.paper,
          setup.orientation,
          true,
        ),
      }
    }
    InsertWritePageBreak =>
      {
        ..model,
        kind: MoWrite,
        write_state: insert_write_page_break_state(model.write_state),
      }
    DeleteWritePageBreak =>
      {
        ..model,
        kind: MoWrite,
        write_state: delete_write_page_break_state(model.write_state),
      }
    SelectWritePageBreak(index) =>
      {
        ..model,
        kind: MoWrite,
        write_state: select_write_page_break_state(model.write_state, index),
      }
    ToggleWriteStructurePanel =>
      {
        ..model,
        kind: MoWrite,
        write_state: toggle_write_structure_panel_state(model.write_state),
      }
    ToggleWriteFormatPanel =>
      {
        ..model,
        kind: MoWrite,
        write_state: toggle_write_format_panel_state(model.write_state),
      }
    WriteInsertRowAbove =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_insert_row_state(model.write_state, true),
      }
    WriteInsertRowBelow =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_insert_row_state(model.write_state, false),
      }
    WriteInsertColumnLeft =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_insert_column_state(model.write_state, true),
      }
    WriteInsertColumnRight =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_insert_column_state(model.write_state, false),
      }
    WriteDeleteRow =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_delete_row_state(model.write_state),
      }
    WriteDeleteColumn =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_delete_column_state(model.write_state),
      }
    WriteColumnWidthDraftChanged(text) =>
      {
        ..model,
        kind: MoWrite,
        write_state: { ..model.write_state, col_width_draft: text, },
      }
    WriteRowHeightDraftChanged(text) =>
      {
        ..model,
        kind: MoWrite,
        write_state: { ..model.write_state, row_height_draft: text, },
      }
    WriteRowHeightRuleChanged(rule) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_row_height_rule_state(model.write_state, rule),
      }
    WriteApplyColumnWidth =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_apply_column_width_state(model.write_state),
      }
    WriteApplyRowHeight =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_apply_row_height_state(model.write_state),
      }
    WriteSetMergeAnchor =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_merge_anchor_state(model.write_state),
      }
    WriteMergeCells =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_merge_cells_state(model.write_state),
      }
    WriteSplitCell =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_split_cell_state(model.write_state),
      }
    WriteSetMergePolicy(policy) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_merge_policy_state(model.write_state, policy),
      }
    WriteSetCellShading(color) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_cell_shading_state(model.write_state, color),
      }
    WriteSetCellBorders(update) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_cell_borders_state(model.write_state, update),
      }
    WriteSetCellBorderSide(side) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_cell_border_side_state(model.write_state, side),
      }
    WriteClearCellBorders =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_clear_cell_borders_state(model.write_state),
      }
    WriteSetCellHorizontalAlignment(align) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_cell_horizontal_alignment_state(
          model.write_state,
          align,
        ),
      }
    WriteSetCellVerticalAlignment(align) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_set_cell_vertical_alignment_state(
          model.write_state,
          align,
        ),
      }
    ToggleWriteFindPanel =>
      {
        ..model,
        kind: MoWrite,
        write_state: toggle_write_find_panel_state(model.write_state),
      }
    ToggleWriteStatsPanel =>
      {
        ..model,
        kind: MoWrite,
        write_state: toggle_write_stats_panel_state(model.write_state),
      }
    WriteFindQueryChanged(text) =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_find_query_changed_state(model.write_state, text),
      }
    WriteFindReplacementChanged(text) =>
      {
        ..model,
        kind: MoWrite,
        write_state: { ..model.write_state, m5_find_replacement: text, },
      }
    WriteToggleFindMatchCase =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_find_option_toggle_state(
          model.write_state,
          WriteFindMatchCase,
        ),
      }
    WriteToggleFindWholeWord =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_find_option_toggle_state(
          model.write_state,
          WriteFindWholeWord,
        ),
      }
    WriteToggleFindScopeSelection =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_find_option_toggle_state(
          model.write_state,
          WriteFindScopeSelection,
        ),
      }
    WriteToggleFindIncludeTables =>
      {
        ..model,
        kind: MoWrite,
        write_state: write_find_option_toggle_state(
          model.write_state,
          WriteFindIncludeTables,
        ),
      }
    WriteFindNext => model.write_find_move(true)
    WriteFindPrevious => model.write_find_move(false)
    WriteReplaceCurrent => model.write_replace_current()
    WriteReplaceAll => model.write_replace_all()
    WritePageJumpDraftChanged(text) =>
      {
        ..model,
        kind: MoWrite,
        write_state: { ..model.write_state, m5_page_jump_draft: text, },
      }
    WriteJumpPage => model.write_jump_page()
    StartCellEdit =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: start_cell_edit_state(model.sheet_state, ""),
      }
    CellDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, edit_draft: text, },
      }
    CommitCell =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: commit_cell_edit(model.sheet_state),
      }
    CancelCellEdit =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: {
          ..model.sheet_state,
          edit_open: false,
          edit_draft: "",
          status: "已取消单元格编辑",
          error: None,
        },
      }
    FormulaDraftChanged(text) =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: { ..model.sheet_state, formula_draft: text, },
      }
    CommitFormula =>
      {
        ..model,
        kind: MoSheet,
        sheet_state: commit_formula_edit(model.sheet_state),
      }
    SelectSlide(index) => model.select_slide(index)
    CanvasPointer(input) => model.pointer(input)
    CanvasKey(input) => model.keyboard(input)
    CanvasDoubleTap => model.canvas_double_tap()
    ClearSelection => model.clear_selection()
    DeleteSelected => model.delete_selected()
    NudgeSelected(dx, dy) => model.nudge(dx, dy)
    DuplicateShape => model.duplicate_selected()
    BringForward => model.change_z(true)
    SendBackward => model.change_z(false)
    StartTitleEdit => model.start_title_edit_compat()
    StartTextEditSelected => model.start_text_edit_selected()
    StartRunEditSelected => model.start_run_edit_selected()
    TextDraftChanged(text) => { ..model, edit_draft: text, }
    TitleDraftChanged(text) => { ..model, edit_draft: text, }
    CommitTitle => model.commit_text()
    CommitText => model.commit_text()
    CommitTextAndNewParagraph => model.commit_text_and_new_paragraph()
    CancelTitleEdit => model.cancel_text_edit()
    CancelTextEdit => model.cancel_text_edit()
    SelectRun(paragraph_index, run_index) =>
      model.select_run(paragraph_index, run_index)
    RunDraftChanged(text) => { ..model, run_draft: text, }
    CommitRunDraft => {
      let committed = model.commit_pending_edits()
      if committed.edit_open {
        committed
      } else {
        committed.commit_run_draft()
      }
    }
    CancelRunDraft => model.cancel_run_draft()
    ToggleTextInspector => model.toggle_text_inspector()
    ToggleBold => model.toggle_bold()
    ToggleItalic => model.toggle_italic()
    ToggleUnderline => model.toggle_underline()
    ChangeFontSize(delta) => model.change_font_size(delta)
    SetTextColor(preset) => model.set_text_color(preset)
    SetAlignment(align) => model.set_alignment(align)
    InsertShape(kind) => model.insert_shape(kind)
    InsertPicture => model.insert_picture()
    InsertChart(kind) => model.insert_chart(kind)
    ToggleChartInspector => model.toggle_chart_inspector()
    ToggleTransitionInspector => model.toggle_transition_inspector()
    ToggleNotesInspector => model.toggle_notes_inspector()
    ChartTitleDraftChanged(text) => model.update_chart_title(text)
    ChartCategoryDraftChanged(index, text) =>
      model.update_chart_category(index, text)
    ChartSeriesLabelDraftChanged(index, text) =>
      model.update_chart_series_label(index, text)
    ChartSeriesValueDraftChanged(series_index, value_index, text) =>
      model.update_chart_series_value(series_index, value_index, text)
    AddChartCategory => model.add_chart_category()
    DeleteChartCategory(index) => model.delete_chart_category(index)
    AddChartSeries => model.add_chart_series()
    DeleteChartSeries(index) => model.delete_chart_series(index)
    CommitChartData => model.commit_chart_data()
    CancelChartData => model.cancel_chart_data()
    SetTransition(kind) => model.set_transition_kind(kind)
    SetTransitionDirection(direction) =>
      model.set_transition_direction(direction)
    SetTransitionSpeed(speed) => model.set_transition_speed(speed)
    SetTransitionAdvance(seconds) => model.set_transition_advance(seconds)
    ToggleTransitionClick => model.toggle_transition_click()
    NotesDraftChanged(text) => {
      let dirty = match model.current_slide() {
        Some(slide) => slide.notes.plain_text() != text
        None => true
      }
      {
        ..model,
        notes_draft: text,
        notes_draft_slide: model.selected,
        notes_draft_dirty: dirty,
      }
    }
    CommitNotes => model.commit_notes()
    CancelNotes => model.cancel_notes()
    InsertTable => model.insert_table()
    ToggleTableInspector => model.toggle_table_inspector()
    ToggleAnimationInspector => model.toggle_animation_inspector()
    SelectTableCell(row, col) => model.select_table_cell(row, col)
    StartTableCellEdit => model.start_table_cell_edit()
    TableCellDraftChanged(text) => { ..model, cell_edit_draft: text, }
    CommitTableCell => model.commit_table_cell()
    CancelTableCellEdit => model.cancel_table_cell_edit()
    InsertTableRow => model.insert_table_row_at_selection()
    DeleteTableRow => model.delete_table_row_at_selection()
    InsertTableColumn => model.insert_table_column_at_selection()
    DeleteTableColumn => model.delete_table_column_at_selection()
    TableColumnWidthDraftChanged(text) =>
      { ..model, table_col_width_draft: text, }
    ApplyTableColumnWidth => model.apply_table_column_width()
    AnimationEffectChanged(effect) =>
      {
        ..model,
        animation_effect: effect,
        status: "动画效果已选择（尚未应用）",
        error: None,
      }
    AnimationStartChanged(start) =>
      {
        ..model,
        animation_start: start,
        status: "动画触发已选择（尚未应用）",
        error: None,
      }
    AnimationDurationDraftChanged(text) =>
      { ..model, animation_duration_draft: text, }
    AddAnimation => model.add_animation_to_selected()
    RemoveShapeAnimations => model.remove_selected_shape_animations()
    StartAnimationPreview => model.start_animation_preview()
    ExitAnimationPreview => model.exit_animation_preview()
    AnimationPreviewAdvance => model.animation_preview_advance()
    AnimationPreviewBack => model.animation_preview_back()
    AnimationPreviewRestart => model.animation_preview_restart()
    StartPresentation(from_start) => model.start_presentation(from_start)
    ExitPresentation => model.exit_presentation()
    PresentationKey(key) => model.presentation_keyboard(key)
    PresentationTick(delta_ms) => model.presentation_tick(delta_ms)
    PresentationAdvance => model.presentation_advance()
    PresentationBackward => model.presentation_backward()
    PresentationHome(final_step) => model.presentation_home(final_step)
    PresentationEnd(final_step) => model.presentation_end(final_step)
    PresentationToggleBlack => model.presentation_toggle_black()
    PresentationToggleNotes => model.presentation_toggle_notes()
    PresentationToggleFullscreen => model.presentation_toggle_fullscreen()
    PresentationSeek(slide, step, progress) =>
      model.presentation_seek(slide, step, progress)
    ExportPdf => model.export_pdf(save)
    AddSlide => model.add_slide()
    DuplicateSlide => model.duplicate_slide()
    DeleteSlide => model.delete_slide()
    MoveSlideUp => model.move_slide(-1)
    MoveSlideDown => model.move_slide(1)
    Undo =>
      match model.kind {
        MoSlide => model.undo_command()
        MoSheet => model.undo_sheet()
        MoWrite => model.undo_write()
      }
    Redo =>
      match model.kind {
        MoSlide => model.redo_command()
        MoSheet => model.redo_sheet()
        MoWrite => model.redo_write()
      }
    Save => save_active_document(model, save)
    OpenFileRequested =>
      model.set_file_error(
        "打开文件不可用", "当前 update 没有 AppEnvironment 文件服务",
      )
    SaveFileAsRequested =>
      model.set_file_error(
        "另存为不可用", "当前 update 没有 AppEnvironment 文件服务",
      )
    FileOpenPicked(_) =>
      model.set_file_error(
        "打开文件不可用", "文件选择结果没有对应的 AppEnvironment",
      )
    FileReadCompleted(_path, _result) =>
      model.set_file_error(
        "打开文件不可用", "文件读取结果没有对应的 AppEnvironment",
      )
    FileSavePicked(_) =>
      model.set_file_error(
        "另存为不可用", "保存位置结果没有对应的 AppEnvironment",
      )
    FileWriteCompleted(_path, _result) =>
      model.set_file_error(
        "另存为不可用", "文件写入结果没有对应的 AppEnvironment",
      )
  }
}

///|
pub fn update(model : Model, message : Msg) -> Model {
  update_with_save(model, message, (_path, _bytes) => {
    Err("当前程序没有配置文件写入器")
  })
}

///|
fn action_button(
  label : String,
  message : Msg,
  width : Double,
  enabled~ : Bool = true,
  variant~ : @views.ButtonVariant = @views.ButtonVariant::Outline,
) -> @moui.View[Msg] {
  @views.button(
    label,
    on_click=message,
    variant~,
    width~,
    height=32.0,
    ellipsis=true,
  ).disabled(disabled=!enabled)
}

///|
fn format_button(
  label : String,
  message : Msg,
  width : Double,
  active : Bool,
  enabled~ : Bool = true,
) -> @moui.View[Msg] {
  action_button(
    label,
    message,
    width,
    enabled~,
    variant=if active {
      @views.ButtonVariant::Tonal
    } else {
      @views.ButtonVariant::Outline
    },
  )
}

///|
fn workspace_title_tab(
  kind : DocKind,
  label : String,
  active : Bool,
  width : Double,
) -> @moui.View[Msg] {
  @views.container(
    @views.column(
      [
        @views.text(
          label,
          role=@views.TextRole::Control,
          width=(width - 8.0).max(32.0),
          height=25.0,
          align=@core.TextAlign::TextCenter,
          ellipsis=true,
        ).foreground(if active { ui_accent() } else { ui_text_muted() }),
        @views.container(
          @views.text(
            "",
            role=@views.TextRole::Caption,
            width=(width - 12.0).max(20.0),
            height=2.0,
          ),
          width=(width - 12.0).max(20.0),
          height=2.0,
          background=if active { ui_accent() } else { ui_transparent() },
          corner_radius=0.0,
          padding=0.0,
        ),
      ],
      spacing=1.0,
      justify=@views.MainAlign::End,
      align=@views.CrossAlign::Center,
    ),
    width~,
    height=34.0,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=0.0,
  )
  .on_tap(SwitchDocument(kind))
  .semantics_role(@core.SemanticsRole::Tab)
  .semantics_selected(selected=active)
  .semantics_description(label)
}

///|
fn ui_save_status_icon(model : Model) -> String {
  let label = ui_save_status_label(model)
  if label == "保存失败" {
    "alert-circle"
  } else if label == "未保存" || label == "保存中" {
    "circle-dot"
  } else {
    "check"
  }
}

///|
fn title_bar(model : Model, width : Double) -> @moui.View[Msg] {
  let narrow = ui_narrow(width)
  let compact = ui_compact(width)
  let brand_width = if narrow { 24.0 } else if compact { 66.0 } else { 84.0 }
  let tab_width = if narrow { 52.0 } else if compact { 60.0 } else { 72.0 }
  let switch_width = tab_width * 3.0
  let right_width = if narrow { 140.0 } else if compact { 150.0 } else { 158.0 }
  let document_width = (width -
  brand_width -
  switch_width -
  right_width -
  ui_gap_2xl() * 2.0).max(96.0)
  let save_label = ui_save_status_label(model)
  let brand = @views.row(
    [
      @views.container(
        @views.text(
          "M",
          role=@views.TextRole::Control,
          width=20.0,
          height=20.0,
          align=@core.TextAlign::TextCenter,
        ).foreground(@core.Color::white()),
        width=22.0,
        height=22.0,
        background=ui_accent(),
        corner_radius=3.0,
        padding=1.0,
      ),
      if narrow {
        @views.text("", role=@views.TextRole::Caption, width=0.0, height=0.0)
      } else {
        @views.text(
          "MoOffice",
          role=@views.TextRole::Control,
          width=(brand_width - 28.0).max(36.0),
          height=22.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(ui_text())
      },
    ],
    spacing=ui_gap_sm(),
    align=@views.CrossAlign::Center,
  )
  let tabs : Array[@moui.View[Msg]] = [
    workspace_title_tab(
      MoSlide,
      if narrow {
        "Slide"
      } else {
        "MoSlide"
      },
      model.kind == MoSlide,
      tab_width,
    ),
    workspace_title_tab(
      MoSheet,
      if narrow {
        "Sheet"
      } else {
        "MoSheet"
      },
      model.kind == MoSheet,
      tab_width,
    ),
    workspace_title_tab(
      MoWrite,
      if narrow {
        "Write"
      } else {
        "MoWrite"
      },
      model.kind == MoWrite,
      tab_width,
    ),
  ]
  @views.container(
    @views.column(
      [
        @views.container(
          @views.row(
            [
              @views.row([brand], spacing=0.0, align=@views.CrossAlign::Center).frame(
                width=brand_width,
                max_height=34.0,
              ),
              @views.row(tabs, spacing=0.0, align=@views.CrossAlign::End).frame(
                width=switch_width,
                max_height=34.0,
              ),
              @views.container(
                @views.column(
                  [
                    @views.text(
                      ui_truncate_chars(ui_document_display_name(model), 64),
                      role=@views.TextRole::Subtitle,
                      width=document_width,
                      height=19.0,
                      align=@core.TextAlign::TextStart,
                      ellipsis=true,
                    ).foreground(ui_text()),
                    @views.text(
                      ui_workspace_subtitle(model),
                      role=@views.TextRole::Caption,
                      width=document_width,
                      height=14.0,
                      align=@core.TextAlign::TextStart,
                      ellipsis=true,
                    ).foreground(ui_text_muted()),
                  ],
                  spacing=0.0,
                  align=@views.CrossAlign::Start,
                ),
                width=document_width,
                padding=0.0,
              ),
              @views.row(
                [
                  @views.row(
                    [
                      ui_icon(
                        ui_save_status_icon(model),
                        size=14.0,
                        color=ui_save_status_color(model),
                        stroke_width=1.7,
                        label=save_label,
                      ),
                      @views.text(
                        save_label,
                        role=@views.TextRole::Caption,
                        width=if narrow { 38.0 } else { 50.0 },
                        height=20.0,
                        align=@core.TextAlign::TextStart,
                        ellipsis=true,
                      ).foreground(ui_save_status_color(model)),
                    ],
                    spacing=ui_gap_xs(),
                    align=@views.CrossAlign::Center,
                  ),
                  @views.button(
                    "保存",
                    on_click=Save,
                    variant=@views.ButtonVariant::Primary,
                    icon=Some(@views.IconName::Save),
                    width=if narrow { 54.0 } else { 60.0 },
                    height=28.0,
                    ellipsis=true,
                  ),
                ],
                spacing=ui_gap_sm(),
                align=@views.CrossAlign::Center,
              ).frame(width=right_width, max_height=32.0),
            ],
            justify=@views.MainAlign::Between,
            align=@views.CrossAlign::Center,
          ).frame(width~, max_height=35.0),
          width~,
          height=37.0,
          padding=2.0,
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
    height=ui_title_height(),
    background=ui_surface(),
    padding=0.0,
  )
}

///|
fn slide_ribbon(model : Model, width : Double) -> @moui.View[Msg] {
  let compact = ui_compact_ribbon(width)
  let tab = ui_ribbon_selected_tab(model)
  let has_shape = model.selected_shape_id is Some(_)
  let can_slide_up = model.selected > 0
  let can_slide_down = model.selected + 1 < document_slide_count(model)
  let pdf_available = model.pdf_available_value()
  let text_shape = match model.selected_shape() {
    Some(shape) => shape_is_text(shape)
    None => false
  }
  let groups : Array[@moui.View[Msg]] = []
  if tab == 0 {
    let file_commands : Array[@moui.View[Msg]] = []
    if compact {
      file_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-open",
          "打开文件",
          "folder-open",
          OpenFileRequested,
          compact~,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-save",
          "保存",
          "save",
          Save,
          compact~,
          primary=true,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-save-as",
          "另存为",
          "file",
          SaveFileAsRequested,
          compact~,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-demo",
          "加载示例",
          "upload",
          LoadDemo,
          compact~,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-pdf",
          "导出 PDF",
          "download",
          ExportPdf,
          compact~,
          enabled=pdf_available,
        ),
      )
    } else {
      file_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-open",
          "打开文件",
          "folder-open",
          OpenFileRequested,
          large=true,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-save",
          "保存",
          "save",
          Save,
          large=true,
          primary=true,
        ),
      )
      file_commands.push(
        ui_ribbon_small_stack(
          [
            ui_ribbon_command_small(
              model,
              "slide-home-save-as",
              "另存为",
              "file",
              SaveFileAsRequested,
            ),
            ui_ribbon_command_small(
              model,
              "slide-home-demo",
              "加载示例",
              "upload",
              LoadDemo,
            ),
            ui_ribbon_command_small(
              model,
              "slide-home-pdf",
              "导出 PDF",
              "download",
              ExportPdf,
              enabled=pdf_available,
            ),
          ],
          104.0,
        ),
      )
    }
    groups.push(
      ui_ribbon_group(
        "文件",
        file_commands,
        if compact {
          182.0
        } else {
          242.0
        },
      ),
    )
    let edit_commands : Array[@moui.View[Msg]] = []
    if compact {
      edit_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-undo",
          "撤销",
          "arrow-left",
          Undo,
          compact~,
        ),
      )
      edit_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-redo",
          "重做",
          "arrow-right",
          Redo,
          compact~,
        ),
      )
      edit_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-edit",
          "编辑文本",
          "pencil",
          StartTextEditSelected,
          compact~,
        ),
      )
    } else {
      edit_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-undo",
          "撤销",
          "arrow-left",
          Undo,
          large=true,
        ),
      )
      edit_commands.push(
        ui_ribbon_command(
          model,
          "slide-home-redo",
          "重做",
          "arrow-right",
          Redo,
          large=true,
        ),
      )
      edit_commands.push(
        ui_ribbon_small_stack(
          [
            ui_ribbon_command_small(
              model,
              "slide-home-edit",
              "编辑文本",
              "pencil",
              StartTextEditSelected,
            ),
          ],
          104.0,
        ),
      )
    }
    groups.push(
      ui_ribbon_group(
        "编辑",
        edit_commands,
        if compact {
          106.0
        } else {
          218.0
        },
      ),
    )
    let current_run = model.current_format_run()
    let bold = match current_run {
      Some(run) => run.bold
      None => false
    }
    let italic = match current_run {
      Some(run) => run.italic
      None => false
    }
    let underline = match current_run {
      Some(run) => run.underline
      None => false
    }
    groups.push(
      ui_ribbon_group(
        "字体",
        [
          ui_format_toggle(
            model,
            "slide-fmt-bold",
            "B",
            ToggleBold,
            active=bold,
            enabled=text_shape,
          ),
          ui_format_toggle(
            model,
            "slide-fmt-italic",
            "I",
            ToggleItalic,
            active=italic,
            enabled=text_shape,
          ),
          ui_format_toggle(
            model,
            "slide-fmt-underline",
            "U",
            ToggleUnderline,
            active=underline,
            enabled=text_shape,
          ),
          ui_icon_toggle(
            model,
            "slide-fmt-smaller",
            "minus",
            "减小字号",
            ChangeFontSize(-2.0),
            width=30.0,
            enabled=text_shape,
          ),
          ui_icon_toggle(
            model,
            "slide-fmt-larger",
            "plus",
            "增大字号",
            ChangeFontSize(2.0),
            width=30.0,
            enabled=text_shape,
          ),
        ],
        if compact {
          152.0
        } else {
          162.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "颜色",
        [
          ui_color_toggle(
            model,
            "slide-fmt-black",
            "文字黑色",
            @core.Color::rgba(r=0.12, g=0.16, b=0.22),
            SetTextColor(0),
            enabled=text_shape,
          ),
          ui_color_toggle(
            model,
            "slide-fmt-red",
            "文字红色",
            @core.Color::rgba(r=0.78, g=0.13, b=0.18),
            SetTextColor(1),
            enabled=text_shape,
          ),
          ui_color_toggle(
            model,
            "slide-fmt-blue",
            "文字蓝色",
            @core.Color::rgba(r=0.05, g=0.38, b=0.78),
            SetTextColor(2),
            enabled=text_shape,
          ),
          ui_color_toggle(
            model,
            "slide-fmt-green",
            "文字绿色",
            @core.Color::rgba(r=0.05, g=0.55, b=0.34),
            SetTextColor(3),
            enabled=text_shape,
          ),
        ],
        if compact {
          114.0
        } else {
          120.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "段落",
        [
          ui_format_toggle(
            model,
            "slide-fmt-left",
            "左",
            SetAlignment(@engine.Left),
            enabled=text_shape,
          ),
          ui_format_toggle(
            model,
            "slide-fmt-center",
            "中",
            SetAlignment(@engine.Center),
            enabled=text_shape,
          ),
          ui_format_toggle(
            model,
            "slide-fmt-right",
            "右",
            SetAlignment(@engine.Right),
            enabled=text_shape,
          ),
        ],
        if compact {
          92.0
        } else {
          98.0
        },
      ),
    )
  } else if tab == 1 {
    groups.push(
      ui_ribbon_group(
        "插入",
        [
          ui_ribbon_command(
            model,
            "slide-insert-text",
            "文本框",
            "file-text",
            InsertShape(@engine.InsertTextBox),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-insert-table",
            "表格",
            "table",
            InsertTable,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-insert-image",
            "图片",
            "image",
            InsertPicture,
            compact~,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "形状",
        [
          ui_ribbon_command(
            model,
            "slide-insert-rect",
            "矩形",
            "square",
            InsertShape(@engine.InsertRectangle),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-insert-ellipse",
            "椭圆",
            "compass",
            InsertShape(@engine.InsertEllipse),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-insert-line",
            "线条",
            "minus",
            InsertShape(@engine.InsertLine),
            compact~,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "图表",
        [
          ui_ribbon_command(
            model,
            "slide-insert-bar",
            "柱图",
            "bar-chart-3",
            InsertChart(@engine.MoChartKind::Bar),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-insert-line-chart",
            "折线",
            "line-chart",
            InsertChart(@engine.MoChartKind::Line),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-insert-pie",
            "饼图",
            "pie-chart",
            InsertChart(@engine.MoChartKind::Pie),
            compact~,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
  } else if tab == 2 {
    groups.push(
      ui_ribbon_group(
        "属性",
        [
          ui_ribbon_command(
            model,
            "slide-ani-text",
            "文字",
            "pencil",
            ToggleTextInspector,
            compact~,
            selected=model.text_inspector_open(),
          ),
          ui_ribbon_command(
            model,
            "slide-ani-table",
            "表格",
            "table",
            ToggleTableInspector,
            compact~,
            selected=model.table_inspector_open,
          ),
          ui_ribbon_command(
            model,
            "slide-ani-chart",
            "图表",
            "pie-chart",
            ToggleChartInspector,
            compact~,
            selected=model.chart_inspector_open,
          ),
          ui_ribbon_command(
            model,
            "slide-ani-anim",
            "动画",
            "zap",
            ToggleAnimationInspector,
            compact~,
            selected=model.animation_inspector_open,
          ),
          ui_ribbon_command(
            model,
            "slide-ani-transition",
            "切换",
            "refresh-cw",
            ToggleTransitionInspector,
            compact~,
            selected=model.transition_inspector_open,
          ),
          ui_ribbon_command(
            model,
            "slide-ani-notes",
            "备注",
            "file-text",
            ToggleNotesInspector,
            compact~,
            selected=model.notes_inspector_open,
          ),
        ],
        if compact {
          220.0
        } else {
          376.0
        },
      ),
    )
  } else {
    groups.push(
      ui_ribbon_group(
        "演示",
        [
          ui_ribbon_command(
            model,
            "slide-present-all",
            "从头播放",
            "play",
            StartPresentation(true),
            compact~,
            large=true,
          ),
          ui_ribbon_command(
            model,
            "slide-present-current",
            "当前页",
            "maximize",
            StartPresentation(false),
            compact~,
            large=true,
          ),
        ],
        if compact {
          74.0
        } else {
          126.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "页面",
        [
          ui_ribbon_command(
            model,
            "slide-page-add",
            "加页",
            "plus",
            AddSlide,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-page-dup",
            "复页",
            "copy",
            DuplicateSlide,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "slide-page-del",
            "删页",
            "trash-2",
            DeleteSlide,
            compact~,
            enabled=document_slide_count(model) > 1,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "排列",
        [
          ui_ribbon_command(
            model,
            "slide-front",
            "前移",
            "arrow-right",
            BringForward,
            compact~,
            enabled=has_shape,
          ),
          ui_ribbon_command(
            model,
            "slide-back",
            "后移",
            "arrow-left",
            SendBackward,
            compact~,
            enabled=has_shape,
          ),
          ui_ribbon_command(
            model,
            "slide-dup-shape",
            "复制",
            "copy",
            DuplicateShape,
            compact~,
            enabled=has_shape,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
  }
  let ribbon = ui_ribbon(
    model,
    ["开始", "插入", "切换动画", "演示"],
    groups,
    width,
  )
  if !ui_details_visible(model, width) {
    return ribbon
  }
  let advanced = [
    ui_ribbon_group(
      "形状",
      [
        ui_ribbon_command(
          model,
          "slide-more-rect",
          "矩形",
          "square",
          InsertShape(@engine.InsertRectangle),
          compact~,
        ),
        ui_ribbon_command(
          model,
          "slide-more-ellipse",
          "椭圆",
          "compass",
          InsertShape(@engine.InsertEllipse),
          compact~,
        ),
        ui_ribbon_command(
          model,
          "slide-more-line",
          "线条",
          "minus",
          InsertShape(@engine.InsertLine),
          compact~,
        ),
      ],
      if compact {
        110.0
      } else {
        188.0
      },
    ),
    ui_ribbon_group(
      "页面",
      [
        ui_ribbon_command(
          model,
          "slide-more-up",
          "上移",
          "arrow-left",
          MoveSlideUp,
          compact~,
          enabled=can_slide_up,
        ),
        ui_ribbon_command(
          model,
          "slide-more-down",
          "下移",
          "arrow-right",
          MoveSlideDown,
          compact~,
          enabled=can_slide_down,
        ),
      ],
      if compact {
        74.0
      } else {
        126.0
      },
    ),
    ui_ribbon_group(
      "排列",
      [
        ui_ribbon_command(
          model,
          "slide-more-copy",
          "复制",
          "copy",
          DuplicateShape,
          compact~,
          enabled=has_shape,
        ),
        ui_ribbon_command(
          model,
          "slide-more-front",
          "前移",
          "arrow-right",
          BringForward,
          compact~,
          enabled=has_shape,
        ),
        ui_ribbon_command(
          model,
          "slide-more-back",
          "后移",
          "arrow-left",
          SendBackward,
          compact~,
          enabled=has_shape,
        ),
      ],
      if compact {
        110.0
      } else {
        188.0
      },
    ),
  ]
  @views.container(
    @views.column(
      [
        ribbon,
        @views.container(
          ui_ribbon_band(advanced, width),
          width~,
          height=ui_details_height(width),
          background=ui_surface_alt(),
          padding=4.0,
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

///|
fn slide_thumbnail(
  model : Model,
  index : Int32,
  thumb_width : Double,
  thumb_height : Double,
) -> @moui.View[Msg] {
  let slide = model.thumbnail_slide(index)
  let draw : (@views.PaintContext, @core.Rect) -> Unit = (ctx, frame) => {
    match slide {
      Some(slide) =>
        match model.document {
          Some(document) =>
            @renderer.draw_thumbnail(
              ctx,
              slide,
              document.slide_width_emu(),
              document.slide_height_emu(),
              frame,
            )
          None => ()
        }
      None => ()
    }
  }
  @views.canvas(
    measure=constraints => {
      constraints.constrain(
        @core.Size::new(width=thumb_width, height=thumb_height),
      )
    },
    draw~,
    semantics_label="幻灯片缩略图",
  ).on_tap(SelectSlide(index))
}

///|
fn slide_list(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let inner_width = (width - 16.0).max(88.0)
  let row_content_width = (inner_width - 22.0).max(64.0)
  let thumb_width = (row_content_width - 8.0).max(56.0)
  let aspect = match model.document {
    Some(document) =>
      if document.slide_width_emu() > 0L {
        document.slide_height_emu().to_double() /
        document.slide_width_emu().to_double()
      } else {
        0.5625
      }
    None => 0.5625
  }
  let thumb_height = (thumb_width * aspect).max(44.0)
  let card_height = thumb_height + 32.0
  let entries : Array[@moui.View[Msg]] = []
  let count = document_slide_count(model)
  for index in 0..<count {
    let slide = match model.thumbnail_slide(index) {
      Some(value) => value
      None => continue
    }
    let label = "\{(index + 1).to_string()}  " + slide_title(slide, index)
    let selected = index == model.selected
    let thumbnail_frame = @views.container(
      slide_thumbnail(model, index, thumb_width, thumb_height),
      width=thumb_width,
      height=thumb_height,
      background=ui_surface(),
      corner_radius=2.0,
      border=Some(
        if selected {
          @core.BorderStyle::new(
            brush=@core.Brush::Solid(ui_accent()),
            width=2.0,
          )
        } else {
          ui_border_style()
        },
      ),
      padding=0.0,
    )
    entries.push(
      ui_rail_row(
        @views.column(
          [
            thumbnail_frame,
            @views.text(
              label,
              role=@views.TextRole::Caption,
              width=thumb_width,
              height=20.0,
              align=@core.TextAlign::TextStart,
              ellipsis=true,
            ).foreground(if selected { ui_accent() } else { ui_text_muted() }),
          ],
          spacing=2.0,
          align=@views.CrossAlign::Start,
        ),
        inner_width,
        card_height,
        selected,
        SelectSlide(index),
        padding=ui_gap_xs(),
      ),
    )
  }
  if count == 0 {
    entries.push(
      ui_empty_note(
        "未加载演示，打开文件或加载示例开始", inner_width,
      ),
    )
  }
  let controls = [
    ui_icon_toggle(
      model,
      "slide-rail-add",
      "plus",
      "新增幻灯片",
      AddSlide,
      width=30.0,
    ),
    ui_icon_toggle(
      model,
      "slide-rail-duplicate",
      "copy",
      "复制幻灯片",
      DuplicateSlide,
      width=30.0,
    ),
    ui_icon_toggle(
      model,
      "slide-rail-delete",
      "trash-2",
      "删除幻灯片",
      DeleteSlide,
      width=30.0,
      enabled=count > 1,
    ),
  ]
  let scroll_height = (height - 84.0).max(96.0)
  @views.container(
    @views.column(
      [
        @views.row(
          [
            ui_group_label("幻灯片", (inner_width - 44.0).max(40.0)),
            @views.text(
              count.to_string(),
              role=@views.TextRole::Caption,
              width=34.0,
              height=22.0,
              align=@core.TextAlign::TextEnd,
            ).foreground(ui_text_muted()),
          ],
          spacing=4.0,
          justify=@views.MainAlign::Between,
          align=@views.CrossAlign::Center,
        ),
        @views.row(controls, spacing=4.0, align=@views.CrossAlign::Center),
        @views.scroll_view(
          @views.column(
            entries,
            spacing=ui_gap_xs(),
            align=@views.CrossAlign::Stretch,
          ),
          width=inner_width,
          height=scroll_height,
        ),
      ],
      spacing=8.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    height~,
    background=ui_surface_alt(),
    padding=ui_gap_sm(),
  )
}

///|
fn draw_blank_canvas(ctx : @views.PaintContext, frame : @core.Rect) -> Unit {
  @views.fill_rect(ctx, frame, ui_canvas_desk())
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
      let page = @renderer.slide_rect(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
      )
      @views.draw_shadow(
        ctx,
        @core.ShadowSpec::new(
          rect=@core.RoundedRect::new(rect=page, radius=4.0),
          color=@core.Color::rgba(
            r=15.0 / 255.0,
            g=23.0 / 255.0,
            b=42.0 / 255.0,
            a=0.18,
          ),
          offset=@core.Point::new(x=0.0, y=3.0),
          blur_radius=14.0,
          spread=0.0,
        ),
      )
      if model.preview_active {
        @renderer.draw_slide_preview(
          ctx,
          slide,
          document.slide_width_emu(),
          document.slide_height_emu(),
          frame,
          model.preview_step,
          model.preview_progress,
        )
      } else {
        @renderer.draw_slide(
          ctx,
          slide,
          document.slide_width_emu(),
          document.slide_height_emu(),
          frame,
        )
      }
      match model.selected_shape() {
        Some(shape) => {
          let scale = @renderer.fit_scale(
            document.slide_width_emu(),
            document.slide_height_emu(),
            frame,
            28.0,
          )
          @renderer.draw_selection(
            ctx,
            shape,
            scale,
            page.origin.x,
            page.origin.y,
          )
          if shape.kind == @engine.Table {
            match (shape.table, model.selected_table_cell) {
              (Some(table), Some((row, col))) =>
                @renderer.draw_table_cell_selection(
                  ctx,
                  table,
                  row,
                  col,
                  scale,
                  page.origin.x,
                  page.origin.y,
                )
              _ => ()
            }
          }
        }
        None => ()
      }
    }
    None => ()
  }
}

///|
fn pointer_message(event : @core.PointerEvent, frame : @core.Rect) -> Msg {
  CanvasPointer({
    x: event.position.x - frame.origin.x,
    y: event.position.y - frame.origin.y,
    width: frame.size.width,
    height: frame.size.height,
    phase: event.phase,
    shift: event.modifiers.shift,
  })
}

///|
fn key_message(event : @core.KeyboardEvent) -> Msg {
  CanvasKey({
    key: event.key,
    code: event.code,
    pressed: event.pressed,
    repeat: event.repeat,
    shift: event.modifiers.shift,
    control: event.modifiers.control,
    alt: event.modifiers.alt,
    meta: event.modifiers.meta,
  })
}

///|
fn canvas_surface(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let _ = width
  let _ = height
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
  )
  .on_pointer(pointer_message)
  .on_key(key_message)
  .on_double_tap(CanvasDoubleTap)
}

///|
fn in_place_editor(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg]? {
  if !model.edit_open {
    return None
  }
  match model.document {
    None => None
    Some(document) => {
      let slide = document.slide_at(model.selected) catch { _ => return None }
      let shape = match find_shape(slide, model.editing_shape_id) {
        Some(shape) => shape
        None => return None
      }
      let frame = @core.Rect::new(
        x=0.0,
        y=0.0,
        width=width.max(1.0),
        height=height.max(1.0),
      )
      let page = @renderer.slide_rect(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
      )
      let scale = @renderer.fit_scale(
        document.slide_width_emu(),
        document.slide_height_emu(),
        frame,
        28.0,
      )
      let rect = @renderer.shape_px_rect(
        shape,
        scale,
        page.origin.x,
        page.origin.y,
      )
      let inset = 12.0
      let field_width = (rect.size.width - inset * 2.0).max(80.0)
      let field_height = (rect.size.height - inset * 2.0).max(38.0)
      Some(
        @views.text_field(
          model.edit_draft,
          on_input=text => TextDraftChanged(text),
          on_submit=Some(
            if model.editing_run_mode() {
              CommitTextAndNewParagraph
            } else {
              CommitText
            },
          ),
          on_cancel=CancelTextEdit,
          key="mooffice-inline-text-edit",
          placeholder="输入文本",
          variant=@views.TextFieldVariant::Outline,
          width=field_width,
          height=field_height,
        ).offset(dx=rect.origin.x + inset, dy=rect.origin.y + inset),
      )
    }
  }
}

///|
fn canvas_area(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [canvas_surface(model, width, height)]
  match table_cell_editor(model, width, height) {
    Some(editor) => children.push(editor)
    None => ()
  }
  match in_place_editor(model, width, height) {
    Some(editor) => children.push(editor)
    None => ()
  }
  @views.expanded(@views.stack(children), weight=1.0)
}

///|
fn align_label(align : @engine.MoAlign) -> String {
  match align {
    @engine.Left => "左"
    @engine.Center => "中"
    @engine.Right => "右"
    @engine.Justify => "两端"
  }
}

///|
fn run_format_label(run : @engine.MoRun) -> String {
  let mut style = ""
  if run.bold {
    style = style + "B"
  }
  if run.italic {
    style = style + "I"
  }
  if run.underline {
    style = style + "U"
  }
  if style == "" {
    style = "·"
  }
  style + " " + run.font_size_pt.to_int().to_string() + "pt"
}

///|
fn text_inspector_content(model : Model, width : Double) -> @moui.View[Msg] {
  let shape = match model.selected_shape() {
    Some(shape) if shape_is_text(shape) => shape
    Some(shape) =>
      return ui_empty_note(
        "形状 #\{shape.id.to_string()} 不含文本",
        width,
      )
    None =>
      return ui_empty_note("选择文本框后可在此逐 run 编辑", width)
  }
  let entries : Array[@moui.View[Msg]] = []
  for paragraph_index in 0..<shape.paragraphs.length() {
    let paragraph = shape.paragraphs[paragraph_index]
    entries.push(
      @views.text(
        "段落 p\{(paragraph_index + 1).to_string()} · " +
        align_label(paragraph.align),
        role=@views.TextRole::Overline,
        width~,
        height=22.0,
        align=@core.TextAlign::TextStart,
      ).foreground(@core.Color::rgba(r=0.24, g=0.34, b=0.48)),
    )
    if paragraph.runs.length() == 0 {
      entries.push(
        @views.text(
          "（无 run，使用整框编辑）",
          role=@views.TextRole::Caption,
          width~,
          height=22.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::rgba(r=0.52, g=0.44, b=0.32)),
      )
    }
    for run_index in 0..<paragraph.runs.length() {
      let run = paragraph.runs[run_index]
      let selected = match model.selected_run_address() {
        Some((selected_paragraph, selected_run)) =>
          selected_paragraph == paragraph_index && selected_run == run_index
        None => false
      }
      let preview = if run.text == "" { "（空 run）" } else { run.text }
      entries.push(
        @views.container(
          @views.row(
            [
              @views.text(
                "p\{(paragraph_index + 1).to_string()}/r\{(run_index + 1).to_string()}",
                role=@views.TextRole::Caption,
                width=52.0,
                height=22.0,
                align=@core.TextAlign::TextStart,
              ),
              @views.text(
                preview,
                role=@views.TextRole::Body,
                width=(width - 138.0).max(50.0),
                height=22.0,
                align=@core.TextAlign::TextStart,
                ellipsis=true,
              ),
              if width >= 240.0 {
                @views.text(
                  run_format_label(run),
                  role=@views.TextRole::Caption,
                  width=70.0,
                  height=22.0,
                  align=@core.TextAlign::TextEnd,
                )
              } else {
                @views.text(
                  "",
                  role=@views.TextRole::Caption,
                  width=0.0,
                  height=0.0,
                )
              },
            ],
            spacing=4.0,
            align=@views.CrossAlign::Center,
          ),
          width~,
          height=30.0,
          background=if selected {
            @core.Color::rgba(r=0.80, g=0.89, b=1.0)
          } else {
            @core.Color::rgba(r=0.97, g=0.98, b=1.0)
          },
          padding=4.0,
        ).on_tap(SelectRun(paragraph_index, run_index)),
      )
    }
  }
  match model.selected_run_value() {
    Some(run) => {
      let (paragraph_index, run_index) = match model.selected_run_address() {
        Some(value) => value
        None => (0, 0)
      }
      let run_label = "run p\{(paragraph_index + 1).to_string()}/r\{(run_index + 1).to_string()}"
      entries.push(
        @views.text(
          run_label + " · " + run_format_label(run),
          role=@views.TextRole::Caption,
          width~,
          height=22.0,
          align=@core.TextAlign::TextStart,
        ).foreground(@core.Color::rgba(r=0.16, g=0.42, b=0.74)),
      )
      entries.push(
        @views.text_field(
          model.run_draft_value(),
          on_input=text => RunDraftChanged(text),
          on_submit=Some(CommitRunDraft),
          on_cancel=CancelRunDraft,
          key="mooffice-run-text-inspector",
          placeholder="编辑当前 run 文本",
          variant=@views.TextFieldVariant::Outline,
          width~,
          height=34.0,
        ),
      )
      entries.push(
        @views.wrap(
          [
            action_button("B", ToggleBold, 32.0),
            action_button("I", ToggleItalic, 32.0),
            action_button("U", ToggleUnderline, 32.0),
            action_button("-", ChangeFontSize(-2.0), 32.0),
            action_button("+", ChangeFontSize(2.0), 32.0),
            action_button("红", SetTextColor(1), 32.0),
            action_button("蓝", SetTextColor(2), 32.0),
            action_button("绿", SetTextColor(3), 32.0),
          ],
          spacing=3.0,
          row_spacing=3.0,
          width~,
        ),
      )
      entries.push(
        @views.wrap(
          [
            action_button("提交 run", CommitRunDraft, 70.0),
            action_button("取消草稿", CancelRunDraft, 74.0),
            action_button("左对齐", SetAlignment(@engine.Left), 62.0),
            action_button("居中", SetAlignment(@engine.Center), 52.0),
          ],
          spacing=3.0,
          row_spacing=3.0,
          width~,
        ),
      )
    }
    None => ()
  }
  @views.column(entries, spacing=4.0, align=@views.CrossAlign::Stretch)
}

///|
fn chart_inspector_content(model : Model, width : Double) -> @moui.View[Msg] {
  let shape = match model.selected_shape() {
    Some(shape) if shape.kind == @engine.Chart => shape
    Some(shape) =>
      return @views.column(
        [
          @views.text(
            "当前形状 #\{shape.id.to_string()} 不是图表",
            role=@views.TextRole::Caption,
            width~,
            height=30.0,
            align=@core.TextAlign::TextStart,
          ),
        ],
        spacing=4.0,
        align=@views.CrossAlign::Stretch,
      )
    None =>
      return @views.column(
        [
          @views.text(
            "选择图表后可编辑数据",
            role=@views.TextRole::Caption,
            width~,
            height=40.0,
            align=@core.TextAlign::TextStart,
          ),
        ],
        spacing=4.0,
        align=@views.CrossAlign::Stretch,
      )
  }
  let chart = match shape.chart {
    Some(chart) => chart
    None =>
      return @views.column(
        [
          @views.text(
            "图表数据缺失，已保留图表框架",
            role=@views.TextRole::Caption,
            width~,
            height=34.0,
            align=@core.TextAlign::TextStart,
          ),
        ],
        spacing=4.0,
        align=@views.CrossAlign::Stretch,
      )
  }
  let entries : Array[@moui.View[Msg]] = [
    @views.text(
      "图表 #\{(shape.id).to_string()} · " + chart_kind_label(chart.kind),
      role=@views.TextRole::Caption,
      width~,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ).foreground(@core.Color::rgba(r=0.16, g=0.42, b=0.74)),
  ]
  match chart.diagnostic {
    Some(message) =>
      entries.push(
        @views.text(
          "诊断：" + message,
          role=@views.TextRole::Caption,
          width~,
          height=34.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10)),
      )
    None => ()
  }
  let editable = match chart.kind {
    @engine.MoChartKind::Unsupported(_) => false
    _ => true
  }
  if !editable {
    entries.push(
      @views.text(
        "暂不支持此图表类型；框架与原始 XML 已保留",
        role=@views.TextRole::Caption,
        width~,
        height=34.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10)),
    )
  } else {
    let draft = model.chart_draft
    entries.push(
      @views.text(
        "标题",
        role=@views.TextRole::Overline,
        width~,
        height=20.0,
        align=@core.TextAlign::TextStart,
      ),
    )
    entries.push(
      @views.text_field(
        draft.title,
        on_input=text => ChartTitleDraftChanged(text),
        key="mooffice-chart-title",
        placeholder="图表标题（可选）",
        variant=@views.TextFieldVariant::Outline,
        width~,
        height=32.0,
      ),
    )
    entries.push(
      @views.text(
        "类别",
        role=@views.TextRole::Overline,
        width~,
        height=20.0,
        align=@core.TextAlign::TextStart,
      ),
    )
    for index in 0..<draft.categories.length() {
      entries.push(
        @views.row(
          [
            @views.text(
              "类别 \{(index + 1).to_string()}",
              role=@views.TextRole::Caption,
              width=44.0,
              height=26.0,
              align=@core.TextAlign::TextStart,
            ),
            @views.text_field(
              draft.categories[index],
              on_input=text => ChartCategoryDraftChanged(index, text),
              key="mooffice-chart-category-" + index.to_string(),
              variant=@views.TextFieldVariant::Outline,
              width=(width - 56.0).max(90.0),
              height=30.0,
            ),
            action_button("删", DeleteChartCategory(index), 34.0),
          ],
          spacing=3.0,
          align=@views.CrossAlign::Center,
        ),
      )
    }
    entries.push(
      @views.row(
        [
          action_button("+ 类别", AddChartCategory, 72.0),
          action_button("+ 系列", AddChartSeries, 72.0),
        ],
        spacing=4.0,
        align=@views.CrossAlign::Center,
      ),
    )
    entries.push(
      @views.text(
        "系列",
        role=@views.TextRole::Overline,
        width~,
        height=20.0,
        align=@core.TextAlign::TextStart,
      ),
    )
    for series_index in 0..<draft.series.length() {
      let item = draft.series[series_index]
      entries.push(
        @views.row(
          [
            @views.text_field(
              item.label,
              on_input=text => ChartSeriesLabelDraftChanged(series_index, text),
              key="mooffice-chart-series-label-" + series_index.to_string(),
              placeholder="系列名称",
              variant=@views.TextFieldVariant::Outline,
              width=(width - 52.0).max(90.0),
              height=30.0,
            ),
            action_button("删", DeleteChartSeries(series_index), 34.0),
          ],
          spacing=3.0,
          align=@views.CrossAlign::Center,
        ),
      )
      for value_index in 0..<item.values.length() {
        let category = if value_index < draft.categories.length() {
          draft.categories[value_index]
        } else {
          "值 \{(value_index + 1).to_string()}"
        }
        entries.push(
          @views.row(
            [
              @views.text(
                category,
                role=@views.TextRole::Caption,
                width=64.0,
                height=26.0,
                align=@core.TextAlign::TextStart,
                ellipsis=true,
              ),
              @views.text_field(
                item.values[value_index],
                on_input=text => {
                  ChartSeriesValueDraftChanged(series_index, value_index, text)
                },
                key="mooffice-chart-value-" +
                  series_index.to_string() +
                  "-" +
                  value_index.to_string(),
                variant=@views.TextFieldVariant::Outline,
                width=(width - 70.0).max(90.0),
                height=30.0,
              ),
            ],
            spacing=3.0,
            align=@views.CrossAlign::Center,
          ),
        )
      }
    }
    match draft.error {
      Some(message) =>
        entries.push(
          @views.text(
            "输入错误：" + message,
            role=@views.TextRole::Caption,
            width~,
            height=34.0,
            align=@core.TextAlign::TextStart,
            wrap=true,
          ).foreground(@core.Color::rgba(r=0.70, g=0.18, b=0.12)),
        )
      None => ()
    }
    entries.push(
      @views.row(
        [
          action_button(
            "提交数据",
            CommitChartData,
            78.0,
            variant=@views.ButtonVariant::Primary,
          ),
          action_button("取消", CancelChartData, 52.0),
        ],
        spacing=4.0,
        align=@views.CrossAlign::Center,
      ),
    )
    entries.push(
      @views.text(
        "重建图表会重置图表样式",
        role=@views.TextRole::Caption,
        width~,
        height=20.0,
        align=@core.TextAlign::TextStart,
      ).foreground(@core.Color::rgba(r=0.48, g=0.40, b=0.26)),
    )
  }
  @views.column(entries, spacing=4.0, align=@views.CrossAlign::Stretch)
}

///|
fn transition_inspector_content(
  model : Model,
  width : Double,
) -> @moui.View[Msg] {
  let current = model.current_transition()
  let current_kind = match current {
    None => @engine.MoTransitionKind::NoTransition
    Some(value) => value.kind
  }
  let directional = match current_kind {
    @engine.MoTransitionKind::Push | @engine.MoTransitionKind::Wipe => true
    _ => false
  }
  let has_transition = current is Some(_)
  let entries : Array[@moui.View[Msg]] = [
    @views.text(
      "当前页：" + transition_summary(current),
      role=@views.TextRole::Caption,
      width~,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ).foreground(@core.Color::rgba(r=0.16, g=0.42, b=0.74)),
  ]
  match current_kind {
    @engine.MoTransitionKind::Unsupported(name) =>
      entries.push(
        @views.text(
          "未识别切换（" + name + "），保存会保留原始 XML",
          role=@views.TextRole::Caption,
          width~,
          height=32.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10)),
      )
    _ => ()
  }
  let kind_button = (
    label : String,
    kind : @engine.MoTransitionKind,
    button_width : Double,
  ) => {
    let active = match (current_kind, kind) {
      (
        @engine.MoTransitionKind::NoTransition,
        @engine.MoTransitionKind::NoTransition,
      ) => true
      (@engine.MoTransitionKind::Fade, @engine.MoTransitionKind::Fade) => true
      (@engine.MoTransitionKind::Push, @engine.MoTransitionKind::Push) => true
      (@engine.MoTransitionKind::Wipe, @engine.MoTransitionKind::Wipe) => true
      _ => false
    }
    action_button(
      label,
      SetTransition(kind),
      button_width,
      variant=if active {
        @views.ButtonVariant::Primary
      } else {
        @views.ButtonVariant::Outline
      },
    )
  }
  entries.push(
    @views.row(
      [
        kind_button("无", @engine.MoTransitionKind::NoTransition, 46.0),
        kind_button("淡入", @engine.MoTransitionKind::Fade, 56.0),
        kind_button("推入", @engine.MoTransitionKind::Push, 56.0),
        kind_button("擦除", @engine.MoTransitionKind::Wipe, 56.0),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.text(
      "方向",
      role=@views.TextRole::Overline,
      width~,
      height=20.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  let active_direction = match current {
    Some(value) => value.direction
    None => None
  }
  let direction_button = (
    label : String,
    direction : @engine.MoTransitionDirection,
  ) => {
    let active = match active_direction {
      Some(value) => value == direction
      None => false
    }
    action_button(
      label,
      SetTransitionDirection(direction),
      44.0,
      enabled=directional,
      variant=if active {
        @views.ButtonVariant::Primary
      } else {
        @views.ButtonVariant::Outline
      },
    )
  }
  entries.push(
    @views.row(
      [
        direction_button("左", @engine.Left),
        direction_button("右", @engine.Right),
        direction_button("上", @engine.Up),
        direction_button("下", @engine.Down),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.text(
      "速度",
      role=@views.TextRole::Overline,
      width~,
      height=20.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  let current_speed = match current {
    Some(value) => Some(value.speed)
    None => None
  }
  let speed_button = (label : String, speed : @engine.MoTransitionSpeed) => {
    let active = match current_speed {
      Some(value) => value == speed
      None => false
    }
    action_button(
      label,
      SetTransitionSpeed(speed),
      48.0,
      enabled=has_transition,
      variant=if active {
        @views.ButtonVariant::Primary
      } else {
        @views.ButtonVariant::Outline
      },
    )
  }
  entries.push(
    @views.row(
      [
        speed_button("慢", @engine.Slow),
        speed_button("中", @engine.Medium),
        speed_button("快", @engine.Fast),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    @views.text(
      "自动换片",
      role=@views.TextRole::Overline,
      width~,
      height=20.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  let advance_seconds = match current {
    Some(value) =>
      match value.advance_after_ms {
        Some(milliseconds) => Some(milliseconds / 1000)
        None => None
      }
    None => None
  }
  let advance_button = (label : String, seconds : Int32?) => {
    let active = match (advance_seconds, seconds) {
      (None, None) => true
      (Some(left), Some(right)) => left == right
      _ => false
    }
    action_button(
      label,
      SetTransitionAdvance(seconds),
      48.0,
      enabled=has_transition,
      variant=if active {
        @views.ButtonVariant::Primary
      } else {
        @views.ButtonVariant::Outline
      },
    )
  }
  entries.push(
    @views.row(
      [
        advance_button("关闭", None),
        advance_button("3s", Some(3)),
        advance_button("5s", Some(5)),
        advance_button("10s", Some(10)),
      ],
      spacing=3.0,
      align=@views.CrossAlign::Center,
    ),
  )
  entries.push(
    action_button(
      if current is Some(value) && value.advance_on_click {
        "点击换片：开"
      } else {
        "点击换片：关"
      },
      ToggleTransitionClick,
      104.0,
      enabled=has_transition,
    ),
  )
  @views.column(entries, spacing=4.0, align=@views.CrossAlign::Stretch)
}

///|
fn notes_inspector_content(model : Model, width : Double) -> @moui.View[Msg] {
  let notes = model.current_notes()
  let entries : Array[@moui.View[Msg]] = [
    @views.text(
      "当前页 " +
      notes.paragraphs.length().to_string() +
      " 段备注" +
      (if model.notes_draft_dirty { " · 未提交" } else { "" }),
      role=@views.TextRole::Caption,
      width~,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ).foreground(@core.Color::rgba(r=0.16, g=0.42, b=0.74)),
  ]
  match notes.diagnostic {
    Some(message) =>
      entries.push(
        @views.text(
          "诊断：" + message,
          role=@views.TextRole::Caption,
          width~,
          height=32.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(@core.Color::rgba(r=0.64, g=0.28, b=0.10)),
      )
    None => ()
  }
  entries.push(
    @views.text_area(
      model.notes_draft,
      on_input=text => NotesDraftChanged(text),
      placeholder="输入演讲者备注，Enter 分段",
      lines=5,
      variant=@views.TextFieldVariant::Outline,
      width~,
      line_height=22.0,
    ),
  )
  entries.push(
    @views.row(
      [
        action_button(
          "提交备注",
          CommitNotes,
          78.0,
          variant=@views.ButtonVariant::Primary,
        ),
        action_button("取消", CancelNotes, 52.0),
      ],
      spacing=4.0,
      align=@views.CrossAlign::Center,
    ),
  )
  @views.column(entries, spacing=4.0, align=@views.CrossAlign::Stretch)
}

///|
fn slide_inspector(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let content_width = (width - 16.0).max(120.0)
  let entries : Array[@moui.View[Msg]] = [
    ui_inspector_card(
      "文字",
      model.inspector_open,
      ToggleTextInspector,
      if model.inspector_open {
        text_inspector_content(model, (content_width - 20.0).max(100.0))
      } else {
        ui_empty_note("", (content_width - 20.0).max(100.0))
      },
      content_width,
    ),
  ]
  entries.push(
    ui_inspector_card(
      "表格",
      model.table_inspector_open,
      ToggleTableInspector,
      if model.table_inspector_open {
        table_inspector_content(model, (content_width - 20.0).max(100.0))
      } else {
        ui_empty_note("", (content_width - 20.0).max(100.0))
      },
      content_width,
    ),
  )
  entries.push(
    ui_inspector_card(
      "图表数据",
      model.chart_inspector_open,
      ToggleChartInspector,
      if model.chart_inspector_open {
        chart_inspector_content(model, (content_width - 20.0).max(100.0))
      } else {
        ui_empty_note("", (content_width - 20.0).max(100.0))
      },
      content_width,
    ),
  )
  entries.push(
    ui_inspector_card(
      "动画",
      model.animation_inspector_open,
      ToggleAnimationInspector,
      if model.animation_inspector_open {
        animation_inspector_content(model, (content_width - 20.0).max(100.0))
      } else {
        ui_empty_note("", (content_width - 20.0).max(100.0))
      },
      content_width,
    ),
  )
  entries.push(
    ui_inspector_card(
      "切换",
      model.transition_inspector_open,
      ToggleTransitionInspector,
      if model.transition_inspector_open {
        transition_inspector_content(model, (content_width - 20.0).max(100.0))
      } else {
        ui_empty_note("", (content_width - 20.0).max(100.0))
      },
      content_width,
    ),
  )
  entries.push(
    ui_inspector_card(
      "备注",
      model.notes_inspector_open,
      ToggleNotesInspector,
      if model.notes_inspector_open {
        notes_inspector_content(model, (content_width - 20.0).max(100.0))
      } else {
        ui_empty_note("", (content_width - 20.0).max(100.0))
      },
      content_width,
    ),
  )
  @views.container(
    @views.column(
      [
        @views.scroll_view(
          @views.column(
            entries,
            spacing=ui_gap_sm(),
            align=@views.CrossAlign::Stretch,
          ),
          height=(height - 24.0).max(120.0),
          width=content_width,
        ),
      ],
      spacing=0.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    height~,
    background=ui_surface(),
    padding=ui_gap_sm(),
  )
}

///|
fn workspace(
  model : Model,
  rail_width : Double,
  canvas_width : Double,
  canvas_height : Double,
  inspector_width : Double,
) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [
    slide_list(model, rail_width, canvas_height),
    ui_vertical_divider(canvas_height),
    canvas_area(model, canvas_width, canvas_height),
  ]
  if inspector_width > 0.0 {
    children.push(ui_vertical_divider(canvas_height))
    children.push(slide_inspector(model, inspector_width, canvas_height))
  }
  @views.row(children, spacing=0.0, align=@views.CrossAlign::Stretch)
}

///|
fn status_line(model : Model, width : Double) -> @moui.View[Msg] {
  let count = document_slide_count(model)
  let shape_label = match model.selected_shape() {
    Some(shape) => "选择：" + shape_kind_label(shape.kind)
    None => "未选择对象"
  }
  let run_label = match model.selected_run_address() {
    Some((paragraph_index, run_index)) =>
      "p\{(paragraph_index + 1).to_string()}/r\{(run_index + 1).to_string()}"
    None => ""
  }
  let left : Array[@moui.View[Msg]] = [
    ui_status_text_item(
      "第 \{(model.selected + 1).to_string()}/\{count.to_string()} 页",
      86.0,
    ),
    ui_status_text_item(
      if run_label == "" {
        shape_label
      } else {
        shape_label + " · " + run_label
      },
      132.0,
    ),
    ui_status_text_item(ui_save_status_label(model), 58.0),
  ]
  let problem = match model.error {
    Some(message) => "错误：" + ui_truncate_chars(message, 16)
    None =>
      if model.status.contains("失败") || model.status.contains("错误") {
        ui_truncate_chars(model.status, 16)
      } else {
        ""
      }
  }
  if problem != "" {
    left.push(ui_status_text_item(problem, 132.0))
  }
  let right_label = match model.current_slide() {
    Some(slide) if model.preview_active =>
      "预览 " +
      (model.preview_step + 1).to_string() +
      "/" +
      slide.animations.length().to_string() +
      " · " +
      (model.preview_progress * 100.0).to_int().to_string() +
      "%"
    _ => "16:9 · 缩放 " + (model.zoom * 100.0).to_int().to_string() + "%"
  }
  ui_status_bar_views(left, [ui_status_text_item(right_label, 154.0)], width)
}

///|
fn formula_bar(model : Model, width : Double) -> @moui.View[Msg] {
  let address = model.sheet_selection_address()
  let name_width = 80.0
  let field_width = (width - name_width - 52.0).max(160.0)
  let children : Array[@moui.View[Msg]] = [
    @views.container(
      @views.text(
        address,
        role=@views.TextRole::Caption,
        width=name_width - ui_gap_xs() * 2.0,
        height=ui_control_height(),
        align=@core.TextAlign::TextStart,
        ellipsis=true,
      ).foreground(ui_text()),
      width=name_width,
      height=ui_control_height(),
      background=ui_surface(),
      corner_radius=ui_radius_control(),
      border=Some(ui_border_style()),
      padding=ui_gap_xs(),
    ).semantics_description("名称框 " + address),
    @views.text(
      "fx",
      role=@views.TextRole::Caption,
      width=20.0,
      height=ui_control_height(),
      align=@core.TextAlign::TextCenter,
    ).foreground(ui_accent()),
    @views.container(
      @views.text_field(
        model.sheet_formula_draft(),
        on_input=text => FormulaDraftChanged(text),
        on_submit=Some(CommitFormula),
        key="mooffice-sheet-formula-bar",
        placeholder="输入值或以 = 开头的公式",
        variant=@views.TextFieldVariant::Plain,
        width=(field_width - ui_gap_xs() * 2.0).max(120.0),
        height=(ui_control_height() - 2.0).max(24.0),
      ),
      width=field_width,
      height=ui_control_height(),
      background=ui_surface(),
      corner_radius=ui_radius_control(),
      border=Some(ui_border_style()),
      padding=0.0,
    ),
  ]
  @views.container(
    @views.row(children, spacing=ui_gap_xs(), align=@views.CrossAlign::Center),
    width~,
    height=ui_formula_bar_height(),
    background=ui_surface(),
    padding=ui_gap_xs(),
  )
}

///|
fn sheet_number_format_picker(model : Model) -> @moui.View[Msg] {
  let has_sheet = model.sheet_state.workbook is Some(_)
  let items = [
    @views.picker_item("general", "常规"),
    @views.picker_item("fixed2", "0.00 两位小数"),
    @views.picker_item("percent2", "0.00% 百分比"),
    @views.picker_item("currency_yen", "¥ 货币"),
    @views.picker_item("currency_dollar", "$ 货币"),
  ]
  @views.container(
    @views.picker(
      items,
      selected=model.sheet_number_format().picker_id(),
      on_select=fn(id) {
        let format = match @xlsx_engine.MoNumberFormat::from_picker_id(id) {
          Some(format) => format
          None => @xlsx_engine.General
        }
        SheetSetNumberFormat(format)
      },
      expanded=model.sheet_number_format_open(),
      on_expanded_change=fn(open) { SheetNumberFormatExpanded(open) },
      placeholder="数字格式",
      disabled=!has_sheet,
      max_height=190.0,
    ),
    width=132.0,
    height=32.0,
  )
}

///|
fn sheet_font_color_group(model : Model) -> @moui.View[Msg] {
  let has_sheet = model.sheet_state.workbook is Some(_)
  let style = model.sheet_cell_style(
    model.sheet_state.selected_row,
    model.sheet_state.selected_col,
  )
  let font_color = match style {
    Some(style) => style.font_color_hex
    None => None
  }
  ui_ribbon_group(
    "字色",
    [
      ui_color_toggle(
        model,
        "sheet-fmt-fc-black",
        "字色 黑",
        @core.Color::rgba(r=31.0 / 255.0, g=31.0 / 255.0, b=31.0 / 255.0),
        SheetFormat(FontColor("1F1F1F")),
        active=font_color == Some("1F1F1F"),
        enabled=has_sheet,
      ),
      ui_color_toggle(
        model,
        "sheet-fmt-fc-red",
        "字色 红",
        @core.Color::rgba(r=192.0 / 255.0, g=0.0, b=0.0),
        SheetFormat(FontColor("C00000")),
        active=font_color == Some("C00000"),
        enabled=has_sheet,
      ),
      ui_color_toggle(
        model,
        "sheet-fmt-fc-blue",
        "字色 蓝",
        @core.Color::rgba(r=31.0 / 255.0, g=78.0 / 255.0, b=121.0 / 255.0),
        SheetFormat(FontColor("1F4E79")),
        active=font_color == Some("1F4E79"),
        enabled=has_sheet,
      ),
    ],
    88.0,
  )
}

///|
fn sheet_fill_group(model : Model) -> @moui.View[Msg] {
  let has_sheet = model.sheet_state.workbook is Some(_)
  let style = model.sheet_cell_style(
    model.sheet_state.selected_row,
    model.sheet_state.selected_col,
  )
  let fill_color = match style {
    Some(style) => style.fill_hex
    None => None
  }
  ui_ribbon_group(
    "填充",
    [
      ui_color_toggle(
        model,
        "sheet-fmt-fill-white",
        "填充 白",
        @core.Color::white(),
        SheetFormat(FillColor("FFFFFF")),
        active=fill_color == Some("FFFFFF"),
        enabled=has_sheet,
      ),
      ui_color_toggle(
        model,
        "sheet-fmt-fill-yellow",
        "填充 黄",
        @core.Color::rgba(r=255.0 / 255.0, g=242.0 / 255.0, b=204.0 / 255.0),
        SheetFormat(FillColor("FFF2CC")),
        active=fill_color == Some("FFF2CC"),
        enabled=has_sheet,
      ),
      ui_color_toggle(
        model,
        "sheet-fmt-fill-blue",
        "填充 蓝",
        @core.Color::rgba(r=221.0 / 255.0, g=235.0 / 255.0, b=247.0 / 255.0),
        SheetFormat(FillColor("DDEBF7")),
        active=fill_color == Some("DDEBF7"),
        enabled=has_sheet,
      ),
    ],
    88.0,
  )
}

///|
fn sheet_align_group(model : Model) -> @moui.View[Msg] {
  let has_sheet = model.sheet_state.workbook is Some(_)
  let style = model.sheet_cell_style(
    model.sheet_state.selected_row,
    model.sheet_state.selected_col,
  )
  let align = match style {
    Some(style) => style.align
    None => None
  }
  ui_ribbon_group(
    "对齐",
    [
      ui_format_toggle(
        model,
        "sheet-fmt-left",
        "左",
        SheetFormat(HorizontalAlign("left")),
        active=align == Some("left"),
        enabled=has_sheet,
      ),
      ui_format_toggle(
        model,
        "sheet-fmt-center",
        "中",
        SheetFormat(HorizontalAlign("center")),
        active=align == Some("center"),
        enabled=has_sheet,
      ),
      ui_format_toggle(
        model,
        "sheet-fmt-right",
        "右",
        SheetFormat(HorizontalAlign("right")),
        active=align == Some("right"),
        enabled=has_sheet,
      ),
    ],
    94.0,
  )
}

///|
fn sheet_ribbon(model : Model, width : Double) -> @moui.View[Msg] {
  let compact = ui_compact_ribbon(width)
  let tab = ui_ribbon_selected_tab(model)
  let has_sheet = model.sheet_state.workbook is Some(_)
  let zoom = model.sheet_zoom()
  let selected_chart = model.sheet_selected_chart()
  let rich_format = width >= 1320.0
  let groups : Array[@moui.View[Msg]] = []
  if tab == 0 {
    let style = model.sheet_cell_style(
      model.sheet_state.selected_row,
      model.sheet_state.selected_col,
    )
    let bold = match style {
      Some(style) => style.bold
      None => false
    }
    let italic = match style {
      Some(style) => style.italic
      None => false
    }
    let font_size = match style {
      Some(style) => style.font_size_pt
      None => None
    }
    let narrow = ui_narrow(width)
    let file_commands : Array[@moui.View[Msg]] = []
    if compact {
      file_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-open",
          "打开文件",
          "folder-open",
          OpenFileRequested,
          compact~,
          compact_label=narrow,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-save-as",
          "另存为",
          "file",
          SaveFileAsRequested,
          compact~,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-demo",
          "加载示例",
          "upload",
          LoadSheetDemo,
          compact~,
          compact_label=narrow,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-save",
          "保存",
          "save",
          Save,
          compact~,
          compact_label=narrow,
          primary=true,
        ),
      )
    } else {
      file_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-open",
          "打开文件",
          "folder-open",
          OpenFileRequested,
          large=true,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-save",
          "保存",
          "save",
          Save,
          large=true,
          primary=true,
        ),
      )
      file_commands.push(
        ui_ribbon_small_stack(
          [
            ui_ribbon_command_small(
              model,
              "sheet-home-save-as",
              "另存为",
              "file",
              SaveFileAsRequested,
            ),
            ui_ribbon_command_small(
              model,
              "sheet-home-demo",
              "加载示例",
              "upload",
              LoadSheetDemo,
            ),
          ],
          104.0,
        ),
      )
    }
    groups.push(
      ui_ribbon_group(
        "文件",
        file_commands,
        if compact {
          if narrow {
            152.0
          } else {
            146.0
          }
        } else {
          260.0
        },
      ),
    )
    let clipboard_commands : Array[@moui.View[Msg]] = []
    if compact {
      clipboard_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-copy",
          "复制",
          "copy",
          SheetCopy,
          compact~,
          enabled=has_sheet,
        ),
      )
      clipboard_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-cut",
          "剪切",
          "move",
          SheetCut,
          compact~,
          enabled=has_sheet,
        ),
      )
      clipboard_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-paste",
          "粘贴",
          "clipboard",
          SheetPaste,
          compact~,
          enabled=has_sheet,
        ),
      )
    } else {
      clipboard_commands.push(
        ui_ribbon_small_stack(
          [
            ui_ribbon_command_small(
              model,
              "sheet-home-copy",
              "复制",
              "copy",
              SheetCopy,
              enabled=has_sheet,
            ),
            ui_ribbon_command_small(
              model,
              "sheet-home-cut",
              "剪切",
              "move",
              SheetCut,
              enabled=has_sheet,
            ),
          ],
          104.0,
        ),
      )
      clipboard_commands.push(
        ui_ribbon_command(
          model,
          "sheet-home-paste",
          "粘贴",
          "clipboard",
          SheetPaste,
          enabled=has_sheet,
          large=true,
        ),
      )
    }
    groups.push(
      ui_ribbon_group(
        "剪贴板",
        clipboard_commands,
        if compact {
          110.0
        } else {
          180.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "编辑",
        [
          ui_ribbon_command(
            model,
            "sheet-home-edit",
            "编辑",
            "pencil",
            StartCellEdit,
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-home-undo",
            "撤销",
            "arrow-left",
            Undo,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "sheet-home-redo",
            "重做",
            "arrow-right",
            Redo,
            compact~,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "数字",
        [sheet_number_format_picker(model)],
        if compact {
          138.0
        } else {
          138.0
        },
      ),
    )
    let font_commands : Array[@moui.View[Msg]] = [
      ui_format_toggle(
        model,
        "sheet-fmt-bold",
        "B",
        SheetFormat(Bold(!bold)),
        active=bold,
        enabled=has_sheet,
      ),
      ui_format_toggle(
        model,
        "sheet-fmt-italic",
        "I",
        SheetFormat(Italic(!italic)),
        active=italic,
        enabled=has_sheet,
      ),
      ui_format_toggle(
        model,
        "sheet-fmt-10",
        "10",
        SheetFormat(FontSize(10.0)),
        active=font_size == Some(10.0),
        enabled=has_sheet,
      ),
      ui_format_toggle(
        model,
        "sheet-fmt-12",
        "12",
        SheetFormat(FontSize(12.0)),
        active=font_size == Some(12.0),
        enabled=has_sheet,
      ),
    ]
    if !narrow {
      font_commands.push(
        ui_format_toggle(
          model,
          "sheet-fmt-14",
          "14",
          SheetFormat(FontSize(14.0)),
          active=font_size == Some(14.0),
          enabled=has_sheet,
        ),
      )
    }
    if width >= 1100.0 {
      font_commands.push(
        ui_format_toggle(
          model,
          "sheet-fmt-16",
          "16",
          SheetFormat(FontSize(16.0)),
          active=font_size == Some(16.0),
          enabled=has_sheet,
        ),
      )
    }
    groups.push(
      ui_ribbon_group(
        "字体",
        font_commands,
        if compact {
          if narrow {
            130.0
          } else if rich_format {
            190.0
          } else {
            158.0
          }
        } else {
          190.0
        },
      ),
    )
    if rich_format {
      groups.push(sheet_font_color_group(model))
      groups.push(sheet_fill_group(model))
      groups.push(sheet_align_group(model))
    }
  } else if tab == 1 {
    groups.push(
      ui_ribbon_group(
        "图表",
        [
          ui_ribbon_command(
            model,
            "sheet-insert-col",
            "柱状",
            "bar-chart-3",
            SheetInsertChart(@xlsx_engine.MoSheetChartCol),
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-insert-bar",
            "条形",
            "list",
            SheetInsertChart(@xlsx_engine.MoSheetChartBar),
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-insert-line",
            "折线",
            "line-chart",
            SheetInsertChart(@xlsx_engine.MoSheetChartLine),
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-insert-pie",
            "饼图",
            "pie-chart",
            SheetInsertChart(@xlsx_engine.MoSheetChartPie),
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-insert-del-chart",
            "删图表",
            "trash-2",
            SheetDeleteChart,
            compact~,
            enabled=has_sheet && selected_chart is Some(_),
          ),
        ],
        if compact {
          182.0
        } else {
          312.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "表格",
        [
          ui_ribbon_command(
            model,
            "sheet-insert-merge",
            "合并",
            "grid-3x3",
            SheetMergeCells,
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-insert-unmerge",
            "取消合并",
            "columns-3",
            SheetUnmergeCells,
            compact~,
            enabled=has_sheet,
          ),
        ],
        if compact {
          74.0
        } else {
          126.0
        },
      ),
    )
  } else if tab == 2 {
    groups.push(
      ui_ribbon_group(
        "分析",
        [
          ui_ribbon_command(
            model,
            "sheet-data-cf",
            "条件格式",
            "percent",
            SheetToggleCfPanel(!model.sheet_cf_panel_open()),
            compact~,
            enabled=has_sheet,
            selected=model.sheet_cf_panel_open(),
          ),
          ui_ribbon_command(
            model,
            "sheet-data-freeze",
            "冻结",
            "lock",
            SheetToggleFreezePanel(!model.sheet_freeze_panel_open()),
            compact~,
            enabled=has_sheet,
            selected=model.sheet_freeze_panel_open(),
          ),
          ui_ribbon_command(
            model,
            "sheet-data-validation",
            "验证",
            "check",
            SheetToggleValidationPanel(!model.sheet_validation_panel_open()),
            compact~,
            enabled=has_sheet,
            selected=model.sheet_validation_panel_open(),
          ),
          ui_ribbon_command(
            model,
            "sheet-data-comment",
            "批注",
            "message-circle",
            SheetToggleCommentPanel(!model.sheet_comment_panel_open()),
            compact~,
            enabled=has_sheet,
            selected=model.sheet_comment_panel_open(),
          ),
        ],
        if compact {
          146.0
        } else {
          250.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "查找视图",
        [
          ui_ribbon_command(
            model,
            "sheet-data-find",
            "查找",
            "search",
            SheetToggleFindPanel(!model.sheet_m5_find_open()),
            compact~,
            enabled=has_sheet,
            selected=model.sheet_m5_find_open(),
          ),
          ui_ribbon_command(
            model,
            "sheet-data-sort",
            "排序",
            "list",
            SheetToggleSortPanel(!model.sheet_m5_sort_open()),
            compact~,
            enabled=has_sheet,
            selected=model.sheet_m5_sort_open(),
          ),
          ui_ribbon_command(
            model,
            "sheet-data-filter",
            "筛选",
            "filter",
            SheetToggleFilterPanel(!model.sheet_m5_filter_open()),
            compact~,
            enabled=has_sheet,
            selected=model.sheet_m5_filter_open(),
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
  } else {
    groups.push(
      ui_ribbon_group(
        "缩放",
        [
          ui_ribbon_command(
            model,
            "sheet-view-out",
            "缩小",
            "minus",
            SheetZoomBy(-0.1),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "sheet-view-reset",
            (zoom * 100.0).to_int().to_string() + "%",
            "percent",
            SheetZoomBy(1.0 - zoom),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "sheet-view-in",
            "放大",
            "plus",
            SheetZoomBy(0.1),
            compact~,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "工作表",
        [
          ui_ribbon_command(
            model,
            "sheet-view-add",
            "新增",
            "plus",
            SheetAddSheet,
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-view-rename",
            "改名",
            "pencil",
            StartSheetRename,
            compact~,
            enabled=has_sheet,
          ),
          ui_ribbon_command(
            model,
            "sheet-view-delete",
            "删除",
            "trash-2",
            SheetDeleteSheet,
            compact~,
            enabled=has_sheet && model.sheet_names().length() > 1,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
  }
  let ribbon = ui_ribbon(
    model,
    ["开始", "插入", "数据", "视图"],
    groups,
    width,
  )
  if !ui_details_visible(model, width) {
    return ribbon
  }
  let more_groups : Array[@moui.View[Msg]] = [
    ui_ribbon_group(
      "数据视图",
      [
        ui_ribbon_command(
          model,
          "sheet-more-freeze",
          "冻结",
          "lock",
          SheetToggleFreezePanel(!model.sheet_freeze_panel_open()),
          compact~,
          enabled=has_sheet,
          selected=model.sheet_freeze_panel_open(),
        ),
        ui_ribbon_command(
          model,
          "sheet-more-find",
          "查找",
          "search",
          SheetToggleFindPanel(!model.sheet_m5_find_open()),
          compact~,
          enabled=has_sheet,
          selected=model.sheet_m5_find_open(),
        ),
        ui_ribbon_command(
          model,
          "sheet-more-sort",
          "排序",
          "list",
          SheetToggleSortPanel(!model.sheet_m5_sort_open()),
          compact~,
          enabled=has_sheet,
          selected=model.sheet_m5_sort_open(),
        ),
        ui_ribbon_command(
          model,
          "sheet-more-filter",
          "筛选",
          "filter",
          SheetToggleFilterPanel(!model.sheet_m5_filter_open()),
          compact~,
          enabled=has_sheet,
          selected=model.sheet_m5_filter_open(),
        ),
      ],
      if compact {
        146.0
      } else {
        250.0
      },
    ),
  ]
  if !rich_format {
    more_groups.push(sheet_font_color_group(model))
    more_groups.push(sheet_fill_group(model))
    more_groups.push(sheet_align_group(model))
  }
  @views.container(
    @views.column(
      [
        ribbon,
        @views.container(
          ui_ribbon_band(more_groups, width),
          width~,
          height=ui_details_height(width),
          background=ui_surface_alt(),
          padding=ui_gap_xs(),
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

///|
fn sheet_cf_panel(model : Model, width : Double) -> @moui.View[Msg] {
  let inner_width = (width - 12.0).max(120.0)
  @views.container(
    @views.column(
      [
        @views.wrap(
          [
            @views.text(
              "阈值",
              role=@views.TextRole::Caption,
              width=28.0,
              height=24.0,
              align=@core.TextAlign::TextStart,
            ),
            @views.text_field(
              model.sheet_cf_threshold_draft(),
              on_input=text => SheetCfThresholdDraftChanged(text),
              key="mooffice-sheet-cf-threshold",
              placeholder="30",
              variant=@views.TextFieldVariant::Outline,
              width=70.0,
              height=28.0,
            ),
            @views.text(
              "上限",
              role=@views.TextRole::Caption,
              width=28.0,
              height=24.0,
              align=@core.TextAlign::TextStart,
            ),
            @views.text_field(
              model.sheet_cf_threshold2_draft(),
              on_input=text => SheetCfThreshold2DraftChanged(text),
              key="mooffice-sheet-cf-threshold2",
              placeholder="80",
              variant=@views.TextFieldVariant::Outline,
              width=70.0,
              height=28.0,
            ),
            @views.text(
              "填充",
              role=@views.TextRole::Caption,
              width=28.0,
              height=24.0,
              align=@core.TextAlign::TextStart,
            ),
            @views.text_field(
              model.sheet_cf_fill_draft(),
              on_input=text => SheetCfFillDraftChanged(text),
              key="mooffice-sheet-cf-fill",
              placeholder="FFC7CE",
              variant=@views.TextFieldVariant::Outline,
              width=82.0,
              height=28.0,
            ),
            @views.text(
              "字体",
              role=@views.TextRole::Caption,
              width=28.0,
              height=24.0,
              align=@core.TextAlign::TextStart,
            ),
            @views.text_field(
              model.sheet_cf_font_draft(),
              on_input=text => SheetCfFontDraftChanged(text),
              key="mooffice-sheet-cf-font",
              placeholder="9C0006",
              variant=@views.TextFieldVariant::Outline,
              width=82.0,
              height=28.0,
            ),
          ],
          width=inner_width,
          spacing=4.0,
          row_spacing=4.0,
        ),
        @views.wrap(
          [
            action_button("数据条", SheetApplyDataBar, 56.0),
            action_button("红-黄-绿", SheetApplyColorScale, 64.0),
            action_button("三级图标", SheetApplyIconSet, 64.0),
            action_button(
              "大于",
              SheetApplyCellIs(@xlsx_engine.ConditionalGreaterThan),
              44.0,
            ),
            action_button(
              "小于",
              SheetApplyCellIs(@xlsx_engine.ConditionalLessThan),
              44.0,
            ),
            action_button(
              "等于",
              SheetApplyCellIs(@xlsx_engine.ConditionalEqual),
              44.0,
            ),
            action_button(
              "介于",
              SheetApplyCellIs(@xlsx_engine.ConditionalBetween),
              44.0,
            ),
            action_button("清除", SheetClearConditionalFormats, 50.0),
            if width >= 1000.0 {
              @views.text(
                "新规则按上游顺序追加；清除会移除所选范围覆盖的规则",
                role=@views.TextRole::Caption,
                width=(inner_width - 8.0).max(120.0),
                height=24.0,
                align=@core.TextAlign::TextStart,
                wrap=true,
              ).foreground(ui_text_muted())
            } else {
              @views.text(
                "",
                role=@views.TextRole::Caption,
                width=0.0,
                height=0.0,
              )
            },
          ],
          width=inner_width,
          spacing=4.0,
          row_spacing=4.0,
        ),
      ],
      spacing=2.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=2.0,
  )
}

///|
fn sheet_freeze_panel(model : Model, width : Double) -> @moui.View[Msg] {
  let freeze = model.sheet_freeze_panes()
  let inner_width = (width - 12.0).max(120.0)
  @views.container(
    @views.column(
      [
        @views.wrap(
          [
            action_button("冻结当前行以上", SheetFreezeRows, 108.0),
            action_button("冻结当前列以左", SheetFreezeCols, 108.0),
            action_button("冻结到当前单元格", SheetFreezeAtCell, 116.0),
            action_button(
              "取消冻结",
              SheetUnfreezePanes,
              70.0,
              enabled=freeze.is_frozen(),
            ),
          ],
          width=inner_width,
          spacing=4.0,
          row_spacing=4.0,
        ),
        @views.text(
          freeze.label() +
          (if freeze.top_left_cell != "" {
            " · 顶格 " + freeze.top_left_cell
          } else {
            ""
          }) +
          (if freeze.split_mode {
            " · 仅支持冻结，split panes 暂不可用"
          } else {
            ""
          }),
          role=@views.TextRole::Caption,
          width=inner_width,
          height=24.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(@core.Color::rgba(r=0.36, g=0.42, b=0.50)),
      ],
      spacing=2.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=2.0,
  )
}

///|
fn sheet_validation_panel(
  model : Model,
  panel_width : Double,
) -> @moui.View[Msg] {
  let inner_width = (panel_width - 24.0).max(120.0)
  let selected = model.sheet_selected_validation()
  let current_label = match selected {
    Some(rule) => rule.summary()
    None => "当前单元格无数据验证"
  }
  let children : Array[@moui.View[Msg]] = [
    @views.text(
      current_label,
      role=@views.TextRole::Caption,
      width=inner_width,
      height=40.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.12, g=0.30, b=0.44)),
    @views.text(
      "列表项（逗号分隔）",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
    @views.text_field(
      model.sheet_validation_items_draft(),
      on_input=text => SheetValidationItemsDraftChanged(text),
      key="mooffice-sheet-validation-items",
      placeholder="未开始, 进行中, 已完成",
      variant=@views.TextFieldVariant::Outline,
      width=inner_width,
      height=30.0,
    ),
    @views.wrap(
      [
        action_button(
          "允许空值：" +
          (if model.sheet_validation_allow_blank() { "是" } else { "否" }),
          SheetToggleValidationAllowBlank,
          104.0,
        ),
        action_button("应用", SheetApplyListValidation, 50.0),
        action_button("清除", SheetClearListValidation, 50.0),
      ],
      width=inner_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
    @views.text(
      "仅支持 List + inline items；范围/命名 list 保留为只读 Unsupported。",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=34.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.52, g=0.34, b=0.12)),
    @views.text(
      "工作表规则 " + model.sheet_validation_count().to_string() + " 条",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
  ]
  for rule in model.sheet_data_validations() {
    children.push(
      @views.text(
        rule.range_address() +
        " · " +
        rule.kind.label() +
        (if rule.is_list() { " · " + rule.items.join("/") } else { "" }),
        role=@views.TextRole::Caption,
        width=inner_width,
        height=24.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(
        if rule.is_list() {
          @core.Color::rgba(r=0.20, g=0.38, b=0.54)
        } else {
          @core.Color::rgba(r=0.68, g=0.30, b=0.16)
        },
      ),
    )
  }
  @views.container(
    @views.column(children, spacing=4.0, align=@views.CrossAlign::Stretch),
    width=panel_width,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=4.0,
  )
}

///|
fn sheet_comment_panel(model : Model, panel_width : Double) -> @moui.View[Msg] {
  let inner_width = (panel_width - 24.0).max(120.0)
  let selected = model.sheet_selected_comment()
  let has_comment = selected is Some(_)
  let current_label = match selected {
    Some(comment) =>
      comment.anchor_ref() +
      " · " +
      comment.author +
      (if comment.has_diagnostic() {
        " · 诊断（原始批注已保留）"
      } else {
        ""
      })
    None => "当前单元格无批注"
  }
  let children : Array[@moui.View[Msg]] = [
    @views.text(
      current_label,
      role=@views.TextRole::Caption,
      width=inner_width,
      height=24.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.52, g=0.16, b=0.18)),
    @views.text(
      "作者",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
    @views.text_field(
      model.sheet_comment_author_draft(),
      on_input=text => SheetCommentAuthorDraftChanged(text),
      key="mooffice-sheet-comment-author",
      placeholder="wzzc-dev",
      variant=@views.TextFieldVariant::Outline,
      width=inner_width,
      height=30.0,
    ),
    @views.text(
      "纯文本（保留换行）",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
    @views.text_area(
      model.sheet_comment_text_draft(),
      on_input=text => SheetCommentTextDraftChanged(text),
      placeholder="输入批注文本",
      lines=3,
      variant=@views.TextFieldVariant::Outline,
      width=inner_width,
      line_height=24.0,
    ),
    @views.row(
      [
        action_button("添加", SheetAddComment, 50.0, enabled=!has_comment),
        action_button("更新", SheetReplaceComment, 50.0, enabled=has_comment),
        action_button("删除", SheetDeleteComment, 50.0, enabled=has_comment),
      ],
      spacing=4.0,
      align=@views.CrossAlign::Center,
    ),
    @views.text(
      "不支持回复/线程、富文本、图片、@提醒或作者管理。",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=24.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.52, g=0.34, b=0.12)),
    @views.text(
      "工作表批注 " + model.sheet_comment_count().to_string() + " 条",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
  ]
  for comment in model.sheet_comments() {
    children.push(
      @views.text(
        comment.anchor_ref() +
        " · " +
        comment.author +
        " · " +
        comment.preview(),
        role=@views.TextRole::Caption,
        width=inner_width,
        height=24.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(
        if comment.has_diagnostic() {
          @core.Color::rgba(r=0.68, g=0.30, b=0.16)
        } else {
          @core.Color::rgba(r=0.20, g=0.38, b=0.54)
        },
      ),
    )
  }
  @views.container(
    @views.column(children, spacing=4.0, align=@views.CrossAlign::Stretch),
    width=panel_width,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=4.0,
  )
}

///|
fn sheet_tools_open(model : Model) -> Bool {
  model.sheet_cf_panel_open() ||
  model.sheet_freeze_panel_open() ||
  model.sheet_validation_panel_open() ||
  model.sheet_comment_panel_open() ||
  model.sheet_m5_find_open() ||
  model.sheet_m5_sort_open() ||
  model.sheet_m5_filter_open()
}

///|
fn sheet_data_tool_group(
  title : String,
  message : Msg,
  body : @moui.View[Msg],
  width : Double,
) -> @moui.View[Msg] {
  @views.column(
    [
      @views.row(
        [
          @views.text(
            title,
            role=@views.TextRole::Overline,
            width=(width - 52.0).max(60.0),
            height=24.0,
            align=@core.TextAlign::TextStart,
            ellipsis=true,
          ).foreground(ui_text_muted()),
          action_button("收起", message, 44.0),
        ],
        justify=@views.MainAlign::Between,
        align=@views.CrossAlign::Center,
      ),
      ui_section_divider(width),
      body,
    ],
    spacing=5.0,
    align=@views.CrossAlign::Stretch,
  )
}

///|
fn sheet_data_tools_panel(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let content_width = (width - ui_gap_2xl()).max(160.0)
  let groups : Array[@moui.View[Msg]] = []
  if model.sheet_cf_panel_open() {
    groups.push(
      sheet_data_tool_group(
        "条件格式",
        SheetToggleCfPanel(false),
        sheet_cf_panel(model, content_width),
        content_width,
      ),
    )
  }
  if model.sheet_freeze_panel_open() {
    groups.push(
      sheet_data_tool_group(
        "冻结窗格",
        SheetToggleFreezePanel(false),
        sheet_freeze_panel(model, content_width),
        content_width,
      ),
    )
  }
  if model.sheet_validation_panel_open() {
    groups.push(
      sheet_data_tool_group(
        "数据验证",
        SheetToggleValidationPanel(false),
        sheet_validation_panel(model, content_width),
        content_width,
      ),
    )
  }
  if model.sheet_comment_panel_open() {
    groups.push(
      sheet_data_tool_group(
        "批注",
        SheetToggleCommentPanel(false),
        sheet_comment_panel(model, content_width),
        content_width,
      ),
    )
  }
  if model.sheet_m5_find_open() {
    groups.push(
      sheet_data_tool_group(
        "查找替换",
        SheetToggleFindPanel(false),
        sheet_m5_find_row(model, content_width),
        content_width,
      ),
    )
  }
  if model.sheet_m5_sort_open() {
    groups.push(
      sheet_data_tool_group(
        "排序",
        SheetToggleSortPanel(false),
        sheet_m5_sort_row(model, content_width),
        content_width,
      ),
    )
  }
  if model.sheet_m5_filter_open() {
    groups.push(
      sheet_data_tool_group(
        "筛选",
        SheetToggleFilterPanel(false),
        sheet_m5_filter_row(model, content_width),
        content_width,
      ),
    )
  }
  let summary = groups.length().to_string() + " 个工具已打开"
  @views.container(
    @views.column(
      [
        @views.text(
          "数据工具",
          role=@views.TextRole::Title,
          width=content_width,
          height=26.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(ui_text()),
        @views.text(
          summary,
          role=@views.TextRole::Caption,
          width=content_width,
          height=18.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(ui_text_muted()),
        ui_section_divider(content_width),
        @views.scroll_view(
          @views.column(
            groups,
            spacing=ui_gap_md(),
            align=@views.CrossAlign::Stretch,
          ),
          width=content_width,
          height=(height - 64.0).max(100.0),
          shows_indicator=true,
          indicator_inset=3.0,
          indicator_width=4.0,
        ),
      ],
      spacing=ui_gap_xs(),
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    height~,
    background=ui_surface(),
    padding=ui_gap_md(),
  )
}

///|
fn sheet_tab_strip_height(model : Model) -> Double {
  if model.sheet_rename_open() {
    62.0
  } else {
    38.0
  }
}

///|
fn sheet_tab_strip(model : Model, width : Double) -> @moui.View[Msg] {
  let names = model.sheet_names()
  let has_sheet = model.sheet_state.workbook is Some(_)
  let rename_open = model.sheet_rename_open()
  let controls_width = 96.0
  let tabs_width = (width - controls_width - ui_gap_sm() * 3.0).max(80.0)
  let tab_width = if names.length() == 0 {
    96.0
  } else {
    (tabs_width / names.length().to_double()).max(52.0).min(128.0)
  }
  let tabs : Array[@moui.View[Msg]] = []
  for index in 0..<names.length() {
    let selected = index == model.active_sheet_index()
    let label = "\{(index + 1).to_string()}  " + names[index]
    tabs.push(
      @views.container(
        @views.column(
          [
            @views.text(
              label,
              role=@views.TextRole::Caption,
              width=(tab_width - ui_gap_xs() * 2.0).max(28.0),
              height=24.0,
              align=@core.TextAlign::TextCenter,
              ellipsis=true,
            ).foreground(if selected { ui_accent() } else { ui_text() }),
            @views.container(
              @views.text(
                "",
                role=@views.TextRole::Caption,
                width=(tab_width - ui_gap_xs() * 2.0).max(20.0),
                height=2.0,
              ),
              width=(tab_width - ui_gap_xs() * 2.0).max(20.0),
              height=2.0,
              background=if selected { ui_accent() } else { ui_transparent() },
              corner_radius=0.0,
              padding=0.0,
            ),
          ],
          spacing=0.0,
          justify=@views.MainAlign::End,
          align=@views.CrossAlign::Center,
        ),
        width=tab_width,
        height=28.0,
        background=if selected { ui_surface() } else { ui_transparent() },
        corner_radius=0.0,
        padding=ui_gap_xs(),
      )
      .on_tap(SelectSheet(index))
      .semantics_role(@core.SemanticsRole::Tab)
      .semantics_selected(selected~)
      .semantics_description(label),
    )
  }
  let tab_view : @moui.View[Msg] = if names.length() == 0 {
    @views.text(
      "未加载工作簿，打开文件或加载示例开始",
      role=@views.TextRole::Caption,
      width=tabs_width,
      height=28.0,
      align=@core.TextAlign::TextStart,
      ellipsis=true,
    ).foreground(ui_text_muted())
  } else {
    @views.scroll_view(
      @views.row(tabs, spacing=0.0, align=@views.CrossAlign::Stretch).frame(
        width=(tab_width * names.length().to_double()).max(tabs_width),
        max_height=28.0,
      ),
      width=tabs_width,
      height=28.0,
    )
  }
  let controls = @views.row(
    [
      ui_icon_toggle(
        model,
        "sheet-tab-add",
        "plus",
        "新增工作表",
        SheetAddSheet,
        width=28.0,
        enabled=has_sheet,
      ),
      ui_icon_toggle(
        model,
        "sheet-tab-rename",
        "pencil",
        "重命名工作表",
        StartSheetRename,
        width=28.0,
        enabled=has_sheet,
      ),
      ui_icon_toggle(
        model,
        "sheet-tab-delete",
        "trash-2",
        "删除工作表",
        SheetDeleteSheet,
        width=28.0,
        enabled=has_sheet && names.length() > 1,
      ),
    ],
    spacing=ui_gap_xs(),
    align=@views.CrossAlign::Center,
  )
  let rows : Array[@moui.View[Msg]] = []
  if rename_open {
    rows.push(
      @views.row(
        [
          @views.text_field(
            model.sheet_rename_draft(),
            on_input=text => SheetRenameDraftChanged(text),
            on_submit=Some(CommitSheetRename),
            on_cancel=CancelSheetRename,
            key="mooffice-sheet-rename",
            placeholder="新工作表名",
            variant=@views.TextFieldVariant::Outline,
            width=(width - 176.0).max(120.0),
            height=24.0,
          ),
          action_button("确认", CommitSheetRename, 54.0, enabled=has_sheet),
          action_button("取消", CancelSheetRename, 48.0),
        ],
        spacing=ui_gap_xs(),
        align=@views.CrossAlign::Center,
      ).frame(width=(width - ui_gap_sm()).max(120.0), max_height=24.0),
    )
  }
  rows.push(
    @views.row(
      [tab_view, @views.spacer(min_length=ui_gap_sm(), weight=1.0), controls],
      spacing=ui_gap_xs(),
      justify=@views.MainAlign::Start,
      align=@views.CrossAlign::Center,
    ).frame(width=(width - ui_gap_sm()).max(120.0), max_height=28.0),
  )
  @views.column(
    [
      @views.divider(
        axis=@core.Axis::Horizontal,
        thickness=1.0,
        color=ui_border(),
        inset=0.0,
      ),
      @views.container(
        @views.column(rows, spacing=0.0, align=@views.CrossAlign::Stretch),
        width~,
        height=sheet_tab_strip_height(model) - 1.0,
        padding=ui_gap_xs(),
        background=ui_surface_alt(),
      ),
    ],
    spacing=0.0,
    align=@views.CrossAlign::Stretch,
  ).frame(width~, height=sheet_tab_strip_height(model))
}

///|
fn draw_sheet_canvas(
  ctx : @views.PaintContext,
  model : Model,
  frame : @core.Rect,
) -> Unit {
  @views.fill_rect(ctx, frame, ui_canvas_desk())
  match model.sheet_state.workbook {
    Some(workbook) => {
      let viewport = @sheet_renderer.GridViewport::new(
        frame.size.width.max(1.0),
        frame.size.height.max(1.0),
        scroll_x=model.sheet_state.scroll_x,
        scroll_y=model.sheet_state.scroll_y,
        zoom=model.sheet_state.zoom,
      )
      @sheet_renderer.draw_sheet_with(
        ctx,
        workbook,
        model.sheet_state.active_sheet,
        model.sheet_state.anchor_row,
        model.sheet_state.anchor_col,
        model.sheet_state.selected_row,
        model.sheet_state.selected_col,
        viewport,
        frame,
        resize_hover=model.sheet_state.resize_hover,
        selected_chart=model.sheet_state.selected_chart,
        hidden_rows=model.sheet_state.m5.filter_state.hidden_rows,
        find_hits=sheet_m5_find_addresses(model.sheet_state.m5),
      )
    }
    None => ()
  }
}

///|
fn sheet_pointer_message(event : @core.PointerEvent, frame : @core.Rect) -> Msg {
  SheetPointer({
    x: event.position.x - frame.origin.x,
    y: event.position.y - frame.origin.y,
    width: frame.size.width,
    height: frame.size.height,
    phase: event.phase,
    wheel_x: event.wheel_delta.x,
    wheel_y: event.wheel_delta.y,
    control: event.modifiers.control,
    shift: event.modifiers.shift,
  })
}

///|
fn sheet_key_message(event : @core.KeyboardEvent) -> Msg {
  SheetKey({
    key: event.key,
    code: event.code,
    pressed: event.pressed,
    repeat: event.repeat,
    shift: event.modifiers.shift,
    control: event.modifiers.control,
    alt: event.modifiers.alt,
    meta: event.modifiers.meta,
  })
}

///|
fn sheet_canvas_surface(model : Model) -> @moui.View[Msg] {
  let cursor_icon = match model.sheet_state.resize_hover {
    Some(hit) =>
      match hit.kind {
        SheetColResize => @core.CursorIcon::CursorColResize
        SheetRowResize => @core.CursorIcon::CursorRowResize
      }
    None => @core.CursorIcon::CursorCell
  }
  @views.measured_canvas(
    measure=(constraints, _text_system) => {
      constraints.constrain(
        @core.Size::new(
          width=constraints.max.width,
          height=constraints.max.height,
        ),
      )
    },
    draw=(ctx, frame) => draw_sheet_canvas(ctx, model, frame),
    semantics_label="MoSheet 虚拟表格画布",
  )
  .cursor(@core.CursorStyle::Icon(cursor_icon))
  .on_pointer(sheet_pointer_message)
  .on_key(sheet_key_message)
  .on_double_tap(StartCellEdit)
}

///|
fn sheet_in_place_editor(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg]? {
  if !model.sheet_is_editing() {
    return None
  }
  if model.sheet_state.workbook is None {
    return None
  }
  let sheet = match model.sheet_state.workbook {
    Some(workbook) =>
      workbook.sheet_at(model.sheet_state.active_sheet) catch {
        _ => return None
      }
    None => return None
  }
  let metrics = match sheet_metrics(model.sheet_state) {
    Some(metrics) => metrics
    None => return None
  }
  let viewport = @sheet_renderer.GridViewport::new(
    width.max(1.0),
    height.max(1.0),
    scroll_x=model.sheet_state.scroll_x,
    scroll_y=model.sheet_state.scroll_y,
    zoom=model.sheet_state.zoom,
  )
  let rect = @sheet_renderer.cell_edit_rect_frozen(
    metrics,
    viewport,
    sheet,
    model.sheet_state.selected_row,
    model.sheet_state.selected_col,
  )
  Some(
    @views.text_field(
      model.sheet_state.edit_draft,
      on_input=text => CellDraftChanged(text),
      on_submit=Some(CommitCell),
      on_cancel=CancelCellEdit,
      key="mooffice-sheet-inline-cell-edit",
      placeholder="输入单元格内容",
      variant=@views.TextFieldVariant::Outline,
      width=(rect.size.width - 4.0).max(80.0),
      height=(rect.size.height + 6.0).max(30.0),
    ).offset(dx=rect.origin.x + 1.0, dy=(rect.origin.y - 3.0).max(0.0)),
  )
}

///|
fn sheet_canvas_area(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [sheet_canvas_surface(model)]
  match sheet_in_place_editor(model, width, height) {
    Some(editor) => children.push(editor)
    None => ()
  }
  @views.expanded(@views.stack(children), weight=1.0)
}

///|
fn sheet_workspace(
  model : Model,
  canvas_width : Double,
  canvas_height : Double,
  right_panel_width : Double,
) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [
    @views.column(
      [
        sheet_canvas_area(
          model,
          canvas_width,
          (canvas_height - sheet_tab_strip_height(model)).max(120.0),
        ),
        sheet_tab_strip(model, canvas_width),
      ],
      spacing=0.0,
      align=@views.CrossAlign::Stretch,
    ).frame(width=canvas_width, height=canvas_height),
  ]
  if sheet_tools_open(model) {
    children.push(ui_vertical_divider(canvas_height))
    children.push(
      sheet_data_tools_panel(model, right_panel_width, canvas_height),
    )
  }
  @views.row(children, spacing=0.0, align=@views.CrossAlign::Stretch)
}

///|
fn sheet_status_line(model : Model, width : Double) -> @moui.View[Msg] {
  let names = model.sheet_names()
  let active = model.active_sheet_index()
  let sheet_name = if active >= 0 && active < names.length() {
    names[active]
  } else {
    "无工作表"
  }
  let address = model.sheet_selection_address()
  let size = model.sheet_selection_size()
  let selection_label = if address == model.selected_cell().ref_name() {
    "单元格 " + address
  } else if ui_narrow(width) {
    "范围 " +
    address.replace_all(old="已选择范围 ", new="") +
    " · " +
    size
  } else {
    "范围 " + address + " · " + size
  }
  let freeze = model.sheet_freeze_panes()
  let left : Array[@moui.View[Msg]] = [
    ui_status_text_item(
      ui_truncate_chars(sheet_name, 18) +
      " · " +
      (active + 1).to_string() +
      "/" +
      names.length().to_string(),
      112.0,
    ),
    ui_status_text_item(ui_truncate_chars(selection_label, 30), 132.0),
    ui_status_text_item(ui_save_status_label(model), 58.0),
  ]
  let problem = match model.sheet_state.error {
    Some(message) => "错误：" + ui_truncate_chars(message, 16)
    None =>
      if model.sheet_state.status.contains("失败") ||
        model.sheet_state.status.contains("错误") {
        ui_truncate_chars(model.sheet_state.status, 16)
      } else {
        ""
      }
  }
  if problem != "" {
    left.push(ui_status_text_item(problem, 132.0))
  }
  if freeze.is_frozen() {
    left.push(
      ui_status_text_item(
        "冻结 " + ui_truncate_chars(freeze.label(), 16),
        110.0,
      ),
    )
  }
  if width >= 1100.0 {
    let summary = model.sheet_m5_summary()
    if summary != "" {
      left.push(ui_status_text_item(summary, 260.0, ellipsis=false))
    }
  } else {
    let compact = if ui_narrow(width) {
      sheet_m5_tiny_summary(model)
    } else {
      sheet_m5_compact_summary(model)
    }
    if compact != "" {
      left.push(ui_status_text_item(compact, 110.0))
    }
  }
  let zoom = model.sheet_zoom()
  let right = [
    ui_status_zoom(
      model,
      zoom,
      SheetZoomBy(-0.1),
      SheetZoomBy(1.0 - zoom),
      SheetZoomBy(0.1),
      if ui_narrow(width) {
        90.0
      } else {
        116.0
      },
    ),
  ]
  ui_status_bar_views(left, right, width)
}

///|
fn sheet_m5_compact_summary(model : Model) -> String {
  let m5 = model.sheet_state.m5
  let parts : Array[String] = []
  if m5.find_count > 0 {
    parts.push("查找 " + m5.find_count.to_string())
  }
  if m5.sort_status != "排序未执行" {
    parts.push("排序已执行")
  }
  if m5.filter_state.active {
    parts.push(
      "筛选 隐藏 " +
      m5.filter_state.hidden_rows.length().to_string() +
      " 行",
    )
  }
  parts.join(" · ")
}

///|
/// Keeps the 720 DIP status bar scannable: one CJK glyph plus a count per
/// active view feature instead of the full sentence shown at wider sizes.
fn sheet_m5_tiny_summary(model : Model) -> String {
  let m5 = model.sheet_state.m5
  let parts : Array[String] = []
  if m5.find_count > 0 {
    parts.push("查" + m5.find_count.to_string())
  }
  if m5.sort_status != "排序未执行" {
    parts.push("排过")
  }
  if m5.filter_state.active {
    parts.push("筛过")
  }
  parts.join(" ")
}

///|
fn sheet_view(model : Model, viewport : @core.Size) -> @moui.View[Msg] {
  let width = viewport.width.max(720.0)
  let height = viewport.height.max(480.0)
  let tools_panel_width = if sheet_tools_open(model) {
    ui_sheet_panel_width(width)
  } else {
    0.0
  }
  let divider_count = 1.0
  let canvas_width = (width - tools_panel_width - divider_count).max(280.0)
  let details_height = if ui_details_visible(model, width) {
    ui_details_height(width)
  } else {
    0.0
  }
  let available = (height -
  ui_title_height() -
  ui_toolbar_height(width) -
  ui_formula_bar_height() -
  details_height -
  ui_status_height()).max(0.0)
  @views.container(
    {
      let children : Array[@moui.View[Msg]] = [
        title_bar(model, width),
        sheet_ribbon(model, width),
        formula_bar(model, width),
      ]
      children.push(
        @views.expanded(
          sheet_workspace(model, canvas_width, available, tools_panel_width),
          weight=1.0,
        ),
      )
      children.push(sheet_status_line(model, width))
      @views.column(children, spacing=0.0, align=@views.CrossAlign::Stretch).frame(
        width~,
        height~,
      )
    },
    width~,
    height~,
    background=ui_bg(),
    padding=0.0,
  ).theme(ui_theme())
}

///|
fn write_font_color_group(model : Model) -> @moui.View[Msg] {
  let editable = model.write_selected_paragraph_editable() &&
    model.write_selected_run_index() is Some(_)
  ui_ribbon_group(
    "字色",
    [
      ui_color_toggle(
        model,
        "write-fmt-blue",
        "文字 深蓝",
        @core.Color::rgba(r=31.0 / 255.0, g=78.0 / 255.0, b=121.0 / 255.0),
        WriteSetColor(@docx_engine.MoDocColor::new(31, 78, 121)),
        enabled=editable,
      ),
      ui_color_toggle(
        model,
        "write-fmt-orange",
        "文字 橙色",
        @core.Color::rgba(r=197.0 / 255.0, g=90.0 / 255.0, b=17.0 / 255.0),
        WriteSetColor(@docx_engine.MoDocColor::new(197, 90, 17)),
        enabled=editable,
      ),
      ui_color_toggle(
        model,
        "write-fmt-teal",
        "文字 青色",
        @core.Color::rgba(r=0.0, g=128.0 / 255.0, b=128.0 / 255.0),
        WriteSetColor(@docx_engine.MoDocColor::new(0, 128, 128)),
        enabled=editable,
      ),
    ],
    88.0,
  )
}

///|
fn write_ribbon(model : Model, width : Double) -> @moui.View[Msg] {
  let compact = ui_compact_ribbon(width)
  let narrow = ui_narrow(width)
  let tab = ui_ribbon_selected_tab(model)
  let zoom = model.write_zoom()
  let pdf_available = model.write_pdf_available()
  let has_document = model.write_state.doc is Some(_)
  let break_count = model.write_page_break_count()
  let selected_paragraph = model.write_state.selected_paragraph is Some(_)
  let groups : Array[@moui.View[Msg]] = []
  if tab == 0 {
    let file_commands : Array[@moui.View[Msg]] = []
    if compact {
      file_commands.push(
        ui_ribbon_command(
          model,
          "write-home-open",
          "打开文件",
          "folder-open",
          OpenFileRequested,
          compact~,
        ),
      )
      if !narrow {
        file_commands.push(
          ui_ribbon_command(
            model,
            "write-home-save-as",
            "另存为",
            "file",
            SaveFileAsRequested,
            compact~,
          ),
        )
      }
      file_commands.push(
        ui_ribbon_command(
          model,
          "write-home-demo",
          "加载示例",
          "upload",
          LoadWriteDemo,
          compact~,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "write-home-save",
          "保存",
          "save",
          Save,
          compact~,
          primary=true,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "write-home-pdf",
          "导出 PDF",
          "download",
          ExportPdf,
          compact~,
          enabled=pdf_available,
        ),
      )
    } else {
      file_commands.push(
        ui_ribbon_command(
          model,
          "write-home-open",
          "打开文件",
          "folder-open",
          OpenFileRequested,
          large=true,
        ),
      )
      file_commands.push(
        ui_ribbon_command(
          model,
          "write-home-save",
          "保存",
          "save",
          Save,
          large=true,
          primary=true,
        ),
      )
      file_commands.push(
        ui_ribbon_small_stack(
          [
            ui_ribbon_command_small(
              model,
              "write-home-save-as",
              "另存为",
              "file",
              SaveFileAsRequested,
            ),
            ui_ribbon_command_small(
              model,
              "write-home-demo",
              "加载示例",
              "upload",
              LoadWriteDemo,
            ),
            ui_ribbon_command_small(
              model,
              "write-home-pdf",
              "导出 PDF",
              "download",
              ExportPdf,
              enabled=pdf_available,
            ),
          ],
          104.0,
        ),
      )
    }
    groups.push(
      ui_ribbon_group(
        "文件",
        file_commands,
        if compact {
          if narrow {
            146.0
          } else {
            182.0
          }
        } else {
          318.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "编辑",
        [
          ui_ribbon_command(
            model,
            "write-home-undo",
            "撤销",
            "arrow-left",
            Undo,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "write-home-redo",
            "重做",
            "arrow-right",
            Redo,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "write-home-edit",
            "编辑段落",
            "pencil",
            StartWriteParagraphEdit,
            compact~,
            enabled=has_document && selected_paragraph,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
    let format = match model.write_selected_run_format() {
      Some(format) => format
      None => @docx_engine.MoDocRunFormat::empty()
    }
    let editable = model.write_selected_paragraph_editable() &&
      model.write_selected_run_index() is Some(_)
    let align = match model.write_selected_alignment() {
      Some(value) => value
      None => @docx_engine.MoDocAlign::Unknown
    }
    let font_commands : Array[@moui.View[Msg]] = [
      ui_format_toggle(
        model,
        "write-fmt-bold",
        "B",
        WriteToggleBold,
        active=format.bold,
        enabled=editable,
      ),
      ui_format_toggle(
        model,
        "write-fmt-italic",
        "I",
        WriteToggleItalic,
        active=format.italic,
        enabled=editable,
      ),
      ui_format_toggle(
        model,
        "write-fmt-underline",
        "U",
        WriteToggleUnderline,
        active=format.underline,
        enabled=editable,
      ),
      ui_format_toggle(
        model,
        "write-fmt-12",
        "12",
        WriteSetFontSize(12.0),
        active=format.font_size_pt == Some(12.0),
        enabled=editable,
      ),
      ui_format_toggle(
        model,
        "write-fmt-14",
        "14",
        WriteSetFontSize(14.0),
        active=format.font_size_pt == Some(14.0),
        enabled=editable,
      ),
    ]
    if !narrow {
      font_commands.push(
        ui_format_toggle(
          model,
          "write-fmt-16",
          "16",
          WriteSetFontSize(16.0),
          active=format.font_size_pt == Some(16.0),
          enabled=editable,
        ),
      )
    }
    groups.push(
      ui_ribbon_group(
        "字体",
        font_commands,
        if compact {
          if narrow {
            162.0
          } else {
            190.0
          }
        } else {
          190.0
        },
      ),
    )
    if !narrow {
      groups.push(write_font_color_group(model))
    }
    groups.push(
      ui_ribbon_group(
        "对齐",
        [
          ui_format_toggle(
            model,
            "write-fmt-left",
            "左",
            WriteSetAlignment(@docx_engine.MoDocAlign::Left),
            active=align == @docx_engine.MoDocAlign::Left,
            enabled=editable,
          ),
          ui_format_toggle(
            model,
            "write-fmt-center",
            "中",
            WriteSetAlignment(@docx_engine.MoDocAlign::Center),
            active=align == @docx_engine.MoDocAlign::Center,
            enabled=editable,
          ),
          ui_format_toggle(
            model,
            "write-fmt-right",
            "右",
            WriteSetAlignment(@docx_engine.MoDocAlign::Right),
            active=align == @docx_engine.MoDocAlign::Right,
            enabled=editable,
          ),
        ],
        94.0,
      ),
    )
    groups.push(
      ui_ribbon_group(
        "段落",
        [
          ui_format_toggle(
            model,
            "write-fmt-insert-p",
            if compact {
              "插入段"
            } else {
              "插入段落"
            },
            InsertWriteParagraph,
            width=if compact { 54.0 } else { 64.0 },
            enabled=has_document,
          ),
          ui_format_toggle(
            model,
            "write-fmt-delete-p",
            if compact {
              "删除段"
            } else {
              "删除段落"
            },
            DeleteWriteParagraph,
            width=if compact { 54.0 } else { 64.0 },
            enabled=has_document,
          ),
        ],
        if compact {
          114.0
        } else {
          130.0
        },
      ),
    )
  } else if tab == 1 {
    groups.push(
      ui_ribbon_group(
        "表格",
        [
          ui_ribbon_command(
            model,
            "write-insert-structure",
            "表格结构",
            "table",
            ToggleWriteStructurePanel,
            compact~,
            selected=model.write_structure_panel_open(),
          ),
          ui_ribbon_command(
            model,
            "write-insert-format",
            "单元格格式",
            "grid-3x3",
            ToggleWriteFormatPanel,
            compact~,
            selected=model.write_format_panel_open(),
          ),
        ],
        if compact {
          74.0
        } else {
          126.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "分页",
        [
          ui_ribbon_command(
            model,
            "write-insert-break",
            "插入分页符",
            "plus",
            InsertWritePageBreak,
            compact~,
            enabled=has_document && selected_paragraph,
          ),
          ui_ribbon_command(
            model,
            "write-insert-break-del",
            "删除分页符",
            "trash-2",
            DeleteWritePageBreak,
            compact~,
            enabled=break_count > 0,
          ),
        ],
        if compact {
          74.0
        } else {
          126.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "页眉页脚",
        [
          ui_ribbon_command(
            model,
            "write-insert-hf",
            "页眉页脚",
            "file-text",
            ToggleWriteHeaderFooter,
            compact~,
            selected=model.write_header_footer_panel_open(),
          ),
        ],
        if compact {
          38.0
        } else {
          62.0
        },
      ),
    )
  } else if tab == 2 {
    groups.push(
      ui_ribbon_group(
        "页面",
        [
          ui_ribbon_command(
            model,
            "write-layout-setup",
            "页面设置",
            "settings",
            ToggleWritePageSetup,
            compact~,
            selected=model.write_page_setup_panel_open(),
          ),
          ui_ribbon_command(
            model,
            "write-layout-hf",
            "页眉页脚",
            "file-text",
            ToggleWriteHeaderFooter,
            compact~,
            selected=model.write_header_footer_panel_open(),
          ),
        ],
        if compact {
          74.0
        } else {
          126.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "文档",
        [
          ui_ribbon_command(
            model,
            "write-layout-m3",
            "M3 示例",
            "file",
            LoadWriteM3Demo,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "write-layout-m4",
            "M4 示例",
            "table",
            LoadWriteM4Demo,
            compact~,
          ),
          ui_ribbon_command(
            model,
            "write-layout-m5",
            "M5 示例",
            "file-text",
            LoadWriteM5Demo,
            compact~,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
  } else {
    groups.push(
      ui_ribbon_group(
        "查找",
        [
          ui_ribbon_command(
            model,
            "write-view-find",
            "查找",
            "search",
            ToggleWriteFindPanel,
            compact~,
            selected=model.write_m5_find_open(),
          ),
          ui_ribbon_command(
            model,
            "write-view-stats",
            "字数",
            "file-text",
            ToggleWriteStatsPanel,
            compact~,
            selected=model.write_m5_stats_open(),
          ),
        ],
        if compact {
          74.0
        } else {
          126.0
        },
      ),
    )
    groups.push(
      ui_ribbon_group(
        "缩放",
        [
          ui_ribbon_command(
            model,
            "write-view-out",
            "缩小",
            "minus",
            WriteZoomBy(-0.1),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "write-view-reset",
            (zoom * 100.0).to_int().to_string() + "%",
            "percent",
            WriteZoomBy(1.0 - zoom),
            compact~,
          ),
          ui_ribbon_command(
            model,
            "write-view-in",
            "放大",
            "plus",
            WriteZoomBy(0.1),
            compact~,
          ),
        ],
        if compact {
          110.0
        } else {
          188.0
        },
      ),
    )
  }
  let ribbon = ui_ribbon(
    model,
    ["开始", "插入", "布局", "视图"],
    groups,
    width,
  )
  if !ui_details_visible(model, width) {
    return ribbon
  }
  let more_groups : Array[@moui.View[Msg]] = [
    ui_ribbon_group(
      "表格",
      [
        ui_ribbon_command(
          model,
          "write-more-structure",
          "表格结构",
          "table",
          ToggleWriteStructurePanel,
          compact~,
          selected=model.write_structure_panel_open(),
        ),
        ui_ribbon_command(
          model,
          "write-more-format",
          "单元格格式",
          "grid-3x3",
          ToggleWriteFormatPanel,
          compact~,
          selected=model.write_format_panel_open(),
        ),
      ],
      if compact {
        74.0
      } else {
        126.0
      },
    ),
    ui_ribbon_group(
      "页面",
      [
        ui_ribbon_command(
          model,
          "write-more-setup",
          "页面设置",
          "settings",
          ToggleWritePageSetup,
          compact~,
          selected=model.write_page_setup_panel_open(),
        ),
        ui_ribbon_command(
          model,
          "write-more-hf",
          "页眉页脚",
          "file-text",
          ToggleWriteHeaderFooter,
          compact~,
          selected=model.write_header_footer_panel_open(),
        ),
      ],
      if compact {
        74.0
      } else {
        126.0
      },
    ),
    ui_ribbon_group(
      "分页",
      [
        ui_ribbon_command(
          model,
          "write-more-break",
          "插入分页符",
          "plus",
          InsertWritePageBreak,
          compact~,
          enabled=has_document && selected_paragraph,
        ),
        ui_ribbon_command(
          model,
          "write-more-break-del",
          "删除分页符",
          "trash-2",
          DeleteWritePageBreak,
          compact~,
          enabled=break_count > 0,
        ),
      ],
      if compact {
        74.0
      } else {
        126.0
      },
    ),
    ui_ribbon_group(
      "示例",
      [
        ui_ribbon_command(
          model,
          "write-more-m3",
          "M3 示例",
          "file",
          LoadWriteM3Demo,
          compact~,
        ),
        ui_ribbon_command(
          model,
          "write-more-m4",
          "M4 示例",
          "table",
          LoadWriteM4Demo,
          compact~,
        ),
        ui_ribbon_command(
          model,
          "write-more-m5",
          "M5 示例",
          "file-text",
          LoadWriteM5Demo,
          compact~,
        ),
      ],
      if compact {
        110.0
      } else {
        188.0
      },
    ),
  ]
  if narrow {
    more_groups.push(
      ui_ribbon_group(
        "文件",
        [
          ui_ribbon_command(
            model,
            "write-more-save-as",
            "另存为",
            "file",
            SaveFileAsRequested,
            compact~,
          ),
        ],
        if compact {
          38.0
        } else {
          62.0
        },
      ),
    )
    more_groups.push(write_font_color_group(model))
    more_groups.push(
      ui_ribbon_group(
        "字号",
        [ui_format_toggle(model, "write-more-16", "16", WriteSetFontSize(16.0))],
        38.0,
      ),
    )
  }
  @views.container(
    @views.column(
      [
        ribbon,
        @views.container(
          ui_ribbon_band(more_groups, width),
          width~,
          height=ui_details_height(width),
          background=ui_surface_alt(),
          padding=ui_gap_xs(),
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
fn write_run_format_label(format : @docx_engine.MoDocRunFormat) -> String {
  let parts : Array[String] = []
  if format.bold {
    parts.push("粗体")
  }
  if format.italic {
    parts.push("斜体")
  }
  if format.underline {
    parts.push("下划线")
  }
  match format.font_size_pt {
    Some(size_pt) => parts.push("\{size_pt.to_int()}pt")
    None => ()
  }
  match format.color {
    Some(color) => parts.push("#" + color.to_hex())
    None => ()
  }
  if parts.length() == 0 {
    "默认格式"
  } else {
    let builder = StringBuilder()
    let mut first = true
    for part in parts {
      if !first {
        builder.write_string(" · ")
      }
      builder.write_string(part)
      first = false
    }
    builder.to_string()
  }
}

///|

///|

///|
fn write_header_footer_diagnostic(model : Model) -> String? {
  if model.write_header_footer_panel_open() {
    let reason = model.write_header_footer_reason()
    if reason != "" {
      return Some(reason)
    }
  }
  for variant in [@docx_engine.Default, @docx_engine.First, @docx_engine.Even] {
    for kind in [@docx_engine.Header, @docx_engine.Footer] {
      match model.write_header_footer(kind, variant) {
        Some(story) =>
          match story.diagnostic {
            Some(message) => return Some(message)
            None => ()
          }
        None => ()
      }
    }
  }
  None
}

///|

///|
fn write_border_presence(border : @docx_engine.MoDocBorder?) -> String {
  match border {
    Some(_) => "有"
    None => "无"
  }
}

///|
/// Shared side-panel heading: title plus collapse action on one compact row,
/// with a wrapped summary line underneath so long diagnostics never widen the
/// inspector.
fn write_panel_header(
  title : String,
  summary : String,
  message : Msg,
  width : Double,
  color~ : @core.Color = ui_text_muted(),
) -> @moui.View[Msg] {
  let inner_width = (width - 16.0).max(120.0)
  @views.column(
    [
      @views.row(
        [
          @views.text(
            title,
            role=@views.TextRole::Overline,
            width=(inner_width - 54.0).max(40.0),
            height=26.0,
            align=@core.TextAlign::TextStart,
          ),
          action_button("收起", message, 50.0),
        ],
        spacing=4.0,
        justify=@views.MainAlign::Between,
        align=@views.CrossAlign::Center,
      ),
      @views.text(
        summary,
        role=@views.TextRole::Caption,
        width=inner_width,
        height=20.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(color),
      ui_section_divider(inner_width),
    ],
    spacing=2.0,
    align=@views.CrossAlign::Stretch,
  )
}

///|
fn write_table_structure_panel(
  model : Model,
  width : Double,
) -> @moui.View[Msg] {
  let field_width = (width - 16.0).max(120.0)
  let table = model.write_selected_table()
  let cell = model.write_selected_origin_cell()
  let has_cell = cell is Some(_)
  let editable = match table {
    Some(value) => value.editable
    None => false
  }
  let rows = match table {
    Some(value) => value.rows
    None => 0
  }
  let columns = match table {
    Some(value) => value.columns
    None => 0
  }
  let merged = match table {
    Some(value) => value.merged_cell_count
    None => 0
  }
  let table_label = match table {
    Some(value) =>
      value.address +
      " · " +
      rows.to_string() +
      " 行 × " +
      columns.to_string() +
      " 列 · 合并 " +
      merged.to_string()
    None => "未选择表格"
  }
  let cell_label = match cell {
    Some(value) =>
      "第 " +
      (value.row + 1).to_string() +
      " 行 / 第 " +
      (value.column + 1).to_string() +
      " 列 · " +
      value.address +
      " · " +
      value.grid_span.to_string() +
      "×" +
      value.row_span.to_string()
    None => "未选择单元格"
  }
  let current_col_width = match (table, cell) {
    (Some(value), Some(origin)) =>
      match value.grid_width_pt(origin.column) {
        Some(width_pt) => "\{width_pt.to_int()} pt"
        None => "—"
      }
    _ => "—"
  }
  let current_row_height = match (table, cell) {
    (Some(value), Some(origin)) =>
      match value.row_height_pt(origin.row) {
        Some(height_pt) => "\{height_pt.to_int()} pt"
        None => "自动"
      }
    _ => "—"
  }
  let row_rule = match (table, cell) {
    (Some(value), Some(origin)) =>
      match value.row_at(origin.row) {
        Some(row) => row.height_rule
        None => @docx_engine.Auto
      }
    _ => @docx_engine.Auto
  }
  let reason = match table {
    Some(value) =>
      match write_table_readonly_reason(value) {
        Some(message) => message
        None => ""
      }
    None => "请先点击页面中的真实表格 cell，再使用结构编辑"
  }
  let merge_anchor = match model.write_merge_anchor_label() {
    Some(label) => label
    None => "未设置"
  }
  let policy = model.write_merge_policy()
  let children : Array[@moui.View[Msg]] = [
    write_panel_header(
      "表格结构",
      table_label,
      ToggleWriteStructurePanel,
      width,
      color=@core.Color::rgba(r=0.12, g=0.34, b=0.28),
    ),
    @views.text(
      cell_label,
      role=@views.TextRole::Caption,
      width=field_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.22, g=0.30, b=0.40)),
  ]
  if reason != "" {
    children.push(
      @views.text(
        reason,
        role=@views.TextRole::Caption,
        width=field_width,
        height=32.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(@core.Color::rgba(r=0.62, g=0.28, b=0.16)),
    )
  }
  children.push(
    @views.wrap(
      [
        action_button(
          "上方插行",
          WriteInsertRowAbove,
          70.0,
          enabled=editable && has_cell,
        ),
        action_button(
          "下方插行",
          WriteInsertRowBelow,
          70.0,
          enabled=editable && has_cell,
        ),
        action_button(
          "删除行",
          WriteDeleteRow,
          58.0,
          enabled=editable && has_cell && rows > 1,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.wrap(
      [
        action_button(
          "左侧插列",
          WriteInsertColumnLeft,
          70.0,
          enabled=editable && has_cell,
        ),
        action_button(
          "右侧插列",
          WriteInsertColumnRight,
          70.0,
          enabled=editable && has_cell,
        ),
        action_button(
          "删除列",
          WriteDeleteColumn,
          58.0,
          enabled=editable && has_cell && columns > 1,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.wrap(
      [
        @views.text(
          "列宽 " + current_col_width,
          role=@views.TextRole::Caption,
          width=84.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ),
        @views.text_field(
          model.write_state.col_width_draft,
          on_input=text => WriteColumnWidthDraftChanged(text),
          on_submit=Some(WriteApplyColumnWidth),
          key="mooffice-write-col-width",
          placeholder="pt/cm",
          variant=@views.TextFieldVariant::Outline,
          width=62.0,
          height=30.0,
        ),
        action_button(
          "应用列宽",
          WriteApplyColumnWidth,
          78.0,
          enabled=editable && has_cell,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.wrap(
      [
        @views.text(
          "行高 " + current_row_height,
          role=@views.TextRole::Caption,
          width=84.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ),
        @views.text_field(
          model.write_state.row_height_draft,
          on_input=text => WriteRowHeightDraftChanged(text),
          on_submit=Some(WriteApplyRowHeight),
          key="mooffice-write-row-height",
          placeholder="pt/cm 正数",
          variant=@views.TextFieldVariant::Outline,
          width=86.0,
          height=30.0,
        ),
        action_button(
          "应用行高",
          WriteApplyRowHeight,
          78.0,
          enabled=editable && has_cell,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.wrap(
      [
        @views.text(
          "行高规则",
          role=@views.TextRole::Caption,
          width=56.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
        ),
        format_button(
          "自动",
          WriteRowHeightRuleChanged(@docx_engine.Auto),
          48.0,
          row_rule == @docx_engine.Auto,
        ),
        format_button(
          "至少",
          WriteRowHeightRuleChanged(@docx_engine.AtLeast),
          48.0,
          row_rule == @docx_engine.AtLeast,
        ),
        action_button(
          "固定",
          WriteRowHeightRuleChanged(@docx_engine.Exact),
          48.0,
          enabled=false,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.text(
      "exact 固定高度会被 pagelayout 忽略，已禁用；至少/自动可用。",
      role=@views.TextRole::Caption,
      width=field_width,
      height=24.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.50, g=0.36, b=0.22)),
  )
  children.push(
    @views.wrap(
      [
        action_button(
          "设为合并起点",
          WriteSetMergeAnchor,
          92.0,
          enabled=editable && has_cell,
        ),
        action_button(
          "合并到当前 cell",
          WriteMergeCells,
          112.0,
          enabled=editable &&
            has_cell &&
            model.write_merge_anchor_label() is Some(_),
        ),
        action_button(
          "拆分",
          WriteSplitCell,
          50.0,
          enabled=editable &&
            has_cell &&
            model.write_selected_origin_cell() is Some(cell) &&
            cell.merged,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.wrap(
      [
        @views.text(
          "起点 " + merge_anchor,
          role=@views.TextRole::Caption,
          width=116.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ),
        format_button(
          "保留左上",
          WriteSetMergePolicy(@docx_engine.KeepOrigin),
          74.0,
          policy == @docx_engine.KeepOrigin,
        ),
        format_button(
          "追加文本",
          WriteSetMergePolicy(@docx_engine.AppendText),
          74.0,
          policy == @docx_engine.AppendText,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  let diagnostic_suffix = match model.write_m4_diagnostics().get(0) {
    Some(note) => " 诊断：" + note
    None => ""
  }
  children.push(
    @views.text(
      "合并只允许矩形范围；非矩形/嵌套表格只读。" +
      diagnostic_suffix,
      role=@views.TextRole::Caption,
      width=field_width,
      height=32.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.42, g=0.38, b=0.26)),
  )
  @views.container(
    @views.column(children, spacing=4.0, align=@views.CrossAlign::Stretch),
    width~,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=4.0,
  )
}

///|
fn write_cell_format_panel(model : Model, width : Double) -> @moui.View[Msg] {
  let field_width = (width - 16.0).max(120.0)
  let table = model.write_selected_table()
  let cell = model.write_selected_origin_cell()
  let editable = (match table {
      Some(value) => value.editable
      None => false
    }) &&
    cell is Some(_)
  let reason = match table {
    Some(value) =>
      match write_table_readonly_reason(value) {
        Some(message) => message
        None => ""
      }
    None => "请先点击页面中的真实表格 cell"
  }
  let cell_label = match cell {
    Some(value) =>
      value.address +
      " · 底纹 " +
      (match value.shading {
        Some(color) => "#" + color.to_hex()
        None => "无"
      }) +
      " · 上/下/左/右 " +
      write_border_presence(value.borders.top) +
      "/" +
      write_border_presence(value.borders.bottom) +
      "/" +
      write_border_presence(value.borders.left) +
      "/" +
      write_border_presence(value.borders.right)
    None => "未选择单元格"
  }
  let horizontal = match cell {
    Some(value) => value.horizontal_alignment
    None => @docx_engine.Unknown
  }
  let vertical = match cell {
    Some(value) => value.vertical_alignment
    None => @docx_engine.Unknown
  }
  let children : Array[@moui.View[Msg]] = [
    write_panel_header(
      "单元格格式",
      cell_label,
      ToggleWriteFormatPanel,
      width,
      color=@core.Color::rgba(r=0.18, g=0.32, b=0.48),
    ),
  ]
  if reason != "" {
    children.push(
      @views.text(
        reason,
        role=@views.TextRole::Caption,
        width=field_width,
        height=30.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(@core.Color::rgba(r=0.62, g=0.28, b=0.16)),
    )
  }
  children.push(
    @views.text(
      "底纹 solid fill",
      role=@views.TextRole::Caption,
      width=field_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  children.push(
    @views.wrap(
      [
        action_button(
          "浅蓝",
          WriteSetCellShading(Some(@docx_engine.MoDocColor::new(219, 238, 248))),
          54.0,
          enabled=editable,
        ),
        action_button(
          "浅黄",
          WriteSetCellShading(Some(@docx_engine.MoDocColor::new(255, 241, 181))),
          54.0,
          enabled=editable,
        ),
        action_button(
          "浅绿",
          WriteSetCellShading(Some(@docx_engine.MoDocColor::new(226, 239, 218))),
          54.0,
          enabled=editable,
        ),
        action_button(
          "清除底纹",
          WriteSetCellShading(None),
          78.0,
          enabled=editable,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.text(
      "边框（单线 1pt）",
      role=@views.TextRole::Caption,
      width=field_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  children.push(
    @views.wrap(
      [
        action_button(
          "上线",
          WriteSetCellBorderSide(WriteBorderTop),
          50.0,
          enabled=editable,
        ),
        action_button(
          "下线",
          WriteSetCellBorderSide(WriteBorderBottom),
          50.0,
          enabled=editable,
        ),
        action_button(
          "左线",
          WriteSetCellBorderSide(WriteBorderLeft),
          50.0,
          enabled=editable,
        ),
        action_button(
          "右线",
          WriteSetCellBorderSide(WriteBorderRight),
          50.0,
          enabled=editable,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.wrap(
      [
        action_button(
          "清除四边",
          WriteClearCellBorders,
          78.0,
          enabled=editable,
        ),
        @views.text(
          "复杂边框/主题样式只读",
          role=@views.TextRole::Caption,
          width=(field_width - 86.0).max(80.0),
          height=24.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.text(
      "水平对齐",
      role=@views.TextRole::Caption,
      width=field_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  children.push(
    @views.wrap(
      [
        format_button(
          "左",
          WriteSetCellHorizontalAlignment(@docx_engine.Left),
          48.0,
          horizontal == @docx_engine.Left,
          enabled=editable,
        ),
        format_button(
          "中",
          WriteSetCellHorizontalAlignment(@docx_engine.Center),
          48.0,
          horizontal == @docx_engine.Center,
          enabled=editable,
        ),
        format_button(
          "右",
          WriteSetCellHorizontalAlignment(@docx_engine.Right),
          48.0,
          horizontal == @docx_engine.Right,
          enabled=editable,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.text(
      "垂直对齐",
      role=@views.TextRole::Caption,
      width=field_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  children.push(
    @views.wrap(
      [
        format_button(
          "上",
          WriteSetCellVerticalAlignment(@docx_engine.Top),
          48.0,
          vertical == @docx_engine.Top,
          enabled=editable,
        ),
        format_button(
          "中",
          WriteSetCellVerticalAlignment(@docx_engine.Center),
          48.0,
          vertical == @docx_engine.Center,
          enabled=editable,
        ),
        format_button(
          "下",
          WriteSetCellVerticalAlignment(@docx_engine.Bottom),
          48.0,
          vertical == @docx_engine.Bottom,
          enabled=editable,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  )
  children.push(
    @views.text(
      "M4 仅写 w:shd/w:tcBorders/w:jc/w:vAlign 可读子集；未识别样式保留原 XML。",
      role=@views.TextRole::Caption,
      width=field_width,
      height=30.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ).foreground(@core.Color::rgba(r=0.42, g=0.40, b=0.28)),
  )
  @views.container(
    @views.column(children, spacing=4.0, align=@views.CrossAlign::Stretch),
    width~,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=4.0,
  )
}

///|
fn write_setup_field(
  model : Model,
  label : String,
  field : WritePageSetupField,
  key : String,
) -> @moui.View[Msg] {
  @views.row(
    [
      @views.text(
        label,
        role=@views.TextRole::Caption,
        width=28.0,
        height=24.0,
        align=@core.TextAlign::TextStart,
      ),
      @views.text_field(
        model.write_page_setup_draft(field),
        on_input=text => WritePageSetupDraftChanged(field, text),
        on_submit=Some(WriteApplyPageSetup),
        key~,
        placeholder="pt",
        variant=@views.TextFieldVariant::Outline,
        width=58.0,
        height=28.0,
      ),
    ],
    spacing=2.0,
    align=@views.CrossAlign::Center,
  )
}

///|
fn write_page_setup_panel(model : Model, width : Double) -> @moui.View[Msg] {
  let setup = model.write_page_setup()
  let editable = setup.editable && !setup.multi_section
  let field_width = (width - 16.0).max(120.0)
  let detail = if setup.multi_section {
    "多节文档（\{setup.section_count} 节）页面设置只读；M3 只保留原 sectPr"
  } else {
    match setup.diagnostic {
      Some(message) => message
      None =>
        "\{setup.page_width_pt.to_int()}×\{setup.page_height_pt.to_int()} pt · 页眉距离 \{setup.header_pt.to_int()} pt"
    }
  }
  @views.container(
    @views.column(
      [
        write_panel_header(
          "页面设置",
          setup.size_label(),
          ToggleWritePageSetup,
          width,
        ),
        @views.wrap(
          [
            format_button(
              "A4",
              WriteSetPaper(@docx_engine.A4),
              42.0,
              setup.paper == @docx_engine.A4,
            ),
            format_button(
              "Letter",
              WriteSetPaper(@docx_engine.Letter),
              56.0,
              setup.paper == @docx_engine.Letter,
            ),
            @views.text(
              "方向",
              role=@views.TextRole::Caption,
              width=30.0,
              height=24.0,
              align=@core.TextAlign::TextStart,
            ),
            format_button(
              "纵向",
              WriteSetOrientation(@docx_engine.Portrait),
              44.0,
              setup.orientation == @docx_engine.Portrait,
            ),
            format_button(
              "横向",
              WriteSetOrientation(@docx_engine.Landscape),
              44.0,
              setup.orientation == @docx_engine.Landscape,
            ),
          ],
          width=field_width,
          spacing=4.0,
          row_spacing=4.0,
        ),
        @views.wrap(
          [
            write_setup_field(model, "上", WriteSetupTop, "mowrite-m3-top"),
            write_setup_field(
              model,
              "下",
              WriteSetupBottom,
              "mowrite-m3-bottom",
            ),
            write_setup_field(model, "左", WriteSetupLeft, "mowrite-m3-left"),
          ],
          width=field_width,
          spacing=4.0,
          row_spacing=4.0,
        ),
        @views.wrap(
          [
            write_setup_field(model, "右", WriteSetupRight, "mowrite-m3-right"),
            write_setup_field(
              model,
              "眉",
              WriteSetupHeader,
              "mowrite-m3-header",
            ),
            write_setup_field(
              model,
              "脚",
              WriteSetupFooter,
              "mowrite-m3-footer",
            ),
          ],
          width=field_width,
          spacing=4.0,
          row_spacing=4.0,
        ),
        @views.wrap(
          [
            action_button(
              "应用页边距",
              WriteApplyPageSetup,
              86.0,
              variant=@views.ButtonVariant::Primary,
              enabled=editable,
            ),
            @views.text(
              "单位 pt；非法值会被拒绝",
              role=@views.TextRole::Caption,
              width=(field_width - 94.0).max(80.0),
              height=24.0,
              align=@core.TextAlign::TextStart,
              wrap=true,
            ),
          ],
          width=field_width,
          spacing=4.0,
          row_spacing=4.0,
        ),
        @views.text(
          detail,
          role=@views.TextRole::Caption,
          width=field_width,
          height=34.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(
          if editable {
            @core.Color::rgba(r=0.34, g=0.42, b=0.52)
          } else {
            @core.Color::rgba(r=0.62, g=0.28, b=0.16)
          },
        ),
      ],
      spacing=4.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=4.0,
  )
}

///|
fn write_header_footer_panel(model : Model, width : Double) -> @moui.View[Msg] {
  let field_width = (width - 16.0).max(120.0)
  let story = model.write_header_footer(
    model.write_header_footer_kind(),
    model.write_header_footer_variant(),
  )
  let present = match story {
    Some(value) => value.present
    None => false
  }
  let paragraph_count = match story {
    Some(value) => value.paragraphs.length()
    None => 0
  }
  let status = if present {
    "已定义 · \{paragraph_count} 段"
  } else {
    "当前文档无页眉/页脚"
  }
  let reason = if present {
    match story {
      Some(value) =>
        match value.diagnostic {
          Some(message) => message
          None => ""
        }
      None => ""
    }
  } else {
    model.write_header_footer_reason()
  }
  let children : Array[@moui.View[Msg]] = [
    write_panel_header("页眉页脚", status, ToggleWriteHeaderFooter, width),
    @views.wrap(
      [
        format_button(
          "页眉",
          WriteSelectHeaderFooterKind(@docx_engine.Header),
          48.0,
          model.write_header_footer_kind() == @docx_engine.Header,
        ),
        format_button(
          "页脚",
          WriteSelectHeaderFooterKind(@docx_engine.Footer),
          48.0,
          model.write_header_footer_kind() == @docx_engine.Footer,
        ),
        @views.text(
          "变体",
          role=@views.TextRole::Caption,
          width=30.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
        ),
        format_button(
          "默认",
          WriteSelectHeaderFooterVariant(@docx_engine.Default),
          44.0,
          model.write_header_footer_variant() == @docx_engine.Default,
        ),
        format_button(
          "首页",
          WriteSelectHeaderFooterVariant(@docx_engine.First),
          44.0,
          model.write_header_footer_variant() == @docx_engine.First,
        ),
        format_button(
          "偶数页",
          WriteSelectHeaderFooterVariant(@docx_engine.Even),
          52.0,
          model.write_header_footer_variant() == @docx_engine.Even,
        ),
      ],
      width=field_width,
      spacing=4.0,
      row_spacing=4.0,
    ),
  ]
  if model.write_header_footer_is_editing() {
    children.push(
      @views.text_area(
        model.write_header_footer_draft(),
        on_input=text => WriteHeaderFooterDraftChanged(text),
        placeholder="多行纯文本，保留原有段数",
        lines=paragraph_count.max(3),
        variant=@views.TextFieldVariant::Outline,
        width=field_width,
        line_height=24.0,
      ),
    )
    children.push(
      @views.row(
        [
          action_button(
            "提交",
            CommitWriteHeaderFooter,
            58.0,
            variant=@views.ButtonVariant::Primary,
          ),
          action_button("取消", CancelWriteHeaderFooterEdit, 58.0),
        ],
        spacing=6.0,
        align=@views.CrossAlign::Center,
      ),
    )
  } else {
    let text = match story {
      Some(value) =>
        if value.present {
          value.plain_text()
        } else {
          "当前文档无该页眉/页脚"
        }
      None => "当前文档无该页眉/页脚"
    }
    children.push(
      @views.text(
        text,
        role=@views.TextRole::Body,
        width=field_width,
        height=44.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ),
    )
    children.push(
      @views.wrap(
        [
          action_button(
            "编辑",
            StartWriteHeaderFooterEdit,
            58.0,
            enabled=model.write_header_footer_can_edit(),
          ),
          @views.text(
            if reason == "" {
              "M3 只改目标段落纯文本，保留图片/表格/关系"
            } else {
              reason
            },
            role=@views.TextRole::Caption,
            width=(field_width - 66.0).max(80.0),
            height=26.0,
            align=@core.TextAlign::TextStart,
            wrap=true,
          ).foreground(
            if reason == "" {
              @core.Color::rgba(r=0.34, g=0.42, b=0.52)
            } else {
              @core.Color::rgba(r=0.62, g=0.28, b=0.16)
            },
          ),
        ],
        width=field_width,
        spacing=4.0,
        row_spacing=4.0,
      ),
    )
  }
  children.push(
    @views.text(
      "默认变体每页显示；首页需 w:titlePg，偶数页需 w:evenAndOddHeaders",
      role=@views.TextRole::Caption,
      width=field_width,
      height=26.0,
      align=@core.TextAlign::TextStart,
      wrap=true,
    ),
  )
  match write_header_footer_diagnostic(model) {
    Some(message) if message != reason =>
      children.push(
        @views.text(
          "诊断：" + message,
          role=@views.TextRole::Caption,
          width=field_width,
          height=30.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(ui_warning_text()),
      )
    _ => ()
  }
  @views.container(
    @views.column(children, spacing=4.0, align=@views.CrossAlign::Stretch),
    width~,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=4.0,
  )
}

///|
fn write_m3_side_panel(
  model : Model,
  width : Double,
  height : Double,
) -> @moui.View[Msg] {
  let content_width = (width - 16.0).max(120.0)
  let children : Array[@moui.View[Msg]] = []
  match model.write_state.m3_panel {
    WriteM3PageSetup =>
      children.push(write_page_setup_panel(model, content_width))
    WriteM3HeaderFooter =>
      children.push(write_header_footer_panel(model, content_width))
    WriteM3Closed => ()
  }
  if model.write_structure_panel_open() {
    children.push(write_table_structure_panel(model, content_width))
  }
  if model.write_format_panel_open() {
    children.push(write_cell_format_panel(model, content_width))
  }
  if model.write_text_inspector_open() {
    children.push(write_inspector(model, content_width))
  }
  @views.container(
    @views.column(
      [
        @views.text(
          "属性",
          role=@views.TextRole::Title,
          width=content_width,
          height=26.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(ui_text()),
        ui_section_divider(content_width),
        @views.scroll_view(
          @views.column(
            children,
            spacing=10.0,
            align=@views.CrossAlign::Stretch,
          ),
          width=content_width,
          height=(height - 56.0).max(100.0),
          shows_indicator=true,
          indicator_inset=2.0,
          indicator_width=4.0,
        ),
      ],
      spacing=6.0,
      align=@views.CrossAlign::Stretch,
    ),
    width~,
    height~,
    background=ui_surface(),
    padding=8.0,
  )
}

///|
fn write_rail(
  model : Model,
  rail_width : Double,
  rail_height : Double,
) -> @moui.View[Msg] {
  let inner_width = (rail_width - 24.0).max(80.0)
  let children : Array[@moui.View[Msg]] = [
    @views.text(
      "页面",
      role=@views.TextRole::Overline,
      width=inner_width,
      height=24.0,
      align=@core.TextAlign::TextStart,
    ).foreground(ui_text_muted()),
  ]
  let page_count = model.write_page_count()
  for index in 0..<page_count {
    let selected = index == model.write_page_index()
    children.push(
      ui_rail_row(
        @views.text(
          "第 \{(index + 1).to_string()} 页",
          role=@views.TextRole::Body,
          width=(inner_width - 24.0).max(60.0),
          height=22.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(if selected { ui_accent() } else { ui_text() }),
        inner_width,
        30.0,
        selected,
        SelectWritePage(index),
      ),
    )
  }
  if page_count == 0 {
    children.push(
      ui_empty_note(
        "未加载 DOCX，打开文件或加载示例开始", inner_width,
      ),
    )
  }
  children.push(
    @views.text(
      "表格 \{model.write_tables().length().to_string()} · 内嵌图片 \{model.write_image_count().to_string()}",
      role=@views.TextRole::Caption,
      width=inner_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
      ellipsis=true,
    ).foreground(ui_text_muted()),
  )
  let page_breaks = model.write_page_breaks()
  children.push(ui_section_divider(inner_width))
  children.push(
    @views.text(
      "分页 · 诊断",
      role=@views.TextRole::Overline,
      width=inner_width,
      height=22.0,
      align=@core.TextAlign::TextStart,
    ).foreground(ui_text_muted()),
  )
  if page_breaks.length() == 0 {
    children.push(
      @views.text(
        "无显式分页符",
        role=@views.TextRole::Caption,
        width=inner_width,
        height=20.0,
        align=@core.TextAlign::TextStart,
        ellipsis=true,
      ).foreground(ui_text_muted()),
    )
  } else {
    for index, page_break in page_breaks {
      let selected = model.write_selected_page_break() == Some(index)
      children.push(
        ui_rail_row(
          @views.text(
            page_break.anchor_address +
            " #" +
            (page_break.ordinal + 1).to_string(),
            role=@views.TextRole::Caption,
            width=(inner_width - 24.0).max(60.0),
            height=20.0,
            align=@core.TextAlign::TextStart,
            ellipsis=true,
          ).foreground(if selected { ui_accent() } else { ui_text_muted() }),
          inner_width,
          25.0,
          selected,
          SelectWritePageBreak(index),
          padding=2.0,
        ),
      )
    }
  }
  let unsupported = model.write_unsupported()
  if unsupported.length() > 0 {
    children.push(
      @views.text(
        "M2 诊断 \{unsupported.length()} 项",
        role=@views.TextRole::Overline,
        width=inner_width,
        height=22.0,
        align=@core.TextAlign::TextStart,
        ellipsis=true,
      ).foreground(ui_warning_text()),
    )
    let mut shown = 0
    for note in unsupported {
      if shown >= 2 {
        break
      }
      children.push(
        @views.text(
          note,
          role=@views.TextRole::Caption,
          width=inner_width,
          height=22.0,
          align=@core.TextAlign::TextStart,
          ellipsis=true,
        ).foreground(ui_text_muted()),
      )
      shown = shown + 1
    }
  }
  @views.container(
    @views.scroll_view(
      @views.column(children, spacing=8.0, align=@views.CrossAlign::Stretch),
      width=inner_width,
      height=(rail_height - 16.0).max(100.0),
    ),
    width=rail_width,
    height=rail_height,
    background=ui_surface_alt(),
    padding=8.0,
  )
}

///|
fn draw_write_canvas(
  ctx : @views.PaintContext,
  model : Model,
  frame : @core.Rect,
) -> Unit {
  @views.fill_rect(ctx, frame, ui_canvas_desk())
  let doc = match model.write_state.doc {
    None => return ()
    Some(doc) => doc
  }
  let page = match doc.page_at(model.write_state.page_index) {
    Some(page) => page
    None => return ()
  }
  let viewport = @write_renderer.WritePageViewport::new(
    frame.size.width.max(1.0),
    frame.size.height.max(1.0),
    scroll_x=model.write_state.scroll_x,
    scroll_y=model.write_state.scroll_y,
    zoom=model.write_state.zoom,
  )
  let selected_cell = match
    (
      model.write_state.selected_table,
      model.write_state.selected_cell_row,
      model.write_state.selected_cell_column,
    ) {
    (Some(table_index), Some(row), Some(column)) =>
      Some(@write_renderer.WriteCellHit::new(table_index, row, column))
    _ => None
  }
  let find_hit = if model.write_state.m5_find_open {
    model.write_m5_find_current_hit()
  } else {
    None
  }
  @write_renderer.draw_page(
    ctx,
    doc,
    model.write_state.page_index,
    model.write_state.selected_paragraph,
    model.write_state.selected_run,
    selected_cell,
    viewport,
    frame,
    find_paragraph=match find_hit {
      Some(hit) => Some(hit.paragraph_index)
      None => None
    },
    find_run_start=match find_hit {
      Some(hit) => Some(hit.run_start)
      None => None
    },
    find_run_end=match find_hit {
      Some(hit) => Some(hit.run_end)
      None => None
    },
  )
  let relative = @write_renderer.page_rect(
    page.width_pt,
    page.height_pt,
    viewport,
  )
  let paper = @core.Rect::new(
    x=frame.origin.x + relative.origin.x,
    y=frame.origin.y + relative.origin.y,
    width=relative.size.width,
    height=relative.size.height,
  )
  let frame_right = frame.origin.x + frame.size.width
  let frame_bottom = frame.origin.y + frame.size.height
  let paper_right = paper.origin.x + paper.size.width
  let paper_bottom = paper.origin.y + paper.size.height
  let left_width = (paper.origin.x - frame.origin.x).max(0.0)
  let right_width = (frame_right - paper_right).max(0.0)
  let top_height = (paper.origin.y - frame.origin.y).max(0.0)
  let bottom_height = (frame_bottom - paper_bottom).max(0.0)
  if left_width > 0.0 {
    @views.fill_rect(
      ctx,
      @core.Rect::new(
        x=frame.origin.x,
        y=frame.origin.y,
        width=left_width,
        height=frame.size.height,
      ),
      ui_canvas_desk(),
    )
  }
  if right_width > 0.0 {
    @views.fill_rect(
      ctx,
      @core.Rect::new(
        x=paper_right,
        y=frame.origin.y,
        width=right_width,
        height=frame.size.height,
      ),
      ui_canvas_desk(),
    )
  }
  if top_height > 0.0 {
    @views.fill_rect(
      ctx,
      @core.Rect::new(
        x=paper.origin.x,
        y=frame.origin.y,
        width=paper.size.width,
        height=top_height,
      ),
      ui_canvas_desk(),
    )
  }
  if bottom_height > 0.0 {
    @views.fill_rect(
      ctx,
      @core.Rect::new(
        x=paper.origin.x,
        y=paper_bottom,
        width=paper.size.width,
        height=bottom_height,
      ),
      ui_canvas_desk(),
    )
  }
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=paper_right + 2.0,
      y=paper.origin.y + 8.0,
      width=6.0,
      height=(paper.size.height - 16.0).max(0.0),
    ),
    @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.035),
  )
  @views.fill_rect(
    ctx,
    @core.Rect::new(
      x=paper.origin.x + 10.0,
      y=paper_bottom + 2.0,
      width=(paper.size.width - 20.0).max(0.0),
      height=6.0,
    ),
    @core.Color::rgba(r=0.0, g=0.0, b=0.0, a=0.05),
  )
  @views.stroke_rect(ctx, paper, ui_border(), 1.0)
}

///|
fn write_pointer_message(event : @core.PointerEvent, frame : @core.Rect) -> Msg {
  WritePointer({
    x: event.position.x - frame.origin.x,
    y: event.position.y - frame.origin.y,
    width: frame.size.width,
    height: frame.size.height,
    phase: event.phase,
    wheel_x: event.wheel_delta.x,
    wheel_y: event.wheel_delta.y,
    control: event.modifiers.control,
    shift: event.modifiers.shift,
  })
}

///|
fn write_key_message(event : @core.KeyboardEvent) -> Msg {
  WriteKey({
    key: event.key,
    code: event.code,
    pressed: event.pressed,
    repeat: event.repeat,
    shift: event.modifiers.shift,
    control: event.modifiers.control,
    alt: event.modifiers.alt,
    meta: event.modifiers.meta,
  })
}

///|
fn write_canvas_surface(model : Model) -> @moui.View[Msg] {
  @views.measured_canvas(
    measure=(constraints, _text_system) => {
      constraints.constrain(
        @core.Size::new(
          width=constraints.max.width,
          height=constraints.max.height,
        ),
      )
    },
    draw=(ctx, frame) => draw_write_canvas(ctx, model, frame),
    semantics_label="MoWrite DOCX 页面画布",
  )
  .on_pointer(write_pointer_message)
  .on_key(write_key_message)
  .on_double_tap(StartWriteParagraphEdit)
}

///|
fn write_inspector(model : Model, width : Double) -> @moui.View[Msg] {
  let field_width = (width - 16.0).max(120.0)
  let paragraph = match model.write_selected_paragraph() {
    Some(index) =>
      match model.write_paragraphs().get(index) {
        Some(paragraph) => Some(paragraph)
        None => None
      }
    None => None
  }
  let selected_run = model.write_selected_run_index()
  let editable = model.write_selected_paragraph_editable() &&
    selected_run is Some(_)
  let header = @views.column(
    [
      @views.row(
        [
          @views.text(
            "文本",
            role=@views.TextRole::Overline,
            width=(field_width - 54.0).max(40.0),
            height=24.0,
            align=@core.TextAlign::TextStart,
          ),
          action_button("收起", ToggleWriteTextInspector, 50.0),
        ],
        spacing=4.0,
        justify=@views.MainAlign::Between,
        align=@views.CrossAlign::Center,
      ),
      @views.text(
        (match model.write_selected_paragraph_address() {
          Some(address) => address
          None => "未选择"
        }) +
        " · 对齐 " +
        (match model.write_selected_alignment() {
          Some(align) => align.label()
          None => "—"
        }),
        role=@views.TextRole::Caption,
        width=field_width,
        height=20.0,
        align=@core.TextAlign::TextStart,
        wrap=true,
      ).foreground(ui_accent()),
    ],
    spacing=2.0,
    align=@views.CrossAlign::Stretch,
  )
  let children : Array[@moui.View[Msg]] = [header]
  match model.write_selected_cell() {
    Some(cell) => {
      let cell_note = if cell.editable {
        "单元格 " +
        cell.address +
        " · 第 \{(cell.row + 1).to_string()} 行 第 \{(cell.column + 1).to_string()} 列"
      } else {
        let reason = match cell.unsupported_reason {
          Some(message) => message
          None => "只读"
        }
        "单元格 " + cell.address + "（只读：" + reason + "）"
      }
      children.push(
        @views.text(
          cell_note,
          role=@views.TextRole::Caption,
          width=field_width,
          height=22.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(
          if cell.editable {
            @core.Color::rgba(r=0.10, g=0.42, b=0.28)
          } else {
            @core.Color::rgba(r=0.60, g=0.28, b=0.16)
          },
        ),
      )
      if cell.merged {
        children.push(
          @views.text(
            "合并单元格仅展示 pagelayout 只读几何；M2 不编辑合并 cell",
            role=@views.TextRole::Caption,
            width=field_width,
            height=22.0,
            align=@core.TextAlign::TextStart,
            wrap=true,
          ),
        )
      }
    }
    None => ()
  }
  let paragraphs = model.write_paragraphs()
  let preview_chars = if width < 280.0 { 18 } else { 30 }
  children.push(
    @views.text(
      "段落 \{(paragraphs.length()).to_string()}",
      role=@views.TextRole::Overline,
      width=field_width,
      height=20.0,
      align=@core.TextAlign::TextStart,
    ),
  )
  for source in paragraphs {
    let selected = model.write_selected_paragraph() == Some(source.index)
    let preview = ui_truncate_chars(source.plain_text, preview_chars)
    let label = if source.editable {
      source.address + "  " + preview
    } else {
      source.address + "  [不可编辑] " + preview
    }
    children.push(
      @views.container(
        @views.text(
          label,
          role=@views.TextRole::Caption,
          width=field_width - 10.0,
          height=24.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(if selected { ui_accent() } else { ui_text() }),
        width=field_width,
        height=56.0,
        background=if selected { ui_selected() } else { ui_surface_alt() },
        corner_radius=4.0,
        padding=3.0,
      ).on_tap(SelectWriteParagraph(source.index)),
    )
  }
  match paragraph {
    None =>
      children.push(
        @views.text(
          "点击画布中的正文选择段落与 run",
          role=@views.TextRole::Caption,
          width=field_width,
          height=32.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ),
      )
    Some(paragraph) => {
      children.push(
        @views.text(
          "run \{(paragraph.runs.length()).to_string()}",
          role=@views.TextRole::Overline,
          width=field_width,
          height=20.0,
          align=@core.TextAlign::TextStart,
        ),
      )
      for run in paragraph.runs {
        let selected = selected_run == Some(run.index)
        let format_preview = ui_truncate_chars(
          write_run_format_label(run.format),
          if width < 280.0 {
            12
          } else {
            20
          },
        )
        let text_preview = ui_truncate_chars(run.text, preview_chars)
        children.push(
          @views.container(
            @views.column(
              [
                @views.text(
                  run.address + "  " + format_preview,
                  role=@views.TextRole::Caption,
                  width=field_width - 10.0,
                  height=16.0,
                  align=@core.TextAlign::TextStart,
                  wrap=true,
                ).foreground(
                  if selected {
                    ui_accent()
                  } else {
                    ui_text_muted()
                  },
                ),
                @views.text(
                  text_preview,
                  role=@views.TextRole::Body,
                  width=field_width - 10.0,
                  height=22.0,
                  align=@core.TextAlign::TextStart,
                  wrap=true,
                ).foreground(if selected { ui_text() } else { ui_text() }),
              ],
              spacing=1.0,
              align=@views.CrossAlign::Stretch,
            ),
            width=field_width,
            height=52.0,
            background=if selected { ui_selected() } else { ui_surface_alt() },
            corner_radius=4.0,
            border=Some(
              if selected {
                ui_colored_border_style(ui_accent())
              } else {
                ui_border_style()
              },
            ),
            padding=3.0,
          ).on_tap(SelectWriteRun(paragraph.index, run.index)),
        )
      }
      let reason = match paragraph.unsupported_reason {
        Some(message) => "不可编辑：" + message
        None =>
          if model.write_is_editing() {
            "编辑当前 run，提交后才写回 DOCX"
          } else {
            "点击 run 后可编辑文本"
          }
      }
      children.push(
        @views.text(
          reason,
          role=@views.TextRole::Caption,
          width=field_width,
          height=28.0,
          align=@core.TextAlign::TextStart,
          wrap=true,
        ).foreground(@core.Color::rgba(r=0.44, g=0.36, b=0.24)),
      )
      if model.write_is_editing() {
        children.push(
          @views.text_field(
            model.write_edit_draft(),
            on_input=text => WriteDraftChanged(text),
            on_submit=Some(CommitWriteParagraph),
            on_cancel=CancelWriteParagraphEdit,
            key="mooffice-write-run-edit",
            placeholder="输入 run 文本",
            variant=@views.TextFieldVariant::Outline,
            width=field_width,
            height=34.0,
          ),
        )
        children.push(
          @views.row(
            [
              action_button(
                "提交",
                CommitWriteParagraph,
                58.0,
                variant=@views.ButtonVariant::Primary,
                enabled=editable,
              ),
              action_button("取消", CancelWriteParagraphEdit, 58.0),
            ],
            spacing=6.0,
            align=@views.CrossAlign::Center,
          ),
        )
      } else {
        children.push(
          @views.row(
            [
              @views.text(
                ui_truncate_chars(
                  model.write_selected_run_text(),
                  if width < 280.0 {
                    14
                  } else {
                    26
                  },
                ),
                role=@views.TextRole::Body,
                width=(field_width - 86.0).max(40.0),
                height=30.0,
                align=@core.TextAlign::TextStart,
                wrap=true,
              ),
              action_button(
                "编辑 run",
                StartWriteParagraphEdit,
                64.0,
                enabled=editable,
              ),
            ],
            spacing=4.0,
            align=@views.CrossAlign::Center,
          ),
        )
      }
    }
  }
  @views.container(
    @views.column(children, spacing=4.0, align=@views.CrossAlign::Stretch),
    width~,
    background=ui_transparent(),
    corner_radius=0.0,
    padding=4.0,
  )
}

///|
fn write_workspace(
  model : Model,
  rail_width : Double,
  canvas_width : Double,
  canvas_height : Double,
  panel_width : Double,
) -> @moui.View[Msg] {
  let children : Array[@moui.View[Msg]] = [
    write_rail(model, rail_width, canvas_height),
    ui_vertical_divider(canvas_height),
    @views.expanded(
      write_m5_canvas_area(model, canvas_width, canvas_height),
      weight=1.0,
    ),
  ]
  if model.write_text_inspector_open() ||
    model.write_state.m3_panel != WriteM3Closed ||
    model.write_structure_panel_open() ||
    model.write_format_panel_open() {
    children.push(ui_vertical_divider(canvas_height))
    children.push(write_m3_side_panel(model, panel_width, canvas_height))
  }
  @views.row(children, spacing=0.0, align=@views.CrossAlign::Stretch)
}

///|
fn write_status_line(model : Model, width : Double) -> @moui.View[Msg] {
  let page_count = model.write_page_count()
  let page_index = model.write_page_index()
  let page_label = if page_count == 0 {
    "未加载文档"
  } else {
    "第 \{(page_index + 1).to_string()}/\{page_count.to_string()} 页"
  }
  let selection = match model.write_selected_cell_address() {
    Some(address) =>
      if model.write_selected_cell_editable() {
        "单元格 " + address
      } else {
        "单元格 " + address + "（只读）"
      }
    None => ui_short_selection(model)
  }
  let narrow = ui_narrow(width)
  let left : Array[@moui.View[Msg]] = [
    ui_status_text_item(page_label, 92.0),
    ui_status_text_item(
      ui_truncate_chars(selection, if narrow { 18 } else { 30 }),
      132.0,
    ),
    ui_status_text_item(ui_save_status_label(model), 58.0),
  ]
  let pdf_problem = match model.write_pdf_error() {
    Some(message) => "PDF 失败：" + ui_truncate_chars(message, 10)
    None => ""
  }
  let operation_problem = match model.write_state.error {
    Some(message) => "错误：" + ui_truncate_chars(message, 12)
    None =>
      if model.write_state.status.contains("失败") ||
        model.write_state.status.contains("错误") {
        ui_truncate_chars(model.write_state.status, 12)
      } else {
        ""
      }
  }
  let problem = if pdf_problem != "" { pdf_problem } else { operation_problem }
  if pdf_problem != "" && operation_problem != "" && problem != "" {
    left.push(
      ui_status_text_item(
        ui_truncate_chars(pdf_problem + " · " + operation_problem, 26),
        160.0,
      ),
    )
  } else if problem != "" {
    left.push(ui_status_text_item(problem, 132.0))
  }
  let stats = write_m5_stats_status_summary(model, width)
  if stats != "" && width >= 980.0 {
    left.push(ui_status_text_item(stats, 330.0, ellipsis=false))
  }
  if model.write_pdf_available() && model.write_pdf_path() != "" {
    match model.write_pdf_error() {
      Some(_) => ()
      None =>
        left.push(
          ui_status_text_item(
            "PDF " + model.write_pdf_pages().to_string() + " 页",
            76.0,
          ),
        )
    }
  } else if !model.write_pdf_available() && width >= 1280.0 {
    left.push(ui_status_text_item("PDF 导出仅 native", 114.0))
  }
  let zoom = model.write_state.zoom
  let right = [
    ui_status_zoom(
      model,
      zoom,
      WriteZoomBy(-0.1),
      WriteZoomBy(1.0 - zoom),
      WriteZoomBy(0.1),
      if narrow {
        90.0
      } else {
        116.0
      },
    ),
  ]
  ui_status_bar_views(left, right, width)
}

///|
fn write_view(model : Model, viewport : @core.Size) -> @moui.View[Msg] {
  let width = viewport.width.max(720.0)
  let height = viewport.height.max(480.0)
  let rail_width = ui_sidebar_width(width)
  let panel_open = model.write_text_inspector_open() ||
    model.write_state.m3_panel != WriteM3Closed ||
    model.write_structure_panel_open() ||
    model.write_format_panel_open()
  let panel_width = if panel_open { ui_inspector_width(width) } else { 0.0 }
  let divider_count = if panel_open { 2.0 } else { 1.0 }
  let canvas_width = (width - rail_width - panel_width - divider_count).max(
    280.0,
  )
  let details_height = if ui_details_visible(model, width) {
    write_details_height(width)
  } else {
    0.0
  }
  let canvas_height = (height -
  ui_title_height() -
  ui_toolbar_height(width) -
  details_height -
  ui_status_height()).max(150.0)
  let children : Array[@moui.View[Msg]] = [
    title_bar(model, width),
    write_ribbon(model, width),
  ]
  children.push(
    @views.expanded(
      write_workspace(
        model, rail_width, canvas_width, canvas_height, panel_width,
      ),
      weight=1.0,
    ),
  )
  children.push(write_status_line(model, width))
  @views.container(
    @views.column(children, spacing=0.0, align=@views.CrossAlign::Stretch).frame(
      width~,
      height~,
    ),
    width~,
    height~,
    background=ui_bg(),
    padding=0.0,
  ).theme(ui_theme())
}

///|
fn slide_view(model : Model, viewport : @core.Size) -> @moui.View[Msg] {
  let width = viewport.width.max(720.0)
  let height = viewport.height.max(480.0)
  let rail_width = ui_sidebar_width(width)
  let inspector_width = if model.text_inspector_open() ||
    model.chart_inspector_open ||
    model.transition_inspector_open ||
    model.notes_inspector_open ||
    model.table_inspector_open ||
    model.animation_inspector_open {
    ui_inspector_width(width)
  } else {
    0.0
  }
  let divider_count = if inspector_width > 0.0 { 2.0 } else { 1.0 }
  let canvas_width = (width - rail_width - inspector_width - divider_count).max(
    280.0,
  )
  let details_height = if ui_details_visible(model, width) {
    ui_details_height(width)
  } else {
    0.0
  }
  let canvas_height = (height -
  ui_title_height() -
  ui_toolbar_height(width) -
  details_height -
  ui_status_height()).max(160.0)
  @views.container(
    @views.column(
      [
        title_bar(model, width),
        slide_ribbon(model, width),
        @views.expanded(
          workspace(
            model, rail_width, canvas_width, canvas_height, inspector_width,
          ),
          weight=1.0,
        ),
        status_line(model, width),
      ],
      spacing=0.0,
      align=@views.CrossAlign::Stretch,
    ).frame(width~, height~),
    width~,
    height~,
    background=ui_bg(),
    padding=0.0,
  )
  .theme(ui_theme())
  .on_key(slide_global_key_message)
}

///|
pub fn view(model : Model, viewport : @core.Size) -> @moui.View[Msg] {
  if model.presentation_active() {
    return presentation_view(model, viewport)
  }
  match model.kind {
    MoSlide => slide_view(model, viewport)
    MoSheet => sheet_view(model, viewport)
    MoWrite => write_view(model, viewport)
  }
}

///|
pub fn program_with_file(
  initial_path~ : String = "",
  initial_bytes~ : Bytes? = None,
  save~ : (String, FixedArray[Byte]) -> Result[Unit, String],
  clipboard~ : ClipboardBridge? = None,
  timer~ : @services.TimerSource? = None,
  window_controls~ : @services.WindowControlSource? = None,
  environment~ : @services.AppEnvironment = @services.AppEnvironment::new(),
) -> @moui.Program[Model, Msg] {
  let initial = Model::new(
    initial_path~,
    initial_bytes~,
    clipboard~,
    window_controls~,
  )
  let services = environment.services()
  @moui.Program::new_with_environment(
    init=() => (initial, @moui.Effect::none()),
    update=(model, message) => {
      update_with_services(model, message, save, services)
    },
    view=(model, environment) => view(model, environment.viewport_size()),
    subscriptions=model => presentation_subscriptions(model, timer),
  )
}

///|
pub fn program() -> @moui.Program[Model, Msg] {
  program_with_file(initial_path="", initial_bytes=None, save=(_path, _bytes) => {
    Err("当前程序没有配置文件写入器")
  })
}
