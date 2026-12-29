shader_type sky;
uniform vec3 sun_dir = vec3(0.4, 0.7, 0.3);
uniform float day = 1.0;
uniform float dusk = 0.0;
uniform float cover = 0.35;
uniform float drift = 0.0;
uniform sampler2D nz : repeat_enable, filter_linear_mipmap;
float hash(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
void sky() {
	vec3 e = EYEDIR; float y = max(e.y, 0.0);
	vec3 top = mix(vec3(0.004, 0.007, 0.02), vec3(0.09, 0.24, 0.55), day);
	vec3 hor = mix(vec3(0.018, 0.024, 0.045), vec3(0.52, 0.66, 0.82), day);
	float sd = max(dot(e, sun_dir), 0.0);
	hor = mix(hor, vec3(0.95, 0.42, 0.18), dusk * (0.35 + 0.65 * pow(sd, 3.0)));
	top = mix(top, vec3(0.2, 0.17, 0.33), dusk * 0.6);
	vec3 c = mix(hor, top, pow(y, 0.48));
	c += vec3(1.0, 0.8, 0.55) * (pow(sd, 350.0) * 0.8 + pow(sd, 12.0) * 0.12) * max(day, dusk);
	c += vec3(12.0, 10.0, 7.5) * smoothstep(0.99955, 0.9998, sd) * max(day, dusk);
	float moon = smoothstep(0.9994, 0.9996, dot(e, normalize(vec3(-0.5, 0.55, -0.6))));
	c += vec3(0.8, 0.85, 0.95) * moon * (1.0 - day);
	c += vec3(0.8) * step(0.9985, hash(floor(e * 190.0))) * (1.0 - day) * (1.0 - dusk) * smoothstep(0.02, 0.3, e.y);
	if (e.y > 0.0) {
		vec2 uv = e.xz / (e.y + 0.12) * 0.11 + drift;
		float n = texture(nz, uv).r * 0.6 + texture(nz, uv * 2.7 + 0.3).r * 0.28 + texture(nz, uv * 7.1 + 0.7).r * 0.12;
		float k = smoothstep(0.62 - cover * 0.34, 0.74 - cover * 0.22, n);
		float dens = smoothstep(0.55, 0.85, n);
		vec3 cl = mix(vec3(0.03, 0.035, 0.05), mix(vec3(1.0, 0.99, 0.97), vec3(0.5, 0.53, 0.58), max(dens * 0.75, cover * 0.75)), day);
		cl = mix(cl, vec3(0.95, 0.5, 0.35), dusk * 0.6 * (1.0 - dens * 0.5));
		c = mix(c, cl, k * smoothstep(0.0, 0.22, e.y) * 0.92);
	} else c = mix(hor, hor * 0.55, smoothstep(0.0, -0.25, e.y));
	COLOR = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.92, 0.97, 1.03), smoothstep(0.6, 1.0, cover) * 0.6);
}
