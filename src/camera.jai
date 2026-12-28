Camera :: struct {
    FLY_SPEED :: 3.0;
    ROTATION_SPEED :: 0.15;
    ROTATION_SMOOTHING :: 1.0;

    position := v3.{-10, 0, 0};
    rotation : Quaternion;

    euler_angles : v3;

    #overlay (euler_angles.x) pitch : float;
    #overlay (euler_angles.y) yaw   : float;
    #overlay (euler_angles.z) roll  : float;

    fov := 60.0;
    near_plane := 0.1;

    transform_matrix := Matrix4_Identity;

    view\           _matrix := Matrix4_Identity;
    projection\     _matrix := Matrix4_Identity;
    view_projection\_matrix := Matrix4_Identity;
}

update_camera :: (using camera : *Camera) {
    // We use this to auto scale frame buffer resolution.
    previous_position := position;
    previous_angles   := euler_angles;

    // Move
    move_input : v3 = ---;
    move_speed := FLY_SPEED;
    move_input.x = cast(float) is_key_down(#char "W") - cast(float) is_key_down(#char "S");
    move_input.y = cast(float) is_key_down(#char "A") - cast(float) is_key_down(#char "D");
    move_input.z = cast(float) is_key_down(#char "E") - cast(float) is_key_down(#char "Q");

    if is_key_down(.SHIFT) move_speed *= 4;
    if is_key_down(.CTRL)  move_speed *= 0.25;
    // Rotate (Yaw & Pitch)
    rotate_input := xy(xx mouse_delta_x, xx -mouse_delta_y) * ROTATION_SPEED;
    yaw   += to_radian(rotate_input.x);
    pitch += to_radian(rotate_input.y);
    pitch = clamp(pitch, to_radian(-80.0), to_radian(80.0));

    yaw\   _quaternion : Quaternion;
    pitch\ _quaternion : Quaternion;
    set_from_axis_and_angle(*yaw_quaternion,   down, yaw);
    set_from_axis_and_angle(*pitch_quaternion, right, pitch);

    rotation = yaw_quaternion * pitch_quaternion;

    move_input = rotate(unit_vector(move_input), rotation) * move_speed * delta_time;
    position += move_input;

    transform_matrix = make_translation_matrix4(position) * rotation_matrix(Matrix4, rotation);

    aspect_ratio := cast(float) bitmap_width / bitmap_height;

    success, view\ _matrix=  := inverse(transform_matrix);
    projection\    _matrix   = x_forward_projection_matrix(to_radian(fov), aspect_ratio, near_plane, 1000.0);
    view_projection_matrix   = projection_matrix * view_matrix;

    camera_moved = position != previous_position || euler_angles != previous_angles;
}


// x-forward, inf-reverse-x, depth [1, 0]
x_forward_projection_matrix :: (fov_vertical : float, aspect_ratio_horizontal_over_vertical : float, x_near : float, x_far : float, y_offset: float = 0, z_offset : float = 0) -> Matrix4 {
    tan_theta := tan(fov_vertical * 0.5);
    cot_theta := 1 / tan_theta;

    n := x_near;
    f := x_far;

    using result : Matrix4;

    // y, z
    _22 = cot_theta / aspect_ratio_horizontal_over_vertical;
    _33 = cot_theta;

    // x (depth) , Inf Reverse-X
    _14 = n;

    // w
    _41 = 1;

    return result;
}

// z-forward
my_projection_matrix :: (fov_vertical : float, aspect_ratio_horizontal_over_vertical : float, z_near : float, z_far : float, x_offset: float = 0, y_offset : float = 0) -> Matrix4 {
    tan_theta := tan(fov_vertical * 0.5);
    cot_theta := 1 / tan_theta;

    n := -z_near;
    f := -z_far;

    using result : Matrix4;
    _11 = cot_theta / aspect_ratio_horizontal_over_vertical;
    _22 = cot_theta;
    _33 = (n + f) / (n - f);

    _43 = -1;
    _34 = - 2 * n * f / (n - f);

    _31 = x_offset;
    _32 = y_offset;
    return result;
}

look_at :: (camera: *Camera, target : v3) {
    dir := target - camera.position;
    camera.yaw   = -atan2(dir.y, dir.x);
    camera.pitch =  atan2(dir.z, length(dir.xy));
}
