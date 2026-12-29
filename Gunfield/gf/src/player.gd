class_name Player extends CharacterBody3D
const EYE := [1.66, 1.08, .36]
const TALL := [1.8, 1.25, .62]
var world: World
var rig: Node3D
var cam: Camera3D
var wep: Weapon
var yaw := 0.
var pitch := 0.
var look := Vector2.ZERO
var stance := 0
var eye_h := 1.66
var stamina := 100.
var winded := 0.
var lean := 0.
var lean_pos := 0.
var shape: CapsuleShape3D
var cs: CollisionShape3D
var step_t := 0.
var vault_t := -1.
var vault_a := Vector3.ZERO
var vault_b := Vector3.ZERO
var land := 0.
var land_v := 0.
var fall := 0.
var sens := .0021
var fov := 54.
var active := true
var hold_breath := false
var breath := 1.
var cam_rec := Vector2.ZERO
var sprinting := false
var carry: RigidBody3D
var carry_d := 2.
var smooth_y := 0.
var shake_t := 0.
var stance_t := 0.
var me: Man
var me_twist := 0.
var me_clip := ""

func _ready() -> void:
	shape = CapsuleShape3D.new()
	shape.radius = .28
	shape.height = 1.8
	cs = CollisionShape3D.new()
	cs.shape = shape
	cs.position.y = .9
	add_child(cs)
	floor_snap_length = .4
	floor_max_angle = deg_to_rad(48.)
	rig = Node3D.new()
	rig.top_level = true
	rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(rig)
	cam = Camera3D.new()
	cam.near = .025
	cam.far = 900.
	rig.add_child(cam)
	wep = Weapon.new()
	rig.add_child(wep)
	wep.equip("m4")
	me = Man.new()
	me.top_level = true
	me.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(me)
	me.setup("swat", Vector3(1.05, .97, .68))
	for m: ShaderMaterial in me.mats:
		m.set_shader_parameter("hidden", 19)
	me.helmet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	for i in me.helmet.mesh.get_surface_count():
		(me.helmet.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("hidden", 0)

func _input(e: InputEvent) -> void:
	if not active:
		return
	if e is InputEventMouseMotion:
		var m: Vector2 = e.relative * sens * lerpf(1., .82, wep.ads)
		if Input.is_action_pressed("freelook"):
			look.x = clampf(look.x - m.x, -1.7, 1.7)
			look.y = clampf(look.y - m.y, -1.2, 1.2)
		else:
			var w := .55 if stance == 2 else 1.
			yaw -= m.x * w
			pitch = clampf(pitch - m.y * w, deg_to_rad([-84., -84., -28.][stance]), deg_to_rad([84., 84., 42.][stance]))
			wep.lag_v += Vector2(m.x, m.y) * lerpf(7.5, 4.2, wep.ads) * float(wep.g.weight)
	elif e.is_action_pressed("crouch"):
		set_stance(0 if stance == 1 else 1)
	elif e.is_action_pressed("prone"):
		set_stance(0 if stance == 2 else 2)
	elif e.is_action_pressed("jump"):
		jump()
	elif e.is_action_pressed("gun_up"):
		wep.hold = 1 if wep.hold == 0 else 2
	elif e.is_action_pressed("gun_down"):
		wep.hold = 1 if wep.hold == 2 else 0
	elif e.is_action_pressed("reload"):
		wep.reload()
	elif e.is_action_pressed("mode"):
		wep.next_mode()
	elif e.is_action_pressed("sight"):
		wep.next_sight()
	elif e.is_action_pressed("check"):
		wep.check()
	elif e.is_action_pressed("zero_up") or e.is_action_pressed("zero_down"):
		var n: int = (wep.g.zero as Array).size()
		wep.zero[wep.id] = clampi(wep.zero[wep.id] + (1 if e.is_action_pressed("zero_up") else -1), 0, n - 1)
	else:
		for i in Guns.ORDER.size():
			if e.is_action_pressed("slot%d" % (i + 1)) and wep.id != Guns.ORDER[i]:
				wep.equip(Guns.ORDER[i])

func room(h: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * .3, global_position + Vector3.UP * h, 1, [get_rid()])
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

func set_stance(s: int) -> void:
	if vault_t >= 0. or stance_t > 0. or (s < stance and not room(TALL[s])):
		return
	stance_t = .75 if s == 2 or stance == 2 else .3
	stance = s
	shape.height = maxf(TALL[s], .57)
	cs.position.y = shape.height * .5
	Sfx.play("step_%d" % (randi() % 6), -8., .8)

func jump() -> void:
	if vault_t >= 0. or not is_on_floor():
		return
	if stance != 0:
		set_stance(0)
		return
	if vault():
		return
	if stamina > 12.:
		stamina -= 10.
		velocity.y = 3.9

func vault() -> bool:
	var f := -Basis(Vector3.UP, yaw).z
	var sp := get_world_3d().direct_space_state
	var hit := {}
	for y: float in [.35, .7, 1.05]:
		hit = sp.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * y, global_position + Vector3.UP * y + f * .95, 1, [get_rid()]))
		if not hit.is_empty() and absf((hit.normal as Vector3).y) < .5:
			break
		hit = {}
	if hit.is_empty():
		return false
	var over: Vector3 = hit.position + f * .3
	var top := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(over.x, global_position.y + 1.9, over.z), Vector3(over.x, global_position.y + .25, over.z), 1, [get_rid()]))
	if top.is_empty():
		return false
	var hh: float = (top.position as Vector3).y - global_position.y
	if hh > 1.65 or hh < .3:
		return false
	vault_a = global_position
	vault_b = Vector3(over.x, top.position.y + .02, over.z)
	vault_t = 0.
	stamina = maxf(stamina - 14., 0.)
	wep.drop = .6
	Sfx.play("step_0", -4., .75)
	return true

func _physics_process(dt: float) -> void:
	stance_t = maxf(stance_t - dt, 0.)
	if vault_t >= 0.:
		vault_t += dt / .7
		var k := minf(vault_t, 1.)
		var up := smoothstep(0., .62, k)
		var fw := smoothstep(.35, 1., k)
		global_position = Vector3(lerpf(vault_a.x, vault_b.x, fw), lerpf(vault_a.y, vault_b.y, up) + sin(k * PI) * .06, lerpf(vault_a.z, vault_b.z, fw))
		velocity = Vector3.ZERO
		if vault_t >= 1.:
			vault_t = -1.
			velocity = -Basis(Vector3.UP, yaw).z * 1.6
		return
	var d := Vector2.ZERO
	if active:
		d = Input.get_vector("left", "right", "fwd", "back")
	var aiming := wep.raised > .4 and (wep.want_ads or wep.raise_hold > 0.)
	sprinting = active and Input.is_action_pressed("sprint") and d.y < -.5 and stance < 2 and stamina > 1. and winded <= 0. and not wep.busy() and not wep.want_ads and stance_t <= 0.
	var walk := Input.is_action_pressed("walk")
	var sp: float
	if stance == 0:
		sp = 6.1 if sprinting else (1.6 if walk or wep.ads > .3 else (2.3 if aiming else (3.8 if wep.hold == 1 else 4.1)))
	elif stance == 1:
		sp = 3.7 if sprinting else (1.1 if walk or aiming else 2.1)
	else:
		sp = .28 if aiming else .55
	if wep.busy():
		sp = minf(sp, 2.6)
	if stance_t > 0.:
		sp *= .25
	if d.y > .1:
		sp *= .72
	elif absf(d.x) > .1 and d.y > -.1:
		sp *= .86
	sp *= 1. - .22 * clampf(land, 0., 1.)
	var dir := Basis(Vector3.UP, yaw) * Vector3(d.x, 0, d.y)
	var hv := Vector3(velocity.x, 0, velocity.z)
	if is_on_floor():
		var acc := 13. if dir.length() > .1 else 10.
		if sprinting:
			acc = 6.5
		hv = hv.move_toward(dir * sp, acc * dt)
		if fall > 3.5:
			land_v -= fall * .1
			land = clampf((fall - 3.) / 6., 0., 1.)
			Sfx.play("step_%d" % (randi() % 6), -2., .7)
		fall = 0.
	else:
		hv = hv.move_toward(dir * sp, 1.5 * dt)
		velocity.y -= 9.81 * dt
		fall = -velocity.y
	land = move_toward(land, 0., dt * 1.2)
	velocity = Vector3(hv.x, velocity.y, hv.z)
	var was := velocity
	move_and_slide()
	global_position = global_position.clamp(Vector3(-World.EDGE, -100, -World.EDGE), Vector3(World.EDGE, 100, World.EDGE))
	for i in get_slide_collision_count():
		var c := get_slide_collision(i)
		if c.get_collider() is RigidBody3D and c.get_collider() != carry:
			(c.get_collider() as RigidBody3D).apply_impulse(-c.get_normal() * minf(was.length(), 4.) * 2.2, c.get_position() - (c.get_collider() as Node3D).global_position)
	var spd := Vector2(velocity.x, velocity.z).length()
	if sprinting and spd > 3.:
		stamina -= dt * 6.2
	elif not hold_breath:
		stamina += dt * (9. if spd < .5 else 5.)
	if stamina <= 1.:
		winded = 2.5
	winded -= dt
	stamina = clampf(stamina, 0., 100.)
	if carry:
		if not is_instance_valid(carry):
			carry = null
		else:
			var goal := rig.global_position - cam.global_basis.z * carry_d
			carry.linear_velocity = (goal - carry.global_position) * 11.
			carry.angular_velocity *= .82

func step_len() -> float:
	return [1.5, 1.05, .9][stance] * (1.4 if sprinting else 1.) * (.72 if Input.is_action_pressed("walk") else 1.)

func _process(dt: float) -> void:
	var o := get_global_transform_interpolated().origin
	if absf(o.y - smooth_y) > .7:
		smooth_y = o.y
	smooth_y = lerpf(smooth_y, o.y, 1. - exp(-22. * dt))
	var spd := Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.
	eye_h = lerpf(eye_h, EYE[stance], 1. - exp(-dt * (4.2 if stance == 2 or eye_h < .8 else 8.)))
	var ln := 0.
	if active and stance < 2 and not sprinting:
		ln = Input.get_axis("lean_r", "lean_l")
	lean = lerpf(lean, ln, 1. - exp(-dt * 8.))
	if ln != 0.:
		var side := Basis(Vector3.UP, yaw).x * -signf(ln) * .55
		var from := o + Vector3.UP * eye_h
		if not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + side, 1, [get_rid()])).is_empty():
			lean = lerpf(lean, 0., 1. - exp(-dt * 16.))
	var before := step_t
	step_t += spd * dt / step_len() * PI
	if floori(step_t / PI) != floori(before / PI) and spd > .3:
		Sfx.play("step_%d" % (randi() % 6), linear_to_db(clampf(spd / 6., .12, 1.)) - 7., randf_range(.9, 1.1))
	var mv := clampf(spd / 4.1, 0., 1.35)
	wep.walk_t = step_t
	wep.move = lerpf(wep.move, mv, 1. - exp(-dt * 9.))
	wep.sprint = move_toward(wep.sprint, 1. if sprinting and spd > 2.5 else 0., dt / .28)
	wep.tilt = lerpf(wep.tilt, -(Basis(Vector3.UP, yaw).inverse() * velocity).x * .012, 1. - exp(-dt * 7.))
	wep.trigger = active and Input.is_action_pressed("fire") and carry == null
	wep.want_ads = active and Input.is_action_pressed("aim") and stance_t < .2 and vault_t < 0.
	hold_breath = wep.ads > .7 and active and Input.is_action_pressed("sprint") and stamina > 3. and winded <= 0.
	if hold_breath:
		stamina -= dt * 9.
	breath = lerpf(breath, .12 if hold_breath else 1., 1. - exp(-dt * 5.))
	var tired := 1. + 1.7 * (1. - stamina / 100.)
	wep.sway_amt = [.42, .27, .1][stance] * tired * breath * (1. + mv * 1.6)
	var fr := rig.global_position
	var bl := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(fr, fr - rig.global_basis.z * float(wep.g.len), 1, [get_rid()]))
	wep.low_block = move_toward(wep.low_block, 0. if bl.is_empty() or carry else 1., dt * 5.)
	wep.tick(dt)
	var cv := wep.cam_v * (1. - exp(-dt * 34.))
	wep.cam_v -= cv
	pitch = clampf(pitch + cv.x * .78, -1.47, 1.47)
	yaw += cv.y * .78
	cam_rec += cv * .3
	cam_rec = cam_rec.lerp(Vector2.ZERO, 1. - exp(-dt * 6.))
	wep.shake = lerpf(wep.shake, 0., 1. - exp(-dt * 13.))
	shake_t += dt * 62.
	var sk := Vector3(sin(shake_t), sin(shake_t * 1.31 + 1.), sin(shake_t * .83 + 2.) * 1.6) * wep.shake * .0032
	land_v += (-land_p * 160. - land_v * 17.) * dt
	land_p += land_v * dt
	var bobk := mv * lerpf(1., .3, wep.ads) * (1.55 if sprinting else 1.)
	var bob := Vector3(sin(step_t) * .016, -absf(cos(step_t)) * .026, 0) * bobk
	if vault_t >= 0.:
		bob += Vector3(0, -.22 * sin(minf(vault_t, 1.) * PI), 0)
	var yb := Basis(Vector3.UP, yaw)
	var h := eye_h - absf(lean) * .06 + land_p
	rig.global_transform = Transform3D(yb * Basis(Vector3.BACK, lean * .26) * Basis(Vector3.RIGHT, pitch), Vector3(o.x, smooth_y, o.z) + yb * (Vector3(-lean * .34, h, 0) + bob))
	if not Input.is_action_pressed("freelook"):
		look = look.lerp(Vector2.ZERO, 1. - exp(-dt * 12.))
	var vroll := sin(minf(maxf(vault_t, 0.), 1.) * PI) * .07
	cam.basis = Basis(Vector3.UP, look.x) * Basis(Vector3.RIGHT, look.y) * Basis.from_euler(Vector3(cam_rec.x, cam_rec.y, sin(step_t) * .006 * bobk + vroll) + sk)
	cam.position = Vector3(0, 0, wep.shake * .0045)
	cam.fov = lerpf(cam.fov, fov * lerpf(1., .93, wep.ads) * (.93 if hold_breath else 1.) * (1.03 if sprinting else 1.), 1. - exp(-dt * 10.))
	world.follow(rig.global_position)
	walk_body(dt, o, spd)

var land_p := 0.

func walk_body(dt: float, o: Vector3, spd: float) -> void:
	var lv := Basis(Vector3.UP, yaw).inverse() * Vector3(velocity.x, 0, velocity.z)
	var clip: String = ["idle", "crouch", "prone"][stance]
	if vault_t >= 0. or (not is_on_floor() and fall > 1.):
		clip = "fall" if stance == 0 else clip
	elif spd > .25:
		clip = ["sprint" if spd > 5. else ("jog" if spd > 2.6 else "walk"), "crouch_walk", "crawl"][stance]
	var want := 0.
	var dirn := 1.
	if spd > .25 and stance < 2:
		want = atan2(-lv.x, -lv.z)
		if absf(want) > 1.75:
			want = wrapf(want + PI, -PI, PI)
			dirn = -1.
		want = clampf(want, -1.05, 1.05)
	me_twist = lerp_angle(me_twist, want, 1. - exp(-dt * 9.))
	if clip != me_clip:
		me.anim.play(clip, .25 if stance < 2 and me_clip != "prone" else .55)
		me_clip = clip
	if clip in ["walk", "jog", "sprint", "crouch_walk", "crawl"]:
		me.anim.speed_scale = 1.
		me.anim.advance(dt)
		me.anim.seek(fposmod(dirn * step_t / TAU, 1.) * me.anim.current_animation_length, true)
	else:
		me.anim.advance(dt)
	var down := clampf(-pitch / 1.3, 0., 1.) if stance < 2 else 0.
	me.mod.twist = me_twist
	me.mod.bend = -.12 * down
	var b := Basis(Vector3.UP, yaw + PI + me_twist)
	var neck := me.skel.get_bone_global_pose(me.skel.find_bone("Neck")).origin
	var back := Basis(Vector3.UP, yaw) * Vector3(0, 0, .15 + .17 * down)
	var at := Vector3(rig.global_position.x, 0, rig.global_position.z) + back - b * Vector3(neck.x, 0, neck.z)
	me.global_transform = Transform3D(b, Vector3(at.x, smooth_y, at.z))
