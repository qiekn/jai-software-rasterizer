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

Triangle :: struct {
    ax, ay : int;
    bx, by : int;
    cx, cy : int;

    #overlay (ax) a : v2int;
    #overlay (bx) b : v2int;
    #overlay (cx) c : v2int;

    a_inverse_w : float;
    b_inverse_w : float;
    c_inverse_w : float;

    a_color : v4;
    b_color : v4;
    c_color : v4;
}

make_triangle :: (a: v2int, b: v2int, c: v2int) -> Triangle {
    triangle : Triangle = ---;
    triangle.a = a;
    triangle.b = b;
    triangle.c = c;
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

    x_min = (x_min + SUB_MASK) &~ SUB_MASK;
    y_min = (y_min + SUB_MASK) &~ SUB_MASK;

    y := y_min;
    while y < y_max {
        x := x_min;
        while x < x_max {
            p := v2int.{x + SUB_HALF, y + SUB_HALF};
            if point_in_triangle2d(p, triangle) {
                // Fragment shader
                pixel_color : v4;

                pab\ _area := cross(a-p, b-p) * 0.5;
                pbc\ _area := cross(b-p, c-p) * 0.5;
                pca\ _area := cross(c-p, a-p) * 0.5;
                total_area := cross(b-a, c-a) * 0.5;

                alpha := pbc_area / total_area;
                beta  := pca_area / total_area;
                gamma := pab_area / total_area;

                w := 1.0 / (alpha * a_inverse_w + beta * b_inverse_w + gamma * c_inverse_w);

                pixel_color = w * (alpha * a_color * a_inverse_w +
                                    beta * b_color * b_inverse_w +
                                   gamma * c_color * c_inverse_w);

                set_pixel(*bitmap, x >> SUB_BITS, y >> SUB_BITS, pixel_color);
            }
            x += SUB_STEP;
        }
        y += SUB_STEP;
    }
}

point_in_triangle2d :: (using p : v2int, using triangle : Triangle) -> bool {
    result : bool;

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
