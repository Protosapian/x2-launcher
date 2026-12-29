shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform sampler2D tex : source_color, filter_linear_mipmap;
varying float v;
void vertex() {
	UV = vec2(UV.x * .5 + INSTANCE_CUSTOM.y * .5, UV.y);
	v = INSTANCE_CUSTOM.x;
	NORMAL = normalize(vec3(VERTEX.x * .12, .55, VERTEX.z * .12));
}
void fragment() {
	vec4 c = texture(tex, UV);
	ALBEDO = c.rgb * vec3(.62, .66, .5) * mix(.6, 1., v);
	vec2 px = fwidth(UV * 1024.);
	ALPHA = c.a * (1. + clamp(log2(max(px.x, px.y)), 0., 5.) * .3);
	ALPHA_SCISSOR_THRESHOLD = .42;
	ROUGHNESS = 1.;
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
}
