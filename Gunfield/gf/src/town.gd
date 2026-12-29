class_name Town extends Node3D
const HOUSE := Vector3(31, -25, -50)
const PADS := [[31., -25., 9.5, 19.], [66., -54., 11., 22.], [88., -26., 7.5, 16.], [60., -4., 7.5, 15.], [104., -70., 9., 18.], [-58., -38., 7., 14.], [-82., 34., 7., 15.], [-64., -94., 7., 14.], [-47., -106., 7.5, 14.], [-80., -112., 4., 9.], [112., 48., 4., 9.]]
const ROADS := [[Vector2(168, 26), Vector2(128, 14), Vector2(100, -8), Vector2(76, -34), Vector2(52, -26), Vector2(36, -8), Vector2(14, 12), Vector2(-28, 20), Vector2(-62, 2), Vector2(-68, -34), Vector2(-60, -76), Vector2(-88, -130), Vector2(-104, -186)], [Vector2(76, -34), Vector2(88, -56), Vector2(98, -60)], [Vector2(-62, 2), Vector2(-74, 26)]]
const BUILDINGS := [
	["log1", 66., -54., 30., "wood"], ["log2", 88., -26., -70., "wood"], ["shed", 60., -4., 200., "wood"], ["barn", 104., -70., 60., "wood"],
	["ruin", -58., -38., 70., "stone"], ["barn2", -82., 34., 130., "wood"], ["tent", -64., -94., 25., "wood"], ["camo", -47., -106., -20., "wood"], ["tower", -80., -112., 0., "wood"], ["tower2", 112., 48., 0., "wood"],
	["well", 48., -40., 20., "stone"], ["car0", 82., -44., 40., "metal"], ["car1", -36., 23., 100., "metal"], ["car2", 47., -14., 165., "metal"], ["car3", -72., -66., 10., "metal"],
	["truck", 91., -56., 75., "metal"], ["van", 18., 4.5, 140., "metal"], ["izh", 78., -20., 75., "metal"], ["oldcar", -24., -62., 55., "metal"], ["truck", 134., 21., 95., "metal"],
	["hay", 93., -74., 20., "wood"], ["hay", 96., -78., 95., "wood"], ["hay", -70., 38., 40., "wood"], ["hay", -40., 62., 10., "wood"], ["hay", 24., 70., 120., "wood"], ["hay", 62., 44., 60., "wood"], ["hay", -96., 60., 160., "wood"],
]
const SINK := {"log1": .12, "log2": .12, "shed": .1, "barn": .1, "barn2": .35, "ruin": .05, "camo": .1, "tent": .06, "tower": .3, "tower2": .3, "well": .12, "hay": .06}
static var meshes := {}
var world: World
var house: Node3D

static func road_at(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 99.
	for r: Array in ROADS:
		for i in r.size() - 1:
			var q := Geometry2D.get_closest_point_to_segment(p, r[i], r[i + 1])
			best = minf(best, q.distance_to(p))
	return best

static func clear_of(x: float, z: float, gap := 3.) -> bool:
	for p: Array in PADS:
		if Vector2(x - float(p[0]), z - float(p[1])).length() < float(p[2]) + gap:
			return false
	return road_at(x, z) > gap + 1.

static func mask() -> Image:
	var img := Image.create(1202, 1202, false, Image.FORMAT_L8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	for r: Array in ROADS:
		for i in r.size() - 1:
			var a: Vector2 = r[i]
			var b: Vector2 = r[i + 1]
			var lo := a.min(b) - Vector2(4, 4)
			var hi := a.max(b) + Vector2(4, 4)
			for y in range(int((lo.y + 300.5) * 2.), int((hi.y + 300.5) * 2.)):
				for x in range(int((lo.x + 300.5) * 2.), int((hi.x + 300.5) * 2.)):
					var p := Vector2(x, y) * .5 - Vector2(300.5, 300.5)
					var q := Geometry2D.get_closest_point_to_segment(p, a, b)
					var d := q.distance_to(p)
					if d > 3.:
						continue
					var v := 1. - smoothstep(1.1, 2.6, d)
					v *= lerpf(.55, 1., smoothstep(.15, .7, d))
					v *= rng.randf_range(.82, 1.)
					if v > img.get_pixel(x, y).r:
						img.set_pixel(x, y, Color(v, v, v))
	return img

static func stamp(img: Image, x: float, z: float, hx: float, hz: float, yaw: float, soft := 1.2) -> void:
	var r := Vector2(hx, hz).length() + soft
	var inv := Basis(Vector3.UP, -yaw)
	for py in range(int((z - r + 300.5) * 2.), int((z + r + 300.5) * 2.) + 1):
		for px in range(int((x - r + 300.5) * 2.), int((x + r + 300.5) * 2.) + 1):
			var l := inv * Vector3(px * .5 - 300.5 - x, 0, py * .5 - 300.5 - z)
			var d := maxf(absf(l.x) - hx, absf(l.z) - hz)
			var v := 1. - smoothstep(0., soft, d)
			if v > img.get_pixel(px, py).r:
				img.set_pixel(px, py, Color(v, v, v))

static func parts(n: String) -> Array:
	if not meshes.has(n):
		var q: Node3D = load("res://a/map/%s.glb" % n).instantiate()
		var out := []
		for m: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				var mt := m.mesh.surface_get_material(s) as BaseMaterial3D
				if mt:
					mt.metallic_specular = .3
					mt.roughness = maxf(mt.roughness, .6)
			out.append([m.mesh, m.transform, m.mesh.create_trimesh_shape()])
		q.free()
		meshes[n] = out
	return meshes[n]

static func solid(n: String, mat: String) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.set_meta("mat", mat)
	for p: Array in parts(n):
		var m := MeshInstance3D.new()
		m.mesh = p[0]
		m.transform = p[1]
		b.add_child(m)
		var c := CollisionShape3D.new()
		c.shape = p[2]
		c.transform = p[1]
		b.add_child(c)
	return b

func build(m: Image) -> void:
	for e: Array in BUILDINGS:
		var b := solid(e[0], e[4])
		b.position = Vector3(e[1], world.h(e[1], e[2]) - float(SINK.get(e[0], .05)), e[2])
		b.rotation.y = deg_to_rad(e[3])
		if e[0].begins_with("car") or e[0] in ["truck", "van", "izh", "oldcar", "hay"]:
			var bx := b.basis
			var f := bx.z * 1.6
			var r := bx.x * .8
			var y := func(v: Vector3) -> Vector3: return Vector3(v.x, world.h(v.x, v.z), v.z)
			var a: Vector3 = (y.call(b.position + f) as Vector3) - (y.call(b.position - f) as Vector3)
			var c: Vector3 = (y.call(b.position + r) as Vector3) - (y.call(b.position - r) as Vector3)
			b.basis = Basis(c.normalized(), a.cross(c).normalized(), a.normalized()).orthonormalized()
		add_child(b)
		var bb: AABB = (parts(e[0])[0][0] as Mesh).get_aabb()
		var hx := bb.size.x * .5
		var hz := bb.size.z * .5
		if e[0] in ["log1", "log2"]:
			hx *= .72
			hz *= .72
		stamp(m, e[1], e[2], hx - .3, hz - .3, deg_to_rad(e[3]), .5)
	make_house(m)

func mat(n: String) -> StandardMaterial3D:
	var t := StandardMaterial3D.new()
	if n == "glass":
		t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.albedo_color = Color(.55, .62, .62, .16)
		t.roughness = .06
		t.metallic_specular = .8
		t.cull_mode = BaseMaterial3D.CULL_DISABLED
		return t
	var f: String = {"ext_plaster": "painted_plaster_wall", "trim": "white_planks_clean"}.get(n, n)
	t.albedo_texture = load("res://a/tex/%s_Diffuse.jpg" % f)
	t.normal_enabled = true
	t.normal_texture = load("res://a/tex/%s_nor_gl.jpg" % f)
	t.roughness_texture = load("res://a/tex/%s_Rough.jpg" % f)
	t.vertex_color_use_as_albedo = true
	t.metallic_specular = .3
	t.albedo_color = {"clay_roof_tiles_02": Color(.75, .7, .68), "ext_plaster": Color(.88, .78, .58), "trim": Color(.72, .70, .62), "raw_plank_wall": Color(.62, .56, .48), "decrepit_wallpaper": Color(.8, .8, .76), "painted_plaster_wall": Color(.8, .8, .76)}.get(n, Color(.82, .82, .82))
	return t

func make_house(m: Image) -> void:
	house = Node3D.new()
	house.position = Vector3(HOUSE.x, world.h(HOUSE.x, HOUSE.y) + .12, HOUSE.y)
	house.rotation.y = deg_to_rad(HOUSE.z)
	add_child(house)
	stamp(m, HOUSE.x, HOUSE.y, 5.3, 4.3, house.rotation.y, 1.1)
	var st := house.transform * Vector3(1.55, 0, 6.4)
	stamp(m, st.x, st.z, 1.5, 2.4, house.rotation.y, 1.4)
	var q: Node3D = load("res://a/map/house.glb").instantiate()
	for g: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
		var gn := str(g.name)
		var o := MeshInstance3D.new()
		o.mesh = g.mesh
		for s in g.mesh.get_surface_count():
			g.mesh.surface_set_material(s, mat(g.mesh.surface_get_material(s).resource_name))
		if gn.begins_with("door"):
			var d := AnimatableBody3D.new()
			d.sync_to_physics = false
			d.position = g.position
			d.set_meta("mat", "wood")
			d.set_meta("door", 1. if gn == "door_a" else -1.)
			var c := CollisionShape3D.new()
			c.shape = g.mesh.create_convex_shape()
			d.add_child(o)
			d.add_child(c)
			house.add_child(d)
			continue
		if not gn.begins_with("ramp"):
			if gn.ends_with("glass"):
				o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			house.add_child(o)
		if gn.begins_with("w_") or gn.begins_with("ramp"):
			var b := StaticBody3D.new()
			b.set_meta("mat", "stone" if "plaster" in gn or "clay" in gn or "wallpaper" in gn else "wood")
			var c := CollisionShape3D.new()
			c.shape = g.mesh.create_trimesh_shape()
			(c.shape as ConcavePolygonShape3D).backface_collision = true
			b.add_child(c)
			house.add_child(b)
	q.free()
	var rp := ReflectionProbe.new()
	rp.size = Vector3(9.9, 2.72, 7.9)
	rp.position = Vector3(0, .45 + 1.36, 0)
	rp.interior = true
	rp.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	rp.ambient_color = Color(.62, .66, .72)
	rp.ambient_color_energy = 1.35
	rp.blend_distance = .25
	rp.intensity = 1.5
	house.add_child(rp)
	for w: Array in [[-2.7, 3.2, 1.], [2.5, 3.2, 1.], [-2.7, -3.2, 1.], [3.75, -3.2, 1.], [-4.2, 0., 1.], [4.2, 0., 1.]]:
		var l := OmniLight3D.new()
		l.position = Vector3(w[0], 1.95, w[1])
		l.omni_range = 3.6
		l.light_energy = .6
		l.light_color = Color(.8, .88, 1.)
		l.light_specular = .6
		l.distance_fade_enabled = true
		l.distance_fade_begin = 25.
		l.distance_fade_length = 10.
		house.add_child(l)
	for f: Array in [["Old bed", -4.05, -2.6, 0.], ["Wooden drawer", -.42, 1.5, -90.], ["Bookshelf", -4.3, 3.5, 180.], ["Wooden chair", -1.2, -2.9, 30.],
		["Masonry heater", 3.95, 3.05, 180.], ["Electric stove", 2.55, 3.35, 180.], ["Painted cabinet", .45, 2.6, 90.], ["Old table", 2.6, -.4, 90.], ["Wooden chair", 1.85, -.5, 80.], ["Wooden chair", 3.35, -.2, -95.], ["Sofa", 3.7, -2.9, 0.], ["Old shelves", .3, -.6, 90.], ["Old TV", 1.0, 3.3, 170.]]:
		furnish(f[0], Vector3(f[1], .47, f[2]), f[3])
	for f: Array in [["Oil lamp", 2.6, 1.32, -.4, 20.], ["Boombox", -.42, 1.45, 1.5, -80.], ["Food cans", 2.5, 1.32, -.9, 0.]]:
		furnish(f[0], Vector3(f[1], f[2], f[3]), f[4])

func furnish(n: String, p: Vector3, yaw: float) -> void:
	for i in Props.L.size():
		if Props.L[i][0] == n:
			for b: Node3D in Props.make(i):
				b.position = house.transform * (p + Vector3.UP * (float(b.get_meta("half")) + .01))
				b.rotation.y = house.rotation.y + deg_to_rad(yaw)
				add_child(b)
				b.reset_physics_interpolation()
				if n == "Food cans":
					p += Vector3(randf_range(-.1, .1), 0, .13)
			return
