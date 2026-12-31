shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float clock;
uniform int kind;
uniform float charge;
void vertex(){
	if(kind==1){
		MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
	}
}
float noise2(vec2 p){
	vec2 i=floor(p), f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec4 a=dot(i,vec2(1.0,57.0))+vec4(0.,1.,57.,58.);
	vec4 v=fract(sin(a)*43758.54);
	return mix(mix(v.x,v.y,f.x),mix(v.z,v.w,f.x),f.y);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	if(r>1.) discard;
	float t=clock;
	float a=atan(p.y,p.x+.00001);
	vec3 violet=vec3(.65,.23,1.);
	vec3 hot=vec3(1.,.84,1.);
	if(kind==0){
		float theta=a+r*2.7-t*.8;
		vec2 q=vec2(cos(theta),sin(theta))*r;
		float n=.52*noise2(q*5.+t*.3)+.3*noise2(q*14.-t*.5)+.18*noise2(q*37.);
		float dust=noise2(p*28.+q*9.+t*.22);
		float fog=1.-smoothstep(.43,.9,r+.57*(n-.5)+.16*(dust-.5));
		float spark=pow(max(0.,1.-r),9.)*(.8+2.*n);
		float disk=exp(-abs(r-.37+.07*n)*17.)*n*n;
		ALBEDO=vec3(.022,.006,.06)+violet*(disk*.64+spark+.23*dust*n*n+.42*pow(dust,8.)*fog)+hot*exp(-r*24.)*2.;
		ALPHA=fog*(.96+.04*n);
	}else if(kind==1){
		p/=1.+charge*.23;
		r=length(p);
		float d=length(vec2(p.x,p.y*4.5+.42*p.x*sin(t*1.7)));
		float arc=exp(-abs(d-.59)*19.)+.4*exp(-abs(d-.69)*34.);
		float haze=exp(-r*4.);
		float edge=exp(-abs(r-.267)*14.);
		float streak=exp(-abs(p.y+.08*p.x*sin(t*1.7))*65.-abs(p.x)*3.);
		float lit=edge*1.48+arc+1.5*streak;
		vec3 core=mix(vec3(.24,.043,.3),vec3(1.,.58,.98),smoothstep(.02,.24,r));
		ALBEDO=mix(core,violet+hot*lit,smoothstep(.20,.27,r));
		ALPHA=(1.-smoothstep(.18,.28,r)+lit+haze*1.3)*(1.-smoothstep(.74,1.,r));
	}else{
		float u=a+t*.28;
		float band=abs(r-.79-.009*sin(23.*u+t)-.008*cos(51.*u-t*3.));
		float ring=exp(-band*97.)*smoothstep(-.4,.65,sin(12.*u)+.45*cos(37.*u));
		vec2 star=vec2((fract(u*2.546479+.5)-.5)*.35,r-.79);
		float rays=exp(-abs(star.x*star.y)*3000.-length(star)*16.)*(.7+.3*sin(7.*a+t*3.));
		ALBEDO=hot+vec3(.14,.04,.1);
		ALPHA=(1.-charge)*(ring+2.0*rays+.23*exp(-band*20.))*smoothstep(.45,.65,r);
	}
}
