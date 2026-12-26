v2 :: Vector2;
v3 :: Vector3;
v4 :: Vector4;

up      :: v3.{ 0,  0,  1};
down    :: v3.{ 0,  0, -1};
left    :: v3.{ 0,  1,  0};
right   :: v3.{ 0, -1,  0};
forward :: v3.{ 1,  0,  0};
back    :: v3.{-1,  0,  0};


WHITE :: v4.{1,1,1,1};
MAGENTA :: v4.{1,0,1,1};
RED :: v4.{1,0,0,1};

RGBA8 :: struct {
    r, g, b, a: u8;
}

v4_to_rgba8 :: (color: v4) -> RGBA8 {
    to_u8 :: (x : float) -> u8 { return cast(u8) (x * 255.999); }

    r := to_u8(color.x);
    g := to_u8(color.y);
    b := to_u8(color.z);
    a := to_u8(color.w);

    return {r, g, b, a};
}


is_key_down :: inline (key : Key_Code) -> bool {
    return (input_button_states[cast(s64) key] & .DOWN) != 0;
}

is_key_down :: inline (key : u8) -> bool {
    return (input_button_states[key] & .DOWN) != 0;
}

to_radian :: inline (angle : float) -> float {
    return angle * PI / 180.0;
}

show_cursor :: inline () {
    #if OS == .WINDOWS {
        win32 :: #import "Windows";
        win32.ShowCursor(1);
    } else {
        // @Todo!
    }
}

hide_cursor :: inline () {
    #if OS == .WINDOWS {
        win32 :: #import "Windows";
        win32.ShowCursor(0);
    } else {
        // @Todo!
    }
}

to_u8 :: (x: float) -> u8 {
    input := x;
    Clamp(*input, 0.0, 1.0);
    return cast(u8, input * 255.999);
}

random_color :: () -> v4 {
    return {
        // random_get_zero_to_one(),
        0,
        random_get_zero_to_one(),
        0.5 * random_get_zero_to_one(),
        1
    };
}
