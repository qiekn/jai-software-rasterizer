VS_Input :: Vertex;

VS_Output :: struct {
    position : v4; // clip space
    color : v4;
    uv : v2;
}


MyShader :: struct {
    vertex   : (v: VS_Input) -> VS_Output;
    fragment : (input: VS_Output) -> v4;
}

init_shader :: () {
    shader.vertex   = vertex_pass;
    shader.fragment = fragment_pass;
}

// ----------------------------------------------------------------------------: first shader (flat color)

#scope_file

vertex_pass :: (vertex : VS_Input) -> VS_Output{
    result : VS_Output;

    pos := make_vector4(vertex.position, 1.0);

    result.position = camera.view_projection_matrix * model_matrix * pos;
    result.color    = vertex.color;
    result.uv       = vertex.uv0;

    return result;
}

fragment_pass :: (input : VS_Output) -> v4 {
    result : v4;

    return v4.{0,1,1,1};
}
