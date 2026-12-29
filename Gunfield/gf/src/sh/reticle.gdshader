shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 col : source_color = vec3(1., .10, .01);
uniform float ring = .0099;
uniform float dot_r = .00055;
uniform float bright = 2.2;
varying vec3 v;
varying vec3 e;
void vertex() {
	v = VERTEX;
	e = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.)).xyz;
}
void fragment() {
	vec3 d = v - e;
	vec2 a = d.xy / -d.z;
	float px = max(length(fwidth(a)) * .7, .00004);
	float r = length(a);
	float m = 1. - smoothstep(dot_r, dot_r + px, r);
	if (ring > 0.) {
		float w = .00065;
		m = max(m, 1. - smoothstep(w, w + px, abs(r - ring)));
		vec2 q = abs(a);
		float t = step(q.x, q.y);
		vec2 k = mix(vec2(q.y, q.x), q, t);
		float tick = (1. - smoothstep(w, w + px, k.x)) * step(ring, k.y) * (1. - smoothstep(ring + .0048, ring + .0048 + px, k.y));
		m = max(m, tick);
	}
	float glow = exp(-max(abs(r - ring) - .0003, 0.) * 900.) * step(.0001, ring) * .05 + exp(-r * 900.) * .12;
	ALBEDO = col * bright ;
	ALPHA = clamp(m + glow, 0., 1.) * step(0., -d.z);
}
