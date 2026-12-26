Vertex :: struct {
    position : v3;
    color    : v4;
    normal   : v3;
    uv0      : v2;
    uv1      : v2;
}

Mesh :: struct {
    vertex_count : int;
    triangle_count : int;

    vertices : [] Vertex;
    indices : [] int;
}

load_mesh :: (name : string) -> Mesh, bool {
    using mesh : Mesh = ---;
    handler : Text_File_Handler;
    defer deinit (*handler);

    fullname := tprint("run_tree/data/meshes/%", name);
    start_file(*handler, path_filename(name), fullname, optional=false);
    if handler.failed return mesh, false;

    vertex_count   = parse_ident_int(*handler, "vertex_count");
    triangle_count = parse_ident_int(*handler, "triangle_count");

    vertices = NewArray(vertex_count, Vertex, false);
    indices  = NewArray(triangle_count * 3, int, false);

    // Parse Vertices
    line : string;
    ok   : bool;
    line, ok = consume_next_line(*handler);
    if (line != "vertices:") return mesh, error_out(*handler, "You must provide 'vertices:', but your format is '%'", line);

    for * vertices {
        it.position = parse_v3(*handler);
        #if USE_RANDOM_COLOR {
            it.color = random_color();
            if handler.version == 2 then consume_next_line(*handler);
        } else {
            if handler.version == 2 then it.color = parse_v4(*handler);
        }

        it.normal = parse_v3(*handler);
        it.uv0 = parse_v2(*handler);
        _ = parse_v3(*handler); // weights
        _ = parse_v4(*handler); // joints
    }

    // Parse Indices
    line, ok = consume_next_line(*handler);
    if (line != "triangles:") return mesh, error_out(*handler, "You must provide 'triangles: instead of '%'", line);

    for i : 0..mesh.triangle_count-1 {
        line, ok = consume_next_line(*handler);
        line = trim_left(line);

        a, a_ok, rhs  := string_to_int(line);
        b, b_ok, rhs= := string_to_int(rhs);
        c, c_ok, rhs= := string_to_int(rhs);

        mesh.indices[i*3]   = a;
        mesh.indices[i*3+1] = b;
        mesh.indices[i*3+2] = c;
    }

    return mesh, true;
}
