shader_type spatial;

void fragment() {
	float grain = sin(UV.x * 190.0 + 1.5 * sin(UV.y * 17.0));
	ALBEDO = mix(vec3(0.18, 0.07, 0.025), vec3(0.39, 0.21, 0.09), grain * 0.5 + 0.5);
	ROUGHNESS = 0.9;
}
