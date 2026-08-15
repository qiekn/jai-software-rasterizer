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

    lines := split(data, "\n");
    defer array_free(lines);

    for line: lines {
        w := split(line, " ");
        defer array_free(w);

        // diablo3_pose.obj writes "vt  0.644 0.154 0.599" with two spaces, which
        // splits into an empty field. Left in, every uv would parse as 0.
        n := 0;
        for w  if it.count { w[n] = it; n += 1; }
        w.count = n;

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

// One face corner: "6/1/6", or "6//6" with the uv omitted, or just "6".
corner :: (word: string) -> Corner {
    f := split(word, "/");
    defer array_free(f);

    result := Corner.{-1, -1, -1};
    if f.count > 0  result.position = obj_index(f[0]);
    if f.count > 1  result.uv       = obj_index(f[1]);
    if f.count > 2  result.normal   = obj_index(f[2]);
    return result;
}

// OBJ indices are 1-based. An empty field means "this stream is not supplied".
obj_index :: (field: string) -> int {
    value, ok := string_to_float(field);
    if !ok return -1;
    return cast(int) value - 1;
}

num :: (word: string) -> float {
    value, ok := string_to_float(word);
    if !ok return 0;
    return value;
}
