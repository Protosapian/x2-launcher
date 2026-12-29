class_name Places
extends Node3D

const SITES := {Vector2i(3, 5): ["gas", PI], Vector2i(0, 2): ["gas", PI / 2], Vector2i(6, 2): ["gas", -PI / 2], Vector2i(2, 3): ["strip", 0.0], Vector2i(4, 3): ["bank", 0.0]}
const BRANDS := [["PETRO GO", Color(0.62, 0.05, 0.03)], ["FUEL STOP", Color(0.03, 0.2, 0.5)], ["GAS & SIP", Color(0.04, 0.36, 0.16)]]

var shops: Array[Dictionary] = []
var spots: Array[Dictionary] = []
var pumps: Array[Breakable] = []
var icons: Array = []
var drill := {}
var objective := ""
var prompt := {}
var prog := 0.0
var held := false
var tick := 0.0
var safe_t := 0.0
var burnt: StandardMaterial3D
var T := Transform3D()
var out: SurfaceTool
var ins: SurfaceTool
var glow: SurfaceTool
var goods := []
var flat: StandardMaterial3D
var lit: StandardMaterial3D
var glass: StandardMaterial3D
var goods_m: StandardMaterial3D
var paint: StandardMaterial3D
var brand := 0

func _init() -> void:
	flat = StandardMaterial3D.new()
	flat.vertex_color_use_as_albedo = true
	flat.albedo_texture = G.tex("concrete.webp")
	flat.albedo_color = Color(1.7, 1.7, 1.7)
	flat.uv1_triplanar = true; flat.uv1_world_triplanar = true; flat.uv1_scale = Vector3.ONE * 0.3
	flat.roughness = 0.6
	lit = StandardMaterial3D.new()
	lit.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lit.vertex_color_use_as_albedo = true
	glass = StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.55, 0.7, 0.74, 0.16)
	glass.roughness = 0.05; glass.metallic_specular = 0.9
	goods_m = StandardMaterial3D.new()
	goods_m.vertex_color_use_as_albedo = true
	goods_m.roughness = 0.45
	goods_m.albedo_texture = G.tex("pack.png")
	paint = StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.roughness = 0.55
	burnt = StandardMaterial3D.new()
	burnt.albedo_color = Color(0.02, 0.018, 0.016)

func _ready() -> void:
	set_physics_process(false); set_process(false)

func bx(st: SurfaceTool, c: Vector3, s: Vector3, col: Color, rot := 0.0) -> void:
	var X := T * Transform3D(Basis(Vector3.UP, rot), c)
	var h := s / 2
	st.set_color(col)
	for f: Array in [[Vector3.RIGHT, Vector3.UP, Vector3.BACK], [Vector3.LEFT, Vector3.UP, Vector3.FORWARD], [Vector3.BACK, Vector3.UP, Vector3.LEFT], [Vector3.FORWARD, Vector3.UP, Vector3.RIGHT], [Vector3.UP, Vector3.BACK, Vector3.RIGHT], [Vector3.DOWN, Vector3.BACK, Vector3.LEFT]]:
		var n: Vector3 = f[0]; var u: Vector3 = f[1]; var v: Vector3 = f[2]
		st.set_normal(X.basis * n)
		for k: Vector2 in [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(1, -1)]:
			st.add_vertex(X * ((n + u * k.x + v * k.y) * h))

func wall(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	bx(st, c, s, col)
	solid(c, s)

func solid(c: Vector3, s: Vector3) -> void:
	G.city._col(T * c, s, T.basis.get_euler().y)

func sign_(t: String, c: Vector3, px := 0.011, col := Color(1, 0.97, 0.9), rot := 0.0, reach := 130.0) -> void:
	var l := Label3D.new()
	l.text = t
	l.font = load("res://fonts/BarlowCondensed-Bold.ttf")
	l.font_size = 96; l.pixel_size = px; l.outline_size = 0
	l.modulate = col; l.shaded = false
	l.transform = T * Transform3D(Basis(Vector3.UP, rot), c)
	l.visibility_range_end = reach
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	add_child(l)

func pane(c: Vector3, s: Vector3, kind := "glass", hp := 1.0) -> Breakable:
	var m := BoxMesh.new()
	m.size = s; m.material = glass
	var b := Breakable.make(kind, s, m, hp)
	b.transform = T * Transform3D(Basis(), c)
	b.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	return b

func lamp(c: Vector3, r: float, e: float, col := Color(1.0, 0.95, 0.85)) -> void:
	var l := OmniLight3D.new()
	l.position = T * c
	l.omni_range = r; l.light_energy = e; l.light_color = col; l.omni_attenuation = 0.8
	l.distance_fade_enabled = true; l.distance_fade_begin = 55.0; l.distance_fade_length = 20.0
	add_child(l)

func begin() -> void:
	out = SurfaceTool.new(); out.begin(Mesh.PRIMITIVE_TRIANGLES)
	glow = SurfaceTool.new(); glow.begin(Mesh.PRIMITIVE_TRIANGLES)

func mesh(st: SurfaceTool, m: Material, reach := 0.0) -> void:
	st.index()
	var a := st.commit()
	if a.get_surface_count() == 0: return
	var mi := MeshInstance3D.new()
	mi.mesh = a; mi.material_override = m
	mi.visibility_range_end = reach
	if m == lit: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func stock() -> void:
	if goods.is_empty(): return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var b := BoxMesh.new(); b.material = goods_m
	mm.mesh = b
	mm.instance_count = goods.size()
	for i in goods.size():
		mm.set_instance_transform(i, goods[i][0]); mm.set_instance_color(i, goods[i][1])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.set_meta("range", 10)
	mi.visibility_range_end = 48.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	goods = []

func shelf(c: Vector3, along: float, face: Vector3, rows: int, y0: float, dy: float, dim := 1.0) -> void:
	var r := G.city.rng
	var a := Vector3(face.z, 0, face.x).abs()
	for k in rows:
		var x := -along / 2 + 0.08
		var hue := pick_hue(r)
		while x < along / 2 - 0.08:
			var w := r.randf_range(0.09, 0.2); var h := r.randf_range(0.14, dy * 0.8)
			if r.randf() < 0.3: hue = pick_hue(r)
			if r.randf() < 0.93:
				var s := a * w + face.abs() * 0.2 + Vector3.UP * h
				var col := (Color.from_hsv(hue, r.randf_range(0.55, 0.9), r.randf_range(0.3, 0.75)) if r.randf() < 0.75 else Color(0.8, 0.78, 0.72)) * dim
				goods.append([T * Transform3D(Basis().scaled(s * 0.94), c + a * (x + w / 2) + Vector3.UP * (y0 + k * dy + h / 2)), col])
			x += w

func pick_hue(r: RandomNumberGenerator) -> float:
	return [0.0, 0.01, 0.04, 0.09, 0.13, 0.33, 0.58, 0.62][r.randi() % 8]

func store(c: Vector3, w: float, d: float, nm: String, kind: String, col: Color) -> Dictionary:
	var save := T
	T = T * Transform3D(Basis(), c + Vector3(0, City.WALK, 0))
	ins = SurfaceTool.new(); ins.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := 3.7
	var ww := Color(0.62, 0.6, 0.56); var iw: Color = {mart = Color(0.62, 0.6, 0.53), guns = Color(0.42, 0.39, 0.32), jewel = Color(0.4, 0.34, 0.32)}[kind]; var dk := Color(0.07, 0.075, 0.08)
	var F := d / 2
	wall(out, Vector3(-w / 2 + 0.1, h / 2, 0), Vector3(0.2, h, d), ww); wall(out, Vector3(w / 2 - 0.1, h / 2, 0), Vector3(0.2, h, d), ww)
	wall(out, Vector3(0, h / 2, -F + 0.1), Vector3(w - 0.4, h, 0.2), ww)
	wall(out, Vector3(0, h + 0.15, 0), Vector3(w + 0.3, 0.3, d + 0.3), Color(0.3, 0.3, 0.31))
	bx(out, Vector3(0, h + 0.2, F + 0.28), Vector3(w + 0.3, 1.15, 0.3), col)
	bx(glow, Vector3(0, h - 0.42, F + 0.3), Vector3(w + 0.2, 0.07, 0.3), Color(1.0, 0.95, 0.8))
	wall(out, Vector3(0, h - 0.4, F - 0.1), Vector3(w - 0.4, 0.8, 0.18), dk)
	for s: float in [-1.0, 1.0]:
		var ln := w / 2 - 1.4
		var mx := s * (1.2 + ln / 2)
		wall(out, Vector3(mx, 0.25, F - 0.1), Vector3(ln, 0.5, 0.2), col * 0.8)
		wall(out, Vector3(s * 1.25, h / 2, F - 0.1), Vector3(0.1, h, 0.16), dk)
		var n := 2 if ln > 3.5 else 1
		for i in n:
			var pw := ln / n
			pane(Vector3(s * (1.25 + pw * (i + 0.5)), 1.7, F - 0.1), Vector3(pw - 0.08, 2.4, 0.03))
			bx(out, Vector3(s * (1.25 + pw * (i + 1)), 1.7, F - 0.1), Vector3(0.08, 2.4, 0.12), dk)
	var ta: Color = {mart = Color(0.5, 0.49, 0.45), guns = Color(0.17, 0.11, 0.07), jewel = Color(0.36, 0.3, 0.24)}[kind]
	var tb: Color = {mart = Color(0.38, 0.38, 0.37), guns = Color(0.14, 0.09, 0.055), jewel = Color(0.2, 0.15, 0.12)}[kind]
	var nx := int(w); var nz := int(d) if kind != "guns" else 1
	for i in nx:
		for k in nz: bx(ins, Vector3((i + 0.5) * (w - 0.3) / nx - w / 2 + 0.15, 0.012, (k + 0.5) * (d - 0.3) / nz - d / 2 + 0.15), Vector3((w - 0.3) / nx - 0.02, 0.02, (d - 0.3) / nz - 0.02), ta if (i + k) % 2 else tb)
	bx(ins, Vector3(0, h - 0.06, 0), Vector3(w - 0.4, 0.06, d - 0.4), Color(0.5, 0.5, 0.49))
	for i in range(1, int(w / 1.2)): bx(ins, Vector3(-w / 2 + i * 1.2, h - 0.092, 0), Vector3(0.03, 0.01, d - 0.4), Color(0.3, 0.3, 0.3))
	for i in range(1, int(d / 1.2)): bx(ins, Vector3(0, h - 0.092, -d / 2 + i * 1.2), Vector3(w - 0.4, 0.01, 0.03), Color(0.3, 0.3, 0.3))
	bx(ins, Vector3(0, 0.02, F - 1.1), Vector3(2.0, 0.03, 1.2), dk)
	for x: float in [-w / 4, w / 4]:
		for z: float in [-d / 4, d / 4]: bx(glow, Vector3(x, h - 0.1, z), Vector3(1.6, 0.03, 0.5), Color(1.0, 0.98, 0.92))
		lamp(Vector3(x, h - 0.7, 0), maxf(w * 0.55, 6.5), {mart = 0.75, guns = 2.0, jewel = 1.5}[kind])
	bx(ins, Vector3(0, 1.0, -F + 0.23), Vector3(w - 0.5, 0.12, 0.03), col); bx(ins, Vector3(-w / 2 + 0.23, 1.0, 0), Vector3(0.03, 0.12, d - 0.5), col); bx(ins, Vector3(w / 2 - 0.23, 1.0, 0), Vector3(0.03, 0.12, d - 0.5), col)
	bx(ins, Vector3(-w / 2 + 0.215, h / 2, 0), Vector3(0.02, h, d - 0.4), iw); bx(ins, Vector3(w / 2 - 0.215, h / 2, 0), Vector3(0.02, h, d - 0.4), iw); bx(ins, Vector3(0, h / 2, -F + 0.215), Vector3(w - 0.4, h, 0.02), iw)
	var sh := {kind = kind, name = nm, money = 0, clerks = [], people = [], state = "", t = 0.0, near = false, inside = false, alarm = 0.0, cases = [], w = w, d = d}
	var cl: Array = []
	var till := Vector3.ZERO; var buy := Vector3.ZERO
	var wood := Color(0.2, 0.12, 0.07)
	match kind:
		"mart":
			var x0 := w / 2 - 2.5
			wall(ins, Vector3(x0, 0.52, 1.3), Vector3(0.75, 1.04, 4.0), col * 0.7); bx(ins, Vector3(x0, 1.06, 1.3), Vector3(0.9, 0.05, 4.15), Color(0.55, 0.53, 0.5))
			till = Vector3(x0, 1.09, 1.9); buy = Vector3(x0 - 1.0, 1.0, 1.9)
			cl = [[Vector3(x0 + 1.15, 0, 1.9), PI / 2]]
			bx(ins, Vector3(w / 2 - 0.4, 1.5, 1.3), Vector3(0.3, 1.9, 3.8), wood); shelf(Vector3(w / 2 - 0.62, 0, 1.3), 3.7, Vector3.RIGHT, 4, 0.75, 0.42)
			shelf(Vector3(x0 - 0.2, 0, 0.1), 1.2, Vector3.RIGHT, 1, 1.09, 0.3)
			for gx: float in [-w * 0.34, -w * 0.17]:
				var gl := d - 5.2
				solid(Vector3(gx, 0.75, -0.2), Vector3(0.7, 1.5, gl))
				bx(ins, Vector3(gx, 0.75, -0.2), Vector3(0.06, 1.5, gl), Color(0.6, 0.6, 0.6)); bx(ins, Vector3(gx, 0.08, -0.2), Vector3(0.72, 0.16, gl), dk)
				for k in 3: bx(ins, Vector3(gx, 0.2 + k * 0.44, -0.2), Vector3(0.7, 0.03, gl), Color(0.7, 0.7, 0.7))
				for s: float in [-1.0, 1.0]: shelf(Vector3(gx + s * 0.2, 0, -0.2), gl, Vector3(s, 0, 0), 3, 0.22, 0.44)
			var fl := w - 5.0
			solid(Vector3(-1.8, 1.15, -F + 0.6), Vector3(fl, 2.3, 0.75)); bx(ins, Vector3(-1.8, 1.15, -F + 0.35), Vector3(fl, 2.3, 0.2), Color(0.75, 0.77, 0.8)); bx(ins, Vector3(-1.8, 2.3, -F + 0.6), Vector3(fl, 0.2, 0.75), dk); bx(ins, Vector3(-1.8, 0.1, -F + 0.6), Vector3(fl, 0.2, 0.75), dk)
			bx(glow, Vector3(-1.8, 2.16, -F + 0.7), Vector3(fl, 0.05, 0.1), Color(0.75, 0.9, 1.0))
			shelf(Vector3(-1.8, 0, -F + 0.6), fl, Vector3.BACK, 4, 0.24, 0.47)
			for k in 4: bx(ins, Vector3(-1.8, 0.22 + k * 0.47, -F + 0.6), Vector3(fl, 0.02, 0.5), Color(0.6, 0.62, 0.64))
			for k in int(fl / 0.95) + 1: bx(ins, Vector3(-1.8 - fl / 2 + k * fl / int(fl / 0.95), 1.15, -F + 0.96), Vector3(0.05, 2.1, 0.05), dk)
			sh.money = 420
		"guns":
			wall(ins, Vector3(0, 0.5, -F + 2.4), Vector3(w - 3.4, 1.0, 0.7), wood); bx(ins, Vector3(0, 1.03, -F + 2.4), Vector3(w - 3.2, 0.06, 0.85), Color(0.26, 0.24, 0.22))
			till = Vector3(2.2, 1.06, -F + 2.4); buy = Vector3(1.6, 1.0, -F + 3.4)
			cl = [[Vector3(2.2, 0, -F + 1.3), PI]]
			bx(ins, Vector3(0, 1.9, -F + 0.26), Vector3(w - 1.0, 2.0, 0.06), Color(0.55, 0.5, 0.41)); bx(ins, Vector3(-w / 2 + 0.26, 1.7, 0), Vector3(0.06, 1.7, d - 2.4), Color(0.55, 0.5, 0.41))
			for x: float in [-w / 4, w / 4]: lamp(Vector3(x, 2.7, -F + 1.8), 7.0, 1.6, Color(1.0, 0.9, 0.72))
			bx(glow, Vector3(0, 2.98, -F + 0.5), Vector3(w - 1.2, 0.04, 0.1), Color(1, 0.95, 0.82))
			var ids: Array = Data.GUN_ORDER.filter(func(k: String) -> bool: return Data.GUNS[k].slot in [3, 4, 5, 6])
			for i in ids.size():
				var g := Gun.make(ids[i])
				var back := i < 8
				var p := Vector3(-w / 2 + 1.6 + (i % 4) * (w - 2.6) / 4.0 + 0.6, 2.45 - (i / 4) * 0.62, -F + 0.36) if back else Vector3(-w / 2 + 0.36, 2.25 - ((i - 8) / 3) * 0.6, -d * 0.28 + ((i - 8) % 3) * d * 0.24)
				g.transform = T * Transform3D(Basis(Vector3.UP, -PI / 2 if back else 0.0), p)
				for q: GeometryInstance3D in g.find_children("*", "GeometryInstance3D", true, false): q.visibility_range_end = 24.0; q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(g)
			for i in 3:
				wall(ins, Vector3(w / 2 - 0.7, 0.45, -1.0 + i * 1.6), Vector3(0.7, 0.9, 1.1), Color(0.14, 0.17, 0.1)); shelf(Vector3(w / 2 - 0.7, 0, -1.0 + i * 1.6), 1.0, Vector3.LEFT, 1, 0.9, 0.3, 0.5)
			sh.money = 900
		"jewel":
			wall(ins, Vector3(0, 0.5, -F + 1.9), Vector3(w - 4.0, 1.0, 0.6), wood); bx(ins, Vector3(0, 1.03, -F + 1.9), Vector3(w - 3.8, 0.05, 0.75), Color(0.7, 0.62, 0.45))
			till = Vector3(1.6, 1.06, -F + 1.9); buy = Vector3(1.6, 1.0, -F + 2.9)
			cl = [[Vector3(1.6, 0, -F + 1.0), PI]]
			for i in 6:
				var p := Vector3((-1.0 if i % 2 else 1.0) * (w / 2 - 1.5), 0, -F + 3.2 + (i / 2) * 2.5)
				wall(ins, p + Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 0.75), wood * 0.7); bx(ins, p + Vector3(0, 0.91, 0), Vector3(1.24, 0.03, 0.7), Color(0.55, 0.52, 0.5))
				bx(glow, p + Vector3(0, 1.22, -0.32), Vector3(1.2, 0.02, 0.03), Color(1, 0.95, 0.8))
				var b := pane(p + Vector3(0, 1.08, 0), Vector3(1.28, 0.32, 0.73), "case")
				b.shop = sh
				var gems := []
				for k in 14:
					var m := MeshInstance3D.new(); m.mesh = gem()
					m.transform = T * Transform3D(Basis(Vector3.UP, randf() * TAU), p + Vector3(-0.5 + (k % 7) * 0.166, 0.96, -0.15 + (k / 7) * 0.3))
					m.visibility_range_end = 20.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
					add_child(m); gems.append(m)
				sh.cases.append({b = b, gems = gems, taken = false})
				var cs: Dictionary = sh.cases[-1]
				spots.append({p = T * (p + Vector3(0, 1, 0)), r = 1.8, txt = "Grab the jewellery", hold = 0.7, ok = func() -> bool: return b.busted and not cs.taken, cb = func() -> void: _gems(cs)})
			sh.money = 500
	bx(ins, till + Vector3(0, 0.1, 0), Vector3(0.4, 0.2, 0.4), dk); bx(ins, till + Vector3(0, 0.3, 0), Vector3(0.3, 0.22, 0.06), dk, cl[0][1]); bx(glow, till + Basis(Vector3.UP, cl[0][1]) * Vector3(0, 0.3, 0.035) * Vector3(1, 1, 1), Vector3(0.24, 0.16, 0.01), Color(0.3, 0.7, 0.95), cl[0][1])
	sh.full = sh.money
	sh.xf = T
	sh.posts = cl
	sh.till = T * till
	sh.door = T * Vector3(0, 0, F - 1.0); sh.away = T * Vector3(0, 0, F + 5.0)
	sign_(nm, Vector3(0, h + 0.2, F + 0.45))
	mesh(ins, paint, 95.0)
	stock()
	spots.append({p = T * buy, r = 1.7, txt = "Buy", alt = "Rob the register", hold = 2.6, ok = func() -> bool: return sh.money > 0 or serving(sh), tap = func() -> void: _buy(sh), cb = func() -> void: _till(sh)})
	shops.append(sh)
	T = save
	return sh

var _gem: Mesh
func gem() -> Mesh:
	if _gem: return _gem
	var t := TorusMesh.new(); t.inner_radius = 0.034; t.outer_radius = 0.05; t.rings = 14; t.ring_segments = 6
	var m := StandardMaterial3D.new(); m.albedo_color = Color(1.0, 0.72, 0.25); m.metallic = 1.0; m.roughness = 0.2; m.emission_enabled = true; m.emission = Color(0.35, 0.24, 0.08)
	t.material = m; _gem = t
	return t

func atm(c: Vector3, rot := 0.0) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var save := T
	T = Transform3D()
	bx(st, Vector3(0, 0, 0), Vector3(0.8, 1.75, 0.6), Color(0.1, 0.22, 0.38)); bx(st, Vector3(0, 0.62, 0.32), Vector3(0.74, 0.34, 0.06), Color(0.7, 0.72, 0.74)); bx(st, Vector3(0, 0.02, 0.34), Vector3(0.66, 0.06, 0.2), Color(0.3, 0.32, 0.34)); bx(st, Vector3(0, -0.3, 0.31), Vector3(0.4, 0.05, 0.04), Color(0.02, 0.02, 0.02))
	st.set_material(flat)
	var gl := SurfaceTool.new(); gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	bx(gl, Vector3(-0.08, 0.28, 0.31), Vector3(0.42, 0.3, 0.02), Color(0.25, 0.65, 0.95)); bx(gl, Vector3(0, 0.62, 0.355), Vector3(0.3, 0.12, 0.01), Color(0.1, 0.6, 0.25))
	gl.set_material(lit)
	var m := st.commit(); gl.commit(m)
	T = save
	var b := Breakable.make("atm", Vector3(0.8, 1.75, 0.62), m, 150.0)
	b.transform = T * Transform3D(Basis(Vector3.UP, rot), c + Vector3(0, City.WALK + 0.88, 0))
	add_child(b)
	spots.append({p = b.global_position if b.is_inside_tree() else b.position, r = 1.7, txt = "Crack the ATM", hold = 6.0, snd = "drill", ok = func() -> bool: return not b.busted, cb = func() -> void: b.bust(b.global_position, G.player)})
	icons.append([b.position, "atm", Color(0.3, 0.8, 0.45)])

func pump(c: Vector3, col: Color) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var save := T
	T = Transform3D()
	bx(st, Vector3(0, -0.05, 0), Vector3(0.55, 1.7, 0.95), Color(0.66, 0.66, 0.66)); bx(st, Vector3(0, 0.9, 0), Vector3(0.6, 0.28, 1.0), col); bx(st, Vector3(0, -0.8, 0), Vector3(0.6, 0.2, 1.0), Color(0.08, 0.08, 0.08))
	for s: float in [-1.0, 1.0]:
		bx(st, Vector3(s * 0.29, 0.05, 0.28), Vector3(0.06, 0.34, 0.09), Color(0.05, 0.05, 0.05)); bx(st, Vector3(s * 0.33, 0.18, 0.28), Vector3(0.08, 0.07, 0.22), col); bx(st, Vector3(s * 0.32, -0.3, 0.34), Vector3(0.035, 0.8, 0.035), Color(0.03, 0.03, 0.03)); bx(st, Vector3(s * 0.28, 0.0, -0.22), Vector3(0.02, 0.5, 0.34), col * 0.8)
	st.set_material(flat)
	var gl := SurfaceTool.new(); gl.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]: bx(gl, Vector3(s * 0.281, 0.48, 0), Vector3(0.01, 0.24, 0.6), Color(0.35, 0.75, 0.6))
	gl.set_material(lit)
	var m := st.commit(); gl.commit(m)
	T = save
	var b := Breakable.make("pump", Vector3(0.6, 2.0, 1.0), m, 70.0)
	b.transform = T * Transform3D(Basis(), c + Vector3(0, City.WALK + 1.15, 0))
	add_child(b)
	pumps.append(b)
	spots.append({p = b.position, r = 4.2, car = true, txt = "Repair and respray  $80", hold = 1.2, ok = func() -> bool: return not b.busted, cb = _respray})

func build(_b: Vector2i, kind: String, c: Vector3, rot: float) -> void:
	T = Transform3D(Basis(Vector3.UP, rot), c)
	begin()
	var y := City.WALK
	var white := Color(0.8, 0.8, 0.79)
	match kind:
		"gas":
			var br: Array = BRANDS[brand % 3]; brand += 1
			store(Vector3(0, 0, -14), 17, 11, br[0] + " MART", "mart", br[1])
			bx(out, Vector3(0, 5.6, 12), Vector3(21, 0.9, 12), white); bx(out, Vector3(0, 5.6, 12), Vector3(21.1, 0.45, 12.1), br[1]); solid(Vector3(0, 5.6, 12), Vector3(21, 0.9, 12))
			for x: float in [-6.0, 6.0]:
				for z: float in [9.0, 15.0]: bx(glow, Vector3(x, 5.13, z), Vector3(2.2, 0.04, 0.8), Color(1, 0.98, 0.92))
				bx(out, Vector3(x, y + 0.09, 12), Vector3(1.3, 0.18, 7.6), Color(0.6, 0.6, 0.58)); solid(Vector3(x, y + 0.09, 12), Vector3(1.3, 0.18, 7.6))
				for z: float in [8.7, 15.3]: wall(out, Vector3(x, 2.6, z), Vector3(0.35, 5.2, 0.35), white)
				for z: float in [10.4, 13.6]: pump(Vector3(x, 0.12, z), br[1])
				lamp(Vector3(x, 4.6, 12), 11.0, 1.1)
			for s: float in [0.0, PI]: sign_(br[0], Vector3(0, 5.6, 12) + Basis(Vector3.UP, s) * Vector3(0, 0, 6.08), 0.0085, Color.WHITE, s, 160.0)
			wall(out, Vector3(25, 4, 26), Vector3(0.35, 8, 0.35), Color(0.3, 0.3, 0.3)); bx(out, Vector3(25, 7.4, 26), Vector3(0.4, 3.6, 3.2), br[1]); bx(out, Vector3(25, 6.4, 26), Vector3(0.44, 1.3, 2.8), Color(0.03, 0.03, 0.03))
			for s: float in [-1.0, 1.0]:
				sign_(br[0], Vector3(25 + s * 0.23, 8.4, 26), 0.0062, Color.WHITE, s * PI / 2, 200.0); sign_("3.49", Vector3(25 + s * 0.24, 6.4, 26), 0.012, Color(1, 0.75, 0.15), s * PI / 2, 160.0)
			atm(Vector3(6.6, 0, -8.1))
			for i in 3: G.city._put("trash", _b, T * Transform3D(Basis(), Vector3(-7 + i * 6.2, y, -7.8 if i < 2 else 12)))
			G.city._put("dumpster", _b, T * Transform3D(Basis(), Vector3(-14, y, -18))); solid(Vector3(-14, y + 0.65, -18), Vector3(1.9, 1.3, 1.2))
			for i in 5: G.city._tree(T * Vector3(-26 + i * 13, y, -26), _b)
			icons.append([T * Vector3(0, 0, 0), "GAS", br[1].lightened(0.45)])
		"strip":
			var L := [["QUICK STOP", "mart", Color(0.6, 0.18, 0.03)], ["GOLD & CO", "jewel", Color(0.08, 0.08, 0.1)], ["IRONSIDE GUNS", "guns", Color(0.1, 0.16, 0.08)], ["CORNER MART", "mart", Color(0.05, 0.25, 0.42)]]
			for i in 4:
				store(Vector3(-21.6 + i * 14.4, 0, -14), 14.2, 12, L[i][0], L[i][1], L[i][2])
			icons.append([T * Vector3(0, 0, -14), "SHOPS", Color(0.98, 0.72, 0.36)])
			G.city._slab(T * Vector3(0, y / 2 + 0.01, 14), Vector3(56, y, 26), 4, Color(0.6, 0.6, 0.62))
			for r in 2:
				for i in 15:
					G.city._slab(T * Vector3(-23.8 + i * 3.4, y + 0.014, 6.5 + r * 15), Vector3(0.12, 0.004, 5.4), 3, Color(1.5, 1.5, 1.5))
			atm(Vector3(-7.2, 0, -7.3)); atm(Vector3(14.4, 0, -7.3))
			for i in 4: G.city._put("dumpster", _b, T * Transform3D(Basis(), Vector3(-20 + i * 13, y, -24))); solid(Vector3(-20 + i * 13, y + 0.65, -24), Vector3(1.9, 1.3, 1.2))
			for x: float in [-28.0, 28.0]:
				for z: float in [2.0, 13.0, 24.0]: G.city._tree(T * Vector3(x, y, z), _b)
		"bank": _bank(_b)
	mesh(out, flat); mesh(glow, lit, 260.0)

func _bank(b: Vector2i) -> void:
	var y := City.WALK
	var st := Color(0.72, 0.69, 0.62); var dk := Color(0.09, 0.08, 0.07); var gold := Color(0.6, 0.45, 0.18)
	G.city._building(T * Vector3(0, 0, -21.5), 56, 14, 70, 1, Color(0.62, 0.6, 0.56), b)
	T = T * Transform3D(Basis(), Vector3(0, y, -2))
	ins = SurfaceTool.new(); ins.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := 28.0; var d := 20.0; var h := 6.5; var F := d / 2
	wall(out, Vector3(-w / 2, h / 2, 0), Vector3(0.5, h, d), st); wall(out, Vector3(w / 2, h / 2, 0), Vector3(0.5, h, d), st); wall(out, Vector3(0, h / 2, -F), Vector3(w, h, 0.5), st)
	wall(out, Vector3(0, h + 0.5, 0.8), Vector3(w + 1.4, 1.0, d + 3.0), st); bx(out, Vector3(0, h + 1.3, 0.8), Vector3(w + 0.6, 0.6, d + 2.2), st * 0.85); bx(out, Vector3(0, h + 0.5, F + 2.32), Vector3(w * 0.7, 0.75, 0.06), dk)
	for s: float in [-1.0, 1.0]:
		wall(out, Vector3(s * 12.6, h / 2, F), Vector3(2.6, h, 0.5), st); wall(out, Vector3(s * 2.0, h / 2, F), Vector3(0.6, h, 0.5), st)
		wall(out, Vector3(s * 6.8, 0.4, F), Vector3(9.2, 0.8, 0.5), st)
		for i in 3: pane(Vector3(s * (3.8 + i * 3.0), 2.55, F), Vector3(2.8, 3.4, 0.04)); bx(out, Vector3(s * (2.3 + i * 3.0), 2.55, F), Vector3(0.14, 3.5, 0.2), dk)
	wall(out, Vector3(0, 5.4, F), Vector3(w - 0.5, 2.2, 0.48), st)
	wall(out, Vector3(0, 3.6, F), Vector3(3.6, 1.5, 0.46), st)
	for i in 6:
		var x := -11.5 + i * 4.6
		var cy := CylinderMesh.new(); cy.top_radius = 0.42; cy.bottom_radius = 0.48; cy.height = h; cy.radial_segments = 18; cy.rings = 1
		var mi := MeshInstance3D.new(); mi.mesh = cy; mi.material_override = _stone()
		mi.transform = T * Transform3D(Basis(), Vector3(x, h / 2, F + 1.7)); add_child(mi)
		G.city._cyl(T * Vector3(x, 0, F + 1.7), 0.46, h)
	bx(out, Vector3(0, -0.03, F + 1.4), Vector3(w + 1.6, 0.1, 3.2), st * 0.9)
	sign_("BLOCKSIDE SAVINGS BANK", Vector3(0, h + 0.5, F + 2.38), 0.0085, Color(1, 0.86, 0.55), 0.0, 220.0)
	for i in 14:
		for k in 10: bx(ins, Vector3(-13 + i * 2.0, 0.012, -9 + k * 2.0), Vector3(1.97, 0.02, 1.97), Color(0.55, 0.52, 0.46) if (i + k) % 2 else Color(0.2, 0.17, 0.15))
	bx(ins, Vector3(0, h - 0.06, 0), Vector3(w - 0.5, 0.06, d - 0.5), Color(0.75, 0.73, 0.68))
	for s: float in [-1.0, 1.0]: bx(ins, Vector3(s * (w / 2 - 0.27), 0.7, 0), Vector3(0.04, 1.4, d - 0.5), Color(0.24, 0.14, 0.08)); bx(ins, Vector3(s * (w / 2 - 0.27), 1.43, 0), Vector3(0.07, 0.06, d - 0.5), gold)
	for x: float in [-8.0, 0.0, 8.0]:
		for z: float in [-5.0, 4.0]: bx(glow, Vector3(x, h - 0.1, z), Vector3(2.2, 0.04, 0.9), Color(1, 0.94, 0.82))
		lamp(Vector3(x, h - 1.4, 1.5), 11.0, 0.9, Color(1, 0.9, 0.75))
	var wood := Color(0.24, 0.13, 0.07)
	wall(ins, Vector3(-3.0, 0.55, -1.5), Vector3(13, 1.1, 0.8), wood); bx(ins, Vector3(-3.0, 1.13, -1.5), Vector3(13.2, 0.06, 1.0), Color(0.5, 0.47, 0.42))
	for i in 5: bx(ins, Vector3(-9.4 + i * 3.2, 1.75, -1.3), Vector3(0.12, 1.2, 0.12), gold)
	for i in 4: pane(Vector3(-7.8 + i * 3.2, 1.95, -1.3), Vector3(3.0, 0.9, 0.04))
	for i in 3: wall(ins, Vector3(-11.6, 0.4, 2.0 + i * 2.6), Vector3(1.6, 0.8, 0.8), wood); bx(ins, Vector3(-11.6, 1.05, 2.0 + i * 2.6), Vector3(0.6, 0.4, 0.05), dk)
	for i in 5: bx(ins, Vector3(-6 + i * 1.8, 0.5, 1.6), Vector3(0.07, 1.0, 0.07), gold); bx(ins, Vector3(-5.1 + i * 1.8, 0.85, 1.6), Vector3(1.8, 0.05, 0.03), Color(0.45, 0.03, 0.04)) if i < 4 else null
	var vw := Color(0.34, 0.35, 0.37)
	wall(ins, Vector3(4.6, 1.7, -4.4), Vector3(2.2, 3.4, 0.5), vw); wall(ins, Vector3(11.3, 1.7, -4.4), Vector3(4.6, 3.4, 0.5), vw); wall(ins, Vector3(7.35, 3.1, -4.4), Vector3(3.4, 0.6, 0.5), vw); wall(ins, Vector3(3.6, 1.7, -7.2), Vector3(0.4, 3.4, 5.2), vw); wall(ins, Vector3(8.7, 3.5, -7.0), Vector3(10.4, 0.2, 5.6), vw)
	lamp(Vector3(8.5, 2.8, -7.2), 7.0, 1.0, Color(0.85, 0.92, 1.0)); bx(glow, Vector3(8.5, 3.36, -7.2), Vector3(3, 0.04, 0.3), Color(0.9, 0.97, 1.0))
	var sh := {kind = "bank", name = "Bank", money = 1200, full = 1200, clerks = [], people = [], state = "", t = 0.0, near = false, inside = false, alarm = 0.0, cases = [], w = w, d = d, xf = T, open = false, cash = []}
	sh.posts = [[Vector3(-6.2, 0, -2.6), PI], [Vector3(-1.4, 0, -2.6), PI]]
	sh.guards = [[Vector3(3.6, 0, 7.6), 0.0], [Vector3(-8.6, 0, 6.6), -1.2]]
	sh.till = T * Vector3(-1.4, 1.2, -1.5); sh.door = T * Vector3(0, 0, F - 1.2); sh.away = T * Vector3(0, 0, F + 7)
	var vs := SurfaceTool.new(); vs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var save := T
	T = Transform3D()
	bx(vs, Vector3(0.98, 0, 0), Vector3(1.94, 2.75, 0.34), Color(0.42, 0.44, 0.47)); bx(vs, Vector3(0.98, 0, 0.2), Vector3(1.6, 2.4, 0.08), Color(0.3, 0.32, 0.35))
	for i in 4: bx(vs, Vector3(0.98, 0, 0.32), Vector3(0.9, 0.06, 0.06), Color(0.75, 0.7, 0.55), 0.0) if i == 0 else bx(vs, Vector3(0.98, 0, 0.32), Vector3(0.06, 0.9, 0.06), Color(0.75, 0.7, 0.55))
	bx(vs, Vector3(0.98, 0, 0.27), Vector3(0.24, 0.24, 0.14), Color(0.6, 0.56, 0.45)); bx(vs, Vector3(1.6, 0.5, 0.27), Vector3(0.2, 0.3, 0.05), Color(0.05, 0.05, 0.05))
	for k in 3: bx(vs, Vector3(1.75, -0.8 + k * 0.8, 0.25), Vector3(0.35, 0.12, 0.12), Color(0.7, 0.7, 0.72))
	vs.set_material(flat)
	T = save
	var v := Breakable.make("vault", Vector3(0.1, 0.1, 0.1), vs.commit(), 1.0)
	(v.get_child(1).shape as BoxShape3D).size = Vector3(1.96, 2.8, 0.4); v.get_child(1).position.x = 0.98
	v.transform = T * Transform3D(Basis(), Vector3(5.7 + 0.02, 1.4, -4.4))
	bx(ins, Vector3(8.4, 1.7, -4.4), Vector3(1.3, 3.4, 0.5), vw); solid(Vector3(8.4, 1.7, -4.4), Vector3(1.35, 3.4, 0.5))
	v.shop = sh; sh.vault = v; sh.closed = v.transform
	add_child(v)
	spots.append({p = T * Vector3(6.7, 1.2, -3.9), r = 2.0, txt = "Set the drill on the vault", hold = 1.6, ok = func() -> bool: return not sh.open and drill.is_empty(), cb = func() -> void: start_drill(sh)})
	for i in 8:
		var p := Vector3(4.9 + (i % 4) * 2.2, 0, -9.2 if i < 4 else -6.0)
		if i in [4, 5]: p.x += 5.4 - (i - 4) * 0.4; p.z = -5.4 - (i - 4) * 1.6
		elif i > 5: p = Vector3(4.6, 0, -8.0 + (i - 6) * 1.5)
		wall(ins, p + Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 0.6), Color(0.25, 0.27, 0.3))
		var m := MeshInstance3D.new(); m.mesh = stack(); m.transform = T * Transform3D(Basis(), p + Vector3(0, 0.8, 0)); m.visibility_range_end = 30.0
		add_child(m)
		var cs := {m = m, taken = false}
		sh.cash.append(cs)
		spots.append({p = T * (p + Vector3(0, 0.9, 0)), r = 1.6, txt = "Bag the cash", hold = 0.9, ok = func() -> bool: return sh.open and not cs.taken, cb = func() -> void:
			cs.taken = true; m.visible = false
			G.earn(randi_range(1400, 2600), true)})
	spots.append({p = T * Vector3(-1.4, 1, -0.4), r = 1.8, txt = "", alt = "Rob the teller", hold = 2.6, ok = func() -> bool: return sh.money > 0, cb = func() -> void: _till(sh)})
	mesh(ins, paint, 110.0)
	shops.append(sh)
	T = Transform3D(Basis(), T.origin - Vector3(0, y, -2)) if false else T * Transform3D(Basis(), Vector3(0, -y, 2))
	atm(Vector3(-11.6, 0, 8.9)); atm(Vector3(11.6, 0, 8.9))
	for x: float in [-25.0, -15.0, 15.0, 25.0]: G.city._tree(T * Vector3(x, y, 25), b)
	for i in 4: G.city._put("bench", b, T * Transform3D(Basis(), Vector3(-18 + i * 12, y, 18)))
	icons.append([T * Vector3(0, 0, -2), "BANK", Color(0.55, 0.95, 0.55)])

var _stonem: StandardMaterial3D
func _stone() -> StandardMaterial3D:
	if not _stonem:
		_stonem = flat.duplicate(); _stonem.vertex_color_use_as_albedo = false; _stonem.albedo_color = Color(0.72, 0.69, 0.62) * 1.7
	return _stonem

var _stack: Mesh
func stack() -> Mesh:
	if _stack: return _stack
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var save := T
	T = Transform3D()
	for i in 12:
		var p := Vector3(-0.27 + (i % 4) * 0.18, 0.05 + (i / 8) * 0.1, -0.09 + (i / 4 % 2) * 0.18)
		bx(st, p, Vector3(0.165, 0.095, 0.16), Color(0.2, 0.34, 0.2)); bx(st, p, Vector3(0.05, 0.098, 0.163), Color(0.7, 0.68, 0.6))
	T = save
	st.set_material(flat)
	_stack = st.commit()
	return _stack

func serving(s: Dictionary) -> bool:
	return s.clerks.any(func(n: Variant) -> bool: return is_instance_valid(n) and n.alive and n.state == "clerk")

func fem(s: Dictionary) -> String:
	for n in s.clerks:
		if is_instance_valid(n) and n.alive: return "vf_" if n.fem else "vm_"
	return "vm_"

func _buy(s: Dictionary) -> void:
	if not serving(s): return
	var L := []
	var p := G.player
	if s.kind == "guns":
		for id: String in Data.GUN_ORDER:
			if Data.GUNS[id].price > 0: L.append([Data.GUNS[id].name, "Owned, refill ammo" if p.guns.has(id) else "", 40 if p.guns.has(id) else Data.GUNS[id].price, func() -> void: p.give(id), "gun_" + id])
		L.append(["Body armour", "", 250, func() -> void: p.armor = 100.0, ""])
	elif s.kind == "mart":
		L = [["Snack", "+25 health", 5, func() -> void: p.hp = minf(p.hp + 25, 100), ""], ["Energy drink", "+50 health", 9, func() -> void: p.hp = minf(p.hp + 50, 100), ""], ["First aid kit", "Full health", 30, func() -> void: p.hp = 100.0, ""], ["Body armour", "", 250, func() -> void: p.armor = 100.0, ""], ["Ammo box", "Refills every gun you carry", 60, func() -> void: _ammo(), ""]]
	else:
		L = [["Gold chain", "Just for show", 1200, func() -> void: G.notify("Looking expensive"), ""], ["Diamond watch", "Just for show", 6000, func() -> void: G.notify("Ice cold"), ""]]
	G.ui.open_shop(s.name, L)

func _ammo() -> void:
	for id: String in G.player.guns: G.player.give(id, false)

func _till(s: Dictionary) -> void:
	if s.money <= 0: return
	G.play3("till", s.till, 2.0, 6.0)
	G.earn(int(s.money * randf_range(0.8, 1.35)), true)
	s.money = 0
	for n in s.clerks:
		if is_instance_valid(n) and n.alive and n.state in ["clerk", "hands"]: _duck(n)
	alarm(s, 1.4)

func _gems(c: Dictionary) -> void:
	c.taken = true
	for g in c.gems: g.visible = false
	G.play2("coins", -6.0)
	G.earn(randi_range(450, 1100), true)

func _duck(n: NPCBody) -> void:
	n._stop_act()
	n.state = "cower"; n.t = randf_range(18, 30); n.threat = G.player.global_position; n.person.scream = 0.4

func _respray() -> void:
	var c := G.player.car
	if not c: return
	if G.cash < 80: G.notify("Not enough cash"); G.play2("ui", -6); return
	G.cash -= 80
	G.save_game()
	c.hp = c.d.hp; c.burning = 0.0
	if c.id not in ["police", "taxi", "bus"]: c.paint_mat.set_shader_parameter("paint", Data.PAINTS.pick_random())
	G.play2("spray", -4.0); G.play2("rack", -8.0)
	var seen := G.npcs.any(func(x: NPCBody) -> bool: return x.role == "cop" and x.see) or G.cars.any(func(x: Car) -> bool: return x.resp and x.global_position.distance_to(c.global_position) < 45.0)
	if G.wanted > 0 and not seen:
		G.cool(5, "Fresh paint. The cops lost you")
	else: G.notify("Repaired and resprayed")

func alarm(s: Dictionary, crime: float) -> void:
	if s.alarm <= 0.0:
		var a := AudioStreamPlayer3D.new()
		a.stream = G.snd("alarm"); a.bus = "SFX"; a.unit_size = 9.0; a.volume_db = -5.0
		a.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		a.position = s.xf * Vector3(0, 3.4, 0)
		add_child(a); a.play()
		s.bell = a
		G.crime(crime)
		if G.world.police: G.notify("Alarm! Cops are on the way")
	s.alarm = 40.0
	if s.kind == "bank": _guards(s)
	for n in s.people:
		if is_instance_valid(n) and n.alive and n.state in ["idle", "chat", "walk"]: n.hear(s.till, 99.0)

func _guards(s: Dictionary) -> void:
	for n in s.clerks:
		if is_instance_valid(n) and n.alive and n.role == "guard": n.mad = true

func fight(n: NPCBody, g: String) -> void:
	n.role = "guard"; n.mad = true; n.shop = {}; n.state = "guard"
	n.set_meta("post", true); n.set_meta("gun", g)
	n.gd = Data.GUNS[g]; n.mag = n.gd.mag
	n.react = 0.5
	G.say(n, "vm_beef", 3.0, 0.0) if not n.fem else null

func holdup(s: Dictionary) -> void:
	if s.state != "" or s.money <= 0: return
	s.state = "held"; s.t = 0.0
	for n in s.clerks:
		if is_instance_valid(n) and n.alive and n.state == "clerk":
			n.state = "hands"; n.t = 60.0; n.threat = G.player.global_position
	for n in s.clerks:
		if is_instance_valid(n) and n.alive: G.say(n, fem(s) + "clerk", 3.0, 0.0); break
	_guards(s)

func shock(s: Dictionary, _p: Vector3) -> void:
	if s.state == "shock": return
	s.state = "shock"
	for n in s.clerks:
		if not is_instance_valid(n) or not n.alive or n.role == "guard": continue
		if randf() < (0.7 if s.kind == "guns" else 0.12) and G.shooter == G.player and not s.kind == "bank": fight(n, "shotgun")
		else: _duck(n)
	if G.shooter == G.player: alarm(s, 0.9)

func start_drill(s: Dictionary) -> void:
	var a := AudioStreamPlayer3D.new()
	a.stream = G.snd("drill"); a.bus = "SFX"; a.unit_size = 7.0
	a.position = s.vault.global_position + s.vault.global_basis * Vector3(1.0, 0, 0.4)
	add_child(a); a.play()
	drill = {s = s, t = 40.0, a = a}
	G.crime(3.0)
	alarm(s, 0.0)

func open_vault(s: Dictionary, who: Node) -> void:
	if s.open: return
	s.open = true
	if drill.size(): drill.a.queue_free(); drill = {}
	G.play3("crash", s.vault.global_position, 2.0, 12.0)
	var tw := create_tween()
	tw.tween_property(s.vault, "rotation:y", s.vault.rotation.y - 1.75, 1.4).set_trans(Tween.TRANS_CUBIC)
	G.notify("The vault is open")
	if who == G.player: G.crime(3.0); alarm(s, 0.0)

func _staff(s: Dictionary) -> void:
	s.state = ""; s.money = s.full; s.alarm = 0.0
	for c: Dictionary in s.cases:
		if c.taken:
			c.taken = false; c.b.back_t = 0.0
			for g in c.gems: g.visible = true
	if s.kind == "bank" and s.open:
		s.open = false; s.vault.transform = s.closed
		for c: Dictionary in s.cash: c.taken = false; c.m.visible = true
	var yw: float = s.xf.basis.get_euler().y
	for q: Array in s.posts + s.get("guards", []):
		var g: bool = s.kind == "bank" and q in s.guards
		var n := NPCBody.make("guard" if g else "civ")
		n.position = s.xf * q[0]; n.rotation.y = yw + q[1]
		n.pinned = true
		if g: n.set_meta("post", true)
		else: n.shop = s
		G.main.add_child(n)
		if g: n.person.set_gun("")
		else: n.state = "clerk"
		n.reset_physics_interpolation()
		s.clerks.append(n)
	for i in ({mart = 2, bank = 3}.get(s.kind, 1) if G.world.peds > 0 else 0):
		var n := NPCBody.make("civ")
		n.position = s.xf * Vector3([-0.4, -s.w * 0.255, 3.4][i], 0, [-s.d * 0.18, 0.6, 3.0][i])
		n.rotation.y = randf() * TAU; n.pinned = true
		n.way = [s.door, s.away] as Array[Vector3]
		G.main.add_child(n)
		n.t = 9e9
		n.act = ["text", "idle_a", "idle_c", "drink"].pick_random()
		n.person.hold({text = "phone", drink = "cup"}.get(n.act, ""))
		n.reset_physics_interpolation()
		s.people.append(n)

func _clear(s: Dictionary) -> void:
	for n in s.clerks + s.people:
		if is_instance_valid(n) and n.alive: n.queue_free()
	s.clerks = []; s.people = []
	if s.get("bell"): s.bell.queue_free(); s.bell = null

func _physics_process(dt: float) -> void:
	tick -= dt
	var pp := G.player.global_position
	if drill.size():
		if pp.distance_to(drill.a.global_position) < 45.0: drill.t -= dt
		if randf() < dt * 30.0: G.fx.fire.add(drill.a.global_position, Vector3(randf_range(-2, 2), randf_range(0, 2.5), randf_range(0.5, 3)), 0.35, 0.04, 0.015, Color(1, 0.75, 0.35, 1.8), 0.6, 9.0)
		objective = "Drilling the vault   %d s" % ceili(drill.t)
		if drill.t <= 0.0: open_vault(drill.s, G.player)
	elif G.loot > 0: objective = "Lose the cops to keep the cash" if G.wanted > 0 else "Getting away..."
	else: objective = G.jobs.text if G.jobs else ""
	if tick > 0.0: return
	tick = 0.25
	safe_t = safe_t + 0.25 if G.wanted == 0 and G.loot > 0 else 0.0
	if safe_t > 2.5:
		var n := G.loot
		G.loot = 0; G.cash += n; safe_t = 0.0
		G.play2("mission", -4.0)
		G.notify("Got away with $%d" % n)
		G.save_game()
	for s in shops:
		var l: Vector3 = s.xf.affine_inverse() * pp
		var ds: float = Vector2(l.x, l.z).length()
		if not s.near and ds < 78.0: s.near = true; _staff(s)
		elif s.near and ds > 118.0: s.near = false; _clear(s)
		if not s.near: continue
		var inn: bool = absf(l.x) < s.w / 2 and absf(l.z) < s.d / 2 and absf(l.y) < 3.0
		if inn and not s.inside and serving(s):
			G.play3("doorbell", s.door + Vector3.UP * 2.0, -8.0, 5.0)
			for n in s.clerks:
				if is_instance_valid(n) and n.alive and n.state == "clerk": G.say(n, ("vf_" if n.fem else "vm_") + "shop", 0.0, 8.0); n.act = ""; break
		s.inside = inn
		if s.alarm > 0.0:
			s.alarm -= 0.25
			if s.alarm <= 0.0 and s.get("bell"): s.bell.queue_free(); s.bell = null
		if s.state == "held":
			s.t += 0.25
			if s.t == 1.5 and s.kind != "bank" and randf() < (0.6 if s.kind == "guns" else 0.14):
				s.state = "shock"
				for n in s.clerks:
					if is_instance_valid(n) and n.alive: fight(n, "shotgun")
				alarm(s, 1.0)
			elif s.t >= 3.5 and s.money > 0:
				G.play3("till", s.till, 2.0, 6.0)
				var f: Vector3 = (pp - s.till) * Vector3(1, 0, 1)
				for i in 3: G.main.drop_cash(int(s.money * randf_range(0.3, 0.55)), s.till + f.normalized() * (0.75 + i * 0.25) + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3)), true)
				s.money = 0; s.state = "robbed"
				for n in s.clerks:
					if is_instance_valid(n) and n.alive and n.role != "guard": G.say(n, fem(s) + "clerk", 3.0, 0.0)
			elif ds > maxf(s.w, 14.0):
				s.state = "shock"
				for n in s.clerks:
					if is_instance_valid(n) and n.alive and n.role != "guard": _duck(n)
				alarm(s, 1.0)
		if s.state == "robbed" and s.t < 8.0:
			s.t += 0.25
			if s.t >= 6.0:
				s.t = 99.0
				for n in s.clerks:
					if is_instance_valid(n) and n.alive and n.role != "guard": _duck(n)
				alarm(s, 1.2)
	for p in pumps:
		if p.busted: continue
		for c in G.cars:
			if c.ai or absf(c.speed) < 5.0 and c.linear_velocity.length() < 5.0: continue
			var l := c.to_local(p.global_position)
			if absf(l.x) < c.size.x / 2 + 0.6 and absf(l.z) < c.size.z / 2 + 0.8: p.bust(p.global_position, G.player if c.driver == G.player else null); break
	_find(pp)

func _find(pp: Vector3) -> void:
	var best := {}
	var bd := 1e9
	var p := G.player
	if p.alive and not p.grabbed:
		for s in spots:
			if not s.has("any") and s.has("car") != (p.car != null): continue
			var v: Vector3 = s.p - pp
			if absf(v.y) > 2.4: continue
			var l := Vector2(v.x, v.z).length()
			if l < s.r and l < bd and s.ok.call(): bd = l; best = s
		if not p.car and best.is_empty():
			for n in G.npcs:
				if n.role == "civ" and n.state in ["hands", "cower"] and n.shop.is_empty() and not n.has_meta("robbed") and n.global_position.distance_to(pp) < 2.0:
					best = {p = n.global_position, txt = "Take their wallet", hold = 0.5, npc = n, cb = func() -> void: _mug(n)}
	if best.get("npc") != prompt.get("npc") or best.get("p") != prompt.get("p") and not best.has("npc"): prog = 0.0
	prompt = best

func _mug(n: NPCBody) -> void:
	if not is_instance_valid(n) or not n.alive: return
	n.set_meta("robbed", true)
	G.earn(randi_range(8, 120), true)
	G.crime(0.35)
	n.t = 0.0

func _process(dt: float) -> void:
	if prompt.is_empty() or not G.player.input_ok(): prog = 0.0; held = false; return
	var down := Input.is_action_pressed("rotate")
	if Input.is_action_just_pressed("rotate"): held = true; prog = 0.0; _buzz = 0.0
	if held and down:
		prog += dt / prompt.hold
		_buzz -= dt
		if prompt.has("snd") and _buzz < 0.0: _buzz = 0.6; G.play2("rack", -14.0, 0.2)
		if prog >= 1.0:
			held = false; prog = 0.0
			var cb: Callable = prompt.cb
			prompt = {}
			cb.call()
	elif held:
		held = false
		if prog * prompt.hold < 0.4 and prompt.has("tap"): prompt.tap.call()
		prog = 0.0
var _buzz := 0.0
