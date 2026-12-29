class_name Animal extends CharacterBody3D
const D := {
	"deer": {"name": "Deer", "scale": .66, "turn": 0., "hp": 95., "walk_v": .95, "run_v": 10.5, "see": 38., "mass": 95., "leg": .42,
		"idle": ["Idle", 0., 3.73, 0.], "walk": ["Walk", 4.17, 5.8, 1.05], "run": ["Run", 8.34, 8.86, 4.6],
		"parts": [["pelvis_01", "back_018", .21, 24.], ["back_018", "chest_019", .23, 26.], ["chest_019", "neck_020", .19, 18.], ["neck_020", "head_022", .1, 7.], ["head_022", "headTip_023", .1, 5.],
			["leg_front_l_038", "knee_front_l_039", .055, 3.], ["knee_front_l_039", "toe_front_l_041", .035, 1.6], ["leg_front_r_044", "knee_front_r_045", .055, 3.], ["knee_front_r_045", "toe_front_r_047", .035, 1.6],
			["leg_back__06", "knee_back_l_07", .075, 5.], ["knee_back_l_07", "toe_back_l_09", .037, 2.], ["leg_back__012", "knee_back_r_013", .075, 5.], ["knee_back_r_013", "toe_back_r_015", .037, 2.]]},
	"wolf": {"name": "Wolf", "scale": .92, "turn": 90., "hp": 60., "walk_v": 1.3, "run_v": 9.5, "see": 26., "mass": 42., "leg": .38, "tint": Color(1.45, 1.42, 1.38),
		"idle": ["04_Idle", 1., 10.67, 0.], "walk": ["02_walk", 0., 1.62, 1.35], "run": ["01_Run", 0., .666, 3.4],
		"parts": [["Becken_05", "Bauch_032", .13, 10.], ["Bauch_032", "Brust_029", .14, 12.], ["Brust_029", "Hals_013", .14, 8.], ["Hals_013", "Kopf_03", .1, 4.], ["Kopf_03", "Mauloben_021", .08, 3.],
			["Oberarm_L_024", "Unterarm_L_027", .045, 1.6], ["Unterarm_L_027", "Vorderpfote_L_026", .03, .9], ["Oberarm_R_028", "Unterarm_R_034", .045, 1.6], ["Unterarm_R_034", "Vorderpfote_R_035", .03, .9],
			["Oberschenkel_L_041", "Unterschenkel_L_040", .06, 2.4], ["Unterschenkel_L_040", "Pfote2_L_043", .032, 1.1], ["Oberschenkel_R_044", "Unterschenkel_R_045", .06, 2.4], ["Unterschenkel_R_045", "Pfote2_R_047", .032, 1.1]]},
	"fox": {"name": "Fox", "scale": .56, "turn": -90., "hp": 26., "walk_v": .8, "run_v": 8., "see": 22., "mass": 8., "leg": .3,
		"idle": ["foxx", 6., 13., 0.], "walk": ["foxx", 0., 2.33, 1.], "run": ["foxx", 2.8, 3.76, 2.6],
		"parts": [["Bip01_Pelvis_01", "Bip01_Spine1_06", .075, 2.6], ["Bip01_Spine1_06", "Bip01_Neck_07", .08, 2.4], ["Bip01_Neck_07", "Bip01_Head_022", .06, 1.], ["Bip01_Head_022", "BN_Mouth_01_023", .05, .8],
			["Bip01_L_UpperArm_09", "Bip01_L_Forearm_010", .025, .4], ["Bip01_L_Forearm_010", "Bip01_L_Finger0_012", .018, .25], ["Bip01_R_UpperArm_015", "Bip01_R_Forearm_016", .025, .4], ["Bip01_R_Forearm_016", "Bip01_R_Finger0_018", .018, .25],
			["Bip01_L_Thigh_033", "Bip01_L_Calf_034", .035, .5], ["Bip01_L_Calf_034", "Bip01_L_Toe0_037", .018, .3], ["Bip01_R_Thigh_027", "Bip01_R_Calf_028", .035, .5], ["Bip01_R_Calf_028", "Bip01_R_Toe0_031", .018, .3],
			["BN_Tail_01_02", "BN_Tail_03_04", .035, .4]]},
	"cow": {"name": "Cow", "scale": .0092, "turn": 0., "hp": 240., "tint": Color(.78, .76, .72), "walk_v": .85, "run_v": 4.6, "see": 7., "mass": 480., "leg": .3,
		"idle": ["Eat", 0., 16.4, 0.], "idle2": ["Idle_02_Chew", 0., 16., 0.], "walk": ["Walk", 0., 1.4, 1.35], "run": ["Walk", 0., 1.4, 3.],
		"parts": [["Bip01 Pelvis_01", "Bip01 Spine1_02", .36, 130.], ["Bip01 Spine1_02", "Bip01 Spine2_03", .38, 130.], ["Bip01 Spine2_03", "Bip01 Neck_04", .32, 90.], ["Bip01 Neck_04", "Bip01 Head_06", .19, 30.], ["Bip01 Head_06", "Bone08_017", .15, 22.],
			["Bip01 L UpperArm_019", "Bip01 L Forearm_020", .1, 12.], ["Bip01 L Forearm_020", "Bip01 L Finger0_022", .065, 6.], ["Bip01 R UpperArm_025", "Bip01 R Forearm_026", .1, 12.], ["Bip01 R Forearm_026", "Bip01 R Finger0_028", .065, 6.],
			["Bip01 L Thigh_030", "Bip01 L Calf_031", .14, 18.], ["Bip01 L Calf_031", "Bip01 L Toe0_034", .07, 8.], ["Bip01 R Thigh_036", "Bip01 R Calf_037", .14, 18.], ["Bip01 R Calf_037", "Bip01 R Toe0_040", .07, 8.]]},
}
static var kits := {}
var kind := "deer"
var d := {}
var world: World
var player: Player
var model: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var rb := {}
var hp := 100.
var dead := false
var dead_t := 0.
var yaw := 0.
var state := "idle"
var st_t := 0.
var goal := Vector3.ZERO
var fear := 0.
var clip := ""
var leak := 0.
var drip := 0.
var vel_was := Vector3.ZERO
var holder: Node3D
var tilt := Vector3.UP
var pooled := false
var owed := 0.
var way := Vector3.ZERO
var way_t := 0
var doe := randf() < .55

static func slice(src: Animation, a: float, b: float) -> Animation:
	var o := Animation.new()
	var n := maxi(2, roundi((b - a) * 30.))
	o.length = b - a
	o.loop_mode = Animation.LOOP_LINEAR
	for t in src.get_track_count():
		var ty := src.track_get_type(t)
		if not ty in [Animation.TYPE_POSITION_3D, Animation.TYPE_ROTATION_3D]:
			continue
		var k := o.add_track(ty)
		o.track_set_path(k, src.track_get_path(t))
		for i in n + 1:
			var x := a + (b - a) * i / n
			var w := smoothstep(.72, 1., float(i) / n)
			if ty == Animation.TYPE_POSITION_3D:
				o.position_track_insert_key(k, x - a, src.position_track_interpolate(t, x).lerp(src.position_track_interpolate(t, a), w))
			else:
				o.rotation_track_insert_key(k, x - a, src.rotation_track_interpolate(t, x).slerp(src.rotation_track_interpolate(t, a), w))
	return o

static func fur() -> ImageTexture:
	var f := FastNoiseLite.new()
	f.frequency = .12
	f.fractal_octaves = 5
	f.fractal_gain = .75
	var im := f.get_seamless_image(512, 512)
	im.convert(Image.FORMAT_RGB8)
	im.adjust_bcs(1.7, .4, 1.)
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)

static func kit(k: String) -> Array:
	if not kits.has(k):
		var ps: PackedScene = load("res://a/animals/%s.glb" % k)
		var q := ps.instantiate()
		var ap: AnimationPlayer = q.find_children("*", "AnimationPlayer", true, false)[0]
		var lib := AnimationLibrary.new()
		for c: String in ["idle", "idle2", "walk", "run"]:
			if D[k].has(c):
				var e: Array = D[k][c]
				lib.add_animation(c, slice(ap.get_animation(e[0]), e[1], e[2]))
		for m: MeshInstance3D in q.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				var mt := m.mesh.surface_get_material(s) as BaseMaterial3D
				mt.albedo_color = D[k].get("tint", Color.WHITE)
				mt.vertex_color_use_as_albedo = k == "deer"
				mt.vertex_color_is_srgb = false
				mt.roughness = .92
				if k == "deer":
					mt.albedo_texture = fur()
					mt.uv1_triplanar = true
					mt.uv1_scale = Vector3(2.6, 1.2, 1.2)
				mt.metallic = 0.
				mt.metallic_specular = .2
		q.free()
		kits[k] = [ps, lib]
	return kits[k]

func _ready() -> void:
	add_to_group("npc")
	add_to_group("animal")
	set_meta("prop", kind)
	d = D[kind]
	hp = d.hp
	collision_layer = 16
	collision_mask = 1
	floor_max_angle = deg_to_rad(55.)
	yaw = rotation.y
	rotation = Vector3.ZERO
	var c := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = float(d.leg)
	c.shape = s
	c.position.y = s.radius
	add_child(c)
	var k := kit(kind)
	holder = Node3D.new()
	holder.top_level = true
	add_child(holder)
	model = (k[0] as PackedScene).instantiate()
	holder.add_child(model)
	skel = model.find_children("*", "Skeleton3D", true, false)[0]
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null and not kind == "deer":
			m.visible = false
		if kind == "deer" and doe and m.name.contains("120"):
			m.visible = false
		m.visibility_range_end = 320.
		m.extra_cull_margin = 2.
	anim = model.find_children("*", "AnimationPlayer", true, false)[0]
	for l in anim.get_animation_library_list():
		anim.remove_animation_library(l)
	anim.add_animation_library("", k[1])
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	play("idle", 0.)
	anim.seek(randf() * 3., true)
	st_t = randf_range(1., 9.)
	ground()
	stand()
	build()

func ground() -> void:
	model.scale = Vector3.ONE * float(d.scale)
	var lo := INF
	for p: Array in d.parts:
		lo = minf(lo, (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(p[1])).origin).y - float(p[2]) * .5)
	model.position.y -= lo - holder.global_position.y
	var a := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(d.parts[0][0])).origin
	var b := skel.global_transform * skel.get_bone_global_pose(skel.find_bone(d.parts[2][0])).origin
	var f := atan2(b.x - a.x, b.z - a.z)
	model.rotation.y -= f
	var c := (skel.global_transform * skel.get_bone_global_pose(skel.find_bone(d.parts[0][0])).origin + skel.global_transform * skel.get_bone_global_pose(skel.find_bone(d.parts[2][0])).origin) * .5 - holder.global_position
	model.position -= Vector3(c.x, 0, c.z)

func stand() -> void:
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var x := tilt.cross(fw).normalized()
	holder.global_transform = Transform3D(Basis(x, tilt, x.cross(tilt)), global_position if not is_inside_tree() else get_global_transform_interpolated().origin)

func pose(n: String) -> Transform3D:
	return skel.global_transform * skel.get_bone_global_pose(skel.find_bone(n))

func build() -> void:
	for p: Array in d.parts:
		var b := RigidBody3D.new()
		b.set_meta("npc", self)
		b.set_meta("bone", p[0])
		b.set_meta("mat", "flesh")
		b.collision_layer = 8
		b.collision_mask = 0
		b.mass = p[3]
		b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
		b.freeze = true
		b.linear_damp = .1
		b.angular_damp = 2.2
		var pm := PhysicsMaterial.new()
		pm.friction = .95
		b.physics_material_override = pm
		add_child(b)
		b.top_level = true
		var r := pose(p[0])
		b.global_transform = Transform3D(r.basis.orthonormalized(), r.origin)
		var e := b.global_transform.affine_inverse() * pose(p[1]).origin
		var c := CollisionShape3D.new()
		var s := CapsuleShape3D.new()
		s.radius = p[2]
		s.height = maxf(e.length() + float(p[2]) * 1.2, float(p[2]) * 2.05)
		c.shape = s
		var y := e.normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < .8 else Vector3.UP).normalized()
		c.transform = Transform3D(Basis(x, y, x.cross(y)), e * .5)
		b.add_child(c)
		rb[p[0]] = b

func play(c: String, fade := .3) -> void:
	if clip != c:
		clip = c
		anim.play(c, fade)

func scare(t: float) -> void:
	if not dead:
		fear = maxf(fear, t * (.6 if kind == "cow" else 1.))

func _physics_process(dt: float) -> void:
	bleed(dt)
	if dead:
		dead_t += dt
		if dead_t > 2.5 and not pooled:
			pooled = true
			var b: RigidBody3D = rb[d.parts[1][0]]
			Gore.me.pool(b.global_position, .5 + float(d.mass) * .0012, 14.)
		if dead_t > 9.:
			for n: String in rb:
				(rb[n] as RigidBody3D).sleeping = true
			set_physics_process(false)
		return
	think(dt)
	velocity.y = velocity.y - 9.81 * dt if not is_on_floor() else -.5
	if state != "idle" or Vector2(velocity.x, velocity.z).length() > .02 or not is_on_floor() or Engine.get_physics_frames() % 10 == 0:
		move_and_slide()
	if is_on_floor():
		tilt = tilt.lerp(get_floor_normal().lerp(Vector3.UP, .35).normalized(), 1. - exp(-dt * 6.)).normalized()
	vel_was = velocity

func _process(dt: float) -> void:
	if dead:
		follow()
		return
	var sp := Vector2(velocity.x, velocity.z).length()
	var run := sp > float(d.walk_v) * 1.9
	if sp < .12:
		if not clip.begins_with("idle"):
			play("idle2" if d.has("idle2") and randf() < .5 else "idle")
		anim.speed_scale = 1.
	else:
		play("run" if run else "walk")
		var e: Array = d[clip]
		anim.speed_scale = sp * (float(e[2]) - float(e[1])) / float(e[3])
	stand()
	owed += dt
	if Npc.skip(self, player):
		return
	anim.advance(owed)
	owed = 0.
	for n: String in rb:
		var t := pose(n)
		(rb[n] as RigidBody3D).global_transform = Transform3D(t.basis.orthonormalized(), t.origin)

func think(dt: float) -> void:
	st_t -= dt
	fear = maxf(fear - dt, 0.)
	var pd := global_position.distance_to(player.global_position)
	var loud: float = clampf(Vector2(player.velocity.x, player.velocity.z).length() / 3.5, .45, 1.5) * [1., .65, .4][player.stance]
	if pd < float(d.see) * loud and not OS.has_environment("CALM"):
		scare(4.)
	var sp := 0.
	if fear > 0.:
		if state != "flee" or st_t <= 0.:
			state = "flee"
			st_t = randf_range(1., 2.4)
			var away := global_position - player.global_position
			away.y = 0.
			goal = global_position + away.normalized().rotated(Vector3.UP, randf_range(-.6, .6)) * 40.
		sp = d.run_v
	elif state == "wander":
		sp = d.walk_v
		if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 1.2 or st_t <= 0.:
			state = "idle"
			st_t = randf_range(4., 16.)
	else:
		state = "idle"
		if st_t <= 0.:
			state = "wander"
			st_t = 26.
			goal = global_position + Vector3(randf_range(-22, 22), 0, randf_range(-22, 22))
	goal = goal.clamp(Vector3(-235, -100, -235), Vector3(235, 100, 235))
	var to := goal - global_position
	to.y = 0.
	var dir := to.normalized() if sp > 0. else Vector3.ZERO
	if sp > 0.:
		way_t -= 1
		if way_t <= 0:
			way_t = 6
			way = Npc.steer(self, dir, 2. + sp * .55)
		dir = way
	if dir.length() > .1:
		yaw = rotate_toward(yaw, atan2(dir.x, dir.z), dt * (4.2 if fear > 0. else 1.5))
	var hv := Vector3(velocity.x, 0, velocity.z).move_toward(Vector3(sin(yaw), 0, cos(yaw)) * sp, dt * (float(d.run_v) * 1.3 if fear > 0. else 1.6))
	velocity.x = hv.x
	velocity.z = hv.z

func hit(p: Vector3, v: Vector3, cal: String, b: RigidBody3D) -> void:
	var g := Gore.me
	var dir := v.normalized()
	var pw: float = Npc.POWER.get(cal, 1.) * clampf(v.length() / 600., .5, 1.15) if not cal in ["9x19", ".45 ACP"] else 1.
	var pellet := cal.begins_with("12")
	g.burst(p, -dir, 5 if pellet else 13, 2.6, .006, 34.)
	g.mist(p, -dir, 3, 1.3, .16, .4)
	wound(b, p, .035 + .012 * pw)
	if pw > .8:
		var out := p + dir * minf(float(b.get_child(0).shape.radius) * 1.8, .5)
		g.burst(out, dir, int(8 + 16 * pw), 4. + 2.5 * pw, .008, 26.)
		g.mist(out, dir, 5, 3.4, .26 + .07 * pw, .55)
		g.spill(out, dir, int(2 + 4 * pw), 4. + 3. * pw, .24, .10 + .03 * pw)
		wound(b, out, .06 + .03 * pw)
		if pw > 1.5 and randf() < .8:
			g.chunk(out + dir * .05, dir * randf_range(2., 5.) + Vector3.UP * randf_range(.5, 2.), randf_range(.02, .045))
	Sfx.at("squish_%d" % (randi() % 3), p, -4., randf_range(.85, 1.1), 7.)
	leak += .6 * pw
	if dead:
		set_physics_process(true)
		b.apply_impulse(dir * 9. * pw, p - b.global_position)
		return
	var bn: String = b.get_meta("bone")
	var i := 0
	while d.parts[i][0] != bn:
		i += 1
	var head: bool = i == 4 or (i == 3 and kind == "fox")
	var trunk := i < 4
	hp -= float(Npc.DMG.get(cal, 25.)) * (5. if head else (2.4 if i == 3 else (1.35 if trunk else .55)))
	scare(25.)
	if hp <= 0.:
		die(b, dir * 13. * pw, p)

func wound(b: RigidBody3D, p: Vector3, r: float) -> void:
	var s: CapsuleShape3D = b.get_child(0).shape
	var o := b.to_global((b.get_child(0) as Node3D).position)
	var n := (p - o).normalized()
	var x := Decal.new()
	x.texture_albedo = Gore.me.wound_tex()
	x.size = Vector3(r * 2.6, maxf(s.radius * 1.5, .12), r * 2.6)
	x.cull_mask = 1
	x.normal_fade = .2
	b.add_child(x)
	x.global_position = p
	var y := n
	var q := y.cross(Vector3.RIGHT if absf(y.x) < .8 else Vector3.UP).normalized()
	x.global_basis = Basis(q, y, q.cross(y)) * Basis(Vector3.UP, randf() * TAU)

func bleed(dt: float) -> void:
	if leak <= 0.:
		return
	leak = maxf(leak - dt * .25, 0.)
	drip -= dt * (1. + leak)
	if drip <= 0.:
		drip = .22
		var b: RigidBody3D = rb[d.parts[1][0]]
		Gore.me.spill(b.global_position, Vector3.DOWN, 1, .6, .4, .06)
		if not dead:
			hp -= leak * .12
			if hp <= 0.:
				die(b, Vector3.ZERO, b.global_position)

func die(at: RigidBody3D, imp: Vector3, p: Vector3) -> void:
	dead = true
	remove_from_group("npc")
	remove_from_group("animal")
	collision_layer = 0
	anim.active = false
	var np: Array = d.parts
	for i in np.size():
		var b: RigidBody3D = rb[np[i][0]]
		b.collision_mask = 1
	for i in range(1, np.size()):
		var b: RigidBody3D = rb[np[i][0]]
		var spine := 5 if kind != "fox" else 4
		var par := i - 1
		var swing := 22.
		if i >= spine:
			var k := i - spine
			if k >= 8:
				par = 0
				swing = 52.
			elif k % 2 == 1:
				swing = 26.
			else:
				par = 2 if k < 4 else 0
				if kind == "fox" and k < 4:
					par = 1
				swing = 52.
		elif i >= 3:
			swing = 30.
		var a: RigidBody3D = rb[np[par][0]]
		var j := ConeTwistJoint3D.new()
		j.set_param(ConeTwistJoint3D.PARAM_SWING_SPAN, deg_to_rad(swing))
		j.set_param(ConeTwistJoint3D.PARAM_TWIST_SPAN, deg_to_rad(14.))
		add_child(j)
		j.top_level = true
		var c: CollisionShape3D = b.get_child(0)
		var ax := (b.global_basis * c.basis.y).normalized()
		var u := ax.cross(Vector3.RIGHT if absf(ax.x) < .8 else Vector3.UP).normalized()
		j.global_transform = Transform3D(Basis(ax, u, ax.cross(u)), b.global_position)
		j.node_a = j.get_path_to(a)
		j.node_b = j.get_path_to(b)
	var fall := Vector3(cos(yaw), 0, -sin(yaw)) * (1. if randf() < .5 else -1.)
	for n: String in rb:
		var b: RigidBody3D = rb[n]
		b.freeze = false
		b.linear_velocity = vel_was + fall * maxf(b.global_position.y - global_position.y, 0.) * 1.1
		b.angular_velocity = Vector3(sin(yaw), 0, cos(yaw)) * -signf(fall.dot(Vector3(cos(yaw), 0, -sin(yaw)))) * .8
	at.apply_impulse(imp, p - at.global_position)
	Sfx.at("thud", global_position, -4., .8, 8.)

func follow() -> void:
	var inv := skel.global_transform.affine_inverse()
	for p: Array in d.parts:
		var b: RigidBody3D = rb[p[0]]
		var i := skel.find_bone(p[0])
		var t := inv * b.get_global_transform_interpolated()
		var s := skel.get_bone_global_pose(i).basis.get_scale()
		skel.set_bone_global_pose(i, Transform3D(t.basis.orthonormalized().scaled_local(s), t.origin))
