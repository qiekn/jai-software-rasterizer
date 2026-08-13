#import "Basic";
#import "Math"; // Vector4
#import "stb_image_write";

#load "colors.jai";

width     :: 512;
height    :: 512;
depth     :: 255;
num_chans :: 3;

main :: () {

    image   := create_image(width, height, num_chans);

    for y : 0..width {
        for x : 0..height {
            set_pixel(image, x, y, CYAN);
        }
    }

    draw_line(0, 0, width, height, image, RED);

    stbi_flip_vertically_on_write(1);
    stbi_write_png("test.png", width, height, 3, image.pixels.data, cast(s32)(width * num_chans));
}

#scope_file

Image :: struct {
    width     : int;
    height    : int;
    num_chans : int;
    pixels    : []u8;
}

create_image :: (width : int, height:int, num_chans:int) -> Image {
    pixels :[]u8;
    pixels.count = width * height * num_chans;
    pixels.data  = alloc(size_of(u8) * pixels.count);
    return Image.{width, height, num_chans, pixels};
}

// free_image

// x: right, y: down
set_pixel :: (using image: Image, x: int, y: int, color: Color){
    index: int = y * width * num_chans + x * num_chans;
    index_limit := width * height * num_chans;
    if index < index_limit {
        pixels[index + 0] = color.r;
        pixels[index + 1] = color.g;
        pixels[index + 2] = color.b;
    }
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
    // x := x0;

    for x0..x1 {
        x := it;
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
