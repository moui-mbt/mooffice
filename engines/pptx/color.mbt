///|
fn hex_value(c : Char) -> Int32 {
  let code = c.to_int()
  if code >= '0'.to_int() && code <= '9'.to_int() {
    code - '0'.to_int()
  } else if code >= 'a'.to_int() && code <= 'f'.to_int() {
    code - 'a'.to_int() + 10
  } else if code >= 'A'.to_int() && code <= 'F'.to_int() {
    code - 'A'.to_int() + 10
  } else {
    0
  }
}

///|
fn parse_hex_color(hex : String) -> MoColor {
  let chars = hex.to_array()
  if chars.length() < 6 {
    return MoColor::black()
  }
  let red = hex_value(chars[0]) * 16 + hex_value(chars[1])
  let green = hex_value(chars[2]) * 16 + hex_value(chars[3])
  let blue = hex_value(chars[4]) * 16 + hex_value(chars[5])
  MoColor::new(
    red.to_double() / 255.0,
    green.to_double() / 255.0,
    blue.to_double() / 255.0,
  )
}

///|
/// The upstream Color fields are private, but `Show` is stable and exposes an
/// RGB hex for `Srgb` colors. Theme/preset fallbacks stay neutral and are
/// listed as an M0 simplification in the README.
fn map_color(color : @oxml.Color) -> MoColor {
  let rendered = color.to_string()
  match rendered.find("#") {
    Some(index) => {
      let start = index + 1
      let end = if start + 6 <= rendered.length() {
        start + 6
      } else {
        rendered.length()
      }
      parse_hex_color(rendered.unsafe_substring(start~, end~))
    }
    None => MoColor::new(0.12, 0.16, 0.22, a=1.0)
  }
}

///|
fn fill_kind_name(fill : @oxml.Fill) -> String {
  match fill {
    @oxml.NoFill => "no-fill"
    @oxml.SolidFill(_) => "solid"
    @oxml.GradientFill(_) => "gradient"
    @oxml.PatternFill(_) => "pattern"
    @oxml.BlipFillVariant(_) => "blip"
  }
}

///|
fn map_fill(fill : @oxml.Fill?) -> MoFill {
  match fill {
    None => NoFill
    Some(@oxml.NoFill) => NoFill
    Some(@oxml.SolidFill(color)) => Solid(map_color(color))
    Some(other) => Unsupported(fill_kind_name(other))
  }
}

///|
fn map_stroke(stroke : @oxml.Stroke?) -> MoLine? {
  match stroke {
    None => None
    Some(value) => {
      let color = match value.fill {
        Some(@oxml.SolidFill(c)) => map_color(c)
        _ => MoColor::new(0.12, 0.16, 0.22, a=1.0)
      }
      let width = match value.width {
        Some(emu) => emu.value()
        None => 12700L
      }
      Some({ color, width_emu: width, })
    }
  }
}
