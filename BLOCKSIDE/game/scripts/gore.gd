class_name Gore
extends Node3D

const KINDS := {chunk = 70, meat = 40, bone = 34, brain = 16, guts = 14, skull = 16}
const STUMP := {Head = 0.062, LeftArm = 0.062, RightArm = 0.062, LeftForeArm = 0.045, RightForeArm = 0.045, LeftUpLeg = 0.092, RightUpLeg = 0.092, LeftLeg = 0.06, RightLeg = 0.06}
const DROPS := 260
const SPLATS := 520
var now := 0.0
var drops := []
var dmm := MultiMesh.new()
var smm := MultiMesh.new()
var smat := ShaderMaterial.new()
var si := 0
var gibs := []
var gmm := {}
var spurts := []
var limbs: Array[RigidBody3D] = []
var screen: Array[TextureRect] = []
var smoke_mist := 0
var mat := ShaderMaterial.new()
var ray_n := 0

func _ready() -> void:
	mat.shader = preload("res://shaders/gore.gdshader")
	var far := AABB(Vector3(-600, -50, -600), Vector3(1200, 400, 1200))
	var sm := SphereMesh.new()
	sm.radius = 0.5; sm.height = 1.0; sm.radial_segments = 6; sm.rings = 3
	var dm := StandardMaterial3D.new()
	dm.albedo_color = Color(0.3, 0.008, 0.008); dm.roughness = 0.12
	sm.material = dm
	_mm(dmm, sm, DROPS, far)
	dmm.visible_instance_count = 0
	smat.shader = preload("res://shaders/blooddecal.gdshader")
	smat.set_shader_parameter("atlas", G.tex("bloodatlas.png"))
	smat.render_priority = 2
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	q.material = smat
	smm.use_custom_data = true
	_mm(smm, q, SPLATS, far)
	for i in SPLATS: smm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -40, 0)))
	for k: String in KINDS:
		var m := MultiMesh.new()
		var ms := mesh(k)
		_mm(m, ms, KINDS[k], far)
		m.visible_instance_count = 0
		gmm[k] = m
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	for i in 7:
		var t := TextureRect.new()
		var a := AtlasTexture.new()
		a.atlas = _mask()
		a.region = Rect2(0, 0, 512, 512)
		t.texture = a
		t.modulate = Color(0.32, 0.0, 0.0, 0.0)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cl.add_child(t)
		screen.append(t)

func _mask() -> ImageTexture:
	if has_meta("mask"): return get_meta("mask")
	var src: Image = G.tex("bloodatlas.png").get_image()
	if src.is_compressed(): src.decompress()
	src = src.get_region(Rect2i(0, 0, 512, 512))
	src.clear_mipmaps()
	src.convert(Image.FORMAT_RGBA8)
	var b := src.get_data()
	for i in range(0, b.size(), 4):
		b[i + 3] = b[i]; b[i] = 255; b[i + 1] = 255; b[i + 2] = 255
	var t := ImageTexture.create_from_image(Image.create_from_data(512, 512, false, Image.FORMAT_RGBA8, b))
	set_meta("mask", t)
	return t

func _mm(m: MultiMesh, ms: Mesh, n: int, box: AABB) -> void:
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = ms
	m.instance_count = n
	m.custom_aabb = box
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)

func mesh(k: String) -> Mesh:
	var s := G.scene("res://assets/gore/%s.glb" % k)
	var m: ArrayMesh = s.find_children("*", "MeshInstance3D", true, false)[0].mesh
	m.surface_set_material(0, mat)
	s.free()
	return m

func splat(pos: Vector3, n: Vector3, size: float, cell := 0, dir := Vector3.ZERO, alpha := 1.0) -> void:
	var z := dir - n * dir.dot(n)
	if cell == 3: z = Vector3.DOWN - n * Vector3.DOWN.dot(n)
	if z.length_squared() < 0.001: z = n.cross(Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) + Vector3(0.01, 0.02, 0.03))
	z = z.normalized()
	if cell == 0: z = z.rotated(n, randf() * TAU)
	smm.set_instance_transform(si, Transform3D(Basis(n.cross(z) * size, n, z * size * (1.0 if cell != 1 else 1.5)), pos + n * (0.006 + 0.00002 * si)))
	smm.set_instance_custom_data(si, Color(cell, now, 0, alpha))
	si = (si + 1) % SPLATS

func drop(pos: Vector3, vel: Vector3, size: float) -> void:
	if drops.size() < DROPS:
		drops.append([pos, vel, size, 0.0, pos])

func spray(pos: Vector3, dir: Vector3, n: int, speed: float, spread: float) -> void:
	if not G.cfg.blood: return
	for i in n:
		var d := (dir + Vector3(randfn(0, spread), randfn(0, spread), randfn(0, spread))).normalized()
		drop(pos, d * speed * randf_range(0.25, 1.1), randf_range(0.008, 0.026))
	for i in mini(1 + n / 7, 6):
		G.fx.smoke.add(pos, dir * randf_range(0.6, speed * 0.4) + Vector3(randf_range(-0.7, 0.7), randf_range(-0.2, 0.9), randf_range(-0.7, 0.7)), randf_range(0.25, 0.6), 0.08, randf_range(0.3, 0.75), Color(0.26, 0.005, 0.005, 0.7), 3.0, 2.5)
	if n > 8:
		_screen(pos, n)

func _screen(pos: Vector3, n: int) -> void:
	var c := G.cam
	var d := pos.distance_to(c.global_position)
	if d > 2.8 or c.is_position_behind(pos): return
	var v := get_viewport().get_visible_rect().size
	for i in mini(int(n / 12.0) + 1, 4):
		var t := screen[0]
		for k in screen:
			if k.modulate.a < t.modulate.a: t = k
		var s := randf_range(0.1, 0.34) * v.y * (3.2 - d) / 1.6
		t.size = Vector2(s, s)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.position = Vector2(randf() * v.x, randf() * v.y) - t.size / 2
		t.modulate.a = 0.85

func through(pos: Vector3, dir: Vector3, power: float) -> void:
	if not G.cfg.blood: return
	var h := G.ray(pos, pos + dir * (2.5 + power * 2.5) + Vector3.DOWN * 0.7, G.WORLD)
	if h:
		var up: float = h.normal.y
		splat(h.position, h.normal, randf_range(0.5, 0.9) * (0.7 + power), 0 if up < 0.5 else 1, dir)
		if up < 0.5 and randf() < 0.8:
			splat(h.position + Vector3.DOWN * 0.1, h.normal, randf_range(0.6, 1.1) * (0.6 + power * 0.6), 3)

func hit(pos: Vector3, dir: Vector3, power: float) -> void:
	if not G.cfg.blood: return
	spray(pos, dir, int(5 + power * 12), 3.0 + power * 3.5, 0.35)
	spray(pos, -dir, int(2 + power * 4), 1.8, 0.5)
	through(pos, dir, power)

func gib(kind: String, pos: Vector3, vel: Vector3, sc := 1.0) -> void:
	if not G.cfg.blood: return
	var c := 0
	var old := -1
	for i in gibs.size():
		if gibs[i][0] == kind:
			c += 1
			if old < 0: old = i
	if c >= KINDS[kind]: gibs.remove_at(old)
	gibs.append([kind, pos, vel, Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU).scaled(Vector3.ONE * sc * randf_range(0.7, 1.35)), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * randf_range(4, 16), 0.0, false, 0])

func burst(pos: Vector3, vel: Vector3, list: Dictionary, speed: float) -> void:
	for k: String in list:
		for i in list[k]:
			gib(k, pos + Vector3(randf_range(-0.08, 0.08), randf_range(-0.08, 0.08), randf_range(-0.08, 0.08)), vel + Vector3(randf_range(-1, 1), randf_range(-0.2, 1.2), randf_range(-1, 1)) * speed * randf_range(0.4, 1.0))

func stump(parent: Node3D, xf: Transform3D, r: float, spurt: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = mesh("stump")
	parent.add_child(m)
	m.transform = xf * Transform3D(Basis().scaled(Vector3.ONE * r), Vector3.ZERO)
	if spurt > 0: spurts.append([m, spurt, spurt])

func add_limb(b: RigidBody3D) -> void:
	limbs.append(b)
	G.main.add_child(b)
	while limbs.size() > 26:
		var o = limbs.pop_front()
		if is_instance_valid(o): o.queue_free()

func clear() -> void:
	for b in limbs:
		if is_instance_valid(b): b.queue_free()
	limbs.clear(); gibs.clear(); drops.clear(); spurts.clear()
	for i in SPLATS: smm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -40, 0)))

func _process(dt: float) -> void:
	now += dt
	smat.set_shader_parameter("now", now)
	for t in screen:
		if t.modulate.a > 0: t.modulate.a = maxf(t.modulate.a - dt * (0.12 if t.modulate.a > 0.4 else 0.3), 0)
	ray_n += 1
	var i := 0
	while i < drops.size():
		var a: Array = drops[i]
		a[3] += dt
		a[1] = a[1] * (1.0 - 0.35 * dt) + Vector3.DOWN * 9.8 * dt
		var p: Vector3 = a[0]
		var q: Vector3 = p + a[1] * dt
		var gone: bool = a[3] > 3.0
		var h := {}
		if not gone and (i + ray_n) % 2 == 0:
			h = G.ray(a[4], q + a[1].normalized() * 0.02, G.WORLD)
			a[4] = q
		if h:
			gone = true
			if a[2] > 0.011 or randf() < 0.4:
				var v: Vector3 = a[1]
				splat(h.position, h.normal, a[2] * randf_range(5.0, 11.0), 0 if v.normalized().dot(-h.normal) > 0.55 else 1, v, 0.95)
		if gone:
			drops[i] = drops[-1]
			drops.pop_back()
			continue
		a[0] = q
		i += 1
	dmm.visible_instance_count = drops.size()
	for j in drops.size():
		var a: Array = drops[j]
		var v: Vector3 = a[1]
		var b := Basis.looking_at(v, Vector3.UP if absf(v.normalized().y) < 0.98 else Vector3.RIGHT)
		dmm.set_instance_transform(j, Transform3D(Basis(b.x * a[2], b.y * a[2], b.z * a[2] * (1.0 + v.length() * 0.45)), a[0]))
	var cnt := {}
	for k: String in KINDS: cnt[k] = 0
	i = 0
	while i < gibs.size():
		var g: Array = gibs[i]
		g[5] += dt
		if g[5] > 70.0:
			gibs.remove_at(i)
			continue
		if not g[6]:
			g[2] += Vector3.DOWN * 9.8 * dt
			var p: Vector3 = g[1]
			var h := G.ray(p, p + g[2] * dt + g[2].normalized() * 0.03, G.WORLD | G.CAR)
			if h:
				var n: Vector3 = h.normal
				var sp: float = g[2].length()
				if g[7] < 4 and h.collider is StaticBody3D: splat(h.position, n, randf_range(0.18, 0.45), 0 if n.y > 0.5 or randf() < 0.5 else 3, g[2])
				if g[7] == 0 and sp > 3.0: G.play3("squish", p, -9.0, 4.0, 0.2)
				g[7] += 1
				g[1] = h.position + n * 0.018
				g[2] = g[2].bounce(n) * 0.28
				g[2] -= (g[2] - n * g[2].dot(n)) * 0.35
				g[4] *= 0.5
				if n.y > 0.6 and g[2].length() < 0.7:
					g[6] = true
			else:
				g[1] = p + g[2] * dt
				g[3] = Basis(g[4].normalized(), g[4].length() * dt) * g[3] if g[4].length_squared() > 0.01 else g[3]
				if g[0] != "skull" and randf() < dt * 9.0: drop(g[1], g[2] * 0.4, 0.014)
		gmm[g[0]].set_instance_transform(cnt[g[0]], Transform3D(g[3], g[1]))
		cnt[g[0]] += 1
		i += 1
	for k: String in KINDS: gmm[k].visible_instance_count = cnt[k]
	i = 0
	while i < spurts.size():
		var s: Array = spurts[i]
		s[1] -= dt
		if s[1] <= 0 or not is_instance_valid(s[0]):
			spurts.remove_at(i)
			continue
		var f: float = s[1] / s[2]
		var pulse := maxf(sin(now * 8.5 + i), 0.0)
		if randf() < dt * (18.0 + 90.0 * pulse) * f:
			var xf: Transform3D = s[0].global_transform
			for k in 1 + int(pulse * 2.5 * f): drop(xf.origin, xf.basis.z.normalized().slerp(Vector3.UP, 0.12) * (0.8 + 3.4 * pulse * f) + Vector3(randfn(0, 0.25), randfn(0, 0.25), randfn(0, 0.25)), randf_range(0.01, 0.024))
		i += 1
