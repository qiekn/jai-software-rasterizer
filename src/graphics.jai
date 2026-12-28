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

Triangle_Vertex :: struct {
    position: v2int;

    inverse_w: float;
    color: v4;
    clip_x: float;
}

Triangle :: struct {
    #overlay (a.position.x) ax : int;
    #overlay (a.position.y) ay : int;
    #overlay (b.position.x) bx : int;
    #overlay (b.position.y) by : int;
    #overlay (c.position.x) cx : int;
    #overlay (c.position.y) cy : int;

    a : Triangle_Vertex;
    b : Triangle_Vertex;
    c : Triangle_Vertex;
}

make_triangle :: (a: v2int, b: v2int, c: v2int) -> Triangle {
    triangle : Triangle;
    triangle.a.position = a;
    triangle.b.position = b;
    triangle.c.position = c;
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
    total_area := cross(b.position-a.position, c.position-a.position) * 0.5;
    if total_area == 0 return;

    x_min = (x_min - SUB_HALF + SUB_MASK) &~ SUB_MASK;
    y_min = (y_min - SUB_HALF + SUB_MASK) &~ SUB_MASK;

    y := y_min;
    while y < y_max {
        x := x_min;
        while x < x_max {
            p := v2int.{x + SUB_HALF, y + SUB_HALF};
            if point_in_triangle2d(p, triangle) {
                // Fragment shader
                pixel_color : v4;

                pab\ _area := cross(a.position-p, b.position-p) * 0.5;
                pbc\ _area := cross(b.position-p, c.position-p) * 0.5;
                pca\ _area := cross(c.position-p, a.position-p) * 0.5;

                alpha := pbc_area / total_area;
                beta  := pca_area / total_area;
                gamma := pab_area / total_area;

                wa := alpha * a.inverse_w;
                wb :=  beta * b.inverse_w;
                wc := gamma * c.inverse_w;

                w := 1.0 / (wa + wb + wc);

                wa *= w;
                wb *= w;
                wc *= w;

                // interploate :: (property : $T) -> T{
                //     result := w * (alpha * a.pro * a.inverse_w + beta * b.%1 * b.iverse_w + gamma * c.%1 * c.inverse_w)", property);
                // }

                {
                    // clip_x already contains x / w; interpolate it in screen space.
                    depth := a.clip_x * alpha + b.clip_x * beta + c.clip_x * gamma;
                    pixel_x := x >> SUB_BITS;
                    pixel_y := y >> SUB_BITS;
                    index := bitmap_width * (bitmap_height - 1 - pixel_y) + pixel_x;
                    if depth > depth_buffer[index] {
                        depth_buffer[index] = depth;
                    } else {
                        x += SUB_STEP;
                        continue;
                    }
                }

                pixel_color = wa * a.color + wb * b.color + wc * c.color;
                set_pixel(*bitmap, x >> SUB_BITS, y >> SUB_BITS, pixel_color);
            }
            x += SUB_STEP;
        }
        y += SUB_STEP;
    }
}

point_in_triangle2d :: (using p : v2int, triangle : Triangle) -> bool {
    result : bool;

    a := triangle.a.position;
    b := triangle.b.position;
    c := triangle.c.position;

    AB := b - a;
    BC := c - b;
    CA := a - c;

    AP := p - a;
    BP := p - b;
    CP := p - c;

    s0 := cross(AB, AP);
    s1 := cross(BC, BP);
    s2 := cross(CA, CP);

    all_postive := s0 >= 0 && s1 >= 0 && s2 >= 0;
    all_negtive := s0 <= 0 && s1 <= 0 && s2 <= 0;

    return all_postive || all_negtive;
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
