shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never;

void vertex() {
    VERTEX += sign(VERTEX) * 0.008;
}

void fragment() {
    ALBEDO = vec3(0.0);
    ALPHA = 0.25;
}
