class_name Fx extends Node3D
var bullets := []
var player: Player
var decals: Array = []
var cases: Array[RigidBody3D] = []
var flash: MeshInstance3D
var flash_l: OmniLight3D
var flash_t := 0.
var puff_mat := {}
var hole := {}
var case_mesh := {}
var soft: Texture2D
signal hit_steel(dist: float)

func radial(sharp: float, noise_amt: float, size := 64) -> ImageTexture:
	var im := Image.create(size, size, true, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new()
	fn.frequency = 4.5 / size
	for y in size:
		for x in size:
			var r := Vector2(x + .5, y + .5).distance_to(Vector2(size, size) * .5) / (size * .5)
			var a := pow(clampf(1. - r, 0., 1.), sharp) * clampf(1. + fn.get_noise_2d(x, y) * noise_amt, 0., 2.)
			im.set_pixel(x, y, Color(1, 1, 1, clampf(a, 0., 1.)))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func hole_tex(core: Color, rim: Color, r0: float) -> ImageTexture:
	var im := Image.create(64, 64, true, Image.FORMAT_RGBA8)
	var fn := FastNoiseLite.new()
	fn.frequency = .13
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length() / 32. + fn.get_noise_2d(x, y) * .16
			var c := core if r < r0 else rim
			var a := 1. if r < r0 else clampf(1. - (r - r0) / (.85 - r0), 0., 1.) * rim.a
			im.set_pixel(x, y, Color(c.r, c.g, c.b, a))
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	soft = radial(1.4, 1.5)
	hole = {"metal": hole_tex(Color(.03, .03, .03), Color(.55, .54, .52, .8), .3), "wood": hole_tex(Color(.05, .03, .02), Color(.55, .42, .27, .7), .3), "stone": hole_tex(Color(.16, .15, .14), Color(.62, .6, .56, .75), .35)}
	for k: String in ["dirt", "smoke", "stone", "wood"]:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = soft
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		m.roughness = 1.
		m.albedo_color = {"dirt": Color(.30, .24, .16), "smoke": Color(.72, .72, .74), "stone": Color(.62, .6, .57), "wood": Color(.55, .44, .3)}[k]
		puff_mat[k] = m
	var q := QuadMesh.new()
	q.size = Vector2(.15, .15)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_texture = radial(2.4, 2.8)
	fm.albedo_color = Color(1., .72, .36) * 3.
	fm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fm.billboard_keep_scale = true
	q.material = fm
	flash = MeshInstance3D.new()
	flash.mesh = q
	flash.visible = false
	add_child(flash)
	flash_l = OmniLight3D.new()
	flash_l.light_color = Color(1., .74, .42)
	flash_l.omni_range = 5.
	flash_l.light_energy = 0.
	add_child(flash_l)
	var brass := StandardMaterial3D.new()
	brass.albedo_color = Color(.76, .58, .28)
	brass.metallic = .9
	brass.roughness = .32
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(.33, .34, .26)
	steel.metallic = .6
	steel.roughness = .5
	for c: Array in [["m4", .0048, .045, brass], ["akm", .0056, .039, steel], ["glock", .0049, .019, brass], ["m1911", .006, .0228, brass], ["ump", .006, .0228, brass], ["fal", .006, .051, brass], ["mosin", .0062, .054, brass], ["awm", .0074, .07, brass]]:
		var cy := CylinderMesh.new()
		cy.top_radius = c[1] * (.66 if float(c[2]) > .03 else 1.)
		cy.bottom_radius = c[1]
		cy.height = c[2]
		cy.radial_segments = 10
		cy.rings = 0
		cy.material = c[3]
		case_mesh[c[0]] = cy

func fire(from: Vector3, dir: Vector3, g: Dictionary) -> void:
	var n: int = g.get("pellets", 1)
	for i in n:
		var d := dir
		if n > 1:
			var s := deg_to_rad(float(g.cone))
			d = (dir + Basis.looking_at(dir) * Vector3(randfn(0., s), randfn(0., s), 0)).normalized()
		else:
			d = (dir + Basis.looking_at(dir) * Vector3(randfn(0., .0005), randfn(0., .0005), 0)).normalized()
		bullets.append([from, d * float(g.v), float(g.k), 0., g.cal, n, i])
	for o: Node3D in get_tree().get_nodes_in_group("npc"):
		if o.global_position.distance_to(from) < (150. if o is Animal else 70.):
			o.scare(9.)
	flash.global_position = from + dir * .05
	flash.rotation.z = randf() * TAU
	flash.scale = Vector3.ONE * randf_range(.7, 1.25) * (1.7 if n > 1 else 1.)
	flash.visible = true
	flash_l.global_position = from + dir * .12
	flash_l.light_energy = 1.6
	flash_t = .035
	puff(from + dir * .12, dir, "smoke", 5 if n == 1 else 12, 1.6, .16, .55, .16)

func puff(p: Vector3, dir: Vector3, kind: String, n: int, speed: float, size: float, life: float, alpha: float, grav := 0., spread := 22.) -> void:
	var c := CPUParticles3D.new()
	c.emitting = false
	c.one_shot = true
	c.explosiveness = .95
	c.amount = n
	c.lifetime = life
	c.direction = dir
	c.spread = spread
	c.initial_velocity_min = speed * .3
	c.initial_velocity_max = speed
	c.damping_min = speed * 1.2
	c.damping_max = speed * 1.8
	c.gravity = Vector3(.25, grav, .15)
	c.angle_max = 360.
	c.scale_amount_min = .5
	c.scale_amount_max = 1.
	var cv := Curve.new()
	cv.add_point(Vector2(0, .3))
	cv.add_point(Vector2(1, 1.))
	c.scale_amount_curve = cv
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, alpha))
	gr.set_color(1, Color(1, 1, 1, 0))
	c.color_ramp = gr
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = puff_mat[kind]
	c.mesh = q
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.global_position = p
	c.emitting = true
	c.finished.connect(c.queue_free)

func eject(xf: Transform3D, id: String, live: bool) -> void:
	var r := RigidBody3D.new()
	r.collision_layer = 4
	r.collision_mask = 1
	r.mass = .02
	r.gravity_scale = 1.
	var m := MeshInstance3D.new()
	if id == "m870":
		var s: Node = load("res://a/guns/shell12.glb").instantiate()
		m.mesh = s.find_children("*", "MeshInstance3D", true, false)[0].mesh
		m.position = -m.mesh.get_aabb().get_center()
		s.free()
	else:
		m.mesh = case_mesh[id]
		m.rotation.x = PI / 2
	r.add_child(m)
	var c := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = .006 if id != "m870" else .011
	sh.height = .04 if id != "m870" else .06
	c.shape = sh
	c.rotation.x = PI / 2
	r.add_child(c)
	add_child(r)
	r.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	var b := xf.basis.orthonormalized()
	r.linear_velocity = b * Vector3(randf_range(1.7, 2.5), randf_range(1.1, 1.8), randf_range(.1, .8)) + player.velocity
	r.angular_velocity = b * Vector3(randf_range(-6, 6), randf_range(12, 26), randf_range(-8, 8))
	r.contact_monitor = true
	r.max_contacts_reported = 1
	r.body_entered.connect(func(_b: Node) -> void: Sfx.at("case_%d" % (randi() % 3), r.global_position, -22., 1. if id != "m870" else .55, 1.5), CONNECT_ONE_SHOT)
	cases.append(r)
	if cases.size() > 60:
		cases.pop_front().queue_free()

func _process(dt: float) -> void:
	flash_t -= dt
	if flash_t <= 0.:
		flash.visible = false
		flash_l.light_energy = 0.

func _physics_process(dt: float) -> void:
	var sp := get_world_3d().direct_space_state
	var keep := []
	for b: Array in bullets:
		var p: Vector3 = b[0]
		var v: Vector3 = b[1]
		v -= v * v.length() * float(b[2]) * dt
		v.y -= 9.81 * dt
		var q := p + v * dt
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, 11, [player.get_rid()]))
		b[3] += dt
		if h.is_empty():
			if b[3] < 3. and q.y > -40.:
				b[0] = q
				b[1] = v
				keep.append(b)
			continue
		impact(h, v, b)
	bullets = keep

func impact(h: Dictionary, v: Vector3, b: Array) -> void:
	var col: Node3D = h.collider
	var mat: String = col.get_meta("mat", "dirt")
	var p: Vector3 = h.position
	var n: Vector3 = h.normal
	var dist := p.distance_to(player.global_position)
	var grams: float = {"5.56x45": 4., "7.62x39": 7.9, "9x19": 7.5}.get(b[4], 3.5) / 1000.
	if col is RigidBody3D:
		(col as RigidBody3D).apply_impulse(v * grams * 1.6, p - col.global_position)
	if col.has_meta("npc"):
		col.get_meta("npc").hit(p, v, b[4], col)
		return
	var refl := v.normalized().bounce(n).lerp(n, .6).normalized()
	match mat:
		"dirt":
			puff(p, refl, "dirt", 9, 3.4, .42, 1.1, .55, -2.2, 26.)
			puff(p, refl, "smoke", 3, 1.2, .7, 1.7, .14, 0., 30.)
		"metal":
			puff(p, refl, "smoke", 4, 1.6, .16, .4, .35)
			if col.has_meta("gong"):
				hit_steel.emit(dist)
		_:
			puff(p, refl, mat, 7, 2.4, .2, .7, .6, -2.5, 30.)
	if hole.has(mat):
		var d := Decal.new()
		var s := .045 if mat == "metal" else .06
		d.size = Vector3(s, .12, s) * (.7 if b[5] > 1 else 1.)
		d.texture_albedo = hole[mat]
		d.normal_fade = .5
		d.cull_mask = 1
		col.add_child(d)
		var t := n.cross(Vector3.UP if absf(n.y) < .9 else Vector3.RIGHT).normalized()
		d.global_transform = Transform3D(Basis(t, n, t.cross(n)).rotated(n, randf() * TAU), p)
		decals.append(d)
		if decals.size() > 220:
			var o: Variant = decals.pop_front()
			if is_instance_valid(o):
				o.queue_free()
	if b[5] == 1 or b[6] == 0:
		var s := "dirt" if mat == "dirt" else ("metal" if mat == "metal" else "wood")
		get_tree().create_timer(dist / 343.).timeout.connect(func() -> void: Sfx.at("%s_%d" % [s, randi() % 3], p, 0. if s == "metal" else -11., randf_range(.92, 1.08) * (.62 if col.has_meta("gong") else 1.), 11.))
