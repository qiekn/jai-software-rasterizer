//
// Wavefront OBJ loader.
//

// -1 means the OBJ file did not supply that stream for this corner.
Corner :: struct {
    position, uv, normal : int;
}

Face :: struct {
    a, b, c : Corner;
}

Mesh :: struct {
    positions : [..] Vector3;
    uvs       : [..] Vector2;
    normals   : [..] Vector3;
    faces     : [..] Face;
}

load_obj :: (filename: string) -> Mesh, bool {
    mesh : Mesh;

    data, ok := read_entire_file(filename);
    if !ok {
        log_error("Could not read OBJ file: %\n", filename);
        return mesh, false;
    }
    defer free(data.data);

    cursor := 0;
    while cursor < data.count {
        line_start := cursor;
        while cursor < data.count && data[cursor] != #char "\n"  cursor += 1;

        w : Words;
        n := split_whitespace(substring(data, line_start, cursor), *w);
        cursor += 1; // step over the newline

        if !n continue;

        if w[0] == {
            case "v";  if n >= 4  array_add(*mesh.positions, .{num(w[1]), num(w[2]), num(w[3])});
            case "vt"; if n >= 3  array_add(*mesh.uvs,       .{num(w[1]), num(w[2])});
            case "vn"; if n >= 4  array_add(*mesh.normals,   .{num(w[1]), num(w[2]), num(w[3])});
            case "f";  if n >= 4  array_add(*mesh.faces,     .{corner(w[1]), corner(w[2]), corner(w[3])});
        }
    }

    print("Loaded %: % positions, % uvs, % normals, % triangles\n",
          filename, mesh.positions.count, mesh.uvs.count, mesh.normals.count, mesh.faces.count);

    return mesh, true;
}

free_mesh :: (mesh: *Mesh) {
    array_free(mesh.positions);
    array_free(mesh.uvs);
    array_free(mesh.normals);
    array_free(mesh.faces);
    mesh.* = .{};
}

// Gather one corner's attributes into the shader's vertex input.
make_vs_input :: (mesh: Mesh, corner: Corner) -> VS_Input {
    input : VS_Input;

    if corner.position >= 0 && corner.position < mesh.positions.count  input.position = mesh.positions[corner.position];
    if corner.uv       >= 0 && corner.uv       < mesh.uvs.count        input.uv       = mesh.uvs[corner.uv];
    if corner.normal   >= 0 && corner.normal   < mesh.normals.count    input.normal   = mesh.normals[corner.normal];

    return input;
}

#scope_file

// Long enough for any line we care about; extra fields are ignored.
Words :: [8] string;

// Splits on runs of whitespace, because OBJ files routinely write "v  1.0  2.0".
// A plain split on " " would hand back empty fields for those.
split_whitespace :: (line: string, out: *Words) -> int {
    count := 0;
    i     := 0;

    while i < line.count && count < out.count {
        while i < line.count && is_space(line[i])   i += 1;
        start := i;
        while i < line.count && !is_space(line[i])  i += 1;

        if i > start {
            out.*[count] = substring(line, start, i);
            count += 1;
        }
    }

    return count;
}

// One face corner: "12", "12/34", "12/34/56", or "12//56" with the uv omitted.
corner :: (word: string) -> Corner {
    fields : [3] string;
    count  := 0;

    start := 0;
    for i: 0 .. word.count {
        if i != word.count && word[i] != #char "/"  continue;

        if count < fields.count {
            fields[count] = substring(word, start, i);
            count += 1;
        }
        start = i + 1;
    }

    result := Corner.{-1, -1, -1};
    if count > 0  result.position = obj_index(fields[0]);
    if count > 1  result.uv       = obj_index(fields[1]);
    if count > 2  result.normal   = obj_index(fields[2]);
    return result;
}

// OBJ indices are 1-based. An empty field means "this stream is not supplied".
obj_index :: (field: string) -> int {
    if !field.count return -1;

    value, ok := string_to_float64(field);
    if !ok return -1;

    return cast(int) value - 1;
}

num :: (word: string) -> float {
    value, ok := string_to_float64(word);
    if !ok return 0;
    return cast(float) value;
}

is_space :: (c: u8) -> bool {
    return c == #char " " || c == #char "\t" || c == #char "\r";
}

substring :: (s: string, start: int, end: int) -> string {
    result := s;
    result.data  += start;
    result.count  = end - start;
    return result;
}
