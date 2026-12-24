#!/bin/env jai

OUTPUT_NAME :: "render";
OUTPUT_PATH :: "run_tree";

#run {
    w := compiler_create_workspace("Target Program");

    options := get_build_options(w);
    options.output_executable_name = OUTPUT_NAME;
    options.output_path            = OUTPUT_PATH;
    options.text_output_flags      = 0;
    set_build_options(options, w);

    compiler_begin_intercept(w);
    add_build_file("src/main.jai", w);
    message_loop();
    compiler_end_intercept(w);

    set_build_options_dc(.{do_output=false});
}

message_loop :: () {
    while true {
        message := compiler_wait_for_message();
        if message.kind == {
            case .COMPLETE;
                break;
        }
    }
}

#import "Compiler";
#import "Basic";
