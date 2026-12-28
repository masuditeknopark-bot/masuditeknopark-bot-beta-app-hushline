shader_type spatial;
render_mode cull_disabled;

uniform vec4 soil : source_color;
uniform bool indoor = false;
varying vec2 tile;
varying float top_face;

void vertex() {
	tile = VERTEX.xz / 0.4;
	top_face = step(0.9, NORMAL.y);
}

void fragment() {
	vec2 p = fract(tile) - 0.5;
	vec2 q = abs(p) - 0.17;
	vec2 corner = max(q, vec2(0.0));
	float distance_to_edge = length(corner) - 0.06;
	float pixel = max(fwidth(tile.x), fwidth(tile.y));
	float bevel = 1.0 - smoothstep(0.01, 0.045 + pixel * 0.45, abs(distance_to_edge));
	float light = dot(sign(p) * corner / max(length(corner), 0.001), vec2(1.0, -1.0));
	float fade = 1.0 - smoothstep(0.055, 0.21, pixel);
	float relief = light * bevel * fade * top_face;
	ALBEDO = soil.rgb * (1.0 + 0.55 * relief);
	if (indoor && top_face > 0.9) {
		float cap = 1.0 - smoothstep(-0.025, 0.025, distance_to_edge);
		ALBEDO = vec3(0.29 + 0.075 * cap * fade + 0.20 * relief);
		EMISSION = ALBEDO * 0.18;
	}
}
