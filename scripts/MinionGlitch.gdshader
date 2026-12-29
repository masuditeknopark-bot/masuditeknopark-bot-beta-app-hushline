shader_type spatial;
render_mode unshaded, cull_disabled;
float hash(vec2 p) {
	return fract(sin(dot(p,vec2(17.17,73.13)))*4375.1);
}
void fragment() {
	vec2 p = UV*2.-1.;
	float tick = floor(TIME*16.);
	float row = floor(p.y*21.);
	float jitter = hash(vec2(row,tick));
	p.x += (jitter-.5)*(.12+.48*step(.82,jitter));
	float pixel = hash(vec2(floor(p.x*12.)+tick,row));
	float radius = length(vec2(p.x*1.4,p.y)) + .14*pixel;
	float core = 1.-step(.87,radius);
	float noise = step(.7,pixel)*(1.-smoothstep(.87,1.12,radius));
	ALBEDO = vec3(.012,1.65,.003)*(.48+.45*jitter+.17*pixel+noise);
	ALPHA = max(core,noise)+.14*(1.-core)*(1.-smoothstep(.78,1.1,radius));
}
