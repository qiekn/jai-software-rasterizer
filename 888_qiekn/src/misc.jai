//
// I like abbr.
//
// Vector3 → v3
//

v2 :: Vector2;
v3 :: Vector3;
v4 :: Vector4;

v2int :: struct {
    x, y : int;
}

RED   :: v4.{1,0,0,1};
WHITE :: v4.{1,1,1,1};
GREEN :: v4.{0,1,0,1};

Rectangle :: struct {
    x, y, w, h : float;

    #overlay (x) pos : v2;
    #overlay (x) component : [4] float;
}

//
// for 'using,map' and #bake_arguments
//

Hack :: struct {
    add_prefix :: (members : [] string, name : string) {
        prefix := name;
        for * members {
            old_name := Basic.copy_string(it.*,,temp);
            new_name : string;
            if prefix.count == 1 {
                new_name = Basic.tprint("%%", prefix, old_name);
            } else {
                new_name = Basic.tprint("%_%", prefix, old_name);
            }
            it.* = new_name;
        }
    }

    add_suffix :: (members : [] string, name : string) {
        suffix := name;
        for * members {
            old_name := Basic.copy_string(it.*,,temp);
            new_name := Basic.tprint("%_%", old_name, suffix);
            it.* = new_name;
        }
    }
}

//
// for hex color
//
// e.g. naysayer : Vector4 = #run hex_color("#062626");
//

hex_digit :: (c: u8) -> int {
    if c >= #char "0" && c <= #char "9" return cast(int) (c - #char "0");
    if c >= #char "a" && c <= #char "f" return cast(int) (c - #char "a") + 10;
    if c >= #char "A" && c <= #char "F" return cast(int) (c - #char "A") + 10;

    assert(false, "Invalid hex digit");
    return 0;
}

// You can provide "#RRGGBB" or "#RRGGBBAA"
hex_color :: ($color : string) -> v4 {
    assert(color.count == 7 || color.count == 9);
    assert(color[0] == #char "#");

    float_please :: (i: int) -> float #expand {
        high := hex_digit(`color[i]);
        low  := hex_digit(`color[i+1]);
        return (high * 16 + low) / 255.0;
    }

    r := float_please(1);
    g := float_please(3);
    b := float_please(5);
    a := #ifx color.count == 9 then float_please(7) else 1.0;
    return .{r, g, b, a};
}

//
// We use input states in 'Input' modules to detect keys.
//

is_key_down :: inline (key : Key_Code) -> bool {
    return (input_button_states[cast(s64) key] & .DOWN) != 0;
}

is_key_down :: inline (key : u8) -> bool {
    return (input_button_states[key] & .DOWN) != 0;
}

// for compiler directive '#modify'
ModifyRequire :: (t: Type, tags: ..Type_Info_Tag) #expand {
    tag := (cast(*Type_Info) t).type;

    matched := false;
    for tags {
        if tag == it {
            matched = true;
            break;
        }
    }

    if !matched return,invoker false,
    tprint("Type % must belong to one of %, but got %.", t, tags, tag);
}

// Misc of misc

get_mouse_pos :: () -> v2 {
    mx, my := get_mouse_pointer_position(the_window, right_handed=true);
    return v2.{xx mx, xx my};
}

#scope_file

Basic :: #import "Basic";
