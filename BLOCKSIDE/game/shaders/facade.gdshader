shader_type spatial;
render_mode cull_back;
global uniform float night;
uniform sampler2D brick : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brick_n : hint_normal, repeat_enable;
uniform sampler2D conc : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D conc_n : hint_normal, repeat_enable;
varying flat vec4 info;
varying flat vec3 tint;
varying vec3 wpos;
varying flat vec3 wn;

float h1(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }

void vertex() {
	info = vec4(floor(COLOR.a * 15.0 + 0.5), UV2.x, UV2.y, 0.0);
	tint = COLOR.rgb;
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
	TANGENT = cross(vec3(0.0, 1.0, 0.0), NORMAL);
	BINORMAL = vec3(0.0, 1.0, 0.0);
}

float box(vec2 p, vec2 lo, vec2 hi, vec2 w) {
	vec2 a = smoothstep(lo - w, lo + w, p) * (1.0 - smoothstep(hi - w, hi + w, p));
	return a.x * a.y;
}

void fragment() {
	int st = int(info.x);
	float seed = info.y;
	vec2 bay = vec2(3.0, 3.2);
	vec2 lo = vec2(0.3, 0.28), hi = vec2(0.7, 0.8);
	float depth = 4.0;
	bool use_brick = false;
	if (st == 0) { bay = vec2(1.6, 3.7); lo = vec2(0.035, 0.12); hi = vec2(0.965, 0.985); }
	else if (st == 1) { bay = vec2(3.3, 3.6); lo = vec2(0.13, 0.28); hi = vec2(0.87, 0.84); }
	else if (st == 2) { bay = vec2(2.9, 3.2); lo = vec2(0.3, 0.26); hi = vec2(0.7, 0.8); use_brick = true; }
	else if (st == 3) { bay = vec2(3.4, 3.2); lo = vec2(0.24, 0.2); hi = vec2(0.76, 0.8); }
	else if (st == 4) { bay = vec2(4.6, 4.4); lo = vec2(0.06, 0.1); hi = vec2(0.94, 0.7); depth = 6.0; }
	else if (st == 5) { bay = vec2(3.7, 2.9); lo = vec2(0.33, 0.3); hi = vec2(0.67, 0.78); }
	else if (st == 6) { bay = vec2(5.0, 7.0); lo = vec2(0.2, 0.62); hi = vec2(0.8, 0.82); }
	float cols = max(1.0, floor(info.z / bay.x + 0.5));
	bay.x = info.z / cols;
	vec2 g = UV / bay;
	vec2 cell = floor(g);
	vec2 f = g - cell;
	vec2 fw = fwidth(g);
	float far = clamp(max(fw.x, fw.y) * 1.6 - 0.35, 0.0, 1.0);
	float win = box(f, lo, hi, fw * 0.6 + 0.001);
	float area = (hi.x - lo.x) * (hi.y - lo.y);
	win = mix(win, area, far);
	float rnd = h1(cell + seed * 17.3);
	float rnd2 = h1(cell.yx * 1.7 + seed * 5.1);
	if (st == 7) win = 0.0;

	vec2 muv = UV / 2.6;
	vec3 wall;
	vec3 nm;
	if (use_brick) { wall = texture(brick, muv).rgb * tint * 1.7; nm = texture(brick_n, muv).rgb; }
	else { wall = texture(conc, UV / 5.0).rgb * tint * 1.6; nm = texture(conc_n, UV / 5.0).rgb; }
	float rough = 0.86;
	if (st == 5) { float b = fract(UV.y * 5.0); float k = clamp(1.0 - fwidth(UV.y * 5.0), 0.0, 1.0); wall *= 1.0 - 0.32 * k * smoothstep(0.86, 1.0, b); }
	if (st == 6) { float c = sin(UV.x * 22.0); float k = clamp(1.0 - fwidth(UV.x * 5.0), 0.0, 1.0); wall *= 1.0 + 0.16 * c * k; rough = 0.55; }
	if (st == 0) { wall = tint * 0.35; rough = 0.35; }
	if (st == 1) { wall *= 1.0 - 0.22 * box(f, vec2(0.0, 0.93), vec2(1.0, 1.0), fw); }
	float grime = texture(conc, UV * vec2(0.09, 0.03) + seed).r;
	wall *= mix(0.72, 1.12, grime) * mix(0.75, 1.0, smoothstep(0.0, 2.2, UV.y + grime));
	if (st == 2 || st == 3 || st == 5) {
		float fr = box(f, lo - vec2(0.03, 0.022), hi + vec2(0.03, 0.022), fw * 0.6);
		float sill = box(f, vec2(lo.x - 0.05, lo.y - 0.05), vec2(hi.x + 0.05, lo.y - 0.012), fw * 0.6);
		wall = mix(wall, vec3(0.72, 0.7, 0.66) * mix(0.75, 1.0, rnd2), clamp(fr + sill, 0.0, 1.0) * (1.0 - far) * 0.9);
		wall *= 1.0 - 0.35 * box(f, vec2(lo.x - 0.05, lo.y - 0.13), vec2(hi.x + 0.05, lo.y - 0.05), vec2(0.03, 0.05)) * (1.0 - far);
	}
	if (st == 4) {
		float band = box(vec2(UV.x / info.z, f.y), vec2(-1.0, 0.76), vec2(2.0, 0.95), vec2(0.004));
		vec3 sc = 0.5 + 0.5 * cos(6.2831 * (seed * 3.7 + vec3(0.0, 0.33, 0.67)));
		sc = mix(vec3(0.04), sc * 0.45, step(0.35, fract(seed * 7.7)));
		wall = mix(wall * 0.55, sc, band);
	}

	vec3 V = normalize(wpos - CAMERA_POSITION_WORLD);
	vec3 T = cross(vec3(0.0, 1.0, 0.0), wn);
	vec3 d = vec3(dot(V, T), V.y, dot(V, -wn));
	d = sign(d) * max(abs(d), vec3(0.0001));
	vec2 room = bay;
	if (st == 0) room.x *= 3.0;
	vec3 p = vec3(st == 0 ? mod(UV.x, room.x) : f.x * room.x, f.y * room.y, 0.0);
	vec3 t = vec3((d.x > 0.0 ? room.x - p.x : -p.x) / d.x, (d.y > 0.0 ? room.y - p.y : -p.y) / d.y, depth / max(d.z, 0.001));
	float tm = min(t.x, min(t.y, t.z));
	vec3 q = p + d * tm;
	vec3 rc = mix(vec3(0.5, 0.45, 0.38), vec3(0.42, 0.47, 0.52), rnd2);
	vec3 ic;
	if (tm == t.z) {
		ic = rc * 0.75;
		vec2 u = q.xy / room;
		ic = mix(ic, vec3(0.16, 0.1, 0.07), box(u, vec2(0.15 + rnd * 0.3, 0.0), vec2(0.42 + rnd * 0.3, 0.62), vec2(0.01)));
		if (st == 4) { float sh = step(0.16, fract(u.y * 5.0)) * step(u.y, 0.72); ic = mix(ic, 0.25 + 0.5 * vec3(h1(floor(u * vec2(24.0, 5.0)) + seed), h1(floor(u * vec2(24.0, 5.0)) + seed + 1.0), h1(floor(u * vec2(24.0, 5.0)) + seed + 2.0)), sh * 0.8); }
	} else if (tm == t.y) { ic = d.y > 0.0 ? rc * 1.15 : vec3(0.2, 0.14, 0.1); }
	else ic = rc * 0.9;
	ic *= mix(1.0, 0.45, clamp(q.z / depth, 0.0, 1.0));
	float lit = step(st == 4 ? 0.25 : 0.62, rnd);
	float day_l = st == 4 ? 0.42 : 0.17;
	vec3 warm = mix(vec3(1.0, 0.78, 0.5), vec3(0.85, 0.92, 1.0), step(0.6, rnd2));
	vec3 inside = ic * mix(vec3(day_l), warm * lit * (st == 4 ? 1.5 : 1.1) + 0.012, night);
	float blind = st == 4 || st == 6 ? 0.0 : step(0.45, rnd2) * step(mix(hi.y, lo.y, rnd * 0.75), f.y);
	inside = mix(inside, vec3(0.55, 0.52, 0.47) * mix(0.34, 0.42 * lit + 0.02, night), blind * 0.9);
	float mull = st == 4 ? smoothstep(0.012, 0.006, abs(fract(f.x * 2.0) - 0.5) / 2.0) : (st == 0 ? 0.0 : smoothstep(0.014, 0.008, min(abs(f.x - 0.5), abs(f.y - mix(lo.y, hi.y, 0.5)))));
	mull *= 1.0 - far;
	inside = mix(inside, vec3(0.3) * mix(0.35, 0.03, night), mull);
	float fres = 0.06 + 0.94 * pow(1.0 - clamp(d.z, 0.0, 1.0), 4.0);
	vec3 glass = st == 0 ? mix(tint, vec3(0.5), 0.35) : vec3(0.03);
	ALBEDO = mix(wall, glass, win);
	EMISSION = inside * win * (1.0 - fres) * (st == 0 ? mix(0.55, 1.0, night) : 1.0);
	if (st == 4) EMISSION += wall * night * 0.8 * box(vec2(0.5, f.y), vec2(0.0, 0.78), vec2(1.0, 0.93), vec2(0.01));
	METALLIC = st == 0 ? win * 0.85 : win * 0.12;
	ROUGHNESS = mix(rough, mix(0.06, 0.4, mull), win);
	SPECULAR = mix(0.3, 0.75, win);
	NORMAL_MAP = mix(nm, vec3(0.5, 0.5, 1.0), clamp(win + far, 0.0, 1.0));
	NORMAL_MAP_DEPTH = 0.8;
}
