// We render scene at CPU side,
// then use Simp backend to draw the image.

init_my_shaders :: () {
    // @TODO current nothing needed.
    // 'set_shader_for_images' is enough for our use-case.
}

create_shader :: (name : string, enable_blend := false) -> Shader {
    shader : Shader;
    shader.gl_handle   = get_shader_program(get_shader_source(name));
    shader.alpha_blend = enable_blend;
    assert(shader.gl_handle != 0);

    return shader;
}

#scope_file

SHADER_DIRECTORY :: "run_tree/data/shaders";

get_shader_source :: (filename : string) -> string {
    return read_entire_file(tprint("%/%", SHADER_DIRECTORY, filename));
}
