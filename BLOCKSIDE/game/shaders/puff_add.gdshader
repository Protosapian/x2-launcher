shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D tex : source_color;
uniform float fade = 1.0;
varying vec4 col;
void vertex() {
	float s = length(MODEL_MATRIX[0].xyz);
	float a = INSTANCE_CUSTOM.x;
	mat2 r = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	VERTEX.xy = r * VERTEX.xy;
	vec4 c = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	c.xy += VERTEX.xy * s;
	POSITION = PROJECTION_MATRIX * c;
	col = COLOR;
}
void fragment() { vec4 t = texture(tex, UV); ALBEDO = t.rgb * col.rgb; ALPHA = t.a * col.a; }
