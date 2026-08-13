// ----------------------------------------------------------------------------: globals
the_window: Window_Type;

width     : s32 = 1280;
height    : s32 = 1280;

image   : Image;        // CPU framebuffer
texture : Simp.Texture; // GPU texture, presentation only
// ----------------------------------------------------------------------------: entry

main :: () {
    print("Hello, Sailor!\n");

    the_window = create_window(width, height, "Software Renderer");
    width, height = Simp.get_render_dimensions(the_window); // HiDPi

    Simp.prepare_window(the_window, 8);
    Simp.set_render_target(the_window, .LEFT_HANDED);

    image = create_image(width, height);
    defer free_image(*image);
    defer Simp.texture_destroy(*texture);

    quit := false;
    while !quit {
        update_window_events();

        // Resize Window
        for get_window_resizes() {
            Simp.update_window(it.window); // Simp ignores windows it doesn't know about.
            if it.window != the_window continue;

            // it.width/it.height are in window units; we want pixels.
            new_width, new_height := Simp.get_render_dimensions(the_window);
            if new_width != width || new_height != height {
                width, height = new_width, new_height;
                resize_image(*image, width, height);
            }
        }

        // Handle Events
        for events_this_frame {
            if it.type == .QUIT {
                quit = true;
            }

            if it.type == .KEYBOARD {
                if !it.key_pressed continue;
                if it.key_code == .ESCAPE {
                    quit = true;
                }
            }
        }

        render();  // CPU: Software renderer
        upload();  // CPU -> GPU
        present(); // GPU: Texture -> Screen

        reset_temporary_storage();
    }
}

// ----------------------------------------------------------------------------: helpers

render :: () {
    clear_image(image, CYAN);
    draw_line(0, 0, image.width-1, image.height-1, image, RED);
}

upload :: () {
    bitmap : Simp.Bitmap;
    bitmap.width  = image.width;
    bitmap.height = image.height;
    bitmap.format = .RGBA8;
    bitmap.stride = image.width * BYTES_PER_PIXEL;
    bitmap.data   = image.pixels;

    // Reuses the existing GPU storage as long as the size/format didn't change.
    Simp.texture_load_from_bitmap(*texture, *bitmap);
}

present :: () {
    // Re-bind every frame so the projection follows the current window size.
    Simp.set_render_target(the_window, .LEFT_HANDED);
    Simp.clear_render_target(0, 0, 0, 1);

    Simp.set_shader_for_images(*texture);

    // .LEFT_HANDED puts y=0 at the top, matching the framebuffer's row order,
    // so the blit needs no vertical flip.
    w := cast(float) image.width;
    h := cast(float) image.height;
    Simp.immediate_quad(0, 0, w, h, .{1, 1, 1, 1});

    Simp.immediate_flush();
    Simp.swap_buffers(the_window);
}

clear_image :: (image: Image, color: Color) {
    for * pixels_as_colors(image) {
        it.* = color;
    }
}

#scope_file

BYTES_PER_PIXEL :: 4; // RGBA8
#assert size_of(Color) == BYTES_PER_PIXEL;

Image :: struct {
    width     : s32;
    height    : s32;
    pixels    : []u8; // RGBA8, row-major, origin at the top-left.
}

create_image :: (width : s32, height : s32) -> Image {
    return Image.{
        width,
        height,
        NewArray(width * height * BYTES_PER_PIXEL, u8)
    };
}

free_image :: (image: *Image) {
    array_free(image.pixels);
    image.* = .{};
}

resize_image :: (image: *Image, width: s32, height: s32) {
    free_image(image);
    image.* = create_image(width, height);
}

// A whole-pixel view of the framebuffer, for when we don't need per-channel access.
pixels_as_colors :: (image: Image) -> []Color {
    result : []Color = ---;
    result.data  = cast(*Color) image.pixels.data;
    result.count = image.width * image.height;
    return result;
}

// x: right, y: down
set_pixel :: (using image: Image, x: int, y: int, color: Color){
   if x < 0 || x >= width return;
   if y < 0 || y >= height return;

   index := (y * width + x) * BYTES_PER_PIXEL;

   pixels[index + 0] = color.r;
   pixels[index + 1] = color.g;
   pixels[index + 2] = color.b;
   pixels[index + 3] = color.a;
}

draw_line :: (x0: int, y0: int, x1: int, y1: int, image: Image, color: Color){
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

#import "Basic";
#import "Math";
#import "Window_Creation";
#import "Input";

Simp :: #import "Simp";

#load "colors.jai";
