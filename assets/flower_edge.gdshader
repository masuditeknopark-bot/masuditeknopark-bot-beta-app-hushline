shader_type spatial;
render_mode unshaded, cull_front;

uniform float contrast : hint_range(1.0, 5.0) = 5.0;

void vertex() {
	// Keep the saturated edge readable even on SDR mobile displays.
	VERTEX += NORMAL * 0.018 * sqrt(contrast);
}

void fragment() {
	vec3 red = vec3(1.0, 0.006, 0.012);
	ALBEDO = max(vec3(0.0), (red - 0.5) * contrast + 0.5);
}
