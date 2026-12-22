#!/bin/env jai

our_debug_version_compilation_finished := false;
we_are_building_release_version        := false;

import_path : [..] string;

#run build();

build :: () {
    set_build_options_dc(.{do_output=false});

    // Release build
    for get_toplevel_command_line() {
        if it == {
            case "-o"; #through;
            case "-optimized";
                we_are_building_release_version = true;
                build_release();
        }
    }

    // Debug build
    if !we_are_building_release_version then build_debug();
}

start_a_workspace :: (name: string, procedure: (w: Workspace)) {
    w := compiler_create_workspace(name);
    if !w {
        log_error("Failed to create workspace '%'", name);
        return;
    }

    procedure(w);
}

setup_debug :: (w: Workspace) {
    options := get_build_options(w);

    array_add(*import_path, .. options.import_path);
    array_add(*import_path, "./modules");

    set_optimization(*options, .DEBUG);

    options.output_executable_name = "game_debug";
    options.output_path            = tprint("%/run_tree/", #filepath);
    options.backend                = .X64;
    options.text_output_flags      = 0;
    options.emit_debug_info        = .NONE;
    options.import_path            = import_path;

    set_build_options(options, w);

    compiler_begin_intercept(w);
    add_build_file("src/main.jai", w);
    message_loop();
    compiler_end_intercept(w);

    if our_debug_version_compilation_finished {
        log("\nRuning our program...");

        result := run_command("./run_tree/game_debug.exe");
        if result.exit_code == 0 {
            log("Our program exited gracefully!\n");
        }
    }
}

setup_release :: (w: Workspace) {
    options := get_build_options(w);

    array_add(*import_path, .. options.import_path);
    array_add(*import_path, "./modules");

    set_optimization(*options, .OPTIMIZED);

    options.output_executable_name = "game";
    options.output_path            = tprint("%/run_tree/", #filepath);
    options.backend                = .LLVM;
    options.text_output_flags      = 0;
    options.emit_debug_info        = .NONE;
    options.import_path            = import_path;

    set_build_options(options, w);

    // GetRect must share the application's Simp+ types and rendering context.
    remap_import(w, "GetRect", "Simp", "Simp+");

    add_build_file("src/main.jai", w);
}

build_debug   :: () { start_a_workspace("Debug",   setup_debug);   }
build_release :: () { start_a_workspace("Release", setup_release); }

message_loop :: () {
    while true {
        message := compiler_wait_for_message();
        if !message break;

        if message.kind == {
            case .TYPECHECKED;
                typechecked := cast(*Message_Typechecked) message;
                for decl : typechecked.procedure_headers {
                    header := decl.expression;
                    notes  := header.notes;
                    if !notes.count continue;
                    for notes add_procedure_with_order(header.name, it.text);
                }

            case .PHASE;
                phase := cast(*Message_Phase) message;
                if phase.phase == .TYPECHECKED_ALL_WE_CAN {
                    if !generated_code {
                        generate_code(message.workspace);
                        generated_code = true;
                    }
                }
            case .COMPLETE;
                complete := cast(*Message_Complete) message;
                our_debug_version_compilation_finished = complete.error_code == 0;
                break;
        }
    }
}

// ----------------------------------------------------------------------------: gencode

generated_code := false;

Proc :: struct {
    name : string;
    order := S64_MAX;
}

procedures_run_once        : [..] Proc;
procedures_run_every_frame : [..] Proc;

add_procedure_with_order :: (name : string, text : string) {
    _, note, number := split_from_right(text, ":");

    proc : Proc;
    proc.name  = name;
    proc.order = to_integer(number);

    if note == {
        case "define"; #through;
        case "init";
            array_add(*procedures_run_once, proc);
        case "simulate"; #through;
        case "update";
            array_add(*procedures_run_every_frame, proc);
    }
}



RUN_ONCE_STRING :: #string END
auto_run_once :: () {
    %1;
}
END

RUN_EVERY_FRAME_STRING :: #string END
auto_run_every_frame :: () {
    %1;
}
END

generate_code :: (w: Workspace) {
    Gen :: (procs : [..] Proc, $template : string) #expand {
        builder : String_Builder;

        quick_sort(procs, compare_procedure);
        for procs {
            print_to_builder(*builder, sprint("%();\n", it.name));
        }
        lines := builder_to_string(*builder);
        build_string := sprint(template, lines);
        add_build_string(build_string, `w);
    }

    Gen(procedures_run_once, RUN_ONCE_STRING);
    Gen(procedures_run_every_frame, RUN_EVERY_FRAME_STRING);
}

compare_procedure :: (a : Proc, b : Proc) -> int {
    if a.order == b.order {
        return compare_strings(a.name, b.name);
    } else {
        less := a.order < b.order;
        return ifx less then -1 else 1;
    }
}

#import "Compiler";
#import "Basic";
#import "File";
#import "Process";
#import "Math";
#import "String";
#import "Sort";
#import "Print_Vars";
