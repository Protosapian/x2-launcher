class_name Prop
extends RigidBody3D

var id := ""
var d := {}
var hp := 1e9
var last_v := Vector3.ZERO
var dead := false
var snd_t := 0.0
static var shapes := {}

static func make(id_: String) -> Prop:
	var p := Prop.new()
	p.id = id_
	p.d = Data.PROPS[id_]
	p.mass = p.d.mass
	p.hp = p.d.get("hp", 1e9)
	p.collision_layer = G.PROP
	p.collision_mask = G.WORLD | G.CAR | G.PROP | G.RAG | G.PLAYER | G.NPC
	var m := G.mesh_of("res://assets/props/%s.glb" % id_)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	p.add_child(mi)
	if not shapes.has(id_):
		var s: Array[Array] = []
		if id_ == "ball":
			var b := SphereShape3D.new(); b.radius = 0.24
			s.append([b, Vector3(0, 0.24, 0)])
		elif id_ == "table":
			for b: Array in [[Vector3(1.5, 0.1, 0.85), Vector3(0, 0.71, 0)], [Vector3(0.08, 0.7, 0.75), Vector3(-0.68, 0.35, 0)], [Vector3(0.08, 0.7, 0.75), Vector3(0.68, 0.35, 0)]]:
				var bx := BoxShape3D.new(); bx.size = b[0]
				s.append([bx, b[1]])
		elif id_ in ["chair", "sofa", "bench"]:
			var a := m.get_aabb()
			var seat: float = {chair = 0.47, sofa = 0.55, bench = 0.47}[id_]
			var b1 := BoxShape3D.new(); b1.size = Vector3(a.size.x, seat, a.size.z)
			var b2 := BoxShape3D.new(); b2.size = Vector3(a.size.x, a.size.y - seat, a.size.z * 0.3)
			s.append([b1, Vector3(0, seat / 2, a.get_center().z)])
			s.append([b2, Vector3(0, (a.size.y + seat) / 2, a.end.z - a.size.z * 0.15)])
		else:
			s.append([m.create_convex_shape(true, true), Vector3.ZERO])
		shapes[id_] = s
	for s: Array in shapes[id_]:
		var cs := CollisionShape3D.new()
		cs.shape = s[0]
		cs.position = s[1]
		p.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.8
	pm.bounce = p.d.get("bounce", 0.08)
	p.physics_material_override = pm
	p.add_to_group("prop")
	return p

func damage(a: float, _pos: Vector3, _dir: Vector3, who: Node) -> void:
	hp -= a
	if hp <= 0 and not dead:
		dead = true
		if d.has("boom"):
			await get_tree().create_timer(randf_range(0.03, 0.14), true, true).timeout
			if is_inside_tree():
				var p := global_position + Vector3.UP * 0.4
				queue_free()
				G.explode(p, 90.0 if d.has("small") else 170.0, 4.5 if d.has("small") else 8.0, who)
		else:
			G.play3("wood", global_position, 0.0, 8.0)
			for i in 9:
				G.fx.smoke.add(global_position + Vector3(randf_range(-0.4, 0.4), randf_range(0.1, 0.9), randf_range(-0.4, 0.4)), Vector3(randf_range(-2, 2), randf_range(0, 3), randf_range(-2, 2)), 0.8, 0.15, 0.7, Color(0.42, 0.3, 0.18, 0.7), 2.0, 3.0)
			queue_free()

func _physics_process(dt: float) -> void:
	snd_t -= dt
	var dv := (linear_velocity - last_v).length()
	if dv > 2.2 and snd_t <= 0 and not freeze:
		snd_t = 0.15
		G.play3(d.snd, global_position, clampf(dv * 1.5 - 14.0, -16.0, 0.0), 6.0, 0.15)
		if dv > 9.0 and d.has("hp"):
			damage((dv - 8.0) * 5.0, global_position, Vector3.ZERO, null)
	last_v = linear_velocity
	if d.has("jump"):
		for b: Node3D in [G.player] + G.npcs:
			var l := to_local(b.global_position)
			if absf(l.x) < 1.4 and absf(l.z) < 1.4 and l.y > 0.3 and l.y < 0.85 and b.velocity.y <= 0.1:
				b.velocity.y = d.jump
				G.play3("swing", global_position)
	if global_position.y < -30:
		queue_free()
