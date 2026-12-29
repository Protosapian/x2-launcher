class_name Man extends Node3D
var skel: Skeleton3D
var body: MeshInstance3D
var helmet: MeshInstance3D
var anim: AnimationPlayer
var mats: Array[ShaderMaterial] = []
var meat: ShaderMaterial
var mod: ManMod
var id := ""
var tone := Vector3.ONE
var cuts := PackedFloat32Array([10., 10., 10., 10., 10.])
var wounds: Array[Vector4] = []
var winfo: Array[Vector4] = []
static var tri := {}
static var flat_n: ImageTexture

static func shade(src: BaseMaterial3D, tint := Vector3.ONE) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/sh/man.gdshader")
	if flat_n == null:
		var im := Image.create(4, 4, false, Image.FORMAT_RGB8)
		im.fill(Color(.5, .5, 1.))
		flat_n = ImageTexture.create_from_image(im)
	m.set_shader_parameter("alb", src.albedo_texture)
	m.set_shader_parameter("nrm", src.normal_texture if src.normal_texture else flat_n)
	m.set_shader_parameter("orm", src.roughness_texture)
	m.set_shader_parameter("metal", src.metallic)
	m.set_shader_parameter("rough", src.roughness if src.roughness_texture else .55)
	m.set_shader_parameter("tint", tint)
	gore_tex(m)
	return m

static func gore_tex(m: ShaderMaterial) -> void:
	m.set_shader_parameter("noise_t", load("res://a/man/noise.png"))
	m.set_shader_parameter("flesh_t", load("res://a/man/flesh.png"))
	m.set_shader_parameter("flesh_n", load("res://a/man/flesh_n.png"))

func setup(who: String, tint := Vector3.ONE) -> void:
	id = who
	tone = tint
	var r: Node3D = load("res://a/man/%s.scn" % who).instantiate()
	add_child(r)
	skel = r.get_node("Skel")
	body = skel.get_node("Body")
	helmet = skel.get_node("Helmet")
	for mi: MeshInstance3D in [body, helmet]:
		for i in mi.mesh.get_surface_count():
			var m := shade(mi.mesh.surface_get_material(i), tint)
			mi.set_surface_override_material(i, m)
			mats.append(m)
	meat = ShaderMaterial.new()
	meat.shader = load("res://src/sh/meat.gdshader")
	gore_tex(meat)
	anim = AnimationPlayer.new()
	r.add_child(anim)
	anim.add_animation_library("", load("res://a/man/anim.res"))
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.play("idle")
	mod = ManMod.new()
	skel.add_child(mod)
	push()

func push() -> void:
	var w := wounds.duplicate()
	var f := winfo.duplicate()
	w.resize(32)
	f.resize(32)
	for m: ShaderMaterial in mats + [meat]:
		m.set_shader_parameter("nw", wounds.size())
		m.set_shader_parameter("wound", w)
		m.set_shader_parameter("winfo", f)
		m.set_shader_parameter("cuts", cuts)

func open_up() -> void:
	for i in body.mesh.get_surface_count():
		if body.mesh.surface_get_name(i) in ["uniform", "face", "mask", "gloves", "boots"]:
			mats[i].next_pass = meat

func add_wound(p: Vector3, r: float, soak: float, kind: int) -> void:
	if wounds.size() == 32:
		wounds.remove_at(0)
		winfo.remove_at(0)
	wounds.append(Vector4(p.x, p.y, p.z, r))
	winfo.append(Vector4(soak * .25, kind, soak, 0))
	if kind > 0:
		open_up()
	push()

func soak(dt: float) -> void:
	var ch := false
	for i in winfo.size():
		if winfo[i].x < winfo[i].z - .001:
			winfo[i].x += (winfo[i].z - winfo[i].x) * (1. - exp(-dt * .35))
			ch = true
	if ch:
		push()

func bone(n: String) -> Transform3D:
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(n))

func to_bind(b: int) -> Transform3D:
	return skel.get_bone_global_rest(b) * (skel.global_transform * skel.get_bone_global_pose(b)).affine_inverse()

func trimesh() -> TriangleMesh:
	if not tri.has(id):
		tri[id] = body.mesh.generate_triangle_mesh()
	return tri[id]
