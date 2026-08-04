#import "Basic";
#import "Window_Creation";
#import "Input";

the_window : Window_Type;
window_width  := 1200;
window_height := 900;

main :: () {
    print("Hello, Sailor!\n");

    // Init

    // Create the window
    the_window = create_window(window_width, window_height, "ck: yet another playground");

    quit := false;
    while !quit {
        update_window_events();
        for events_this_frame {
            if it.type == {
                case .QUIT; quit = true;
                case .KEYBOARD;
                    if !it.key_pressed continue;
                    if it.key_code == .ESCAPE then quit = true;
            }
        }
    }

    // Deinit something here
}
