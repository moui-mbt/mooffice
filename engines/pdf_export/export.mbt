///|
/// Export the given current PPTX bytes to PDF with the pagelayout layout
/// engine and PDF renderer. Layout and render share one `FontRegistry`;
/// bundled fallbacks are enabled so CJK fixture text can lay out.
pub fn export_pdf(pptx_bytes : Bytes) -> MoPdfResult raise MoPdfError {
  let document = @mooffice_pptx.PptxDocument::load(pptx_bytes.to_fixedarray()) catch {
    error => raise PdfFailed("inspect: " + error.to_string())
  }
  for slide in document.slides() {
    for shape in slide.shapes {
      match shape.kind {
        @mooffice_pptx.Table =>
          raise Unsupported(
            "PDF 导出不支持图表/表格：pagelayout 不渲染 graphicFrame（表格）。",
          )
        @mooffice_pptx.Chart =>
          raise Unsupported(
            "PDF 导出不支持图表/表格：pagelayout 不渲染 graphicFrame（图表）。",
          )
        @mooffice_pptx.Unsupported(name) =>
          if name == "table" {
            raise Unsupported(
              "PDF 导出不支持图表/表格：表格 graphicFrame 无法在 pagelayout 渲染。",
            )
          }
        _ => ()
      }
    }
  }
  let layout = @pagelayout_pptx.layout_presentation(
    pptx_bytes,
    allow_bundled_fallbacks=true,
  ) catch {
    error => raise PdfFailed("layout: " + error.to_string())
  }
  let pages = layout.model.pages.length()
  let pdf = @pagelayout_pdf.render_pdf(
    layout.model,
    options=@pagelayout_pdf.RenderOptions::new(fonts=layout.fonts),
  ) catch {
    error => raise PdfFailed(error.to_string())
  }
  { bytes: pdf, pages, font_substitutions: layout.font_substitutions, }
}
