class_name Car
extends VehicleBody3D

var id := ""
var d := {}
var hp := 100.0
var wheels: Array[VehicleWheel3D] = []
var spin := 0.0
var size := Vector3.ONE
var driver: Node = null
var ai := false
var resp := false
var burning := 0.0
var dead := false
var last_v := Vector3.ZERO
var speed := 0.0
var idle_t := 0.0
var stuck := 0.0
var node_a := Vector2i.ZERO
var dir := Vector2i.RIGHT
var lane := 0
var path := PackedVector3Array()
var plen := 0.0
var pos_s := 0.0
var crossing := false
var next_dir := Vector2i.RIGHT
var next_lane := 0
var eng: AudioStreamPlayer3D
var skid: AudioStreamPlayer3D
var siren: AudioStreamPlayer3D
var beams: Array[SpotLight3D] = []
var paint_mat: ShaderMaterial
var think := 0.0
var want := 11.0
var occupied := false
var crew := 0
var hurt_t := 0.0
var fear := 0.0
static var hulls := {}

static func make(id_: String) -> Car:
	var c := Car.new()
	c.id = id_
	c.d = Data.CARS[id_]
	c.hp = c.d.hp
	c.mass = c.d.mass
	c.collision_layer = G.CAR
	c.collision_mask = G.WORLD | G.CAR | G.PROP | G.RAG
	c.linear_damp = 0.03
	c.angular_damp = 0.6
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/cars/%s.res" % id_)
	c.add_child(mi)
	var pts: Dictionary = mi.mesh.get_meta("pts")
	c.paint_mat = ShaderMaterial.new()
	c.paint_mat.shader = preload("res://shaders/car.gdshader")
	c.paint_mat.set_shader_parameter("paint", c.d.get("paint", Data.PAINTS[randi() % Data.PAINTS.size()]))
	mi.material_override = c.paint_mat
	var a := mi.mesh.get_aabb()
	c.size = a.size
	if not hulls.has(id_):
		var hv := PackedVector3Array()
		var y0 := a.position.y + 0.12
		var cab := 0.52 if id_ != "bus" and id_ != "van" else 0.95
		for q: Vector3 in [Vector3(1, 0, 1), Vector3(1, cab, 1)]:
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					hv.append(Vector3(sx * a.size.x * (0.46 if q.y == 0.0 else 0.47), y0 + (a.size.y - 0.12) * q.y, a.get_center().z + sz * a.size.z * (0.46 if q.y == 0.0 else 0.485)))
		var h1 := ConvexPolygonShape3D.new(); h1.points = hv
		var h2 := ConvexPolygonShape3D.new()
		var cv := PackedVector3Array()
		var zr: Vector2 = {sedan = Vector2(-0.9, 1.6), taxi = Vector2(-0.9, 1.6), police = Vector2(-0.9, 1.6), sports = Vector2(-0.8, 1.6), suv = Vector2(-0.95, 2.2), pickup = Vector2(-1.25, 0.5), van = Vector2(-1.9, 2.5), bus = Vector2(-5, 5)}[id_]
		for sx: float in [-1.0, 1.0]:
			cv.append(Vector3(sx * a.size.x * 0.42, a.end.y * 0.52, zr.x)); cv.append(Vector3(sx * a.size.x * 0.42, a.end.y * 0.52, zr.y))
			cv.append(Vector3(sx * a.size.x * 0.33, a.end.y - 0.08, zr.x + (zr.y - zr.x) * 0.32)); cv.append(Vector3(sx * a.size.x * 0.33, a.end.y - 0.08, zr.y - (zr.y - zr.x) * 0.15))
		h2.points = cv
		hulls[id_] = [h1, h2]
	for h in hulls[id_]:
		var cs := CollisionShape3D.new()
		cs.shape = h
		c.add_child(cs)
	c.center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	c.center_of_mass = Vector3(0, a.position.y + (0.28 if id_ != "bus" else 0.5), 0.05)
	var wm := load("res://assets/cars/wheel.res")
	for i in 4:
		var w := VehicleWheel3D.new()
		var fr := i < 2
		var p: Vector3 = pts["wf" if fr else "wr"]
		var sx := -1.0 if i % 2 == 0 else 1.0
		var r: float = c.d.wheel
		w.position = Vector3(p.x * sx, r + 0.12, p.z)
		w.wheel_radius = r
		w.wheel_rest_length = 0.16
		w.suspension_travel = 0.22
		w.suspension_stiffness = 42.0 if id_ != "bus" else 60.0
		w.suspension_max_force = c.mass * 22.0
		w.damping_compression = 3.2
		w.damping_relaxation = 3.8
		w.wheel_friction_slip = 2.6 if fr else 2.45
		w.wheel_roll_influence = 0.08
		w.use_as_steering = fr
		w.use_as_traction = not fr or id_ in ["police", "suv", "pickup"]
		var m := MeshInstance3D.new()
		m.mesh = wm
		m.material_override = G.main.wheel_mat
		m.visibility_range_end = 160.0
		m.scale = Vector3.ONE * r / 0.34 * Vector3(1.15 if id_ != "bus" else 1.0, 1, 1)
		if sx < 0: m.rotation.y = PI
		w.add_child(m)
		c.add_child(w)
		c.wheels.append(w)
	for sx: float in [-1.0, 1.0]:
		var l := SpotLight3D.new()
		l.position = Vector3(pts.head.x * sx, pts.head.y, pts.head.z - 0.15)
		l.rotation = Vector3(-0.09, 0, 0)
		l.spot_range = 38.0
		l.spot_angle = 34.0
		l.light_energy = 4.0
		l.light_color = Color(1, 0.95, 0.85)
		l.visible = false
		c.add_child(l)
		c.beams.append(l)
	c.set_meta("pts", pts)
	c.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	c.can_sleep = false
	return c

func _ready() -> void:
	G.cars.append(self)
	eng = AudioStreamPlayer3D.new()
	eng.stream = G.snd("engine")
	eng.bus = "SFX"
	eng.unit_size = 4.0
	eng.max_distance = 70.0
	eng.volume_db = -10.0
	add_child(eng)
	skid = AudioStreamPlayer3D.new()
	skid.stream = G.snd("skid")
	skid.bus = "SFX"
	skid.unit_size = 7.0
	add_child(skid)
	if id == "police":
		siren = AudioStreamPlayer3D.new()
		siren.stream = G.snd("siren")
		siren.bus = "SFX"
		siren.unit_size = 12.0
		siren.max_distance = 260.0
		add_child(siren)

func _exit_tree() -> void:
	G.cars.erase(self)

func wake() -> void:
	if ai:
		var v := -global_basis.z * speed
		ai = false
		freeze = false
		linear_velocity = v
		if occupied:
			occupied = false
			G.main.bail_out(self)
	freeze = false
	idle_t = 0.0

func park() -> void:
	ai = false
	freeze = true
	speed = 0

func damage(a: float, _pos: Vector3, _dir: Vector3, who: Node) -> void:
	if dead or (G.world.god and driver == G.player):
		return
	hp -= a
	if who == G.player and ai and not resp:
		wake()
	if hp <= 0 and burning <= 0:
		burning = 4.5
		if ai: wake()

func blow(who: Node = null) -> void:
	if dead:
		return
	dead = true
	var p := global_position + Vector3.UP * 0.7
	if driver == G.player:
		G.player.exit_car(true)
		G.player.damage(300, p, Vector3.UP * 5, who)
	wake()
	paint_mat.set_shader_parameter("burnt", 1.0)
	for b in beams: b.visible = false
	if siren: siren.stop()
	apply_central_impulse(Vector3(randf_range(-1, 1), 6.5, randf_range(-1, 1)) * mass)
	apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-0.4, 0.4), randf_range(-1, 1)) * mass * 2.4)
	G.explode(p, 190.0, 8.5, who)
	if has_meta("armored"):
		for i in 7: G.main.drop_cash(randi_range(250, 600), global_position + Vector3(randf_range(-2.5, 2.5), 1.2, randf_range(-2.5, 2.5)), true)

func panic(p: Vector3) -> void:
	if fear > 0.0 or driver: return
	fear = randf_range(6, 11)
	if randf() < 0.5: G.play3("horn", global_position, -2.0, 9.0)
	if speed < 3.0 and id not in ["bus", "police"] and global_position.distance_to(p) < 26.0 and randf() < 0.35:
		occupied = false; ai = false
		park()
		G.main.bail_out(self)

func setup_ai(a: Vector2i, dr: Vector2i, l: int, s := 0.0) -> void:
	ai = true
	occupied = true
	freeze = true
	node_a = a; dir = dr; lane = l
	_road_path()
	pos_s = s
	_place()
	reset_physics_interpolation()

func _npos(n: Vector2i) -> Vector3:
	return Vector3(G.city.road_pos(n.x), 0, G.city.road_pos(n.y))

func _lane_pt(n: Vector2i, dr: Vector2i, l: int, t: float) -> Vector3:
	return _npos(n) + Vector3(dr.x, 0, dr.y) * t + Vector3(-dr.y, 0, dr.x) * City.LANES[l]

func _road_path() -> void:
	crossing = false
	path = PackedVector3Array([_lane_pt(node_a, dir, lane, 9.5), _lane_pt(node_a, dir, lane, City.PITCH - 13.2 - size.z * 0.45)])
	plen = path[0].distance_to(path[1])
	pos_s = 0.0
	var b := node_a + dir
	var opts: Array[Vector2i] = []
	var right := Vector2i(-dir.y, dir.x)
	for o: Vector2i in [dir, dir, right if lane == 1 else -right]:
		var e := b + o
		if e.x >= 0 and e.y >= 0 and e.x <= City.N and e.y <= City.N:
			opts.append(o)
	if opts.is_empty():
		for o: Vector2i in [right, -right]:
			var e := b + o
			if e.x >= 0 and e.y >= 0 and e.x <= City.N and e.y <= City.N:
				opts.append(o)
	next_dir = opts[randi() % opts.size()]
	if resp:
		var best := 1e9
		for o: Vector2i in [dir, right, -right]:
			var e := b + o
			if e.x < 0 or e.y < 0 or e.x > City.N or e.y > City.N: continue
			var k := _npos(e).distance_to(G.seen_pos)
			if k < best:
				best = k
				next_dir = o
	next_lane = lane if next_dir == dir else (1 if next_dir == right else 0)

func _cross_path() -> void:
	crossing = true
	var b := node_a + dir
	var p0 := path[1]
	var p2 := _lane_pt(b, next_dir, next_lane, 9.5)
	path = PackedVector3Array()
	if next_dir == dir:
		path.append(p0); path.append(p2)
	else:
		var c := _npos(b) + Vector3(-dir.y, 0, dir.x) * City.LANES[lane] + Vector3(-next_dir.y, 0, next_dir.x) * City.LANES[next_lane]
		var e := c - Vector3(dir.x, 0, dir.y) * minf(c.distance_to(p0), 7.0)
		path.append(p0)
		for i in 11:
			var t := i / 10.0
			path.append(e.lerp(c, t).lerp(c.lerp(p2, t), t))
	plen = 0.0
	for i in path.size() - 1:
		plen += path[i].distance_to(path[i + 1])
	pos_s = 0.0

func _place() -> void:
	var s := pos_s
	for i in path.size() - 1:
		var l := path[i].distance_to(path[i + 1])
		if s <= l or i == path.size() - 2:
			var t := (path[i + 1] - path[i]).normalized()
			var p := path[i] + t * s
			var fw := -global_basis.z
			var f := fw.lerp(t, 0.16 if crossing else 0.3).normalized() if fw.dot(t) > 0.2 and speed > 0.1 else (t if speed == 0.0 and pos_s < 1.0 else fw.lerp(t, 0.1).normalized())
			f.y = 0
			global_transform = Transform3D(Basis.looking_at(f.normalized()), p)
			return
		s -= l

func _look_ahead() -> float:
	var f := -global_basis.z
	var reach := size.z * 0.5 + 3.0 + speed * 1.1
	var best := 1e9
	for c in G.cars:
		if c == self: continue
		var v := c.global_position - global_position
		if v.length_squared() > 1200.0: continue
		var z := v.dot(f)
		var x := absf(v.dot(global_basis.x))
		var al := absf((-c.global_basis.z).dot(f))
		var half := lerpf(c.size.x, c.size.z, al) * 0.5
		if z > 0 and z - half < reach and x < size.x * 0.5 + lerpf(c.size.z, c.size.x, al) * 0.5 + (0.15 if not c.has_meta("kerb") else -0.25):
			if c.ai and crossing and al < 0.5 and get_instance_id() < c.get_instance_id(): continue
			best = minf(best, z - half - size.z * 0.5)
	for n: Node3D in [G.player] + G.npcs:
		if n == G.player and G.player.car: continue
		var v := n.global_position - global_position
		var z := v.dot(f)
		if z > 0 and z < reach + 1.0 and absf(v.dot(global_basis.x)) < size.x * 0.5 + 0.5 and absf(v.y) < 2.0:
			best = minf(best, z - size.z * 0.5 - 0.8)
	return best

func _ai(dt: float) -> void:
	fear -= dt
	think -= dt
	if think <= 0:
		think = 0.12 + randf() * 0.06
		var cruise := 25.0 if resp else (19.0 if fear > 0.0 else 10.5 + (get_instance_id() % 5) * 0.6)
		want = cruise if not crossing or next_dir == dir else 6.0
		var gap := _look_ahead()
		if gap < 1e8:
			want = minf(want, maxf(0.0, (gap - 1.8) * 1.1))
			if want < 0.3 and G.player.global_position.distance_to(global_position) < 12.0 and randf() < 0.012 and not resp:
				G.play3("horn", global_position, -4.0, 9.0)
		if not crossing and not resp and fear <= 0.0:
			var left := plen - pos_s
			if G.city.light_for(0 if dir.x != 0 else 1) != "g" and not (left < 5.0 and speed > 6.0):
				want = minf(want, sqrt(maxf(left - 0.4, 0.0) * 2.0 * 3.2) if left > 0.5 else 0.0)
		if resp and crew > 0 and (G.seen_pos.distance_to(global_position) < 26.0 or G.player.global_position.distance_to(global_position) < 26.0):
			want = 0.0
			if speed < 1.0:
				G.main.unload(self)
		stuck = stuck + 0.15 if speed < 0.3 and want < 0.3 else 0.0
		if stuck > 24.0:
			want = 3.0
	speed = move_toward(speed, want, dt * (10.0 if want < speed else (6.0 if resp or fear > 0.0 else 3.2)))
	pos_s += speed * dt
	if pos_s >= plen:
		var over := pos_s - plen
		if crossing:
			node_a += dir
			dir = next_dir; lane = next_lane
			_road_path()
		else:
			_cross_path()
		pos_s = over
	_place()

func _physics_process(dt: float) -> void:
	var near := G.cam.global_position.distance_squared_to(global_position)
	if ai and not dead:
		_ai(dt)
	else:
		speed = linear_velocity.dot(-global_basis.z)
	if freeze:
		spin -= speed * dt / float(d.wheel)
		if near < 3600.0 and speed > 0.05:
			for w in wheels:
				w.get_child(0).rotation.x = spin * (-1.0 if w.position.x < 0 else 1.0)
	else:
		_drive(dt)
		var dv := (linear_velocity - last_v).length()
		if dv > 3.2 and hurt_t <= 0:
			hurt_t = 0.25
			G.play3("crash", global_position, clampf(dv * 1.6 - 14.0, -14.0, 3.0), 12.0, 0.12)
			if dv > 5.5:
				damage((dv - 5.0) * 3.0, global_position, Vector3.ZERO, null)
				if driver == G.player:
					G.player.shake(minf(dv * 0.03, 0.6))
					if dv > 12: G.player.damage((dv - 11.0) * 2.0, global_position, Vector3.ZERO, null)
		hurt_t -= dt
		last_v = linear_velocity
		_hits()
		if not driver and not dead and burning <= 0 and linear_velocity.length() < 0.25:
			idle_t += dt
			if idle_t > 6.0 and global_basis.y.y > 0.8:
				freeze = true
	if burning > 0 and not dead:
		burning -= dt
		if burning <= 0:
			blow(null)
	if (hp < d.hp * 0.4 or dead) and near < 10000.0 and randf() < dt * (30.0 if burning > 0 or dead and idle_t < 6.0 else 9.0):
		var sp: Vector3 = global_transform * get_meta("pts").smoke
		G.fx.smoke.add(sp, Vector3(randf_range(-0.4, 0.4), 1.8, randf_range(-0.4, 0.4)) + linear_velocity * 0.3, 1.8, 0.3, 1.6, Color(0.1, 0.1, 0.1, 0.55) if hp < d.hp * 0.2 else Color(0.6, 0.6, 0.6, 0.3), 0.8, -0.8)
		if burning > 0 or (dead and idle_t < 6.0 and not freeze):
			G.fx.fire.add(sp + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.4, 0.4)), Vector3(0, 2.2, 0), 0.5, 0.7, 0.2, Color(1, 0.45, 0.1, 0.9), 0.5)
	_audio(near)
	if global_position.y < -12:
		if driver == G.player: G.player.exit_car(true)
		queue_free()

func _hits() -> void:
	var v := linear_velocity
	if v.length() < 3.5:
		return
	for n: NPCBody in G.npcs.duplicate():
		if n.global_position.distance_squared_to(global_position) > size.z * size.z: continue
		var l := to_local(n.global_position + Vector3.UP * 0.6)
		if absf(l.x) < size.x * 0.5 + 0.35 and absf(l.z) < size.z * 0.5 + 0.35 and absf(l.y) < 1.8:
			G.play3("punch", n.global_position, 3.0, 9.0)
			n.damage(v.length() * 9.0, n.global_position + Vector3.UP, v * 0.95 + Vector3.UP * v.length() * 0.22, driver)
			if not n.alive:
				for b in n.person.bones: b.linear_velocity = v * randf_range(0.7, 1.0) + Vector3.UP * v.length() * randf_range(0.08, 0.3)
				G.gore.hit(n.global_position + Vector3.UP, v.normalized(), clampf(v.length() / 16.0, 0.3, 1.6))
				n.person.soak(0.3)
				if v.length() > 27.0: n.person.gib_all(global_position, v.length() * 0.3)
				elif v.length() > 16.0: n.person.sever(Person.KIDS.keys().pick_random(), v * 0.25 + Vector3.UP * 3.0)
	for c: Car in G.cars:
		if c != self and c.freeze and not c.dead:
			var r := c.global_position - global_position
			if r.length() < (size.z + c.size.z) * 0.5 + 0.8 + v.length() * 0.05 and r.normalized().dot(v) > 2.0:
				var l := c.to_local(global_position)
				if absf(l.x) < (c.size.x + size.z) * 0.5 and absf(l.z) < (c.size.z + size.z) * 0.5:
					c.wake()

func _drive(dt: float) -> void:
	var thr := 0.0; var st := 0.0; var hb := false
	if driver == G.player and not dead and burning <= 0.0 and G.player.input_ok():
		thr = Input.get_axis("back", "fwd")
		st = Input.get_axis("right", "left")
		hb = Input.is_action_pressed("jump")
	var fwd := speed
	var lim := 0.62 / (1.0 + absf(fwd) * 0.075)
	lim = minf(lim, maxf(26.0 / maxf(fwd * fwd, 1.0), 0.012))
	steering = move_toward(steering, st * lim, dt * (1.6 if absf(fwd) > 12 else 2.6))
	var k := clampf(1.0 - absf(fwd) / float(d.top), 0.0, 1.0)
	engine_force = 0.0
	brake = 0.0
	if thr != 0 and signf(thr) != signf(fwd) and absf(fwd) > 1.5:
		brake = mass * 0.055
	else:
		engine_force = Car.SIGN * thr * d.power * (0.35 + 0.65 * k) * (1.0 if thr > 0 else 0.5) if k > 0 else 0.0
	if thr == 0:
		brake = mass * (0.004 if driver else 0.02)
	for i in 4:
		wheels[i].wheel_friction_slip = (1.0 if hb else 2.45) if i > 1 else 2.6
	if hb:
		brake = mass * 0.018
	if global_basis.y.y > 0.5 and wheels[0].is_in_contact() or wheels[1].is_in_contact():
		apply_torque((global_basis.y.cross(Vector3.UP) * 9.0 - global_basis.z * angular_velocity.dot(global_basis.z) * 1.5) * mass)
	if driver == G.player:
		apply_central_force(-global_basis.y * fwd * fwd * 0.9)
		if global_basis.y.y < 0.3 and linear_velocity.length() < 3:
			idle_t += dt
			if idle_t > 1.6:
				idle_t = 0
				global_transform = Transform3D(Basis(Vector3.UP, global_rotation.y), global_position + Vector3.UP * 0.8)
				linear_velocity = Vector3.ZERO; angular_velocity = Vector3.ZERO
	var lat := absf(linear_velocity.dot(global_basis.x))
	var slide := lat > 3.2 and wheels[2].is_in_contact()
	if slide and not skid.playing: skid.play()
	elif not slide and skid.playing: skid.stop()
	if slide:
		skid.volume_db = clampf(lat * 1.2 - 14.0, -14, -3)
		if randf() < dt * 25:
			G.fx.smoke.add(wheels[2 + randi() % 2].global_position + Vector3.DOWN * 0.2, Vector3(0, 0.6, 0), 1.0, 0.3, 1.5, Color(0.8, 0.8, 0.8, 0.22), 1.0)

const SIGN := -1.0
const GEARS: Array[float] = [0.0, 9.0, 17.0, 27.0, 39.0, 55.0, 100.0]

func _audio(near: float) -> void:
	var on := (ai or driver != null) and near < 4000.0 and not dead
	if on != eng.playing:
		eng.playing = on
	if on:
		var s := absf(speed)
		var g := 0
		while s > GEARS[g + 1]: g += 1
		var t: float = (s - GEARS[g]) / (GEARS[g + 1] - GEARS[g])
		var load_ := absf(Input.get_axis("back", "fwd")) if driver == G.player else 0.3
		eng.pitch_scale = lerpf(eng.pitch_scale, 0.75 + t * 1.1 + g * 0.09 + load_ * 0.12 + (0.25 if id == "sports" else (-0.25 if id == "bus" else 0.0)), 0.15)
		eng.volume_db = lerpf(eng.volume_db, -13.0 + load_ * 6.0 + s * 0.06, 0.2)
	var nt := G.city.night > 0.35 and not dead and (ai or driver != null)
	for b in beams:
		b.visible = nt and (driver == G.player or near < 900.0 and not G.cfg.quality == 0 and ai and near < 500.0)
	if siren:
		var sr := not dead and ((resp and G.wanted > 0) or (driver == G.player and G.player.siren))
		if sr != siren.playing: siren.playing = sr
