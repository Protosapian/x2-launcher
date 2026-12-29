shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying vec3 t;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float s = fract(sin(dot(o.xz, vec2(12.98, 78.2))) * 437.5);
	t = mix(vec3(0.85, 1.0, 0.8), vec3(1.25, 1.12, 0.7), s);
	VERTEX.x += sin(TIME * 1.3 + o.x + VERTEX.y * 1.7) * 0.03 * VERTEX.y * 0.4;
	VERTEX.z += cos(TIME * 1.1 + o.z + VERTEX.x * 2.1) * 0.025 * VERTEX.y * 0.4;
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * mix(vec3(dot(c.rgb, vec3(0.33))), c.rgb, 0.85) * t * 1.5;
	ALPHA = c.a; ALPHA_SCISSOR_THRESHOLD = 0.42;
	ROUGHNESS = 0.8; SPECULAR = 0.2;
	BACKLIGHT = vec3(0.3, 0.38, 0.12);
	if (!FRONT_FACING) NORMAL = -NORMAL;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
}
