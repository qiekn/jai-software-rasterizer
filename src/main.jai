the_window : Window_Type;
saved_window_info: Saved_Window_Info;

window_width  : s32 = 1920;
window_height : s32 = 1080;

bitmap_width  : s32 = 1000;
bitmap_height : s32 = 1000;
bitmap_scale  : float = 0.5;
resting_scale : float;

we_should_render_next_frame := true;

current_time : Apollo_Time;
last\  _time : Apollo_Time;
delta\ _time : float32;
render_time_ms : int;

fullscreen := true;

// ----------------------------------------------------------------------------: global data

bitmap       : Bitmap;
depth_buffer : [] float32;

shader : MyShader;
texture: Texture;
MSAA :: 8;

camera : Camera;
camera_moved : bool;

// ----------------------------------------------------------------------------: entry

main :: () {

    #if OS == .WINDOWS {
        Windows :: #import "Windows";
        Windows.SetProcessDPIAware(); // Tell Windows this application knows hidpi stuffs.

        // Windows is very bad at thread-switching by default unless you do this. Sad.
        Windows.timeBeginPeriod(1);

        init_debugger();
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
    last_time = current_time_monotonic();

    resting_scale = bitmap_scale;
    bitmap_width, bitmap_height = cast(s32, min(window_width, window_height) * bitmap_scale);
    bitmap_alloc(*bitmap, bitmap_width, bitmap_height, .RGBA8);
    depth_buffer = NewArray(bitmap_width * bitmap_height, float);

    init_my_fonts();
    init_game();
    init_shader();

    quit := false;
    while !quit {
        current_time = current_time_monotonic();
        delta_time = cast(float) to_float64_seconds(current_time - last_time);
        last_time = current_time;

        fps := cast(int, 1 / delta_time);
        if fps > 155 then fps = 160; // I don't want a flashing fps number;
        set_window_title(the_window, tprint("ck: Render | % FPS", fps));

        // Limit the time step after a pause or a slow frame.
        Clamp(*delta_time, 0, 0.1);

        // Handle window resizes
        update_window_events();
        for get_window_resizes() {
            update_window(it.window);
            if it.window == the_window {
                should_reinit := (it.width != window_width) || (it.height != window_height);

                window_width  = it.width;
                window_height = it.height;

                if should_reinit {
                    init_my_fonts();
                    we_should_render_next_frame = true;
                }
            }
        }

        //
        // Input
        //
        for events_this_frame {
            if it.type == .QUIT then quit = true;

            if it.type == .KEYBOARD && it.key_pressed {
                key := it.key_code;
                if key == {
                    case .ESCAPE; quit = true;
                    case .F11;
                        fullscreen = !fullscreen;
                        toggle_fullscreen(the_window, fullscreen, *saved_window_info);
                    case .F12; take_a_screenshot();
                    case #char "S";
                        if it.shift_pressed && it.ctrl_pressed {
                            take_a_screenshot();
                        }
                    case #char "1"; resting_scale = 1;
                    case #char "["; #through;
                    case #char "-"; resting_scale = resting_scale * 0.5;
                    case #char "]"; #through;
                    case #char "+"; resting_scale = resting_scale * 2.0;
                }
            }
        }

        //
        // Update
        //
        update_game();

        // We want buttery-smooth camera movement.
        Clamp(*resting_scale, 0.125, 1.0);
        scale : float;
        if camera_moved {
            scale = 0.125;
            we_should_render_next_frame = true;
        } else {
            scale = resting_scale;
        }
        handle_bitmap_resize(scale);

        //
        // Render
        //

        clear_render_target(0.02, 0.15, 0.15, 1);

        // We use this state for draw_text
        render_state := we_should_render_next_frame;

        if we_should_render_next_frame {
            start_render_timer := current_time_monotonic();
            render_game();
            end_\ render_timer := current_time_monotonic();
            render_time_ms = to_milliseconds(end_render_timer - start_render_timer);

            texture_load_from_bitmap(*texture, *bitmap);
            we_should_render_next_frame = false;
        }

        // Overlay text on the game scene.
        text_offset := default_font.character_height * 1.6;
        draw_text(50, 100 + text_offset * 3, tprint("render time: % ms", render_time_ms));
        draw_text(50, 100 + text_offset * 2, tprint("render state: %", ifx render_state then "busy" else "finished!"));
        draw_text(50, 100 + text_offset * 1, tprint("scale: %", bitmap_scale));
        draw_text(50, 100 + text_offset * 0, tprint("FPS: %", fps));

        //
        // Present
        //

        present();

        reset_temporary_storage();

        // print("\n\n **** Leak Report: ****\n\n");
        // report_memory_leaks();
    }
}

handle_bitmap_resize :: (scale: float) {
    if scale == bitmap_scale return;

    size := cast(s32, min(window_width, window_height) * scale);
    bitmap_width, bitmap_height = size;

    // Bitmap
    deinit(*bitmap);
    bitmap_alloc(*bitmap, bitmap_width, bitmap_height, .RGBA8);

    // Depth buffer
    array_free(depth_buffer);
    depth_buffer = NewArray(bitmap_width * bitmap_height, float);

    bitmap_scale = scale;
    we_should_render_next_frame = true;
}

present :: () {
    immediate_begin();
    #import "GL";

    glBindTexture(GL_TEXTURE_2D, texture.gl_handle);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_NEAREST);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_NEAREST);

    set_shader_for_images(*texture);
    {
        size := min(window_width, window_height);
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

#if OS == .WINDOWS {
    #import "Rad_Debugger"()(ENABLED=true);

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
}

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
