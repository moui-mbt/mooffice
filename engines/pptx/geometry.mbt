///|
fn is_digit_char(c : Char) -> Bool {
  let code = c.to_int()
  code >= '0'.to_int() && code <= '9'.to_int()
}

///|
/// Parse the integer immediately following `marker`. `Transform` fields are
/// private downstream, while `Debug::to_repr` is a stable, documented
/// representation in the pinned pptx release:
/// `{ offset: { x: Emu(914400), y: Emu(2743200) }, ... }`.
fn int_after(haystack : String, marker : String) -> Int64 {
  let start = match haystack.find(marker) {
    Some(index) => index + marker.length()
    None => return 0L
  }
  let chars = haystack.to_array()
  if start >= chars.length() {
    return 0L
  }
  let mut negative = false
  let mut cursor = start
  if chars[cursor] == '-' {
    negative = true
    cursor = cursor + 1
  }
  let mut value = 0L
  let mut saw_digit = false
  while cursor < chars.length() && is_digit_char(chars[cursor]) {
    saw_digit = true
    value = value * 10L + (chars[cursor].to_int() - '0'.to_int()).to_int64()
    cursor = cursor + 1
  }
  if !saw_digit {
    0L
  } else if negative {
    -value
  } else {
    value
  }
}

///|
fn double_after(haystack : String, marker : String) -> Double {
  let start = match haystack.find(marker) {
    Some(index) => index + marker.length()
    None => return 0.0
  }
  let chars = haystack.to_array()
  if start >= chars.length() {
    return 0.0
  }
  let mut negative = false
  let mut cursor = start
  if chars[cursor] == '-' {
    negative = true
    cursor = cursor + 1
  }
  let mut value = 0.0
  let mut saw_digit = false
  while cursor < chars.length() && is_digit_char(chars[cursor]) {
    saw_digit = true
    value = value * 10.0 + (chars[cursor].to_int() - '0'.to_int()).to_double()
    cursor = cursor + 1
  }
  if cursor < chars.length() && chars[cursor] == '.' {
    cursor = cursor + 1
    let mut scale = 0.1
    while cursor < chars.length() && is_digit_char(chars[cursor]) {
      saw_digit = true
      value = value +
        (chars[cursor].to_int() - '0'.to_int()).to_double() * scale
      scale = scale / 10.0
      cursor = cursor + 1
    }
  }
  if !saw_digit {
    0.0
  } else if negative {
    -value
  } else {
    value
  }
}

///|
fn bool_after(haystack : String, marker : String) -> Bool {
  let start = match haystack.find(marker) {
    Some(index) => index + marker.length()
    None => return false
  }
  haystack.unsafe_substring(start~, end=start + 4) == "true"
}

///|
fn frame_from_transform(transform : @slide.Transform?) -> MoFrame {
  match transform {
    None => MoFrame::empty()
    Some(value) => {
      let repr = value.to_repr().to_string()
      let rotation = if repr.contains("rotation: None") {
        0.0
      } else {
        double_after(repr, "Angle(")
      }
      {
        x_emu: int_after(repr, "x: Emu("),
        y_emu: int_after(repr, "y: Emu("),
        cx_emu: int_after(repr, "cx: Emu("),
        cy_emu: int_after(repr, "cy: Emu("),
        rotation_deg: rotation,
        flip_h: bool_after(repr, "flip_h: "),
        flip_v: bool_after(repr, "flip_v: "),
      }
    }
  }
}
