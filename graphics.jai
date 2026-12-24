set_pixel :: (using bitmap: *Bitmap, x: int, y: int, color: v4) {
    if x < 0 || x >= width  return;
    if y < 0 || y >= height return;

    bpp := get_image_bytes_per_texel(format);
    index := (x + width * (height - 1 - y)) * bpp;

    assert(bitmap.format == .RGBA8);
    r := cast(u8, color.x * 255.999); // raddbg_pin(text(r))
    g := cast(u8, color.y * 255.999); // raddbg_pin(text(g))
    b := cast(u8, color.z * 255.999); // raddbg_pin(text(b))
    a := cast(u8, color.w * 255.999); // raddbg_pin(text(a))

    data[index]   = r;
    data[index+1] = g;
    data[index+2] = b;
    data[index+3] = a;
}

clear_pixels :: (using bitmap: *Bitmap, color := v4.{0.05, 0.05, 0.05, 1}) {
    for y: 0..height-1 {
        for x : 0..width-1 {
            set_pixel(bitmap, x, y, color);
        }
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
}

make_triangle :: (a: v2int, b: v2int, c: v2int) -> Triangle {
    triangle : Triangle;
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

draw_triangle :: (triangle : Triangle, color : v4) {
    if cross_sign(triangle.b - triangle.a, triangle.c - triangle.a) == 0 return;

    using aabb := get_aabb(triangle);

    x_min = max(x_min, 0);
    y_min = max(y_min, 0);
    x_max = min(x_max, bitmap_width * SUB_STEP);
    y_max = min(y_max, bitmap_height * SUB_STEP);

    x_min = (x_min + SUB_MASK) &~ SUB_MASK;
    y_min = (y_min + SUB_MASK) &~ SUB_MASK;

    y := y_min;
    while y < y_max {
        x := x_min;
        while x < x_max {
            if point_in_triangle2d({x, y}, triangle) {
                set_pixel(*bitmap, x >> SUB_BITS, y >> SUB_BITS, color);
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

    s0 := cross_sign(AB, AP);
    s1 := cross_sign(BC, BP);
    s2 := cross_sign(CA, CP);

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
    return aabb;
}

//  ax   bx
//  ay   by
cross_sign :: (a : v2int, b : v2int) -> int {
    return a.x * b.y - b.x * a.y;
}
