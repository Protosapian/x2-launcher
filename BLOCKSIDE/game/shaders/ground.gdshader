shader_type spatial;
global uniform float wet;
uniform sampler2D side : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D side_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grass : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D sand : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D conc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D gravel : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 w; varying vec3 n; varying flat float kind; varying vec3 tint;
void vertex() { w = VERTEX; n = NORMAL; kind = floor(COLOR.a * 15.0 + 0.5); tint = COLOR.rgb; TANGENT = vec3(1.0, 0.0, 0.0); BINORMAL = vec3(0.0, 0.0, 1.0); }
void fragment() {
	vec2 uv = abs(n.y) > 0.5 ? w.xz : (abs(n.x) > 0.5 ? w.zy : w.xy);
	vec3 c; float r = 0.9;
	if (kind < 0.5) { c = texture(side, uv / 3.0).rgb * vec3(0.68, 0.665, 0.64); NORMAL_MAP = texture(side_n, uv / 3.0).rgb; r = mix(0.88, 0.4, wet); }
	else if (kind < 1.5) { c = texture(grass, uv / 4.0).rgb * mix(0.75, 1.3, texture(grass, uv / 37.0).g * 3.0); c = mix(vec3(dot(c, vec3(0.33))), c, 0.72); }
	else if (kind < 2.5) { c = texture(sand, uv / 6.0).rgb * 0.75; c *= mix(0.55, 1.0, smoothstep(-1.3, -0.7, w.y)); }
	else if (kind < 3.5) { c = texture(conc, uv / 5.0).rgb * 0.62; r = mix(0.88, 0.45, wet); }
	else if (kind < 4.5) { c = texture(gravel, uv / 4.0).rgb; }
	else { c = texture(side, uv / 1.5).rgb; }
	ALBEDO = c * tint * mix(1.0, 0.68, wet);
	ROUGHNESS = r;
	SPECULAR = 0.3;
}
