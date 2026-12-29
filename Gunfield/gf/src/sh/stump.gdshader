shader_type spatial;
render_mode cull_disabled;
uniform sampler2D flesh_t : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D flesh_n : hint_normal, filter_linear_mipmap, repeat_enable;
varying vec4 vc;
varying vec3 q;
uniform float sc = 1.;
void vertex() {
	vc = COLOR;
	q = VERTEX * sc;
}
void fragment() {
	vec3 c = texture(flesh_t, q.xz * 9. + q.y * 4.).rgb;
	c = mix(c, vec3(.52, .30, .13) * (.6 + c.r), vc.g * .75);
	c = mix(c, vec3(.62, .52, .40) * (.55 + c.r * .9), vc.b);
	c = mix(c, vec3(.05, .003, .004), vc.r);
	ALBEDO = c * vec3(.62, .45, .45);
	NORMAL_MAP = texture(flesh_n, q.xz * 9.).rgb;
	ROUGHNESS = .34 + vc.b * .2;
	SPECULAR = .6;
}
