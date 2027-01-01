shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled;
uniform sampler2D clouds : repeat_enable, filter_linear;
varying vec3 seed;
varying float fade;

void vertex() {
	seed = INSTANCE_CUSTOM.xyz;
	float age = fract(TIME * (0.33 + seed.y * 0.24) + seed.x);
	fade = sin(age * PI);
	vec2 size = mix(vec2(0.88 + age * 0.36), vec2(0.018, 0.044), seed.z);
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	center.xy += vec2(0.11 * sin(age * 5.0 + seed.y * TAU), age * 0.65);
	if (seed.z > 1.5) {
		size = vec2(0.24 + age * 0.35);
		center.y -= 0.48 * age;
		center.x += 0.09 * sin(seed.x * TAU);
	}
	POSITION = PROJECTION_MATRIX * vec4(center + vec3(VERTEX.xy * size, 0.0), 1.0);
}

void fragment() {
	vec2 p = UV - 0.5;
	float noise = texture(clouds, UV * 0.6 + seed.xy + vec2(0.0, TIME * 0.13)).r;
	float cloud = smoothstep(0.05, 0.7, noise - dot(p,p) * 2.6);
	vec3 smoke = mix(vec3(0.002,0.009,0.005), vec3(0.015,0.88,0.065), smoothstep(0.4,0.94,seed.y));
	ALBEDO = mix(smoke, vec3(0.06,1.0,0.12), min(seed.z, 1.0));
	ALPHA = fade * mix(0.37 * cloud, 1.0-smoothstep(0.0,0.21,dot(p,p)), min(seed.z, 1.0));
	if (seed.z > 1.5) {
		ALPHA = fade * cloud * 0.42;
	}
}
