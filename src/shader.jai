VS_Input :: Vertex;

VS_Output :: struct {
    position : v4; // clip space
    using varyings : Varyings;
}

Varyings :: struct {
    world_position : v3;
    normal : v3;
    color : v4;
    uv0 : v2;
    uv1 : v2;
}

FS_Input :: struct {
    using varyings : Varyings;
}

MyShader :: struct {
    vertex   : (input: VS_Input) -> VS_Output;
    fragment : (input: FS_Input) -> v4;
}

model\_matrix := Matrix4_Identity;
normal_matrix := Matrix4_Identity;

vs_outputs : [] VS_Output;


init_shader :: () {
    shader.vertex   = vertex_pass;
    shader.fragment = fragment_pass;
}

// ----------------------------------------------------------------------------: first shader (flat color)

#scope_file

vertex_pass :: (vertex : VS_Input) -> VS_Output{
    result : VS_Output;

    world_position := model_matrix * make_vector4(vertex.position, 1.0);

    result.world_position = world_position.xyz;

    // XCNUU
    result.position = camera.view_projection_matrix * world_position;
    result.color    = vertex.color;
    result.normal   = (normal_matrix * make_vector4(vertex.normal, 0.0)).xyz;
    result.uv0       = vertex.uv0;
    result.uv1       = vertex.uv1;

    return result;
}

fragment_pass :: (using input: FS_Input) -> v4 {
    // Surface properties
    surface_color := v3.{0.3, 0.3, 0.3};

    // Shading vectors
    n := unit_vector(normal);
    l := unit_vector(light_pos - world_position);
    v := unit_vector(camera.position - world_position);

    // Gooch shading
    cool := v3.{0, 0, 0.55}  + 0.25 * surface_color;
    warm := v3.{0.3, 0.3, 0} + 0.25 * surface_color;

    highlight := v3.{1, 1, 1};

    // Diffuse
    n_dot_l := dot(n, l);
    t := (n_dot_l + 1.0) * 0.5;

    // Specular
    r := 2.0 * n_dot_l * n - l;
    // s := clamp(100.0 * dot(r, v) - 97.0, 0.0, 1.0);
    s := pow(max(dot(r, v), 0.0), 32.0);

    // Compose
    shaded_color := t * warm      + (1.0 - t) * cool;
    final\_color := shaded_color;
    // final\_color := s * highlight + (1.0 - s) * shaded_color;

    return make_vector4(final_color, 1.0);
}
