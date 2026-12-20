shader_type spatial;
render_mode unshaded;

float hash_cell(vec2 cell) {
	vec3 p = fract(cell.xyx * vec3(.1031, .1030, .0973));
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float stain(vec2 p) {
	vec2 b = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash_cell(b),hash_cell(b+vec2(1,0)),f.x),
		mix(hash_cell(b+vec2(0,1)),hash_cell(b+1.),f.x),f.y);
}

void fragment() {
	vec2 p = UV2;
	float chest = 1.0 - smoothstep(.12,.5,length((p-vec2(0.,3.05))*vec2(.85,1.35)));
	float marks = stain(p*6.3) * .69 + stain(p*16.0) * .22 + stain(p*43.0) * .09;
	float red = smoothstep(.66,.81,marks+chest*.26);
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.,1.),3.);
	ALBEDO = vec3(.017,.003,.008)+vec3(.98,.006,.023)*(red+rim*.36);
}
