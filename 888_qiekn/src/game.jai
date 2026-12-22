define_me :: () {
    init_framebuffer(*image, 512, 512);
}

simulate_me :: () {
    rotation_angle += rotation_speed * delta_time;
    if rotation_angle >= 360 then rotation_angle -= 360;
    if rotation_angle < 0 then rotation_angle += 360;
}

render_me :: () {
    immediate_begin();
    set_shader_for_color();
    {
        using background_color;
        clear_render_target(x, y, z, w);
    }

    clear_framebuffer(image, {0, 0, 0, 0});

    center := v2.{(image.width - 1) * 0.5, (image.height - 1) * 0.5};
    radius := cast(float) min(image.width, image.height) * 0.35;
    points: [3] v2int;
    for *points {
        angle := rotation_angle * (PI / 180.0) + PI / 2 + it_index * (2 * PI / 3);
        it.* = {
            cast(int) floor(center.x + radius * cos(angle) + 0.5),
            cast(int) floor(center.y + radius * sin(angle) + 0.5)
        };
    }

    triangle := make_triangle(points[0], points[1], points[2]);
    draw_triangle(*image, triangle, RED, GREEN, .{0, 0, 1, 1});

    right  := image.width  - 1;
    top    := image.height - 1;
    draw_line(*image, {0,     0},      {right, 0},      GREEN);
    draw_line(*image, {right, 0},   {right, top}, GREEN);
    draw_line(*image, {right, top}, {0,     top}, GREEN);
    draw_line(*image, {0,     top}, {0,     0},   GREEN);

    draw_imgui();
}

#scope_file

// DATA

background_color := v4.{.12, .13, .14, 1};
rotation_speed: float = 90; // Degrees per second; positive is counterclockwise.
rotation_angle: float;

draw_imgui :: () {
    SeparatorText("qiekn");
    ColorEdit4("background", *background_color.component);
    SeparatorText("Triangle");
    SliderFloat("Rotation speed", *rotation_speed, -360, 360, "%.0f deg/s", .AlwaysClamp);
}
