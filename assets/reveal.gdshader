shader_type spatial;
render_mode unshaded, cull_front, depth_test_disabled, depth_draw_never, fog_disabled;

void vertex() {
	VERTEX += NORMAL * 0.026;
}

void fragment() {
	ALBEDO = vec3(1.0, 0.38, 0.09);
	ALPHA = 0.57;
}
