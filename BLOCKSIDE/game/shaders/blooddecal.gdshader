shader_type spatial;
render_mode depth_draw_never, cull_back;
uniform sampler2D atlas : filter_linear_mipmap_anisotropic;
uniform float now = 0.0;
varying flat vec4 d;
void vertex() {
	d = INSTANCE_CUSTOM;
	float age = now - d.y;
	if (d.x > 1.5 && d.x < 2.5) VERTEX.xz *= mix(0.12, 1.0, 1.0 - exp(-age / 5.0));
}
void fragment() {
	vec2 cell = vec2(mod(d.x, 2.0) >= 0.99 ? 0.5 : 0.0, d.x > 1.5 ? 0.5 : 0.0);
	vec2 uv = cell + UV * 0.5;
	vec3 t = texture(atlas, uv).rgb;
	float age = now - d.y, a = t.r;
	if (d.x > 2.5) a *= 1.0 - smoothstep(0.0, 0.06, UV.y - 0.2 - age * 0.09);
	float dry = smoothstep(20.0, 90.0, age);
	ALBEDO = mix(vec3(0.2, 0.002, 0.001), vec3(0.07, 0.003, 0.002), max(dry, a * t.g * 0.75)) * (0.75 + t.g * 0.5);
	ROUGHNESS = mix(0.09 + t.g * 0.12, 0.6, dry);
	SPECULAR = 0.35;
	ALPHA = clamp(a * 1.4, 0.0, 0.97) * d.w;
}
