shader_type spatial;

uniform vec4 ground_tint : source_color = vec4(0.2, 0.32, 0.28, 1.0);
uniform float spacing = 0.65;
uniform sampler2D lamp_map : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec2 extent = vec2(352.0,300.0);
varying vec2 ground_position;

void vertex() {
	ground_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

float square_mask(vec2 p, float width, float aa) {
	return 1.0 - smoothstep(width - aa, width + aa, max(abs(p.x), abs(p.y)));
}

void fragment() {
	vec2 grid = ground_position / spacing;
	vec2 p = fract(grid + 0.5) - 0.5;
	vec2 footprint = fwidth(grid);
	float pixel_size = max(footprint.x, footprint.y);
	float aa = clamp(pixel_size, 0.007, 0.07);
	float detail = 1.0 - smoothstep(0.07, 0.34, pixel_size);
	float dark_edge = square_mask(p + vec2(0.035), 0.275, aa);
	float light_edge = square_mask(p - vec2(0.022), 0.246, aa);
	float top_face = square_mask(p, 0.193, aa);
	float relief = -0.27 * dark_edge + 0.45 * light_edge - 0.10 * top_face;
	ALBEDO = ground_tint.rgb * (1.0 + relief * detail);
	EMISSION = ALBEDO * texture(lamp_map, ground_position / extent + 0.5).rgb;
	ROUGHNESS = 0.88;
}
