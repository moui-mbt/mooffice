///|
/// Export the given current PPTX bytes to PDF with the pagelayout layout
/// engine and PDF renderer. Layout and render share one `FontRegistry`;
/// bundled fallbacks are enabled so CJK fixture text can lay out.
pub fn export_pdf(pptx_bytes : Bytes) -> MoPdfResult raise MoPdfError {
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
