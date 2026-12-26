USE_RANDOM_COLOR :: true;
mesh : Mesh;

model_matrix := Matrix4_Identity;
vs_outputs : [] VS_Output;

init_game :: () {
    loaded : bool;
    mesh, loaded = load_mesh("thinker.static_mesh");
    assert(loaded, "Unable to load demo.static_mesh.");

    {
        rotation_quaternion : Quaternion;
        set_from_axis_and_angle(*rotation_quaternion, {1, 0, 0}, to_radian(-90.0));
        scale_matrix := make_scale_matrix4({0.1, 0.1, 0.1});
        model_matrix = scale_matrix * rotation_matrix(Matrix4, rotation_quaternion);
    }
    vs_outputs = NewArray(mesh.vertices.count, VS_Output);

    hide_cursor();
}

update_game :: () {
    update_camera(*camera);
}

render_game :: () {
    clear_pixels(*bitmap);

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
            x := 0.5 * (clip.x / clip.w) + 0.5;  // [0, 1]
            y := 0.5 * (clip.y / clip.w) + 0.5;

            result.x = cast(int, x * bitmap_width  * SUB_STEP);
            result.y = cast(int, y * bitmap_height * SUB_STEP);
            return result;
        }

        a := make_screen_space_triangle_point(vs_outputs[index0].position);
        b := make_screen_space_triangle_point(vs_outputs[index1].position);
        c := make_screen_space_triangle_point(vs_outputs[index2].position);

        triangle := make_triangle(a, b, c);

        // @Temp
        triangle.a_inverse_w = 1 / vs_outputs[index0].position.w;
        triangle.b_inverse_w = 1 / vs_outputs[index1].position.w;
        triangle.c_inverse_w = 1 / vs_outputs[index2].position.w;

        triangle.a_color = vs_outputs[index0].color;
        triangle.b_color = vs_outputs[index1].color;
        triangle.c_color = vs_outputs[index2].color;

        draw_triangle(triangle, v4.{0, 1, 0, 1});
    }
}
