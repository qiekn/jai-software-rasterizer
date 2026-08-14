//
// Texture loading and sampling.
//
// stb_image does the decoding.
//

Texture :: struct {
    width  : s32;
    height : s32;
    pixels : [] Color; // RGBA8, row-major, origin at the top-left.
}

MISSING_TEXTURE_COLOR :: Vector4.{1, 0, 1, 1}; // Magenta

load_texture :: (filename: string) -> Texture, bool {
    texture : Texture;

    width, height, channels_in_file : s32;

    // Ask for 4 channels so the result always matches Color's RGBA8 layout,
    // whatever the file happens to store.
    data := stbi_load(temp_c_string(filename), *width, *height, *channels_in_file, 4);
    if !data {
        log_error("Could not load texture %: %\n", filename, to_string(stbi_failure_reason()));
        return texture, false;
    }
    defer stbi_image_free(data);

    count  := cast(int) width * cast(int) height;
    pixels := NewArray(count, Color);
    memcpy(pixels.data, data, count * size_of(Color));

    texture.width  = width;
    texture.height = height;
    texture.pixels = pixels;

    print("Loaded %: %x%, % channels in file\n", filename, width, height, channels_in_file);
    return texture, true;
}

free_texture :: (texture: *Texture) {
    array_free(texture.pixels);
    texture.* = .{};
}

// Nearest-neighbour sample, with wrapping.
//
// OBJ texture coordinates put (0, 0) at the BOTTOM-left of the image, while our
// texel rows run top-down, so v is flipped here.
//
// @TODO bilinear filtering, and mipmaps for the minification case.
sample :: (using texture: Texture, uv: Vector2) -> Vector4 {
    if !pixels.count  return MISSING_TEXTURE_COLOR;

    x := cast(int)(wrap_01(uv.x) * width);
    y := cast(int)((1.0 - wrap_01(uv.y)) * height);

    // wrap_01 is half-open [0, 1), but the multiply can still land on the texel
    // count, so clamp rather than trust it.
    x = clamp(x, 0, cast(int) width  - 1);
    y = clamp(y, 0, cast(int) height - 1);

    return to_vector4(pixels[y * width + x]);
}

#scope_file

// Fold a texture coordinate into [0, 1) so uvs outside the unit square repeat.
wrap_01 :: (t: float) -> float {
    return t - floor(t);
}
