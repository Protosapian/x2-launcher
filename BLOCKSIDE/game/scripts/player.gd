class_name Player
extends CharacterBody3D

const OWN_MASK := G.WORLD | G.CAR | G.PROP

var alive := true
var hp := 100.0
var armor := 0.0
var regen_t := 0.0
var yaw := 0.0
var pitch := 0.0
var crouch := false
var car: Car
var siren := false
var tp := false
var atts := {}
var byaw := 0.0
var ready_t := 0.0
var fly := false
var cam: Camera3D
var body: Person
var arms: Person
var fpgun: Gun
var guns := {}
var order: Array[String] = []
var cur := ""
var last := ""
var d := {}
var ammo := 0
var shot_t := 0.0
var cycle := 0.0
var reload_t := 0.0
var spinup := 0.0
var ads := 0.0
var rec := Vector2.ZERO
var recv := 0.0
var kickz := 0.0
var bloom := 0.0
var bob := 0.0
var eye := 1.66
var trauma := 0.0
var sway := Vector2.ZERO
var swv := Vector2.ZERO
var kick_v := 0.0
var kroll := 0.0
var dip := 0.0
var lean := 0.0
var equip := 0.0
var step_acc := 0.0
var swing := 0.0
var grabbed: Node3D
var grab_d := 4.0
var grab_rot := Basis.IDENTITY
var col: CollisionShape3D
var was_floor := true
var fall_v := 0.0
var car_yaw := 0.0
var car_look := 0.0
var hood := false
var spin_snd: AudioStreamPlayer
var hum_snd: AudioStreamPlayer
var torch: SpotLight3D
var beam: MeshInstance3D
var trig := false
var dead_t := 0.0
var fall_max := 0.0

func _ready() -> void:
	collision_layer = G.PLAYER
	collision_mask = OWN_MASK
	floor_max_angle = deg_to_rad(56)
	floor_snap_length = 0.3
	col = CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.3
	c.height = 1.78
	col.shape = c
	col.position.y = 0.89
	add_child(col)
	body = Person.make("player")
	body.lo.free()
	body.mesh.visibility_range_end = 0.0
	add_child(body)
	body.play("idle_a")
	cam = Camera3D.new()
	cam.top_level = true
	cam.near = 0.04
	cam.far = 1600.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	G.cam = cam
	arms = Person.make("arms", false)
	cam.add_child(arms)
	arms.ik.fp = true
	arms.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	arms.mesh.custom_aabb = AABB(Vector3(-3, -3, -3), Vector3(6, 6, 6))
	arms._own().set_shader_parameter("zc", 0.4)
	arms.own.set_shader_parameter("glove", true)
	arms.skel.reset_bone_poses()
	arms.ik.setup(arms.skel)
	torch = SpotLight3D.new()
	torch.spot_range = 32
	torch.spot_angle = 26
	torch.light_energy = 5
	torch.visible = false
	cam.add_child(torch)
	spin_snd = AudioStreamPlayer.new(); spin_snd.stream = G.snd("spin"); spin_snd.bus = "SFX"; add_child(spin_snd)
	hum_snd = AudioStreamPlayer.new(); hum_snd.stream = G.snd("hum"); hum_snd.bus = "SFX"; hum_snd.volume_db = -12; add_child(hum_snd)
	beam = MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.018; bm.bottom_radius = 0.018; bm.height = 1.0; bm.radial_segments = 6; bm.rings = 0
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.25, 0.9, 1.0, 0.7)
	bm.material = m
	beam.mesh = bm
	beam.top_level = true
	beam.visible = false
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(beam)
	for g in ["bat", "pistol", "ar", "shotgun", "grabber"]:
		give(g, false)
	equip_gun("pistol")

const VM_FOV := 56.0
static var vm_mats: Array[BaseMaterial3D] = []
static var vm_fov := 0.0

func input_ok() -> bool:
	return alive and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or G.has_meta("bot"))

func give(id: String, switch := true) -> void:
	if not guns.has(id):
		guns[id] = Data.GUNS[id].mag
		order.append(id)
		order.sort_custom(func(a: String, b: String) -> bool: return Data.GUN_ORDER.find(a) < Data.GUN_ORDER.find(b))
	else:
		guns[id] = Data.GUNS[id].mag
		if id == cur: ammo = guns[id]
	if switch:
		equip_gun(id)

static func fp_mats(g: Gun) -> void:
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m is StandardMaterial3D and m.resource_name != "" or m == mi.get_surface_override_material(i) and m:
				var k: String = "fp/" + str(m.get_instance_id())
				if not G.mats.has(k):
					var q: StandardMaterial3D = m.duplicate()
					q.use_z_clip_scale = true
					q.z_clip_scale = 0.4
					q.use_fov_override = true
					q.fov_override = VM_FOV
					G.mats[k] = q
					vm_mats.append(q); vm_fov = 0.0
				mi.set_surface_override_material(i, G.mats[k])

func equip_gun(id: String) -> void:
	if id == cur or not guns.has(id):
		return
	if cur != "":
		guns[cur] = ammo
		last = cur
	drop_grab()
	cur = id
	d = Data.GUNS[id]
	ammo = guns[id]
	reload_t = 0; cycle = 0; spinup = 0; equip = 1.0; shot_t = 0.25; swing = 0
	if fpgun: fpgun.queue_free()
	fpgun = Gun.make(id, true)
	_attach()
	arms.skel.add_child(fpgun)
	arms.ik.set_gun(fpgun)
	arms.ik.weight = 1.0
	body.set_gun(id)
	_attach()
	G.play2("pickup", -10.0)

func _attach() -> void:
	var a: Array = atts.get(cur, [false, ""])
	fpgun.attach(a[0], a[1], true)
	fp_mats(fpgun)
	if body.gun and body.gun.id == cur: body.gun.attach(a[0], a[1])

func shake(a: float) -> void:
	trauma = minf(trauma + a, 1.0)

func damage(a: float, from: Vector3, imp: Vector3, _who: Node) -> void:
	if not alive or G.world.god:
		return
	if car: a *= 0.4
	if armor > 0.0:
		var k := minf(armor, a * 0.65)
		armor -= k; a -= k
	hp -= a
	regen_t = 5.0
	velocity += imp * 0.4
	G.ui.hurt(from, a)
	shake(minf(a * 0.012, 0.4))
	if hp <= 0:
		alive = false
		hp = 0
		dead_t = 4.0
		if car: exit_car(true)
		drop_grab()
		body.ragdoll(velocity + imp)
		body.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		arms.visible = false
		col.disabled = true
		if G.loot > 0: G.notify("Lost $%d of stolen cash" % G.loot); G.loot = 0
		armor = 0.0
		G.ui.dead(true)
		G.play2("vm1_grunt", 0.0)

func respawn() -> void:
	body.queue_free()
	body = Person.make("player")
	body.lo.free()
	body.mesh.visibility_range_end = 0.0
	add_child(body)
	body.play("idle_a")
	body.set_gun(cur)
	_attach()
	alive = true
	hp = 100
	velocity = Vector3.ZERO
	col.disabled = false
	G.wanted = 0; G.heat = 0
	var best := Vector3.ZERO; var bd := 1e9
	for c in G.city.corners:
		var k := absf(c.distance_to(global_position) - 90.0)
		if k < bd: bd = k; best = c
	global_position = best + Vector3.UP * 0.1
	reset_physics_interpolation()
	G.ui.dead(false)

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and input_ok():
		if grabbed and Input.is_action_pressed("rotate"):
			grab_rot = Basis(Vector3.UP, e.relative.x * 0.01) * Basis(cam.global_basis.x, e.relative.y * 0.01) * grab_rot
			return
		var s: float = 0.0022 * G.cfg.sens * lerpf(1.0, 0.57 if fpgun and fpgun.opt == "x2" else d.get("fov", 1.0), ads)
		var dy: float = e.relative.y * s * (-1.0 if G.cfg.invert else 1.0)
		if car:
			car_yaw -= e.relative.x * s
			car_look = 2.0
			pitch = clampf(pitch - dy, -0.5, 0.9)
		else:
			yaw = wrapf(yaw - e.relative.x * s, -PI, PI)
			pitch = clampf(pitch - dy, -1.5, 1.5)
			sway += Vector2(e.relative.x, e.relative.y) * 0.00035
	if not input_ok() or e.is_echo():
		return
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var s := 1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1
			if grabbed: grab_d = clampf(grab_d + s * 0.6, 2.0, 30.0)
			elif not car: equip_gun(order[posmod(order.find(cur) - s, order.size())])
	if e is InputEventKey and e.pressed and not car:
		var n: int = e.physical_keycode - KEY_0
		if n >= 1 and n <= 8:
			var L := order.filter(func(k: String) -> bool: return Data.GUNS[k].slot == n)
			if L.size(): equip_gun(L[(L.find(cur) + 1) % L.size()])
	if e.is_action_pressed("silencer") and not car:
		if d.has("sup"):
			var a: Array = atts.get(cur, [false, ""]); atts[cur] = [not a[0], a[1]]; _attach(); G.play2("mag_in", -8.0); G.notify("Suppressor " + ("on" if atts[cur][0] else "off"))
		else: G.notify("No suppressor fits this one")
	if e.is_action_pressed("optic") and not car:
		if d.has("rail"):
			var a: Array = atts.get(cur, [false, ""]); atts[cur] = [a[0], Data.OPTICS[(Data.OPTICS.find(a[1]) + 1) % 4]]; _attach(); G.play2("mag_out", -8.0); G.notify(Data.OPTIC_NAMES[atts[cur][1]])
		else: G.notify("No rail on this one")
	if e.is_action_pressed("reload"): reload()
	if e.is_action_pressed("view"):
		if car: hood = not hood
		else: tp = not tp
	if e.is_action_pressed("use"): use()
	if e.is_action_pressed("torch"):
		torch.visible = not torch.visible
		G.play2("dry", -8)
	if e.is_action_pressed("fly") and not car:
		fly = not fly
		G.notify("Fly mode " + ("on" if fly else "off"))
	if e.is_action_pressed("last") and guns.has(last) and not car: equip_gun(last)
	if e.is_action_pressed("grenade") and not car: G.main.throw_grenade()
	if e.is_action_pressed("horn") and car:
		if car.id == "police": siren = not siren
		else: G.play3("horn", car.global_position, 2.0, 14.0)
	if cur == "grabber" and not car:
		if e.is_action_pressed("aim") and grabbed:
			if grabbed is RigidBody3D and not grabbed is Car and not grabbed is PhysicalBone3D:
				grabbed.freeze = true
				G.notify("Frozen")
			grabbed = null
			G.play2("rack", -8)
		elif e.is_action_pressed("reload"):
			var h := look(60.0, G.CAR | G.PROP | G.NPC | G.RAG)
			if h:
				var o: Node = h.collider
				if o is PhysicalBone3D: o = o.get_meta("person").get_parent()
				G.fx.smoke.add(h.position, Vector3.UP, 0.6, 0.3, 1.5, Color(0.3, 0.9, 1.0, 0.5))
				G.play2("grab", -4)
				o.queue_free()

func look(reach: float, mask := G.WORLD | G.CAR | G.PROP | G.NPC | G.RAG) -> Dictionary:
	var a := cam.global_position
	var f := -cam.global_basis.z
	if tp: a += f * a.distance_to(global_position + Vector3.UP * eye) * 0.9
	return G.ray(a, a + f * reach, mask, [get_rid()])

func use() -> void:
	if car:
		exit_car()
		return
	var best: Car; var bd := 4.6
	for c in G.cars:
		if c.dead: continue
		var l := c.to_local(global_position)
		var k := Vector2(maxf(absf(l.x) - c.size.x / 2, 0), maxf(absf(l.z) - c.size.z / 2, 0)).length()
		if k < bd and k < 2.6:
			bd = k; best = c
	if best: enter_car(best)

var ride: Car
func enter_car(c: Car) -> void:
	drop_grab()
	var quiet := G.unseen() > 3.0 and c != ride
	if c.ai and c.occupied and not c.resp: G.crime(0.6)
	elif quiet and c.id != "police": G.cool(1, "New ride. The cops lost you")
	ride = c
	c.wake()
	car = c
	c.driver = self
	c.idle_t = 0
	siren = false
	car_yaw = 0; pitch = -0.12; hood = false
	col.disabled = true
	body.visible = false
	arms.visible = false
	fly = false
	G.play3("door", c.global_position, 0, 7)
	G.ui.hint("WASD drive   SPACE handbrake   H horn/siren   V view   F exit")

func exit_car(force := false) -> void:
	var c := car
	car = null
	c.driver = null
	col.disabled = false
	body.visible = true
	yaw = c.global_rotation.y + car_yaw
	pitch = 0
	var out := c.global_position + Vector3.UP * 0.5
	for o: Vector3 in [Vector3(-1, 0, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var ln := (c.size.x if o.x != 0 else c.size.z) / 2 + 0.55
		var p := c.global_position + c.global_basis * o * ln + Vector3.UP * 0.35
		var h := G.ray(c.global_position + Vector3.UP * 0.9, p + Vector3.UP * 0.5, G.WORLD | G.CAR | G.PROP, [c.get_rid()])
		if h.is_empty():
			out = p
			break
		out = c.global_position + Vector3.UP * (c.size.y + 0.3)
	global_position = out
	velocity = c.linear_velocity * 0.6
	fall_v = 0
	reset_physics_interpolation()
	if not force: G.play3("door", c.global_position, 0, 7)

func reload() -> void:
	if reload_t > 0 or d.mag == 0 or ammo >= d.mag or cycle > 0:
		return
	reload_t = 0.001
	set_meta("rs", 0)

func drop_grab() -> void:
	if grabbed and is_instance_valid(grabbed) and grabbed is RigidBody3D:
		grabbed.sleeping = false
	grabbed = null
	beam.visible = false
	if hum_snd: hum_snd.stop()

func _physics_process(dt: float) -> void:
	if not alive:
		dead_t -= dt
		if dead_t < 0: respawn()
		return
	if car:
		if not is_instance_valid(car):
			car = null; col.disabled = false; body.visible = true
		else:
			global_position = car.global_position
			velocity = car.linear_velocity
			_heal(dt)
			return
	var ok := input_ok()
	var iv := Input.get_vector("left", "right", "fwd", "back") if ok else Vector2.ZERO
	var dir := Basis(Vector3.UP, yaw) * Vector3(iv.x, 0, iv.y)
	crouch = ok and Input.is_action_pressed("crouch") and not fly
	var sprint := ok and Input.is_action_pressed("sprint") and iv.y < 0 and not crouch and ads < 0.3
	if fly:
		var v := cam.global_basis * Vector3(iv.x, 0, iv.y)
		if ok and Input.is_action_pressed("jump"): v.y += 1
		if ok and Input.is_action_pressed("crouch"): v.y -= 1
		velocity = v * (42.0 if Input.is_action_pressed("sprint") else 13.0)
		global_position += velocity * dt
		global_position.y = maxf(global_position.y, G.city.ground_y(global_position.x, global_position.z))
		body.play("idle_a"); body.tick(dt, 0)
		_grab(dt)
		return
	var sp := 6.7 if sprint else (2.2 if crouch else (3.0 if ads > 0.5 else 4.4))
	if cur == "minigun": sp *= 0.7
	var fl := is_on_floor()
	var acc := 11.0 if fl else 2.2
	velocity.x = lerpf(velocity.x, dir.x * sp, minf(acc * dt, 1)); velocity.z = lerpf(velocity.z, dir.z * sp, minf(acc * dt, 1))
	if global_position.y < -1.0 and maxf(absf(global_position.x), absf(global_position.z)) < City.HALF:
		var up := G.ray(global_position + Vector3.UP * 6.0, global_position, G.WORLD)
		global_position.y = up.position.y + 0.1 if up else 0.3; velocity = Vector3.ZERO; reset_physics_interpolation()
	var wet := global_position.y < -1.9
	if wet:
		velocity.y = lerpf(velocity.y, 2.2 if ok and Input.is_action_pressed("jump") else (-1.6 - global_position.y) * 2.0, minf(dt * 4, 1))
		velocity.x *= 0.95; velocity.z *= 0.95
		fall_v = 0
	else:
		if not fl: velocity.y -= 14.0 * G.world.gravity * dt
		elif ok and Input.is_action_just_pressed("jump"):
			velocity.y = 5.4
			G.play2("step", -8)
	if not fl: fall_v = minf(fall_v, velocity.y)
	move_and_slide()
	for i in get_slide_collision_count():
		var k := get_slide_collision(i)
		var o := k.get_collider()
		if o is RigidBody3D and not o is Car and not o.freeze:
			o.apply_impulse(-k.get_normal() * minf(o.mass, 60.0) * 0.12, k.get_position() - o.global_position)
	if is_on_floor() and not was_floor:
		if fall_v < -5: G.play2("fall", -4); shake(0.08); recv += 0.03; dip = minf(-fall_v * 0.012, 0.13)
		if fall_v < -13.5: damage((-fall_v - 12.0) * 7.0, global_position, Vector3.ZERO, null)
		fall_v = 0
	was_floor = is_on_floor()
	var hs := Vector2(velocity.x, velocity.z).length()
	if was_floor and hs > 1:
		step_acc += hs * dt
		if step_acc > (2.5 if sprint else 1.75):
			step_acc = 0
			G.play2(G.city.floor_kind(global_position), -15.0 if crouch else (-7.0 if sprint else -10.0), 0.1)
	var h := 1.25 if crouch else 1.78
	col.shape.height = h
	col.position.y = h / 2
	_anim(dt, iv, hs, sprint)
	_heal(dt)
	_grab(dt)

func _heal(dt: float) -> void:
	regen_t -= dt
	if regen_t < 0: hp = minf(hp + dt * 14.0, 100.0)

func _anim(dt: float, iv: Vector2, hs: float, sprint: bool) -> void:
	var ik := body.ik
	if ads > 0.1 or shot_t > 0.0 or grabbed or reload_t > 0.0 or d.kind in ["rpg", "heavy"] or (input_ok() and Input.is_action_pressed("fire")): ready_t = 1.6
	ready_t -= dt
	var ready := (ready_t > 0.0 and not sprint) or not tp
	var moving := hs > 0.6 and iv.length() > 0.1
	var ly := 0.0; var back := ready and iv.y > 0.1
	if ready:
		byaw = lerp_angle(byaw, yaw, minf(dt * 16.0, 1.0)) if tp else yaw
		if moving: ly = clampf(atan2(-iv.x, -iv.y) if not back else atan2(iv.x, iv.y), -1.2, 1.2)
	elif moving: byaw = lerp_angle(byaw, yaw + atan2(-iv.x, -iv.y), minf(dt * 10.0, 1.0))
	body.rotation.y = byaw
	ik.pitch = pitch if ready else 0.0
	ik.target_weight = 1.0
	ik.target_carry = 0.0 if ready else 1.0
	ik.legs_yaw = lerp_angle(ik.legs_yaw, ly, minf(dt * 9.0, 1.0))
	ik.lean = lerpf(ik.lean, 0.22 if sprint and hs > 5.0 else 0.0, minf(dt * 6.0, 1.0))
	if not is_on_floor() and velocity.y > 1: body.play("jog", 0.5)
	elif hs < 0.5: body.play("idle_a" if not crouch else "crouch", 1.0 if not crouch else 0.0)
	elif crouch: body.play("crouch", hs / 0.95 * (-1.0 if back else 1.0))
	elif sprint: body.play("run", minf(hs / 4.6, 1.42))
	elif hs > 3.4: body.play("run" if not back else "jog", hs / 4.4 if not back else -hs / 3.6)
	else: body.play("walk_a", hs / 1.7 * (-1.0 if back else 1.0))
	body.tick(dt, 0)

func _grab(dt: float) -> void:
	var on := cur == "grabber" and input_ok() and Input.is_action_pressed("fire")
	if not on:
		if grabbed:
			if is_instance_valid(grabbed) and grabbed is RigidBody3D: grabbed.sleeping = false
			grabbed = null
		if hum_snd.playing: hum_snd.stop()
		return
	if not hum_snd.playing: hum_snd.play()
	if grabbed and not is_instance_valid(grabbed): grabbed = null
	if not grabbed:
		if not Input.is_action_just_pressed("fire") and not trig: return
		var h := look(60.0)
		if h and not h.collider is StaticBody3D:
			grabbed = h.collider
			grab_d = clampf(cam.global_position.distance_to(grabbed.global_position), 2.5, 30)
			grab_rot = grabbed.global_basis.orthonormalized()
			if grabbed is Car: grabbed.wake()
			elif grabbed is RigidBody3D: grabbed.freeze = false; grabbed.sleeping = false
			G.play2("grab", -4)
		return
	var goal := cam.global_position - cam.global_basis.z * grab_d
	if grabbed is Prop: goal.y -= 0.3
	var v := (goal - grabbed.global_position) * 11.0
	if v.length() > 45: v = v.normalized() * 45
	if grabbed is NPCBody:
		grabbed.velocity = Vector3.ZERO
		grabbed.global_position += v * dt
		if grabbed.role == "civ": grabbed.flee_from(global_position)
	elif grabbed is PhysicalBone3D:
		grabbed.linear_velocity = v
	elif grabbed is RigidBody3D:
		grabbed.linear_velocity = v
		var q := (grab_rot * grabbed.global_basis.orthonormalized().inverse()).get_rotation_quaternion()
		if q.w < 0: q = -q
		grabbed.angular_velocity = q.get_axis() * q.get_angle() * 10.0 if q.get_angle() > 0.01 else Vector3.ZERO

func fire() -> void:
	var fw := -cam.global_basis.z
	if d.kind == "melee":
		shot_t = 60.0 / d.rpm
		swing = 1.0
		G.play2("swing", -4, 0.1)
		await get_tree().create_timer(0.14).timeout
		if not alive: return
		var h := look(2.7)
		if h:
			shake(0.12)
			G.play3("punch", h.position, 0, 6)
			var o: Object = h.collider
			if o is NPCBody:
				var hb: Dictionary = o.person.trace(cam.global_position, fw)
				o.person.wound(hb.bone, hb.pos, 0.075)
				o.person.flinch(hb.bone, fw, 1.0)
				G.gore.hit(hb.pos, fw, 0.8)
				G.play3("snap", hb.pos, -2.0, 6.0, 0.15)
				o.damage(d.dmg * (2.5 if hb.bone == "Head" else 1.0), hb.pos, fw * 4 + Vector3.UP, self)
				if not o.alive: o.person.wreck(hb.bone, d.dmg, fw, hb.pos)
				G.ui.hitmark(not o.alive, false)
			elif o is PhysicalBone3D:
				o.apply_central_impulse(fw * 28)
				G.gore.hit(h.position, fw, 0.6)
				o.get_meta("person").wound(o.bone_name, h.position, 0.07)
				o.get_meta("person").wreck(o.bone_name, 34.0, fw, h.position)
			elif o is Car: o.wake(); o.damage(6, h.position, fw, self); G.play3("metal", h.position, -4, 6); o.apply_impulse(fw * 500, h.position - o.global_position)
			elif o is Breakable: o.damage(d.dmg, h.position, fw, self)
			elif o is Prop: o.apply_impulse(fw * minf(o.mass, 60.0) * 6, h.position - o.global_position); o.damage(30, h.position, fw, self)
		return
	if ammo <= 0:
		shot_t = 0.25
		G.play2("dry", -4)
		reload()
		return
	shot_t = 60.0 / d.rpm
	if not G.world.ammo: ammo -= 1
	if d.has("cycle"): cycle = 0.001
	var mz := muzzle()
	var from := cam.global_position
	if tp: from += fw * cam.global_position.distance_to(global_position + Vector3.UP * eye) * 0.92
	(body.gun if tp else fpgun).bang()
	body.ik.kick = 1.0
	var quiet := (body.gun if tp else fpgun).sup != ""
	G.play2("suppressed" if quiet else d.snd, -5.0 if quiet else -2.0, 0.04)
	if not quiet: G.fx.muzzle(mz, fw, d.dmg > 60 or d.has("pellets"))
	G.shooter = self
	G.gunshot(global_position, 14.0 if quiet else 75.0, fw)
	if d.has("rocket"):
		G.main.rocket(mz, fw, self)
		G.fx.smoke.add(global_position + Vector3.UP * 1.5 - fw * 1.2, -fw * 5, 1.5, 0.4, 2.4, Color(0.8, 0.8, 0.8, 0.6), 2)
	else:
		var hs := Vector2(velocity.x, velocity.z).length()
		var sp := deg_to_rad(lerpf(d.hip * (1.0 + hs * 0.09) * (0.75 if crouch else 1.0), d.ads, ads) + bloom)
		for i in d.get("pellets", 1):
			var r := sp * sqrt(randf()); var a := randf() * TAU
			var q := (fw + cam.global_basis.x * cos(a) * r + cam.global_basis.y * sin(a) * r).normalized()
			var e := G.hitscan(from, q, 400.0, d.dmg, self, [get_rid()])
			if i < 4: G.fx.tracer(mz, e)
	bloom = minf(bloom + d.kick * 0.22, 2.2)
	var m := 0.72 if crouch else 1.0
	rec += Vector2(randf_range(-0.35, 0.35) * d.climb, d.climb) * 0.014 * m
	kick_v += (9.0 + d.kick * 11.0) * (1.0 if d.kick > 0.5 else 0.8); kroll = randf_range(-1, 1) * minf(0.5 + d.kick * 0.5, 1.6)
	shake(d.kick * 0.035)
	if not d.has("noshell") and not d.has("cycle"): _shell()

func _shell() -> void:
	var g := body.gun if tp else fpgun
	var b := cam.global_basis
	G.fx.shell(d.get("shell", "shell"), g.global_transform * g.pt("eject"), b.x * randf_range(1.8, 2.8) + b.y * randf_range(1.2, 2.0) + b.z * randf_range(-0.2, 0.6) + velocity)

func muzzle() -> Vector3:
	var g := body.gun if tp else fpgun
	var p := g.global_transform * g.pt("muzzle")
	if tp: return p
	var q := cam.to_local(p)
	var k := tan(deg_to_rad(cam.fov / 2)) / tan(deg_to_rad(VM_FOV / 2))
	return cam.to_global(Vector3(q.x * k, q.y * k, q.z))

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	trauma = maxf(trauma - dt * 1.7, 0)
	if alive and not car: _weapon(dt)
	_camera(dt)
	if alive and not car: _view(dt)
	beam.visible = is_instance_valid(grabbed) and alive and not car
	if beam.visible:
		var a := muzzle(); var b: Vector3 = grabbed.global_position + (Vector3.UP * 0.9 if grabbed is NPCBody else Vector3.UP * 0.2)
		var y := b - a
		var x := y.cross(cam.global_basis.z).normalized()
		beam.global_transform = Transform3D(Basis(x, y, x.cross(y).normalized()), (a + b) / 2)

func _weapon(dt: float) -> void:
	var ok := input_ok()
	trig = ok and Input.is_action_pressed("fire") and not d.has("tool")
	var tap := ok and Input.is_action_just_pressed("fire")
	shot_t -= dt
	equip = maxf(equip - dt * 3.2, 0)
	bloom = maxf(bloom - dt * 6.0, 0)
	var spr := Vector2(velocity.x, velocity.z).length() > 5.6
	ads = move_toward(ads, 1.0 if ok and Input.is_action_pressed("aim") and reload_t <= 0 and d.kind != "melee" and not d.has("tool") and not (spr and not Input.is_action_pressed("aim")) else 0.0, dt * {pistol = 5.2, heavy = 3.0, rpg = 2.6}.get(d.kind, 2.9 if d.has("scope") else 4.6 if d.slot == 3 else 3.8))
	if d.has("spin"):
		spinup = move_toward(spinup, 1.0 if trig or (ok and Input.is_action_pressed("aim")) else 0.0, dt / d.spin)
		if spinup > 0.02 and not spin_snd.playing: spin_snd.play()
		if spinup <= 0.02 and spin_snd.playing: spin_snd.stop()
		spin_snd.pitch_scale = 0.35 + spinup * 0.75
		spin_snd.volume_db = -10
	elif spin_snd.playing: spin_snd.stop()
	if cycle > 0:
		var pc := cycle
		cycle += dt / d.cycle
		if pc < 0.3 and cycle >= 0.3: G.play2("pump" if d.has("pump") else "rack", -3); _shell()
		if cycle >= 1.0: cycle = 0
	if reload_t > 0:
		var p := reload_t
		reload_t += dt / d.reload
		for q: Array in [[0.15, "mag_out"], [0.6, "mag_in"], [0.88, "rack"]]:
			if p < q[0] and reload_t >= q[0]: G.play2(q[1], -4)
		if reload_t >= 1.0:
			reload_t = 0
			ammo = d.mag
	elif shot_t <= 0 and cycle <= 0 and equip < 0.3 and (trig and d.auto or tap and not d.has("tool")) and (not d.has("spin") or spinup > 0.95):
		if d.rpm > 1500 and dt > 60.0 / d.rpm: fire()
		fire()

func _camera(dt: float) -> void:
	recv = lerpf(recv, 0, minf(dt * 9, 1))
	var add := rec * minf(dt * 22, 1)
	rec -= add
	pitch = clampf(pitch + add.y, -1.5, 1.5)
	yaw += add.x
	var s := trauma * trauma
	var tm := Time.get_ticks_msec() * 0.001
	var sh := Vector3(sin(tm * 41.0), sin(tm * 53.0 + 1), sin(tm * 47.0 + 2)) * s * 0.045
	var base := get_global_transform_interpolated().origin
	var br := ads * (0.35 if crouch else 1.0) * (0.0 if d.has("tool") or tp else 1.0) * (1.0 + minf(Vector2(velocity.x, velocity.z).length(), 4.0) * 0.35)
	sh += Vector3(sin(tm * 1.5) * 0.0016 + sin(tm * 3.7) * 0.0005, sin(tm * 0.93 + 1.0) * 0.0014 + sin(tm * 2.9) * 0.0004, 0) * br
	var fov: float = G.cfg.fov
	if not alive:
		var c := body.bones[0].global_position if body.bones.size() else base
		var want := c + Vector3(sin(tm * 0.2) * 3.4, 2.6, cos(tm * 0.2) * 3.4)
		cam.global_position = cam.global_position.lerp(want, minf(dt * 4, 1))
		cam.look_at(c + Vector3.UP * 0.2)
		return
	if car:
		var ct := car.get_global_transform_interpolated()
		var f := -ct.basis.z
		car_look -= dt
		if car_look < 0 and car.linear_velocity.length() > 3: car_yaw = lerp_angle(car_yaw, 0, minf(dt * 3, 1)); pitch = lerpf(pitch, -0.12, minf(dt * 2, 1))
		var cy := atan2(-f.x, -f.z) + car_yaw
		if hood:
			var pts: Dictionary = car.get_meta("pts")
			cam.global_position = ct * Vector3(0, pts.seat.y + 0.92, pts.seat.z - 0.45)
			cam.global_basis = ct.basis.orthonormalized() * Basis(Vector3.UP, car_yaw) * Basis(Vector3.RIGHT, pitch * 0.6 + sh.x)
		else:
			var piv := ct.origin + Vector3.UP * (car.size.y * 0.72 + 0.35)
			var b := Basis(Vector3.UP, cy) * Basis(Vector3.RIGHT, pitch)
			var ln := car.size.z * 0.85 + 2.0 + minf(absf(car.speed) * 0.03, 1.4)
			var h := G.ray(piv, piv + b.z * ln, G.WORLD, [])
			cam.global_position = h.position - b.z * 0.25 if h else piv + b.z * ln
			cam.global_basis = b * Basis.from_euler(sh)
		cam.fov = lerpf(cam.fov, fov + minf(absf(car.speed) * 0.35, 16.0), minf(dt * 4, 1))
		return
	eye = lerpf(eye, 1.12 if crouch else 1.66, minf(dt * 11, 1))
	var hs := Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	bob += hs * dt * 2.0
	var bb := Vector3(cos(bob * 0.5) * 0.012, sin(bob) * 0.014, 0) * clampf(hs / 5.0, 0, 1.3) * (1.0 - ads * 0.8)
	var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch) * Basis.from_euler(sh)
	var head := base + Vector3.UP * (eye - recv)
	if tp:
		var side := lerpf(0.55, 0.42, ads)
		var piv := head + Vector3.UP * 0.06
		var h1 := G.ray(piv, piv + b.x * (side + 0.2), G.WORLD | G.CAR | G.PROP)
		piv += b.x * (side if h1.is_empty() else maxf(h1.position.distance_to(piv) - 0.25, 0.0))
		var ln := lerpf(2.7, 1.3, ads)
		var h := G.ray(piv, piv + b.z * (ln + 0.2), G.WORLD | G.CAR | G.PROP)
		cam.global_position = h.position - b.z * 0.2 if h else piv + b.z * ln
	else:
		cam.global_position = head + b * bb
	cam.global_basis = b
	var z: float = d.get("fov", 1.0) if not fpgun or fpgun.opt != "x2" else 0.57
	if tp: z = maxf(z, 0.6)
	cam.fov = lerpf(fov, fov * z, smoothstep(0, 1, ads)) + clampf(hs - 5.5, 0, 2) * 2.5 * (1 - ads)
	var fpv := not tp
	var scoped: bool = (d.has("scope") or fpgun and fpgun.opt == "x2") and ads > 0.85 and fpv
	arms.visible = fpv and not scoped
	G.ui.scope(scoped)
	body.mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if fpv else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if body.gun: body.gun.visible = tp

func _view(dt: float) -> void:
	var vf := lerpf(VM_FOV, 38.0 if d.kind == "pistol" else 47.0, smoothstep(0, 1, ads)) if not d.has("scope") and d.kind != "heavy" else VM_FOV
	arms.own.set_shader_parameter("fovk", tan(deg_to_rad(cam.fov / 2)) / tan(deg_to_rad(vf / 2)))
	for q: ShaderMaterial in Gun.lens.values(): q.set_shader_parameter("fovk", tan(deg_to_rad(cam.fov / 2)) / tan(deg_to_rad(vf / 2)))
	if vf != vm_fov:
		vm_fov = vf
		for q: BaseMaterial3D in vm_mats: q.fov_override = vf
	if body.gun: body.gun.animate(dt, reload_t, cycle, spinup > 0.3)
	if not fpgun: return
	fpgun.animate(dt, reload_t, cycle, spinup > 0.3)
	var hv: float = {pistol = 1.0, heavy = 0.45, rpg = 0.55, melee = 0.9}.get(d.kind, 0.85 if d.slot == 3 else 0.7)
	var n := ceili(dt / 0.008); var st := dt / n
	for i in n:
		swv += (-sway * 190.0 * hv - swv * 17.0 * sqrt(hv)) * st; sway = (sway + swv * st).limit_length(0.075)
		kick_v += (-kickz * 260.0 - kick_v * 23.0) * st; kickz = clampf(kickz + kick_v * st, -0.6, 2.6)
	kroll = lerpf(kroll, 0, minf(dt * 7, 1)); dip = lerpf(dip, 0, minf(dt * 6, 1))
	lean = lerpf(lean, clampf((global_basis.inverse() * velocity).rotated(Vector3.UP, -yaw).x / 4.4, -1, 1), minf(dt * 6, 1))
	var hip: Vector3 = {pistol = Vector3(0.085, -0.09, -0.41), rifle = Vector3(0.1, -0.115, -0.36), rpg = Vector3(0.14, -0.1, -0.4), heavy = Vector3(0.16, -0.25, -0.52), melee = Vector3(0.18, -0.24, -0.5)}[d.kind]
	var sg := fpgun.pt("sight")
	var aimp := Vector3(-sg.x, -sg.y, (-0.32 if d.kind == "pistol" else -0.17 if fpgun.opt == "" else -0.19) - sg.z)
	if fpgun.opt == "" and d.has("eye"): aimp.z = -d.eye - sg.z
	if d.kind == "heavy": aimp = Vector3(0.1, -0.27, -0.44)
	if d.kind == "rpg": aimp = Vector3(-sg.x + 0.0, -sg.y, -0.28)
	var a := smoothstep(0, 1, ads)
	var hs := Vector2(velocity.x, velocity.z).length()
	var run := clampf((hs - 5.2) / 1.2, 0, 1) * (1 - a) * (1.0 if reload_t <= 0 else 0.0) * (0.0 if fly else 1.0)
	var p := hip.lerp(aimp, a)
	var r := {pistol = Vector3(0.02, 0.07, 0.0), rifle = Vector3(0.02, 0.07, 0.0)}.get(d.kind, Vector3.ZERO) * (1.0 - a) as Vector3
	p += Vector3(cos(bob * 0.5) * 0.011, -absf(sin(bob * 0.5)) * 0.012, 0) * clampf(hs / 4, 0, 1.6) * (1 - a * 0.88)
	var iron := a * (1.0 if fpgun.opt == "" else 0.6)
	p += Vector3(-sway.x, sway.y, 0) * (0.62 - iron * 0.5)
	r += Vector3(-sway.y, -sway.x, -sway.x * 0.9) * (1.7 - iron * 1.45)
	var mid := sin(a * PI)
	p += Vector3(0.012, -0.03, 0.012) * mid; r += Vector3(-0.05, 0.02, -0.13) * mid
	p.y -= dip * (1 - a * 0.6); r.x -= dip * 0.9 * (1 - a * 0.7)
	r.z -= lean * (0.05 - a * 0.025); p.x += lean * 0.006 * (1 - a)
	var tb := Time.get_ticks_msec() * 0.001
	r += Vector3(sin(tb * 1.5) * 0.006, sin(tb * 0.9) * 0.005, sin(tb * 0.7) * 0.006) * (1 - a)
	p += Vector3(0.0, -0.05, 0.02) * run
	r += Vector3(-0.35, 0.62, 0.12) * run
	p.z += kickz * lerpf(0.045, 0.026, a)
	r.x += kickz * lerpf(0.075, 0.016, a); r.z += kroll * kickz * lerpf(0.05, 0.03, a); r.y += kroll * kickz * lerpf(0.02, 0.004, a)
	p.y += kickz * 0.004
	var e := smoothstep(0, 1, equip)
	p.y -= e * 0.28; r.x -= e * 0.9
	var rl := smoothstep(0.02, 0.15, reload_t) * (1 - smoothstep(0.88, 1.0, reload_t)) if reload_t > 0 else 0.0
	p += Vector3(-0.045, 0.02, 0.05) * rl
	r += Vector3(0.28, 0.18, -0.42) * rl
	if d.has("cycle"):
		var cy := sin(cycle * PI) if cycle > 0 else 0.0
		r += Vector3(0.05, 0.03, -0.1) * cy
	if d.kind == "melee":
		swing = maxf(swing - dt * 2.6, 0)
		var w := 1.0 - swing
		var k := sin(clampf(w * 1.6, 0, 1) * PI) if swing > 0 else 0.0
		r += Vector3(0.95 - k * 1.7, 0.25 + k * 0.9, -0.35 + k * 0.7)
		p += Vector3(-0.16 * k, 0.05 + 0.06 * k, -0.18 * k)
	p.y += sin(Time.get_ticks_msec() * 0.0013) * 0.0022 * (1 - a * 0.6)
	var near := G.ray(cam.global_position, cam.global_position - cam.global_basis.z * 0.9, G.WORLD | G.CAR)
	if near:
		var push := 0.9 - cam.global_position.distance_to(near.position)
		p += Vector3(0.0, -0.1, 0.12) * push; r.x -= push * 0.5
	var head := arms.skel.get_bone_global_rest(arms.ik.ids.Head).origin
	arms.position = Basis(Vector3.UP, PI) * -(head + Vector3(0, 0.03, 0.06)) + Vector3(0, -0.2 if d.kind != "pistol" else -0.33, -0.03)
	var in_cam := Transform3D(Basis.from_euler(r), p)
	arms.ik.gun_xf = arms.skel.global_transform.affine_inverse() * cam.global_transform * in_cam
	fpgun.transform = arms.ik.gun_xf
	var lo := Vector3.ZERO
	if reload_t > 0 and fpgun.parts.has("mag"):
		var m: Vector3 = fpgun.pt("mag") + Vector3(-0.0, -0.1, 0.02) - fpgun.pt("fore")
		var k := smoothstep(0.04, 0.15, reload_t) * (1 - smoothstep(0.68, 0.82, reload_t))
		var dr := smoothstep(0.15, 0.36, reload_t) * (1.0 - smoothstep(0.5, 0.7, reload_t))
		lo = m * k + Vector3(-0.03, -0.3, 0.05) * dr
	elif reload_t > 0:
		var k := smoothstep(0.04, 0.2, reload_t) * (1 - smoothstep(0.8, 0.95, reload_t))
		lo = (Vector3(-0.03, -0.1 + 0.05 * sin(reload_t * 40.0), 0.02) - fpgun.pt("fore") * Vector3(0, 0, 0.9)) * k
	arms.ik.left_off = lo
	body.ik.left_off = lo
