//
// CPU renderer: MVP -> clip -> NDC -> screen, with a programmable shader pass.
//

// ----------------------------------------------------------------------------: framebuffer

BYTES_PER_PIXEL :: 4; // RGBA8

#assert size_of(Color) == BYTES_PER_PIXEL;

Image :: struct {
    width  : s32;
    height : s32;
    pixels : [] u8; // RGBA8, row-major, origin at the top-left.
}

create_image :: (width: s32, height: s32) -> Image {
    return Image.{width, height, NewArray(width * height * BYTES_PER_PIXEL, u8)};
}

free_image :: (image: *Image) {
    array_free(image.pixels);
    image.* = .{};
}

resize_image :: (image: *Image, width: s32, height: s32) {
    free_image(image);
    image.* = create_image(width, height);
}

clear_image :: (image: Image, color: Color) {
    for * pixels_as_colors(image) {
        it.* = color;
    }
}

// x: right, y: down
set_pixel :: (using image: Image, x: int, y: int, color: Color) {
    if x < 0 || x >= width  return;
    if y < 0 || y >= height return;

    index := (y * width + x) * BYTES_PER_PIXEL;

    pixels[index + 0] = color.r;
    pixels[index + 1] = color.g;
    pixels[index + 2] = color.b;
    pixels[index + 3] = color.a;
}

// ----------------------------------------------------------------------------: depth

Z_Buffer :: struct {
    width  : s32;
    height : s32;
    depths : [] float; // NDC z in [-1, 1]; -1 is the near plane, so smaller is closer.
}

create_zbuffer :: (width: s32, height: s32) -> Z_Buffer {
    zbuffer := Z_Buffer.{width, height, NewArray(width * height, float)};
    clear_zbuffer(zbuffer);
    return zbuffer;
}

free_zbuffer :: (zbuffer: *Z_Buffer) {
    array_free(zbuffer.depths);
    zbuffer.* = .{};
}

resize_zbuffer :: (zbuffer: *Z_Buffer, width: s32, height: s32) {
    free_zbuffer(zbuffer);
    zbuffer.* = create_zbuffer(width, height);
}

clear_zbuffer :: (zbuffer: Z_Buffer) {
    for * zbuffer.depths {
        it.* = FAR_AWAY;
    }
}

// ----------------------------------------------------------------------------: shader interface

VS_Input :: struct {
    position : Vector3;
    color    := Vector4.{1, 1, 1, 1};
    normal   : Vector3;
    uv       : Vector2;
}

VS_Output :: struct {
    // Homogeneous clip space. The rasterizer owns the perspective divide, because
    // it needs w for perspective-correct interpolation of everything below.
    clip_position  : Vector4;

    // Varyings.
    world_position : Vector3;
    color          : Vector4;
    normal         : Vector3;
    uv             : Vector2;
}

FS_Input :: struct {
    world_position : Vector3;
    color          : Vector4;
    normal         : Vector3;
    uv             : Vector2;
}

Shader :: struct {
    vertex   : (VS_Input) -> VS_Output;
    fragment : (FS_Input) -> Vector4;
}

Render_Target :: struct {
    framebuffer : *Image;
    zbuffer     : *Z_Buffer;
    viewport    : Matrix4;
}

// ----------------------------------------------------------------------------: rasterizer

draw_triangle :: (using target: Render_Target, shader: Shader, a: VS_Input, b: VS_Input, c: VS_Input) {
    va := shader.vertex(a);
    vb := shader.vertex(b);
    vc := shader.vertex(c);

    // Anything at or behind the eye has w <= 0, which makes the perspective
    // divide meaningless. Dropping the whole triangle is crude but safe.
    // @TODO near-plane clipping: split the triangle instead of discarding it.
    if va.clip_position.w <= 0 return;
    if vb.clip_position.w <= 0 return;
    if vc.clip_position.w <= 0 return;

    pa := clip_to_screen(va.clip_position, viewport);
    pb := clip_to_screen(vb.clip_position, viewport);
    pc := clip_to_screen(vc.clip_position, viewport);

    total_area := signed_area(pa, pb, pc);
    if total_area == 0 return; // Degenerate: the three vertices are collinear.

    // Screen-space interpolation of a varying is only correct once it has been
    // divided by w, so keep 1/w per vertex and undo it per pixel.
    inv_wa := 1.0 / va.clip_position.w;
    inv_wb := 1.0 / vb.clip_position.w;
    inv_wc := 1.0 / vc.clip_position.w;

    aabb := get_aabb(pa, pb, pc, framebuffer.width, framebuffer.height);

    for y: aabb.y_min .. aabb.y_max {
        for x: aabb.x_min .. aabb.x_max {
            p := Vector3.{cast(float) x + 0.5, cast(float) y + 0.5, 0.0};

            // Dividing by total_area normalizes away the winding order, so a
            // negative weight always means "p is outside the triangle".
            alpha := signed_area(p, pb, pc) / total_area;
            beta  := signed_area(p, pc, pa) / total_area;
            gamma := signed_area(p, pa, pb) / total_area;

            if alpha < 0 || beta < 0 || gamma < 0 continue;

            // NDC z is already divided by w, so it interpolates linearly in
            // screen space -- no perspective correction needed for depth.
            z := alpha * pa.z + beta * pb.z + gamma * pc.z;

            depth := *zbuffer.depths[y * zbuffer.width + x];
            if z >= depth.* continue; // Depth-test before shading: never shade a hidden pixel.
            depth.* = z;

            // Perspective-correct weights for the varyings. inv_w cannot be zero:
            // every w is > 0 (checked above) and the three weights are
            // non-negative and sum to 1, so inv_w >= min(inv_wa, inv_wb, inv_wc).
            inv_w := alpha * inv_wa + beta * inv_wb + gamma * inv_wc;

            ka := alpha * inv_wa / inv_w;
            kb := beta  * inv_wb / inv_w;
            kc := gamma * inv_wc / inv_w;

            fs : FS_Input = ---;
            fs.world_position = ka * va.world_position + kb * vb.world_position + kc * vc.world_position;
            fs.color          = ka * va.color          + kb * vb.color          + kc * vc.color;
            fs.normal         = ka * va.normal         + kb * vb.normal         + kc * vc.normal;
            fs.uv             = ka * va.uv             + kb * vb.uv             + kc * vc.uv;

            set_pixel(framebuffer, x, y, to_color(shader.fragment(fs)));
        }
    }
}

draw_line :: (x0: int, y0: int, x1: int, y1: int, image: Image, color: Color) {
    steep: bool = false;
    if abs(x0 - x1) < abs(y0 - y1) {
        swap(*x0, *y0);
        swap(*x1, *y1);
        steep = true;
    }

    if x0 > x1 {
        swap(*x0, *x1);
        swap(*y0, *y1);
    }

    dx := x1 - x0;
    dy := y1 - y0;
    derror2 := abs(dy) * 2;
    error2 := 0;
    y := y0;

    for x: x0..x1 {
        if steep {
            set_pixel(image, y, x, color);

        } else {
            set_pixel(image, x, y, color);
        }

        error2 += derror2;
        if error2 > dx {
            y += ifx y1 > y0 then 1 else -1;
            error2 -= dx * 2;
        }
    }
}

// ----------------------------------------------------------------------------: matrices

degrees_to_radians :: (degrees: float) -> float {
    return degrees * PI / 180.0;
}

rotate_y :: (degrees: float) -> Matrix4 {
    angle := degrees_to_radians(degrees);
    c := cos(angle);
    s := sin(angle);

    return Matrix4.{
         c, 0, s, 0,
         0, 1, 0, 0,
        -s, 0, c, 0,
         0, 0, 0, 1,
    };
}

// eye:    camera position
// center: what the camera looks at
// up:     without it the camera could roll to any angle
lookat :: (eye: Vector3, center: Vector3, up: Vector3) -> Matrix4 {
    z := normalize(eye - center); // camera backward
    x := normalize(cross(up, z)); // camera right
    y := cross(z, x);             // camera up

    return Matrix4.{
        x.x, x.y, x.z, -dot(x, eye),
        y.x, y.y, y.z, -dot(y, eye),
        z.x, z.y, z.z, -dot(z, eye),
        0,   0,   0,    1
    };
}

// fov is the vertical field of view, in radians.
make_perspective :: (fov: float, aspect: float, z_near: float, z_far: float) -> Matrix4 {
    f := 1.0 / tan(fov * 0.5);
    return Matrix4.{
        _11 = f / aspect,
        _22 = f,
        _33 = -(z_far + z_near) / (z_far - z_near),
        _34 = -(2.0 * z_far * z_near) / (z_far - z_near),
        _43 = -1,
    };
}

// NDC (x, y in [-1, 1], y up) -> pixels (y down, row 0 at the top).
// The negative y scale is the flip; everything else is the usual half-extent map.
make_viewport :: (x: float, y: float, width: s32, height: s32) -> Matrix4 {
    w := cast(float) width;
    h := cast(float) height;

    return Matrix4.{
        w / 2.0,  0,       0, x + w / 2.0,
        0,       -h / 2.0, 0, y + h / 2.0,
        0,        0,       1, 0,
        0,        0,       0, 1,
    };
}

#scope_file

// Nothing is ever closer than this, so it doubles as the depth-buffer clear value.
FAR_AWAY :: 1.0e30;

AABB :: struct {
    x_min, x_max : int;
    y_min, y_max : int;
}

// A whole-pixel view of the framebuffer, for when we don't need per-channel access.
pixels_as_colors :: (image: Image) -> [] Color {
    result : [] Color = ---;
    result.data  = cast(*Color) image.pixels.data;
    result.count = image.width * image.height;
    return result;
}

clip_to_screen :: (clip: Vector4, viewport: Matrix4) -> Vector3 {
    inv_w := 1.0 / clip.w;
    ndc   := Vector4.{clip.x * inv_w, clip.y * inv_w, clip.z * inv_w, 1.0};
    return (viewport * ndc).xyz;
}

// Clipped to the framebuffer, so we never iterate over off-screen pixels.
get_aabb :: (a: Vector3, b: Vector3, c: Vector3, width: s32, height: s32) -> AABB {
    x_min := max(cast(int) floor(min(a.x, b.x, c.x)), 0);
    y_min := max(cast(int) floor(min(a.y, b.y, c.y)), 0);
    x_max := min(cast(int) ceil (max(a.x, b.x, c.x)), cast(int) width  - 1);
    y_max := min(cast(int) ceil (max(a.y, b.y, c.y)), cast(int) height - 1);

    return .{x_min, x_max, y_min, y_max};
}

// AB x AC. draw_triangle only looks at ratios of these, so the 0.5 cancels out,
// but it costs nothing and keeps this the actual signed area.
signed_area :: (a: Vector3, b: Vector3, c: Vector3) -> float {
    ab_x := b.x - a.x;
    ab_y := b.y - a.y;

    ac_x := c.x - a.x;
    ac_y := c.y - a.y;

    return 0.5 * (ab_x * ac_y - ab_y * ac_x);
}

#load "colors.jai";
