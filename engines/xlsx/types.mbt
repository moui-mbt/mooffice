///|
/// Number formats exposed to the editor. The engine maps these to upstream
/// built-in/custom codes; the UI never stores `@xlsx.Style` values.
#derive(Eq, Debug)
pub(all) enum MoNumberFormat {
  General
  Fixed2
  Percent2
  CurrencyYen
  CurrencyDollar
  Builtin(Int32)
  Custom(String)
}

///|
pub fn MoNumberFormat::label(self : MoNumberFormat) -> String {
  match self {
    General => "常规"
    Fixed2 => "0.00"
    Percent2 => "0.00%"
    CurrencyYen => "货币 ¥"
    CurrencyDollar => "货币 $"
    Builtin(id) => "内置 " + id.to_string()
    Custom(code) => code
  }
}

///|
pub fn MoNumberFormat::picker_id(self : MoNumberFormat) -> String {
  match self {
    General => "general"
    Fixed2 => "fixed2"
    Percent2 => "percent2"
    CurrencyYen => "currency_yen"
    CurrencyDollar => "currency_dollar"
    Builtin(id) => "builtin:" + id.to_string()
    Custom(code) => "custom:" + code
  }
}

///|
pub fn MoNumberFormat::from_picker_id(id : String) -> MoNumberFormat? {
  match id {
    "general" => Some(General)
    "fixed2" => Some(Fixed2)
    "percent2" => Some(Percent2)
    "currency_yen" => Some(CurrencyYen)
    "currency_dollar" => Some(CurrencyDollar)
    _ =>
      if id.has_prefix("builtin:") {
        let suffix = id[8:].to_owned()
        let number = Some(@string.parse_int(suffix)) catch { _ => None }
        match number {
          Some(value) => Some(Builtin(value))
          None => None
        }
      } else if id.has_prefix("custom:") {
        Some(Custom(id[7:].to_owned()))
      } else {
        None
      }
  }
}

///|
/// A calculation error attached to a formula cell. `cycle` is true only when
/// the upstream evaluator reported `#CALC!`, which MoOffice maps to the
/// readable `#CYCLE!` code.
#derive(Eq, Debug)
pub(all) struct MoCalcError {
  code : String
  message : String
  cycle : Bool
}

///|
/// Sparse used range of a worksheet. `empty` is true when no cells exist.
#derive(Eq, Debug)
pub(all) struct MoUsedRange {
  first_row : Int32
  first_col : Int32
  last_row : Int32
  last_col : Int32
  empty : Bool
}

///|
pub fn MoUsedRange::cell_count(self : MoUsedRange) -> Int32 {
  if self.empty {
    0
  } else {
    (self.last_row - self.first_row + 1) * (self.last_col - self.first_col + 1)
  }
}

///|
pub fn MoUsedRange::address(self : MoUsedRange) -> String {
  if self.empty {
    ""
  } else {
    let first : MoCellAddress = { row: self.first_row, col: self.first_col, }
    let last : MoCellAddress = { row: self.last_row, col: self.last_col, }
    if first.row == last.row && first.col == last.col {
      first.ref_name()
    } else {
      first.ref_name() + ":" + last.ref_name()
    }
  }
}

///|
/// Workbook-level recalculation summary. `limit_hit` means some formula cells
/// were not evaluated because `limit` was reached; those cells display
/// `#LIMIT!` instead of a stale cached value.
#derive(Eq, Debug)
pub(all) struct MoRecalcInfo {
  formula_count : Int32
  evaluated_count : Int32
  cycle_count : Int32
  error_count : Int32
  limit_hit : Bool
  limit : Int32
}

///|
pub fn MoRecalcInfo::message(self : MoRecalcInfo) -> String {
  let text = "重算 \{self.evaluated_count}/\{self.formula_count} 个公式"
  if self.limit_hit {
    text + "（达到上限 \{self.limit}）"
  } else if self.cycle_count > 0 {
    text + " · 循环 \{self.cycle_count}"
  } else if self.error_count > 0 {
    text + " · 错误 \{self.error_count}"
  } else {
    text
  }
}

///|
/// MoOffice-owned spreadsheet DTOs. The app, editors and platform entrypoints
/// never see `moonbitlang/mbtexcel` types.

///|
pub(all) suberror MoXlsxError {
  LoadFailed(String)
  SaveFailed(String)
  EditFailed(String)
  BuildFailed(String)
}

///|
pub impl Show for MoXlsxError with fn output(self, logger) {
  match self {
    LoadFailed(message) => logger.write_string("load failed: " + message)
    SaveFailed(message) => logger.write_string("save failed: " + message)
    EditFailed(message) => logger.write_string("edit failed: " + message)
    BuildFailed(message) => logger.write_string("build failed: " + message)
  }
}

///|
pub extend MoXlsxError with Show::{to_string}

///|
pub let excel_max_rows : Int32 = 1048576

///|
pub let excel_max_cols : Int32 = 16384

///|
#derive(Eq, Debug)
pub(all) struct MoCellAddress {
  row : Int32
  col : Int32
}

///|
pub fn MoCellAddress::new(row : Int32, col : Int32) -> MoCellAddress {
  { row, col, }
}

///|
pub fn MoCellAddress::ref_name(self : MoCellAddress) -> String {
  let mut number = self.col
  let letters : Array[Char] = []
  while number > 0 {
    let rem = (number - 1) % 26
    letters.push((65 + rem).unsafe_to_char())
    number = (number - 1) / 26
  }
  let mut text = ""
  let mut index = letters.length() - 1
  while index >= 0 {
    text = text + String::from_array([letters[index]])
    index = index - 1
  }
  text + self.row.to_string()
}

///|
#derive(Eq, Debug)
pub(all) enum MoCellKind {
  Empty
  Text
  Number
  Bool
  Formula
  ErrorCell
}

///|
/// Typed cell value exposed to the editor and app. Formulas retain their
/// leading `=` so copy/cut/paste can preserve their source text exactly.
#derive(Eq, Debug)
pub(all) enum MoCellValue {
  MoValueEmpty
  MoValueText(String)
  MoValueNumber(Double)
  MoValueBool(Bool)
  MoValueFormula(String)
}

///|
pub fn MoCellValue::is_empty(self : MoCellValue) -> Bool {
  match self {
    MoValueEmpty => true
    _ => false
  }
}

///|
pub fn MoCellValue::kind(self : MoCellValue) -> MoCellKind {
  match self {
    MoValueEmpty => Empty
    MoValueText(_) => Text
    MoValueNumber(_) => Number
    MoValueBool(_) => Bool
    MoValueFormula(_) => Formula
  }
}

///|
pub fn MoCellValue::text(self : MoCellValue) -> String {
  match self {
    MoValueEmpty => ""
    MoValueText(text) => text
    MoValueNumber(value) => value.to_string()
    MoValueBool(value) => if value { "TRUE" } else { "FALSE" }
    MoValueFormula(formula) => formula
  }
}

///|
/// A single property edit applied to every cell in a rectangular range. The
/// engine rebuilds the complete upstream Style from the existing style id, so
/// borders, number formats and other unedited components survive.
#derive(Eq, Debug)
pub(all) enum MoStyleEdit {
  Bold(Bool)
  Italic(Bool)
  FontSize(Double)
  FontColor(String)
  FillColor(String)
  HorizontalAlign(String)
  NumberFormat(MoNumberFormat)
}

///|
#derive(Eq, Debug)
pub(all) struct MoCellStyle {
  bold : Bool
  italic : Bool
  font_size_pt : Double?
  font_family : String?
  fill_hex : String?
  align : String?
  font_color_hex : String?
  /// True when the original style carries at least one explicit border.
  has_border : Bool
  /// Upstream number format summarized as MoOffice text: a custom format code
  /// verbatim, or `builtin:<id>` for a built-in format.
  number_format : String?
  /// Semantic number format used by the toolbar and formatting comparisons.
  number_format_kind : MoNumberFormat
  /// Original upstream style id. Keeping it lets a later style edit rebuild
  /// the complete upstream Style without discarding borders, number formats,
  /// protection or future/unknown components.
  style_id : Int32?
}

///|
pub fn MoCellStyle::plain() -> MoCellStyle {
  {
    bold: false,
    italic: false,
    font_size_pt: None,
    font_family: None,
    fill_hex: None,
    align: None,
    font_color_hex: None,
    has_border: false,
    number_format: None,
    number_format_kind: General,
    style_id: None,
  }
}

///|
#derive(Eq, Debug)
pub(all) struct MoCell {
  address : MoCellAddress
  /// User-entered text: formulas keep their leading `=`.
  raw : String
  /// Computed/display text used by the grid.
  display : String
  /// Display text after applying the cell's number format. The grid uses this;
  /// formula text and edit drafts continue to use the raw formula/value.
  formatted_display : String
  /// Value cached in the XLSX. It is retained for diagnostics and only used as
  /// fallback; a fresh evaluation always wins.
  cached_display : String?
  /// Calculation error code/message. Formula cells remain `Formula` so the
  /// formula bar can still edit them.
  error : MoCalcError?
  /// Formula text without the leading `=`, when this is a formula cell.
  formula : String?
  kind : MoCellKind
  style : MoCellStyle
  /// Typed source value for lossless copy/paste.
  value : MoCellValue
}

///|
pub fn MoCell::edit_text(self : MoCell) -> String {
  match self.formula {
    Some(formula) => "=" + formula
    None => self.raw
  }
}

///|
pub fn MoCell::typed_value(self : MoCell) -> MoCellValue {
  self.value
}

///|
pub fn MoCell::formatted_text(self : MoCell) -> String {
  self.formatted_display
}

///|
pub fn MoCell::has_error(self : MoCell) -> Bool {
  self.error is Some(_)
}

///|
/// Chart flavours MoSheet M3 can render. Unsupported keeps the chart and a
/// readable diagnostic instead of dropping it from the workbook view.
#derive(Eq, Debug)
pub(all) enum MoSheetChartKind {
  MoSheetChartCol
  MoSheetChartBar
  MoSheetChartLine
  MoSheetChartPie
  MoSheetChartUnsupported(String)
}

///|
pub fn MoSheetChartKind::label(self : MoSheetChartKind) -> String {
  match self {
    MoSheetChartCol => "柱状图"
    MoSheetChartBar => "条形图"
    MoSheetChartLine => "折线图"
    MoSheetChartPie => "饼图"
    MoSheetChartUnsupported(name) => "暂不支持 " + name
  }
}

///|
pub fn MoSheetChartKind::short_label(self : MoSheetChartKind) -> String {
  match self {
    MoSheetChartCol => "Col"
    MoSheetChartBar => "Bar"
    MoSheetChartLine => "Line"
    MoSheetChartPie => "Pie"
    MoSheetChartUnsupported(name) => name
  }
}

///|
/// One chart series in MoOffice-owned coordinates. Missing or non-numeric
/// points stay `present = false`; the renderer skips them instead of drawing
/// invented data.
#derive(Eq, Debug)
pub(all) struct MoSheetChartSeries {
  label : String
  values : Array[Double]
  present : Array[Bool]
}

///|
pub fn MoSheetChartSeries::value_at(
  self : MoSheetChartSeries,
  index : Int32,
) -> Double? {
  if index < 0 || index >= self.values.length() {
    return None
  }
  if index >= self.present.length() || !self.present[index] {
    return None
  }
  Some(self.values[index])
}

///|
/// Drawing frame projected onto the sheet grid. `grid_left_px`/`grid_top_px`
/// are 1x (default metrics, 96 DPI) sheet pixels; the editor re-projects the
/// anchor through live row/column metrics and zoom while scrolling.
#derive(Eq, Debug)
pub(all) struct MoSheetChartFrame {
  anchor : MoCellAddress
  offset_x : Double
  offset_y : Double
  width_px : Double
  height_px : Double
  grid_left_px : Double
  grid_top_px : Double
}

///|
/// A real chart read from / written to the XLSX. No upstream `Chart`, XML or
/// DrawingML type crosses this layer boundary.
#derive(Eq, Debug)
pub(all) struct MoSheetChart {
  kind : MoSheetChartKind
  title : String?
  categories : Array[String]
  series : Array[MoSheetChartSeries]
  frame : MoSheetChartFrame
  /// Source `c:f` ranges retained for diagnostics and round-trip checks.
  source_ranges : Array[String]
  diagnostic : String?
}

///|
pub fn MoSheetChart::anchor_ref(self : MoSheetChart) -> String {
  self.frame.anchor.ref_name()
}

///|
pub fn MoSheetChart::has_diagnostic(self : MoSheetChart) -> Bool {
  self.diagnostic is Some(_)
}

///|
#derive(Eq, Debug)
pub(all) struct MoCellRange {
  first_row : Int32
  first_col : Int32
  last_row : Int32
  last_col : Int32
}

///|
pub fn MoCellRange::new(
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> MoCellRange {
  {
    first_row: first_row.min(last_row),
    first_col: first_col.min(last_col),
    last_row: first_row.max(last_row),
    last_col: first_col.max(last_col),
  }
}

///|
pub fn MoCellRange::contains(
  self : MoCellRange,
  row : Int32,
  col : Int32,
) -> Bool {
  row >= self.first_row &&
  row <= self.last_row &&
  col >= self.first_col &&
  col <= self.last_col
}

///|
pub fn MoCellRange::address(self : MoCellRange) -> String {
  let first = MoCellAddress::new(self.first_row, self.first_col).ref_name()
  let last = MoCellAddress::new(self.last_row, self.last_col).ref_name()
  if first == last {
    first
  } else {
    first + ":" + last
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoConditionalThresholdKind {
  ConditionalThresholdNumber
  ConditionalThresholdPercent
  ConditionalThresholdPercentile
  ConditionalThresholdMin
  ConditionalThresholdMax
  ConditionalThresholdAutoMin
  ConditionalThresholdAutoMax
  ConditionalThresholdUnsupported(String)
}

///|
#derive(Eq, Debug)
pub(all) struct MoConditionalThreshold {
  kind : MoConditionalThresholdKind
  value : Double?
  text : String?
}

///|
#derive(Eq, Debug)
pub(all) enum MoConditionalFormatKind {
  ConditionalDataBar
  ConditionalColorScale
  ConditionalIconSet
  ConditionalCellIs
  ConditionalUnsupported(String)
}

///|
pub fn MoConditionalFormatKind::label(self : MoConditionalFormatKind) -> String {
  match self {
    ConditionalDataBar => "数据条"
    ConditionalColorScale => "色阶"
    ConditionalIconSet => "图标集"
    ConditionalCellIs => "单元格规则"
    ConditionalUnsupported(name) => "不支持(" + name + ")"
  }
}

///|
#derive(Eq, Debug)
pub(all) enum MoConditionalOperator {
  ConditionalGreaterThan
  ConditionalLessThan
  ConditionalEqual
  ConditionalGreaterOrEqual
  ConditionalLessOrEqual
  ConditionalNotEqual
  ConditionalBetween
  ConditionalNotBetween
  ConditionalNoOperator
}

///|
pub fn MoConditionalOperator::label(self : MoConditionalOperator) -> String {
  match self {
    ConditionalGreaterThan => "大于"
    ConditionalLessThan => "小于"
    ConditionalEqual => "等于"
    ConditionalGreaterOrEqual => "大于等于"
    ConditionalLessOrEqual => "小于等于"
    ConditionalNotEqual => "不等于"
    ConditionalBetween => "介于"
    ConditionalNotBetween => "不介于"
    ConditionalNoOperator => "无"
  }
}

///|
/// Conditional-format rule exposed to the editor. For cellIs rules,
/// `fill_hex`/`font_color_hex` are already resolved through the workbook's
/// conditional style table, so the editor never sees `dxfId` or upstream
/// style objects.
#derive(Eq, Debug)
pub(all) struct MoConditionalFormat {
  range : String
  ranges : Array[MoCellRange]
  kind : MoConditionalFormatKind
  thresholds : Array[MoConditionalThreshold]
  colors : Array[String]
  icon_style : String?
  operator : MoConditionalOperator
  values : Array[String]
  fill_hex : String?
  font_color_hex : String?
  font_bold : Bool
  font_italic : Bool
  font_size_pt : Double?
  diagnostic : String?
}

///|
pub fn MoConditionalFormat::applies_to(
  self : MoConditionalFormat,
  row : Int32,
  col : Int32,
) -> Bool {
  for range in self.ranges {
    if range.contains(row, col) {
      return true
    }
  }
  false
}

///|
pub fn MoConditionalFormat::has_diagnostic(self : MoConditionalFormat) -> Bool {
  self.diagnostic is Some(_)
}

///|
#derive(Eq, Debug)
pub(all) struct MoPaneSelection {
  sqref : String
  active_cell : String
  pane : String
}

///|
/// Frozen-pane state. M3 renders and edits freeze panes only; split panes are
/// surfaced as a diagnostic rather than silently treated as a freeze.
#derive(Eq, Debug)
pub(all) struct MoFreezePanes {
  frozen_rows : Int32
  frozen_cols : Int32
  top_left_cell : String
  active_pane : String
  selection : Array[MoPaneSelection]
  split_mode : Bool
  diagnostic : String?
}

///|
pub fn MoFreezePanes::none() -> MoFreezePanes {
  {
    frozen_rows: 0,
    frozen_cols: 0,
    top_left_cell: "",
    active_pane: "",
    selection: [],
    split_mode: false,
    diagnostic: None,
  }
}

///|
pub fn MoFreezePanes::is_frozen(self : MoFreezePanes) -> Bool {
  self.frozen_rows > 0 || self.frozen_cols > 0
}

///|
pub fn MoFreezePanes::label(self : MoFreezePanes) -> String {
  if !self.is_frozen() {
    "未冻结"
  } else {
    "冻结 " +
    self.frozen_rows.to_string() +
    " 行 / " +
    self.frozen_cols.to_string() +
    " 列"
  }
}

///|
/// A real worksheet merge range. M4 supports one rectangular, non-overlapping
/// region per anchor. `diagnostic` is present when the source workbook already
/// contains nested/overlapping merges; those ranges stay read-only instead of
/// being silently flattened by the upstream merge-info helper.
#derive(Eq, Debug)
pub(all) struct MoMergedRange {
  sheet_index : Int32
  sheet_name : String
  start_row : Int32
  start_col : Int32
  end_row : Int32
  end_col : Int32
  /// Origin display text retained for rendering and round-trip evidence.
  origin_text : String?
  /// Source `mergeCell@ref` retained even when coordinates cannot be parsed.
  source_range : String
  diagnostic : String?
}

///|
pub fn MoMergedRange::range(self : MoMergedRange) -> MoCellRange {
  MoCellRange::new(self.start_row, self.start_col, self.end_row, self.end_col)
}

///|
pub fn MoMergedRange::address(self : MoMergedRange) -> String {
  self.range().address()
}

///|
pub fn MoMergedRange::origin_ref(self : MoMergedRange) -> String {
  MoCellAddress::new(self.start_row, self.start_col).ref_name()
}

///|
pub fn MoMergedRange::contains(
  self : MoMergedRange,
  row : Int32,
  col : Int32,
) -> Bool {
  self.range().contains(row, col)
}

///|
pub fn MoMergedRange::is_origin(
  self : MoMergedRange,
  row : Int32,
  col : Int32,
) -> Bool {
  row == self.start_row && col == self.start_col
}

///|
pub fn MoMergedRange::is_covered(
  self : MoMergedRange,
  row : Int32,
  col : Int32,
) -> Bool {
  self.contains(row, col) && !self.is_origin(row, col)
}

///|
pub fn MoMergedRange::is_read_only(self : MoMergedRange) -> Bool {
  self.diagnostic is Some(_)
}

///|
#derive(Eq, Debug)
pub(all) enum MoDataValidationKind {
  DataValidationList
  DataValidationUnsupported
}

///|
pub fn MoDataValidationKind::label(self : MoDataValidationKind) -> String {
  match self {
    DataValidationList => "列表"
    DataValidationUnsupported => "不支持"
  }
}

///|
/// MoOffice-owned worksheet validation. Only `List` with inline items is
/// enforceable in M4. Range/named lists and every other upstream type retain
/// their source rule but are surfaced as `Unsupported` with a diagnostic.
#derive(Eq, Debug)
pub(all) struct MoDataValidation {
  /// Original upstream sqref, retained verbatim for diagnostics/round-trip.
  sqref : String
  /// First parsed rectangle. Multi-range sources also populate `ranges`.
  range : MoCellRange
  ranges : Array[MoCellRange]
  kind : MoDataValidationKind
  items : Array[String]
  allow_blank : Bool
  show_drop_down : Bool
  prompt : String?
  error : String?
  diagnostic : String?
}

///|
pub fn MoDataValidation::applies_to(
  self : MoDataValidation,
  row : Int32,
  col : Int32,
) -> Bool {
  for range in self.ranges {
    if range.contains(row, col) {
      return true
    }
  }
  false
}

///|
pub fn MoDataValidation::range_address(self : MoDataValidation) -> String {
  if self.ranges.length() == 0 {
    self.sqref
  } else if self.ranges.length() == 1 {
    self.range.address()
  } else {
    let parts : Array[String] = []
    for range in self.ranges {
      parts.push(range.address())
    }
    parts.join(" ")
  }
}

///|
pub fn MoDataValidation::is_list(self : MoDataValidation) -> Bool {
  self.kind == DataValidationList
}

///|
pub fn MoDataValidation::has_diagnostic(self : MoDataValidation) -> Bool {
  self.diagnostic is Some(_)
}

///|
pub fn MoDataValidation::accepts(
  self : MoDataValidation,
  text : String,
) -> Bool {
  match self.kind {
    DataValidationUnsupported => true
    DataValidationList =>
      if text == "" {
        self.allow_blank
      } else {
        self.items.contains(text)
      }
  }
}

///|
pub fn MoDataValidation::summary(self : MoDataValidation) -> String {
  match self.kind {
    DataValidationUnsupported =>
      "暂不支持的数据验证（已保留原始规则）" +
      (match self.diagnostic {
        Some(message) => " · " + message
        None => ""
      })
    DataValidationList =>
      "列表 " +
      self.items.join(" / ") +
      (if self.allow_blank {
        " · 允许空值"
      } else {
        " · 不允许空值"
      }) +
      (match self.diagnostic {
        Some(message) => " · 诊断：" + message
        None => ""
      })
  }
}

///|
/// Plain-text classic cell comment. M4 deliberately exposes no replies,
/// threading, rich text or author management.
#derive(Eq, Debug)
pub(all) struct MoCellComment {
  /// Parsed anchor; absent only for a damaged source comment that is retained
  /// by its raw `cell_ref` with a diagnostic.
  cell : MoCellAddress?
  cell_ref : String
  author : String
  text : String
  width : Int32?
  height : Int32?
  diagnostic : String?
}

///|
pub fn MoCellComment::has_diagnostic(self : MoCellComment) -> Bool {
  self.diagnostic is Some(_)
}

///|
pub fn MoCellComment::anchor_ref(self : MoCellComment) -> String {
  self.cell_ref
}

///|
pub fn MoCellComment::preview(self : MoCellComment) -> String {
  self.text
  .replace_all(old="\r", new=" ")
  .replace_all(old="\n", new=" ")
  .trim()
  .to_owned()
}

///|
/// MoOffice-owned request used by the app to apply a conditional format.
/// The engine translates it into upstream options and writes real XLSX rules.
#derive(Eq, Debug)
pub(all) enum MoConditionalFormatRequest {
  MoApplyDataBar(String)
  MoApplyColorScale(String, String, String)
  MoApplyIconSet(String)
  MoApplyCellIs(MoConditionalOperator, Array[Double], String, String?)
}

///|
#derive(Eq, Debug)
pub(all) struct MoSheet {
  name : String
  /// Zero-based position in workbook order.
  index : Int32
  row_count : Int32
  col_count : Int32
  hidden : Bool
  /// Sparse cell map keyed by A1 reference. Empty cells are absent.
  cells : Map[String, MoCell]
  /// Explicit row heights in points, keyed by 1-based row index.
  row_heights : Map[Int32, Double]
  /// Explicit column widths in Excel character units, keyed by 1-based column
  /// index. mbtexcel stores widths as `width * 8` pixels.
  col_widths : Map[Int32, Double]
  default_row_height_pt : Double
  default_col_width_chars : Double
  /// Raw upstream `mergeCell@ref` strings retained for diagnostics and
  /// round-trip. M4 editable rectangles live in `merged_cells`.
  merged_ranges : Array[String]
  /// Sparse used range computed from `cells`.
  used_range : MoUsedRange
  /// Charts live beside the cell grid; they are never folded into cell values.
  charts : Array[MoSheetChart]
  /// Conditional-format rules in upstream worksheet order.
  conditional_formats : Array[MoConditionalFormat]
  /// Frozen-pane state for this sheet.
  freeze_panes : MoFreezePanes
  /// M4 merged ranges, separate from ordinary cell values and styles.
  merged_cells : Array[MoMergedRange]
  /// M4 data-validation rules in upstream worksheet order.
  data_validations : Array[MoDataValidation]
  /// M4 plain-text comments in upstream enumeration order.
  comments : Array[MoCellComment]
  /// Sheet-level M4 diagnostics when an upstream feature reader raises.
  /// The workbook remains open and savable; the original rule is not invented.
  m4_diagnostics : Array[String]
}

///|
pub fn MoSheet::cell(self : MoSheet, row : Int32, col : Int32) -> MoCell? {
  let address : MoCellAddress = { row, col, }
  self.cells.get(address.ref_name())
}

///|
pub fn MoSheet::cell_count(self : MoSheet) -> Int32 {
  self.cells.length()
}

///|
pub fn MoSheet::row_height(self : MoSheet, row : Int32) -> Double {
  match self.row_heights.get(row) {
    Some(value) => value
    None => self.default_row_height_pt
  }
}

///|
pub fn MoSheet::col_width(self : MoSheet, col : Int32) -> Double {
  match self.col_widths.get(col) {
    Some(value) => value
    None => self.default_col_width_chars
  }
}

///|
pub fn MoSheet::last_used_row(self : MoSheet) -> Int32 {
  let mut result = 0
  for _, cell in self.cells {
    if cell.address.row > result {
      result = cell.address.row
    }
  }
  result
}

///|
pub fn MoSheet::last_used_col(self : MoSheet) -> Int32 {
  let mut result = 0
  for _, cell in self.cells {
    if cell.address.col > result {
      result = cell.address.col
    }
  }
  result
}

///|
pub fn MoSheet::chart_count(self : MoSheet) -> Int32 {
  self.charts.length()
}

///|
pub fn MoSheet::conditional_format_count(self : MoSheet) -> Int32 {
  self.conditional_formats.length()
}

///|
pub fn MoSheet::freeze_rows(self : MoSheet) -> Int32 {
  self.freeze_panes.frozen_rows
}

///|
pub fn MoSheet::freeze_cols(self : MoSheet) -> Int32 {
  self.freeze_panes.frozen_cols
}

///|
pub fn MoSheet::merge_count(self : MoSheet) -> Int32 {
  self.merged_cells.length()
}

///|
pub fn MoSheet::validation_count(self : MoSheet) -> Int32 {
  self.data_validations.length()
}

///|
pub fn MoSheet::comment_count(self : MoSheet) -> Int32 {
  self.comments.length()
}

///|
pub fn MoSheet::merge_at(
  self : MoSheet,
  row : Int32,
  col : Int32,
) -> MoMergedRange? {
  for range in self.merged_cells {
    if range.contains(row, col) {
      return Some(range)
    }
  }
  None
}

///|
pub fn MoSheet::merge_origin(
  self : MoSheet,
  row : Int32,
  col : Int32,
) -> MoCellAddress? {
  match self.merge_at(row, col) {
    Some(range) => Some(MoCellAddress::new(range.start_row, range.start_col))
    None => None
  }
}

///|
pub fn MoSheet::cell_is_covered(
  self : MoSheet,
  row : Int32,
  col : Int32,
) -> Bool {
  match self.merge_at(row, col) {
    Some(range) => !range.is_origin(row, col)
    None => false
  }
}

///|
pub fn MoSheet::validation_at(
  self : MoSheet,
  row : Int32,
  col : Int32,
) -> MoDataValidation? {
  for validation in self.data_validations {
    if validation.applies_to(row, col) {
      return Some(validation)
    }
  }
  None
}

///|
pub fn MoSheet::comment_at(
  self : MoSheet,
  row : Int32,
  col : Int32,
) -> MoCellComment? {
  let reference = MoCellAddress::new(row, col).ref_name()
  for comment in self.comments {
    if comment.cell_ref == reference {
      return Some(comment)
    }
  }
  None
}

///|
pub fn MoSheet::comment_for_cell(
  self : MoSheet,
  row : Int32,
  col : Int32,
) -> MoCellComment? {
  match self.comment_at(row, col) {
    Some(comment) => Some(comment)
    None =>
      // A merged selection represents its whole region. Preserve a source
      // comment anchored on a covered cell and surface it through the origin.
      match self.merge_at(row, col) {
        Some(range) if range.is_origin(row, col) => {
          for comment in self.comments {
            match comment.cell {
              Some(address) if address.row >= range.start_row &&
                address.row <= range.end_row &&
                address.col >= range.start_col &&
                address.col <= range.end_col => return Some(comment)
              _ => ()
            }
          }
          None
        }
        _ => None
      }
  }
}

///|
pub struct MoWorkbook {
  priv workbook : @xlsx.Workbook
  priv mut sheets_data : Array[MoSheet]
  priv mut active_index : Int32
  priv mut recalc_info : MoRecalcInfo
}

///|
pub fn MoWorkbook::sheet_count(self : MoWorkbook) -> Int32 {
  self.sheets_data.length()
}

///|
pub fn MoWorkbook::sheet_names(self : MoWorkbook) -> Array[String] {
  let names : Array[String] = []
  for sheet in self.sheets_data {
    names.push(sheet.name)
  }
  names
}

///|
pub fn MoWorkbook::sheet_at(
  self : MoWorkbook,
  index : Int32,
) -> MoSheet raise MoXlsxError {
  if index < 0 || index >= self.sheets_data.length() {
    raise LoadFailed("sheet index \{index} is out of range")
  }
  self.sheets_data[index]
}

///|
pub fn MoWorkbook::sheets(self : MoWorkbook) -> Array[MoSheet] {
  self.sheets_data.copy()
}

///|
pub fn MoWorkbook::active_sheet_index(self : MoWorkbook) -> Int32 {
  self.active_index
}

///|
pub fn MoWorkbook::set_active_sheet(
  self : MoWorkbook,
  index : Int32,
) -> Unit raise MoXlsxError {
  if index < 0 || index >= self.sheets_data.length() {
    raise EditFailed("sheet index \{index} is out of range")
  }
  self.workbook.set_active_sheet(index)
  self.active_index = index
}

///|
pub fn MoWorkbook::cell_at(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
) -> MoCell? {
  let sheet = self.sheet_at(sheet_index) catch { _ => return None }
  sheet.cell(row, col)
}

///|
pub fn MoWorkbook::recalc_info(self : MoWorkbook) -> MoRecalcInfo {
  self.recalc_info
}
