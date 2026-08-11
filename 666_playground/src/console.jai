#scope_file

input_font:  *Dynamic_Font;
report_font: *Dynamic_Font;

openness_max := 0.7;

open_t         := 0.0;
open_t_target  := 0.0;
dopen_dt       := 7.0;

#scope_export

draw :: () {
    update_openness();

    assert(input_font);
    assert(report_font);

    Render::apply_2d_shader(globals.shader_)
}


