#import "Basic";
#import "File"; // write_entire_file

width  :: 256;
height :: 256;

main :: () {
    builder : String_Builder;
    print_to_builder(*builder, "P3\n");
    print_to_builder(*builder, "% %\n", width, height);
    print_to_builder(*builder, "255\n");

    {
        for y: 0..height - 1 {
            for x : 0..width - 1 {
                r := cast(int)(x * 255.999 / (width  - 1));
                g := cast(int)(y * 255.999 / (height - 1));
                b := 0;

                print_to_builder(*builder, "% % %\n", r, g, b);
            }
        }
    }

    write_entire_file("result.ppm", *builder);
    print("Done!\n");
}
