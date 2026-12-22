image   : Frame_Buffer; // CPU framebuffer for software renderer
texture : Texture;      // GPU texture, presentation only

the_window : Window_Type;
window_width  := 1920; // Maybe use s32 instead.
window_height := 1080;

screen_width  : int;
screen_height : int;

show_imgui := true;
fullscreen := true;
saved_non_fullscreen_window: Saved_Window_Info;

// Metaprogram will implement these procedures.
#placeholder auto_run_once;
#placeholder auto_run_every_frame;

current_time: float64;
last\  _time: float64;
delta\ _time: float;

mouse_pos : v2;

// @HACK
// This will export 'mouse_x, mouse_y' to current scope.
//
// Since we have Scope as first-class, and macro can return a constant scope.
// And we can `using scope`. I will figure out how to replace this with 'using
// prefix("mouse_", mouse_pos);', but not today.
using,map(#bake_arguments Hack.add_suffix(name="mouse")) mouse_pos;

dropped_files : [..] string;

MSAA :: 8;

main :: () {
    #if OS == .WINDOWS {
        Windows :: #import "Windows";
        Windows.SetProcessDPIAware();

        // Windows is very bad at thread-switching by default unless you do this. Sad.
        Windows.timeBeginPeriod(1);

        screen_width  = Windows.GetSystemMetrics(Windows.SM_CXSCREEN);
        screen_height = Windows.GetSystemMetrics(Windows.SM_CYSCREEN);
    }

    {
        // Center window.
        x, y := -1;
        if screen_width > 0 && screen_height > 0 {
            x = cast(int)((screen_width  - window_width)  * 0.5);
            y = cast(int)((screen_height - window_height) * 0.3);
        }
        the_window = create_window(window_width, window_height, "ck: game", x, y, wanted_msaa=MSAA);
    }

    msaa := prepare_window(the_window, wanted_msaa = MSAA);
    log("Wanted MSAA: %\nChosen MSAA: %", MSAA, msaa);

    set_render_target(the_window, .RIGHT_HANDED);
    if fullscreen toggle_fullscreen(the_window, true, *saved_non_fullscreen_window);
    window_width, window_height = get_render_dimensions(the_window);

    #if OS == .WINDOWS {
        Windows.DragAcceptFiles(the_window, .TRUE);
    }

    //
    // Init
    //
    init_my_fonts();
    init_my_shaders();

    last_time = seconds_since_init();

    init_imgui();
    defer deinit_imgui();

    auto_run_once();
    define_me();

    quit := false;
    while !quit {
        current_time = seconds_since_init();
        delta\ _time = cast(float)(current_time - last_time);
        last\  _time = current_time;

        // Limit the time step after a pause or a slow frame.
        Clamp(*delta_time, 0, 0.1);

        mouse_pos = get_mouse_pos();

        // Update window size
        update_window_events();
        for get_window_resizes() {
            update_window(it.window);
            if it.window == the_window {
                should_reinit := (it.width != window_width) || (it.height != window_height);
                window_width  = it.width;
                window_height = it.height;

                if should_reinit init_my_fonts();
            }
        }

        // Input
        for events_this_frame {
            if it.type == .QUIT then quit = true;

            if it.type == .DRAG_AND_DROP_FILES {
                for dropped_files free(it);
                array_reset(*dropped_files);
                for it.files array_add(*dropped_files, copy_string(it));
            }

            if !it.key_pressed continue;
            if it.key_code == {
                case .ESCAPE; quit = true;
                case .F11;
                    fullscreen = !fullscreen;
                    toggle_fullscreen(the_window, fullscreen, *saved_non_fullscreen_window);
                case #char "`";
                    show_imgui = !show_imgui;
            }
        }
        ImGui.handle_input();

        //
        // Update
        //

        auto_run_every_frame();

        simulate_me();

        //
        // Render
        //

        ImGui.new_frame(the_window, xx window_width, xx window_height);
        clear_render_target(0.12, 0.13, 0.14, 1);

        render_me();
        upload();
        present();
        if show_imgui ImGui.render();
        else EndFrame();

        swap_buffers(the_window);
        reset_temporary_storage();
    }
}

upload :: () {
    bitmap : Bitmap;
    bitmap.width  = image.width;
    bitmap.height = image.height;
    bitmap.format = .RGBA8;
    bitmap.stride = image.width * BYTES_PER_PIXEL;
    bitmap.data   = image.pixels;

    // Reuses the existing GPU storage as long as the size/format didn't change.
    texture_load_from_bitmap(*texture, *bitmap);
}

present :: () {
    set_shader_for_images(*texture);

    w := cast(float) image.width;
    h := cast(float) image.height;
    x := (window_width - w) / 2.0;
    y := (window_height - h) / 2.0;

    immediate_quad(x, y, x+w, y+h, WHITE);
    immediate_flush();
}

#import "Basic";
#import "Math";
#import "File";
#import "Random";
#import "String";
#import "Hash_Table";
#import "Text_File_Handler";
#import "Window_Creation";
#import "GL";

#import "Compiler";
#import "Program_Print";
#import "Print_Vars";

#import "ImGui";
using,map(#bake_arguments Hack.add_suffix(name="imgui")) ImGui :: #import "Simp_ImGui";

#import "Simp";
#import "Input";

#load "game.jai";
#load "misc.jai";
#load "renderer.jai";
#load "ass/mesh.jai";
#load "core/frame_buffer.jai";
#load "core/graphics.jai";
#load "core/shaders.jai";
