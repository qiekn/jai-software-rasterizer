parse_ident_int :: (handler : *Text_File_Handler, name : string) -> int, bool {
    line, ok := consume_next_line(handler);

    line = trim_left(line);
    line = trim_right(line);

    ok=, ident, rhs := split_from_left(line, " ");
    value, ok= := string_to_int(rhs);

    if ident != name then ok = false;

    return value, ok;
}

parse_v2 :: (handler: *Text_File_Handler) -> v2 {
    using result : v2 = ---;

    line, ok := consume_next_line(handler);

    line = trim_left(line);
    line = trim_right(line);

    scan2(line, "% %", *x, *y);
    return result;
}

parse_v3 :: (handler: *Text_File_Handler) -> v3 {
    using result : v3 = ---;

    line, ok := consume_next_line(handler);

    line = trim_left(line);
    line = trim_right(line);

    scan2(line, "% % %", *x, *y, *z);
    return result;
}

parse_v4 :: (handler: *Text_File_Handler) -> v4 {
    using result : v4 = ---;

    line, ok := consume_next_line(handler);

    line = trim_left(line);
    line = trim_right(line);

    scan2(line, "% % % %", *x, *y, *z, *w);
    return result;
}

error_out :: inline (handler : *Text_File_Handler, str : string, args : ..Any) -> bool {
    handler.failed = true;
    error(handler.*, str, ..args);
    return false;
}
