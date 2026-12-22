#import "Basic";
#import "Rad_Debugger"()(DEBUG);

#import "String";
#import "Math";
#import "Input";
#import "Simp";

#import "File";

#load "misc.jai";
#load "graphics.jai";

DEBUG :: true;

#import "Window_Creation";

the_window : Window_Type;

window_width  : s32 = 1920;
window_height : s32 = 1080;

bitmap_width  : s32 = 512;
bitmap_height : s32 = 512;

init_debugger :: () {
    rad_mode := qiekn_is_attached();

    qiekn_thread_name("Jai is cool!");
    qiekn_thread_color(0.23, 0.93, 0.34, 1);

    if rad_mode {
        print("RAD_Debugger is attached!\n");
    } else {
        print("Running without the RAD_Debugger, why even bother bro.\n");
    }

    qiekn_log("Hello Mr Debugger!");
}

// ----------------------------------------------------------------------------: global data

bitmap: Bitmap;
texture: Texture;
MSAA :: 8;

// ----------------------------------------------------------------------------: entry

main :: () {
    // init_debugger();

    #if OS == .WINDOWS {
        Windows :: #import "Windows";
        Windows.SetProcessDPIAware(); // Tell Windows this application knows hidpi stuffs.

        // Windows is very bad at thread-switching by default unless you do this. Sad.
        Windows.timeBeginPeriod(1);
    }

    // @HACK

    {
        w := 3840;
        h := 2160;
        x:= cast(int, (w - window_width) * 0.5);
        y:= cast(int, (h - window_height) * 0.3);
        the_window = create_window(window_width, window_height, "ck: Render", x, y);
    }
    // prepare_window(the_window, MSAA);
    set_render_target(the_window);

    //
    // Init
    //
    bitmap_alloc(*bitmap, bitmap_width, bitmap_height, .RGBA8);
    clear_pixels(*bitmap);

    quit := false;
    while !quit {
        //
        // Input
        //
        update_window_events();
        for get_window_resizes() {
            update_window(it.window);
        }

        for events_this_frame {
            if it.type == .QUIT then quit = true;

            if it.type == .KEYBOARD {
                key := it.key_code;
                if key == {
                    case .ESCAPE; quit = true;
                }
            }
        }

        //
        // Update
        //

        //
        // Render
        //

        render();

        //
        // Present
        //

        present();
    }
}

render :: () {
    a := v2int.{0,0};
    b := v2int.{500, 0};
    c := v2int.{250, 2};
    triangle := make_triangle(a, b, c);
    draw_triangle(triangle, v4.{0,1,0,1});
}

present :: () {
    clear_render_target(0,1,1,1);

    texture_load_from_bitmap(*texture, *bitmap);

    immediate_begin();
    set_shader_for_images(*texture);
    {
        size := min(bitmap_width, bitmap_height);
        w, h := size;
        x := (window_width - w) * 0.5;
        y := (window_height - h) * 0.5;
        immediate_quad(x, y, x+w, y+h, WHITE);
    }
    immediate_flush();
    swap_buffers(the_window);
}

