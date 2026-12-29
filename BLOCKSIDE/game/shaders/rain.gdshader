shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
void vertex() {
	float s = UV2.x;
	VERTEX.y = mod(VERTEX.y - TIME * (17.0 + s * 5.0), 16.0) - 6.0 + (UV.y - 0.5) * 0.7;
}
void fragment() { ALBEDO = vec3(0.7, 0.78, 0.88); ALPHA = 0.2 * (1.0 - abs(UV.x - 0.5) * 2.0); }
