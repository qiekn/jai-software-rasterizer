USE_RANDOM_COLOR :: true;

mesh : Mesh;

light_pos := v3.{-4, 3, 4.5};

init_game :: () {
    loaded : bool;
    mesh, loaded = load_mesh("thinker.static_mesh");
    assert(loaded, "Unable to load static_mesh.");

    scale_matrix := make_scale_matrix4({0.06, 0.06, 0.06});
    model_matrix = scale_matrix;

    success, inverse_model := inverse(model_matrix);
    assert(success, "Model matrix must be invertible.");
    normal_matrix = transpose(inverse_model);

    camera.position = {-9, -2.5, 3};
    camera.fov = 50;
    look_at(*camera, {-0.2, 0.6, 0.8});

    vs_outputs = NewArray(mesh.vertices.count, VS_Output);

    hide_cursor();
}

update_game :: () {
    update_camera(*camera);
}

render_game :: () {
    clear_pixels(*bitmap);
    clear_depth_buffer(depth_buffer);

    // Vertex shading
    for v, i : mesh.vertices {
        vs_outputs[i] = shader.vertex(v);
    }

    // Triangle assembly
    for i : 0..mesh.triangle_count-1 {
        a := vs_outputs[mesh.indices[3*i+0]];
        b := vs_outputs[mesh.indices[3*i+1]];
        c := vs_outputs[mesh.indices[3*i+2]];

        // @TODO: Homogeneous clipping
        if a.position.w <= 0 continue;
        if b.position.w <= 0 continue;
        if c.position.w <= 0 continue;

        triangle := make_triangle(a, b, c);

        draw_triangle(triangle, v4.{0, 1, 0, 1});
    }
}
