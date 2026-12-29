class_name City
extends Node3D

const N := 7
const PITCH := 84.0
const HALF := N * PITCH / 2.0
const ROAD := 8.0
const WALK := 0.14
const LANES: Array[float] = [1.75, 4.75]

var rng := RandomNumberGenerator.new()
var facade: ShaderMaterial
var ground_mat: ShaderMaterial
var road_mat: ShaderMaterial
var occ_v := PackedVector3Array()
var occ_i := PackedInt32Array()
var body: StaticBody3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var tod := 10.5
var blocks := {}
var corners: Array[Vector3] = []
var tl := {}
var tl_state := ""
var lamp_mat: StandardMaterial3D
var pools: Array[MultiMeshInstance3D] = []
var rain: MeshInstance3D
var night := 0.0
var _sky_t := 0.0
var _mm := {}
var _fs: SurfaceTool
var _gs: SurfaceTool
var _names := ["DELI", "BOOKS", "PIZZA", "COFFEE", "PHARMACY", "BARBER", "NOODLES", "LAUNDROMAT", "HARDWARE", "RECORDS", "GYM", "BAKERY", "ARCADE", "TACOS", "FLOWERS", "PAWN SHOP", "DINER", "VINTAGE", "LIQUOR", "TATTOO"]

func road_pos(i: int) -> float:
	return i * PITCH - HALF

func block_c(b: Vector2i) -> Vector3:
	return Vector3((b.x + 0.5) * PITCH - HALF, 0, (b.y + 0.5) * PITCH - HALF)

func ground_y(x: float, z: float) -> float:
	if absf(x) > HALF + ROAD or absf(z) > HALF + ROAD:
		var d := maxf(absf(x), absf(z))
		return 0.0 if d < 345.0 else lerpf(0.0, -5.0, minf((d - 345.0) / 60.0, 1.0))
	var a := absf(fposmod(x + HALF + PITCH / 2, PITCH) - PITCH / 2)
	var b := absf(fposmod(z + HALF + PITCH / 2, PITCH) - PITCH / 2)
	if absf(x) < HALF and absf(z) < HALF and a > ROAD and b > ROAD:
		return WALK
	return 0.0

func build() -> void:
	rng.seed = 90210
	facade = ShaderMaterial.new()
	facade.shader = load("res://shaders/facade.gdshader")
	facade.set_shader_parameter("brick", G.tex("brick.webp"))
	facade.set_shader_parameter("brick_n", G.tex("brick_n.webp"))
	facade.set_shader_parameter("conc", G.tex("concrete.webp"))
	facade.set_shader_parameter("conc_n", G.tex("concrete_n.webp"))
	road_mat = ShaderMaterial.new()
	road_mat.shader = load("res://shaders/road.gdshader")
	road_mat.set_shader_parameter("tex", G.tex("asphalt.webp"))
	road_mat.set_shader_parameter("tex_n", G.tex("asphalt_n.webp"))
	road_mat.set_shader_parameter("origin", HALF)
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://shaders/ground.gdshader")
	for k in [["side", "sidewalk"], ["side_n", "sidewalk_n"], ["grass", "grass"], ["sand", "sand"], ["conc", "concrete"], ["gravel", "gravel"]]:
		ground_mat.set_shader_parameter(k[0], G.tex(k[1] + ".webp"))
	body = StaticBody3D.new()
	body.collision_layer = G.WORLD
	body.collision_mask = 0
	add_child(body)
	_environment()
	_terrain()
	for bi in N:
		for bj in N:
			_block(Vector2i(bi, bj))
	_streets()
	_flush_mm()
	var occ := OccluderInstance3D.new()
	var o := ArrayOccluder3D.new()
	o.set_arrays(occ_v, occ_i)
	occ.occluder = o
	add_child(occ)

func _environment() -> void:
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	sky_mat.set_shader_parameter("nz", G.tex("cloud.webp"))
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	env.sky = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 40.0
	env.fog_depth_end = 900.0
	env.fog_depth_curve = 1.0
	env.fog_density = 0.75
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.1
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_split_1 = 0.18
	sun.directional_shadow_max_distance = 110.0
	sun.directional_shadow_blend_splits = false
	sun.shadow_normal_bias = 1.6
	sun.shadow_bias = 0.05
	add_child(sun)
	lamp_mat = StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(0.9, 0.85, 0.7)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.82, 0.55)
	rain = MeshInstance3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 900:
		var p := Vector3(rng.randf_range(-13, 13), rng.randf_range(0, 16), rng.randf_range(-13, 13))
		var r := Vector3(0.007, 0, 0).rotated(Vector3.UP, rng.randf() * TAU)
		var s := Vector2(rng.randf(), 0)
		for c in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_uv(Vector2(c[0] * 0.5 + 0.5, c[1]))
			st.set_uv2(s)
			st.add_vertex(p + r * c[0])
	rain.mesh = st.commit()
	rain.custom_aabb = AABB(Vector3(-15, -8, -15), Vector3(30, 26, 30))
	var rm := ShaderMaterial.new()
	rm.shader = load("res://shaders/rain.gdshader")
	rain.material_override = rm
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.visible = false
	add_child(rain)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	st.set_normal(n)
	for v: Vector3 in [a, b, c, a, c, d]:
		st.add_vertex(v)

func _terrain() -> void:
	var e := HALF + ROAD
	var road := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(e * 2, e * 2)
	pm.subdivide_width = 12
	pm.subdivide_depth = 12
	road.mesh = pm
	road.material_override = road_mat
	road.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(road)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[e, 0.0, 1], [345.0, 0.0, 2], [405.0, -5.0, 2], [600.0, -14.0, 2]]
	for i in rings.size() - 1:
		var r0: float = rings[i][0]; var y0: float = rings[i][1]; var r1: float = rings[i + 1][0]; var y1: float = rings[i + 1][1]
		st.set_color(Color(1, 1, 1, rings[i][2] / 15.0))
		for s in 4:
			var q := Basis(Vector3.UP, s * PI / 2)
			var n := (q * Vector3(0, r1 - r0, y0 - y1)).normalized()
			for k in 12:
				var t0 := k / 12.0 * 2 - 1; var t1 := (k + 1) / 12.0 * 2 - 1
				_quad(st, q * Vector3(t0 * r0, y0, r0), q * Vector3(t1 * r0, y0, r0), q * Vector3(t1 * r1, y1, r1), q * Vector3(t0 * r1, y1, r1), n)
	var g := MeshInstance3D.new()
	st.index()
	g.mesh = st.commit()
	g.material_override = ground_mat
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	var cs := CollisionShape3D.new()
	cs.shape = g.mesh.create_trimesh_shape()
	body.add_child(cs)
	_col(Vector3(0, -1, 0), Vector3(e * 2, 2, e * 2))
	var sea := MeshInstance3D.new()
	var sp := PlaneMesh.new()
	sp.size = Vector2(5000, 5000)
	sea.mesh = sp
	sea.position.y = -1.3
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("nz", G.tex("sand_n.webp"))
	sea.material_override = wm
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

func _col(c: Vector3, s: Vector3, rot := 0.0) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = s
	cs.shape = b
	cs.position = c
	cs.rotation.y = rot
	body.add_child(cs)

func _cyl(p: Vector3, r: float, h: float) -> void:
	var cs := CollisionShape3D.new()
	var b := CylinderShape3D.new()
	b.radius = r
	b.height = h
	cs.shape = b
	cs.position = p + Vector3.UP * h / 2
	body.add_child(cs)

func _occ(c: Vector3, s: Vector3) -> void:
	var o := occ_v.size()
	var h := s / 2 - Vector3(0.3, 0.3, 0.3)
	for y: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			occ_v.append(c + Vector3(q.x * h.x, y * h.y, q.y * h.z))
	for f: Array in [[0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7], [4, 5, 6, 7]]:
		for k: int in [0, 1, 2, 0, 2, 3]:
			occ_i.append(o + f[k])

func _wall(p: Vector3, t: Vector3, w: float, h: float, style: int, tint: Color, seed_: float, v0 := 0.0) -> void:
	var n := t.cross(Vector3.UP)
	_fs.set_color(Color(tint.r, tint.g, tint.b, style / 15.0))
	_fs.set_uv2(Vector2(seed_, w))
	_fs.set_normal(n)
	var q := [[p, Vector2(0, v0)], [p + Vector3.UP * h, Vector2(0, v0 + h)], [p + t * w + Vector3.UP * h, Vector2(w, v0 + h)], [p + t * w, Vector2(w, v0)]]
	for k: int in [0, 1, 2, 0, 2, 3]:
		_fs.set_uv(q[k][1])
		_fs.add_vertex(q[k][0])

func _walls(c: Vector3, s: Vector3, styles: Array, tint: Color, seed_: float, v0 := 0.0) -> void:
	var h := s / 2
	_wall(Vector3(c.x - h.x, c.y, c.z + h.z), Vector3.RIGHT, s.x, s.y, styles[0], tint, seed_, v0)
	_wall(Vector3(c.x + h.x, c.y, c.z + h.z), Vector3.FORWARD, s.z, s.y, styles[1], tint, seed_ + 0.13, v0)
	_wall(Vector3(c.x + h.x, c.y, c.z - h.z), Vector3.LEFT, s.x, s.y, styles[2], tint, seed_ + 0.29, v0)
	_wall(Vector3(c.x - h.x, c.y, c.z - h.z), Vector3.BACK, s.z, s.y, styles[3], tint, seed_ + 0.41, v0)

func _slab(c: Vector3, s: Vector3, kind: int, tint := Color.WHITE, bottom := false) -> void:
	var h := s / 2
	_gs.set_color(Color(tint.r, tint.g, tint.b, kind / 15.0))
	_quad(_gs, c + Vector3(-h.x, h.y, -h.z), c + Vector3(h.x, h.y, -h.z), c + Vector3(h.x, h.y, h.z), c + Vector3(-h.x, h.y, h.z), Vector3.UP)
	if bottom:
		_quad(_gs, c + Vector3(-h.x, -h.y, h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(-h.x, -h.y, -h.z), Vector3.DOWN)
	if s.y > 0.01:
		for i in 4:
			var q := Basis(Vector3.UP, i * PI / 2)
			var hx := h.x if i % 2 == 0 else h.z; var hz := h.z if i % 2 == 0 else h.x
			_quad(_gs, c + q * Vector3(-hx, h.y, hz), c + q * Vector3(hx, h.y, hz), c + q * Vector3(hx, -h.y, hz), c + q * Vector3(-hx, -h.y, hz), q * Vector3.BACK)

var seats := {}
var benches: Array[Transform3D] = []
func _put(name_: String, b: Vector2i, xf: Transform3D) -> void:
	if name_ in ["bench", "cafe_r", "cafe_g"]: benches.append(xf)
	var k := [name_, b]
	if not _mm.has(k):
		_mm[k] = []
	_mm[k].append(xf)

func _at(p: Vector3, rot := 0.0, s := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * s), p)

func floor_kind(p: Vector3) -> String:
	if absf(p.x) > HALF + ROAD or absf(p.z) > HALF + ROAD: return "step_g"
	var b := Vector2i(clampi(int((p.x + HALF) / PITCH), 0, N - 1), clampi(int((p.z + HALF) / PITCH), 0, N - 1))
	var v := (p - block_c(b)).abs()
	var i := maxf(v.x, v.z)
	return "step_g" if i < 29.0 and blocks[b] in ["park", "house"] and p.y < 0.5 and minf(v.x, v.z) > 1.7 else "step"

func _building(c: Vector3, w: float, d: float, h: float, style: int, tint: Color, b: Vector2i, shop := [false, false, false, false]) -> void:
	var sd := rng.randf() * 10.0
	var base := 0.0
	if shop.has(true):
		base = 4.4
		var ss := []
		for i in 4:
			ss.append(4 if shop[i] else 7)
		_walls(Vector3(c.x, WALK, c.z), Vector3(w, base, d), ss, tint, sd)
		_slab(Vector3(c.x, WALK + base, c.z), Vector3(w + 0.5, 0.3, d + 0.5), 3, tint * 1.5, true)
	var fl: float = [3.7, 3.6, 3.2, 3.2, 4.4, 2.9, 7.0, 3.2][style]
	var y := WALK + base
	var tiers := 1
	if style <= 1 and h > 45.0:
		tiers = rng.randi_range(1, 3)
	var ww := w; var dd := d
	for t in tiers:
		var th := maxf(1.0, roundf((h - base) / tiers / fl)) * fl
		_walls(Vector3(c.x, y, c.z), Vector3(ww, th, dd), [style, style, style, style], tint, sd + t)
		_occ(Vector3(c.x, y + th / 2, c.z), Vector3(ww, th, dd))
		y += th
		_slab(Vector3(c.x, y, c.z), Vector3(ww, 0.02, dd), 4)
		var ph := 0.9
		for i in 4:
			var q := Basis(Vector3.UP, i * PI / 2)
			var hx := (ww if i % 2 == 0 else dd) / 2; var hz := (dd if i % 2 == 0 else ww) / 2
			var sz := Vector3(hx * 2 + 0.5, ph, 0.5) if i % 2 == 0 else Vector3(0.5, ph, hx * 2 + 0.5)
			_slab(Vector3(c.x, y + ph / 2 - 0.25, c.z) + q * Vector3(0, 0, hz), sz, 3, tint * (1.5 if style != 0 else 0.7), true)
		if t < tiers - 1:
			ww *= rng.randf_range(0.72, 0.86); dd *= rng.randf_range(0.72, 0.86)
	_col(Vector3(c.x, (y + WALK) / 2, c.z), Vector3(w, y - WALK, d) if tiers == 1 else Vector3(w, y - WALK, d))
	for i in rng.randi_range(1, 3):
		_put("ac", b, _at(Vector3(c.x + rng.randf_range(-0.3, 0.3) * ww, y, c.z + rng.randf_range(-0.3, 0.3) * dd), rng.randi_range(0, 3) * PI / 2))
	if style in [2, 3] and h > 14 and rng.randf() < 0.5:
		_put("tank", b, _at(Vector3(c.x + rng.randf_range(-0.2, 0.2) * ww, y, c.z + rng.randf_range(-0.2, 0.2) * dd)))
	if h > 60:
		_slab(Vector3(c.x, y + 7, c.z), Vector3(0.35, 14, 0.35), 3, Color(0.4, 0.4, 0.4))

func _house(c: Vector3, rot: float, b: Vector2i) -> void:
	var w := rng.randf_range(9.0, 11.0); var d := rng.randf_range(8.0, 9.5); var h := 5.8
	var tint: Color = [Color(0.62, 0.62, 0.6), Color(0.5, 0.56, 0.6), Color(0.62, 0.55, 0.43), Color(0.42, 0.5, 0.42), Color(0.55, 0.36, 0.3)][rng.randi() % 5]
	var side := absf(sin(rot)) > 0.5
	var s := Vector3(d, h, w) if side else Vector3(w, h, d)
	_walls(Vector3(c.x, WALK, c.z), s, [5, 5, 5, 5], tint, rng.randf() * 9)
	_col(Vector3(c.x, WALK + h / 2 + 0.6, c.z), Vector3(s.x, h + 1.2, s.z))
	_occ(Vector3(c.x, WALK + h / 2, c.z), s)
	var q := Basis(Vector3.UP, rot)
	var rh := 2.6; var o := 0.55; var y := h + WALK
	var ry := Vector3.UP * rh
	var A := c + q * Vector3(-w / 2 - o, y - 0.3, d / 2 + o); var B := c + q * Vector3(w / 2 + o, y - 0.3, d / 2 + o)
	var C := c + q * Vector3(w / 2 + o, y + rh, 0); var D := c + q * Vector3(-w / 2 - o, y + rh, 0)
	var E := c + q * Vector3(-w / 2 - o, y - 0.3, -d / 2 - o); var F := c + q * Vector3(w / 2 + o, y - 0.3, -d / 2 - o)
	var rc := Color(0.55, 0.5, 0.48) if rng.randf() < 0.6 else Color(0.7, 0.45, 0.38)
	_gs.set_color(Color(rc.r, rc.g, rc.b, 4.0 / 15.0))
	var up := Vector3.UP * 0.18
	_quad(_gs, D + up, C + up, B + up, A + up, q * Vector3(0, d / 2 + o, rh).normalized())
	_quad(_gs, C + up, D + up, E + up, F + up, q * Vector3(0, d / 2 + o, -rh).normalized())
	_gs.set_color(Color(1.2, 1.2, 1.2, 3.0 / 15.0))
	_quad(_gs, A + up, B + up, B, A, q * Vector3.BACK)
	_quad(_gs, F + up, E + up, E, F, q * Vector3.FORWARD)
	_quad(_gs, A, B, C, D, q * Vector3(0, -d / 2, -rh).normalized())
	_quad(_gs, D, C, F, E, q * Vector3(0, -d / 2, rh).normalized())
	_gs.set_color(Color(tint.r * 1.5, tint.g * 1.5, tint.b * 1.5, 3.0 / 15.0))
	for sx: float in [-1.0, 1.0]:
		var p0 := c + q * Vector3(sx * w / 2, y, d / 2 * sx); var p1 := c + q * Vector3(sx * w / 2, y, -d / 2 * sx); var p2 := c + q * Vector3(sx * w / 2, y + rh * 0.93, 0)
		_gs.set_normal(q * Vector3(sx, 0, 0))
		for v: Vector3 in [p0, p2, p1]:
			_gs.add_vertex(v)
	var f := c + q * Vector3(1.2, 0, d / 2)
	_slab(f + q * Vector3(0, WALK + 1.1, 0.03), (Vector3(0.1, 2.2, 1.1) if side else Vector3(1.1, 2.2, 0.1)), 3, Color(0.25, 0.12, 0.08) if rng.randf() < 0.5 else Color(0.12, 0.2, 0.3))
	_slab(f + q * Vector3(0, WALK + 2.75, 1.0), (Vector3(2.0, 0.12, 2.6) if side else Vector3(2.6, 0.12, 2.0)), 3, Color(1.2, 1.2, 1.2), true)
	for sx: float in [-1.15, 1.15]:
		_slab(f + q * Vector3(sx, WALK + 1.35, 1.8), Vector3(0.14, 2.7, 0.14), 3, Color(1.3, 1.3, 1.3))
	_slab(f + q * Vector3(0, WALK + 0.08, 1.0), (Vector3(2.0, 0.16, 2.6) if side else Vector3(2.6, 0.16, 2.0)), 3)
	_slab(f + q * Vector3(0, WALK + 0.01, 4.2), (Vector3(5.0, 0.02, 1.2) if side else Vector3(1.2, 0.02, 5.0)), 3)

func _tree(p: Vector3, b: Vector2i, solid := true, s := 1.0) -> void:
	_put(["tree_a", "tree_b", "tree_c"][rng.randi() % 3], b, _at(p, rng.randf() * TAU, s * rng.randf_range(0.85, 1.15)))
	if solid:
		_cyl(p, 0.22, 4.0)

func _block(b: Vector2i) -> void:
	var c := block_c(b)
	_fs = SurfaceTool.new(); _fs.begin(Mesh.PRIMITIVE_TRIANGLES)
	_gs = SurfaceTool.new(); _gs.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := PITCH - ROAD * 2
	_slab(c + Vector3(0, WALK / 2, 0), Vector3(L, WALK, L), 0)
	_slab(c + Vector3(0, WALK / 2 + 0.002, 0), Vector3(L + 0.02, WALK, L + 0.02), 3, Color(1.05, 1.05, 1.05))
	_slab(c + Vector3(0, WALK / 2 + 0.004, 0), Vector3(L - 0.5, WALK, L - 0.5), 0)
	_col(c + Vector3(0, WALK / 2 - 0.25, 0), Vector3(L, WALK + 0.5, L))
	var I := L - 10.0
	var ring := maxi(absi(b.x - 3), absi(b.y - 3))
	var kind := "row"
	if Places.SITES.has(b): kind = Places.SITES[b][0]
	elif b == Vector2i(3, 3): kind = "plaza"
	elif b in [Vector2i(1, 2), Vector2i(5, 4)]: kind = "park"
	elif b in [Vector2i(2, 5), Vector2i(4, 1), Vector2i(6, 2)]: kind = "parking"
	elif ring == 1: kind = "tower"
	elif ring == 2: kind = "mid"
	elif b.x == 0 or b.y == 6: kind = "house"
	elif b.x == 6 and b.y > 3: kind = "ware"
	elif b.y == 0 and b.x > 3: kind = "ware"
	blocks[b] = kind
	var cx := c.x; var cz := c.z; var y := WALK
	match kind:
		"plaza":
			_slab(c + Vector3(0, y / 2 + 0.006, 0), Vector3(I, y, I), 3, Color(1.1, 1.06, 1.0))
			_building(c + Vector3(0, 0, -11), 30, 24, 118, 0, Color(0.3, 0.42, 0.5), b, [true, true, true, true])
			_slab(c + Vector3(0, y + 0.25, 16), Vector3(12, 0.5, 12), 3, Color(1.2, 1.2, 1.2))
			_col(c + Vector3(0, y + 0.25, 16), Vector3(12, 0.5, 12))
			_slab(c + Vector3(0, y + 1.4, 16), Vector3(3, 2.8, 3), 3, Color(0.7, 0.7, 0.72))
			_col(c + Vector3(0, y + 1.4, 16), Vector3(3, 2.8, 3))
			for i in 8:
				_tree(c + Vector3(-24 + (i % 4) * 16, y, 9 + (i / 4) * 15), b)
				_put("bench", b, _at(c + Vector3(-16 + (i % 4) * 10.6, y, 6 + (i / 4) * 19), PI if i > 3 else 0.0))
		"gas", "strip", "bank":
			_slab(c + Vector3(0, y / 2 + 0.006, 0), Vector3(I, y, I), 4 if kind == "gas" else 3, Color(0.62, 0.62, 0.64) if kind == "gas" else Color(1.0, 0.98, 0.94))
			G.places.build(b, kind, c, Places.SITES[b][1])
		"park":
			_slab(c + Vector3(0, y / 2 + 0.006, 0), Vector3(I + 2, y, I + 2), 1)
			_slab(c + Vector3(0, y / 2 + 0.012, 0), Vector3(I + 2, y, 3), 3, Color(0.95, 0.9, 0.8))
			_slab(c + Vector3(0, y / 2 + 0.013, 0), Vector3(3, y, I + 2), 3, Color(0.95, 0.9, 0.8))
			_slab(c + Vector3(0, y / 2 + 0.014, 0), Vector3(14, y, 14), 3, Color(1, 0.95, 0.85))
			for i in 26:
				var p := Vector3(rng.randf_range(-28, 28), y, rng.randf_range(-28, 28))
				if absf(p.x) > 3.5 and absf(p.z) > 3.5 and p.length() > 11:
					_tree(c + p, b, true, 1.1)
			for i in 18:
				var p := Vector3(rng.randf_range(-28, 28), y, rng.randf_range(-28, 28))
				if absf(p.x) > 3 and absf(p.z) > 3:
					_put("bush", b, _at(c + p, rng.randf() * TAU, rng.randf_range(0.9, 1.6)))
			for i in 4:
				var q := Basis(Vector3.UP, i * PI / 2)
				_put("bench", b, _at(c + q * Vector3(4, y, -6.2), i * PI / 2))
				_put("trash", b, _at(c + q * Vector3(-4, y, -6.4)))
		"parking":
			_slab(c + Vector3(0, y / 2 + 0.006, 0), Vector3(I, y, I), 4, Color(0.62, 0.62, 0.64))
			for r in 3:
				for i in 15:
					_slab(c + Vector3(-23.8 + i * 3.2, y + 0.012, -20 + r * 20), Vector3(0.12, 0.004, 10), 3, Color(1.5, 1.5, 1.5))
			for i in 6:
				_tree(c + Vector3(-27, y, -25 + i * 10), b)
		"tower":
			var g := rng.randf()
			var tints := [Color(0.26, 0.36, 0.44), Color(0.2, 0.3, 0.3), Color(0.34, 0.34, 0.36), Color(0.42, 0.33, 0.24)]
			var ctint := [Color(0.62, 0.6, 0.56), Color(0.5, 0.48, 0.46), Color(0.66, 0.6, 0.5)]
			var n := 2 if g < 0.7 else 1
			for i in n * 2:
				var w := (I - 5) / 2.0
				var p := Vector3((i % 2 - 0.5) * (w + 5), 0, 0 if n == 1 else (i / 2 - 0.5) * (w + 5))
				var glassy := rng.randf() < 0.55
				_building(c + p, w, I if n == 1 else w, rng.randf_range(38, 96), 0 if glassy else 1, tints[rng.randi() % 4] if glassy else ctint[rng.randi() % 3], b, [true, true, true, true])
		"mid":
			for i in 3:
				for j in 2:
					var w := (I - 6) / 3.0; var d := (I - 5) / 2.0
					var p := Vector3((i - 1) * (w + 3), 0, (j - 0.5) * (d + 5))
					var st: int = [2, 2, 3, 1][rng.randi() % 4]
					var t: Color = [Color(0.62, 0.55, 0.5), Color(0.5, 0.42, 0.38), Color(0.68, 0.66, 0.62)][rng.randi() % 3] if st == 2 else [Color(0.7, 0.62, 0.48), Color(0.6, 0.6, 0.58), Color(0.58, 0.42, 0.34), Color(0.46, 0.52, 0.54)][rng.randi() % 4]
					_building(c + p, w, d, rng.randi_range(5, 10) * 3.2, st, t, b, [j == 1, i == 2, j == 0, i == 0])
					if rng.randf() < 0.6:
						_sign(c + p + Vector3(0, 0, (d / 2 + 0.06) * (1 if j == 1 else -1)), 0.0 if j == 1 else PI)
			for i in 4:
				_put("dumpster", b, _at(c + Vector3(-22 + i * 15, y, 0), PI / 2 * (i % 2) + 0.05))
				_col(c + Vector3(-22 + i * 15, y + 0.65, 0), Vector3(1.9, 1.3, 1.2), PI / 2 * (i % 2))
		"row":
			for s: float in [-1.0, 1.0]:
				var x := -I / 2
				while x < I / 2 - 5:
					var w := minf(rng.randf_range(8, 12), I / 2 - x)
					if I / 2 - x - w < 6: w = I / 2 - x
					var st := 2 if rng.randf() < 0.7 else 3
					var t: Color = [Color(0.6, 0.52, 0.5), Color(0.48, 0.4, 0.38), Color(0.75, 0.7, 0.66), Color(0.56, 0.5, 0.42)][rng.randi() % 4]
					var sh := rng.randf() < 0.45
					_building(c + Vector3(x + w / 2, 0, s * (I / 2 - 9)), w, 18, rng.randi_range(3, 6) * 3.2 + (4.4 if sh else 0.0), st, t, b, [sh and s > 0, false, sh and s < 0, false])
					if sh:
						_sign(c + Vector3(x + w / 2, 0, s * (I / 2 + 0.06)), 0.0 if s > 0 else PI)
					x += w
			_slab(c + Vector3(0, y / 2 + 0.006, 0), Vector3(I, y, I - 36), 1)
			for i in 5:
				_tree(c + Vector3(-24 + i * 12, y, rng.randf_range(-6, 6)), b)
		"house":
			_slab(c + Vector3(0, y / 2 + 0.006, 0), Vector3(I, y, I), 1)
			for s in 2:
				for i in 4:
					_house(c + Vector3(-21.6 + i * 14.4, 0, (s * 2 - 1) * 18.5), 0.0 if s == 1 else PI, b)
					_tree(c + Vector3(-28 + i * 14.4, y, (s * 2 - 1) * rng.randf_range(24, 26.5)), b, true, 0.8)
					_put("bush", b, _at(c + Vector3(-24.5 + i * 14.4, y, (s * 2 - 1) * 24.2), rng.randf() * TAU, 0.9))
			for i in 7:
				_tree(c + Vector3(-26 + i * 8.6, y, rng.randf_range(-4, 4)), b)
		"ware":
			_slab(c + Vector3(0, y / 2 + 0.006, 0), Vector3(I, y, I), 3, Color(0.75, 0.75, 0.75))
			for i in 2:
				var t: Color = [Color(0.5, 0.52, 0.54), Color(0.32, 0.4, 0.46), Color(0.55, 0.36, 0.26)][rng.randi() % 3]
				_building(c + Vector3(-I / 4 - 1 + i * (I / 2 + 2), 0, -8), I / 2 - 3, I - 18, 7, 6, t, b)
			for i in 5:
				var p := c + Vector3(-22 + i * 10.5, y, 22)
				_put("container", b, _at(p, 0.02 * i))
				_col(p + Vector3(0, 1.3, 0), Vector3(2.4, 2.6, 6), 0.02 * i)
				if i % 2 == 0:
					_put("container", b, _at(p + Vector3(0, 2.6, 0), 0.06))
					_col(p + Vector3(0, 3.9, 0), Vector3(2.4, 2.6, 6), 0.06)
	for m: Array in [[_fs, facade], [_gs, ground_mat]]:
		m[0].index()
		var mesh: ArrayMesh = m[0].commit()
		if mesh.get_surface_count() == 0:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = m[1]
		mi.lod_bias = 100.0
		add_child(mi)

func _sign(p: Vector3, rot: float) -> void:
	var l := Label3D.new()
	l.text = _names[rng.randi() % _names.size()]
	l.font = load("res://fonts/BarlowCondensed-Bold.ttf")
	l.font_size = 96
	l.pixel_size = 0.0062
	l.outline_size = 0
	l.modulate = Color(1, 0.96, 0.88)
	l.shaded = false
	l.position = Vector3(p.x, WALK + 3.76, p.z)
	l.rotation.y = rot
	l.visibility_range_end = 75.0
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	add_child(l)
	_put(["awn_r", "awn_g", "awn_b"][rng.randi() % 3], Vector2i(clampi(int((p.x + HALF) / PITCH), 0, N - 1), clampi(int((p.z + HALF) / PITCH), 0, N - 1)), _at(Vector3(p.x, WALK + 3.25, p.z), rot + PI))

func _streets() -> void:
	for bi in N:
		for bj in N:
			var b := Vector2i(bi, bj)
			var c := block_c(b)
			var e := PITCH / 2 - ROAD
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					corners.append(c + Vector3(sx * (e - 2.8), WALK, sz * (e - 2.8)))
			for i in 4:
				var q := Basis(Vector3.UP, i * PI / 2)
				for t: float in [-19.0, 12.0]:
					var p := c + q * Vector3(t, WALK, e - 0.55)
					_put("light", b, _at(p, i * PI / 2 + PI))
					_put("pool", b, _at(p + q * Vector3(0, -WALK + 0.03, 2.4), 0.0))
					_cyl(p, 0.14, 7.5)
				if blocks[b] not in ["ware", "park", "gas", "strip", "bank"]:
					for t: float in [-26.0, -11.0, 4.0, 20.0]:
						if rng.randf() < 0.75:
							var p := c + q * Vector3(t, WALK, e - 0.9)
							_tree(p, b, true, 0.8)
							_slab_free(p)
				if rng.randf() < 0.5:
					_put("hydrant", b, _at(c + q * Vector3(-14.5, WALK, e - 0.7), i * PI / 2)); _cyl(c + q * Vector3(-14.5, WALK, e - 0.7), 0.17, 0.75)
				if rng.randf() < 0.6:
					_put("trash", b, _at(c + q * Vector3(16, WALK, e - 0.8))); _cyl(c + q * Vector3(16, WALK, e - 0.8), 0.3, 0.95)
				if rng.randf() < 0.35:
					_put("mailbox", b, _at(c + q * Vector3(-7, WALK, e - 0.8), i * PI / 2)); _col(c + q * Vector3(-7, WALK + 0.7, e - 0.8), Vector3(0.5, 1.4, 0.5), i * PI / 2)
				if rng.randf() < 0.25 and blocks[b] != "house":
					_put("busstop", b, _at(c + q * Vector3(8, WALK, e - 1.3), i * PI / 2)); _col(c + q * Vector3(8, WALK + 1.3, e - 1.9), Vector3(3.2, 2.6, 0.12), i * PI / 2)
				elif rng.randf() < 0.4:
					if blocks[b] == "gas": continue
					_put("bench", b, _at(c + q * Vector3(8, WALK, e - 0.9), i * PI / 2)); _col(c + q * Vector3(8, WALK + 0.4, e - 0.9), Vector3(1.7, 0.8, 0.5), i * PI / 2)
	_life()
	for i in N + 1:
		for j in N + 1:
			var o := Vector3(road_pos(i), 0, road_pos(j))
			var b := Vector2i(clampi(i, 0, N - 1), clampi(j, 0, N - 1))
			for k in 4:
				var q := Basis(Vector3.UP, k * PI / 2)
				var d := q * Vector3.RIGHT
				var from := Vector2i(i - roundi(d.x), j - roundi(d.z))
				if from.x < 0 or from.y < 0 or from.x > N or from.y > N:
					continue
				var p := o + q * Vector3(9.0, 0, 9.0)
				p.y = ground_y(p.x, p.z)
				_put("tlight", b, _at(p, k * PI / 2))
				_cyl(p, 0.14, 5.0)
				for l in ["r", "y", "g"]:
					_put("tl_%s%d" % [l, k % 2], b, _at(p, k * PI / 2))
	for s in 4:
		var q := Basis(Vector3.UP, s * PI / 2)
		for i in 22:
			var p := q * Vector3(-315 + i * 30 + rng.randf_range(-5, 5), 0, 334 + rng.randf_range(-6, 4))
			_put("palm", Vector2i(-1, s), _at(p, rng.randf() * TAU, rng.randf_range(0.9, 1.3)))
			_cyl(p, 0.2, 6.0)

var stalls: Array[Dictionary] = []
var kerb: Array[Dictionary] = []
const ADS := ["SODA POP\nICE COLD", "SLICK SAM, ATTORNEY\nHE'LL GET YOU OFF", "BLOCK RADIO 98.7\nALL NIGHT LONG", "RIDGE OUTFITTERS\nGEAR UP", "MEGA MATTRESS\nEVERYTHING MUST GO", "CITY LOTTO\nSOMEBODY'S GOTTA WIN", "BIG AL'S USED CARS\nNO QUESTIONS", "VOTE DUKE\nFOR MAYOR"]
func _life() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77
	var e := PITCH / 2 - ROAD
	var ad := 0
	for b: Vector2i in blocks:
		var c := block_c(b)
		var k: String = blocks[b]
		var busy := k in ["row", "mid", "tower", "plaza"]
		for i in 4:
			var q := Basis(Vector3.UP, i * PI / 2)
			var a := i * PI / 2
			var at := func(t: float, z: float) -> Vector3: return c + q * Vector3(t, WALK, z)
			if k != "gas":
				for j in 7:
					var t := -18.9 + j * 6.3
					if r.randf() < (0.52 if busy else 0.4): kerb.append({p = c + q * Vector3(t + r.randf_range(-0.4, 0.4), 0.01, e + 1.06), a = a + PI / 2 + r.randf_range(-0.02, 0.02), id = ["sedan", "sedan", "suv", "suv", "pickup", "van", "sports", "taxi", "sedan"][r.randi() % 9], paint = r.randi() % Data.PAINTS.size()})
			if k in ["gas", "strip", "bank", "ware", "parking"]: continue
			if r.randf() < 0.35: _put("newsbox", b, _at(at.call(-3.0, e - 0.75), a + PI)); _col(at.call(-3.0, e - 0.75) + Vector3.UP * 0.55, Vector3(1.4, 1.1, 0.4), a)
			if r.randf() < 0.45: _put("bags", b, _at(at.call(-22.6, e - 0.8), r.randf() * TAU))
			if r.randf() < 0.3: _put("bikes", b, _at(at.call(24.6, e - 1.0), a))
			if k != "house" and r.randf() < 0.34:
				var p: Vector3 = at.call(0.7, e - 1.05)
				_put("cart", b, _at(p, a)); _col(p + Vector3.UP * 0.6, Vector3(1.75, 1.2, 0.85), a)
				stalls.append({p = p, f = a, v = at.call(0.75, e - 0.33), c = at.call(0.5, e - 2.05), txt = "Hot dog  $5", hp = 35.0, n = 5, say = "sell"})
			if not busy or k == "plaza": continue
			if k == "row" and i % 2 == 1:
				_put("planter", b, _at(at.call(r.randf_range(-8, 8), 29.5), a + PI))
				continue
			for s: float in [-22.0, -10.0, 3.0, 15.0]:
				var x := r.randf()
				if x < 0.34:
					var cf: String = ["cafe_r", "cafe_g"][r.randi() % 2]
					for n in r.randi_range(2, 3): _put(cf, b, _at(at.call(s + n * 2.7, 29.4), a + PI))
				elif x < 0.48:
					var p: Vector3 = at.call(s + 1.2, 29.75)
					_put("stand", b, _at(p, a + PI)); _col(p + Vector3.UP * 0.6, Vector3(2.5, 1.2, 0.95), a)
					stalls.append({p = p, f = a + PI, v = at.call(s + 2.95, 29.6), c = at.call(s + 0.9, 31.0), txt = "Fresh fruit  $3", hp = 20.0, n = 3, say = "sell"})
				elif x < 0.6:
					var p: Vector3 = at.call(s, 29.45)
					_put("vending", b, _at(p, a + PI)); _col(p + Vector3.UP * 0.95, Vector3(1.0, 1.9, 0.8), a)
					stalls.append({p = p, f = a + PI, txt = "Soda  $2", hp = 12.0, n = 2})
				elif x < 0.8:
					for n in 2: _put("planter", b, _at(at.call(s + n * 3.4, 29.4), a + PI))
				else: _put("aboard", b, _at(at.call(s, 30.2), a + PI))
		if k in ["parking", "ware", "gas"] or k == "park" and b.x > 3:
			var p := c + Vector3(-26.0, WALK, 27.0) if k != "ware" else c + Vector3(27.5, WALK, 27.0)
			var a := PI + PI / 4 if k != "ware" else PI - PI / 4
			_put("billboard", b, _at(p, a)); _col(p + Vector3.UP * 3, Vector3(6.0, 6, 0.4), a)
			for f in 2:
				var l := Label3D.new(); l.text = ADS[ad % ADS.size()]; ad += 1
				l.font = load("res://fonts/BarlowCondensed-Bold.ttf"); l.font_size = 120; l.pixel_size = 0.0068; l.outline_size = 0; l.line_spacing = -18.0; l.modulate = [Color(0.5, 0.04, 0.03), Color(0.03, 0.12, 0.35), Color(0.06, 0.25, 0.1)][ad % 3]; l.shaded = true
				l.position = p + Basis(Vector3.UP, a) * Vector3(0, 3.6, 0.13 if f == 0 else -0.13); l.rotation.y = a + (0.0 if f == 0 else PI); l.visibility_range_end = 190.0; l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
				add_child(l)

func _slab_free(p: Vector3) -> void:
	var b := Vector2i(int((p.x + HALF) / PITCH), int((p.z + HALF) / PITCH))
	_put("pit", b, _at(p + Vector3(0, 0.008, 0)))

func _flush_mm() -> void:
	var bark := StandardMaterial3D.new()
	bark.albedo_texture = G.tex("concrete.webp")
	bark.albedo_color = Color(0.36, 0.27, 0.2)
	bark.roughness = 0.95
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://shaders/leaves.gdshader")
	leaf.set_shader_parameter("tex", G.tex("leaves.png"))
	var palm := leaf.duplicate()
	palm.set_shader_parameter("tex", G.tex("palm.png"))
	var pool_mat := StandardMaterial3D.new()
	pool_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pool_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pool_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	pool_mat.albedo_texture = G.tex("glow.png")
	pool_mat.albedo_color = Color(2.6, 1.85, 1.0, 0.5)
	var pit := StandardMaterial3D.new()
	pit.albedo_color = Color(0.09, 0.065, 0.045)
	var meshes := {}
	for k: Array in _mm:
		var n: String = k[0]
		if not meshes.has(n):
			var m: Mesh
			if n == "pool" or n == "pit":
				var pm := PlaneMesh.new()
				pm.size = Vector2(15, 15) if n == "pool" else Vector2(1.3, 1.3)
				pm.material = pool_mat if n == "pool" else pit
				m = pm
			elif n.begins_with("tl_"):
				m = G.mesh_of("res://assets/props/%s.glb" % n.left(4)).duplicate()
				var e := StandardMaterial3D.new()
				var col: Color = {r = Color(1, 0.05, 0.03), y = Color(1, 0.6, 0.05), g = Color(0.05, 1, 0.35)}[n[3]]
				e.albedo_color = col; e.emission_enabled = true; e.emission = col; e.emission_energy_multiplier = 2.2
				m.surface_set_material(0, e)
			elif n.begins_with("tree") or n in ["palm", "bush"]:
				var s := G.scene("res://assets/props/%s.glb" % n)
				m = s.find_children("*", "MeshInstance3D", true, false)[0].mesh
				m.surface_set_material(0, bark)
				m.surface_set_material(1, palm if n == "palm" else leaf)
				s.free()
			else:
				m = G.mesh_of("res://assets/props/%s.glb" % n) if n in ["light", "busstop", "tlight"] else G.merged(n)
				if n == "light":
					for i in m.get_surface_count():
						if m.surface_get_material(i).resource_name == "lamp":
							m.surface_set_material(i, lamp_mat)
			meshes[n] = m
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[n]
		var xs: Array = _mm[k]
		mm.instance_count = xs.size()
		for i in xs.size():
			mm.set_instance_transform(i, xs[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.set_meta("range", {pool = 170, pit = 60, bench = 90, trash = 80, hydrant = 70, mailbox = 80, bush = 100, dumpster = 100, ac = 150, tank = 300, cafe_r = 95, cafe_g = 95, cart = 110, stand = 85, newsbox = 65, planter = 80, bags = 65, bikes = 65, vending = 85, aboard = 60, awn_r = 95, awn_g = 95, awn_b = 95, billboard = 320, busstop = 130, light = 210, tlight = 210, container = 300, palm = 500}.get(n, 260 if n.begins_with("tree") else 190))
		mi.visibility_range_end = mi.get_meta("range") + 45.0
		if n in ["pool", "pit", "newsbox", "bags", "aboard", "planter", "hydrant", "bikes"] or n.begins_with("tl_"):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		if n == "pool":
			pools.append(mi)
		if n.begins_with("tl_"):
			if not tl.has(n): tl[n] = []
			tl[n].append(mi)
	_mm.clear()

func set_range(k: float) -> void:
	for c in get_children():
		if c is MultiMeshInstance3D:
			c.visibility_range_end = (c.get_meta("range") + 45.0) * k

func light_for(axis: int) -> String:
	var t := fmod(Time.get_ticks_msec() / 1000.0, 26.0)
	if axis == 1: t = fmod(t + 13.0, 26.0)
	return "g" if t < 10.0 else ("y" if t < 12.0 else "r")

func _process(dt: float) -> void:
	if not env:
		return
	if not G.world.freeze_time:
		tod = fmod(tod + dt * 24.0 / (G.world.day_len * 60.0), 24.0)
	var s := light_for(0) + light_for(1)
	if s != tl_state:
		tl_state = s
		for n: String in tl:
			var on: bool = n[3] == s[int(n[4])]
			for m in tl[n]:
				m.visible = on
	_sky_t -= dt
	if _sky_t <= 0:
		_sky_t = 0.5
		update_sky()
	if G.cam and rain.visible:
		rain.global_position = G.cam.global_position

func update_sky() -> void:
	var a := (tod - 6.0) / 24.0 * TAU
	var dir := Vector3(cos(a) * 0.85, sin(a), 0.42).normalized()
	var day := smoothstep(-0.2, 0.2, dir.y)
	var dusk := clampf(1.0 - absf(dir.y - 0.02) / 0.24, 0.0, 1.0)
	night = 1.0 - smoothstep(-0.02, 0.16, dir.y)
	var w: int = G.world.weather
	var cover: float = [0.28, 0.72, 1.0][w]
	if w == 2: night = maxf(night, 0.25)
	RenderingServer.global_shader_parameter_set("night", night)
	RenderingServer.global_shader_parameter_set("wet", 1.0 if w == 2 else 0.0)
	rain.visible = w == 2
	sky_mat.set_shader_parameter("sun_dir", dir)
	sky_mat.set_shader_parameter("day", day * (1.0 - cover * 0.35 * float(w > 0)))
	sky_mat.set_shader_parameter("dusk", dusk * (1.0 - 0.7 * float(w == 2)))
	sky_mat.set_shader_parameter("cover", cover)
	sky_mat.set_shader_parameter("drift", tod * 0.35)
	var moon := Vector3(-0.5, 0.55, -0.6).normalized()
	var ld := dir if dir.y > -0.02 else moon
	sun.look_at_from_position(Vector3.ZERO, -Vector3(ld.x, maxf(ld.y, 0.08), ld.z), Vector3.UP)
	var direct: float = [1.0, 0.45, 0.12][w]
	if dir.y > -0.02:
		sun.light_color = Color(1.0, 0.95, 0.87).lerp(Color(1.0, 0.55, 0.28), dusk)
		sun.light_energy = 1.45 * smoothstep(-0.02, 0.2, dir.y) * direct
	else:
		sun.light_color = Color(0.7, 0.79, 1.0)
		sun.light_energy = 0.4 * smoothstep(0.02, 0.15, -dir.y) * direct
	var amb := Color(0.5, 0.54, 0.68).lerp(Color(0.6, 0.7, 0.86), day).lerp(Color(0.72, 0.55, 0.52), dusk * 0.5)
	env.ambient_light_color = amb
	env.ambient_light_energy = lerpf(0.95, 1.25 + cover * 0.45, day)
	var fogc := Color(0.05, 0.065, 0.11).lerp(Color(0.56, 0.67, 0.8), day).lerp(Color(0.75, 0.42, 0.28), dusk * 0.55)
	if w == 2: fogc = fogc.lerp(Color(0.4, 0.43, 0.46) * day, 0.7)
	env.fog_light_color = fogc
	env.fog_depth_end = [950.0, 700.0, 330.0][w]
	lamp_mat.emission_energy_multiplier = night * 5.0
	for p in pools:
		p.visible = night > 0.25

var spawn_yaw := 0.0
func corner_spawn() -> Vector3:
	var c := block_c(Vector2i(3, 4))
	spawn_yaw = 0.35
	return c + Vector3(-4, WALK + 0.05, -PITCH / 2 + ROAD + 2.2)
