class_name Gore extends Node3D
const MAP := 2048
static var me: Gore
var world: World
var decals: Array[Decal] = []
var drops := []
var chunks: Array[RigidBody3D] = []
var pools := []
var img: Image
var tex: ImageTexture
var dirty := false
var up_t := 0.
var stain := []
var wet: Texture2D
var drop_mat: StandardMaterial3D
var mist_mat: StandardMaterial3D
var chunk_mesh: Array[ArrayMesh] = []
var stump_mat: ShaderMaterial
var chunk_mat: ShaderMaterial

func _ready() -> void:
	me = self
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for i in 6:
		stain.append(load("res://a/man/blood%d.png" % i))
	wet = load("res://a/man/wet.png")
	img = Image.create(MAP, MAP, false, Image.FORMAT_L8)
	tex = ImageTexture.create_from_image(img)
	RenderingServer.global_shader_parameter_set("blood_map", tex)
	drop_mat = StandardMaterial3D.new()
	drop_mat.albedo_color = Color(.10, .003, .004)
	drop_mat.roughness = .45
	drop_mat.metallic_specular = .3
	mist_mat = StandardMaterial3D.new()
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.albedo_texture = (get_parent().fx as Fx).soft
	mist_mat.albedo_color = Color(.16, .006, .008)
	mist_mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mist_mat.vertex_color_use_as_albedo = true
	mist_mat.roughness = 1.
	mist_mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	stump_mat = ShaderMaterial.new()
	stump_mat.shader = load("res://src/sh/stump.gdshader")
	Man.gore_tex(stump_mat)
	chunk_mat = stump_mat.duplicate()
	chunk_mat.set_shader_parameter("sc", .07)
	for i in 4:
		chunk_mesh.append(lump(i))

func lump(s: int) -> ArrayMesh:
	var sp := SphereMesh.new()
	sp.radius = .5
	sp.height = 1.
	sp.radial_segments = 14
	sp.rings = 8
	var A := sp.get_mesh_arrays()
	var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var n := FastNoiseLite.new()
	n.seed = s
	n.frequency = 1.1
	var col := PackedColorArray()
	for i in v.size():
		var k := n.get_noise_3dv(v[i] * 1.6) * 1.1 + n.get_noise_3dv(v[i] * 5.) * .35
		v[i] = v[i] * (1. + k) * Vector3(1.25, .62, .9)
		col.append(Color(clampf(-k * 1.6, 0, 1) * .6, clampf(n.get_noise_3dv(v[i] * 3. + Vector3.ONE * 9.) * 3. - .5, 0, .9), 1. if s == 3 and v[i].x > .25 else 0.))
	A[Mesh.ARRAY_VERTEX] = v
	A[Mesh.ARRAY_COLOR] = col
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	var st := SurfaceTool.new()
	st.create_from(m, 0)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func burst(p: Vector3, dir: Vector3, n: int, speed: float, size: float, spread: float, life := .9) -> void:
	var c := CPUParticles3D.new()
	c.emitting = false
	c.one_shot = true
	c.explosiveness = .93
	c.amount = n
	c.lifetime = life
	c.direction = dir
	c.spread = spread
	c.initial_velocity_min = speed * .15
	c.initial_velocity_max = speed
	c.gravity = Vector3(0, -9.8, 0)
	c.damping_min = .5
	c.damping_max = 2.5
	c.particle_flag_align_y = true
	c.scale_amount_min = .25
	c.scale_amount_max = 1.
	var s := SphereMesh.new()
	s.radius = size * .5
	s.height = size * 1.9
	s.radial_segments = 6
	s.rings = 3
	s.material = drop_mat
	c.mesh = s
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(c)
	c.global_position = p
	c.emitting = true
	c.finished.connect(c.queue_free)

func mist(p: Vector3, dir: Vector3, n: int, speed: float, size: float, alpha: float) -> void:
	var fx: Fx = get_parent().fx
	fx.puff_mat["blood"] = mist_mat
	fx.puff(p, dir, "blood", n, speed, size, .55, alpha, -1.2, 24.)

func spill(p: Vector3, dir: Vector3, n: int, speed: float, spread: float, size := .1) -> void:
	for i in n:
		var v := (dir + Vector3(randfn(0, spread), randfn(0, spread), randfn(0, spread))).normalized() * speed * randf_range(.25, 1.)
		drops.append([p, v, 0., size * randf_range(.45, 1.5)])

func splat(p: Vector3, n: Vector3, on: Node3D, size: float, kind: int, along := Vector3.ZERO) -> Decal:
	var d := Decal.new()
	d.size = Vector3(size, .3, size)
	d.texture_albedo = stain[kind]
	d.texture_orm = wet
	d.normal_fade = .35
	d.modulate = Color(.5, .3, .3)
	d.cull_mask = 1
	on.add_child(d)
	var t := along - n * along.dot(n)
	if t.length() < .1:
		t = n.cross(Vector3.UP if absf(n.y) < .9 else Vector3.RIGHT)
		t = t.rotated(n, randf() * TAU)
	t = t.normalized()
	d.global_transform = Transform3D(Basis(t, n, t.cross(n)), p)
	d.distance_fade_enabled = true
	d.distance_fade_begin = 45.
	d.distance_fade_length = 12.
	decals.append(d)
	if decals.size() > 260:
		var o: Variant = decals.pop_front()
		if is_instance_valid(o):
			o.queue_free()
	if n.y > .6:
		paint(p, size * .7, .9)
	return d

func wound_tex() -> Texture2D:
	return stain[randi() % 2]

func paint(p: Vector3, r: float, a: float) -> void:
	var c := Vector2(p.x, p.z) / 600. * MAP + Vector2.ONE * MAP * .5
	var pr := maxf(r / 600. * MAP, .75)
	for y in range(int(c.y - pr - 1), int(c.y + pr + 2)):
		for x in range(int(c.x - pr - 1), int(c.x + pr + 2)):
			if x < 0 or y < 0 or x >= MAP or y >= MAP:
				continue
			var k := clampf(1.3 - Vector2(x + .5, y + .5).distance_to(c) / pr, 0., 1.) * a
			img.set_pixel(x, y, Color(maxf(img.get_pixel(x, y).r, k), 0, 0))
	dirty = true

func pool(p: Vector3, size: float, time: float) -> void:
	var h := ray(p + Vector3.UP * .3, p + Vector3.DOWN * 1.5)
	if h.is_empty():
		return
	var d := splat(h.position, h.normal, h.collider, .1, 5)
	d.size.y = .5
	pools.append([d, size, time, 0.])

func ray(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))

func chunk(p: Vector3, v: Vector3, size: float) -> void:
	var r := RigidBody3D.new()
	r.collision_layer = 4
	r.collision_mask = 1
	r.mass = .15
	r.angular_damp = 1.5
	var m := MeshInstance3D.new()
	m.mesh = chunk_mesh[randi() % 4]
	m.material_override = chunk_mat
	m.scale = Vector3.ONE * size * randf_range(.7, 1.3)
	r.add_child(m)
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = size * .34
	c.shape = s
	r.add_child(c)
	add_child(r)
	r.global_position = p
	r.linear_velocity = v
	r.angular_velocity = Vector3(randfn(0, 12), randfn(0, 12), randfn(0, 12))
	r.contact_monitor = true
	r.max_contacts_reported = 1
	r.body_entered.connect(func(b: Node) -> void:
		var h := ray(r.global_position + Vector3.UP * .1, r.global_position + Vector3.DOWN * .4)
		if not h.is_empty() and b is Node3D:
			splat(h.position, h.normal, h.collider, size * randf_range(3., 6.), randi() % 2)
		Sfx.at("squish_%d" % (randi() % 3), r.global_position, -14., randf_range(1.1, 1.5), 3.), CONNECT_ONE_SHOT)
	chunks.append(r)
	if chunks.size() > 48:
		var o: Variant = chunks.pop_front()
		if is_instance_valid(o):
			o.queue_free()

func _physics_process(dt: float) -> void:
	var keep := []
	for d: Array in drops:
		var v: Vector3 = d[1]
		v.y -= 9.8 * dt
		v *= 1. - .6 * dt
		var q: Vector3 = d[0] + v * dt
		var h := ray(d[0], q)
		d[2] += dt
		if h.is_empty():
			if d[2] < 2.5:
				d[0] = q
				d[1] = v
				keep.append(d)
			continue
		var gl := absf(v.normalized().dot(h.normal))
		var big: float = d[3] * clampf(v.length() * .35, .7, 2.2)
		splat(h.position, h.normal, h.collider, big, 2 + randi() % 2 if gl < .55 and v.length() > 3. else (4 if d[3] < .07 else randi() % 2), v)
	drops = keep
	for p: Array in pools.duplicate():
		p[3] += dt / p[2]
		if not is_instance_valid(p[0]) or p[3] >= 1.:
			pools.erase(p)
			continue
		var s: float = p[1] * (1. - pow(1. - p[3], 2.2))
		(p[0] as Decal).size = Vector3(s, .5, s)
		if randf() < dt * 2.:
			paint((p[0] as Decal).global_position, s * .55, 1.)
	up_t -= dt
	if dirty and up_t <= 0.:
		tex.update(img)
		dirty = false
		up_t = .35
