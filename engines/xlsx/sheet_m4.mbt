///|
/// MoSheet M4 engine boundary: merged ranges, inline-list data validation and
/// plain-text classic comments. Upstream mbtexcel types are consumed only in
/// this package; the app/editor see MoOffice-owned DTOs.
let m4_comment_author_default : String = "wzzc-dev"

///|
fn m4_append_diagnostic(current : String?, text : String) -> String? {
  match current {
    Some(existing) => Some(existing + "；" + text)
    None => Some(text)
  }
}

///|
fn m4_range_ref(
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> String {
  MoCellRange::new(first_row, first_col, last_row, last_col).address()
}

///|
fn m4_parse_cell_address(reference : String) -> MoCellAddress? {
  let text = reference.trim().to_owned().replace_all(old="$", new="")
  if text == "" {
    return None
  }
  let parsed = Some(@inspect.parse_range(text)) catch { _ => None }
  match parsed {
    Some(range) =>
      if range.row_lo == range.row_hi && range.col_lo == range.col_hi {
        Some(MoCellAddress::new(range.row_lo, range.col_lo))
      } else {
        None
      }
    None => None
  }
}

///|
fn m4_parse_sqref_ranges(
  sqref : String,
  label : String,
) -> (Array[MoCellRange], String?) {
  let result : Array[MoCellRange] = []
  let mut diagnostic : String? = None
  let cleaned = sqref
    .replace_all(old="\t", new=" ")
    .replace_all(old="\n", new=" ")
    .replace_all(old="\r", new=" ")
    .replace_all(old=",", new=" ")
  for part in cleaned.split(" ") {
    let token = part.to_owned().trim().to_owned()
    if token == "" {
      continue
    }
    let text = token.replace_all(old="$", new="")
    let parsed = Some(@inspect.parse_range(text)) catch { _ => None }
    match parsed {
      Some(range) =>
        result.push(
          MoCellRange::new(
            range.row_lo,
            range.col_lo,
            range.row_hi,
            range.col_hi,
          ),
        )
      None =>
        diagnostic = m4_append_diagnostic(
          diagnostic,
          "\{label}范围无法解析：" + token,
        )
    }
  }
  if result.length() == 0 && diagnostic is None {
    diagnostic = Some(label + "范围为空")
  }
  (result, diagnostic)
}

///|
fn m4_ranges_overlap(first : MoCellRange, second : MoCellRange) -> Bool {
  !(first.last_row < second.first_row ||
  first.first_row > second.last_row ||
  first.last_col < second.first_col ||
  first.first_col > second.last_col)
}

///|
fn m4_range_contains(outer : MoCellRange, inner : MoCellRange) -> Bool {
  outer.contains(inner.first_row, inner.first_col) &&
  outer.contains(inner.last_row, inner.last_col)
}

///|
fn m4_optional_message(title : String?, message : String?) -> String? {
  let title = match title {
    Some(value) if value != "" => Some(value)
    _ => None
  }
  let message = match message {
    Some(value) if value != "" => Some(value)
    _ => None
  }
  match title {
    Some(prefix) =>
      match message {
        Some(body) => Some(prefix + "：" + body)
        None => Some(prefix)
      }
    None => message
  }
}

///|
fn m4_parse_inline_items(formula : String) -> (Array[String], String?)? {
  let trimmed = formula.trim().to_owned()
  if trimmed == "" {
    return None
  }
  let quoted = trimmed.length() >= 2 &&
    trimmed[0] == '"' &&
    trimmed[trimmed.length() - 1] == '"'
  let inner = if quoted {
    trimmed[1:trimmed.length() - 1].to_owned().replace_all(old="\"\"", new="\"")
  } else {
    trimmed
  }
  if inner == "" {
    return None
  }
  if inner.contains(":") || inner.contains("!") || inner.has_prefix("=") {
    return None
  }
  // mbtexcel strips the surrounding quotes when reading formula1. A comma is
  // the only remaining reliable signal for an inline list; a lone token could
  // equally be a defined name, so it stays Unsupported and read-only.
  if !quoted && !inner.contains(",") {
    return None
  }
  let items : Array[String] = []
  let mut diagnostic : String? = None
  for part in inner.split(",") {
    let item = part.to_owned().trim().to_owned()
    if item == "" {
      diagnostic = m4_append_diagnostic(diagnostic, "列表包含空项")
      continue
    }
    if items.contains(item) {
      diagnostic = m4_append_diagnostic(
        diagnostic,
        "列表包含重复项 " + item,
      )
    }
    items.push(item)
  }
  if items.length() == 0 {
    return None
  }
  Some((items, diagnostic))
}

///|
fn m4_build_merges(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  sheet_index : Int32,
) -> (Array[MoMergedRange], Array[String]) {
  let diagnostics : Array[String] = []
  let raw_ranges = workbook.get_merge_cells(sheet_name) catch {
    error => {
      diagnostics.push("合并范围读取失败：" + xlsx_error(error))
      []
    }
  }
  let info_values : Map[String, String] = Map([])
  let info = workbook.get_merge_cells_info(sheet_name, without_values=false) catch {
    error => {
      diagnostics.push(
        "合并 origin 文本读取失败：" + xlsx_error(error),
      )
      []
    }
  }
  for merge in info {
    let start = merge.get_start_axis()
    let end = merge.get_end_axis()
    let key = if start == end { start } else { start + ":" + end }
    info_values[key] = merge.get_cell_value()
  }
  let result : Array[MoMergedRange] = []
  for source_range in raw_ranges {
    let normalized = source_range.trim().to_owned()
    let text = normalized.replace_all(old="$", new="")
    let parsed = Some(@inspect.parse_range(text)) catch { _ => None }
    match parsed {
      None =>
        result.push({
          sheet_index,
          sheet_name,
          start_row: 1,
          start_col: 1,
          end_row: 1,
          end_col: 1,
          origin_text: None,
          source_range: normalized,
          diagnostic: Some(
            "合并范围无法解析，仅保留原始 XML 只读",
          ),
        })
      Some(range) => {
        let start_row = range.row_lo
        let start_col = range.col_lo
        let end_row = range.row_hi
        let end_col = range.col_hi
        let canonical = m4_range_ref(start_row, start_col, end_row, end_col)
        let origin_ref = MoCellAddress::new(start_row, start_col).ref_name()
        let fetched_origin = workbook.get_cell_value(sheet_name, origin_ref) catch {
          _ => None
        }
        let origin_text = match info_values.get(canonical) {
          Some(value) => Some(value)
          None => fetched_origin
        }
        result.push({
          sheet_index,
          sheet_name,
          start_row,
          start_col,
          end_row,
          end_col,
          origin_text,
          source_range: normalized,
          diagnostic: None,
        })
      }
    }
  }
  // `get_merge_cells_info` unions overlaps, which would hide unsupported
  // nested merges. Compare the raw merge list and mark every overlapping pair
  // read-only while retaining both source ranges.
  let mut first = 0
  while first < result.length() {
    let mut second = first + 1
    while second < result.length() {
      if m4_ranges_overlap(result[first].range(), result[second].range()) {
        let conflict = result[second].address()
        result[first] = {
          ..result[first],
          diagnostic: m4_append_diagnostic(
            result[first].diagnostic,
            "与 " +
            conflict +
            " 重叠/嵌套，M4 仅支持非重叠矩形合并并保留只读",
          ),
        }
        let conflict = result[first].address()
        result[second] = {
          ..result[second],
          diagnostic: m4_append_diagnostic(
            result[second].diagnostic,
            "与 " +
            conflict +
            " 重叠/嵌套，M4 仅支持非重叠矩形合并并保留只读",
          ),
        }
      }
      second = second + 1
    }
    first = first + 1
  }
  (result, diagnostics)
}

///|
fn m4_build_validations(
  workbook : @xlsx.Workbook,
  sheet_name : String,
) -> (Array[MoDataValidation], Array[String]) {
  let diagnostics : Array[String] = []
  let source = workbook.get_data_validations(sheet_name) catch {
    error => {
      diagnostics.push(
        "数据验证读取失败（原始规则保留）：" +
        xlsx_error(error),
      )
      []
    }
  }
  let result : Array[MoDataValidation] = []
  for validation in source {
    let (ranges, range_diagnostic) = m4_parse_sqref_ranges(
      validation.sqref,
      "数据验证",
    )
    let primary = if ranges.length() > 0 {
      ranges[0]
    } else {
      MoCellRange::new(1, 1, 1, 1)
    }
    let mut kind = DataValidationUnsupported
    let items : Array[String] = []
    let mut diagnostic = range_diagnostic
    if validation.validation_type == "list" {
      match m4_parse_inline_items(validation.formula1) {
        Some((parsed_items, list_diagnostic)) => {
          kind = DataValidationList
          for item in parsed_items {
            items.push(item)
          }
          match list_diagnostic {
            Some(message) =>
              diagnostic = m4_append_diagnostic(diagnostic, message)
            None => ()
          }
        }
        None =>
          diagnostic = m4_append_diagnostic(
            diagnostic,
            "列表公式不是可解析的 inline list（可能为单元格/命名范围）：" +
            validation.formula1,
          )
      }
    } else {
      diagnostic = m4_append_diagnostic(
        diagnostic,
        "暂不支持验证类型 " +
        (if validation.validation_type == "" {
          "（未指定）"
        } else {
          validation.validation_type
        }),
      )
    }
    result.push({
      sqref: validation.sqref,
      range: primary,
      ranges,
      kind,
      items,
      allow_blank: validation.allow_blank,
      show_drop_down: validation.show_drop_down,
      prompt: m4_optional_message(validation.prompt_title, validation.prompt),
      error: m4_optional_message(validation.error_title, validation.error),
      diagnostic,
    })
  }
  (result, diagnostics)
}

///|
fn m4_build_comments(
  workbook : @xlsx.Workbook,
  sheet_name : String,
) -> (Array[MoCellComment], Array[String]) {
  let diagnostics : Array[String] = []
  let source = workbook.get_comments(sheet_name) catch {
    error => {
      diagnostics.push(
        "批注读取失败（工作表仍保留）：" + xlsx_error(error),
      )
      []
    }
  }
  let result : Array[MoCellComment] = []
  for comment in source {
    result.push(
      m4_comment_dto(
        comment.cell,
        comment.author,
        comment.text,
        comment.width,
        comment.height,
      ),
    )
  }
  (result, diagnostics)
}

///|
fn m4_comment_dto(
  cell_ref : String,
  author : String,
  text : String,
  width : Int32?,
  height : Int32?,
) -> MoCellComment {
  let cell = m4_parse_cell_address(cell_ref)
  {
    cell,
    cell_ref: match cell {
      Some(address) => address.ref_name()
      None => cell_ref
    },
    author,
    text,
    width,
    height,
    diagnostic: match cell {
      Some(_) => None
      None =>
        Some(
          "批注单元格地址无法解析，仅保留原始批注：" +
          cell_ref,
        )
    },
  }
}

///|
fn MoSheet::m4_find_merge_conflict(
  self : MoSheet,
  range : MoCellRange,
) -> MoMergedRange? {
  for existing in self.merged_cells {
    if m4_ranges_overlap(existing.range(), range) {
      return Some(existing)
    }
  }
  None
}

///|
fn MoSheet::m4_first_nonempty_covered(
  self : MoSheet,
  range : MoCellRange,
) -> String? {
  let origin_row = range.first_row
  let origin_col = range.first_col
  for reference, cell in self.cells {
    if cell.address.row >= range.first_row &&
      cell.address.row <= range.last_row &&
      cell.address.col >= range.first_col &&
      cell.address.col <= range.last_col &&
      !(cell.address.row == origin_row && cell.address.col == origin_col) &&
      !cell.value.is_empty() {
      return Some(reference)
    }
  }
  None
}

///|
fn MoWorkbook::m4_worksheet(
  self : MoWorkbook,
  sheet_index : Int32,
) -> (@xlsx.Worksheet, MoSheet) raise MoXlsxError {
  let sheet = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let worksheet = match self.workbook.sheet(sheet.name) {
    Some(value) => value
    None => raise EditFailed("工作表已不可用：" + sheet.name)
  }
  (worksheet, sheet)
}

///|
fn MoWorkbook::m4_refresh_sheet(
  self : MoWorkbook,
  sheet_index : Int32,
) -> Unit raise MoXlsxError {
  refresh_sheet(self, sheet_index)
}

///|
fn m4_validate_rect(
  sheet : MoSheet,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> MoCellRange raise MoXlsxError {
  let range = MoCellRange::new(first_row, first_col, last_row, last_col)
  if range.first_row < 1 ||
    range.first_col < 1 ||
    range.last_row > sheet.row_count ||
    range.last_col > sheet.col_count {
    raise EditFailed("选区超出工作表边界")
  }
  range
}

///|
/// Merges one rectangular selection after checking all M4 preconditions in the
/// engine. Upstream merge writes metadata only; this method never invents cell
/// text or silently clears covered cells.
pub fn MoWorkbook::merge_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m4_worksheet(sheet_index)
  let range = m4_validate_rect(sheet, first_row, first_col, last_row, last_col)
  if range.first_row == range.last_row && range.first_col == range.last_col {
    raise EditFailed("单个单元格不能合并，请选择矩形范围")
  }
  match sheet.m4_find_merge_conflict(range) {
    Some(existing) =>
      raise EditFailed(
        "与已有合并范围 " +
        existing.address() +
        " 相交，M4 不支持嵌套合并",
      )
    None => ()
  }
  match sheet.m4_first_nonempty_covered(range) {
    Some(reference) =>
      raise EditFailed(
        "合并范围内除左上角外存在非空单元格 " +
        reference +
        "；请先清空这些单元格",
      )
    None => ()
  }
  worksheet.merge_cells(range.address()) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m4_refresh_sheet(sheet_index)
}

///|
/// Removes every existing merged rectangle fully contained by the selection.
/// Partial intersections are rejected so a click inside one merge cannot
/// silently unmerge an unrelated region.
pub fn MoWorkbook::unmerge_range(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m4_worksheet(sheet_index)
  let selection = m4_validate_rect(
    sheet, first_row, first_col, last_row, last_col,
  )
  let targets : Array[MoMergedRange] = []
  for existing in sheet.merged_cells {
    if m4_ranges_overlap(selection, existing.range()) {
      if !m4_range_contains(selection, existing.range()) {
        raise EditFailed(
          "选区只覆盖了合并范围 " +
          existing.address() +
          " 的一部分；请选择完整合并范围",
        )
      }
      if existing.is_read_only() {
        raise EditFailed(
          "合并范围 " +
          existing.address() +
          " 包含不支持的重叠/嵌套结构，当前只读" +
          (match existing.diagnostic {
            Some(message) => "：" + message
            None => ""
          }),
        )
      }
      targets.push(existing)
    }
  }
  if targets.length() == 0 {
    raise EditFailed("当前选区没有可取消的合并范围")
  }
  for target in targets {
    match sheet.m4_first_nonempty_covered(target.range()) {
      Some(reference) =>
        raise EditFailed(
          "合并范围 " +
          target.address() +
          " 的隐藏单元格 " +
          reference +
          " 仍有内容；取消合并会暴露/影响该内容，请先处理",
        )
      None => ()
    }
  }
  for target in targets {
    worksheet.unmerge_cells(target.source_range) catch {
      error => raise EditFailed(xlsx_error(error))
    }
  }
  self.m4_refresh_sheet(sheet_index)
}

///|
fn m4_normalize_items(items : Array[String]) -> Array[String] raise MoXlsxError {
  let result : Array[String] = []
  for raw in items {
    let item = raw.trim().to_owned()
    if item == "" {
      raise EditFailed("数据验证列表包含空项")
    }
    if result.contains(item) {
      raise EditFailed("数据验证列表包含重复项：" + item)
    }
    result.push(item)
  }
  if result.length() == 0 {
    raise EditFailed("数据验证列表不能为空")
  }
  result
}

///|
/// Applies an inline list validation to the selected rectangle. Existing
/// validations are preserved; mbtexcel appends a new rule, which the app
/// surfaces explicitly in its status text.
pub fn MoWorkbook::apply_list_validation(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
  items : Array[String],
  allow_blank : Bool,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m4_worksheet(sheet_index)
  let range = m4_validate_rect(sheet, first_row, first_col, last_row, last_col)
  let items = m4_normalize_items(items)
  worksheet.add_data_validation_list(range.address(), items, allow_blank~) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m4_refresh_sheet(sheet_index)
  let refreshed = self.sheet_at(sheet_index) catch {
    error => raise EditFailed(error.to_string())
  }
  let canonical = range.address()
  let mut verified = false
  for validation in refreshed.data_validations {
    if validation.is_list() && validation.sqref.split(" ").contains(canonical) {
      let mut same_items = validation.items.length() == items.length()
      if same_items {
        for item in items {
          if !validation.items.contains(item) {
            same_items = false
          }
        }
      }
      if same_items && validation.allow_blank == allow_blank {
        verified = true
      }
    }
  }
  if !verified {
    raise EditFailed(
      "上游写回后未读回可解析的 inline list；请保存并检查原始 XLSX 规则",
    )
  }
}

///|
/// Clears only list validations overlapping the selected rectangle. If an
/// unsupported rule also intersects, the operation is rejected before calling
/// upstream deletion, because mbtexcel's range deletion would also remove that
/// retained rule.
pub fn MoWorkbook::clear_list_validations(
  self : MoWorkbook,
  sheet_index : Int32,
  first_row : Int32,
  first_col : Int32,
  last_row : Int32,
  last_col : Int32,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m4_worksheet(sheet_index)
  let range = m4_validate_rect(sheet, first_row, first_col, last_row, last_col)
  let mut has_list = false
  for validation in sheet.data_validations {
    let mut overlaps = false
    for validation_range in validation.ranges {
      if m4_ranges_overlap(range, validation_range) {
        overlaps = true
      }
    }
    if overlaps {
      match validation.kind {
        DataValidationUnsupported =>
          raise EditFailed(
            "选区与不支持的数据验证重叠（" +
            validation.range_address() +
            "）；为保留原始规则，本选区暂不可清除",
          )
        DataValidationList => has_list = true
      }
    }
  }
  if !has_list {
    raise EditFailed("当前选区没有可清除的列表数据验证")
  }
  worksheet.delete_data_validation(sqrefs=[range.address()]) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m4_refresh_sheet(sheet_index)
}

///|
fn m4_comment_exists(
  workbook : @xlsx.Workbook,
  sheet_name : String,
  reference : String,
) -> Bool {
  let comments = workbook.get_comments(sheet_name) catch { _ => [] }
  for comment in comments {
    if comment.cell == reference {
      return true
    }
  }
  false
}

///|
fn m4_validate_comment_text(text : String) -> String raise MoXlsxError {
  if text.trim() == "" {
    raise EditFailed("批注文本不能为空")
  }
  text
}

///|
fn m4_comment_anchor(
  sheet : MoSheet,
  row : Int32,
  col : Int32,
) -> MoCellAddress raise MoXlsxError {
  if row < 1 || col < 1 || row > sheet.row_count || col > sheet.col_count {
    raise EditFailed("批注单元格超出工作表边界")
  }
  match sheet.merge_origin(row, col) {
    Some(origin) => origin
    None => MoCellAddress::new(row, col)
  }
}

///|
/// Adds one classic plain-text comment at the current cell's merge origin.
pub fn MoWorkbook::add_cell_comment(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  author : String,
  text : String,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m4_worksheet(sheet_index)
  let anchor = m4_comment_anchor(sheet, row, col)
  let reference = anchor.ref_name()
  let text = m4_validate_comment_text(text)
  let author = if author.trim() == "" {
    m4_comment_author_default
  } else {
    author.trim().to_owned()
  }
  if m4_comment_exists(self.workbook, sheet.name, reference) {
    raise EditFailed(
      "单元格 " + reference + " 已有批注；请编辑或删除",
    )
  }
  worksheet.add_comment({
    cell: reference,
    author,
    author_id: None,
    text,
    paragraph: [],
    width: None,
    height: None,
  }) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m4_refresh_sheet(sheet_index)
}

///|
/// Replaces a comment's text while preserving its original VML size.
pub fn MoWorkbook::replace_cell_comment(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
  author : String,
  text : String,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m4_worksheet(sheet_index)
  let anchor = m4_comment_anchor(sheet, row, col)
  let reference = anchor.ref_name()
  let text = m4_validate_comment_text(text)
  let author = if author.trim() == "" {
    m4_comment_author_default
  } else {
    author.trim().to_owned()
  }
  let old_comments = self.workbook.get_comments(sheet.name) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  let mut width : Int32? = None
  let mut height : Int32? = None
  let mut found = false
  for comment in old_comments {
    if comment.cell == reference {
      width = comment.width
      height = comment.height
      found = true
    }
  }
  if !found {
    raise EditFailed("单元格 " + reference + " 没有可编辑的批注")
  }
  worksheet.replace_comment({
    cell: reference,
    author,
    author_id: None,
    text,
    paragraph: [],
    width,
    height,
  }) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m4_refresh_sheet(sheet_index)
}

///|
/// Deletes the comment anchored at the requested cell's merge origin. A
/// covered-cell comment is deleted by its source anchor when the app passes it.
pub fn MoWorkbook::delete_cell_comment(
  self : MoWorkbook,
  sheet_index : Int32,
  row : Int32,
  col : Int32,
) -> Unit raise MoXlsxError {
  let (worksheet, sheet) = self.m4_worksheet(sheet_index)
  let anchor = m4_comment_anchor(sheet, row, col)
  let reference = anchor.ref_name()
  if !m4_comment_exists(self.workbook, sheet.name, reference) {
    raise EditFailed("单元格 " + reference + " 没有可删除的批注")
  }
  worksheet.delete_comment(reference) catch {
    error => raise EditFailed(xlsx_error(error))
  }
  self.m4_refresh_sheet(sheet_index)
}
