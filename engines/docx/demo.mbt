///|
let demo_page_break_marker : String = "MOOFFICE_PAGE_BREAK_MARKER"

///|
let demo_table_auto_properties : String = "<w:tbl><w:tblPr><w:tblW w:w=\"0\" w:type=\"auto\"/></w:tblPr><w:tblGrid><w:gridCol/><w:gridCol/><w:gridCol/></w:tblGrid>"

///|
let demo_table_real_properties : String = "<w:tbl><w:tblPr><w:tblW w:w=\"9360\" w:type=\"dxa\"/><w:tblBorders><w:top w:val=\"single\" w:sz=\"8\" w:space=\"0\" w:color=\"1F4E79\"/><w:bottom w:val=\"single\" w:sz=\"8\" w:space=\"0\" w:color=\"1F4E79\"/><w:left w:val=\"single\" w:sz=\"8\" w:space=\"0\" w:color=\"1F4E79\"/><w:right w:val=\"single\" w:sz=\"8\" w:space=\"0\" w:color=\"1F4E79\"/><w:insideH w:val=\"single\" w:sz=\"6\" w:space=\"0\" w:color=\"9DB3C8\"/><w:insideV w:val=\"single\" w:sz=\"6\" w:space=\"0\" w:color=\"9DB3C8\"/></w:tblBorders><w:tblLayout w:type=\"fixed\"/></w:tblPr><w:tblGrid><w:gridCol w:w=\"3120\"/><w:gridCol w:w=\"3120\"/><w:gridCol w:w=\"3120\"/></w:tblGrid>"

///|
fn demo_title_run_properties() -> @document.RunProperties {
  @docx2html.run_properties(
    is_bold=true,
    font_size=Some(22.0),
    font=Some("Noto Sans SC"),
    color=Some("1F4E79"),
  )
}

///|
fn demo_page_title(text : String) -> @document.DocumentElement {
  @docx2html.paragraph(
    [
      @docx2html.run(
        [@docx2html.text(text)],
        properties=@document.run_properties(
          is_bold=true,
          font_size=Some(18.0),
          color=Some("1F4E79"),
        ),
      ),
    ],
    properties=@document.paragraph_properties(alignment=Some("center")),
  )
}

///|
fn demo_body(text : String) -> @document.DocumentElement {
  @docx2html.paragraph(
    [@docx2html.run([@docx2html.text(text)])],
    properties=@document.paragraph_properties(alignment=Some("left")),
  )
}

///|
fn demo_page_break() -> @document.DocumentElement {
  @docx2html.paragraph([
    @docx2html.run([@docx2html.text(demo_page_break_marker)]),
  ])
}

///|
fn demo_table() -> @document.DocumentElement {
  let rows : Array[@document.DocumentElement] = []
  for row in 0..<3 {
    let cells : Array[@document.DocumentElement] = []
    for column in 0..<3 {
      let text = if row == 0 {
        "表头" + ["一", "二", "三"][column]
      } else {
        "单元格" + (row + 1).to_string() + "-" + (column + 1).to_string()
      }
      cells.push(
        @docx2html.table_cell([
          @docx2html.paragraph([
            @docx2html.run(
              [@docx2html.text(text)],
              properties=@document.run_properties(is_bold=row == 0),
            ),
          ]),
        ]),
      )
    }
    rows.push(@docx2html.table_row(cells, is_header=row == 0))
  }
  @docx2html.table(rows)
}

///|
fn demo_m4_table_cell(
  text : String,
  bold : Bool,
  col_span : Int32,
  row_span : Int32,
) -> @document.DocumentElement {
  @docx2html.table_cell(
    [
      @docx2html.paragraph([
        @docx2html.run(
          [@docx2html.text(text)],
          properties=@document.run_properties(is_bold=bold),
        ),
      ]),
    ],
    col_span~,
    row_span~,
  )
}

///|
/// M4 table: a real 4x4 CJK grid with a pre-existing horizontal merge in the
/// header and a vertical merge spanning rows 3-4. Grid widths, row heights,
/// shading, borders, and alignment are applied through the public M4 commands
/// after generation, so the fixture exercises the same write-back path as the
/// editor.
fn demo_m4_table() -> @document.DocumentElement {
  let rows : Array[@document.DocumentElement] = [
    @docx2html.table_row(
      [
        demo_m4_table_cell("表头：项目与负责人", true, 2, 1),
        demo_m4_table_cell("阶段", true, 1, 1),
        demo_m4_table_cell("状态", true, 1, 1),
      ],
      is_header=true,
    ),
    @docx2html.table_row([
      demo_m4_table_cell("项目 A", false, 1, 1),
      demo_m4_table_cell("负责人：张伟", false, 1, 1),
      demo_m4_table_cell("阶段：评审", false, 1, 1),
      demo_m4_table_cell("状态：进行中", false, 1, 1),
    ]),
    @docx2html.table_row([
      demo_m4_table_cell("项目 B", false, 1, 1),
      demo_m4_table_cell("负责人：李娜", false, 1, 1),
      demo_m4_table_cell("阶段：验收（跨行）", false, 1, 2),
      demo_m4_table_cell("状态：待审", false, 1, 1),
    ]),
    @docx2html.table_row([
      demo_m4_table_cell("项目 C", false, 1, 1),
      demo_m4_table_cell("负责人：王强", false, 1, 1),
      demo_m4_table_cell("状态：完成", false, 1, 1),
    ]),
  ]
  @docx2html.table(rows)
}

///|
fn demo_m5_table() -> @document.DocumentElement {
  let rows : Array[@document.DocumentElement] = [
    @docx2html.table_row(
      [
        demo_m4_table_cell("表头：项目与负责人", true, 2, 1),
        demo_m4_table_cell("阶段", true, 1, 1),
        demo_m4_table_cell("状态", true, 1, 1),
      ],
      is_header=true,
    ),
    @docx2html.table_row([
      demo_m4_table_cell("项目 A · MoOffice 跨页检索", false, 1, 1),
      demo_m4_table_cell("负责人：张伟", false, 1, 1),
      demo_m4_table_cell("阶段：评审", false, 1, 1),
      demo_m4_table_cell("状态：进行中", false, 1, 1),
    ]),
    @docx2html.table_row([
      demo_m4_table_cell("项目 B", false, 1, 1),
      demo_m4_table_cell("负责人：李娜", false, 1, 1),
      demo_m4_table_cell("阶段：验收（跨行）", false, 1, 2),
      demo_m4_table_cell("状态：待审", false, 1, 1),
    ]),
    @docx2html.table_row([
      demo_m4_table_cell("项目 C", false, 1, 1),
      demo_m4_table_cell("负责人：王强", false, 1, 1),
      demo_m4_table_cell("状态：完成", false, 1, 1),
    ]),
  ]
  @docx2html.table(rows)
}

///|
fn replace_all(text : String, old : String, replacement : String) -> String {
  let builder = StringBuilder()
  let mut remaining = text
  while true {
    match remaining.find(old) {
      Some(index) => {
        builder.write_string(remaining[0:index].to_owned())
        builder.write_string(replacement)
        remaining = remaining[index + old.length():].to_owned()
      }
      None => {
        builder.write_string(remaining)
        break
      }
    }
  }
  builder.to_string()
}

///|
/// The document model can describe a page break, but docx2html@0.8.1's run
/// writer only serializes line breaks. The fixture therefore writes a unique
/// text marker and replaces the complete text node with a real OOXML
/// `<w:br w:type="page"/>` while preserving the rest of the package.
fn inject_real_page_breaks(
  bytes : FixedArray[Byte],
  patch_table~ : Bool = true,
) -> FixedArray[Byte] raise MoDocxError {
  let archive = @zip.read_all(Bytes::from_array(bytes[:]).exact_view()) catch {
    error => raise BuildFailed("fixture zip read failed: " + error.to_string())
  }
  let part = "word/document.xml"
  let data = match archive.get(part) {
    Some(value) => value
    None => raise BuildFailed("fixture word/document.xml is missing")
  }
  let source = @utf8.decode(data) catch {
    _ => raise BuildFailed("fixture document.xml is not UTF-8")
  }
  let marker_node = "<w:t>" + demo_page_break_marker + "</w:t>"
  let break_node = "<w:br w:type=\"page\"/>"
  let patched = replace_all(source, marker_node, break_node)
  if patched == source {
    raise BuildFailed("fixture page break marker was not found")
  }
  let patched = if patch_table {
    let replaced = replace_all(
      patched, demo_table_auto_properties, demo_table_real_properties,
    )
    if replaced.find(demo_table_real_properties) is None {
      raise BuildFailed("fixture table properties were not injected")
    }
    replaced
  } else {
    patched
  }
  ignore(archive.replace(part, @utf8.encode(patched).exact_view()))
  let output = @zip.write(archive, preserve=true) catch {
    error => raise BuildFailed("fixture zip write failed: " + error.to_string())
  }
  output.to_fixedarray()
}

///|
fn demo_content_with_table(
  table : @document.DocumentElement,
) -> Array[@document.DocumentElement] {
  [
    @docx2html.paragraph(
      [
        @docx2html.run(
          [@docx2html.text("MoOffice MoWrite M1 · 多页富文本文档")],
          properties=demo_title_run_properties(),
        ),
      ],
      properties=@document.paragraph_properties(alignment=Some("center")),
    ),
    @docx2html.paragraph([
      @docx2html.run(
        [@docx2html.text("粗体纪要")],
        properties=@document.run_properties(
          is_bold=true,
          font_size=Some(16.0),
          color=Some("1F4E79"),
        ),
      ),
      @docx2html.run(
        [@docx2html.text(" · 斜体说明")],
        properties=@document.run_properties(
          is_italic=true,
          font_size=Some(14.0),
          color=Some("008080"),
        ),
      ),
      @docx2html.run(
        [@docx2html.text(" · 下划线强调")],
        properties=@document.run_properties(
          is_underline=true,
          font_size=Some(12.0),
          color=Some("C55A11"),
        ),
      ),
    ]),
    demo_body(
      "本段用于验证多 run 保留：粗体、斜体、下划线与颜色来自真实 OOXML run 属性。",
    ),
    demo_body(
      "MoWrite M1 使用 pagelayout 生成全篇页面，并在每页保留真实文本坐标、矩形和换行信息。",
    ),
    demo_body(
      "点击段落选择整段，点击 run 可编辑其文本；切换页面或段落前会先提交 pending edit。",
    ),
    demo_page_break(),
    demo_page_title("第二页 · 页面导航与段落操作"),
    demo_body(
      "左侧页面栏显示 1..N。PageUp/PageDown 或页面按钮可切换当前页，状态栏同步显示页码。",
    ),
    @docx2html.paragraph(
      [
        @docx2html.run(
          [@docx2html.text("第二页正文 ")],
          properties=@document.run_properties(
            is_bold=true,
            font_size=Some(16.0),
            color=Some("1F4E79"),
          ),
        ),
        @docx2html.run(
          [@docx2html.text("多 run 已编辑 ")],
          properties=@document.run_properties(
            is_italic=true,
            font_size=Some(14.0),
            color=Some("008080"),
          ),
        ),
        @docx2html.run(
          [@docx2html.text("下划线强调")],
          properties=@document.run_properties(
            is_underline=true,
            font_size=Some(12.0),
            color=Some("C55A11"),
          ),
        ),
      ],
      properties=@document.paragraph_properties(alignment=Some("left")),
    ),
    demo_body(
      "插入段落会继承当前段落首个 run 的粗体、斜体和下划线，并创建一个可编辑 CJK run。",
    ),
    demo_page_break(),
    demo_page_title("第三页 · 保存与往返"),
    demo_body(
      "保存前会提交待编辑 run，随后通过 source-pinned splice 写回主文档 part。",
    ),
    @docx2html.paragraph([
      @docx2html.run([@docx2html.text("第三页配图与表格：")]),
      @docx2html.run([
        @docx2html.image(
          "image/png",
          Bytes::from_array(demo_png_bytes()),
          alt_text=Some("MoOffice PNG"),
        ),
      ]),
      @docx2html.run([@docx2html.text(" · JPEG：")]),
      @docx2html.run([
        @docx2html.image(
          "image/jpeg",
          Bytes::from_array(demo_jpeg_bytes()),
          alt_text=Some("MoOffice JPEG"),
        ),
      ]),
    ]),
    table,
  ]
}

///|
fn demo_content() -> Array[@document.DocumentElement] {
  demo_content_with_table(demo_table())
}

///|
fn demo_m4_content() -> Array[@document.DocumentElement] {
  demo_content_with_table(demo_m4_table())
}

///|
fn demo_m5_content() -> Array[@document.DocumentElement] {
  [
    demo_page_title("MoOffice MoWrite M5 · 查找替换与字数统计"),
    @docx2html.paragraph([
      @docx2html.run(
        [@docx2html.text("查找目标 MoOffice")],
        properties=@document.run_properties(
          is_bold=true,
          font_size=Some(14.0),
          color=Some("1F4E79"),
        ),
      ),
      @docx2html.run(
        [@docx2html.text(" · 大小写 mooffice")],
        properties=@document.run_properties(
          is_italic=true,
          font_size=Some(14.0),
          color=Some("008080"),
        ),
      ),
      @docx2html.run(
        [@docx2html.text(" · 子串 catalog / 整词 cat")],
        properties=@document.run_properties(
          is_underline=true,
          font_size=Some(12.0),
          color=Some("C55A11"),
        ),
      ),
    ]),
    demo_body(
      "第一页：MoOffice 在正文出现；跨页检索与 emoji 文档📄 需要保持 Unicode 标量边界。",
    ),
    demo_body(
      "重复词：CJK 汉字统计覆盖“跨页检索”，并会在第二页表格 cell 中再次出现。",
    ),
    demo_page_break(),
    demo_page_title("第二页 · 表格与同词命中"),
    demo_body(
      "第二页正文再次出现 MoOffice；紧接着的表格首行数据 cell 也包含“MoOffice 跨页检索”。",
    ),
    demo_m5_table(),
    demo_page_break(),
    demo_page_title("第三页 · 替换与往返"),
    demo_body(
      "替换目标：旧文案 MoOffice 跨页检索。替换后保存、重开，仍需保留 run 格式、表格、页眉页脚与分页。",
    ),
    demo_body(
      "再次出现 mooffice 与 MoOffice；catalog 中的 cat 不应被整词匹配。",
    ),
  ]
}

///|
pub fn demo_bytes() -> FixedArray[Byte] raise MoDocxError {
  let paragraphs = demo_content()
  let initial = @docx2html.write_docx(paragraphs) catch {
    error => raise BuildFailed(@debug.to_string(error))
  }
  let bytes = inject_real_page_breaks(initial.to_fixedarray())
  let rendered = @pagelayout_docx.render_docx(Bytes::from_array(bytes[:])) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  if rendered.pages.length() != 3 {
    raise BuildFailed(
      "demo DOCX must paginate to exactly three pages, got \{rendered.pages.length()}",
    )
  }
  bytes
}

///|
fn demo_hf_paragraph(text : String) -> @document.DocumentElement {
  @docx2html.paragraph([
    @docx2html.run(
      [@docx2html.text(text)],
      properties=@document.run_properties(is_bold=false),
    ),
  ])
}

///|
fn apply_m3_page_setup(
  bytes : FixedArray[Byte],
) -> FixedArray[Byte] raise MoDocxError {
  let archive = @zip.read_all(Bytes::from_array(bytes[:]).exact_view()) catch {
    error => raise BuildFailed("fixture zip read failed: " + error.to_string())
  }
  let data = match archive.get("word/document.xml") {
    Some(value) => value
    None => raise BuildFailed("fixture word/document.xml is missing")
  }
  let plan = patch_page_setup_bytes(
    data, "word/document.xml", 595.3, 841.9, false, 72.0, 54.0, 63.0, 81.0, 30.0,
    27.0,
  )
  let spliced = @splice.splice_docx(Bytes::from_array(bytes[:]), plan) catch {
    error =>
      raise BuildFailed(
        "fixture page setup splice failed: " + @debug.to_string(error),
      )
  }
  spliced.to_fixedarray()
}

///|
fn page_contains_text(page : @pagelayout.Page, text : String) -> Bool {
  let builder = StringBuilder()
  for item in page.items {
    match item {
      @pagelayout.PageItem::Text(run) => builder.write_string(run.text)
      _ => ()
    }
  }
  builder.to_string().contains(text)
}

///|
fn expected_m3_header(page_number : Int32) -> String {
  if page_number == 1 {
    "MoOffice 首页机密"
  } else if page_number % 2 == 0 {
    "MoOffice 偶数页机密"
  } else {
    "MoOffice 机密"
  }
}

///|
fn expected_m3_footer(page_number : Int32) -> String {
  if page_number == 1 {
    "首页内部文档"
  } else if page_number % 2 == 0 {
    "偶数页内部文档"
  } else {
    "内部文档"
  }
}

///|
/// M3 fixture: default/first/even headers and footers, real page breaks,
/// A4 portrait, asymmetric margins, the M2 3x3 CJK table and PNG/JPEG media.
pub fn demo_m3_bytes() -> FixedArray[Byte] raise MoDocxError {
  let headers = [
    @docx2html.header_footer_spec(variant="default", [
      demo_hf_paragraph("MoOffice 机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="first", [
      demo_hf_paragraph("MoOffice 首页机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="even", [
      demo_hf_paragraph("MoOffice 偶数页机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
  ]
  let footers = [
    @docx2html.header_footer_spec(variant="default", [
      demo_hf_paragraph("内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="first", [
      demo_hf_paragraph("首页内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="even", [
      demo_hf_paragraph("偶数页内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
  ]
  let initial = @docx2html.write_docx_with_annotations(
    demo_content(),
    headers~,
    footers~,
  ) catch {
    error => raise BuildFailed(@debug.to_string(error))
  }
  let bytes = apply_m3_page_setup(
    inject_real_page_breaks(initial.to_fixedarray()),
  )
  let rendered = @pagelayout_docx.render_docx(Bytes::from_array(bytes[:])) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  if rendered.pages.length() < 3 {
    raise BuildFailed(
      "M3 fixture must paginate to at least three pages, got \{rendered.pages.length()}",
    )
  }
  for page_index, page in rendered.pages {
    let page_number = page_index + 1
    if !page_contains_text(page, expected_m3_header(page_number)) {
      raise BuildFailed(
        "M3 fixture page \{page_number} is missing header \{expected_m3_header(page_number)}",
      )
    }
    if !page_contains_text(page, expected_m3_footer(page_number)) {
      raise BuildFailed(
        "M3 fixture page \{page_number} is missing footer \{expected_m3_footer(page_number)}",
      )
    }
  }
  let doc = MoDoc::load(bytes)
  if doc.page_break_count() != 2 {
    raise BuildFailed(
      "M3 fixture must carry exactly two explicit page breaks, got \{doc.page_break_count()}",
    )
  }
  let setup = doc.page_setup()
  if setup.paper != A4 || setup.orientation != Portrait {
    raise BuildFailed("M3 fixture page setup must read back as A4 portrait")
  }
  if doc.furniture_degraded() {
    raise BuildFailed("M3 fixture furniture must not be degraded")
  }
  bytes
}

///|
fn apply_m4_table_format(doc : MoDoc) -> MoDoc raise MoDocxError {
  let table_id = "tbl[1]"
  let mut doc = doc
  let widths : Array[Double] = [122.0, 108.0, 122.0, 108.0]
  for column, width_pt in widths {
    doc = doc.set_table_column_width(table_id, column, width_pt)
  }
  let heights : Array[(Double, MoDocHeightRule)] = [
    (30.0, AtLeast),
    (36.0, AtLeast),
    (40.0, AtLeast),
    (32.0, AtLeast),
  ]
  for row, entry in heights {
    let (height_pt, rule) = entry
    doc = doc.set_table_row_height(table_id, row, height_pt, rule)
  }
  doc = doc.set_table_cell_shading(
    table_id,
    0,
    0,
    Some(MoDocColor::new(219, 238, 248)),
  )
  doc = doc.set_table_cell_shading(
    table_id,
    2,
    2,
    Some(MoDocColor::new(255, 241, 181)),
  )
  let table = match doc.table_by_id(table_id) {
    Some(table) => table
    None => raise BuildFailed("M4 fixture table disappeared during formatting")
  }
  let border = MoDocBorder::new(1.0, MoDocColor::new(31, 78, 121))
  let choice = MoDocBorderChoice::Set(border)
  for cell in table.cells {
    if cell.covered {
      continue
    }
    doc = doc.set_table_cell_borders(
      table_id,
      cell.row,
      cell.column,
      MoDocCellBorderUpdate::all(choice),
    )
  }
  doc = doc.set_table_cell_horizontal_alignment(table_id, 1, 2, Center)
  doc = doc.set_table_cell_vertical_alignment(table_id, 1, 2, Center)
  doc = doc.set_table_cell_vertical_alignment(table_id, 2, 2, Center)
  doc
}

///|
/// M4 fixture: M3 headers/footers, page setup, real page breaks, PNG/JPEG
/// media, and a formatted 4x4 CJK table with existing merges.
pub fn demo_m4_bytes() -> FixedArray[Byte] raise MoDocxError {
  let headers = [
    @docx2html.header_footer_spec(variant="default", [
      demo_hf_paragraph("MoOffice 机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="first", [
      demo_hf_paragraph("MoOffice 首页机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="even", [
      demo_hf_paragraph("MoOffice 偶数页机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
  ]
  let footers = [
    @docx2html.header_footer_spec(variant="default", [
      demo_hf_paragraph("内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="first", [
      demo_hf_paragraph("首页内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="even", [
      demo_hf_paragraph("偶数页内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
  ]
  let initial = @docx2html.write_docx_with_annotations(
    demo_m4_content(),
    headers~,
    footers~,
  ) catch {
    error => raise BuildFailed(@debug.to_string(error))
  }
  let bytes = apply_m3_page_setup(
    inject_real_page_breaks(initial.to_fixedarray(), patch_table=false),
  )
  let formatted = apply_m4_table_format(MoDoc::load(bytes))
  let bytes = formatted.save()
  let rendered = @pagelayout_docx.render_docx(Bytes::from_array(bytes[:])) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  if rendered.pages.length() < 3 {
    raise BuildFailed(
      "M4 fixture must paginate to at least three pages, got \{rendered.pages.length()}",
    )
  }
  for page_index, page in rendered.pages {
    let page_number = page_index + 1
    if !page_contains_text(page, expected_m3_header(page_number)) {
      raise BuildFailed(
        "M4 fixture page \{page_number} is missing header \{expected_m3_header(page_number)}",
      )
    }
    if !page_contains_text(page, expected_m3_footer(page_number)) {
      raise BuildFailed(
        "M4 fixture page \{page_number} is missing footer \{expected_m3_footer(page_number)}",
      )
    }
  }
  let doc = MoDoc::load(bytes)
  if doc.page_break_count() != 2 {
    raise BuildFailed(
      "M4 fixture must carry exactly two explicit page breaks, got \{doc.page_break_count()}",
    )
  }
  let setup = doc.page_setup()
  if setup.paper != A4 || setup.orientation != Portrait {
    raise BuildFailed("M4 fixture page setup must read back as A4 portrait")
  }
  if doc.furniture_degraded() {
    raise BuildFailed("M4 fixture furniture must not be degraded")
  }
  let table = match doc.table_by_id("tbl[1]") {
    Some(value) => value
    None => raise BuildFailed("M4 fixture table tbl[1] is missing")
  }
  if table.rows != 4 || table.columns != 4 {
    raise BuildFailed(
      "M4 fixture table must be 4x4, got \{table.rows}x\{table.columns}",
    )
  }
  if table.merged_cell_count < 2 {
    raise BuildFailed("M4 fixture table must carry existing merged cells")
  }
  if !table.editable {
    raise BuildFailed("M4 fixture table must be editable")
  }
  let header_cell = match table.origin_cell_at(0, 0) {
    Some(value) => value
    None => raise BuildFailed("M4 fixture header cell is missing")
  }
  if header_cell.grid_span != 2 || !header_cell.merged {
    raise BuildFailed("M4 fixture header cell must keep its gridSpan merge")
  }
  if header_cell.shading is None {
    raise BuildFailed("M4 fixture header cell must keep its shading")
  }
  let aligned = match table.origin_cell_at(1, 2) {
    Some(value) => value
    None => raise BuildFailed("M4 fixture aligned cell is missing")
  }
  if aligned.horizontal_alignment != Center ||
    aligned.vertical_alignment != Center ||
    aligned.borders.top is None {
    raise BuildFailed("M4 fixture aligned/bordered cell lost its formatting")
  }
  for column, expected in [122.0, 108.0, 122.0, 108.0] {
    match table.grid_width_pt(column) {
      Some(actual) if (actual - expected).abs() <= 0.6 => ()
      _ =>
        raise BuildFailed(
          "M4 fixture column \{column} width does not round-trip",
        )
    }
  }
  match table.row_height_pt(0) {
    Some(actual) if (actual - 30.0).abs() <= 0.6 => ()
    _ => raise BuildFailed("M4 fixture header row height does not round-trip")
  }
  let mut image_count = 0
  for page in doc.pages() {
    for item in page.items {
      match item {
        MoDocPageItem::Image(_) => image_count = image_count + 1
        _ => ()
      }
    }
  }
  if image_count < 1 {
    raise BuildFailed("M4 fixture media must be preserved")
  }
  bytes
}

///|
/// M5 fixture: a three-page CJK/English document with mixed-run text, repeated
/// search terms in body and table cells, emoji, real page breaks, M3
/// headers/footers and page setup, plus a preserved 4x4 formatted table.
pub fn demo_m5_bytes() -> FixedArray[Byte] raise MoDocxError {
  let headers = [
    @docx2html.header_footer_spec(variant="default", [
      demo_hf_paragraph("MoOffice 机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="first", [
      demo_hf_paragraph("MoOffice 首页机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="even", [
      demo_hf_paragraph("MoOffice 偶数页机密"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
  ]
  let footers = [
    @docx2html.header_footer_spec(variant="default", [
      demo_hf_paragraph("内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="first", [
      demo_hf_paragraph("首页内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
    @docx2html.header_footer_spec(variant="even", [
      demo_hf_paragraph("偶数页内部文档"),
    ]) catch {
      error => raise BuildFailed(@debug.to_string(error))
    },
  ]
  let initial = @docx2html.write_docx_with_annotations(
    demo_m5_content(),
    headers~,
    footers~,
  ) catch {
    error => raise BuildFailed(@debug.to_string(error))
  }
  let bytes = apply_m3_page_setup(
    inject_real_page_breaks(initial.to_fixedarray(), patch_table=false),
  )
  let formatted = apply_m4_table_format(MoDoc::load(bytes))
  let bytes = formatted.save()
  let rendered = @pagelayout_docx.render_docx(Bytes::from_array(bytes[:])) catch {
    error => raise RenderFailed(@debug.to_string(error))
  }
  if rendered.pages.length() < 3 {
    raise BuildFailed(
      "M5 fixture must paginate to at least three pages, got \{rendered.pages.length()}",
    )
  }
  for page_index, page in rendered.pages {
    let page_number = page_index + 1
    if !page_contains_text(page, expected_m3_header(page_number)) {
      raise BuildFailed(
        "M5 fixture page \{page_number} is missing header \{expected_m3_header(page_number)}",
      )
    }
    if !page_contains_text(page, expected_m3_footer(page_number)) {
      raise BuildFailed(
        "M5 fixture page \{page_number} is missing footer \{expected_m3_footer(page_number)}",
      )
    }
  }
  let doc = MoDoc::load(bytes)
  if doc.page_break_count() != 2 {
    raise BuildFailed(
      "M5 fixture must carry exactly two explicit page breaks, got \{doc.page_break_count()}",
    )
  }
  let setup = doc.page_setup()
  if setup.paper != A4 || setup.orientation != Portrait {
    raise BuildFailed("M5 fixture page setup must read back as A4 portrait")
  }
  if doc.furniture_degraded() {
    raise BuildFailed("M5 fixture furniture must not be degraded")
  }
  let table = match doc.table_by_id("tbl[1]") {
    Some(value) => value
    None => raise BuildFailed("M5 fixture table tbl[1] is missing")
  }
  if table.rows != 4 || table.columns != 4 {
    raise BuildFailed(
      "M5 fixture table must be 4x4, got \{table.rows}x\{table.columns}",
    )
  }
  if !table.editable {
    raise BuildFailed("M5 fixture table must be editable")
  }
  let first_cell = match table.origin_cell_at(1, 0) {
    Some(value) => value
    None => raise BuildFailed("M5 fixture table target cell is missing")
  }
  let mut first_cell_text = ""
  for paragraph_index in first_cell.paragraph_indexes {
    match doc.paragraph_at(paragraph_index) {
      Some(paragraph) =>
        first_cell_text = first_cell_text + paragraph.plain_text
      None => ()
    }
  }
  if !first_cell_text.contains("MoOffice 跨页检索") {
    raise BuildFailed("M5 fixture table target text is missing")
  }
  let hits = doc.find_text(MoWriteFindOptions::new("MoOffice")).hits
  let mut body_hit = false
  let mut table_hit = false
  for hit in hits {
    if hit.table_index is Some(_) {
      table_hit = true
    } else {
      body_hit = true
    }
  }
  if !body_hit || !table_hit {
    raise BuildFailed("M5 fixture must contain both body and table find hits")
  }
  bytes
}

///|
pub fn MoDoc::demo() -> MoDoc raise MoDocxError {
  MoDoc::load(demo_bytes())
}

///|
pub fn MoDoc::demo_m3() -> MoDoc raise MoDocxError {
  MoDoc::load(demo_m3_bytes())
}

///|
pub fn MoDoc::demo_m4() -> MoDoc raise MoDocxError {
  MoDoc::load(demo_m4_bytes())
}

///|
pub fn MoDoc::demo_m5() -> MoDoc raise MoDocxError {
  MoDoc::load(demo_m5_bytes())
}
