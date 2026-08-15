// ----------------------------------------------------------------------------: globals

the_window: Window_Type;

width     : s32 = 1280;
height    : s32 = 1280;

image   : Image;        // CPU framebuffer for software renderer
zbuffer : Z_Buffer;     // CPU depth buffer
texture : Simp.Texture; // GPU texture, presentation only

MODEL_OBJ     :: "assets/obj/diablo3_pose/diablo3_pose.obj";
MODEL_DIFFUSE :: "assets/obj/diablo3_pose/diablo3_pose_diffuse.tga";

mesh    : Mesh;
diffuse : Texture;

// Camera
eye    :: Vector3.{0, 0, 3};
center :: Vector3.{0, 0, 0};
up     :: Vector3.{0, 1, 0};

FOV_Y  :: 45.0; // degrees
Z_NEAR :: 0.1;
Z_FAR  :: 100.0;

// Light, in world space.
light_direction :: Vector3.{0, 0, 1};
AMBIENT         :: 0.35;

// MVP matrices
model, view, projection, viewport : Matrix4;

// ----------------------------------------------------------------------------: entry

main :: () {
    print("Hello, Sailor!\n");

    mesh_ok := false;
    mesh, mesh_ok = load_obj(MODEL_OBJ);
    if !mesh_ok  return;
    defer free_mesh(*mesh);

    // A missing texture is not fatal: sample() falls back to magenta, which makes
    // the failure obvious on screen instead of silently shading everything black.
    diffuse_ok := false;
    diffuse, diffuse_ok = load_texture(MODEL_DIFFUSE);
    if !diffuse_ok  log_error("Continuing without a diffuse map.\n");
    defer free_texture(*diffuse);

    the_window = create_window(width, height, "Software Renderer");
    width, height = Simp.get_render_dimensions(the_window); // HiDPi

    Simp.prepare_window(the_window, 8);
    Simp.set_render_target(the_window, .LEFT_HANDED);

    image   = create_image(width, height);
    zbuffer = create_zbuffer(width, height);
    defer free_image(*image);
    defer free_zbuffer(*zbuffer);
    defer Simp.texture_destroy(*texture);

    quit := false;
    while !quit {
        update_window_events();

        // Resize Window
        for get_window_resizes() {
            Simp.update_window(it.window); // Simp ignores windows it doesn't know about.
            if it.window != the_window continue;

            // it.width/it.height are in window units; we want pixels.
            new_width, new_height := Simp.get_render_dimensions(the_window);
            if new_width != width || new_height != height {
                width, height = new_width, new_height;
                resize_image(*image, width, height);
                resize_zbuffer(*zbuffer, width, height);
            }
        }

        // Handle Events
        for events_this_frame {
            if it.type == .QUIT {
                quit = true;
            }

            if it.type == .KEYBOARD {
                if !it.key_pressed continue;
                if it.key_code == .ESCAPE {
                    quit = true;
                }
            }
        }

        render();  // CPU: Software renderer
        upload();  // CPU -> GPU
        present(); // GPU: Texture -> Screen

        reset_temporary_storage();
    }
}

// ----------------------------------------------------------------------------: shaders

vertex_pass :: (using input: VS_Input) -> VS_Output {
    world := model * make_vector4(position, 1.0);

    out : VS_Output;
    out.clip_position  = projection * view * world;
    out.world_position = world.xyz;
    out.color          = color;
    out.uv             = uv;

    // w = 0, so the normal picks up the rotation but not the translation. This is
    // only correct while the model matrix has no non-uniform scale; that would
    // need the inverse transpose.
    out.normal = (model * make_vector4(normal, 0.0)).xyz;

    return out;
}

fragment_pass :: (using input: FS_Input) -> Vector4 {
    albedo := sample(diffuse, uv);

    n := normalize(normal);
    intensity := AMBIENT + max(0.0, dot(n, light_direction));

    out := albedo * min(1.0, intensity);
    out.w = 1.0;
    return out;
}

// ----------------------------------------------------------------------------: helpers

render :: () {
    clear_image(image, to_color(.{0.02, 0.15, 0.15, 1.0}));
    clear_zbuffer(zbuffer);

    model      = rotate_y(30.0);
    view       = lookat(eye, center, up);
    projection = make_perspective(degrees_to_radians(FOV_Y), cast(float) image.width / cast(float) image.height, Z_NEAR, Z_FAR);
    viewport   = make_viewport(0, 0, image.width, image.height);

    target := Render_Target.{*image, *zbuffer, viewport};
    shader := Shader.{vertex_pass, fragment_pass};

    for face: mesh.faces {
        a := make_vs_input(mesh, face.a);
        b := make_vs_input(mesh, face.b);
        c := make_vs_input(mesh, face.c);

        draw_triangle(target, shader, a, b, c);
    }
}

upload :: () {
    bitmap : Simp.Bitmap;
    bitmap.width  = image.width;
    bitmap.height = image.height;
    bitmap.format = .RGBA8;
    bitmap.stride = image.width * BYTES_PER_PIXEL;
    bitmap.data   = image.pixels;

    // Reuses the existing GPU storage as long as the size/format didn't change.
    Simp.texture_load_from_bitmap(*texture, *bitmap);
}

present :: () {
    // Re-bind every frame so the projection follows the current window size.
    Simp.set_render_target(the_window, .LEFT_HANDED);
    Simp.clear_render_target(0, 0, 0, 1);

    Simp.set_shader_for_images(*texture);

    // .LEFT_HANDED puts y=0 at the top, matching the framebuffer's row order,
    // so the blit needs no vertical flip.
    w := cast(float) image.width;
    h := cast(float) image.height;
    Simp.immediate_quad(0, 0, w, h, .{1, 1, 1, 1});

    Simp.immediate_flush();
    Simp.swap_buffers(the_window);
}

#import "Basic";
#import "Math";
#import "File";
#import "String";
#import "Window_Creation";
#import "Input";
#import "stb_image";

Simp :: #import "Simp";

#load "renderer.jai";
#load "texture.jai";
#load "obj.jai";
