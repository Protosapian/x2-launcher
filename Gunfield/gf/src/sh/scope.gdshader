shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D view : filter_linear;
uniform float on = 0.;
uniform float half_mil = 50.;
varying vec3 vp;
void vertex() {
	vp = (MODELVIEW_MATRIX * vec4(VERTEX, 1.)).xyz;
}
float line(float d, float w) {
	float a = fwidth(d) * .7;
	return 1. - smoothstep(w - a, w + a, abs(d));
}
void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	if (r > 1.) {
		discard;
	}
	vec3 v = normalize(-vp);
	vec2 off = vec2(dot(v, normalize(TANGENT)), -dot(v, normalize(BINORMAL)));
	vec2 centre = vec2(dot(normalize(-NODE_POSITION_VIEW), normalize(TANGENT)), -dot(normalize(-NODE_POSITION_VIEW), normalize(BINORMAL)));
	vec3 c = texture(view, UV).rgb;
	vec2 m = p * half_mil;
	float k = 0.;
	k = max(k, line(m.x, half_mil * .0022));
	k = max(k, line(m.y, half_mil * .0022));
	float far = half_mil * .42;
	k = max(k, line(m.x, half_mil * .011) * step(far, abs(m.y)));
	k = max(k, line(m.y, half_mil * .011) * step(far, abs(m.x)));
	for (int i = 1; i <= 4; i++) {
		float s = float(i) * half_mil * .1;
		k = max(k, line(length(vec2(abs(m.x) - s, m.y)), half_mil * .008));
		k = max(k, line(length(vec2(m.x, abs(m.y) - s)), half_mil * .008));
	}
	c *= 1. - k * .97;
	float shade = smoothstep(.98, .86, length(p + centre * 9.)) * smoothstep(1., .955, r);
	vec3 dark = vec3(.012, .016, .022) + .05 * pow(1. - abs(dot(NORMAL, v)), 2.);
	ALBEDO = mix(dark, c * shade, on);
}
