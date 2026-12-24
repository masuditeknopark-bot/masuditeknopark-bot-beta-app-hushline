shader_type sky;

uniform vec3 horizon : source_color = vec3(0.345,0.51,0.604);
uniform vec3 zenith : source_color = vec3(0.031,0.071,0.169);

void sky() {
	float elevation = max(EYEDIR.y,0.0);
	float gradient = 1.0 - 1.0 / (1.0 + elevation * 9.0);
	vec3 sky_color = mix(horizon,zenith,gradient);
	float sun = max(dot(EYEDIR,normalize(vec3(0.37,0.56,-0.74))),0.0);
	float halo = 0.0012 / (1.001 - sun);
	float disc = smoothstep(0.99989,0.99994,sun);
	COLOR = sky_color + horizon * (halo + disc * 2.0);
}
