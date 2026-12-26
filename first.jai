#!/bin/env jai

OUTPUT_NAME :: "renderer";
OUTPUT_PATH :: "run_tree";

auto_run := false;
release := false;

#run {
    w := compiler_create_workspace("Target Program");

    options := get_build_options(w);
    args := options.compile_time_command_line;
    for args {
        if it == {
            case "debug"; release = false;
            case "o"; #through;
            case "release"; release = true;
            case "autorun"; #through;
            case "run"; auto_run = true;
        }
    }

    options.output_executable_name = OUTPUT_NAME;
    options.output_path = OUTPUT_PATH;
    options.text_output_flags = 0;
    if release set_optimization(*options, .OPTIMIZED);
    else options.backend = .X64;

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
                msg := cast(*Message_Complete) message;
                if msg.error_code == .NONE {
                    if auto_run run_command("./run_tree/renderer.exe");
                }
                break;
        }
    }
}

#import "Compiler";
#import "Basic";
#import "Process";
