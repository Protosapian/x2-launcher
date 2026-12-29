class_name Gun
extends Node3D

var id := ""
var d := {}
var parts := {}
var rest := {}
var flash: Node3D
var back := 0.0
var spin := 0.0
var sup := ""
var opt := ""
var irons: Node3D
static var lens := {}

static func make(id_: String, fp := false) -> Gun:
	var g := Gun.new()
	g.id = id_
	g.d = Data.GUNS[id_]
	var s := G.scene("res://assets/guns/%s.glb" % id_)
	g.add_child(s)
	G.gun_mats(s, id_)
	for c in s.get_children():
		g.parts[String(c.name)] = c
		g.rest[String(c.name)] = c.transform
	if ResourceLoader.exists("res://assets/guns/irons_%s.glb" % id_):
		var ir := G.scene("res://assets/guns/irons_%s.glb" % id_)
		G.gun_mats(ir, "irons_" + id_)
		g.rest.sight = ir.get_node("sight").transform
		var on: Node3D = g.parts.slide if id_ in ["pistol", "m1911"] else s
		if on != s: ir.position = -on.position
		on.add_child(ir)
		g.irons = ir
	for mi in s.find_children("*", "MeshInstance3D", true, false):
		if fp:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.flash = Node3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.use_fov_override = fp
	m.fov_override = Player.VM_FOV
	m.albedo_texture = G.tex("flash.png")
	m.albedo_color = Color(2.2, 1.7, 1.1)
	for i in 3:
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.34, 0.34) if i == 0 else Vector2(0.42, 0.2)
		qm.material = m
		q.mesh = qm
		q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i > 0:
			q.rotation = Vector3(0, PI / 2, 0) if i == 1 else Vector3(PI / 2, 0, PI / 2)
			q.position.z = -0.14
		g.flash.add_child(q)
	g.flash.position = g.pt("muzzle")
	g.flash.visible = false
	g.add_child(g.flash)
	return g

func pt(n: String) -> Vector3:
	return rest[n].origin if rest.has(n) else Vector3.ZERO

func attach(sup_: bool, opt_: String, fp := false) -> void:
	for n in ["sup", "opt"]:
		if parts.has(n): parts[n].queue_free(); parts.erase(n)
	if not rest.has("muzzle0"): rest.muzzle0 = rest.muzzle; rest.sight0 = rest.sight
	rest.muzzle = rest.muzzle0; rest.sight = rest.sight0
	sup = "silencer" if sup_ and d.has("sup") else ""
	opt = opt_ if d.has("rail") else ""
	for q: Array in [["sup", sup, "muzzle"], ["opt", opt, "rail"]]:
		if q[1] == "": continue
		var s := G.scene("res://assets/guns/%s.glb" % q[1])
		G.gun_mats(s, q[1])
		add_child(s)
		s.position = pt(q[2]) - (Vector3(0, 0, -0.018) if q[0] == "sup" else Vector3.ZERO)
		if q[0] == "sup" and d.kind == "pistol": s.scale = Vector3(0.82, 0.82, 0.8)
		parts[q[0]] = s
		if q[0] == "sup": rest.muzzle = Transform3D(Basis(), s.position + Vector3(0, 0, -0.17 * s.scale.z))
		if q[0] == "opt":
			rest.sight = Transform3D(Basis(), s.position + s.get_node("sight").position)
		if fp and opt in ["reddot", "holo"] and q[0] == "opt":
			if not lens.has(opt):
				lens[opt] = ShaderMaterial.new(); lens[opt].shader = load("res://shaders/lens.gdshader"); lens[opt].set_shader_parameter("holo", opt == "holo")
				if opt == "reddot": lens[opt].set_shader_parameter("tint", Color(1, 0.12, 0.08)); lens[opt].set_shader_parameter("core", Color(1, 0.45, 0.36))
			var l := MeshInstance3D.new(); l.mesh = QuadMesh.new(); l.mesh.material = lens[opt]
			l.mesh.size = Vector2(0.0425, 0.0305) if opt == "holo" else Vector2(0.0284, 0.0284)
			l.position = s.get_node("sight").position + (Vector3(0, -0.0008, -0.012) if opt == "holo" else Vector3(0, 0, -0.031))
			s.add_child(l)
		for mi in s.find_children("*", "MeshInstance3D", true, false): if fp: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if irons: irons.visible = opt == ""
	flash.position = pt("muzzle")

func bang() -> void:
	back = 1.0
	if sup != "": return
	flash.visible = true
	flash.rotation.z = randf() * TAU
	flash.scale = Vector3.ONE * randf_range(0.75, 1.25) * (1.5 if d.dmg > 60 or d.has("pellets") else 1.0)
	_hide()

func _hide() -> void:
	await get_tree().create_timer(0.035).timeout
	if is_instance_valid(flash):
		flash.visible = false

func animate(dt: float, reload_t: float, cycle_t: float, trigger: bool) -> void:
	back = maxf(back - dt * 11.0, 0.0)
	var sl := back
	if d.has("cycle"):
		sl = sin(clampf((cycle_t - 0.25) / 0.6, 0.0, 1.0) * PI) if cycle_t > 0.0 else 0.0
	if parts.has("slide"):
		var o: Transform3D = rest.slide
		var travel: float = d.get("back", 0.02)
		if not d.has("cycle") and reload_t > 0.86 and reload_t < 0.97:
			sl = 1.0
		o.origin.z += sl * travel
		if d.has("bolt"):
			o.basis = Basis(Vector3.BACK, sin(clampf(cycle_t * 1.0, 0, 1) * PI) * 0.9) * o.basis
		parts.slide.transform = o
	if parts.has("lever"):
		parts.lever.transform = Transform3D(Basis(Vector3.RIGHT, -sl * 0.95), rest.lever.origin)
	if parts.has("mag"):
		var o: Transform3D = rest.mag
		var t := reload_t
		var drop := 0.0
		if t > 0.0:
			drop = smoothstep(0.15, 0.36, t) * (1.0 - smoothstep(0.5, 0.7, t))
		o.origin += Vector3(-0.03, -0.3, 0.05) * drop
		parts.mag.transform = o
		parts.mag.visible = drop < 0.97
	if parts.has("cylinder"):
		var o: Transform3D = rest.cylinder
		var t := smoothstep(0.1, 0.25, reload_t) * (1.0 - smoothstep(0.78, 0.9, reload_t))
		o.origin += Vector3(-0.034, -0.012, 0) * t
		o.basis = Basis(Vector3.BACK, spin) * o.basis
		if back > 0.9: spin += PI / 3 * dt * 10.0
		parts.cylinder.transform = o
	if parts.has("spin"):
		spin += dt * (32.0 if trigger else 0.0)
		parts.spin.rotation.z = spin
	if parts.has("rocket"):
		parts.rocket.visible = reload_t <= 0.0 and cycle_t <= 0.0 or reload_t > 0.6
