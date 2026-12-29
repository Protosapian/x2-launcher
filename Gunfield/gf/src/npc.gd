class_name Npc extends CharacterBody3D
const PARTS := [["Hips", "Spine1", .135, 14.], ["Spine2", "Neck", .165, 27.], ["Head", "HeadTop_End", .105, 5.],
	["LeftArm", "LeftForeArm", .055, 2.4], ["LeftForeArm", "LeftHand", .045, 1.6], ["LeftHand", "LeftHandMiddle2", .04, .6],
	["RightArm", "RightForeArm", .055, 2.4], ["RightForeArm", "RightHand", .045, 1.6], ["RightHand", "RightHandMiddle2", .04, .6],
	["LeftUpLeg", "LeftLeg", .085, 9.], ["LeftLeg", "LeftFoot", .06, 4.2], ["LeftFoot", "LeftToe_End", .045, 1.2],
	["RightUpLeg", "RightLeg", .085, 9.], ["RightLeg", "RightFoot", .06, 4.2], ["RightFoot", "RightToe_End", .045, 1.2]]
const LINK := {"Spine2": ["Hips", 35., 22.], "Head": ["Spine2", 48., 45.],
	"LeftArm": ["Spine2", 78., 50.], "RightArm": ["Spine2", 78., 50.], "LeftForeArm": ["LeftArm", 0., 0.], "RightForeArm": ["RightArm", 0., 0.], "LeftHand": ["LeftForeArm", 40., 25.], "RightHand": ["RightForeArm", 40., 25.],
	"LeftUpLeg": ["Hips", 52., 22.], "RightUpLeg": ["Hips", 52., 22.], "LeftLeg": ["LeftUpLeg", 0., 0.], "RightLeg": ["RightUpLeg", 0., 0.], "LeftFoot": ["LeftLeg", 28., 12.], "RightFoot": ["RightLeg", 28., 12.]}
const CHAIN := [["LeftArm", "LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm", "RightHand"], ["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"], ["Head"]]
const POWER := {"9x19": 1., "5.56x45": 2.1, "7.62x39": 2.7, "12ga 00 buck": .95, "12ga": .95, ".45 ACP": 1.25, "7.62x51": 3.2, "7.62x54R": 3.4, ".338 Lapua": 4.6}
const DMG := {"9x19": 30., "5.56x45": 46., "7.62x39": 58., "12ga 00 buck": 15., "12ga": 15., ".45 ACP": 38., "7.62x51": 74., "7.62x54R": 80., ".338 Lapua": 130.}
const LOOKS := [["Soldier", "fsb", Vector3.ONE], ["SWAT", "swat", Vector3.ONE], ["Desert trooper", "fsb", Vector3(1.55, 1.25, .85)], ["Woodland trooper", "fsb", Vector3(.72, .92, .55)], ["Black ops", "swat", Vector3(.42, .42, .45)], ["Bareheaded grunt", "fsb", Vector3(1.15, 1.02, .82)]]
var look := 0
var owed := 0.
var way := Vector3.ZERO
var way_t := 0
var patrol: Array = []
var patrol_i := 0
var world: World
var player: Player
var man: Man
var rb := {}
var joints := {}
var hp := 100.
var blood := 100.
var leak := 0.
var limb_hp := [62., 62., 85., 85., 45.]
var gone := [false, false, false, false, false]
var dead := false
var clip := ""
var state := "idle"
var st_t := 2.
var goal := Vector3.ZERO
var yaw := 0.
var fear := 0.
var hurt_leg := 0.
var flinch := 0.
var drip_t := 0.
var rag_t := 0.
var still := 0.
var spurts := []
var vel_was := Vector3.ZERO
var last := {}
var helmet_on := true

func _ready() -> void:
	set_meta("prop", true)
	add_to_group("npc")
	collision_layer = 16
	collision_mask = 1 | 16
	var cs := CollisionShape3D.new()
	var sh := CapsuleShape3D.new()
	sh.radius = .26
	sh.height = 1.78
	cs.shape = sh
	cs.position.y = .89
	add_child(cs)
	floor_snap_length = .4
	man = Man.new()
	add_child(man)
	man.setup(LOOKS[look][1], LOOKS[look][2])
	man.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	man.top_level = true
	if look == 5:
		helmet_on = false
		man.helmet.visible = false
	yaw = rotation.y
	rotation = Vector3.ZERO
	man.global_transform = Transform3D(Basis(Vector3.UP, yaw), global_position)
	build()
	play("idle", 0.)
	man.anim.seek(randf() * 2., true)

func rest(n: String) -> Transform3D:
	return man.skel.get_bone_global_rest(man.skel.find_bone(n))

func build() -> void:
	var holder := Node3D.new()
	holder.top_level = true
	add_child(holder)
	for p: Array in PARTS:
		var b := RigidBody3D.new()
		b.set_meta("npc", self)
		b.set_meta("bone", p[0])
		b.set_meta("mat", "flesh")
		b.collision_layer = 8
		b.collision_mask = 0
		b.mass = p[3]
		b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		b.freeze = true
		b.linear_damp = .08
		b.angular_damp = 1.6
		b.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
		var pm := PhysicsMaterial.new()
		pm.friction = .9
		b.physics_material_override = pm
		var r := rest(p[0])
		var e := r.affine_inverse() * rest(p[1]).origin
		var c := CollisionShape3D.new()
		var s := CapsuleShape3D.new()
		s.radius = p[2]
		s.height = maxf(e.length() + p[2] * (.7 if p[0] != "Head" else .5), p[2] * 2.05)
		c.shape = s
		var y := e.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < .8 else Vector3.UP).normalized()
		c.transform = Transform3D(Basis(x, y, x.cross(y)), e * .5)
		if p[0] == "Hips":
			c.rotation = Vector3(0, 0, PI / 2)
			s.height = .36
			var belly := CollisionShape3D.new()
			var bs := CapsuleShape3D.new()
			bs.radius = .125
			bs.height = .42
			belly.shape = bs
			belly.position.y = .1
			b.add_child(belly)
		b.add_child(c)
		holder.add_child(b)
		b.global_transform = Transform3D(r.basis.orthonormalized(), r.origin)
		rb[p[0]] = b
	var mid := {"LeftArm": Basis(Vector3.BACK, .9) * Basis(Vector3.RIGHT, -.6), "RightArm": Basis(Vector3.BACK, -.9) * Basis(Vector3.RIGHT, -.6), "LeftUpLeg": Basis(Vector3.RIGHT, -.62), "RightUpLeg": Basis(Vector3.RIGHT, -.62)}
	for n: String in LINK:
		var a: RigidBody3D = rb[LINK[n][0]]
		var b: RigidBody3D = rb[n]
		var j: Joint3D
		var at := b.global_position
		var keep := b.global_transform
		if mid.has(n):
			b.global_basis = (mid[n] as Basis) * b.global_basis
		if LINK[n][1] == 0.:
			var h := HingeJoint3D.new()
			h.set_flag(HingeJoint3D.FLAG_USE_LIMIT, true)
			var leg := n.ends_with("Leg")
			h.set_param(HingeJoint3D.PARAM_LIMIT_LOWER, deg_to_rad(-140. if leg else -4.))
			h.set_param(HingeJoint3D.PARAM_LIMIT_UPPER, deg_to_rad(3. if leg else 138.))
			j = h
			holder.add_child(j)
			j.global_transform = Transform3D(Basis(Vector3.UP, PI / 2), at)
		else:
			var t := ConeTwistJoint3D.new()
			t.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(LINK[n][1]))
			t.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(LINK[n][2]))
			j = t
			holder.add_child(j)
			var ax := (b.global_basis * (rest(n).affine_inverse() * rest(end_of(n)).origin)).normalized()
			var u := ax.cross(Vector3.RIGHT if absf(ax.x) < .8 else Vector3.UP).normalized()
			j.global_transform = Transform3D(Basis(ax, u, ax.cross(u)), at)
		j.node_a = j.get_path_to(a)
		j.node_b = j.get_path_to(b)
		joints[n] = j
		b.global_transform = keep
	for n: String in ["LeftArm", "RightArm", "LeftForeArm", "RightForeArm"]:
		(rb[n] as RigidBody3D).add_collision_exception_with(rb.Hips)
		(rb[n] as RigidBody3D).add_collision_exception_with(rb.Spine2)
	(rb.LeftUpLeg as RigidBody3D).add_collision_exception_with(rb.RightUpLeg)

func end_of(n: String) -> String:
	for p: Array in PARTS:
		if p[0] == n:
			return p[1]
	return n

func play(c: String, fade := .25) -> void:
	if clip != c:
		clip = c
		man.anim.play(c, fade)

func _physics_process(dt: float) -> void:
	man.soak(dt)
	bleed(dt)
	if dead:
		ragdoll(dt)
		return
	think(dt)
	velocity.y = velocity.y - 9.81 * dt if not is_on_floor() else -.5
	move_and_slide()
	vel_was = velocity

func _process(dt: float) -> void:
	if dead:
		man.anim.advance(0.)
		return
	man.global_transform = Transform3D(Basis(Vector3.UP, yaw), get_global_transform_interpolated().origin)
	flinch = maxf(flinch - dt, 0.)
	var sp := Vector2(velocity.x, velocity.z).length()
	if flinch <= 0. and state != "down":
		if sp < .15:
			play("hurt_idle" if hp < 45. or hurt_leg > 0. else "idle")
		elif hurt_leg > 0. or hp < 40.:
			play("stagger")
		else:
			play("sprint" if sp > 4.6 else ("jog" if sp > 2.2 else "walk"))
	man.anim.speed_scale = {"walk": sp / 1.25, "jog": sp / 3.6, "sprint": sp / 5.6, "stagger": sp / .8}.get(clip, 1.)
	owed += dt
	if skip(self, player):
		return
	man.anim.advance(owed)
	owed = 0.
	for n: String in rb:
		var b: RigidBody3D = rb[n]
		if is_instance_valid(b):
			var t := man.bone(n)
			b.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)

func think(dt: float) -> void:
	st_t -= dt
	fear = maxf(fear - dt, 0.)
	hurt_leg = maxf(hurt_leg - dt * .2, 0.)
	var to := Vector3.ZERO
	var sp := 0.
	if fear > 0.:
		if st_t <= 0. or state != "flee":
			state = "flee"
			st_t = randf_range(1.2, 2.8)
			var away := global_position - player.global_position
			away.y = 0.
			goal = global_position + away.normalized().rotated(Vector3.UP, randf_range(-.8, .8)) * 25.
		to = goal - global_position
		sp = 5.4 * randf_range(.97, 1.)
	elif state == "wander":
		to = goal - global_position
		sp = 1.35
		if Vector2(to.x, to.z).length() < .8 or st_t <= 0.:
			state = "idle"
			st_t = randf_range(2., 7.)
	else:
		if state == "flee":
			state = "idle"
			st_t = randf_range(3., 6.)
		if st_t <= 0.:
			state = "wander"
			st_t = 14.
			goal = global_position + Vector3(randf_range(-12, 12), 0, randf_range(-12, 12))
			if not patrol.is_empty():
				var g: Vector2 = patrol[patrol_i]
				if Vector2(global_position.x, global_position.z).distance_to(g) < 5.:
					patrol_i = (patrol_i + 1) % patrol.size()
					g = patrol[patrol_i]
				goal = Vector3(g.x, 0, g.y) + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
				st_t = 60.
	if hurt_leg > 0. or hp < 40.:
		sp = minf(sp, .8)
	if flinch > 0.:
		sp *= .15
	goal = goal.clamp(Vector3(-240, -100, -240), Vector3(240, 100, 240))
	to.y = 0.
	var d := to.normalized() if sp > 0. else Vector3.ZERO
	if sp > 0.:
		way_t -= 1
		if way_t <= 0:
			way_t = 6
			way = steer(self, d, 1.6 + sp * .5)
		d = way
	if is_on_wall() and sp > 0.:
		d = (d + get_wall_normal() * .8).normalized()
		if randf() < dt:
			goal = global_position + d.rotated(Vector3.UP, randf_range(-1.2, 1.2)) * 15.
	if d.length() > .1:
		yaw = lerp_angle(yaw, atan2(d.x, d.z), 1. - exp(-dt * (7. if fear > 0. else 3.5)))
	var hv := Vector3(velocity.x, 0, velocity.z).move_toward(Basis(Vector3.UP, yaw).z * sp, dt * (9. if fear > 0. else 3.5))
	velocity.x = hv.x
	velocity.z = hv.z

static func skip(b: Node3D, p: Node3D) -> bool:
	var q := b.global_position.distance_squared_to(p.global_position)
	var n := 1 if q < 2000. else (3 if q < 12000. else 6)
	return Engine.get_process_frames() % n != b.get_instance_id() / 64 % n

static func steer(b: CharacterBody3D, d: Vector3, reach: float) -> Vector3:
	var sp := b.get_world_3d().direct_space_state
	var o := b.global_position + Vector3.UP * .75
	var best := d
	for a: float in [0., .45, -.45, .9, -.9, 1.5, -1.5]:
		var t := d.rotated(Vector3.UP, a)
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + t * reach, 1))
		if h.is_empty() or (h.normal as Vector3).y > .6:
			return t
		if a == 0.:
			best = (h.normal as Vector3).slide(Vector3.UP).normalized()
	return best

func scare(t: float) -> void:
	if not dead:
		fear = maxf(fear, t)

func region(bn: String) -> int:
	for c in 5:
		if bn in CHAIN[c]:
			return c
	return -1

func hit(p: Vector3, v: Vector3, cal: String, b: RigidBody3D) -> void:
	var g := Gore.me
	var bn: String = b.get_meta("bone")
	var dir := v.normalized()
	var pw: float = POWER.get(cal, 1.) * clampf(v.length() / 600., .5, 1.15) if not cal in ["9x19", ".45 ACP"] else 1.
	var reg := region(bn)
	var bi := man.skel.find_bone(bn)
	var tb := man.to_bind(bi)
	var from := tb * (p - dir * .14)
	var bd := (tb.basis * dir).normalized()
	var tm := man.trimesh()
	var en := tm.intersect_ray(from, bd)
	var ex := tm.intersect_ray(from + bd * .75, -bd)
	var ep: Vector3 = en.position if not en.is_empty() else tb * p
	var back := tb.affine_inverse()
	var wp := back * ep
	var inside: float = (ex.position as Vector3).distance_to(ep) if not ex.is_empty() else .15
	var pellet := cal.begins_with("12")
	var close := p.distance_to(player.global_position) < 14.
	man.add_wound(ep, .0075 + .003 * pw, .05 + .05 * pw, 0)
	g.burst(wp, -dir, 5 if pellet else 12, 2.6, .006, 34.)
	if not pellet or randf() < .4:
		g.mist(wp, -dir, 3, 1.3, .16, .4)
	if not ex.is_empty() and inside < .5 and (pw > .8):
		var xp := back * (ex.position as Vector3)
		var rifle := pw > 1.5
		man.add_wound(ex.position, .013 + .006 * pw if rifle else .013, .09 + .06 * pw, 1 if rifle else 0)
		g.burst(xp, dir, int(8 + 16 * pw), 4. + 2.5 * pw, .008, 26.)
		g.mist(xp, dir, 5, 3.4, .26 + .07 * pw, .55)
		g.spill(xp, dir, int(2 + 4 * pw), 4. + 3. * pw, .24, .10 + .03 * pw)
		if rifle and randf() < .7:
			g.chunk(xp + dir * .05, dir * randf_range(2., 5.) + Vector3.UP * randf_range(.5, 2.), randf_range(.02, .04))
	Sfx.at("squish_%d" % (randi() % 3), p, -4., randf_range(.85, 1.1), 7.)
	leak += .5 * pw
	var dm: float = DMG.get(cal, 25.)
	if dead:
		b.apply_impulse(dir * 7. * pw, p - b.global_position)
	last = {"bone": bn, "imp": dir * 11. * pw, "at": p}
	if reg == 4:
		limb_hp[4] -= dm * (1. if pellet else 1.05)
		if helmet_on and randf() < .5 * pw:
			drop_helmet(dir * 2.6 * pw)
		if not gone[4]:
			if limb_hp[4] <= 0. and (pw > 1.5 or (pellet and close)):
				if pellet or (cal.begins_with("7.62") and randf() < .5):
					pop_head(dir)
				else:
					open_head(ep, ex.get("position", ep + bd * .12), wp, dir)
			elif limb_hp[4] < 0. and pw > 1.5:
				pop_head(dir)
		hp = 0.
	elif reg >= 0:
		limb_hp[reg] -= dm * (1. if pw > 1.5 or pellet else .55)
		hp -= dm * .42
		if reg >= 2:
			hurt_leg = 4.
		if limb_hp[reg] <= 0. and not gone[reg] and (pw > 1.5 or pellet):
			sever(reg, reach(reg, bn, p), dir * 2.2 * pw)
	else:
		hp -= dm * (.8 if bn == "Hips" else 1.15)
	if not dead:
		if hp <= 0. or gone[2] or gone[3]:
			die()
		else:
			flinch = .32
			play("hit_head" if bn == "Head" else "hit_chest", .06)
			man.anim.seek(0., true)
			clip = ""
			scare(14.)
			Sfx.at("pain_%d" % (randi() % 5), p, -2., randf_range(.92, 1.06), 9.)

func reach(c: int, bn: String, p: Vector3) -> float:
	var t := 0.
	for n: String in CHAIN[c]:
		var l := rest(n).origin.distance_to(rest(end_of(n)).origin)
		if n == bn:
			var tr := man.bone(n)
			var ax := (man.bone(end_of(n)).origin - tr.origin).normalized()
			return clampf(t + clampf((p - tr.origin).dot(ax), 0., l), .07, .62 if c > 1 else .42)
		t += l
	return .1

func sever(c: int, t: float, push: Vector3) -> void:
	gone[c] = true
	man.open_up()
	var g := Gore.me
	var acc := 0.
	var host := ""
	var ht := 0.
	var lost := []
	for n: String in CHAIN[c]:
		var l := rest(n).origin.distance_to(rest(end_of(n)).origin)
		if t >= acc and t < acc + l:
			host = n
			ht = t - acc
		elif acc >= t:
			lost.append(n)
		acc += l
	if host == "":
		host = CHAIN[c][-1]
	var hb := man.bone(host)
	var ax := (man.bone(end_of(host)).origin - hb.origin).normalized()
	var at := hb.origin + ax * ht
	var gib := RigidBody3D.new()
	gib.collision_layer = 4
	gib.collision_mask = 1
	gib.mass = 4. if c < 2 else 9.
	gib.angular_damp = 1.2
	var last_n: String = lost[-1] if not lost.is_empty() else host
	var tip := man.bone(end_of(last_n)).origin
	add_child(gib)
	gib.top_level = true
	gib.global_transform = Transform3D(Basis(), (at + tip) * .5)
	var m2 := Man.new()
	gib.add_child(m2)
	m2.setup(man.id, man.tone)
	m2.helmet.visible = false
	m2.wounds = man.wounds.duplicate()
	m2.winfo = man.winfo.duplicate()
	m2.cuts = PackedFloat32Array([10., 10., 10., 10., 10.])
	m2.cuts[c] = t
	m2.open_up()
	m2.push()
	for m: ShaderMaterial in m2.mats + [m2.meat]:
		m.set_shader_parameter("keep", c)
	for i in man.skel.get_bone_count():
		m2.mod.pose.append(posed(i))
	m2.global_transform = man.skel.global_transform
	m2.anim.queue_free()
	var pts: Array[Vector3] = [at]
	for n: String in lost:
		pts.append(man.bone(n).origin)
	pts.append(tip)
	for i in pts.size() - 1:
		var e := pts[i + 1] - pts[i]
		if e.length() < .03:
			continue
		var sc := CollisionShape3D.new()
		var s := CapsuleShape3D.new()
		s.radius = .045 if c < 2 else .06
		s.height = maxf(e.length(), s.radius * 2.05)
		sc.shape = s
		gib.add_child(sc)
		var y := e.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < .8 else Vector3.UP).normalized()
		sc.global_transform = Transform3D(Basis(x, y, x.cross(y)), (pts[i] + pts[i + 1]) * .5)
	gib.linear_velocity = push + vel_was + Vector3.UP * randf_range(1.2, 2.6)
	gib.angular_velocity = Vector3(randfn(0, 6), randfn(0, 6), randfn(0, 6))
	stump(m2.skel, host, ax, at, c, -1.)
	for n: String in lost:
		if joints.has(n):
			joints[n].queue_free()
			joints.erase(n)
		rb[n].queue_free()
		rb.erase(n)
	man.cuts[c] = t
	man.push()
	rebuild_mod()
	var s2 := stump(man.skel, host, ax, at, c, 1.)
	spurts.append([s2, 7.])
	leak += 9.
	g.burst(at, (push.normalized() + Vector3.UP * .4).normalized(), 60, 6., .010, 55.)
	g.mist(at, Vector3.UP, 7, 2.2, .34, .6)
	g.spill(at, push.normalized(), 12, 5., .6, .13)
	for i in 5:
		g.chunk(at, push * randf_range(.3, 1.2) + Vector3(randfn(0, 1.2), randf_range(.8, 3.), randfn(0, 1.2)), randf_range(.025, .055))
	Sfx.at("rip", at, 0., randf_range(.9, 1.1), 9.)

func posed(i: int) -> Transform3D:
	var gl := man.skel.get_bone_global_pose(i)
	var p := man.skel.get_bone_parent(i)
	for r: Array in man.mod.rag:
		if r[0] == i and is_instance_valid(r[1]):
			gl = man.skel.global_transform.affine_inverse() * (r[1] as Node3D).global_transform
	if p < 0:
		return gl
	return man.skel.get_bone_global_pose(p).affine_inverse() * gl

func stump(sk: Skeleton3D, bn: String, ax: Vector3, at: Vector3, c: int, sg: float) -> Node3D:
	var ba := BoneAttachment3D.new()
	sk.add_child(ba)
	ba.bone_name = bn
	var m := MeshInstance3D.new()
	m.mesh = cap(.052 if c < 2 else (.082 if c < 4 else .058), randi())
	m.material_override = Gore.me.stump_mat
	ba.add_child(m)
	var y := ax * sg
	var x := y.cross(Vector3.RIGHT if absf(y.x) < .8 else Vector3.UP).normalized()
	var b := man.bone(bn)
	m.transform = b.affine_inverse() * Transform3D(Basis(x, y, x.cross(y)), at - ax * .012 * sg)
	return m

static func cap(r: float, sd: int) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = sd
	n.frequency = .9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 9
	var seg := 26
	for i in rings + 1:
		for k in seg:
			var a := TAU * k / seg
			var f := float(i) / rings
			var v := Vector3(cos(a), 0, sin(a)) * f * r
			var nz := n.get_noise_3d(v.x * 60., v.z * 60., 0.)
			var y := nz * r * .32 + (1. - f) * r * .18
			var bone_k := 1. if f < .26 else 0.
			if f < .26:
				y += r * (.34 if f > .1 else .1) + absf(nz) * r * .4
			if f > .92:
				y -= r * .35
			var fl := n.get_noise_2d(cos(a) * 3. + 20., sin(a) * 3.) * .5
			st.set_color(Color(1. if f < .1 else clampf(-nz * 1.4, 0, .7) * (1. - bone_k), clampf(smoothstep(.76, .9, f) + fl, 0, 1) * (1. - bone_k), bone_k if f > .1 else 0.))
			st.set_uv(Vector2(v.x, v.z) * 9.)
			st.add_vertex(v * (1. + fl * .12) + Vector3(0, y, 0))
	for i in rings:
		for k in seg:
			var a := i * seg + k
			var b := i * seg + (k + 1) % seg
			for q: int in [a, a + seg, b, b, a + seg, b + seg]:
				st.add_index(q)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

func open_head(ep: Vector3, xp: Vector3, wp: Vector3, dir: Vector3) -> void:
	var g := Gore.me
	var c := man.skel.get_bone_global_rest(man.skel.find_bone("Head")).origin + Vector3(0, .1, .01)
	var out := (xp - ep).normalized()
	man.add_wound(c + (out + Vector3.UP * 1.9).normalized() * .1, .092, .2, 2)
	brains()
	var o := wp + dir * .16
	g.burst(o, dir, 90, 9., .010, 34.)
	g.mist(o, dir, 9, 4.2, .42, .7)
	g.spill(o, (dir + Vector3.UP * .2).normalized(), 20, 8., .35, .14)
	for i in 7:
		g.chunk(o, dir * randf_range(2., 6.) + Vector3(randfn(0, 1.), randf_range(.5, 3.), randfn(0, 1.)), randf_range(.018, .042))
	Sfx.at("rip", wp, 2., 1.15, 10.)
	drop_helmet(dir * 5.)

func brains() -> void:
	var ba := BoneAttachment3D.new()
	man.skel.add_child(ba)
	ba.bone_name = "Head"
	var m := MeshInstance3D.new()
	m.mesh = Gore.me.chunk_mesh[1]
	m.material_override = Gore.me.chunk_mat
	ba.add_child(m)
	var r := rest("Head")
	m.transform = r.affine_inverse() * Transform3D(Basis.from_scale(Vector3(.085, .11, .12)), r.origin + Vector3(0, .085, .01))

func pop_head(dir: Vector3) -> void:
	gone[4] = true
	drop_helmet(dir * 4. + Vector3.UP * 3.)
	man.open_up()
	man.cuts[4] = .085
	man.push()
	var g := Gore.me
	var h := man.bone("Head")
	var ax := (man.bone("HeadTop_End").origin - h.origin).normalized()
	var at := h.origin - ax * .01
	var s := stump(man.skel, "Neck", (h.origin - man.bone("Neck").origin).normalized(), at, 4, 1.)
	spurts.append([s, 8.])
	leak += 12.
	g.burst(h.origin + ax * .1, (Vector3.UP + dir).normalized(), 130, 8., .010, 70.)
	g.mist(h.origin + ax * .1, Vector3.UP, 12, 3., .5, .75)
	g.spill(h.origin + ax * .1, (dir + Vector3.UP * .4).normalized(), 30, 8., .7, .15)
	for i in 12:
		g.chunk(h.origin + ax * .08, dir * randf_range(.5, 5.) + Vector3(randfn(0, 1.8), randf_range(1., 5.), randfn(0, 1.8)), randf_range(.022, .06))
	Sfx.at("rip", at, 3., .85, 12.)

func drop_helmet(v: Vector3) -> void:
	if not helmet_on:
		return
	helmet_on = false
	var t := man.bone("Head")
	var r := RigidBody3D.new()
	r.collision_layer = 4
	r.collision_mask = 1
	r.mass = 1.4
	add_child(r)
	r.top_level = true
	var rr := rest("Head")
	var c := rr.affine_inverse() * (rr.origin + Vector3(0, .1, .02))
	r.global_transform = Transform3D(t.basis.orthonormalized(), t * c)
	var m := MeshInstance3D.new()
	m.mesh = man.helmet.mesh
	for i in m.mesh.get_surface_count():
		m.set_surface_override_material(i, m.mesh.surface_get_material(i))
	r.add_child(m)
	m.transform = Transform3D(Basis(), -c) * rr.affine_inverse()
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = .125
	cs.shape = s
	r.add_child(cs)
	r.linear_velocity = v + Vector3.UP * 1.6
	r.angular_velocity = Vector3(randfn(0, 9), randfn(0, 9), randfn(0, 9))
	r.angular_damp = 1.5
	man.helmet.visible = false

func rebuild_mod() -> void:
	if dead:
		man.mod.rag = []
		for p: Array in PARTS:
			if rb.has(p[0]):
				man.mod.rag.append([man.skel.find_bone(p[0]), rb[p[0]]])

func die() -> void:
	if dead:
		return
	dead = true
	rag_t = 0.
	collision_layer = 0
	collision_mask = 0
	Sfx.at("die_%d" % (randi() % 5), global_position + Vector3.UP * 1.5, -1. if not gone[4] else -60., 1., 9.)
	for n: String in rb:
		var b: RigidBody3D = rb[n]
		var t := man.bone(n)
		b.global_transform = Transform3D(t.basis.orthonormalized(), t.origin)
		b.collision_mask = 1 | 8
		b.freeze = false
		b.linear_velocity = Vector3(vel_was.x, 0, vel_was.z) * .9
		b.reset_physics_interpolation()
	rebuild_mod()
	man.anim.pause()
	if not last.is_empty() and rb.has(last.bone):
		var b: RigidBody3D = rb[last.bone]
		b.apply_impulse((last.imp as Vector3) * 1.3, (last.at as Vector3) - b.global_position)

func ragdoll(dt: float) -> void:
	rag_t += dt
	var tone := clampf(1. - rag_t / .55, 0., 1.)
	var mv := 0.
	for n: String in LINK:
		if not rb.has(n) or not rb.has(LINK[n][0]):
			continue
		var b: RigidBody3D = rb[n]
		var a: RigidBody3D = rb[LINK[n][0]]
		if b.sleeping and a.sleeping:
			continue
		var w := b.angular_velocity - a.angular_velocity
		var k := clampf((.045 + .10 * tone) * b.mass / 4. * (1. if b.mass < 6. else .8), .0, .6)
		b.apply_torque_impulse(-w * k * dt * 12.)
		a.apply_torque_impulse(w * k * dt * 12.)
		mv = maxf(mv, b.linear_velocity.length())
	if rag_t > 1. and mv < .12 and still >= 0.:
		still += dt
		if still > .5:
			still = -1.
			var c: Vector3 = (rb.Spine2 as Node3D).global_position
			Gore.me.pool(c, clampf(.7 + leak * .06, .7, 1.9), 22.)
			if gone[4]:
				Gore.me.pool(man.bone("Neck").origin, 1.1, 16.)

func bleed(dt: float) -> void:
	leak = minf(leak, 22.)
	for s: Array in spurts.duplicate():
		s[1] -= dt
		if s[1] <= 0. or not is_instance_valid(s[0]):
			spurts.erase(s)
			continue
		var beat := maxf(sin(s[1] * 9.5), 0.)
		if beat > .55 and randf() < dt * 26.:
			var m: Node3D = s[0]
			var d := m.global_basis.y.normalized()
			var k: float = clampf(s[1] / 7., .15, 1.)
			Gore.me.burst(m.global_position + d * .03, d, 9, 3.4 * k, .008, 9., .8)
			Gore.me.spill(m.global_position + d * .04, d, 1, 3.4 * k, .1, .09)
	if leak <= 0. or (dead and rag_t > 9.):
		return
	if not dead:
		hp -= leak * dt * .55
		if hp <= 0.:
			die()
	drip_t -= dt
	if drip_t <= 0.:
		drip_t = clampf(1.1 / (leak + .6), .09, .8)
		var from: Vector3 = man.bone(last.bone).origin if not last.is_empty() else global_position + Vector3.UP
		Gore.me.spill(from, Vector3.DOWN, 1, .6, .5, .05 + .003 * leak)
