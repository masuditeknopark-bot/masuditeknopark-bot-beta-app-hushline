shader_type sky;

uniform sampler2D panels : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

void sky() {
	float height = max(EYEDIR.y, 0.055);
	vec2 panel_uv = EYEDIR.xz / height * vec2(0.16, 0.32) + vec2(0.5);
	panel_uv.y += TIME * 0.12;
	vec3 horizon = vec3(0.045, 0.003, 0.008);
	COLOR = mix(horizon, texture(panels, panel_uv).rgb, smoothstep(0.065, 0.23, EYEDIR.y));
}
