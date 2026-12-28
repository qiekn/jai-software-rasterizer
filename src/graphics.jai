set_pixel :: (using bitmap: *Bitmap, x: int, y: int, color: v4) {
    if x < 0 || x >= width  return;
    if y < 0 || y >= height return;

    assert(bitmap.format == .RGBA8);

    index := x + width * (height - 1 - y);
    pixels := cast(*RGBA8) bitmap.data.data;
    pixels[index] = v4_to_rgba8(color);
}

clear_pixels :: (using bitmap: *Bitmap, color := v4.{0.05, 0.05, 0.05, 1}) {
    pixels := cast(*RGBA8) bitmap.data.data;
    for i: 0..width*height-1 {
        pixels[i] = v4_to_rgba8(color);
    }
}

// @Todo
// draw_line

v2int :: struct {
    x, y : int;
}

operator - :: (a: v2int, b: v2int) -> v2int {
    return {a.x - b.x, a.y - b.y};
}

Raster_Vertex :: struct {
    position: v2int;
    using varyings : Varyings;

    inverse_w : float;
    depth    : float;
}

Triangle :: struct {
    #overlay (a.position.x) ax : int;
    #overlay (a.position.y) ay : int;
    #overlay (b.position.x) bx : int;
    #overlay (b.position.y) by : int;
    #overlay (c.position.x) cx : int;
    #overlay (c.position.y) cy : int;

    a : Raster_Vertex;
    b : Raster_Vertex;
    c : Raster_Vertex;
}

make_raster_vertex :: (v: VS_Output) -> Raster_Vertex {
    result : Raster_Vertex;

    clip := v.position;

    inverse_w := 1.0 / clip.w;

    // Perspective divide
    ndc := clip.xyz * inverse_w;

    // x-forward, view space y is left, z is up
    x := 0.5 * (-ndc.y) + 0.5;
    y := 0.5 * ( ndc.z) + 0.5;

    // Subpixel precision
    result.position.x = cast(int, x * bitmap_width  * SUB_STEP);
    result.position.y = cast(int, y * bitmap_height * SUB_STEP);

    result.depth     = ndc.x;
    result.inverse_w = inverse_w;
    result.varyings  = v.varyings;

    return result;
}

make_triangle :: (a: VS_Output, b: VS_Output, c: VS_Output) -> Triangle {
    triangle : Triangle;
    triangle.a = make_raster_vertex(a);
    triangle.b = make_raster_vertex(b);
    triangle.c = make_raster_vertex(c);
    return triangle;
}

AABB :: struct {
    x_min, x_max : int;
    y_min, y_max : int;
}

SUB_BITS :: 8;
SUB_STEP :: 1 << 8;
SUB_MASK :: SUB_STEP - 1;
SUB_HALF :: SUB_STEP / 2;

draw_triangle :: (using triangle : Triangle, color : v4) {
    using aabb := get_aabb(triangle);

    area := cross(b.position-a.position, c.position-a.position);
    if area == 0 return;
    inverse_area := 1.0 / area;

    x_min = (x_min - SUB_HALF + SUB_MASK) &~ SUB_MASK;
    y_min = (y_min - SUB_HALF + SUB_MASK) &~ SUB_MASK;

    y := y_min;
    while y < y_max {
        defer y += SUB_STEP;

        x := x_min;
        while x < x_max {
            defer x += SUB_STEP;

            p := v2int.{x + SUB_HALF, y + SUB_HALF};
            // Coverage test
            e0 := cross(b.position - p, c.position - p);
            e1 := cross(c.position - p, a.position - p);
            e2 := cross(a.position - p, b.position - p);

            positive := e0 >= 0 && e1 >= 0 && e2 >= 0;
            negative := e0 <= 0 && e1 <= 0 && e2 <= 0;

            if !(positive || negative) continue;

            // Barycentric coordinates
            alpha := cast(float) e0 * inverse_area;
            beta  := cast(float) e1 * inverse_area;
            gamma := cast(float) e2 * inverse_area;

            pixel_x := x >> SUB_BITS;
            pixel_y := y >> SUB_BITS;

            // Early depth test
            depth := a.depth * alpha + b.depth * beta + c.depth * gamma;
            index := bitmap_width * (bitmap_height - 1 - pixel_y) + pixel_x;
            if depth <= depth_buffer[index] continue;

            depth_buffer[index] = depth;

            // Perspective correction
            wa := alpha * a.inverse_w;
            wb :=  beta * b.inverse_w;
            wc := gamma * c.inverse_w;

            w := 1.0 / (wa + wb + wc);

            wa *= w;
            wb *= w;
            wc *= w;

            // Attribute interpolation
            interpolate :: () -> FS_Input #expand {
                result : FS_Input;

                result.color  = wa * a.color  + wb * b.color  + wc * c.color;
                result.normal = wa * a.normal + wb * b.normal + wc * c.normal;
                result.uv0    = wa * a.uv0    + wb * b.uv0    + wc * c.uv0;
                result.uv1    = wa * a.uv1    + wb * b.uv1    + wc * c.uv1;

                result.world_position = wa * a.world_position +
                wb * b.world_position +
                wc * c.world_position;

                return result;
            }

            input := interpolate();
            color := shader.fragment(input);

            set_pixel(*bitmap, pixel_x, pixel_y, color);
        }
    }
}

get_aabb :: (using triangle : Triangle) -> AABB {
    using aabb : AABB;

    x_min = min(ax, bx, cx);
    x_max = max(ax, bx, cx);
    y_min = min(ay, by, cy);
    y_max = max(ay, by, cy);

    x_min = max(x_min, 0);
    y_min = max(y_min, 0);
    x_max = min(x_max, bitmap_width  * SUB_STEP);
    y_max = min(y_max, bitmap_height * SUB_STEP);

    return aabb;
}

//  |ax   bx|
//  |ay   by|
cross :: (a : v2int, b : v2int) -> int {
    return a.x * b.y - b.x * a.y;
}

clear_depth_buffer :: (buf : [] float) {
    memset(buf.data, 0, buf.count * size_of(float));
}

// Simp Text

default_font : *Dynamic_Font;

init_my_fonts :: () {
    font_folder :: "run_tree/data/fonts";

    pixel_height := window_height / 40;
    default_font = load_font(font_folder, "OpenSans-Regular.ttf", pixel_height);
    assert(default_font != null);
}

draw_text :: (x: $X, y: $Y, text: string, color := WHITE) {
    font := default_font;
    set_shader_for_text();
    prepare_text(font, text);
    draw_prepared_text(font, x.(int), y.(int), color);
}
