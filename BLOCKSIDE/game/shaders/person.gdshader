shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nz : repeat_enable, filter_linear_mipmap;
uniform vec4 wounds[16];
uniform int wn = 0;
uniform float soak = 0.0;
uniform float zc = 1.0;
uniform float fovk = 1.0;
uniform bool glove = false;
uniform sampler2D nm : hint_normal, filter_linear_mipmap;
instance uniform vec3 gang = vec3(-1.0);
instance uniform vec3 jaw = vec3(0.0);
instance uniform vec3 lid = vec3(0.0);
varying vec3 rp;
varying vec2 ex;
varying float sk;
void vertex() { Z_CLIP_SCALE = zc; PROJECTION_MATRIX[0][0] *= fovk; PROJECTION_MATRIX[1][1] *= fovk; rp = vec3(COLOR.r * 2.0 - 1.0, COLOR.g * 2.0, COLOR.b - 0.5); ex = UV2; VERTEX += jaw * max(UV2.y - 0.5, 0.0) * 2.0 + lid * max(0.5 - UV2.y, 0.0) * 2.0; }
void fragment() {
	vec4 t = texture(tex, UV);
	if (t.a < 0.45) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	vec3 c = t.rgb; float r = 0.86, s = 0.25;
	bool skin = UV.x < 0.5 && UV.y < 0.5, cloth = UV.x >= 0.5 && UV.y < 0.75;
	float near = 1.0 - smoothstep(3.0, 14.0, -VERTEX.z);
	sk = skin ? 1.0 : 0.0;
	if (skin) {
		float dk = smoothstep(0.03, 0.4, c.g);
		c = pow(c, mix(vec3(0.94), vec3(1.05, 1.1, 1.1), dk)) * mix(vec3(1.0), vec3(0.72, 0.7, 0.69), dk);
		vec3 q = texture(nz, rp.xy * 9.0 + rp.z * 7.0).rgb, p2 = texture(nz, rp.xy * 47.0 + rp.zz * 41.0).rgb;
		c *= mix(vec3(1.0), vec3(0.93, 0.86, 0.85) + vec3(0.14, 0.26, 0.28) * q.r, 0.8);
		c *= 1.0 + (p2.b - 0.5) * 0.16 * near;
		r = 0.52 + q.g * 0.16; s = 0.42;
		if (!FRONT_FACING) c = vec3(0.05, 0.008, 0.008);
	} else if (cloth) {
		float w = texture(nz, rp.xy * 31.0 + rp.zz * 27.0).b * 2.0 - 1.0;
		if (gang.r >= 0.0 && rp.y > 0.93) c = gang * (0.28 + 2.6 * dot(c, vec3(0.3, 0.5, 0.2)));
		c *= 0.94 + w * 0.09 * near + (texture(nz, UV * 23.0).g - 0.5) * 0.07;
	} else if (UV.y < 0.75 || UV.x < 0.5) { r = 0.62; s = 0.22; c *= vec3(0.8, 0.74, 0.7); }
	else if (UV.x < 0.63 && UV.y < 0.88) { r = 0.12; s = 0.6; }
	else if (UV.x < 0.875 && UV.y < 0.875) { if (t.a < 0.68) discard; c = mix(c, vec3(0.09, 0.05, 0.03), 0.5); }
	if (cloth && !glove) {
		vec3 q0 = dFdx(VERTEX), q1 = dFdy(VERTEX); vec2 s0 = dFdx(UV), s1 = dFdy(UV);
		vec3 N = normalize(NORMAL), p1 = cross(q1, N), p0 = cross(N, q0), T = p1 * s0.x + p0 * s1.x, B = p1 * s0.y + p0 * s1.y;
		float m = inversesqrt(max(max(dot(T, T), dot(B, B)), 1e-20));
		vec2 h = texture(nm, UV).xy * 2.0 - 1.0;
		NORMAL = normalize(N + (T * h.x - B * h.y) * m * 1.25);
		c *= clamp(1.0 - dot(h, h) * 0.55, 0.5, 1.0);
	}
	if (!glove) {
		float up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y * 0.5 + 0.5, ao = ex.x * ex.x * (3.0 - 2.0 * ex.x);
		AO = mix(0.42, 1.0, up) * mix(0.25, 1.0, ao); AO_LIGHT_AFFECT = 0.0;
		c *= mix(0.72, 1.0, ao);
	}
	if (glove) {
		float k = smoothstep(1.04, 1.16, t.r / max(t.g, 0.001));
		vec3 w = texture(nz, rp.xy * 7.0 + rp.z * 5.0).rgb, f = texture(nz, rp.zy * 23.0 + rp.x * 17.0).rgb;
		c = mix(c, vec3(0.05, 0.051, 0.054) * (0.55 + w.r * 0.6 + f.g * 0.55), k);
		r = mix(r, 0.62 + f.b * 0.2, k);
	}
	if (wn > 0 || soak > 0.0) {
		vec3 a = texture(nz, rp.xy * 3.1 + rp.z * 2.3).rgb, b = texture(nz, rp.zy * 8.3 + rp.x * 5.1).rgb;
		float n = a.r * 0.5 + b.g * 0.5, wet = smoothstep(1.02 - soak, 1.18 - soak, a.r * 0.6 + b.r * 0.4 + 0.12), flesh = 0.0, hole = 0.0;
		for (int i = 0; i < wn; i++) {
			vec3 d = rp - wounds[i].xyz; float w = wounds[i].w, k = length(d) / w + (n - 0.5) * 1.1;
			hole = max(hole, 1.0 - smoothstep(0.24, 0.36, k));
			flesh = max(flesh, 1.0 - smoothstep(0.5, 0.68, k));
			wet = max(wet, (1.0 - smoothstep(1.0, 2.1, k)) * 0.95);
			float run = length(d.xz) / (w * 0.9) + (b.r - 0.5) * 1.6;
			wet = max(wet, (1.0 - smoothstep(0.5, 0.9, run)) * step(d.y, 0.0) * (1.0 - smoothstep(2.5, 7.0, -d.y / w)) * 0.9);
		}
		c = mix(c, mix(c * 0.25, vec3(0.13, 0.002, 0.002), 0.8) * (0.6 + b.b * 0.7), wet);
		c = mix(c, mix(vec3(0.3, 0.018, 0.012), vec3(0.42, 0.12, 0.06), smoothstep(0.55, 0.75, b.g)) * (0.45 + a.g), flesh);
		c = mix(c, vec3(0.018, 0.001, 0.001), hole);
		float g = max(wet, flesh); r = mix(r, 0.2 + b.g * 0.18, g); s = mix(s, 0.6, g);
	}
	ALBEDO = c; ROUGHNESS = r; SPECULAR = s;
	
}
void light() {
	float nl = dot(NORMAL, LIGHT), d = max(nl, 0.0);
	vec3 df = mix(vec3(d), vec3(max((nl + 0.2) / 1.2, 0.0), max((nl + 0.1) / 1.1, 0.0), max((nl + 0.05) / 1.05, 0.0)), sk);
	vec3 at = mix(vec3(ATTENUATION), vec3(ATTENUATION * 0.96 + 0.04 * step(0.001, ATTENUATION), ATTENUATION, ATTENUATION), sk);
	DIFFUSE_LIGHT += df * at * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW); float a = ROUGHNESS * ROUGHNESS, nh = max(dot(NORMAL, h), 0.0), k = nh * nh * (a * a - 1.0) + 1.0, f = pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	SPECULAR_LIGHT += min(a * a / (PI * k * k), 40.0) * (0.04 + 0.5 * f) * d * ATTENUATION * LIGHT_COLOR * SPECULAR_AMOUNT * 0.25;
}
