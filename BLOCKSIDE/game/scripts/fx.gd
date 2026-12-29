class_name FX
extends Node3D

class Puffs:
	var mm := MultiMesh.new()
	var n := 0
	var p := []
	func _init(parent: Node, shader: String, tex: String, cap: int) -> void:
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		var q := QuadMesh.new()
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % shader)
		m.set_shader_parameter("tex", G.tex(tex))
		q.material = m
		mm.mesh = q
		mm.instance_count = cap
		mm.visible_instance_count = 0
		mm.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 400, 1200))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		parent.add_child(mi)
	func add(pos: Vector3, vel: Vector3, life: float, s0: float, s1: float, col: Color, drag := 1.0, grav := 0.0) -> void:
		if p.size() >= mm.instance_count:
			p.pop_front()
		p.append([pos, vel, life, life, s0, s1, col, drag, grav, randf() * TAU])
	func step(dt: float) -> void:
		var i := 0
		while i < p.size():
			var a: Array = p[i]
			a[2] -= dt
			if a[2] <= 0:
				p[i] = p[-1]
				p.pop_back()
				continue
			a[1] = a[1] * (1.0 - minf(a[7] * dt, 1.0)) + Vector3.DOWN * a[8] * dt
			a[0] += a[1] * dt
			i += 1
		mm.visible_instance_count = p.size()
		for j in p.size():
			var a: Array = p[j]
			var t: float = 1.0 - a[2] / a[3]
			mm.set_instance_transform(j, Transform3D(Basis().scaled(Vector3.ONE * lerpf(a[4], a[5], sqrt(t))), a[0]))
			var c: Color = a[6]
			c.a *= minf(t * 12.0, 1.0) * (1.0 - t)
			mm.set_instance_color(j, c)
			mm.set_instance_custom_data(j, Color(a[9] + t * 0.8, 0, 0))

var smoke: Puffs
var fire: Puffs
var decals := {}
var tracers: MultiMesh
var tr := []
var lights: Array[OmniLight3D] = []
var shells := []
var shell_i := 0

func _ready() -> void:
	smoke = Puffs.new(self, "puff", "smoke.png", 260)
	fire = Puffs.new(self, "puff_add", "glow.png", 260)
	for d: Array in [["hole", 0.11, 180], ["scorch", 1.0, 16]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var q := PlaneMesh.new()
		q.size = Vector2.ONE
		var m := StandardMaterial3D.new()
		m.albedo_texture = G.tex(d[0] + ".png")
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.9
		m.render_priority = 1
		q.material = m
		mm.mesh = q
		mm.instance_count = d[2]
		mm.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 400, 1200))
		for i in d[2]:
			mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -40, 0)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		decals[d[0]] = [mm, 0, d[1]]
	tracers = MultiMesh.new()
	tracers.transform_format = MultiMesh.TRANSFORM_3D
	var b := BoxMesh.new()
	b.size = Vector3(0.018, 0.018, 1)
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.albedo_color = Color(1.0, 0.75, 0.4, 0.6)
	b.material = tm
	tracers.mesh = b
	tracers.instance_count = 60
	tracers.visible_instance_count = 0
	tracers.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 400, 1200))
	var ti := MultiMeshInstance3D.new()
	ti.multimesh = tracers
	ti.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ti.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(ti)
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1, 0.72, 0.38)
		l.visible = false
		l.omni_range = 9
		l.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(l)
		lights.append(l)
	for i in 26:
		var mi := MeshInstance3D.new()
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(mi)
		shells.append([mi, Vector3.ZERO, 0.0, Vector3.ZERO, 0.0, false])

func light(pos: Vector3, e: float, r: float) -> void:
	var l := lights[0]
	for k in lights:
		if k.light_energy < l.light_energy or not k.visible:
			l = k
	l.global_position = pos
	l.light_energy = e
	l.omni_range = r
	l.visible = true

func shell(kind: String, pos: Vector3, vel: Vector3) -> void:
	var s: Array = shells[shell_i]
	shell_i = (shell_i + 1) % shells.size()
	var mi: MeshInstance3D = s[0]
	mi.mesh = G.mesh_of("res://assets/guns/%s.glb" % kind)
	mi.global_position = pos
	mi.visible = true
	mi.rotation = Vector3(randf(), randf() * 6, randf())
	s[1] = vel; s[2] = 3.5; s[3] = Vector3(randf_range(-20, 20), randf_range(-20, 20), randf_range(-9, 9)); s[4] = G.city.ground_y(pos.x, pos.z) + 0.012; s[5] = false
	var g := G.ray(pos, pos + Vector3.DOWN * 4.0, G.WORLD | G.CAR)
	if g: s[4] = g.position.y + 0.012

func tracer(a: Vector3, b: Vector3) -> void:
	if tr.size() < 60 and a.distance_to(b) > 4.0:
		tr.append([a, (b - a).normalized(), a.distance_to(b), 0.0])

func decal(kind: String, pos: Vector3, n: Vector3, size := 0.0) -> void:
	var d: Array = decals[kind]
	var s: float = (size if size > 0 else d[2]) * randf_range(0.8, 1.2)
	var x := n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.UP).normalized()
	x = x.rotated(n, randf() * TAU)
	d[0].set_instance_transform(d[1], Transform3D(Basis(x * s, n, x.cross(n) * s), pos + n * (0.012 + 0.0001 * d[1])))
	d[1] = (d[1] + 1) % d[0].instance_count

func impact(pos: Vector3, n: Vector3, hit: Object) -> void:
	var metal: bool = hit is Car or (hit is Prop and hit.d.snd == "metal")
	if hit is Breakable:
		if hit.kind == "glass": return
		metal = true
	elif hit is StaticBody3D:
		decal("hole", pos, n)
	if metal:
		G.play3("metal", pos, -9.0, 5.0, 0.2)
		for i in 5:
			fire.add(pos, (n + Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1))) * randf_range(2, 5), randf_range(0.1, 0.3), 0.05, 0.02, Color(1, 0.7, 0.3, 1.5), 1.0, 9.0)
	else:
		G.play3("impact" if randf() < 0.8 else "ric", pos, -8.0, 5.0, 0.2)
		for i in 3:
			smoke.add(pos, n * randf_range(0.6, 2.2) + Vector3(randf_range(-0.6, 0.6), randf_range(0, 0.8), randf_range(-0.6, 0.6)), randf_range(0.4, 0.9), 0.08, randf_range(0.4, 0.8), Color(0.55, 0.52, 0.48, 0.5) * lerpf(1.0, 0.2, G.city.night), 2.5)

func muzzle(pos: Vector3, dir: Vector3, big: bool) -> void:
	light(pos + dir * 0.2, 3.0 if big else 1.8, 11 if big else 8)
	smoke.add(pos + dir * 0.15, dir * 1.4 + Vector3.UP * 0.4, 0.55, 0.06, 0.5 if big else 0.3, Color(0.7, 0.7, 0.7, 0.2) * lerpf(1.0, 0.3, G.city.night), 3.0)

func explosion(pos: Vector3, r: float) -> void:
	light(pos + Vector3.UP, 14.0, r * 4.0)
	for i in 22:
		var d := Vector3(randf_range(-1, 1), randf_range(-0.2, 1.3), randf_range(-1, 1))
		fire.add(pos + d * 0.4, d * r * randf_range(0.8, 1.9), randf_range(0.25, 0.65), r * 0.25, r * randf_range(0.5, 0.95), Color(1.0, randf_range(0.35, 0.6), 0.12, 1.0), 3.5)
	for i in 16:
		var d := Vector3(randf_range(-1, 1), randf_range(0, 1.4), randf_range(-1, 1))
		smoke.add(pos + d * 0.6, d * r * randf_range(0.4, 1.0) + Vector3.UP * 1.2, randf_range(1.6, 3.6), r * 0.3, r * randf_range(0.8, 1.4), Color(0.1, 0.095, 0.09, 0.85), 1.7, -0.8)
	for i in 18:
		fire.add(pos, Vector3(randf_range(-1, 1), randf_range(0.3, 1.5), randf_range(-1, 1)) * r * randf_range(1.5, 3.2), randf_range(0.5, 1.2), 0.12, 0.04, Color(1, 0.6, 0.2, 2.0), 0.6, 12.0)

func _process(dt: float) -> void:
	smoke.step(dt)
	fire.step(dt)
	for l in lights:
		if l.visible:
			l.light_energy *= exp(-dt * (22.0 if l.omni_range < 14 else 6.0))
			if l.light_energy < 0.05:
				l.visible = false
				l.light_energy = 0.0
	var i := 0
	while i < tr.size():
		tr[i][3] += dt * 320.0
		if tr[i][3] > tr[i][2]:
			tr[i] = tr[-1]
			tr.pop_back()
		else:
			i += 1
	tracers.visible_instance_count = tr.size()
	for j in tr.size():
		var t: Array = tr[j]
		var ln := minf(9.0, t[2] - t[3])
		var b := Basis.looking_at(t[1], Vector3.UP if absf(t[1].y) < 0.98 else Vector3.RIGHT)
		b.z *= ln
		tracers.set_instance_transform(j, Transform3D(b, t[0] + t[1] * (t[3] + ln / 2)))
	for s: Array in shells:
		if s[2] > 0:
			s[2] -= dt
			var mi: MeshInstance3D = s[0]
			if s[2] <= 0:
				mi.visible = false
				continue
			if s[1] != Vector3.ZERO:
				s[1].y -= 11.0 * dt
				mi.position += s[1] * dt
				mi.rotation += s[3] * dt
				if mi.position.y < s[4]:
					mi.position.y = s[4]
					if not s[5]:
						G.play3("shell", mi.position, -16.0, 2.5, 0.15)
						s[5] = true
					s[1] = Vector3(s[1].x * 0.4, -s[1].y * 0.35, s[1].z * 0.4)
					if s[1].length() < 0.5:
						s[1] = Vector3.ZERO
						mi.rotation = Vector3(0, mi.rotation.y, 0)
