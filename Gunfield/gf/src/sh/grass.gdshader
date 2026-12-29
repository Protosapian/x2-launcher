shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D macro : filter_linear_mipmap, repeat_enable;
uniform sampler2D height : filter_linear, repeat_disable;
uniform sampler2D path : filter_linear, repeat_disable;
uniform float world_size = 600.;
uniform vec3 eye;
global uniform sampler2D blood_map : filter_linear, repeat_disable;
varying float blood;
varying float tint;
varying float shade;
varying float fade;
float dens(float d) {
	float a = mix(1., .36, smoothstep(16., 34., d));
	a = mix(a, .11, smoothstep(50., 80., d));
	return a * (1. - smoothstep(118., 142., d));
}
void vertex() {
	vec3 o = (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz;
	float d = distance(o.xz, eye.xz);
	vec4 m = textureLod(macro, o.xz / 190., 0.);
	float m2 = textureLod(macro, o.zx / 23., 0.).r;
	tint = smoothstep(.35, .7, m.r * .65 + m2 * .35);
	float s = smoothstep(0., .06, dens(d) - INSTANCE_CUSTOM.x) * mix(.78, 1.3, smoothstep(.3, .72, m2 * .6 + m.b * .4));
	s *= 1. + .25 * smoothstep(40., 110., d);
	float h = textureLod(height, (o.xz + VERTEX.xz * 0.) / world_size + .5, 0.).r;
	s *= 1. - smoothstep(.28, .62, textureLod(path, (o + (MODEL_MATRIX * vec4(0., 0., 0., 1.)).xyz * 0.).xz / world_size + .5, 0.).r);
	vec3 w = o + (MODEL_MATRIX * vec4(VERTEX, 0.)).xyz * s;
	float hb = textureLod(height, w.xz / world_size + .5, 0.).r;
	float up = VERTEX.y;
	blood = textureLod(blood_map, w.xz / 600. + .5, 0.).r;
	blood = smoothstep(.2, .65, blood + (INSTANCE_CUSTOM.z - .5) * .5) * (1. - smoothstep(.22, .55, up) * .8);
	w.y = hb + (MODEL_MATRIX * vec4(0., VERTEX.y, 0., 0.)).y * s - .015;
	float t = TIME;
	float gust = textureLod(macro, w.xz / 70. + vec2(t * .035, t * .021), 0.).r;
	vec2 dir = vec2(.8, .6);
	float bend = up * up * 4. * (gust * .16 + .018 * sin(t * 3.1 + o.x * 1.7 + o.z * 2.3) - .03);
	w.xz += dir * bend;
	vec2 to = w.xz - eye.xz;
	float pd = length(to);
	float push = (1. - smoothstep(.15, .75, pd)) * step(eye.y - h, 2.4);
	w.xz += normalize(to + vec2(.001)) * push * up * .5;
	w.y -= push * up * .55;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(w, 1.)).xyz;
	NORMAL = normalize((inverse(MODEL_MATRIX) * vec4(0., 1., 0., 0.)).xyz);
	shade = mix(.42, 1.12, smoothstep(0., .22, up));
	UV.y = mix(.10, .995, UV.y);
	UV = (UV + vec2(mod(INSTANCE_CUSTOM.y, 2.), floor(INSTANCE_CUSTOM.y / 2.))) * .5;
	fade = INSTANCE_CUSTOM.z;
}
void fragment() {
	vec4 c = texture(tex, UV);
	float lum = dot(c.rgb, vec3(.333));
	vec3 g = mix(c.rgb, vec3(.13, .15, .052) * min(lum / .19, 1.7), smoothstep(.12, .4, lum) * .8) * mix(vec3(.88, .98, .72), vec3(1.02, 1.0, .72), tint) * mix(.85, 1.15, fade);
	g = mix(g, vec3(.10, .006, .006) * (.5 + lum * 2.), blood * .88);
	ALBEDO = g * shade;
	NORMAL = normalize((VIEW_MATRIX * vec4(0., 1., 0., 0.)).xyz);
	vec2 px = fwidth(UV * vec2(2048., 1024.));
	ALPHA = c.a * (1. + clamp(log2(max(px.x, px.y)), 0., 6.) * .17);
	ALPHA_SCISSOR_THRESHOLD = .38;
	ROUGHNESS = 1.;
	BACKLIGHT = g * .35 * shade;
}
