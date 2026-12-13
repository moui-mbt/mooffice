///|
/// MoOffice-owned PDF export result. No pagelayout type crosses this seam.
pub(all) suberror MoPdfError {
  PdfFailed(String)
  NativeOnly(String)
}

///|
pub impl Show for MoPdfError with fn output(self, logger) {
  match self {
    PdfFailed(message) => logger.write_string("pdf failed: " + message)
    NativeOnly(message) => logger.write_string("pdf native only: " + message)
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
  true
}

///|
pub fn unavailable_reason() -> String? {
  None
}
