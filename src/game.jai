USE_RANDOM_COLOR :: true;
mesh : Mesh;

model_matrix := Matrix4_Identity;
vs_outputs : [] VS_Output;

init_game :: () {
    loaded : bool;
    mesh, loaded = load_mesh("thinker.static_mesh");
    assert(loaded, "Unable to load demo.static_mesh.");

    {
        scale_matrix := make_scale_matrix4({0.1, 0.1, 0.1});
        model_matrix = scale_matrix;
    }

    vs_outputs = NewArray(mesh.vertices.count, VS_Output);

    hide_cursor();
}

update_game :: () {
    update_camera(*camera);
}

render_game :: () {
    clear_pixels(*bitmap);
    clear_depth_buffer(depth_buffer);

    for v, i : mesh.vertices {
        vs_outputs[i] = shader.vertex(v);
    }

    for i : 0..mesh.triangle_count-1 {
        // Clip space
        index0 := mesh.indices[i*3];
        index1 := mesh.indices[i*3+1];
        index2 := mesh.indices[i*3+2];

        // Clip space -> NDC -> Screen space (sub pixel precision)
        make_screen_space_triangle_point :: (clip : v4) -> v2int #expand {
            result : v2int; // @Todo Culling
            if clip.w <= 0 continue;
            x := 0.5 * (-clip.y / clip.w) + 0.5;  // [0, 1]
            y := 0.5 * (clip.z  / clip.w) + 0.5;

            result.x = cast(int, x * bitmap_width  * SUB_STEP);
            result.y = cast(int, y * bitmap_height * SUB_STEP);
            return result;
        }

        va := vs_outputs[index0];
        vb := vs_outputs[index1];
        vc := vs_outputs[index2];

        a := make_screen_space_triangle_point(va.position);
        b := make_screen_space_triangle_point(vb.position);
        c := make_screen_space_triangle_point(vc.position);

        triangle := make_triangle(a, b, c);

        // @Temp
        triangle.a.inverse_w = 1 / va.position.w;
        triangle.b.inverse_w = 1 / vb.position.w;
        triangle.c.inverse_w = 1 / vc.position.w;

        triangle.a.clip_x = va.position.x / va.position.w;
        triangle.b.clip_x = vb.position.x / vb.position.w;
        triangle.c.clip_x = vc.position.x / vc.position.w;

        triangle.a.color = va.color;
        triangle.b.color = vb.color;
        triangle.c.color = vc.color;

        draw_triangle(triangle, v4.{0, 1, 0, 1});
    }
}
