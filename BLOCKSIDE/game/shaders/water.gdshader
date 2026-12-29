shader_type spatial;
uniform sampler2D nz : hint_normal, repeat_enable;
uniform vec3 deep : source_color = vec3(0.012, 0.07, 0.1);
varying vec3 w;
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
void fragment() {
	float d = max(abs(w.x), abs(w.z));
	vec3 n = texture(nz, w.xz / 9.0 + TIME * 0.02).rgb * 0.5 + texture(nz, w.zx / 23.0 - TIME * 0.012).rgb * 0.5;
	float shore = 1.0 - smoothstep(362.0, 384.0, d + sin(TIME * 0.6 + w.x * 0.05) * 1.6);
	ALBEDO = mix(deep, vec3(0.16, 0.36, 0.36), shore);
	ALPHA = mix(0.96, 0.45, shore);
	ALBEDO = mix(ALBEDO, vec3(0.85), smoothstep(0.75, 1.0, shore) * smoothstep(0.35, 0.6, n.r + 0.1) * 0.6);
	NORMAL_MAP = n; NORMAL_MAP_DEPTH = 1.6;
	ROUGHNESS = 0.08; SPECULAR = 0.6; METALLIC = 0.1;
}
