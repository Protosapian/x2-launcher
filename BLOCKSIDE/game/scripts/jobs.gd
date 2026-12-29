class_name Jobs
extends Node3D

const KINDS := {
	race = {name = "STREET RACE", ic = "R", col = Color(1, 0.75, 0.1), txt = "Start the street race"},
	courier = {name = "COURIER", ic = "D", col = Color(0.3, 0.8, 1), txt = "Start a delivery run"},
	hit = {name = "CONTRACT", ic = "X", col = Color(1, 0.25, 0.2), txt = "Take the contract"},
	rampage = {name = "RAMPAGE", ic = "!", col = Color(1, 0.4, 0.05), txt = "Start the rampage"},
	chop = {name = "CHOP SHOP", ic = "C", col = Color(0.5, 1, 0.45), txt = "See what car they want"},
	dice = {name = "STREET DICE", ic = "?", col = Color(0.85, 0.5, 1), txt = "Roll dice for $50"},
}
const SPOTS := [["race", 4, 1, 0], ["race", 0, 4, 1], ["courier", 1, 3, 0], ["courier", 5, 3, 2], ["hit", 2, 2, 1], ["hit", 5, 5, 3], ["rampage", 1, 5, 0], ["rampage", 5, 1, 2], ["chop", 6, 4, 1], ["chop", 1, 1, 3], ["dice", 3, 2, 0], ["dice", 2, 4, 2], ["dice", 4, 5, 0]]
var job := {}
var text := ""
var goal := Vector3.INF
var gcol := Color.WHITE
var beam: MeshInstance3D
var cases := {}
var case_n := 0
var fare := {}
var air := 0.0
var air_p := Vector3.ZERO
var tick := 0.0
var taxi := {}
var clock := 0.0

func _ready() -> void:
	beam = MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = 2.2; cm.bottom_radius = 2.2; cm.height = 40.0; cm.radial_segments = 24; cm.rings = 1; cm.cap_top = false; cm.cap_bottom = false
	beam.mesh = cm
	beam.material_override = _glow(Color.WHITE, 0.2)
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.visible = false
	add_child(beam)
	for s: Array in SPOTS:
		var k: Dictionary = KINDS[s[0]]
		var p: Vector3 = G.city.block_c(Vector2i(s[1], s[2])) + Basis(Vector3.UP, s[3] * PI / 2) * Vector3(28.2, City.WALK, 31.4)
		var r := MeshInstance3D.new()
		var tm := TorusMesh.new(); tm.inner_radius = 0.72; tm.outer_radius = 0.84; tm.rings = 28; tm.ring_segments = 6
		r.mesh = tm; r.material_override = _glow(k.col, 0.9); r.position = p + Vector3.UP * 0.05; r.visibility_range_end = 90.0; r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(r)
		var l := Label3D.new(); l.text = k.name; l.font = load("res://fonts/BarlowCondensed-Bold.ttf"); l.font_size = 64; l.pixel_size = 0.006; l.outline_size = 14; l.modulate = k.col.lightened(0.2); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position = p + Vector3.UP * 2.5; l.visibility_range_end = 60.0
		add_child(l)
		G.places.icons.append([p, k.ic, k.col])
		G.places.spots.append({p = p + Vector3.UP, r = 2.4 if s[0] != "chop" else 5.0, any = true, txt = k.txt, hold = 0.35, ok = func() -> bool: return job.is_empty() and G.wanted == 0, cb = func() -> void: start(s[0], p)})
	var r := RandomNumberGenerator.new(); r.seed = 41
	var got: Array = G.cases
	for i in 25:
		var b := Vector2i(r.randi() % City.N, r.randi() % City.N)
		var p := Vector3.ZERO
		for k in 40:
			p = G.city.block_c(b) + Vector3(r.randf_range(-29, 29), City.WALK, r.randf_range(-29, 29))
			var q := PhysicsShapeQueryParameters3D.new(); var sh := SphereShape3D.new(); sh.radius = 0.6; q.shape = sh; q.transform.origin = p + Vector3.UP * 0.9; q.collision_mask = G.WORLD
			if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() and G.ray(p + Vector3.UP * 60.0, p + Vector3.UP * 0.4, G.WORLD).is_empty(): break
			p = Vector3.ZERO
			b = Vector2i(r.randi() % City.N, r.randi() % City.N)
		case_n += 1
		if p == Vector3.ZERO or i in got: continue
		var m := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.46, 0.32, 0.12); bm.material = _glow(Color(1, 0.8, 0.25), 1.0); m.mesh = bm
		m.position = p + Vector3.UP * 0.7; m.visibility_range_end = 70.0; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		cases[i] = m
	taxi = {p = Vector3(0, -99, 0), r = 5.0, car = true, txt = "Start picking up fares", hold = 0.5, ok = func() -> bool: return job.is_empty() and G.player.car and G.player.car.id == "taxi" and G.wanted == 0, cb = func() -> void: start("taxi", G.player.global_position)}
	G.places.spots.append(taxi)

func _glow(c: Color, a: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(c, a)
	if a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _goal(p: Vector3, c: Color) -> void:
	goal = p; gcol = c
	beam.visible = p != Vector3.INF
	if beam.visible:
		beam.position = p + Vector3.UP * 20.0
		beam.material_override.albedo_color = Color(c, 0.2)

func _road(n: Vector2i) -> Vector3:
	return Vector3(G.city.road_pos(n.x), 0, G.city.road_pos(n.y))

func _walkway(near: float, far: float) -> Vector3:
	var pp := G.player.global_position
	var p := pp
	for i in 80:
		p = G.city.corners.pick_random()
		var l := p.distance_to(pp)
		if l > near and l < far: break
	return p

func start(k: String, p: Vector3) -> void:
	if k == "dice": _dice(); return
	job = {k = k, t = 0.0, n = 0, pay = 0}
	G.play2("mission", -6.0)
	match k:
		"race":
			var n := Vector2i(clampi(roundi((p.x + City.HALF) / City.PITCH), 0, City.N), clampi(roundi((p.z + City.HALF) / City.PITCH), 0, City.N))
			var at := n; var last := Vector2i.ZERO
			job.pts = []
			while job.pts.size() < 10:
				var o: Vector2i = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN].pick_random()
				var e := at + o
				if o == -last or e.x < 0 or e.y < 0 or e.x > City.N or e.y > City.N: continue
				at = e; last = o
				job.pts.append(_road(at))
			job.t = 95.0
			_goal(job.pts[0], KINDS.race.col)
			G.notify("Hit all 10 checkpoints" + ("" if G.player.car else ". Grab a car!"))
		"courier":
			job.t = 75.0
			_goal(_walkway(80, 170), KINDS.courier.col)
			G.notify("Drop off 5 packages. Every drop adds time")
		"hit":
			_goal(_walkway(120, 260), KINDS.hit.col)
			job.t = 300.0
			G.notify("Find the boss and take them out")
		"rampage":
			job.t = 75.0; job.need = 12
			G.player.give(["ar", "ak", "vector", "autosg", "minigun"].pick_random())
			G.player.hp = 100.0; G.player.armor = 100.0
			G.notify("Drop 12 gangsters before time runs out")
		"chop":
			job.want = ["sedan", "suv", "sports", "pickup", "van", "taxi", "bus"].pick_random()
			job.t = 300.0
			_goal(Vector3(p.x, 0, p.z), KINDS.chop.col)
			G.notify("They want a %s. Bring it back here" % Data.CARS[job.want].name)
		"taxi":
			job.t = 1e9
			_next_fare()

func finish(won: bool, msg: String, pay := 0) -> void:
	for n: Variant in job.get("mob", []):
		if is_instance_valid(n) and n.alive: n.pinned = false; n.set_meta("job", false)
	job = {}
	text = ""
	_goal(Vector3.INF, Color.WHITE)
	if pay > 0: G.cash += pay; G.save_game(); G.play2("cash", -5.0)
	if won: G.play2("mission", -3.0)
	else: G.play2("ui", -4.0)
	G.notify(msg + ("  +$%d" % pay if pay else ""))

func _dice() -> void:
	if G.cash < 50: G.notify("You need $50 to play"); return
	var a := randi_range(1, 6) + randi_range(1, 6); var b := randi_range(1, 6) + randi_range(1, 6)
	G.play2("coins", -6.0)
	if a > b: G.cash += 50; G.play2("cash", -6.0); G.notify("You rolled %d, they rolled %d. You win $50" % [a, b])
	elif a == b: G.notify("Both rolled %d. Nobody wins" % a)
	else: G.cash -= 50; G.notify("You rolled %d, they rolled %d. You lose $50" % [a, b])
	G.save_game()

func _next_fare() -> void:
	job.who = null; job.drop = false
	var best := 1e9
	var pp := G.player.global_position
	for n in G.npcs:
		var l := n.global_position.distance_to(pp)
		if n.role == "civ" and n.alive and not n.pinned and n.shop.is_empty() and n.state in ["walk", "idle", "chat"] and l > 25.0 and l < best: best = l; job.who = n
	if job.who:
		var n: NPCBody = job.who
		n._stop_act(); n.pinned = true; n.state = "idle"; n.act = "wave"; n.t = 1e9
		_goal(n.global_position, KINDS.courier.col)

func _mob(c: Vector3, n: int, gun := "") -> Array:
	var out := []
	for i in n:
		var o := NPCBody.make(["gang", "gang_ak", "gang_sg"].pick_random() if gun == "" else gun)
		o.position = c + Vector3(randf_range(-2.5, 2.5), 0.1, randf_range(-2.5, 2.5))
		o.pinned = true
		G.main.add_child(o)
		o.reset_physics_interpolation()
		out.append(o)
	return out

func _physics_process(dt: float) -> void:
	var p := G.player
	var pp := p.global_position
	clock += dt
	for i: int in cases.keys():
		var m: MeshInstance3D = cases[i]
		var ds := m.position.distance_squared_to(pp)
		if ds < 4900.0: m.rotation.y = clock * 2.0
		if ds < 3.2 and p.alive:
			m.queue_free(); cases.erase(i); G.cases.append(i)
			var all := cases.is_empty()
			G.cash += 25000 if all else 400
			G.save_game(); G.play2("mission", -4.0)
			G.notify("Found every briefcase!  +$25,000" if all else "Briefcase found, %d left  +$400" % cases.size())
	taxi.p = pp if p.car else Vector3(0, -99, 0)
	_stunt(dt)
	if job.is_empty(): return
	if not p.alive: finish(false, "Job failed"); return
	job.t -= dt
	var l := Vector2(goal.x - pp.x, goal.z - pp.z).length() if goal != Vector3.INF else 1e9
	var tm := "   %d s" % ceili(job.t)
	if job.t <= 0.0: finish(false, "Out of time"); return
	match job.k:
		"race":
			text = "Checkpoint %d of %d%s" % [job.n + 1, job.pts.size(), tm]
			if l < 9.0:
				job.n += 1
				G.play2("ui", 0.0)
				if job.n == job.pts.size(): finish(true, "You won the race", 1000 + int(job.t) * 40)
				else: _goal(job.pts[job.n], KINDS.race.col)
		"courier":
			text = "Package %d of 5   %d m%s" % [job.n + 1, l, tm]
			if l < (6.0 if p.car else 2.6):
				job.n += 1; job.t += 28.0
				G.play2("cash", -8.0)
				if job.n == 5: finish(true, "Deliveries done", 700 + int(job.t) * 8)
				else: _goal(_walkway(70, 190), KINDS.courier.col)
		"hit":
			if not job.has("mob"):
				text = "Get to the boss   %d m" % l
				if l < 75.0:
					job.mob = _mob(goal, 4)
					var o: NPCBody = job.mob[0]
					o.hp = 260.0; o.person.scale *= 1.08
					job.boss = o
			else:
				var o: Variant = job.boss
				if not is_instance_valid(o) or not o.alive: finish(true, "Contract complete", 2500); return
				text = "Take out the boss   %d m" % l
				_goal(o.global_position, KINDS.hit.col)
		"rampage":
			if not job.has("mob"): job.mob = []
			var up := 0
			for n: Variant in job.mob.duplicate():
				if is_instance_valid(n) and n.alive:
					up += 1
					if n.global_position.distance_to(pp) > 90.0: n.queue_free(); job.mob.erase(n)
				else: job.n += 1; job.mob.erase(n)
			text = "%d of %d down%s" % [job.n, job.need, tm]
			if job.n >= job.need: finish(true, "Rampage complete", 1500 + int(job.t) * 20); return
			tick -= dt
			if up < 5 and tick < 0.0:
				tick = 1.2
				var c := _walkway(20, 60)
				if c.distance_to(pp) < 60.0 and not G.cam.is_position_in_frustum(c + Vector3.UP): job.mob += _mob(c, 2)
		"chop":
			text = "Bring them a %s   %d m%s" % [Data.CARS[job.want].name, l, tm]
			if p.car and p.car.id == job.want and l < 7.0 and p.car.linear_velocity.length() < 3.0:
				var c := p.car
				var pay := int((900 + {sports = 1500, bus = 1300, van = 500, taxi = 300}.get(job.want, 0)) * clampf(c.hp / c.d.hp, 0.3, 1.0))
				p.exit_car(true); c.queue_free()
				finish(true, "Car delivered", pay)
		"taxi":
			if not p.car or p.car.id != "taxi": finish(true, "Taxi shift over, %d fares" % job.n); return
			if job.drop:
				job.f += dt
				text = "Drop them off   %d m" % l
				if l < 8.0 and p.car.linear_velocity.length() < 1.5:
					var pay := int(job.len * 0.8 + maxf(job.len / 9.0 - job.f, 0.0) * 6.0)
					G.cash += pay; job.n += 1; G.save_game(); G.play2("cash", -5.0)
					G.notify("Fare paid  +$%d" % pay)
					var o := NPCBody.make("civ")
					o.position = p.car.global_position - p.car.global_basis.x * (p.car.size.x / 2 + 0.7) + Vector3.UP * 0.2
					G.main.add_child(o); o._rejoin()
					_next_fare()
				return
			if not is_instance_valid(job.who) or not job.who.alive or job.who.state != "idle":
				if is_instance_valid(job.who) and job.who.alive: job.who.pinned = false
				text = "Looking for a fare"
				tick -= dt
				if tick < 0.0: tick = 1.0; _next_fare()
				return
			text = "Pick up the fare   %d m" % l
			if l < 9.0 and p.car.linear_velocity.length() < 1.5:
				job.who.queue_free(); job.who = null
				G.play3("door", p.car.global_position, 0.0, 7.0)
				var to := _walkway(150, 330)
				job.drop = true; job.len = to.distance_to(pp); job.f = 0.0
				_goal(to, KINDS.race.col)

func _stunt(dt: float) -> void:
	var c := G.player.car
	if not c or c.freeze: air = 0.0; return
	if c.wheels.any(func(w: VehicleWheel3D) -> bool: return w.is_in_contact()) or c.linear_velocity.length() < 4.0:
		if air > 0.9 and c.global_basis.y.y > 0.3:
			var m := air_p.distance_to(c.global_position)
			var n := int(air * 120.0 + m * 6.0)
			G.cash += n
			G.play2("mission", -8.0)
			G.notify("Stunt jump! %.1f s, %d m  +$%d" % [air, m, n])
		air = 0.0
		air_p = c.global_position
	else: air += dt
