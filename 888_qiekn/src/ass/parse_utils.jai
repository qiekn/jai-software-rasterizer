//
// We make some utils with 'Text_File_Handler' and 'String' modules to parse mesh and anim files.
//

parse_int :: (handler : *Text_File_Handler, $T := s64) -> T, bool #modify {
    info := cast(*Type_Info) T;
    return info.type == .INTEGER;
} {
    result : T = ---;

    line, ok := consume_next_line(handler);
    if !ok return result, error_out(handler, "Unexpected EOF.");

    remainder: string;
    result, ok, remainder = string_to_int(line, 10, T);
    if !ok || remainder.count != 0 {
        return result, error_out(handler, "Expected an integer, got '%'.", line);
    }
    return result, ok;
}

// @TODO Maybe use 'scan2' is not a good idea.
parse_tuple :: (handler : *Text_File_Handler, $T : Type, $count : int) -> [count] T, bool #modify {
    ti := cast(*Type_Info) T;
    if ti.type != .FLOAT && ti.type != .INTEGER {
        return false, "parse_tuple only accepts integer or floating-point types.";
    }

    return count > 0, "Tuple count must be positive.";
} {
    result   : [count] T;
    pointers : [count] *T  = ---;
    anys     : [count] Any = ---;

    line, ok := consume_next_line(handler);
    if !ok return result, error_out(handler, "Unexpected EOF.");

    line = eat_spaces(line);
    line = eat_trailing_spaces(line);

    sb : String_Builder;
    defer reset(*sb);
    for i : 0..count-1 {
        if i > 0 append(*sb, " ");
        append(*sb, "%");

        pointers[i] = *result[i];
        anys[i] = pointers[i];
    }

    pattern := builder_to_string(*sb,,temp);

    if !scan2(line, pattern, ..anys) {
        return result, error_out(handler, "Expected % values of type %, got '%'.", count, T, line);
    }

    return result, true;
}

parse_vector2 :: (handler : *Text_File_Handler) -> Vector2, bool {
    using result : Vector2 = ---;
    component=, ok := parse_tuple(handler, float, 2);
    return result, ok;
}

parse_vector3 :: (handler : *Text_File_Handler) -> Vector3, bool {
    using result : Vector3 = ---;
    component=, ok := parse_tuple(handler, float, 3);
    return result, ok;
}

parse_vector4 :: (handler : *Text_File_Handler) -> Vector4, bool {
    using result : Vector4 = ---;
    component=, ok := parse_tuple(handler, float, 4);
    return result, ok;
}

parse_matrix4 :: (handler : *Text_File_Handler) -> Matrix4, bool {
    result : Matrix4 = ---;
    for row : 0..3 {
        component, ok := parse_tuple(handler, float, 4);
        if !ok return {}, false;
        result.coef[row] = component;
    }
    return result, true;
}

parse_quaternion :: (handler : *Text_File_Handler) -> Quaternion, bool {
    result : Quaternion = ---;
    component, ok := parse_tuple(handler, float, 4);
    result.component = component;
    return result, ok;
}

parse_ident_and_int :: (handler: *Text_File_Handler, ident : string) -> int, bool {
    result : int;

    line, ok := consume_next_line(handler);
    if !ok return result, error_out(handler, "Unexpected EOF.");

    ok = scan2(line, tprint("% \%", ident), *result);
    if !ok return result, error_out(handler, "Expected '% <count>', got '%'.", ident, line);

    return result, true;
}

#scope_file

error_out :: inline (handler : *Text_File_Handler, str : string, args : ..Any) -> bool {
    handler.failed = true;
    error(handler.*, str, ..args);
    return false;
}
