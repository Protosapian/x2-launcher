class_name Life
extends Node

var tick := 0.0
var live := {}

func _ready() -> void:
	for s in G.city.stalls:
		G.places.spots.append({p = s.p + Vector3.UP + Basis(Vector3.UP, s.f) * Vector3(0, 0, -0.9), r = 1.5, txt = s.txt, hold = 0.35, ok = func() -> bool: return not s.has("v") or _open(s), cb = func() -> void: _buy(s)})

func _open(s: Dictionary) -> bool:
	return is_instance_valid(s.get("who")) and s.who.alive and s.who.state == "idle"

func _buy(s: Dictionary) -> void:
	var p := G.player
	if G.cash < s.n: G.notify("Not enough cash"); return
	G.cash -= s.n
	p.hp = minf(p.hp + s.hp, 100.0)
	G.play2("coins" if not s.has("v") else "cash", -8.0); G.play2("pickup", -6.0)
	if s.has("v") and randf() < 0.5: G.say(s.who, "vm_sell", 0.0, 6.0)
	G.notify("+%d health" % s.hp)

func _stand(p: Vector3, f: float, act: String) -> NPCBody:
	var n := NPCBody.make("civ")
	n.position = p; n.rotation.y = f; n.pinned = true
	add_child(n)
	n.reset_physics_interpolation()
	n.state = "idle"; n.t = 1e9; n.act = act
	return n

func _physics_process(dt: float) -> void:
	if G.main.loading: return
	tick -= dt
	if tick > 0.0: return
	tick = 0.12
	var pp := G.player.global_position
	var made := false
	if G.world.peds > 0:
		for s in G.city.stalls:
			if not s.has("v"): continue
			var ds: float = s.p.distance_to(pp)
			var who: Variant = s.get("who")
			if who == null and ds < 80.0 and not made and (ds > 45.0 or not s.has("seen")) and Time.get_ticks_msec() > s.get("shut", 0):
				made = true
				s.seen = true
				s.who = _stand(s.v, s.f, ["idle_a", "idle_b", "idle_c"].pick_random())
				if randf() < 0.6: s.cust = _stand(s.c, s.f + PI, ["idle_a", "idle_d", "text"].pick_random()); s.cust.t = randf_range(20, 60); s.cust.pinned = false
			elif who != null and (not is_instance_valid(who) or not who.alive or who.state != "idle"):
				if is_instance_valid(who) and who.alive: who.pinned = false
				s.who = null; s.shut = Time.get_ticks_msec() + 90000
			elif who != null and ds > 115.0:
				who.queue_free(); s.who = null; s.erase("seen")
	for i in G.city.kerb.size():
		var k := G.city.kerb[i]
		var ds: float = k.p.distance_squared_to(pp)
		if live.has(i):
			var c: Variant = live[i]
			if not is_instance_valid(c): live.erase(i); k.shut = Time.get_ticks_msec() + 60000; continue
			if not c.freeze or c.driver or c.dead: c.remove_meta("parked"); c.remove_meta("kerb"); live.erase(i); k.shut = Time.get_ticks_msec() + 120000
			elif ds > 98.0 * 98.0: c.queue_free(); live.erase(i)
		elif not made and ds < 78.0 * 78.0 and live.size() < G.world.parked and Time.get_ticks_msec() > k.get("shut", 0) and (ds > 40.0 * 40.0 or not k.has("seen")):
			if G.cars.any(func(x: Car) -> bool: return x.global_position.distance_squared_to(k.p) < 25.0): continue
			made = true
			k.seen = true
			var c := Car.make(k.id)
			if not c.d.has("paint"): c.paint_mat.set_shader_parameter("paint", Data.PAINTS[k.paint])
			c.position = k.p; c.rotation.y = k.a
			c.freeze = true
			for w in c.wheels: w.get_child(0).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.get_child(0).visibility_range_end = 70.0
			c.set_meta("parked", true); c.set_meta("kerb", true)
			add_child(c)
			c.reset_physics_interpolation()
			live[i] = c
