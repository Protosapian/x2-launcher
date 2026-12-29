class_name Breakable
extends StaticBody3D

var kind := ""
var hp := 1.0
var full := 1.0
var mi: MeshInstance3D
var busted := false
var back_t := 0.0
var fire_t := 0.0
var shop := {}

static func make(k: String, size: Vector3, m: Mesh, h: float) -> Breakable:
	var b := Breakable.new()
	b.kind = k; b.hp = h; b.full = h
	b.collision_layer = G.WORLD
	b.collision_mask = 0
	b.mi = MeshInstance3D.new()
	b.mi.mesh = m
	b.mi.visibility_range_end = 140.0
	b.add_child(b.mi)
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	b.add_to_group("prop")
	return b

func damage(a: float, pos: Vector3, _dir: Vector3, who: Node) -> void:
	if busted: return
	if kind == "vault":
		if a > 60.0: G.places.open_vault(shop, who)
		return
	hp -= a
	if hp <= 0.0: bust(pos, who)

func bust(pos: Vector3, who: Node) -> void:
	busted = true
	back_t = {glass = 90.0, case = 260.0, pump = 150.0, atm = 260.0}[kind]
	match kind:
		"glass", "case":
			mi.visible = false
			if kind == "glass": collision_layer = 0
			G.play3("glass", pos, -2.0, 7.0, 0.1)
			for i in 16:
				G.fx.smoke.add(pos + Vector3(randf_range(-0.6, 0.6), randf_range(-0.6, 0.6), randf_range(-0.6, 0.6)), Vector3(randf_range(-1.6, 1.6), randf_range(-0.5, 1.6), randf_range(-1.6, 1.6)), randf_range(0.4, 0.8), 0.05, 0.02, Color(0.8, 0.92, 0.95, 0.8), 0.6, 9.0)
			if kind == "case" and who == G.player: G.places.alarm(shop, 1.6)
		"pump":
			fire_t = 14.0
			mi.material_override = G.places.burnt
			var p := global_position + Vector3.UP * 0.4
			await get_tree().create_timer(randf_range(0.05, 0.3)).timeout
			if who == G.player: G.crime(1.0)
			G.explode(p, 220.0, 9.5, who if is_instance_valid(who) else null)
		"atm":
			G.play3("metal", global_position, 2.0, 9.0)
			G.play3("coins", global_position, 2.0, 7.0)
			for i in 10: G.fx.fire.add(global_position + Vector3.UP * 0.3, Vector3(randf_range(-3, 3), randf_range(1, 4), randf_range(-3, 3)), 0.5, 0.05, 0.02, Color(1, 0.8, 0.4, 1.6), 0.8, 9.0)
			var f := global_basis.z
			for i in 4: G.main.drop_cash(randi_range(60, 190), global_position + f * randf_range(0.7, 1.4) + global_basis.x * randf_range(-0.8, 0.8) + Vector3.UP * 0.3, true)
			if who == G.player: G.crime(1.1)

func _physics_process(dt: float) -> void:
	if not busted: return
	back_t -= dt
	if fire_t > 0.0:
		fire_t -= dt
		if randf() < dt * 26.0: G.fx.fire.add(global_position + Vector3(randf_range(-0.4, 0.4), -0.4, randf_range(-0.4, 0.4)), Vector3(randf_range(-0.3, 0.3), randf_range(1.5, 3.2), randf_range(-0.3, 0.3)), 0.7, 0.7, 0.15, Color(1, 0.5, 0.12, 1.0), 1.0)
		if randf() < dt * 6.0: G.fx.smoke.add(global_position + Vector3.UP * 1.2, Vector3(randf_range(-0.4, 0.4), 2.4, randf_range(-0.4, 0.4)), 3.2, 0.7, 2.8, Color(0.08, 0.075, 0.07, 0.7), 0.4)
	if back_t < 0.0 and global_position.distance_to(G.player.global_position) > 60.0:
		busted = false
		hp = full
		mi.visible = true
		mi.material_override = null
		collision_layer = G.WORLD
