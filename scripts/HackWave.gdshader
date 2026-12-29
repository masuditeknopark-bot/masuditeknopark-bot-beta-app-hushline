shader_type spatial;
render_mode unshaded, cull_disabled;
uniform float travel = 0.0;
varying vec2 pos;
void vertex(){
	pos = VERTEX.xz + vec2(0.,-4.8);
}
void fragment(){
	float x = pos.x/1.63;
	float d = -pos.y;
	float u = d/11.3;
	float jitter = sin(x*53.+TIME*9.)*.032 + sin(x*94.)*.019;
	float arc = abs(d + 1.38*(1.-x*x) + jitter);
	float edge = smoothstep(.0,.28,1.-abs(x));
	float slash = (1.-smoothstep(.025,.16,arc))*edge;
	float halo = exp(-5.*arc)*edge;
	vec2 p = vec2(x*4.,(d-travel)*.72);
	p += .32*sin(p.yx*2.3)+.11*sin(p.yx*6.4);
	float line = min(abs(fract(p.x*.47+p.y*.23)-.5),abs(fract(p.y*.58-p.x*.12)-.5));
	float crack = 1.-smoothstep(.009,.046,line);
	float width = 1.-u*.64 + u*.18*sin(21.*x+u*16.)+jitter;
	float trail = step(0.,d)*step(d,travel)*step(abs(x),width)*(1.-smoothstep(.64,1.,u));
	ALBEDO = vec3(.002,.006,.003)+vec3(.004,1.65,.009)*(trail*(crack+.28*exp(-12.*line))+slash+halo*.42);
	ALPHA = max(trail,clamp(slash+halo*.82,0.,1.));
}
