Color :: struct {
    r, g, b, a: u8;

    a = 255;
}

BYTES_PER_PIXEL :: size_of(Color); // RGBA8

Frame_Buffer :: struct {
    width  : s32;
    height : s32;
    pixels : [] u8; // RGBA8, row-major, top row first.
}

init_framebuffer :: (image: *Frame_Buffer, width: s32, height: s32) {
    image.width  = width;
    image.height = height;
    image.pixels = NewArray(width * height * BYTES_PER_PIXEL, u8);
}

create_framebuffer :: (width: s32, height: s32) -> Frame_Buffer {
    return {width, height, NewArray(width * height * BYTES_PER_PIXEL, u8)};
}

free_framebuffer :: (image: *Frame_Buffer) {
    array_free(image.pixels);
    image.* = {};
}

resize_framebuffer :: (image: *Frame_Buffer, width: s32, height: s32) {
    free_framebuffer(image);
    image.* = create_framebuffer(width, height);
}

clear_framebuffer :: (image: Frame_Buffer, color: Color) {
    for * pixels_as_colors(image) {
        it.* = color;
    }
}

pixels_as_colors :: (using image: Frame_Buffer) -> [] Color {
    result : [] Color = ---;
    result.data  = cast(*Color) pixels.data;
    result.count = width * height;
    return result;
}

// Right-handed coordinates: x right, y up; (0, 0) is the bottom-left pixel.
set_pixel :: (using image: Frame_Buffer, x: int, y: int, color: $C)
#modify {
    return C == Color || C == Vector4;
} {
    assert(x >= 0 && x < width, "x is %, not in [%, %)", x, 0, width);
    assert(y >= 0 && y < height, "y is %, not in [%, %)", y, 0, height);

    to_u8 :: (v: float) -> u8 {
        if v <= 0 return 0;
        if v >= 1 return 255;
        return cast(u8, v * 255.999);
    }

    result: Color;
    #if C == Color {
        result = color;
    } else {
        result = {
            to_u8(color.x),
            to_u8(color.y),
            to_u8(color.z),
            to_u8(color.w)
        };
    }

    // Convert the right-handed y coordinate to the stored row.
    index := ((height - 1 - y) * width + x) * BYTES_PER_PIXEL;

    pixels[index + 0] = result.r;
    pixels[index + 1] = result.g;
    pixels[index + 2] = result.b;
    pixels[index + 3] = result.a;
}
