Vertex :: struct {
    position:    Vector3;
    uv:          Vector2;
    normal:      Vector3;
}

Mesh :: struct {
    vertices : []Vertex;
    indices  : []u32;
}

load_mesh :: (mesh : *Mesh, filename : string) -> bool {
    parse_vertex :: (handler : *Text_File_Handler, vertex : *Vertex) -> bool {
        ok : bool;
        vertex.position, ok  = parse_vector3(handler); if !ok return false;
        vertex.uv,       ok  = parse_vector2(handler); if !ok return false;
        vertex.normal,   ok  = parse_vector3(handler); if !ok return false;
        return true;
    }

    parse_triangle :: (handler : *Text_File_Handler, mesh : *Mesh, triangle : int) -> bool {
        indices, ok := parse_tuple(handler, u32, 3);
        if !ok return false;
        for index, corner : indices {
            if index >= mesh.vertices.count {
                error(handler.*, "Vertex index % exceeds vertex count %.", index, mesh.vertices.count);
                return false;
            }
            mesh.indices[triangle * 3 + corner] = index;
        }
        return true;
    }

    expect_section :: (handler : *Text_File_Handler, name : string) -> bool {
        line, ok := consume_next_line(handler);
        if !ok || line != name {
            error(handler.*, "Expected '%', got '%'.", name, line);
            return false;
        }
        return true;
    }

    handler : Text_File_Handler;
    start_file(*handler, "mesh", filename);
    defer deinit(*handler);
    if handler.failed return false;
    if handler.version != 1 {
        error(handler, "Unsupported mesh version %.", handler.version);
        return false;
    }

    loaded : Mesh;
    success := false;
    defer if !success free_mesh(*loaded);

    vertex_count, ok := parse_ident_and_int(*handler, "vertex_count");
    if !ok return false;
    if vertex_count <= 0 || vertex_count > 1000000 {
        error(handler, "Invalid vertex count %.", vertex_count);
        return false;
    }
    triangle_count: int;
    triangle_count, ok = parse_ident_and_int(*handler, "triangle_count");
    if !ok return false;
    if triangle_count <= 0 || triangle_count > 2000000 {
        error(handler, "Invalid triangle count %.", triangle_count);
        return false;
    }
    index_count := triangle_count * 3;

    // Vertices and indices share one allocation; free_mesh releases its base.
    all_data := alloc(size_of(Vertex) * vertex_count + size_of(u32) * index_count);
    if !all_data {
        error(handler, "Could not allocate mesh data.");
        return false;
    }
    loaded.vertices = .{vertex_count, cast(*Vertex) all_data};
    loaded.indices = .{index_count, cast(*u32)(loaded.vertices.data + vertex_count)};

    if !expect_section(*handler, "vertices:") return false;
    for * loaded.vertices {
        if !parse_vertex(*handler, it) return false;
    }

    if !expect_section(*handler, "triangles:") return false;
    for triangle : 0..triangle_count - 1 {
        if !parse_triangle(*handler, *loaded, triangle) return false;
    }

    line, found := consume_next_line(*handler);
    if found {
        error(handler, "Unexpected data after indices: '%'.", line);
        return false;
    }

    free_mesh(mesh);
    mesh.* = loaded;
    success = true;
    return true;
}

free_mesh :: (mesh : *Mesh) {
    free(mesh.vertices.data);
    mesh.* = .{};
}

#load "parse_utils.jai";
