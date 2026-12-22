// Text

default_font : *Dynamic_Font;
button\_font : *Dynamic_Font;

init_my_fonts :: () {
    FONT_FOLDER :: "run_tree/data/fonts";

    pixel_height := window_height / 24;
    default_font = load_font(FONT_FOLDER, "NotoSans-Regular.ttf", pixel_height);
    assert(default_font != null);

    pixel_height /= 2;
    button_font = load_font(FONT_FOLDER, "NotoSans-Regular.ttf", pixel_height);
    assert(button_font != null);
}

draw_text :: (x: $X, y: $Y, text: string, color := WHITE, font: *Dynamic_Font = null) #modify {
    // Yes, we can do this.
    // But maybe it's not worth. It won't helps us much, but increase complexity.
    // I do this because I learned this new feature of Jai. So currently I use it just for practice.
    ModifyRequire(X, .INTEGER, .FLOAT);
    ModifyRequire(Y, .INTEGER, .FLOAT);

    X, Y = int;
    return true;
} {
    if !font then font = default_font;

    set_shader_for_text();
    prepare_text(font, text);

    draw_prepared_text(font, x, y, color);
}

// BASIC
draw_line :: (image: *Frame_Buffer, a: v2int, b: v2int, color: Vector4) {
    // If the line is steep, we transpose the image.
    steep := abs(a.x - b.x) < abs(a.y - b.y);
    if steep {
        swap(*a.x, *a.y);
        swap(*b.x, *b.y);
    }

    // Make sure a→b is left→right
    if a.x > b.x then swap(*a, *b);

    y := a.y;
    ierror : int;
    for x: a.x .. b.x {
        if steep
        then set_pixel(image, y, x, color);
        else set_pixel(image, x, y, color);

        ierror = ierror + 2 * abs(b.y - a.y);

        if ierror > b.x - a.x {
            y += ifx b.y > a.y then 1 else -1;
            ierror = ierror - 2 * (b.x - a.x);
        }
    }
}

Triangle :: struct {
    ax, ay : int;
    bx, by : int;
    cx, cy : int;

    #overlay (ax) p0 : v2int;
    #overlay (bx) p1 : v2int;
    #overlay (cx) p2 : v2int;
}

make_triangle :: (p0: v2int, p1: v2int, p2: v2int) -> Triangle {
    result : Triangle = ---;
    result.p0 = p0;
    result.p1 = p1;
    result.p2 = p2;
    return result;
}

draw_triangle :: (image : *Frame_Buffer, using triangle: Triangle, color := RED) {
    aabb := get_aabb(triangle);
    for y: aabb.y_min .. aabb.y_max {
        for x: aabb.x_min .. aabb.x_max {
            if point_inside_triangle(x, y, triangle) {
                set_pixel(image, x, y, color);
            }
        }
    }
}

draw_triangle :: (image: *Frame_Buffer, using triangle: Triangle, c0: v4, c1: v4, c2: v4) {
    area := cross_sign(ax, ay, bx, by, cx, cy);
    if area == 0 return;
    inv_area := 1.0 / cast(float) area;

    aabb := get_aabb(triangle);
    aabb.x_min = max(aabb.x_min, 0);
    aabb.y_min = max(aabb.y_min, 0);
    aabb.x_max = min(aabb.x_max, cast(int) image.width - 1);
    aabb.y_max = min(aabb.y_max, cast(int) image.height - 1);
    if aabb.x_min > aabb.x_max || aabb.y_min > aabb.y_max return;

    for y: aabb.y_min .. aabb.y_max {
        for x: aabb.x_min .. aabb.x_max {
            // Barycentric weights interpolate the three vertex colors.
            w0 := cast(float) cross_sign(bx, by, cx, cy, x, y) * inv_area;
            w1 := cast(float) cross_sign(cx, cy, ax, ay, x, y) * inv_area;
            w2 := cast(float) cross_sign(ax, ay, bx, by, x, y) * inv_area;
            if w0 >= 0 && w1 >= 0 && w2 >= 0 {
                set_pixel(image, x, y, c0 * w0 + c1 * w1 + c2 * w2);
            }
        }
    }
}

// @TODO

// depth buffer

#scope_file

AABB :: struct {
    x_min: int;
    x_max: int;
    y_min: int;
    y_max: int;
}

get_aabb :: (using triangle : Triangle) -> AABB {
    x_min := min(ax, bx, cx);
    x_max := max(ax, bx, cx);
    y_min := min(ay, by, cy);
    y_max := max(ay, by, cy);

    return {x_min, x_max, y_min, y_max};
}

point_inside_triangle :: (x: int, y: int, using triangle: Triangle) -> bool {
    s0 := cross_sign(ax, ay, bx, by, x, y);
    s1 := cross_sign(bx, by, cx, cy, x, y);
    s2 := cross_sign(cx, cy, ax, ay, x, y);

    has_negative := s0 < 0 || s1 < 0 || s2 < 0;
    has_positive := s0 > 0 || s1 > 0 || s2 > 0;

    return !(has_negative && has_positive);
}

// In 2D, all points lie on the same plane (screen space).
// All cross product has the same Z direction (PA x AB):
cross_sign :: (ax: int, ay: int, bx: int, by: int, px: int, py: int) -> int {
    // | ax-px  bx-ax |
    // | ay-py  by-ay |
    cross := (ax-px) * (by-ay) - (ay-py) * (bx - ax);

    // if cross > 0 return 1;
    // if cross < 0 return -1;
    // return 0;

    // We just use the sign, so just return
    return cross;
}
