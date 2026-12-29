class_name Person
extends Node3D

static var lib: AnimationLibrary

var skel: Skeleton3D
var mesh: MeshInstance3D
var lo: MeshInstance3D
var prop: BoneAttachment3D
var near := false
var face_t := 0.0
var blink := 2.0
var talk := 0.0
var scream := 0.0
var ap: AnimationPlayer
var ik: ArmIK
var gun: Gun
var acc := 0.0
var rag := false
var sim: PhysicalBoneSimulator3D
var bones: Array[PhysicalBone3D] = []
var skin := ""

static func make(skin_: String, animated := true) -> Person:
	var p := Person.new()
	p.skin = skin_
	var s := G.scene("res://assets/people/%s.glb" % skin_)
	p.add_child(s)
	s.rotation.y = PI
	p.skel = s.find_children("*", "Skeleton3D", true, false)[0]
	p.skel.motion_scale = p.skel.get_bone_global_rest(p.skel.find_bone("Hips")).origin.y / 0.985
	p.mesh = s.find_children("*", "MeshInstance3D", true, false)[0]
	var tex_name := "player" if skin_ == "arms" else skin_
	if not G.mats.has("p/" + tex_name):
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/person.gdshader")
		m.set_shader_parameter("tex", load("res://assets/people/%s.webp" % tex_name))
		m.set_shader_parameter("nm", load("res://assets/people/%s_n.webp" % tex_name))
		m.set_shader_parameter("nz", G.tex("gnoise.png"))
		G.mats["p/" + tex_name] = m
	p.mesh.set_surface_override_material(0, G.mats["p/" + tex_name])
	if animated:
		p.mesh.visibility_range_end = 16.0
		p.lo = MeshInstance3D.new()
		p.lo.mesh = G.mesh_of("res://assets/people/%s_lo.glb" % skin_)
		p.lo.skin = p.mesh.skin
		p.lo.visibility_range_begin = 16.0
		p.mesh.get_parent().add_child(p.lo)
		p.lo.skeleton = p.lo.get_path_to(p.skel)
		p.lo.set_surface_override_material(0, G.mats["p/" + tex_name])
		if not lib:
			_load_lib()
		p.ap = AnimationPlayer.new()
		s.add_child(p.ap)
		p.ap.root_node = p.ap.get_path_to(s) if p.is_inside_tree() else NodePath("..")
		p.ap.add_animation_library("", lib)
		p.ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	p.ik = ArmIK.new()
	p.skel.add_child(p.ik)
	p.ik.setup(p.skel)
	return p

static func _load_lib() -> void:
	var a := G.scene("res://assets/people/anims.glb")
	var src: AnimationPlayer = a.find_children("*", "AnimationPlayer", true, false)[0]
	lib = AnimationLibrary.new()
	for n in src.get_animation_list():
		var an: Animation = src.get_animation(n).duplicate()
		an.loop_mode = Animation.LOOP_NONE if n in ["jump", "punch"] else Animation.LOOP_LINEAR
		lib.add_animation(n, an)
	a.free()

func play(n: String, speed := 1.0, blend := 0.25) -> void:
	if rag:
		return
	if ap.current_animation != n:
		ap.play(n, blend)
		if lib.get_animation(n).loop_mode == Animation.LOOP_LINEAR and blend > 0:
			ap.seek(randf() * ap.current_animation_length if n not in ["run_panic", "handsup"] else 0.0)
	ap.speed_scale = speed

func tick(dt: float, dist2: float) -> void:
	hit_t -= dt
	acc += dt
	var step := 0.0 if dist2 < 400.0 else (0.033 if dist2 < 1600.0 else 0.07)
	if acc >= step:
		ap.advance(acc)
		acc = 0.0
	near = dist2 < 170.0
	if near: _face(dt)

func _face(dt: float) -> void:
	blink -= dt
	face_t += dt
	var up := skel.get_bone_global_pose(ik.ids.Head).basis
	var l := maxf(1.0 - absf(blink) / 0.09, 0.0)
	if blink < -0.09: blink = randf_range(1.8, 5.5)
	var j := scream
	if talk > 0.0: j = maxf(j, clampf(sin(face_t * 13.0) * 0.5 + sin(face_t * 21.3 + 1.0) * 0.4 + sin(face_t * 1.9) * 0.5, 0.0, 1.0) * 0.38 * talk)
	var v := Vector2(l, j)
	if v != _fv:
		_fv = v
		mesh.set_instance_shader_parameter("lid", up * Vector3(0, -0.0159, 0.002) * l)
		mesh.set_instance_shader_parameter("jaw", up * Vector3(0, -0.028, -0.008) * j)
	elif j > 0.0:
		mesh.set_instance_shader_parameter("jaw", up * Vector3(0, -0.028, -0.008) * j)
var _fv := Vector2.ZERO

func hold(kind: String) -> void:
	if prop and prop.get_meta("k") == kind: return
	if prop: prop.queue_free(); prop = null
	if kind == "": return
	prop = BoneAttachment3D.new()
	prop.set_meta("k", kind)
	prop.bone_name = "RightHand"
	var m := MeshInstance3D.new()
	m.mesh = G.held(kind)
	m.visibility_range_end = 40.0
	var b: Basis = ik.hand.Right
	if kind == "phone": m.transform = Transform3D(Basis(b.z, b.x, b.y) if b.z.cross(b.x).dot(b.y) > 0 else Basis(-b.z, b.x, b.y), b.x * 0.105 + b.y * 0.032)
	else: m.transform = Transform3D(Basis(b.x, -b.z, b.x.cross(-b.z)), b.x * 0.075 + b.y * 0.052)
	prop.add_child(m)
	skel.add_child(prop)
	ik.grip_right(kind)

func set_gun(id: String) -> void:
	if gun:
		gun.queue_free()
		gun = null
	if id != "":
		gun = Gun.make(id)
		skel.add_child(gun)
	ik.set_gun(gun)

const DEFS := [["Hips", "Spine1", 0.13, 12.0, "", "", 0, 0], ["Spine1", "Neck", 0.14, 24.0, "Hips", "cone", 17, 12], ["Head", "", 0.095, 5.0, "Spine1", "cone", 27, 24],
	["LeftArm", "LeftForeArm", 0.047, 2.3, "Spine1", "cone", 68, 34], ["LeftForeArm", "LeftHand", 0.038, 1.4, "LeftArm", "elbow", 4, 132], ["RightArm", "RightForeArm", 0.047, 2.3, "Spine1", "cone", 68, 34], ["RightForeArm", "RightHand", 0.038, 1.4, "RightArm", "elbow", 4, 132],
	["LeftUpLeg", "LeftLeg", 0.078, 8.5, "Hips", "cone", 46, 16], ["LeftLeg", "LeftFoot", 0.054, 3.6, "LeftUpLeg", "knee", 1, 128], ["RightUpLeg", "RightLeg", 0.078, 8.5, "Hips", "cone", 46, 16], ["RightLeg", "RightFoot", 0.054, 3.6, "RightUpLeg", "knee", 1, 128],
	["LeftHand", "LeftHandMiddle2", 0.03, 0.5, "LeftForeArm", "cone", 30, 12], ["RightHand", "RightHandMiddle2", 0.03, 0.5, "RightForeArm", "cone", 30, 12], ["LeftFoot", "LeftToeBase", 0.045, 1.1, "LeftLeg", "cone", 18, 8], ["RightFoot", "RightToeBase", 0.045, 1.1, "RightLeg", "cone", 18, 8]]
const RAD := {Hips = 0.15, Spine1 = 0.15, Head = 0.11, LeftArm = 0.055, RightArm = 0.055, LeftForeArm = 0.045, RightForeArm = 0.045, LeftUpLeg = 0.09, RightUpLeg = 0.09, LeftLeg = 0.065, RightLeg = 0.065, LeftHand = 0.05, RightHand = 0.05, LeftFoot = 0.06, RightFoot = 0.06}
const KIDS := {Head = ["Head"], LeftArm = ["LeftArm", "LeftForeArm", "LeftHand"], RightArm = ["RightArm", "RightForeArm", "RightHand"], LeftForeArm = ["LeftForeArm", "LeftHand"], RightForeArm = ["RightForeArm", "RightHand"], LeftUpLeg = ["LeftUpLeg", "LeftLeg", "LeftFoot"], RightUpLeg = ["RightUpLeg", "RightLeg", "RightFoot"], LeftLeg = ["LeftLeg", "LeftFoot"], RightLeg = ["RightLeg", "RightFoot"]}
var by := {}
var cut := {}
var wear := {}
var wounds := PackedVector4Array()
var own: ShaderMaterial
var tone := 0.0
var tone0 := 1.0
var writhe := 0.0
var fall := "limp"
var calm := 0.0
var topple := Vector3.FORWARD
var rest_rel := {}
var goal_rel := {}
var dead_t := 0.0
var pool := 0.0
var trail := Vector3.ZERO
var hit_t := 0.0

func bone_end(i: int, e: String) -> Vector3:
	return skel.get_bone_global_rest(skel.find_bone(e)).origin if e != "" else skel.get_bone_global_rest(i).origin + Vector3(0, 0.17, 0.02)

func bone_xf(n: String) -> Transform3D:
	if rag and by.has(n) and is_instance_valid(by[n]):
		return by[n].global_transform * by[n].body_offset.affine_inverse()
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(n))

func trace(from: Vector3, dir: Vector3) -> Dictionary:
	var best := 1e9
	var out := {}
	for d: Array in DEFS:
		var i := skel.find_bone(d[0])
		var a := skel.get_bone_global_rest(i).origin
		var xf := bone_xf(d[0])
		var p0 := xf.origin
		var p1 := xf * (bone_end(i, d[1]) - a)
		var q := Geometry3D.get_closest_points_between_segments(from, from + dir * 200.0, p0, p1)
		var k: float = q[0].distance_to(q[1]) - RAD[d[0]] * scale.x
		if k < best:
			best = k
			out = {bone = d[0], pos = q[0] - dir * RAD[d[0]] * 0.8, out = q[0] + dir * RAD[d[0]] * 0.8}
	return out

func rest_of(bone: String, p: Vector3) -> Vector3:
	return bone_xf(bone).affine_inverse() * p + skel.get_bone_global_rest(skel.find_bone(bone)).origin

func _own() -> ShaderMaterial:
	if not own:
		own = mesh.get_surface_override_material(0).duplicate()
		mesh.set_surface_override_material(0, own)
		if lo: lo.set_surface_override_material(0, own)
	return own

func wound(bone: String, p: Vector3, size: float) -> void:
	if not G.cfg.blood: return
	var r := rest_of(bone, p)
	for i in wounds.size():
		if Vector3(wounds[i].x, wounds[i].y, wounds[i].z).distance_to(r) < size * 0.5:
			wounds[i].w = minf(wounds[i].w * 1.25, 0.16)
			_own().set_shader_parameter("wounds", wounds)
			return
	if wounds.size() >= 16: wounds.remove_at(randi() % 16)
	wounds.append(Vector4(r.x, r.y, r.z, size))
	_own().set_shader_parameter("wounds", wounds)
	_own().set_shader_parameter("wn", wounds.size())

func soak(a: float) -> void:
	if not G.cfg.blood: return
	var s: float = clampf(get_meta("soak", 0.0) + a, 0, 0.75)
	set_meta("soak", s)
	_own().set_shader_parameter("soak", s)

func flinch(bone: String, dir: Vector3, power: float) -> void:
	hit_t = 0.35
	var l := skel.global_basis.orthonormalized().inverse() * dir
	ik.flinch(bone, l, power)

func ragdoll(vel: Vector3, limp := false) -> void:
	if rag:
		return
	if ik.weight > 0.01 and gun:
		ik._process_modification_with_delta(0.0)
	var pose := []
	for i in skel.get_bone_count():
		pose.append([skel.get_bone_pose_position(i), skel.get_bone_pose_rotation(i)])
	rag = true
	hold("")
	if lo: lo.queue_free(); lo = null
	mesh.visibility_range_end = 130.0
	mesh.set_instance_shader_parameter("lid", Vector3.ZERO)
	mesh.set_instance_shader_parameter("jaw", Vector3.ZERO)
	ap.stop(true)
	ik.active = false
	if gun:
		gun.queue_free()
		gun = null
	skel.reset_bone_poses()
	sim = PhysicalBoneSimulator3D.new()
	skel.add_child(sim)
	for d: Array in DEFS:
		var i := skel.find_bone(d[0])
		var a := skel.get_bone_global_rest(i).origin
		var b := bone_end(i, d[1])
		var dir := (b - a).normalized()
		var x := dir.cross(Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT).normalized()
		var pb := PhysicalBone3D.new()
		pb.bone_name = d[0]
		var off := Transform3D(Basis(x, dir, x.cross(dir)), (b - a) / 2)
		pb.body_offset = off
		pb.mass = d[3]
		pb.collision_layer = G.RAG
		pb.collision_mask = G.WORLD | G.CAR | G.PROP | G.RAG
		pb.linear_damp = 0.08
		pb.angular_damp = 2.6
		pb.friction = 0.95
		pb.bounce = 0.0
		var cs := CollisionShape3D.new()
		var cap := CapsuleShape3D.new()
		cap.radius = d[2]
		cap.height = maxf((b - a).length() + d[2] * 0.5, d[2] * 2.05)
		cs.shape = cap
		pb.add_child(cs)
		if d[5] == "cone":
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_CONE
			pb.joint_offset = off.affine_inverse() * Transform3D(Basis(dir, x, dir.cross(x)), Vector3.ZERO)
			pb.set("joint_constraints/swing_span", float(d[6]))
			pb.set("joint_constraints/twist_span", float(d[7]))
		elif d[5] != "":
			pb.joint_type = PhysicalBone3D.JOINT_TYPE_HINGE
			var ax := dir.cross(Vector3.BACK if d[5] == "elbow" else Vector3.FORWARD).normalized()
			pb.joint_offset = off.affine_inverse() * Transform3D(Basis(dir, dir.cross(ax), -ax), Vector3.ZERO)
			pb.set("joint_constraints/angular_limit_enabled", true)
			pb.set("joint_constraints/angular_limit_upper", float(d[7]))
			pb.set("joint_constraints/angular_limit_lower", float(d[6]))
		sim.add_child(pb)
		bones.append(pb)
		by[d[0]] = pb
		pb.add_to_group("rag")
		pb.set_meta("person", self)
	for d: Array in DEFS:
		if d[4] == "": continue
		by[d[0]].add_collision_exception_with(by[d[4]])
		for e: Array in DEFS:
			if e != d and e[4] == d[4]: by[d[0]].add_collision_exception_with(by[e[0]])
	for i in pose.size():
		skel.set_bone_pose_position(i, pose[i][0])
		skel.set_bone_pose_rotation(i, pose[i][1])
	for d: Array in DEFS:
		if d[4] != "":
			var pa: Transform3D = skel.get_bone_global_pose(skel.find_bone(d[4]))
			var ch: Transform3D = skel.get_bone_global_pose(skel.find_bone(d[0]))
			goal_rel[d[0]] = (pa.basis.orthonormalized().inverse() * ch.basis.orthonormalized()).get_rotation_quaternion()
	sim.active = true
	sim.physical_bones_start_simulation()
	for pb in bones:
		pb.linear_velocity = vel * randf_range(0.92, 1.05)
	fall = "limp" if limp else ["buckle", "timber", "timber", "limp"].pick_random()
	tone0 = {limp = 0.18, buckle = randf_range(0.7, 1.0), timber = randf_range(0.9, 1.3)}[fall]
	tone = tone0
	calm = 0.0
	topple = Vector3(vel.x, 0, vel.z)
	topple = (topple.normalized() * (1.0 if randf() < 0.65 else -0.8) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6))).normalized() if topple.length() > 0.2 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	writhe = 0.0 if limp or randf() < 0.7 else randf_range(1.5, 4.0)
	set_physics_process(true)

func _physics_process(dt: float) -> void:
	if not rag:
		set_physics_process(false)
		return
	dead_t += dt
	var core: PhysicalBone3D = by.Spine1
	var still := core.linear_velocity.length_squared() < 0.03 and core.angular_velocity.length_squared() < 0.1
	for n: String in ["LeftForeArm", "RightForeArm", "LeftLeg", "RightLeg"]:
		if still and is_instance_valid(by.get(n)) and by[n].linear_velocity.length_squared() > 0.05: still = false
	calm = calm + dt if still else 0.0
	var tall: float = (bone_xf("Spine1").origin + bone_xf("Spine1").basis.y.normalized() * 0.35).y - by.Hips.global_position.y
	if dead_t < 6.0 and tall > 0.22 and tone < tone0 * (0.97 if fall == "timber" else 0.6):
		calm = 0.0
		core.linear_velocity += topple * dt * (9.5 if fall == "timber" else 6.5)
		by.Hips.linear_velocity -= topple * dt * 1.2
	if calm < 0.4 or tone > 0.0 or writhe > 0.0:
		tone -= dt
		var held := clampf(tone / tone0, 0.0, 1.0)
		var moving := tone <= 0.0 and writhe > 0.0
		if moving: writhe -= dt
		for d: Array in DEFS:
			var n: String = d[0]
			if d[4] == "" or cut.has(n): continue
			var c: PhysicalBone3D = by.get(n); var p: PhysicalBone3D = by.get(d[4])
			if not is_instance_valid(c) or not is_instance_valid(p): continue
			var core_joint: bool = n in ["Spine1", "Head", "LeftUpLeg", "RightUpLeg"]
			var want: Quaternion = goal_rel[n]
			var stiff := lerpf(1.6 if core_joint else 0.7, 9.0, held)
			if moving:
				stiff = 2.6 * minf(writhe, 1.0)
				var s := sin(dead_t * (2.1 + n.length() * 0.23) + n.unicode_at(0)) * 0.5 + 0.5
				match n:
					"LeftArm", "RightArm": want = Quaternion(Vector3.RIGHT, -0.5 - 0.5 * s) * Quaternion(Vector3.BACK, (-0.6 if n == "LeftArm" else 0.6))
					"LeftForeArm": want = Quaternion(Vector3.UP, -1.7 - 0.3 * s)
					"RightForeArm": want = Quaternion(Vector3.UP, 1.7 + 0.3 * s)
					"LeftUpLeg", "RightUpLeg": want = Quaternion(Vector3.RIGHT, -0.9 * s)
					"LeftLeg", "RightLeg": want = Quaternion(Vector3.RIGHT, 1.3 * s)
					_: want = Quaternion(Vector3.RIGHT, 0.25 * s)
			elif fall == "buckle":
				if d[5] == "knee": want = Quaternion(Vector3.RIGHT, 1.7); stiff *= 0.55
				elif n.ends_with("UpLeg"): want = Quaternion(Vector3.RIGHT, -0.75); stiff *= 0.55
			elif fall == "limp":
				if d[5] == "knee": want = Quaternion(Vector3.RIGHT, 0.45)
			var pq := bone_xf(d[4]).basis.orthonormalized().get_rotation_quaternion()
			var cq := bone_xf(n).basis.orthonormalized().get_rotation_quaternion()
			var e := (pq * want * cq.inverse()).normalized()
			if e.w < 0: e = -e
			var ang := e.get_angle()
			var dw := (e.get_axis() * minf(ang * stiff, 7.0) if ang > 0.02 else Vector3.ZERO) - (c.angular_velocity - p.angular_velocity)
			dw = (dw * minf((15.0 if core_joint else 10.0) * dt, 0.6)).limit_length(3.0)
			var mt := c.mass + p.mass
			c.angular_velocity += dw * p.mass / mt
			p.angular_velocity -= dw * c.mass / mt
	if not G.cfg.blood or wounds.is_empty() and cut.is_empty(): return
	var sp := core.linear_velocity.length()
	if core.global_position.distance_to(trail) > 0.32:
		var h := G.ray(core.global_position, core.global_position + Vector3.DOWN * 0.42, G.WORLD)
		if h:
			if trail != Vector3.ZERO and trail.distance_to(core.global_position) < 2.0: G.gore.splat(h.position, h.normal, randf_range(0.45, 0.7), 1, core.linear_velocity, 0.85)
			trail = core.global_position
	if sp < 0.35 and dead_t > 1.2: pool += dt
	if pool > 0.5 and pool < 900.0:
		pool = 1000.0
		var spots := [core.global_position]
		if cut.has("Head"): spots.append(core.global_transform * Vector3(0, 0.3, 0))
		for q: Vector3 in spots:
			var h := G.ray(q, q + Vector3.DOWN * 0.8, G.WORLD)
			if h: G.gore.splat(h.position, h.normal, randf_range(1.1, 1.9), 2)

func wreck(bone: String, dmg: float, dir: Vector3, at: Vector3) -> void:
	if not rag or not G.cfg.blood: return
	wear[bone] = wear.get(bone, 0.0) + dmg
	var w: float = wear[bone]
	if bone == "Head" and w >= 60.0:
		pop_head(dir)
		return
	var site: String = {LeftHand = "LeftForeArm", RightHand = "RightForeArm", LeftFoot = "LeftLeg", RightFoot = "RightLeg"}.get(bone, bone)
	if KIDS.has(site) and site != "Head" and w >= 65.0:
		wear[bone] = 0.0
		sever(site, dir * minf(1.5 + dmg * 0.025, 6.0) + Vector3.UP * 1.2)
	elif bone in ["Hips", "Spine1"] and w >= 150.0 and not cut.has("guts" + bone):
		cut["guts" + bone] = true
		wound(bone, at, 0.16)
		G.gore.burst(at, dir * 1.5, {guts = 3, meat = 3, chunk = 6}, 2.2)
		G.gore.spray(at, dir, 34, 5.0, 0.6)
		G.play3("gib", at, -3.0, 7.0, 0.1)

func pop_head(dir: Vector3) -> void:
	if cut.has("Head") or not by.has("Head"): return
	var p: Vector3 = by.Head.global_position
	var v: Vector3 = by.Head.linear_velocity
	sever("Head", Vector3.ZERO, false)
	G.gore.burst(p, v + dir * 2.6, {skull = 5, brain = 5, chunk = 12, meat = 2}, 3.6)
	G.gore.spray(p, dir, 46, 7.0, 0.55)
	G.gore.spray(p, Vector3.UP, 22, 4.5, 0.7)
	G.gore.through(p, dir, 1.7)
	G.play3("gib", p, 2.0, 10.0, 0.1)
	soak(0.22)

func sever(bone: String, vel: Vector3, keep := true) -> void:
	if cut.has(bone) or not rag or not by.has(bone) or not is_instance_valid(by[bone]) or not G.cfg.blood: return
	var pb: PhysicalBone3D = by[bone]
	var joint: Vector3 = bone_xf(bone).origin
	var r: float = Gore.STUMP[bone]
	var axis := pb.global_basis.y.normalized()
	var par: String = ""
	for d: Array in DEFS: if d[0] == bone: par = d[4]
	var x := axis.cross(Vector3.UP if absf(axis.y) < 0.9 else Vector3.RIGHT).normalized()
	var fr := Transform3D(Basis(x, axis.cross(x), axis), joint)
	if keep:
		var rb := RigidBody3D.new()
		rb.collision_layer = G.RAG
		rb.collision_mask = G.WORLD | G.CAR | G.PROP | G.RAG
		var kg := 0.0
		rb.add_to_group("limb")
		rb.set_meta("limb", true)
		var pm := PhysicsMaterial.new(); pm.friction = 0.9; rb.physics_material_override = pm
		rb.angular_damp = 0.8
		var at: Transform3D = pb.global_transform.orthonormalized()
		for k: String in KIDS[bone]:
			if cut.has(k) or not is_instance_valid(by.get(k)): continue
			kg += by[k].mass
			var cs := CollisionShape3D.new()
			cs.shape = by[k].get_child(0).shape
			cs.transform = at.affine_inverse() * by[k].global_transform.orthonormalized()
			rb.add_child(cs)
		rb.mass = maxf(kg, 0.4)
		var s := G.scene("res://assets/people/%s.glb" % skin)
		var sk2: Skeleton3D = s.find_children("*", "Skeleton3D", true, false)[0]
		var m2: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
		m2.set_surface_override_material(0, _own())
		m2.extra_cull_margin = 2.0
		rb.add_child(s)
		G.gore.add_limb(rb)
		rb.global_transform = at
		var body_n: Node3D = skel
		while body_n.get_parent() != self: body_n = body_n.get_parent()
		s.global_transform = body_n.global_transform
		var inv := skel.global_transform.affine_inverse()
		sk2.reset_bone_poses()
		var hi := sk2.find_bone("Hips")
		sk2.set_bone_pose_position(hi, inv * joint)
		sk2.set_bone_pose_scale(hi, Vector3.ONE * 0.001)
		var todo := [skel.find_bone(bone)]
		while todo.size():
			var i: int = todo.pop_back()
			var nm := skel.get_bone_name(i)
			var pi := skel.get_bone_parent(i)
			if by.has(nm) and is_instance_valid(by[nm]):
				var gx := inv * bone_xf(nm)
				gx = Transform3D(gx.basis.orthonormalized(), gx.origin)
				var lx := sk2.get_bone_global_pose(pi).affine_inverse() * gx
				sk2.set_bone_pose_position(i, lx.origin)
				sk2.set_bone_pose_rotation(i, lx.basis.orthonormalized().get_rotation_quaternion())
				if i == skel.find_bone(bone): sk2.set_bone_pose_scale(i, Vector3.ONE * 1000.0)
			else:
				sk2.set_bone_pose_position(i, skel.get_bone_pose_position(i))
				sk2.set_bone_pose_rotation(i, skel.get_bone_pose_rotation(i))
				sk2.set_bone_pose_scale(i, skel.get_bone_pose_scale(i))
			for c in skel.get_bone_children(i): todo.append(c)
		G.gore.stump(rb, at.affine_inverse() * Transform3D(Basis(-fr.basis.x, fr.basis.y, -fr.basis.z), joint + axis * r * 0.55), r * 0.95, 1.5)
		rb.linear_velocity = pb.linear_velocity + vel
		rb.angular_velocity = Vector3(randf_range(-7, 7), randf_range(-7, 7), randf_range(-7, 7))
		G.gore.spray(joint, vel.normalized(), 24, 4.0, 0.7)
		G.gore.burst(joint, vel * 0.5, {chunk = 5, bone = 1, meat = 1}, 2.4)
		G.play3("snap", joint, 0.0, 8.0, 0.12)
		G.play3("splat", joint, -2.0, 7.0, 0.12)
	for k: String in KIDS[bone]:
		if by.has(k) and is_instance_valid(by[k]):
			bones.erase(by[k])
			by[k].remove_from_group("rag")
			by[k].queue_free()
		by.erase(k)
		cut[k] = true
	cut[bone] = true
	skel.set_bone_pose_scale(skel.find_bone(bone), Vector3.ONE * 0.001)
	if by.has(par) and is_instance_valid(by[par]):
		G.gore.stump(by[par], by[par].global_transform.affine_inverse() * Transform3D(fr.basis, joint - axis * r * 0.5), r, 7.0 if bone in ["Head", "LeftUpLeg", "RightUpLeg", "LeftArm", "RightArm"] else 4.0)
	soak(0.12)

func gib_all(from: Vector3, power: float, wait := 0) -> void:
	for i in wait: await get_tree().physics_frame
	if not G.cfg.blood or not rag: return
	var p: Vector3 = by.Spine1.global_position
	var v := ((p - from).normalized() + Vector3.UP * 0.7) * power
	var i := 0
	for b: String in ["LeftUpLeg", "RightUpLeg", "LeftArm", "RightArm", "LeftLeg", "RightLeg"]:
		if i % 2 == 1: await get_tree().physics_frame
		i += 1
		if randf() < 0.8 and not cut.has(b): sever(b, v * randf_range(0.5, 1.2) + Vector3(randf_range(-2, 2), randf_range(0, 3), randf_range(-2, 2)))
	if randf() < 0.5: pop_head(Vector3.UP)
	else: sever("Head", v * 0.8 + Vector3.UP * 2.0)
	G.gore.burst(p, v * 0.5, {guts = 5, meat = 10, chunk = 16, bone = 7}, power * 0.8)
	G.gore.spray(p, Vector3.UP, 60, 8.0, 1.0)
	G.play3("gib", p, 4.0, 14.0, 0.1)
	soak(0.5)
	for j in 5:
		var h := G.ray(p, p + Vector3(randf_range(-1, 1), -1, randf_range(-1, 1)) * 2.5, G.WORLD)
		if h: G.gore.splat(h.position, h.normal, randf_range(0.9, 2.0), j % 2, h.position - p)

func push(pos: Vector3, imp: Vector3) -> void:
	var best: PhysicalBone3D
	for b in bones:
		if not best or b.global_position.distance_squared_to(pos) < best.global_position.distance_squared_to(pos):
			best = b
	if best:
		best.apply_impulse(imp, (pos - best.global_position).limit_length(0.2))
