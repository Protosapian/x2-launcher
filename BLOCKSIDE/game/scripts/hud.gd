class_name HUD
extends Control

var ui: UI
var hm := 0.0
var hk := false
var red := 0.0
var dmg_dir := Vector3.ZERO
var dmg_t := 0.0
var isdead := false
var scoped := false

func _process(dt: float) -> void:
	hm = maxf(hm - dt * 4, 0)
	red = maxf(red - dt * 0.7, 0)
	dmg_t = maxf(dmg_t - dt, 0)
	gain_t = maxf(gain_t - dt, 0)
	queue_redraw()

func _txt(p: Vector2, t: String, s: int, c: Color, f: Font, al := HORIZONTAL_ALIGNMENT_LEFT, w := -1.0) -> void:
	draw_string(f, p + Vector2(1, 2), t, al, w, s, Color(0, 0, 0, 0.65 * c.a))
	draw_string(f, p, t, al, w, s, c)

func _draw() -> void:
	var p := G.player
	if not p: return
	var z := size
	var m := z / 2
	if red > 0.01:
		for i in 5:
			var w := 34.0 * (i + 1)
			draw_rect(Rect2(Vector2.ONE * w / 2 - Vector2.ONE * 17, z - Vector2.ONE * w + Vector2.ONE * 34), Color(0.6, 0, 0, red * 0.34 * (1 - i / 5.0)), false, 35)
	if isdead:
		draw_rect(Rect2(Vector2.ZERO, z), Color(0.1, 0, 0, 0.42))
		_txt(Vector2(0, m.y - 20), "YOU DIED", 110, Color(0.95, 0.9, 0.88), ui.bold, HORIZONTAL_ALIGNMENT_CENTER, z.x)
		return
	if scoped:
		var r := z.y * 0.47
		draw_rect(Rect2(0, 0, m.x - r, z.y), Color.BLACK); draw_rect(Rect2(m.x + r, 0, m.x - r, z.y), Color.BLACK)
		draw_arc(m, r + z.y * 0.16, 0, TAU, 96, Color.BLACK, z.y * 0.32)
		draw_line(m - Vector2(r, 0), m + Vector2(r, 0), Color(0, 0, 0, 0.92), 2.6); draw_line(m - Vector2(0, r), m + Vector2(0, r), Color(0, 0, 0, 0.92), 2.6)
		for i in range(1, 5): draw_line(m + Vector2(-7, i * 34), m + Vector2(7, i * 34), Color(0, 0, 0, 0.92), 2.6)
		draw_circle(m, 3.6, Color(1, 0.08, 0.04))
	elif not p.car and p.ads < 0.6 or p.tp and not p.car:
		var g: float = 5.0 + (p.d.hip * 3.0 + p.bloom * 7.0 + Vector2(p.velocity.x, p.velocity.z).length()) * (1.0 - p.ads * 0.8) if not p.d.has("tool") and p.d.kind != "melee" else 0.0
		var c := Color(1, 1, 1, 0.85)
		if g > 0:
			for q: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
				draw_line(m + q * g, m + q * (g + 8), Color(0, 0, 0, 0.45), 4); draw_line(m + q * g, m + q * (g + 8), c, 2)
		draw_circle(m, 2.6, Color(0, 0, 0, 0.45)); draw_circle(m, 1.6, c)
	if hm > 0:
		var c := Color(1, 0.2, 0.15, hm) if hk else Color(1, 1, 1, hm)
		for q: Vector2 in [Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]: draw_line(m + q * 8, m + q * (15 if not hk else 19), c, 2.5)
	if dmg_t > 0 and dmg_dir != Vector3.ZERO:
		var v := dmg_dir - p.global_position
		var a := atan2(v.x, v.z) - atan2(-G.cam.global_basis.z.x, -G.cam.global_basis.z.z)
		draw_arc(m, 120, -a - PI / 2 - 0.28, -a - PI / 2 + 0.28, 16, Color(0.95, 0.12, 0.08, dmg_t * 0.85), 7)
	var hb := Rect2(40, z.y - 58, 230, 12)
	draw_rect(hb.grow(2), Color(0, 0, 0, 0.5))
	draw_rect(Rect2(hb.position, Vector2(230 * p.hp / 100.0, 12)), Color(0.93, 0.94, 0.95) if p.hp > 35 else Color(0.95, 0.25, 0.18))
	_txt(Vector2(40, z.y - 68), "GOD MODE" if G.world.god else "HEALTH %d" % ceili(p.hp), 21, Color(1, 1, 1, 0.9), ui.semi)
	if p.car:
		var kmh := int(absf(p.car.speed) * 3.6 * 0.621)
		_txt(Vector2(z.x - 340, z.y - 62), str(kmh), 92, Color.WHITE, ui.bold, HORIZONTAL_ALIGNMENT_RIGHT, 240)
		_txt(Vector2(z.x - 92, z.y - 62), "MPH", 26, UI.DIM, ui.semi)
		var r := Rect2(z.x - 270, z.y - 46, 230, 8)
		draw_rect(r.grow(2), Color(0, 0, 0, 0.5))
		draw_rect(Rect2(r.position, Vector2(230 * clampf(p.car.hp / p.car.d.hp, 0, 1), 8)), UI.ACC)
	else:
		var nm: String = p.d.name
		if p.d.mag > 0:
			_txt(Vector2(z.x - 340, z.y - 62), "∞" if G.world.ammo else str(p.ammo), 84, Color.WHITE if p.ammo > p.d.mag * 0.25 else Color(1, 0.4, 0.3), ui.bold, HORIZONTAL_ALIGNMENT_RIGHT, 240)
			_txt(Vector2(z.x - 92, z.y - 62), "/ %d" % p.d.mag, 28, UI.DIM, ui.semi)
		_txt(Vector2(z.x - 440, z.y - 34), "Reloading" if p.reload_t > 0 else nm, 24, Color(1, 1, 1, 0.9), ui.semi, HORIZONTAL_ALIGNMENT_RIGHT, 400)
		if p.d.has("tool"): _txt(Vector2(0, z.y - 100), "Hold LMB grab   RMB freeze   E rotate   Wheel distance   R delete", 22, UI.DIM, ui.semi, HORIZONTAL_ALIGNMENT_CENTER, z.x)
		else:
			for c in G.cars:
				if not c.dead and c.global_position.distance_squared_to(p.global_position) < c.size.z * c.size.z * 0.36 + 4.0:
					var l := c.to_local(p.global_position)
					if maxf(absf(l.x) - c.size.x / 2, 0) < 2.0 and maxf(absf(l.z) - c.size.z / 2, 0) < 2.0:
						_txt(Vector2(0, z.y - 100), "F   Drive " + c.d.name, 25, Color.WHITE, ui.semi, HORIZONTAL_ALIGNMENT_CENTER, z.x)
						break
	if p.armor > 0.0:
		draw_rect(Rect2(40, z.y - 40, 234, 9), Color(0, 0, 0, 0.5)); draw_rect(Rect2(42, z.y - 38, 230 * p.armor / 100.0, 5), Color(0.35, 0.62, 0.95))
	_txt(Vector2(z.x - 340, 112 if G.wanted > 0 else 58), "$" + _num(G.cash), 34, Color(0.62, 0.9, 0.6), ui.bold, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if G.loot > 0: _txt(Vector2(z.x - 340, 142 if G.wanted > 0 else 88), "+$%s stolen" % _num(G.loot), 24, UI.ACC, ui.semi, HORIZONTAL_ALIGNMENT_RIGHT, 300)
	if gain_t > 0.0: _txt(Vector2(0, m.y + 92), "+$" + _num(gain_n), 34, Color(0.62, 0.95, 0.6, minf(gain_t * 2.0, 1.0)), ui.bold, HORIZONTAL_ALIGNMENT_CENTER, z.x)
	if G.places.objective != "": _txt(Vector2(0, 64), G.places.objective, 30, Color.WHITE, ui.semi, HORIZONTAL_ALIGNMENT_CENTER, z.x)
	var q: Dictionary = G.places.prompt
	if q.size() and not ui.shop:
		var s: String = q.txt
		if q.has("alt"): s = ("E   %s      Hold E   %s" % [q.txt, q.alt]) if q.txt != "" and q.has("tap") else "Hold E   " + q.alt
		else: s = "Hold E   " + s
		_txt(Vector2(0, z.y - 138), s, 27, Color.WHITE, ui.semi, HORIZONTAL_ALIGNMENT_CENTER, z.x)
		if G.places.prog > 0.02:
			draw_rect(Rect2(m.x - 101, z.y - 129, 202, 8), Color(0, 0, 0, 0.55)); draw_rect(Rect2(m.x - 100, z.y - 128, 200 * minf(G.places.prog, 1.0), 6), UI.ACC)
	if G.wanted > 0:
		var hid := G.unseen()
		for i in 5: _star(Vector2(z.x - 52 - i * 34, 50), 14, (UI.ACC if hid < 3.0 or fmod(hid, 0.6) < 0.35 else Color(0.55, 0.6, 0.65)) if i < G.wanted else Color(0, 0, 0, 0.4))
		if hid > 3.0:
			_txt(Vector2(z.x - 340, 34), "Losing them...", 24, Color(0.75, 0.88, 1), ui.semi, HORIZONTAL_ALIGNMENT_LEFT, 150)
			draw_rect(Rect2(z.x - 202, 74, 164, 5), Color(0, 0, 0, 0.5)); draw_rect(Rect2(z.x - 202, 74, 164 * clampf(hid / 9.0, 0, 1), 5), Color(0.6, 0.85, 1))
	_map()
	if G.cfg.show_fps:
		_txt(Vector2(z.x - 240, 172 if G.wanted else 120), "%d FPS" % Engine.get_frames_per_second(), 24, Color.WHITE, ui.semi, HORIZONTAL_ALIGNMENT_RIGHT, 200)

var gain_t := 0.0
var gain_n := 0
func _num(n: int) -> String:
	var s := str(n); var o := ""
	for i in s.length():
		if i > 0 and (s.length() - i) % 3 == 0: o += ","
		o += s[i]
	return o

func _star(c: Vector2, r: float, col: Color) -> void:
	var v := PackedVector2Array()
	for i in 10: v.append(c + Vector2(0, -r if i % 2 == 0 else -r * 0.45).rotated(i * TAU / 10))
	draw_colored_polygon(v, col)

func _map() -> void:
	var r := 92.0
	var c := Vector2(40 + r, 40 + r)
	var o := G.player.global_position
	var yw := atan2(-G.cam.global_basis.z.x, -G.cam.global_basis.z.z)
	var k := r / 115.0
	draw_circle(c, r + 3, Color(0, 0, 0, 0.55))
	draw_circle(c, r, Color(0.1, 0.115, 0.13, 0.9))
	var rot := func(w: Vector2) -> Vector2: return w.rotated(yw - PI)
	for i in City.N + 1:
		var q := G.city.road_pos(i)
		for ax in 2:
			var d := q - (o.x if ax == 0 else o.z)
			if absf(d) > 115: continue
			var h := sqrt(115.0 * 115.0 - d * d)
			var t := o.z if ax == 0 else o.x
			var a := clampf(-h, -City.HALF - t, City.HALF - t); var b := clampf(h, -City.HALF - t, City.HALF - t)
			if b <= a: continue
			var A: Vector2 = rot.call(Vector2(d, a) if ax == 0 else Vector2(a, d)); var B: Vector2 = rot.call(Vector2(d, b) if ax == 0 else Vector2(b, d))
			draw_line(c + A * k, c + B * k, Color(0.42, 0.45, 0.49), 16 * k)
	var dot := func(p: Vector3, col: Color, s: float) -> void:
		var w := Vector2(p.x - o.x, p.z - o.z)
		if w.length() < 111: draw_circle(c + rot.call(w) * k, s, col)
	for i: Array in G.places.icons:
		var w := Vector2(i[0].x - o.x, i[0].z - o.z)
		if w.length() > 104: continue
		var at: Vector2 = c + rot.call(w) * k
		if i[1] == "atm": draw_rect(Rect2(at - Vector2(3, 3), Vector2(6, 6)), i[2])
		else: _txt(at + Vector2(-30, 5), i[1], 15, i[2], ui.bold, HORIZONTAL_ALIGNMENT_CENTER, 60)
	for x in G.cars:
		if not x.dead: dot.call(x.global_position, Color(1, 0.8, 0.25) if x.has_meta("armored") else Color(0.6, 0.75, 0.95) if x.id != "police" else Color(0.3, 0.5, 1), 3.0)
	for n in G.npcs:
		if n.gang >= 0: dot.call(n.global_position, Color(1, 0.25, 0.2) if n.mad else NPCBody.GANGS[n.gang].col.lightened(0.35), 3.0)
		elif n.role in ["gang", "cop", "guard"]: dot.call(n.global_position, {gang = Color(1, 0.25, 0.2), cop = Color(0.35, 0.55, 1), guard = Color(0.4, 0.95, 0.5)}[n.role], 3.0)
	if G.jobs and G.jobs.goal != Vector3.INF:
		var w: Vector2 = rot.call(Vector2(G.jobs.goal.x - o.x, G.jobs.goal.z - o.z).limit_length(108)) * k
		draw_circle(c + w, 7, Color(0, 0, 0, 0.6)); draw_circle(c + w, 5, G.jobs.gcol)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(6, 7), c + Vector2(0, 3.5), c + Vector2(-6, 7)]), Color.WHITE)
	draw_arc(c, r, 0, TAU, 64, Color(0, 0, 0, 0.6), 2)
