shader_type spatial;
global uniform float wet;
uniform sampler2D tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D tex_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float pitch = 84.0;
uniform float origin = 294.0;
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
float line(float x, float c, float hw, float a) { return 1.0 - smoothstep(hw, hw + a, abs(x - c)); }
void fragment() {
	vec2 p = w.xz + origin;
	vec2 d = p - pitch * floor(p / pitch + 0.5);
	vec2 a = abs(d);
	vec2 fw = fwidth(w.xz) + 0.004;
	vec3 c = texture(tex, w.xz / 5.0).rgb;
	float big = texture(tex, w.zx / 47.0).r;
	c *= mix(0.72, 1.32, big / 0.2 * 0.5);
	float white = 0.0, yellow = 0.0;
	for (int i = 0; i < 2; i++) {
		float x = i == 0 ? d.x : d.y, ax = abs(x), z = i == 0 ? a.y : a.x, lz = i == 0 ? w.z : w.x;
		float ex = i == 0 ? fw.x : fw.y, ez = i == 0 ? fw.y : fw.x;
		if (ax < 8.0 && z > 8.0) {
			float seg = smoothstep(12.6, 12.6 + ez, z);
			c *= 1.0 - 0.13 * seg * (line(ax, 0.95, 0.25, 0.3) + line(ax, 2.55, 0.25, 0.3) + line(ax, 3.95, 0.25, 0.3) + line(ax, 5.55, 0.25, 0.3));
			yellow += line(ax, 0.16, 0.055, ex) * seg;
			white += line(ax, 3.25, 0.06, ex) * seg * smoothstep(0.5, 0.52, fract(lz / 6.0));
			white += line(ax, 6.0, 0.05, ex) * seg;
			white += line(abs(fract((z - 12.9) / 6.3) - 0.5) * 6.3, 3.15, 0.05, ez) * seg * step(6.0, ax) * step(z, 38.0);
			white += line(z, 12.2, 0.2, ez) * step(x * (i == 0 ? d.y : -d.x), 0.0) * step(ax, 7.6);
			white += smoothstep(9.0, 9.0 + ez, z) * (1.0 - smoothstep(11.2, 11.2 + ez, z)) * smoothstep(0.0, ex, abs(fract(ax / 1.1) - 0.5) * 1.1 - 0.27) * step(ax, 7.6);
		}
	}
	float wear = smoothstep(0.12, 0.24, texture(tex, w.xz / 1.7).r + 0.05);
	c = mix(c, vec3(0.68, 0.68, 0.66), clamp(white, 0.0, 1.0) * wear * 0.85);
	c = mix(c, vec3(0.66, 0.43, 0.05), clamp(yellow, 0.0, 1.0) * wear * 0.9);
	float pud = wet * smoothstep(0.42, 0.62, big * 2.4 + 0.12);
	ALBEDO = c * mix(1.0, 0.55, wet);
	ROUGHNESS = mix(mix(0.9, 0.45, wet), 0.04, pud);
	SPECULAR = mix(0.3, 0.6, wet);
	NORMAL_MAP = mix(texture(tex_n, w.xz / 5.0).rgb, vec3(0.5, 0.5, 1.0), pud);
}
