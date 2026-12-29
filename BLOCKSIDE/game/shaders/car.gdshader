shader_type spatial;
global uniform float night;
global uniform vec2 blink;
uniform vec3 paint : source_color = vec3(1.0);
uniform float burnt = 0.0;
varying flat float code;
void vertex() { code = floor(COLOR.a * 8.0 + 0.5); }
void fragment() {
	vec3 c = COLOR.rgb; float m = UV.x, r = UV.y; vec3 e = vec3(0.0);
	if (code > 5.5) e = vec3(0.05, 0.2, 1.0) * blink.y;
	else if (code > 4.5) e = vec3(1.0, 0.03, 0.02) * blink.x;
	else if (code > 3.5) e = vec3(1.0, 0.45, 0.01) * (0.2 + night * 1.4);
	else if (code > 2.5) e = vec3(1.0, 0.004, 0.002) * (0.1 + night * 2.0);
	else if (code > 1.5) e = vec3(1.0, 0.9, 0.7) * (0.15 + night * 3.5);
	else if (code > 0.5) { c *= paint; m = 0.35; r = 0.24; CLEARCOAT = 1.0 - burnt; CLEARCOAT_ROUGHNESS = 0.08; }
	ALBEDO = mix(c, vec3(0.003), burnt * 0.93);
	METALLIC = m * (1.0 - burnt); ROUGHNESS = mix(r, 0.95, burnt);
	EMISSION = e * (1.0 - burnt);
}
