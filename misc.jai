v2 :: Vector2;
v3 :: Vector3;
v4 :: Vector4;

WHITE :: v4.{1,1,1,1};
MAGENTA :: v4.{1,0,1,1};

is_key_down :: inline (key : Key_Code) -> bool {
    return (input_button_states[cast(s64) key] & .DOWN) != 0;
}

is_key_down :: inline (key : u8) -> bool {
    return (input_button_states[key] & .DOWN) != 0;
}

to_radian :: inline (angle : float) -> float {
    return angle * PI / 180.0;
}
