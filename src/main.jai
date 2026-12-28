the_window : Window_Type;
saved_window_info: Saved_Window_Info;

window_width  : s32 = 1920;
window_height : s32 = 1080;

bitmap_width  : s32 = 1000;
bitmap_height : s32 = 1000;
bitmap_scale  := 1;

current_time : Apollo_Time;
last\  _time : Apollo_Time;
delta\ _time : float32;

fullscreen := true;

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

bitmap       : Bitmap;
depth_buffer : [] float32;

shader : MyShader;
texture: Texture;
MSAA :: 8;

camera : Camera;
// ----------------------------------------------------------------------------: entry

main :: () {
    // init_debugger();

    #if OS == .WINDOWS {
        Windows :: #import "Windows";
        Windows.SetProcessDPIAware(); // Tell Windows this application knows hidpi stuffs.

        // Windows is very bad at thread-switching by default unless you do this. Sad.
        Windows.timeBeginPeriod(1);
    }

    {

        w := 3840;
        h := 2160;
        x := cast(int, (w - window_width) * 0.5);
        y := cast(int, (h - window_height) * 0.5);
        the_window = create_window(window_width, window_height, "ck: Render", x, y);
        if fullscreen toggle_fullscreen(the_window, true, *saved_window_info);
    }
    // prepare_window(the_window, MSAA);
    set_render_target(the_window);
    window_width, window_height = get_render_dimensions(the_window);

    //
    // Init
    //
    bitmap_alloc(*bitmap, bitmap_width, bitmap_height, .RGBA8);
    depth_buffer = NewArray(bitmap_width * bitmap_height, float);
    clear_pixels(*bitmap);
    last_time = current_time_monotonic();

    init_game();
    init_shader();

    quit := false;
    while !quit {
        current_time = current_time_monotonic();
        delta_time = cast(float) to_float64_seconds(current_time - last_time);
        last_time = current_time;

        set_window_title(the_window, tprint("ck: Render | % FPS", cast(int, 1 / delta_time)));

        // Limit the time step after a pause or a slow frame.
        Clamp(*delta_time, 0, 0.1);
        //
        // Input
        //
        update_window_events();
        for get_window_resizes() {
            update_window(it.window);
            if it.window == the_window {
                window_width  = it.width;
                window_height = it.height;
            }
        }

        for events_this_frame {
            if it.type == .QUIT then quit = true;

            if it.type == .KEYBOARD {
                key := it.key_code;
                if key == {
                    case .ESCAPE; quit = true;
                    case .F11;
                        if it.key_pressed {
                            fullscreen = !fullscreen;
                            toggle_fullscreen(the_window, fullscreen, *saved_window_info);
                        }
                    case .F12; take_a_screenshot();
                    case #char "S";
                        if it.shift_pressed && it.ctrl_pressed && it.key_pressed {
                            take_a_screenshot();
                        }
                    case #char "1"; bitmap_scale = 1;
                    case #char "2"; bitmap_scale = 2;
                }
            }
        }

        //
        // Update
        //
        update_game();

        //
        // Render
        //
        render_game();

        //
        // Present
        //

        present();

        reset_temporary_storage();
        sleep_milliseconds(10);

        // print("\n\n **** Leak Report: ****\n\n");
        // report_memory_leaks();
    }
}

present :: () {
    clear_render_target(0.02, 0.15, 0.15, 1);

    texture_load_from_bitmap(*texture, *bitmap);

    immediate_begin();
    #import "GL";

    glBindTexture(GL_TEXTURE_2D, texture.gl_handle);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);

    set_shader_for_images(*texture);
    {
        size := bitmap_scale * min(bitmap_width, bitmap_height);
        w, h := size;
        x := (window_width - w) * 0.5;
        y := (window_height - h) * 0.5;
        immediate_quad(x, y, x+w, y+h, WHITE);
    }
    immediate_flush();
    swap_buffers(the_window);
}

take_a_screenshot :: () {
    // Save file timemark
    time := current_time_consensus();
    using calendar_time := to_calendar(time);

    month := calendar_time.month_starting_at_0;
    month = clamp(month, 0, 11);

    Clock :: (x: Any) -> FormatInt {
        return formatInt(x, minimum_digits=2);
    }

    time_string := tprint("%-%-%_%-%-%", year, month, day_of_month_starting_at_0+1, Clock(hour), Clock(minute), Clock(second));

    bitmap_save(*bitmap, tprint("screenshots_%.png", time_string));
}

#import "Basic"()(MEMORY_DEBUGGER=false);
#import "Rad_Debugger"()(ENABLED=true);

#import "String";
#import "Math";
#import "Input";
#import "Simp";
#import "Random";

#import "File";
#import "Text_File_Handler";
#import "Window_Creation";

#load "misc.jai";
#load "graphics.jai";
#load "mesh.jai";
#load "parse_utils.jai";
#load "game.jai";
#load "camera.jai";
#load "shader.jai";
