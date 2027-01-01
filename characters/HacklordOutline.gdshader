shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 center;

void vertex() {
	vec4 pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec2 normal = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL).xy;
	// A radial component keeps the outline continuous across hard normals.
	vec2 radial = pos.xy - (MODELVIEW_MATRIX * vec4(center, 1.0)).xy;
	vec2 direction = normal * 0.38 + radial * inversesqrt(max(dot(radial, radial), 0.00001)) * 0.88;
	vec4 clip = PROJECTION_MATRIX * pos;
	float width = clamp(VIEWPORT_SIZE.y * 0.002, 1.0, 3.0);
	vec2 axes = sign(vec2(PROJECTION_MATRIX[0][0], PROJECTION_MATRIX[1][1]));
	clip.xy += direction * axes * (2.0 * width / VIEWPORT_SIZE) * clip.w;
	// Recess the hull to avoid outlining seams between pieces of armor.
	pos.z -= 0.42;
	vec4 recessed = PROJECTION_MATRIX * pos;
	clip.z = recessed.z / recessed.w * clip.w;
	POSITION = clip;
}

void fragment() {
	ALBEDO = vec3(0.18, 1.0, 0.57);
}
