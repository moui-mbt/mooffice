///|
fn preview_run(paragraph_index : Int32, paragraph_address : String) -> MoDocRun {
  {
    index: 0,
    address: paragraph_address + "/r[1]",
    text: match paragraph_index {
      0 => "MoOffice MoWrite M1 · Web 预览"
      1 => "当前 wasm-gc 构建只提供真实 DTO 形状的分页预览。"
      2 =>
        "DOCX 打开、run 编辑与保存需要 native 目标；预览不会假装 I/O 成功。"
      _ => "第二页 CJK 预览段落。"
    },
    format: {
      bold: paragraph_index == 0,
      italic: false,
      underline: false,
      font_size_pt: if paragraph_index == 0 {
        Some(22.0)
      } else {
        None
      },
      font_family: Some("Noto Sans CJK SC"),
      color: if paragraph_index == 0 {
        Some(MoDocColor::new(31, 78, 121))
      } else {
        None
      },
    },
  }
}

///|
fn preview_paragraph(index : Int32) -> MoDocParagraph {
  let address = "p[\{(index + 1)}]"
  let run = preview_run(index, address)
  {
    index,
    address,
    plain_text: run.text,
    runs: [run],
    alignment: if index == 0 {
      MoDocAlign::Center
    } else {
      MoDocAlign::Left
    },
    editable: false,
    unsupported_reason: Some("wasm-gc 预览不支持 DOCX 编辑"),
  }
}

///|
fn preview_text(
  paragraph_index : Int32?,
  text : String,
  baseline_pt : Double,
  size_pt : Double,
) -> MoDocPageItem {
  Text({
    paragraph_index,
    run_index: Some(0),
    x_pt: 72.0,
    baseline_pt,
    size_pt,
    width_pt: text.length().to_double() * size_pt * 0.55,
    text,
    font_family: "Noto Sans CJK SC",
    bold: false,
    italic: false,
    color: MoDocColor::new(20, 28, 38),
  })
}

///|
pub fn MoDoc::demo() -> MoDoc {
  let paragraphs : Array[MoDocParagraph] = []
  for index in 0..<6 {
    paragraphs.push(preview_paragraph(index))
  }
  let text_stats_data = MoWriteTextStats::compute(paragraphs, 0, 2)
  let first_page : MoDocPage = {
    number: 1,
    width_pt: 612.0,
    height_pt: 792.0,
    items: [
      Rect({
        x_pt: 0.0,
        y_pt: 0.0,
        w_pt: 612.0,
        h_pt: 792.0,
        fill: Some(MoDocColor::new(255, 255, 255)),
        stroke: None,
        stroke_w_pt: 0.0,
      }),
      preview_text(Some(0), "MoOffice MoWrite M1 · Web 预览", 102.0, 22.0),
      preview_text(
        Some(1),
        "当前 wasm-gc 构建只提供真实 DTO 形状的分页预览。",
        146.0,
        12.0,
      ),
      preview_text(
        Some(2),
        "DOCX 打开、段落编辑与保存需要 native 目标；预览不会假装 I/O 成功。",
        170.0,
        12.0,
      ),
    ],
  }
  let second_page : MoDocPage = {
    number: 2,
    width_pt: 612.0,
    height_pt: 792.0,
    items: [
      Rect({
        x_pt: 0.0,
        y_pt: 0.0,
        w_pt: 612.0,
        h_pt: 792.0,
        fill: Some(MoDocColor::new(255, 255, 255)),
        stroke: None,
        stroke_w_pt: 0.0,
      }),
      preview_text(Some(5), "第二页 CJK 预览段落。", 104.0, 12.0),
    ],
  }
  {
    paragraphs_data: paragraphs,
    tables_data: [],
    pages_data: [first_page, second_page],
    unsupported_data: [
      "wasm-gc 预览：DOCX I/O、表格编辑、PDF 导出与实际 pagelayout 分页均需要 native 构建。",
    ],
    header_footer_data: [
      MoHeaderFooter::empty(Header, Default),
      MoHeaderFooter::empty(Header, First),
      MoHeaderFooter::empty(Header, Even),
      MoHeaderFooter::empty(Footer, Default),
      MoHeaderFooter::empty(Footer, First),
      MoHeaderFooter::empty(Footer, Even),
    ],
    page_setup_data: MoPageSetup::default(),
    page_breaks_data: [],
    furniture_degraded: false,
    text_stats_data,
  }
}

///|
pub fn MoDoc::demo_m3() -> MoDoc {
  MoDoc::demo()
}

///|
pub fn demo_m3_bytes() -> FixedArray[Byte] raise MoDocxError {
  MoDoc::demo_m3().save()
}

///|
pub fn MoDoc::demo_m4() -> MoDoc {
  MoDoc::demo()
}

///|
pub fn demo_m4_bytes() -> FixedArray[Byte] raise MoDocxError {
  MoDoc::demo_m4().save()
}

///|
pub fn MoDoc::demo_m5() -> MoDoc {
  MoDoc::demo()
}

///|
pub fn demo_m5_bytes() -> FixedArray[Byte] raise MoDocxError {
  MoDoc::demo_m5().save()
}

///|
pub fn demo_bytes() -> FixedArray[Byte] raise MoDocxError {
  let doc = MoDoc::demo()
  doc.save()
}
