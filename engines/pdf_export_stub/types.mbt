///|
/// MoOffice-owned PDF export result, same shape as the native package.
pub(all) suberror MoPdfError {
  PdfFailed(String)
  NativeOnly(String)
  Unsupported(String)
}

///|
pub impl Show for MoPdfError with fn output(self, logger) {
  match self {
    PdfFailed(message) => logger.write_string("pdf failed: " + message)
    NativeOnly(message) => logger.write_string("pdf native only: " + message)
    Unsupported(message) => logger.write_string(message)
  }
}

///|
pub extend MoPdfError with Show::{to_string}

///|
#derive(Eq, Debug)
pub(all) struct MoPdfResult {
  bytes : Bytes
  pages : Int32
  font_substitutions : Array[String]
}

///|
pub fn pdf_available() -> Bool {
  false
}

///|
pub fn unavailable_reason() -> String? {
  Some(
    "PDF 导出仅 native：pagelayout/pdf 与 pdflite 只在 native seam 中接线；wasm-gc 预览不会假装成功。",
  )
}

///|
pub fn export_pdf(pptx_bytes : Bytes) -> MoPdfResult raise MoPdfError {
  let _ = pptx_bytes
  raise NativeOnly(
    "PDF 导出仅 native：当前 wasm-gc 构建没有 pagelayout/pdf + pdflite。",
  )
}
