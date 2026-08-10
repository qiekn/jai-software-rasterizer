the_window: Window_Type;
window_width  : s32 = 1920;
window_height : s32 = 1080;

image_cup: Checkno.Texture;

screenshot_index := 0;

main :: () {
    print("Hello, Sailor!\n"); // We already disable the console, so you can't see this.

    #if OS == .WINDOWS {
        Windows :: #import "Windows";
        Windows.SetProcessDPIAware();

        // Windows is very bad at thread-switching by default unless you do this. Sad.
        Windows.timeBeginPeriod(1);
    }

    base_dir = "./assets";

    WANTED_MSAA :: 8;
    // On Linux, we need to pass the MSAA value to create_window
    the_window = create_window(window_width, window_height, "ck: yet another playground", wanted_msaa = WANTED_MSAA);


    // On other operating systems, the MSAA value needs to be passed to *_create_context, so we
    // need to have an extra step here if you want MSAA.
    msaa := Checkno.prepare_window(the_window, wanted_msaa = WANTED_MSAA);
    log("Wanted MSAA: %\nChosen MSAA: %", WANTED_MSAA, msaa);

    // Actual render size in pixels can be different from the window dimensions we specified above (for example on high-resolution displays on macOS/iOS).
    window_width, window_height = Checkno.get_render_dimensions(the_window);

    Checkno.set_render_target(the_window, .LEFT_HANDED);

    success := Checkno.texture_load_from_file(*image_cup, tprint("%/image_cup.jpg", base_dir));
    assert(success);

    my_init_fonts();

    quit := false;
    want_screenshot := false;
    while !quit {
        Input.update_window_events();

        for Input.get_window_resizes() {
            Checkno.update_window(it.window);  // Checkno will do nothing if it doesn't care about this window.

            if it.window == the_window {
                should_reinit := (it.width != window_width) || (it.height != window_height);

                window_width  = it.width;
                window_height = it.height;

                if should_reinit my_init_fonts();  // Resize the font for the new window size.
            }
        }

        for Input.events_this_frame {
            if it.type == .QUIT then quit = true;

            if it.type == {
              case .TOUCH;
                if it.touch_type == .PRESSED { // Touch screen to take a screenshot
                    want_screenshot = true;
                }

              case .KEYBOARD;
                if it.key_pressed && it.key_code == .ESCAPE {
                    quit = true;
                }

                if it.key_pressed && it.key_code == #char " " {  // Press spacebar to take a screenshot.
                    want_screenshot = true;
                }

                // :AndroidLifeCycle :AndroidWindowSurfaceRecreation
              case .WINDOW;
                if it.window_event_type == {
                  case .MOVED_TO_BACKGROUND;
                    Checkno.disable_window(it.window);
                    the_window = WT.INVALID_WINDOW;

                  case .MOVED_TO_FOREGROUND;
                    Checkno.enable_window(it.window);
                    the_window = it.window;
                }
            }
        }

        draw_one_frame();

        if want_screenshot {
            screenshot_index += 1;

            // The Checkno API for screenshots makes allowance for screenshots to occur
            // asynchronously. You call pixel_read_begin to start taking the screenshot,
            // and pixel_read_end to finish it and return the resulting bitmap (if it's
            // not ready yet, pixel_read_end will block until it is). If you want to know
            // whether the screenshot is done, you can call pixel_read_is_done().
            // Not all graphics APIs give us a way to do this asynchronously (for example,
            // OpenGL does not seem to), so you aren't guaranteed that this will be smooth,
            // but the API at least *provides a way* for it to be smooth if the backend permits.

            // Because this is a simple example, we just call _end immediately after _begin
            // to show the minimal code required to take a screenshot. To be asynchronous,
            // you would issue the read on one frame, then check whether it's done on each
            // subsequent frame, or else launch a thread to do this.
            async_read := Checkno.pixel_read_begin(null, .RGBA8);
            bitmap     := Checkno.pixel_read_end(async_read);

            filename := tprint("screenshot%.png\0", screenshot_index);

            #import "stb_image_write";
            stbi_write_png(filename.data, bitmap.width, bitmap.height, 4, bitmap.data.data, xx (bitmap.width * Checkno.get_image_bytes_per_texel(bitmap.format)));  // Hardcoded to 4 channels because we know we requested .BGRA8 above.

            want_screenshot = false;

            Checkno.deinit(*bitmap);
        }

        sleep_milliseconds(10);
        reset_temporary_storage();
    }
}

draw_one_frame :: () {
    Checkno.clear_render_target(.15, .08, .08, 1);

    Checkno.set_shader_for_color();

    time := seconds_since_init();

    // This is our own code to set up a rotating square:
    {
        b := cast(float)window_height / 10;
        p: Vector2;
        p.x = cast(float)(window_width  / 2);
        p.y = cast(float)(window_height / 2);

        theta := cast(float) fmod_cycling(time, TAU);

        ct := cos(theta);
        st := sin(theta);

        w := Vector2.{b*ct, b*st};
        h := Vector2.{b*st, -b*ct};

        p0 := p - w - h;
        p1 := p + w - h;
        p2 := p + w + h;
        p3 := p - w + h;

        a :: 1.0;
        c0 := Vector4.{1, 0, 0, a};
        c1 := Vector4.{0, 1, 0, a};
        c2 := Vector4.{0, 0, 1, a};
        c3 := Vector4.{1, 1, 1, a};

        Checkno.immediate_quad(p0, p1, p2, p3, c0, c1, c2, c3);
    }

    // Draw some text.
    {
        // Do a bunch of wacky math to figure out the text color.
        theta := cast(float) fmod_cycling(time*3, TAU);

        color: Vector4;
        color.x = cos(theta)*.5+.5;
        Clamp(*color.x, 0, 1);
        color.y = 1;
        color.z = sin(theta)*-.5+.5;
        Clamp(*color.z, 0, 1);
        color.w = 1;

        // Now, to draw the text:
        text := "Checkno!";

        // We could just call Checkno.draw_text to draw text! But we want to know the width
        // so that we can center the text, and to find the width, we have to do all the
        // text layout. So it makes sense just to draw the prepared text after that,
        // so there's a special routine, "draw_prepared_text", that draws the thing
        // you just prepared and got the width of.

        text_width := Checkno.prepare_text(my_font, text);

        text_x := (window_width - text_width) / 2;
        text_y := window_height/2 + my_font.character_height/4;

        Checkno.draw_prepared_text(my_font, text_x, text_y, color);
    }


    if image_cup.width && image_cup.height {
        // Draw the texture test, to make sure
        // it comes out right-side-up.

        Checkno.set_shader_for_images(*image_cup);
        Checkno.immediate_begin();

        w := window_height/8.0;
        y0 := cast(float) window_height;

        Checkno.immediate_quad(.{0, y0-w}, .{w, y0-w}, .{w, y0}, .{0, y0});
    }

    Checkno.immediate_flush();
    Checkno.swap_buffers(the_window);
}

my_init_fonts :: () {
    // So that we can load our font, set to path of running executable.
    // @Incomplete: Pack a default font into Checkno.

    pixel_height := window_height / 24;

    // @Cleanup: Don't have path + name be separate.
    my_font = Checkno.get_font_at_size(base_dir, "OpenSans-BoldItalic.ttf", pixel_height);
    assert(my_font != null);
}

base_dir: string;

my_font: *Checkno.Dynamic_Font;

Checkno :: #import "Checkno";
Input   :: #import "Input";

#import "Window_Creation";

#import "Basic";
#import "Math";
#import "System";  // For get_path_of_running_executable. @Cleanup.
#import "String";  // For path_strip_filename. @Cleanup.

#run {
    #if OS == .WINDOWS {
        WR :: #import "Windows_Resources";
        WR.disable_runtime_console();
    }
}

// #run main();
