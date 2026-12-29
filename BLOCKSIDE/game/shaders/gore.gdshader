shader_type spatial;
render_mode cull_disabled;
void fragment() { ALBEDO = COLOR.rgb; ROUGHNESS = 0.22; SPECULAR = 0.6; }
