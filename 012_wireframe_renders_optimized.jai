#import "Basic";
#import "Math";
#import "Random";

using ppm :: #import "ppm";
#import,file "colors.jai";

// ----------------------------------------------------------------------------: globals

width, height := 1280, 720;

// we can use magick.exe to scale and convert to png for beauty
// magick result.ppm -scale 400% result.png

// ----------------------------------------------------------------------------: entry

main :: () {
    image := make_image(width, height, BLACK);

    random_seed(69105);
    // count := 1 << 24;
    count := cast(int) 1.0e6;

    t0 := current_time_monotonic(); // Apollo Time

    temp_sum : Apollo_Time;

    for i: 1..count {
        a := Vector2Int.{random_int(width), random_int(height)};
        b := Vector2Int.{random_int(width), random_int(height)};
        color := random_color();
        temp_t0 := current_time_monotonic();
        draw_line(*image, a, b, color);
        temp_t1 := current_time_monotonic();

        temp_sum += temp_t1 - temp_t0;
    }

    t1 := current_time_monotonic();

    ppm.write_p3("test.ppm", *image);

    t2 := current_time_monotonic();

    draw\_seconds := to_float64_seconds(t1 - t0);
    write_seconds := to_float64_seconds(t2 - t1);
    total_seconds := to_float64_seconds(t2 - t0);

    temp_seconds := to_float64_seconds(temp_sum);

    print("Draw time:  % seconds\n", draw_seconds);
    print("Write time: % seconds\n", write_seconds);
    print("Total time: % seconds\n", total_seconds);

    print("Temp results : % seconds\n", temp_seconds);
}

draw_line :: (image: *PPM_Image, a: Vector2Int, b: Vector2Int, color: Vector4) {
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

random_int :: (max : int) -> int {
    return cast(int)(random_get() % cast(u64) max);
}

random_color :: () -> Vector4 {
    return Vector4.{
        random_get_zero_to_one_open(),
        random_get_zero_to_one_open(),
        random_get_zero_to_one_open(),
        255.0,
    };
}
