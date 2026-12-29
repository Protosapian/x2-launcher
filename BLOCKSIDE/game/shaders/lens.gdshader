shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never;
uniform float fovk = 1.0;
uniform bool holo = true;
uniform vec3 tint : source_color = vec3(1.0, 0.28, 0.08);
uniform vec3 core : source_color = vec3(1.0, 0.62, 0.36);
uniform vec3 glass : source_color = vec3(0.35, 0.55, 0.65);
void vertex() { Z_CLIP_SCALE = 0.4; PROJECTION_MATRIX[0][0] *= fovk; PROJECTION_MATRIX[1][1] *= fovk; }
float ln(float d, float w, float a) { return 1.0 - smoothstep(w - a, w + a, d); }
void fragment() {
	// Screen-centred on purpose, so the reticle always marks where the bullet goes even while the gun sways.
	vec2 p = VERTEX.xy / -VERTEX.z;
	float r = length(p), a = max(fwidth(p.y) * 0.75, 0.00001);
	float k, g;
	if (holo) {
		const float R = 0.0215;
		vec2 q = abs(p);
		float along = max(q.x, q.y), side = min(q.x, q.y);
		float tick = ln(side, 0.0014, a) * ln(abs(along - R - 0.0035), 0.0045, a);
		k = max(max(ln(abs(r - R), 0.0013, a), tick), ln(r, 0.0024, a));
		g = exp(-abs(r - R) * 330.0) * 0.3 + exp(-r * 330.0) * 0.45;
	} else {
		k = ln(r, 0.0048, a);
		g = exp(-r * 260.0) * 0.5;
		if (length(UV - 0.5) > 0.5) discard;
	}
	float edge = smoothstep(0.25, 0.75, length(UV - 0.5));
	float t = 0.05 + edge * 0.1, s = clamp(k + g, 0.0, 1.0);
	ALBEDO = mix(glass, mix(tint, core, k), s / max(s + t * (1.0 - s), 0.001));
	ALPHA = s + t * (1.0 - s);
}
