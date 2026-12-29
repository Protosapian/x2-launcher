class_name World extends Node3D
const SIZE := 600.
const EDGE := 285.
const CHUNK := 10.
static var lite := false
var noise := FastNoiseLite.new()
var bump := FastNoiseLite.new()
var grass_mat: ShaderMaterial
var chunks := {}
var mms: Array[MultiMesh] = []
var path: ImageTexture
var env: Environment
var sun: DirectionalLight3D
var pads: Array = []
var last_cell := Vector2i(9999, 9999)

func h(x: float, z: float) -> float:
	var y := raw(x, z)
	for p: Array in pads:
		var d := Vector2(x - float(p[0]), z - float(p[1])).length()
		if d < float(p[3]):
			y = lerpf(float(p[4]), y, smoothstep(float(p[2]), float(p[3]), d))
	return y

func raw(x: float, z: float) -> float:
	var r := smoothstep(12., 60., Vector2(x, z).length())
	return noise.get_noise_2d(x, z) * 9. * lerpf(.15, 1., r) + bump.get_noise_2d(x, z) * .32

func _ready() -> void:
	noise.seed = 7
	noise.frequency = 1. / 210.
	noise.fractal_octaves = 2
	bump.seed = 12
	bump.frequency = 1. / 14.
	bump.fractal_octaves = 2
	for p: Array in Town.PADS:
		pads.append(p + [raw(p[0], p[1])])
	light()
	var data := PackedFloat32Array()
	data.resize(601 * 601)
	for z in 601:
		for x in 601:
			data[z * 601 + x] = raw(x - 300., z - 300.)
	for p: Array in pads:
		var r := ceili(p[3])
		for z in range(int(p[1]) - r, int(p[1]) + r + 1):
			for x in range(int(p[0]) - r, int(p[0]) + r + 1):
				data[(z + 300) * 601 + x + 300] = h(x, z)
	var img := Image.create_from_data(601, 601, false, Image.FORMAT_RF, data.to_byte_array())
	var ns: Array[PackedByteArray] = []
	for k in 3:
		var fn := FastNoiseLite.new()
		fn.seed = 40 + k
		fn.frequency = [.011, .017, .025][k]
		fn.fractal_octaves = 4
		var ni := fn.get_seamless_image(512, 512)
		ni.convert(Image.FORMAT_L8)
		ns.append(ni.get_data().slice(0, 512 * 512))
	var rgb := PackedByteArray()
	rgb.resize(512 * 512 * 3)
	for i in 512 * 512:
		rgb[i * 3] = ns[0][i]
		rgb[i * 3 + 1] = ns[1][i]
		rgb[i * 3 + 2] = ns[2][i]
	var mi := Image.create_from_data(512, 512, false, Image.FORMAT_RGB8, rgb)
	mi.generate_mipmaps()
	var mt := ImageTexture.create_from_image(mi)
	var mk := Town.mask()
	var town := Town.new()
	town.world = self
	add_child(town)
	town.build(mk)
	mk.generate_mipmaps()
	path = ImageTexture.create_from_image(mk)
	terrain(data, mt)
	grass(ImageTexture.create_from_image(img), mt)
	if not lite:
		forest()

func light() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var p := PanoramaSkyMaterial.new()
	p.panorama = load("res://a/sky/day.hdr")
	p.energy_multiplier = .8
	env.sky = Sky.new()
	env.sky.sky_material = p
	env.sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = .85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.2
	env.ssao_enabled = true
	env.ssao_radius = .7
	env.ssao_intensity = 1.8
	env.fog_enabled = true
	env.fog_light_color = Color(.60, .68, .77)
	env.fog_light_energy = .75
	env.fog_density = .00055
	env.fog_sky_affect = 0.
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.02
	env.adjustment_contrast = 1.12
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	var az := (.594970 - .5) * TAU
	var el := deg_to_rad(47.9)
	var to := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
	add_child(sun)
	sun.look_at_from_position(to * 10., Vector3.ZERO)
	sun.light_color = Color(1., .945, .86)
	sun.light_energy = 1.75
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 90.
	sun.directional_shadow_split_1 = .04
	sun.directional_shadow_split_2 = .14
	sun.directional_shadow_split_3 = .4
	sun.shadow_bias = .09
	sun.shadow_normal_bias = 2.2

func terrain(data: PackedFloat32Array, mt: Texture2D) -> void:
	var body := StaticBody3D.new()
	body.set_meta("mat", "dirt")
	var cs := CollisionShape3D.new()
	var hs := HeightMapShape3D.new()
	hs.map_width = 601
	hs.map_depth = 601
	hs.map_data = data
	cs.shape = hs
	body.add_child(cs)
	add_child(body)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://src/sh/ground.gdshader")
	for k: String in ["Diffuse", "nor_gl"]:
		mat.set_shader_parameter("a0" if k == "Diffuse" else "n0", load("res://a/tex/leafy_grass_%s.jpg" % k))
		mat.set_shader_parameter("a1" if k == "Diffuse" else "n1", load("res://a/tex/grass_path_2_%s.jpg" % k))
	mat.set_shader_parameter("r0", load("res://a/tex/leafy_grass_Rough.jpg"))
	mat.set_shader_parameter("macro", mt)
	mat.set_shader_parameter("path", path)
	for cz in 6:
		for cx in 6:
			var st := PackedVector3Array()
			var nr := PackedVector3Array()
			var tg := PackedFloat32Array()
			var uv := PackedVector2Array()
			var ix := PackedInt32Array()
			for z in 51:
				for x in 51:
					var gx := cx * 100 + x * 2
					var gz := cz * 100 + z * 2
					st.append(Vector3(gx - 300, data[gz * 601 + gx], gz - 300))
					var l := data[gz * 601 + maxi(gx - 1, 0)]
					var r := data[gz * 601 + mini(gx + 1, 600)]
					var u := data[maxi(gz - 1, 0) * 601 + gx]
					var d := data[mini(gz + 1, 600) * 601 + gx]
					nr.append(Vector3(l - r, 2., u - d).normalized())
					tg.append_array([1., 0., 0., 1.])
					uv.append(Vector2(x, z))
					if x < 50 and z < 50:
						var i := z * 51 + x
						ix.append_array([i, i + 1, i + 51, i + 1, i + 52, i + 51])
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = st
			a[Mesh.ARRAY_NORMAL] = nr
			a[Mesh.ARRAY_TANGENT] = tg
			a[Mesh.ARRAY_TEX_UV] = uv
			a[Mesh.ARRAY_INDEX] = ix
			var am := ArrayMesh.new()
			am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			var m := MeshInstance3D.new()
			m.mesh = am
			m.material_override = mat
			add_child(m)

func card(w: float, hh: float, n: int, lean := 0.) -> ArrayMesh:
	var v := PackedVector3Array()
	var u := PackedVector2Array()
	var nr := PackedVector3Array()
	var ix := PackedInt32Array()
	for i in n:
		var d := Vector3.RIGHT.rotated(Vector3.UP, PI * i / n)
		var o := d.cross(Vector3.UP) * lean
		var b := v.size()
		for q: Array in [[-.5, 0., 0., 1.], [.5, 0., 1., 1.], [.5, 1., 1., 0.], [-.5, 1., 0., 0.]]:
			v.append(d * float(q[0]) * w + Vector3.UP * float(q[1]) * hh + o * (float(q[1]) - .3))
			u.append(Vector2(q[2], q[3]))
			nr.append(Vector3.UP)
		ix.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = nr
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func grass(ht: Texture2D, mt: Texture2D) -> void:
	grass_mat = ShaderMaterial.new()
	grass_mat.shader = load("res://src/sh/grass.gdshader")
	grass_mat.set_shader_parameter("tex", load("res://a/env/grass.png"))
	grass_mat.set_shader_parameter("macro", mt)
	grass_mat.set_shader_parameter("path", path)
	grass_mat.set_shader_parameter("height", ht)
	grass_mat.set_shader_parameter("world_size", 601.)
	var c := card(1.15, .52, 3, .16)
	c.surface_set_material(0, grass_mat)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var full := int(CHUNK * CHUNK * 11.)
	var tr: Array[Transform3D] = []
	var cu: Array[Color] = []
	for i in full:
		var s := rng.randf_range(.65, 1.1)
		var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(.8, 1.15), s))
		tr.append(Transform3D(b, Vector3(rng.randf_range(-.5, .5) * CHUNK, 0, rng.randf_range(-.5, .5) * CHUNK)))
		var r := rng.randf()
		cu.append(Color(float(i) / full, 0. if r < .46 else (1. if r < .60 else (2. if r < .93 else 3.)), rng.randf(), 0))
	for f: float in [1., .37, .115]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = c
		mm.instance_count = int(full * f)
		for i in mm.instance_count:
			mm.set_instance_transform(i, tr[i])
			mm.set_instance_custom_data(i, cu[i])
		mm.custom_aabb = AABB(Vector3(-CHUNK * .6, -20, -CHUNK * .6), Vector3(CHUNK * 1.2, 40, CHUNK * 1.2))
		mms.append(mm)

func quality(g: int, s: int) -> void:
	for i in 3:
		mms[i].visible_instance_count = int(mms[i].instance_count * [.45, .72, 1.][g])
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][s], true)
	sun.directional_shadow_max_distance = [40., 65., 90.][s]
	env.ssao_enabled = s > 0

func follow(eye: Vector3) -> void:
	grass_mat.set_shader_parameter("eye", eye)
	var c := Vector2i(floori(eye.x / CHUNK), floori(eye.z / CHUNK))
	if c == last_cell:
		return
	last_cell = c
	if lite:
		return
	var keep := {}
	for z in range(-15, 16):
		for x in range(-15, 16):
			var k := c + Vector2i(x, z)
			var p := Vector2((k.x + .5) * CHUNK, (k.y + .5) * CHUNK)
			var d := p.distance_to(Vector2(eye.x, eye.z))
			if d > 150. or absf(p.x) > 295. or absf(p.y) > 295.:
				continue
			var lod := 0 if d < 34. + 15. else (1 if d < 80. + 15. else 2)
			keep[k] = lod
			var n: MultiMeshInstance3D = chunks.get(k)
			if n == null:
				n = MultiMeshInstance3D.new()
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.position = Vector3(p.x, h(p.x, p.y), p.y)
				chunks[k] = n
				add_child(n)
			if n.multimesh != mms[lod]:
				n.multimesh = mms[lod]
	for k: Vector2i in chunks.keys():
		if not keep.has(k):
			chunks[k].queue_free()
			chunks.erase(k)

func forest() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var clump := FastNoiseLite.new()
	clump.seed = 3
	clump.frequency = 1. / 70.
	var cells := {}
	for i in 5320:
		var a := rng.randf() * TAU
		var lone := i >= 5200
		var r := rng.randf_range(32., 150.) if lone else rng.randf_range(150., 330.)
		var p := Vector2(cos(a), sin(a)) * r
		if absf(p.x) > 298. or absf(p.y) > 298.:
			continue
		var edge := 205. + clump.get_noise_2d(p.x, p.y) * 75.
		if lone:
			if not Town.clear_of(p.x, p.y, 7.) or (absf(p.x) < 14. and p.y < 0.) or clump.get_noise_2d(p.x * 3., p.y * 3.) < .02:
				continue
		elif (r < edge and rng.randf() > .012) or not Town.clear_of(p.x, p.y, 2.):
			continue
		var k := Vector2i(floori(p.x / 50.), floori(p.y / 50.))
		if not cells.has(k):
			cells[k] = []
		var s := rng.randf_range(.62, 1.15)
		cells[k].append([Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(.9, 1.1), s)), Vector3(p.x, h(p.x, p.y) - .15, p.y)), 0. if rng.randf() < .7 else 1., rng.randf()])
	var tm := ShaderMaterial.new()
	tm.shader = load("res://src/sh/tree_card.gdshader")
	tm.set_shader_parameter("tex", load("res://a/env/trees.png"))
	var body := StaticBody3D.new()
	body.set_meta("mat", "wood")
	add_child(body)
	var cyl := CylinderShape3D.new()
	cyl.radius = .22
	cyl.height = 6.
	var src := []
	for n: String in ["spruce", "pine"]:
		var q: Node = load("res://a/env/%s.glb" % n).instantiate()
		var m: Mesh = q.find_children("*", "MeshInstance3D", true, false)[0].mesh
		for s in m.get_surface_count():
			var mt: StandardMaterial3D = m.surface_get_material(s)
			if mt.transparency != 0:
				mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mt.alpha_scissor_threshold = .4
				mt.albedo_color = Color(.55, .62, .52) if n == "spruce" else Color(.7, .75, .66)
			mt.roughness = 1.
			mt.metallic_specular = .15
		src.append(m)
		q.free()
	for k: Vector2i in cells:
		var o := Vector3((k.x + .5) * 50., 0, (k.y + .5) * 50.)
		for kind in 2:
			var l: Array = cells[k].filter(func(e: Array) -> bool: return e[1] == float(kind))
			if l.is_empty():
				continue
			for far in 2:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.use_custom_data = true
				mm.mesh = src[kind] if far == 0 else card([8.5, 10.5][kind], [17., 21.][kind], 2)
				mm.instance_count = l.size()
				for i in l.size():
					var t: Transform3D = l[i][0]
					t.origin -= o
					mm.set_instance_transform(i, t)
					mm.set_instance_custom_data(i, Color(l[i][2], kind, 0, 0))
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = mm
				mi.position = o
				if far:
					mi.material_override = tm
					mi.visibility_range_begin = 95.
				else:
					mi.visibility_range_end = 95.
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if far else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				add_child(mi)
		for e: Array in cells[k]:
			var cs := CollisionShape3D.new()
			cs.shape = cyl
			cs.position = (e[0] as Transform3D).origin + Vector3.UP * 3.
			body.add_child(cs)
