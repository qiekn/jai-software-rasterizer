Color :: struct {
    r, g, b, a: u8;

    a = 255;
}

BLACK   :: Color.{  0,   0,   0, 255};
WHITE   :: Color.{255, 255, 255, 255};
RED     :: Color.{255,   0,   0, 255};
GREEN   :: Color.{  0, 255,   0, 255};
BLUE    :: Color.{  0,   0, 255, 255};
CYAN    :: Color.{  0, 255, 255, 255};
MAGENTA :: Color.{255,   0, 255, 255};
YELLOW  :: Color.{255, 255,   0, 255};

// Colors are stored as bytes but blended as floats,
// so interpolation (barycentric, lighting, ...) can use the Vector4 operators from Math.
to_vector4 :: (using c: Color) -> Vector4 {
    return .{r / 255.0, g / 255.0, b / 255.0, a / 255.0};
}

to_color :: (using v: Vector4) -> Color {
    to_u8 :: (f: float) -> u8 {
        return cast(u8)(clamp(f, 0.0, 1.0) * 255.0 + 0.5);
    }
    return .{to_u8(x), to_u8(y), to_u8(z), to_u8(w)};
}
