shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D fabric : source_color, hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec4 tint : source_color = vec4(1.0);
uniform float hair = 0.0;
uniform float highlight = 0.0;
uniform vec4 cuff = vec4(0.0);
uniform bool crest = false;
uniform bool mask = false;
varying float band;

void vertex() {
	band = dot(cuff, vec4(VERTEX, 1.0));
}

void fragment() {
	vec4 texel = texture(fabric, UV) * tint;
	if (texel.a < 0.25) discard;
	vec3 c = texel.rgb;
	float value = max(c.r, max(c.g, c.b));
	float green = max(0.0, c.g - max(c.r, c.b));
	float edge = 1.0 - abs(dot(normalize(NORMAL), VIEW));
	float rim = edge * edge * edge;
	float key = max(dot(NORMAL, vec3(0.45, 0.8, 0.39)), 0.0);
	vec3 black = vec3(0.034, 0.078, 0.062) * (0.46 + 2.5 * value) * (0.35 + key);
	black += vec3(0.018, 0.21, 0.095) * rim * (0.2 + key);
	black += hair * (vec3(0.32, 0.235, 0.195) * value * (0.6 + key) + vec3(0.02, 0.28, 0.13) * rim);
	float glow = highlight * smoothstep(0.15, 0.64, value);
	glow += smoothstep(0.024, 0.15, green);
	if (crest) glow = smoothstep(0.024, 0.28, c.r);
	glow += 1.0 - smoothstep(0.009, 0.014, abs(band - 0.076));
	ALBEDO = black + vec3(0.02, 1.0, 0.085) * glow;
	if (mask) {
		ALBEDO = vec3(0.55, 0.92, 1.0) * smoothstep(0.72, 0.96, value);
	}
}
