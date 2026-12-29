shader_type spatial;
uniform sampler2D a0 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n0 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D r0 : filter_linear_mipmap, repeat_enable;
uniform sampler2D a1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D n1 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
global uniform sampler2D blood_map : filter_linear, repeat_disable;
uniform sampler2D path : filter_linear_mipmap, repeat_disable;
varying vec3 wp;
void vertex() { wp = VERTEX; }
void fragment() {
	vec4 m = texture(macro, wp.xz / 190.);
	float m2 = texture(macro, wp.zx / 23.).r;
	float d = length(wp - CAMERA_POSITION_WORLD);
	float far = smoothstep(25., 110., d);
	vec2 u = wp.xz / 2.6;
	vec2 v = wp.zx / 3.4;
	float k = smoothstep(.42, .62, m.g * .6 + m2 * .4);
	vec3 c = mix(texture(a0, u).rgb, texture(a1, v).rgb, k);
	float l = dot(c, vec3(.33));
	vec3 grass = mix(vec3(.075, .098, .028), vec3(.15, .15, .06), smoothstep(.35, .7, m.r * .65 + m2 * .35));
	vec3 near_c = mix(c * vec3(.34, .40, .22), grass * (l / .22), .55);
	ALBEDO = mix(near_c, grass * (.82 + .5 * m2) * mix(1., l / .22, .35), far);
	float pt = smoothstep(.2, .75, texture(path, wp.xz / 601. + .5).r + (l - .2) * .5);
	vec3 dirt = texture(a1, v).rgb;
	float dl = dot(dirt, vec3(.33));
	ALBEDO = mix(ALBEDO, vec3(.155, .12, .078) * (dl / .22) * (.75 + .5 * m2), pt * .92);
	NORMAL_MAP = mix(texture(n0, u).rgb, texture(n1, v).rgb, max(k, pt));
	NORMAL_MAP_DEPTH = mix(1.1, .25, far);
	ROUGHNESS = mix(texture(r0, u).r, 1., .5);
	SPECULAR = .2;
	float bl = texture(blood_map, wp.xz / 600. + .5).r;
	bl = smoothstep(.3, .75, bl + (m2 - .5) * .25 + (l - .25) * .6);
	ALBEDO = mix(ALBEDO, vec3(.075, .006, .005) * (.6 + l), bl * .75);
	ROUGHNESS = mix(ROUGHNESS, .45, bl * .7);
}
