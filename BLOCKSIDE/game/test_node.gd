extends Node
var f := 0
var step := 0
var args := OS.get_cmdline_user_args()
func shot(n: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("/tmp/shot_%s.jpg" % n, 0.85)
	# needs --fixed-fps
	RenderingServer.render_loop_enabled = OS.get_environment("FF") == ""
func wait(n: int) -> void:
	for i in n: await get_tree().process_frame
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	while G.main.loading: await wait(1)
	print("loaded ", Time.get_ticks_msec())
	RenderingServer.render_loop_enabled = OS.get_environment("FF") == ""
	await wait(6)
	var s: String = args[0] if args.size() else "tour"
	await call(s)
	get_tree().quit()
func tour() -> void:
	var p: Player = G.player
	p.set_process(false); p.arms.visible = false
	var i := 0
	for v in [[Vector3(-4, 1.7, 14), Vector3(3, 6, -40)], [Vector3(120, 60, 190), Vector3(0, 15, 0)], [Vector3(-250, 3, 253), Vector3(-280, 3, 200)], [Vector3(-42, 1.8, 130), Vector3(-42, 8, 0)]]:
		p.cam.look_at_from_position(v[0], v[1])
		await wait(8)
		await shot("tour%d" % i); i += 1

func _gunset(p: Player, id: String) -> void:
	if not p.guns.has(id): p.give(id)
	else: p.equip_gun(id)
func guns() -> void:
	var p: Player = G.player
	G.world.peds = 0; G.world.cars = 0
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	p.global_position = Vector3(-30, 0.1, 25); p.yaw = -1.2; p.pitch = 0.02
	for id in args[1].split(","):
		_gunset(p, id)
		p.equip = 0
		await wait(4)
		p.equip = 0
		await wait(3)
		await shot("g_" + id)
		Input.action_press("aim"); p.ads = 1.0
		await wait(4)
		p.ads = 1.0
		await shot("a_" + id)
		Input.action_release("aim"); p.ads = 0
func tpv() -> void:
	var p: Player = G.player
	G.world.peds = 0; G.world.cars = 0
	p.global_position = Vector3(-30, 0.1, 25); p.yaw = 0.4
	p.tp = true
	var i := 0
	for id in ["pistol", "ar", "minigun", "rpg"]:
		_gunset(p, id)
		await wait(12)
		p.set_process(false)
		p.body.visible = true; p.body.gun.visible = true; p.body.mesh.cast_shadow = 1
		var f := Basis(Vector3.UP, p.yaw + [0.9, 0.9, 1.0, 1.0][i])
		p.cam.look_at_from_position(p.global_position + Vector3.UP * 1.5 + f * Vector3(0, 0.1, -2.1), p.global_position + Vector3.UP * 1.1)
		await wait(3)
		await shot("tp%d" % i)
		p.set_process(true); i += 1
func menus() -> void:
	G.ui.toggle_menu()
	for t in ["Weapons", "World"]:
		G.ui.show_tab(t); await wait(4); await shot("m_" + t)
	G.ui.close_all(); G.ui.open_title(); await wait(5); await shot("m_title")
	G.ui.from_title = true; G.ui.open_settings(); await wait(3); await shot("m_settings")

func at(a: Vector3, b: Vector3) -> void:
	G.player.set_process(false); G.player.arms.visible = false
	G.player.cam.look_at_from_position(a, b)
func fight() -> void:
	var p: Player = G.player
	G.world.peds = 0; G.world.cars = 0; G.world.god = true
	p.global_position = Vector3(-42, 0.1, 60)
	for i in 3:
		G.spawn("npc", "gang", Vector3(-45 + i * 2, 0.1, 40), 0)
		G.spawn("npc", "cop", Vector3(-45 + i * 2, 0.1, 28), 0)
	at(Vector3(-37.5, 1.8, 37), Vector3(-44, 1.0, 36))
	await wait(25); await shot("f0")
	await wait(30); await shot("f1")
	var b := G.spawn("prop", "barrel", Vector3(-44, 0.1, 34), 0)
	await wait(4)
	b.damage(100, b.global_position, Vector3.ZERO, p)
	await wait(5); await shot("f2")
	await wait(25); await shot("f3")
	print("npcs ", G.npcs.size(), " corpses ", G.main.corpses.size())
	for c in G.main.corpses: print("  hips ", c.person.bones[0].global_position, " head ", c.person.bones[2].global_position)
func drive() -> void:
	var p: Player = G.player
	G.world.peds = 0; G.world.cars = 0; G.world.police = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for c in G.cars: if c.ai: c.queue_free()
	var c: Car = G.spawn("car", args[1], Vector3(-39.9, 0.1, 120), 0)
	await wait(12)
	print("rest y ", c.global_position.y, " up ", c.global_basis.y.y)
	p.global_position = c.global_position + Vector3(2, 0, 0)
	p.enter_car(c)
	Input.action_press("fwd")
	for i in 6:
		await wait(14)
		print("t", i, " v=", snappedf(c.speed, 0.1), " pos=", c.global_position.snappedf(0.1), " up=", snappedf(c.global_basis.y.y, 0.01))
		if i == 2: await shot("d0_" + args[1])
	Input.action_press("left")
	for i in 3:
		await wait(10)
		print("turn", i, " v=", snappedf(c.speed, 0.1), " yaw=", snappedf(c.global_rotation.y, 0.01), " up=", snappedf(c.global_basis.y.y, 0.01))
	await shot("d1_" + args[1])
	Input.action_release("fwd"); Input.action_release("left"); Input.action_press("back")
	await wait(30)
	print("brake v=", c.speed)
	p.exit_car()
	await wait(3); print("player ", p.global_position)
func street() -> void:
	G.city.tod = float(args[1]); G.world.freeze_time = true
	if args.size() > 2: G.world.weather = int(args[2])
	G.city.update_sky()
	await wait(20)
	var i := 0
	for v in [[Vector3(-34, 1.9, 60), Vector3(-42, 3, 0)], [Vector3(-52, 1.8, 134), Vector3(-30, 2, 80)]]:
		G.player.global_position = v[0]
		at(v[0], v[1]); await wait(30)
		await shot("s%s_%d" % [args[1], i]); i += 1
	print("npc ", G.npcs.size(), " cars ", G.cars.size(), " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " prims ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " phys ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, "ms proc ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
func draws() -> float:
	await wait(3)
	await RenderingServer.frame_post_draw
	return Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
func perf() -> void:
	G.player.global_position = Vector3(-52, 1.8, 134)
	at(Vector3(-52, 1.8, 134), Vector3(-30, 2, 80)); await wait(8)
	print("all ", await draws())
	G.city.sun.shadow_enabled = false
	print("no shadow ", await draws())
	for g in [["cars", G.cars], ["npcs", G.npcs]]:
		for c in g[1]: c.visible = false
		print("no ", g[0], " ", await draws())
	var mm := []; var other := []
	for c in G.city.get_children():
		if c is MultiMeshInstance3D: mm.append(c)
		elif c is MeshInstance3D: other.append(c)
	for c in mm: c.visible = false
	print("no props(", mm.size(), ") ", await draws())
	for c in other: c.visible = false
	print("no meshes(", other.size(), ") ", await draws())
	for c in G.city.get_children(): if c is Node3D: c.visible = false
	print("no city ", await draws())
	print("nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT), " vram ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1e6)

func lamps() -> void:
	G.world.peds = 8; G.world.cars = 20
	G.city.tod = 22.0; G.world.freeze_time = true; G.city.update_sky()
	G.wanted = 1
	var c := G.city.block_c(Vector2i(3, 4)); var e := City.PITCH / 2 - City.ROAD
	at(c + Vector3(-28, 2.5, e + 6), c + Vector3(12, 0, e + 2)); G.player.global_position = c + Vector3(-28, 0, e + 6)
	G.spawn("car", "police", c + Vector3(-18, 0.2, e + 5), 1.0); G.spawn("car", "sports", c + Vector3(-21, 0.2, e + 1), 2.2); G.spawn("car", "taxi", c + Vector3(-12, 0.2, e + 2), 1.6)
	await wait(12)
	print("pools ", G.city.pools.size(), " vis ", G.city.pools[0].visible, " range ", G.city.pools[0].visibility_range_end, " n ", G.city.night, " pos ", G.city.pools[0].multimesh.get_instance_transform(0).origin, " aabb ", G.city.pools[0].get_aabb())
	await shot("l0")
	G.city.tod = 11.0; G.city.update_sky(); await wait(5); await shot("l1")
func soak() -> void:
	Engine.time_scale = 1.0
	var p: Player = G.player
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	G.set_meta("bot", true)
	G.world.god = int(args[1]) % 2 == 0; G.world.inf = true
	var seed_ := int(args[1]); seed(seed_)
	var acts := ["fwd", "back", "left", "right", "fire", "aim", "sprint", "jump", "crouch"]
	var t0 := Time.get_ticks_msec(); var k := 0
	var far := 0.0
	while Time.get_ticks_msec() - t0 < 42000:
		far = maxf(far, p.global_position.length())
		if DisplayServer.get_name() == "headless": Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		k += 1
		for a in acts:
			if randf() < 0.12:
				if Input.is_action_pressed(a): Input.action_release(a)
				else: Input.action_press(a)
		p.yaw += randf_range(-0.2, 0.2); p.pitch = randf_range(-0.3, 0.2)
		if k % 9 == 0:
			var o := randi() % 12
			var q := p.global_position + Vector3(randf_range(-9, 9), 0.6, randf_range(-9, 9))
			match o:
				0, 1: _gunset(p, Data.GUN_ORDER.pick_random())
				2: G.spawn("npc", Data.PEOPLE.keys().pick_random(), q, randf() * 6)
				3: G.spawn("prop", Data.PROPS.keys().pick_random(), q, randf() * 6)
				4: G.spawn("car", Data.CARS.keys().pick_random(), q, randf() * 6)
				5: for a in ["use", "reload", "grenade"]: _tap(a)
				6: _tap("view")
				7: _tap("use")
				8: G.crime(1.5)
				9: G.world.weather = randi() % 3; G.city.tod = randf() * 24
				10: G.undo()
				11: if G.cars.size(): G.cars.pick_random().damage(9999, q, Vector3.UP, p)
		await get_tree().process_frame
	print("soak ", seed_, " frames ", k, " npcs ", G.npcs.size(), " cars ", G.cars.size(), " pos ", p.global_position, " wanted ", G.wanted, " kills ", G.kills, " orphan ", Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), " nodes ", Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("far ", far, " deaths? hp ", p.hp, " ms/frame ", 42000.0 / k, " phys ms ", Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, " proc ms ", Performance.get_monitor(Performance.TIME_PROCESS) * 1000)
func _tap(a: String) -> void:
	var e := InputEventAction.new(); e.action = a; e.pressed = true; Input.parse_input_event(e)
	await get_tree().process_frame
	var f2 := InputEventAction.new(); f2.action = a; f2.pressed = false; Input.parse_input_event(f2)
func base() -> void:
	await wait(200)
	var t0 := Time.get_ticks_usec(); await wait(2000)
	print("base ms/frame ", (Time.get_ticks_usec() - t0) / 2000000.0, " npcs ", G.npcs.size(), " cars ", G.cars.size())
func look() -> void:
	G.world.peds = 40; G.set_meta("bot", true)
	var p: Player = G.player
	G.ui.toggle_menu()
	for t in ["Weapons", "Vehicles", "People"]: G.ui.show_tab(t); await wait(3); await shot("m_" + t)
	G.ui.close_all()
	await wait(20)
	var n: Array = G.npcs.filter(func(x: NPCBody) -> bool: return x.role == "civ" and x.state in ["walk", "idle"])
	for i in 2:
		var o: NPCBody = n[i]; G.player.global_position = o.global_position + Vector3(0, 0, 30)
		var f := Basis(Vector3.UP, o.face + 0.5)
		at(o.global_position + Vector3.UP * 1.5 + f * Vector3(0, 0, -2.6), o.global_position + Vector3.UP * 1.05); await wait(3); await shot("p%d" % i)
	p.global_position = Vector3(-30, 0.1, 25); p.yaw = -1.2; p.pitch = 0.0; p.set_process(true); p.arms.visible = true
	await wait(2); _gunset(p, "ar"); p.equip = 0; p.ammo = 3; await wait(3); p.reload(); 
	await wait(8); await shot("r0"); await wait(6); await shot("r1")
func chase() -> void:
	G.set_meta("bot", true); G.world.god = true
	var p: Player = G.player
	G.crime(3.0)
	for k in 6: G.main._traffic(false, true)
	for k in 4:
		await wait(28)
		var o: Array = G.npcs.filter(func(x: NPCBody) -> bool: return x.role == "cop") + G.cars.filter(func(x: Car) -> bool: return x.resp)
		if o.size(): var v: Vector3 = p.global_position - o[0].global_position; p.yaw = atan2(v.x, v.z); await wait(2)
		G.crime(1.0); await shot("c%d" % k)
	print("wanted ", G.wanted, " cops ", G.npcs.filter(func(x: NPCBody) -> bool: return x.role == "cop").size(), " resp ", G.cars.filter(func(x: Car) -> bool: return x.resp).size())
func cops() -> void:
	G.set_meta("bot", true); G.crime(2.5)
	for k in 12:
		await wait(300)
		var best := 999.0; var nc := 0
		for x in G.npcs: if x.role == "cop" : nc += 1; best = minf(best, x.global_position.distance_to(G.player.global_position))
		var bc := 999.0; var rc := 0
		for c in G.cars: if c.resp: rc += 1; bc = minf(bc, c.global_position.distance_to(G.player.global_position))
		print(k * 5 + 5, "s wanted ", G.wanted, " cops ", nc, " near ", int(best), " cars ", rc, " near ", int(bc), " hp ", G.player.hp, " alive ", G.player.alive)

func rag() -> void:
	G.world.peds = 0; G.world.cars = 0; G.world.police = false
	await wait(2)
	for n in G.npcs.duplicate(): n.queue_free()
	var L := []
	for i in 6:
		var n: NPCBody = G.spawn("npc", ["civ", "gang", "civ", "gang", "civ", "civ"][i], Vector3(-46 + i * 1.6, 0.1, 34), 0)
		n.state = "idle"; n.t = 99; n.role = "x"
		L.append(n)
	at(Vector3(-42, 1.7, 38.0), Vector3(-42, 0.5, 34)); G.ui.visible = false; G.player.cam.fov = 70
	G.player.global_position = Vector3(-42, 0.1, 45)
	await wait(12)
	var P := G.player
	for i in 6:
		var n: NPCBody = L[i]
		var y: float = [1.2, 1.62, 1.0, 0.35, 1.2, 1.2][i]
		var a := n.global_position + Vector3(0.0, 1.4, 5)
		var dm: float = [40, 90, 40, 90, 34, 40][i]
		for k in 5:
			var tx: Vector3 = n.global_position + Vector3([0.0, 0.0, 0.0, 0.1, 0.0, 0.0][i], y, 0)
			if n.alive: G.hitscan(a, (tx - a).normalized(), 60, dm, P, [P.get_rid()])
	await shot("r0")
	for k in 4:
		await wait([5, 8, 14, 30][k]); await shot("r%d" % (k + 1))
	for n in L:
		var pr: Person = n.person
		if pr.by.has("LeftLeg"):
			var h := []
			for q in [["LeftUpLeg", "LeftLeg", Vector3.FORWARD], ["RightUpLeg", "RightLeg", Vector3.FORWARD], ["LeftArm", "LeftForeArm", Vector3.BACK], ["RightArm", "RightForeArm", Vector3.BACK]]:
				if pr.by.has(q[0]) and pr.by.has(q[1]):
					var rr: Basis = pr.bone_xf(q[0]).basis.orthonormalized().inverse() * pr.bone_xf(q[1]).basis.orthonormalized()
					var dirr: Vector3 = (pr.skel.get_bone_global_rest(pr.skel.find_bone(q[1])).origin - pr.skel.get_bone_global_rest(pr.skel.find_bone(q[0])).origin).normalized()
					var ax: Vector3 = dirr.cross(q[2]).normalized()
					var qq := rr.get_rotation_quaternion(); if qq.w < 0: qq = -qq
					h.append(int(rad_to_deg(qq.get_angle() * qq.get_axis().dot(ax))))
			print("flex ", h, " y ", pr.by.Spine1.global_position.y, " v ", pr.by.Spine1.linear_velocity.length(), " sep ", pr.by.LeftLeg.global_position.distance_to(pr.by.LeftUpLeg.global_position))
func gibs() -> void:
	G.world.peds = 0; G.world.cars = 0; G.world.police = false
	await wait(2)
	for n in G.npcs.duplicate(): n.queue_free()
	var L := []
	for i in 5:
		var n: NPCBody = G.spawn("npc", "civ", Vector3(-45 + i * 1.7, 0.1, 34), 0)
		n.state = "idle"; n.t = 99; n.role = "x"; L.append(n)
	at(Vector3(-42.6, 1.8, 36.9), Vector3(-42.6, 0.7, 34)); G.player.global_position = Vector3(-42, 0.1, 45)
	await wait(5)
	L[0].hp = 1; L[1].hp = 1; L[2].hp = 1; L[3].hp = 1
	for i in 4: L[i].damage(50, L[i].global_position + Vector3.UP, Vector3.ZERO, null)
	await wait(1)
	L[0].person.sever("LeftArm", Vector3(1, 2, 1)); L[1].person.sever("RightLeg", Vector3(1, 2, 1)); L[2].person.pop_head(Vector3.BACK); L[3].person.sever("Head", Vector3(0, 3, 1)); L[3].person.sever("RightUpLeg", Vector3(1, 2, 1))
	await wait(3); await shot("k0"); await wait(5); await shot("k1"); await wait(12); await shot("k2")
	G.explode(L[4].global_position + Vector3(0, 0.3, 0.8), 190, 6, null)
	await wait(4); await shot("k3"); await wait(12); await shot("k4"); await wait(30); await shot("k5")
	print("gibs ", G.gore.gibs.size(), " drops ", G.gore.drops.size(), " limbs ", G.gore.limbs.size())

func joints() -> void:
	G.world.peds = 0; G.world.cars = 0; G.world.police = false
	seed(int(args[1]))
	await wait(3)
	for n in G.npcs.duplicate(): n.queue_free()
	var W := {}; var sep := 0.0; var settle := []; var maxv := 0.0
	for r in 12:
		var n: NPCBody = G.spawn("npc", "civ", Vector3(-44, 0.1, 34), randf() * 6)
		n.role = "x"; n.state = "idle"; n.t = 99
		await wait(20)
		var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
		n.hp = 1; n.damage(50, n.global_position + Vector3.UP * randf_range(0.4, 1.7), dir * randf_range(1, 5), null)
		var pr := n.person; var still := -1
		for f in 420:
			await get_tree().physics_frame
			if f < 3: continue
			maxv = maxf(maxv, pr.by.Hips.linear_velocity.length())
			for d in Person.DEFS:
				if d[4] == "": continue
				var rr: Basis = pr.bone_xf(d[4]).basis.orthonormalized().inverse() * pr.bone_xf(d[0]).basis.orthonormalized()
				var i: int = pr.skel.find_bone(d[0]); var a: Vector3 = pr.skel.get_bone_global_rest(i).origin
				var jp: Vector3 = pr.bone_xf(d[4]) * (a - pr.skel.get_bone_global_rest(pr.skel.find_bone(d[4])).origin)
				sep = maxf(sep, jp.distance_to(pr.bone_xf(d[0]).origin))
				var dirr: Vector3 = (pr.bone_end(i, d[1]) - a).normalized()
				var v := 0.0
				if d[5] == "cone": v = rad_to_deg((rr * dirr).angle_to(dirr))
				else:
					var ax: Vector3 = dirr.cross(Vector3.BACK if d[5] == "elbow" else Vector3.FORWARD).normalized()
					v = rad_to_deg(dirr.signed_angle_to(rr * dirr, ax))
				if not W.has(d[0]): W[d[0]] = [v, v]
				W[d[0]] = [minf(W[d[0]][0], v), maxf(W[d[0]][1], v)]
			if still < 0 and pr.by.Spine1.linear_velocity.length() < 0.05 and pr.by.LeftArm.linear_velocity.length() < 0.05: still = f
		settle.append(still)
		n.queue_free()
	for k in W: print(k, " ", int(W[k][0]), "..", int(W[k][1]))
	print("sep ", sep, " settle ", settle, " maxv ", maxv)
func hands() -> void:
	var p: Player = G.player
	_gunset(p, args[1]); p.equip = 0
	await wait(10)
	var k := p.arms.skel
	p.arms.ik.modification_processed.connect(func():
		var inv := p.arms.ik.gun_xf.affine_inverse()
		for sd: String in ["Right", "Left"]:
			for f: String in ["Hand", "HandMiddle1", "HandIndex1", "HandIndex2", "HandIndex3", "HandThumb1", "HandThumb2", "HandThumb3"]:
				print(sd + f, " ", (inv * k.get_bone_global_pose(k.find_bone(sd + f)).origin).snappedf(0.001))
		print("grip ", p.fpgun.pt("grip"), " fore ", p.fpgun.pt("fore")), CONNECT_ONE_SHOT)
	await wait(3)
	get_tree().quit()

func spikes() -> void:
	var p: Player = G.player
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	G.world.god = true; G.world.inf = true; seed(5)
	var last := Time.get_ticks_usec(); var L := []; var tag := ""; var all := []
	for k in 2400:
		tag = ""
		var o := p.global_position - p.cam.global_basis.z * 9
		o.y = 0.2
		if k % 60 == 0 and k < 720: var id: String = Data.PEOPLE.keys()[(k / 60) % Data.PEOPLE.size()]; G.spawn("npc", id, o, 0); tag = "npc " + id
		elif k % 60 == 30 and k < 480: var id: String = Data.CARS.keys()[(k / 60) % Data.CARS.size()]; G.spawn("car", id, o + Vector3(6, 0, 0), 0); tag = "car " + id
		elif k % 60 == 45 and k < 660: _gunset(p, Data.GUN_ORDER[(k / 60) % Data.GUN_ORDER.size()]); tag = "gun"
		elif k > 720 and k % 100 == 0: G.explode(o, 200, 8, p); tag = "explode"
		elif k > 720 and k % 100 == 50: G.spawn("npc", Data.PEOPLE.keys().pick_random(), o, 0); G.spawn("npc", Data.PEOPLE.keys().pick_random(), o + Vector3.RIGHT, 0); tag = "npc2"
		elif k > 720 and k % 100 == 90:
			for n: NPCBody in G.npcs.duplicate():
				if n.global_position.distance_to(o) < 5: G.hitscan(n.global_position + Vector3(0, 1.2, 3), Vector3(0, 0, -1), 9, 90, p, []); tag = "kill"
		p.yaw += 0.01
		await get_tree().process_frame
		var now := Time.get_ticks_usec(); L.append([(now - last) / 1000.0, k, tag]); all.append((now - last) / 1000.0); last = now
	L.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in 45: print(L[i])
	all.sort(); print("median ", all[1200], " p95 ", all[2280], " p99 ", all[2376])
	get_tree().quit()

func faces() -> void:
	var p: Player = G.player
	G.world.peds = 0; G.world.cars = 0
	for n in G.npcs.duplicate(): n.queue_free()
	p.set_physics_process(false); p.set_process(false); p.visible = false; p.arms.visible = false
	if p.fpgun: p.fpgun.visible = false
	var c := Camera3D.new(); add_child(c); c.current = true; G.cam = c
	var ids := ["m01", "m02", "m03", "m04", "m06", "f01", "f02", "f04", "cop1", "gang1"]
	var o := Vector3(-30, 0.14, 25); var P := []
	for i in ids.size():
		var q := Person.make(ids[i]); add_child(q); q.position = o + Vector3(i * 0.95, 0, 0); q.rotation.y = PI
		q.play("idle_a" if ids[i][0] != "f" else "idle_b", 1, 0); P.append(q)
	c.fov = 32
	for k in 2:
		c.look_at_from_position(o + Vector3(1.9 + k * 4.75, 1.35, 5.2), o + Vector3(1.9 + k * 4.75, 0.95, 0))
		for i in 8:
			for q: Person in P: q.tick(0.05, 0)
			await wait(1)
		await shot("fa%d" % k)
	c.fov = 9
	G.ui.visible = false
	for k in 4:
		var i: int = [0, 1, 5, 7][k]; var hd: Vector3 = P[i].skel.global_transform * P[i].skel.get_bone_global_pose(P[i].skel.find_bone("Head")).origin + Vector3.UP * 0.05
		if k == 2: P[i].mesh.set_instance_shader_parameter("jaw", Vector3(0, -0.028, -0.008))
		if k == 3: P[i].mesh.set_instance_shader_parameter("lid", Vector3(0, -0.0159, 0.002))
		c.look_at_from_position(hd + Vector3(0.6, 0.05, 2.4), hd); await wait(2); await shot("fd%d" % k)
	c.fov = 20
	for k in 3:
		c.look_at_from_position(o + Vector3(0.95 + k * 2.85, 1.62, 2.4), o + Vector3(0.95 + k * 2.85, 1.58, 0)); await wait(2); await shot("fb%d" % k)
	if args.size() > 1: get_tree().quit(); return
	c.fov = 40
	c.look_at_from_position(o + Vector3(4, 1.2, 6.5), o + Vector3(4, 0.9, 0))
	var L := ["walk_a", "walk_b", "walk_c", "text", "talk_a", "walk_d", "handsup", "run", "crouch", "jog"]
	for i in P.size(): P[i].play(L[i], 1, 0)
	for k in 3:
		for i in 6:
			for q: Person in P: q.tick(0.05, 0)
			await wait(1)
		await shot("fc%d" % k)
	get_tree().quit()

func anims() -> void:
	var p: Player = G.player
	G.world.peds = 0; G.world.cars = 0; G.city.tod = 11.0
	for n in G.npcs.duplicate(): n.queue_free()
	p.set_physics_process(false); p.set_process(false); p.visible = false
	if p.fpgun: p.fpgun.visible = false
	G.ui.visible = false
	var c := Camera3D.new(); add_child(c); c.current = true; G.cam = c; c.fov = 34
	var ids := ["m01", "f01", "m06", "f04", "m02", "m07", "f02", "m05"]
	var o := Vector3(-30, 0.14, 25); var names := args[1].split(","); var P := []
	for i in names.size():
		var q := Person.make(ids[i % 8]); add_child(q); q.position = o + Vector3(i * 1.0, 0, 0); q.rotation.y = PI + (0.5 if args.size() > 3 else 0.0); q.play(names[i], 1, 0); P.append(q)
	var m := o + Vector3((names.size() - 1) * 0.5, 0.92, 0)
	for k in int(args[2]):
		for i in 12:
			for q: Person in P: q.tick(0.05, 0)
			await wait(1)
		c.look_at_from_position(m + Vector3(0, 0.35, names.size() * 0.66 + 0.4), m); await wait(1)
		await shot("an_%s_%d" % [names[0], k])
	get_tree().quit()

func _avg(l: String, n := 240) -> void:
	var a := Time.get_ticks_usec(); var ph := 0.0; var pr := 0.0
	for i in n: await get_tree().process_frame; ph += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS); pr += Performance.get_monitor(Performance.TIME_PROCESS)
	print(l, " ms ", snappedf((Time.get_ticks_usec() - a) / 1000.0 / n, 0.01), " phys ", snappedf(ph / n * 1000, 0.01), " proc ", snappedf(pr / n * 1000, 0.01), " npcs ", G.npcs.size(), " cars ", G.cars.size(), " active ", Performance.get_monitor(Performance.PHYSICS_3D_ACTIVE_OBJECTS))
func cost() -> void:
	G.world.god = true; seed(3)
	await _avg("warm", 600)
	await _avg("base")
	for n in G.npcs: n.set_physics_process(false)
	await _avg("npc phys off")
	for n in G.npcs: n.person.ik.active = false
	await _avg("npc ik off")
	for n in G.npcs: n.visible = false
	await _avg("npc hidden")
	G.world.peds = 0
	for n in G.npcs.duplicate(): n.queue_free()
	await _avg("no npcs")
	for c in G.cars: c.set_physics_process(false)
	await _avg("cars phys off")
	G.world.cars = 0
	for c in G.cars.duplicate(): c.queue_free()
	await _avg("no cars")
	for q in [G.gore, G.fx, G.city, G.ui.hud, G.player, G.main]:
		q.set_process(false); q.set_physics_process(false)
		await _avg("off " + str(q.name))

func cost2() -> void:
	G.world.god = true; seed(3); G.world.peds = 0; G.world.cars = 0
	for n in G.npcs.duplicate(): n.queue_free()
	for c in G.cars.duplicate(): c.queue_free()
	await _avg("empty", 120)
	for i in 12:
		var n: NPCBody = G.spawn("npc", "civ", G.player.global_position + Vector3(i % 4 * 1.2 - 2, 0, -4 - i / 4 * 1.2), 0)
		await wait(2)
		n.die(n.global_position + Vector3.UP, Vector3(0, 1, -2), null)
		if args.size() > 1: n.person.gib_all(n.global_position + Vector3(0.3, 0.6, 1), 7)
	for k in 9: await _avg("t%d corpses %d drops %d gibs %d limbs %d" % [k, G.main.corpses.size(), G.gore.drops.size(), G.gore.gibs.size(), G.gore.limbs.size()], 90)
	for n in G.main.corpses: n.person.set_physics_process(false)
	await _avg("person phys off", 90)
	for n in G.main.corpses: n.person.sim.active = false
	await _avg("sim off", 90)
	G.gore.set_process(false)
	await _avg("gore off", 90)

func live() -> void:
	var p := G.player; G.world.god = true; seed(int(args[1])); p.set_process(false); p.arms.visible = false; G.ui.visible = false
	await wait(40)
	var seen := {}
	for k in 60:
		await wait(3)
		for n in G.npcs:
			var key: String = n.state + ("/" + n.act if n.act != "" else "")
			if n.state == "walk" or n.state == "cross" or seen.has(key) or seen.size() >= int(args[2]) or n.role != "civ": continue
			if n.state == "sit" and n.person.ap.current_animation.begins_with("walk"): continue
			await wait(8)
			if not is_instance_valid(n) or not n.alive: continue
			var f := Vector3(-sin(n.face), 0, -cos(n.face))
			p.cam.look_at_from_position(n.global_position + (f * 2.2 + f.cross(Vector3.UP) * 1.4) + Vector3.UP * 1.5, n.global_position + Vector3.UP * 0.95)
			p.cam.fov = 45
			await wait(3)
			await shot("lv%d_%d" % [int(args[1]), seen.size()])
			print(seen.size(), " ", key, " ", n.person.ap.current_animation)
			seen[key] = true

func react() -> void:
	var p := G.player; G.world.god = true; G.world.peds = 0; G.world.cars = 0; G.ui.visible = false
	for n in G.npcs.duplicate(): n.queue_free()
	p.global_position = Vector3(-30, 0.14, 25); p.yaw = 0; p.set_process(false); p.arms.visible = false; p.body.visible = false
	await wait(5)
	var L := []
	for i in 6:
		var n: NPCBody = G.spawn("npc", "civ", Vector3(-33 + i * 1.2, 0.14, 20), PI); L.append(n)
	await wait(20)
	for i in 6:
		match i:
			0: L[i].surrender(p.global_position)
			1: L[i].film(p.global_position)
			2: L[i].state = "cower"; L[i].threat = p.global_position; L[i].t = 30.0
			3: L[i].hp = 20.0; L[i].bleed = 0.01; L[i].state = "walk"; L[i].goal = p.global_position
			4: L[i].t = 60; L[i].act = "wave"
			5: L[i].run_anim = "run_panic"; L[i].person.scream = 0.9; L[i].state = "flee"; L[i].t = 9.0; L[i].goal = p.global_position; L[i].think = 9.0
	p.cam.fov = 42
	for k in 2:
		await wait(14 + k * 10)
		p.cam.look_at_from_position(Vector3(-30, 1.6, 27.5 - k), Vector3(-30, 0.95, 20))
		await wait(1); await shot("re%d" % k)

func runs() -> void:
	var p: Player = G.player; G.world.peds = 0; G.world.cars = 0; G.world.god = true; G.ui.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for n in G.npcs.duplicate(): n.queue_free()
	p.tp = true
	var i := 0
	for g: String in ["pistol", "ar"]:
		_gunset(p, g)
		for mv in [["fwd", "sprint"], ["fwd"], ["left"], ["back"], ["fwd", "left", "sprint"]]:
			p.global_position = Vector3(-30, 0.14, 30); p.yaw = 0.0; p.pitch = 0.0
			for a in mv: Input.action_press(a)
			p.set_process(true)
			await wait(22)
			p.set_process(false); p.body.gun.visible = true; p.body.mesh.cast_shadow = 1
			for k in 2:
				p.cam.fov = 40
				p.cam.look_at_from_position(p.global_position + Vector3(2.6, 1.3, -2.2), p.global_position + Vector3.UP * 0.95); await wait(3)
				p.cam.look_at_from_position(p.global_position + Vector3(2.6, 1.3, -2.2), p.global_position + Vector3.UP * 0.95); await wait(1)
				await shot("rn%d_%d" % [i, k])
			for a in mv: Input.action_release(a)
			print(i, " ", g, " ", mv, " ", p.body.ap.current_animation, " legs ", p.body.ik.legs_yaw, " spd ", p.body.ap.speed_scale); i += 1

func spots() -> void:
	G.world.peds = 0; G.world.cars = 0; G.world.gangs = 0; G.world.police = false; G.ui.visible = false
	if args.size() > 2: G.city.tod = float(args[2]); G.world.freeze_time = true; G.city.update_sky()
	var p := G.player
	p.set_process(false); p.arms.visible = false; p.body.visible = false; p.set_physics_process(false)
	var i := 0
	for s in G.places.shops:
		i += 1
		if str(i) not in args[1].split(","): continue
		var q: Transform3D = s.xf
		p.global_position = q * Vector3(0, 0, s.d / 2 + 9)
		p.cam.fov = 70
		await wait(40)
		var big: bool = s.kind == "bank" or i <= 3
		p.cam.look_at_from_position(q * Vector3(-9 if not big else -15, 3.0 if not big else 5.0, s.d / 2 + (12 if not big else 32)), q * Vector3(0, 2, s.d / 2 - 2 if not big else 8.0)); await shot("sp%d_0" % i)
		p.cam.look_at_from_position(q * Vector3(-s.w * 0.12, 1.75, s.d / 2 - 0.9), q * Vector3(1.0, 1.0, -s.d / 2 + 1.5)); await shot("sp%d_1" % i)
		if s.kind == "bank":
			G.places.open_vault(s, null); await wait(100)
			p.cam.look_at_from_position(q * Vector3(5.6, 1.8, -1.2), q * Vector3(7.2, 1.0, -8)); await shot("sp%d_2" % i)
		elif s.kind == "guns": p.cam.look_at_from_position(q * Vector3(-1.6, 1.75, -1.2), q * Vector3(-3.0, 1.8, -s.d / 2)); await shot("sp%d_2" % i)
		elif s.kind == "mart": p.cam.look_at_from_position(q * Vector3(-s.w * 0.45, 1.75, -s.d * 0.3), q * Vector3(4, 1.0, 2.5)); await shot("sp%d_2" % i)

func hold(n: int) -> void:
	Input.action_press("rotate"); await wait(n); Input.action_release("rotate"); await wait(3)
func rob() -> void:
	var p := G.player; G.world.god = true; G.world.peds = 0; G.world.cars = 0; G.world.gangs = 0; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; G.set_meta("bot", true); G.cash = 5000
	for s in G.places.shops:
		var q: Transform3D = s.xf
		p.global_position = q * Vector3(0, 0.05, s.d / 2 + 8); await wait(40)
		var line: String = "%s staff %d people %d" % [s.name, s.clerks.size(), s.people.size()]
		var sp := G.places.spots.filter(func(x: Dictionary) -> bool: return x.has("alt") and x.p.distance_to(s.till) < 2.2)
		p.global_position = Vector3(sp[0].p.x, q.origin.y + 0.05, sp[0].p.z); await wait(30)
		line += " prompt '%s/%s' y %.2f" % [G.places.prompt.get("txt", "-"), G.places.prompt.get("alt", "-"), p.global_position.y]
		await hold(6); line += " shopui %s" % (G.ui.shop != null)
		G.ui.close_all(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; await wait(5)
		if s.kind == "mart":
			G.places.holdup(s); await wait(420)
			line += " state %s loot %d bills %d clerk %s" % [s.state, G.loot, G.main.bills.size(), s.clerks[0].state if is_instance_valid(s.clerks[0]) else "x"]
		else:
			await hold(175); line += " till loot %d" % G.loot
		print(line, " wanted ", G.wanted, " alarm ", s.alarm)
		if s.kind == "jewel":
			for c in s.cases:
				c.b.damage(5, c.b.global_position, Vector3.ZERO, p); p.global_position = c.b.global_position + q.basis * Vector3(0, -0.9, 1.0); await wait(20); await hold(50)
			print("  gems taken ", s.cases.filter(func(c: Dictionary) -> bool: return c.taken).size(), " loot ", G.loot)
		if s.kind == "bank":
			p.global_position = q * Vector3(6.7, 0.05, -3.2); await wait(20); await hold(110)
			print("  drill ", G.places.drill.get("t", 0)); if G.places.drill.size(): G.places.drill.t = 1.0
			await wait(200); print("  open ", s.open)
			for c in G.places.spots.filter(func(x: Dictionary) -> bool: return x.txt == "Bag the cash"):
				p.global_position = Vector3(c.p.x, q.origin.y + 0.05, c.p.z); await wait(16); await hold(62)
			print("  bags ", s.cash.filter(func(c: Dictionary) -> bool: return c.taken).size(), " loot ", G.loot)
		for n in G.npcs.duplicate(): if n.role == "cop" or n.role == "guard": n.queue_free()
		G.wanted = 0; G.heat = 0; await wait(200); print("  cash ", G.cash, " loot ", G.loot)
	var a = G.places.spots.filter(func(x: Dictionary) -> bool: return x.txt == "Crack the ATM")[0]
	p.global_position = a.p + Vector3(1.2, -0.8, 0); await wait(20); await hold(380); await wait(20); print("atm loot ", G.loot, " bills ", G.main.bills.size())
	var pm := G.places.pumps[0]
	var c: Car = G.spawn("car", "sedan", pm.global_position + Vector3(2.4, -1.1, 0), 0); await wait(20); p.enter_car(c); c.hp = 20; await wait(20)
	print("pump prompt ", G.places.prompt.get("txt", "-")); await hold(90); print("hp ", c.hp, " cash ", G.cash, " wanted ", G.wanted)
	p.exit_car(); pm.damage(999, pm.global_position, Vector3.ZERO, p); await wait(60); print("pump busted ", pm.busted, " car dead ", c.dead)

func gangs() -> void:
	var p := G.player; G.world.god = true; seed(int(args[1])); G.set_meta("bot", true); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	G.world.peds = 30; G.world.gangs = 3
	p.set_process(false); p.arms.visible = false; G.ui.visible = false
	var H := {}; var shots := {}; var die0 := 0
	var view := DisplayServer.get_name() != "headless"
	for k in 2400:
		await wait(1)
		if k == 900: for o in G.npcs: if o.gang >= 0: G.shooter = null; p.global_position = o.global_position + Vector3(1.5, 0.1, 0); break
		if k % 10: continue
		var hot := 0
		for o in G.npcs:
			var key: String = ("G:" if o.gang >= 0 else o.role + ":") + o.state
			H[key] = H.get(key, 0) + 1
			if o.hot > 0: hot += 1
			if view and o.gang >= 0 and o.lead == o and o.state in ["crew", "hassle", "brawl", "guard"] and not shots.has(o.state) and (o.state != "hassle" or o.stuck_t > 0):
				shots[o.state] = 1
				var f := Vector3(-sin(o.face), 0, -cos(o.face))
				p.cam.fov = 60; p.cam.look_at_from_position(o.global_position + f * 3.6 + f.cross(Vector3.UP) * 2.4 + Vector3.UP * 1.7, o.global_position + Vector3.UP); await shot("ga_" + o.state)
		if k % 600 == 0: print(k, " crews ", G.npcs.filter(func(o: NPCBody) -> bool: return o.gang >= 0).size(), " hot ", hot, " corpses ", G.main.corpses.size(), " wanted ", G.wanted, " mad ", G.npcs.filter(func(o: NPCBody) -> bool: return o.gang >= 0 and o.mad).size())
	print(H, shots.keys())

func panic() -> void:
	var p := G.player; seed(int(args[1])); G.world.police = true; G.world.gangs = 0; G.world.peds = 34; G.set_meta("bot", true); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await wait(400)
	var cn := func() -> Dictionary:
		var h := {}
		for o in G.npcs: if o.role == "civ" and o.global_position.distance_to(p.global_position) < 80: h[o.state] = h.get(o.state, 0) + 1
		return h
	print("before ", cn.call()); p.pitch = 0.5; _gunset(p, "ar"); await wait(60); p.fire()
	for k in 7:
		await wait([5, 15, 25, 60, 180, 300, 600][k]); print([5, 20, 45, 105, 285, 585, 1185][k] / 60.0, "s ", cn.call(), " wanted ", G.wanted, " fear cars ", G.cars.filter(func(c: Car) -> bool: return c.fear > 0).size())
		if k in [1, 3] and DisplayServer.get_name() != "headless":
			for o in G.npcs:
				if o.state == ["", "startle", "", "flee"][k] and o.role == "civ" and o.global_position.distance_to(p.global_position) < 60:
					p.set_process(false); p.arms.visible = false; G.ui.visible = false
					p.cam.look_at_from_position(o.global_position + Vector3(-sin(o.face), 0, -cos(o.face)) * 4.5 + Vector3.UP * 1.8, o.global_position + Vector3.UP); await shot("pa%d" % k); break

func atts() -> void:
	var p := G.player
	G.world.peds = 0; G.world.cars = 0; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	p.global_position = Vector3(-30, 0.1, 25); p.yaw = -1.2; p.pitch = 0.02
	for q in [["ar", "holo"], ["smg", "reddot"], ["scar", "reddot"], ["ak", "holo"], ["vector", "reddot"], ["ar", "x2"]]:
		p.atts[q[0]] = [true, q[1]]; _gunset(p, "bat"); _gunset(p, q[0]); p.equip = 0; await wait(20); await shot("t_" + q[0] + q[1])
		Input.action_press("aim"); await wait(30); await shot("u_" + q[0] + q[1]); Input.action_release("aim"); await wait(20)
	for id in ["shotgun", "stubby"]:
		_gunset(p, id); await wait(30); Input.action_press("aim"); await wait(30); await shot("a_" + id); Input.action_release("aim"); await wait(20)

func shopui() -> void:
	G.cash = 3240; var s: Dictionary = G.places.shops[3]
	G.player.global_position = s.xf * Vector3(1.6, 0.05, -2.2); await wait(60); await shot("su0")
	G.places._buy(s); await wait(5); await shot("su1")

func shopdraws() -> void:
	G.world.gangs = 0
	for i in [3, 6]:
		var s: Dictionary = G.places.shops[i]
		G.player.global_position = s.xf * Vector3(0, 0.05, s.d / 2 + 14); await wait(40)
		at(s.xf * Vector3(0, 1.7, s.d / 2 + 14), s.xf * Vector3(0, 1.5, 0)); print(s.name, " outside ", await draws())
		G.player.global_position = s.xf * Vector3(0, 0.05, 2); await wait(5)
		at(s.xf * Vector3(0, 1.7, s.d / 2 - 1), s.xf * Vector3(0, 1.5, -5)); print(s.name, " inside ", await draws())

func grips() -> void:
	var p := G.player
	G.world.peds = 0; G.world.cars = 0; G.world.gangs = 0; G.ui.visible = false; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	p.global_position = Vector3(-30, 0.1, 25); p.yaw = -1.2; p.pitch = 0.02
	for c in G.city.get_children() + G.places.get_children() + G.main.get_children(): if c is VisualInstance3D or c is Label3D or c is RigidBody3D or c is Breakable or c is NPCBody or c is Gun: c.visible = c == G.city.sun
	G.city.sun.rotation = Vector3(-0.7, 0.4, 0)
	var M := args[2]
	for id in args[1].split(","):
		p.set_process(true); p.tp = false; p.set_physics_process(true); p.atts[id] = [false, args[3] if args.size() > 3 else ""]; _gunset(p, "bat"); _gunset(p, id); await wait(40)
		if M.contains("1"): await shot("h1_" + id)
		if M.contains("a"): Input.action_press("aim"); await wait(35); await shot("ha_" + id); Input.action_release("aim"); await wait(3)
		if not (M.contains("2") or M.contains("i")): continue
		for m in ["i", "2"]:
			if not M.contains(m): continue
			p.set_process(true); p.set_physics_process(true); p.tp = true; p.ready_t = 0.0 if m == "i" else 9.0; await wait(60)
			p.set_process(false); p.set_physics_process(false); p.arms.visible = false; p.body.visible = true; p.body.gun.visible = true; p.body.mesh.cast_shadow = 1; p.cam.fov = 30
			var o := p.global_position + Vector3.UP * (1.38 if m == "2" else 1.2); var b := Basis(Vector3.UP, p.byaw)
			p.cam.look_at_from_position(o + b * Vector3(-1.3, 0.25, -1.4), o + b * Vector3(0, 0, -0.25)); await shot("h%s_%s" % [m, id])
			p.cam.look_at_from_position(o + b * Vector3(1.5, 0.15, -1.1), o + b * Vector3(0, 0, -0.25)); await shot("h%sb_%s" % [m, id])

func town() -> void:
	var p := G.player; p.set_process(false); p.set_physics_process(false); p.arms.visible = false; p.body.visible = false; G.ui.visible = false; seed(5)
	var V := [[Vector3(-52, 1.8, 134), Vector3(-30, 2, 80)], [Vector3(-32, 1.75, 11), Vector3(-60, 2, 12)], [Vector3(52, 5, 50), Vector3(90, 1, 20)], [Vector3(-115, 1.7, 52), Vector3(-140, 1.8, 56)], [Vector3(20, 1.75, -51), Vector3(-20, 1.8, -53)], [Vector3(100, 2, 136), Vector3(60, 2, 136)]]
	var i := 0
	for v: Array in V:
		if args.size() > 1 and i % 2 != int(args[1]): i += 1; continue
		p.global_position = v[0]; p.reset_physics_interpolation()
		p.cam.look_at_from_position(v[0], v[1]); p.cam.fov = 75
		await wait(1100)
		await wait(2)
		await shot("tw%d" % i)
		print(i, " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), " npcs ", G.npcs.size(), " seen ", G.npcs.filter(func(n: NPCBody) -> bool: return G.cam.is_position_in_frustum(n.global_position) and G.ray(G.cam.global_position, n.global_position + Vector3.UP * 1.6, G.WORLD).is_empty()).size(), " cars ", G.cars.size())
		i += 1

func close() -> void:
	var p := G.player; p.arms.visible = false; seed(5); G.ui.visible = false; p.set_process(false); p.set_physics_process(false); p.body.visible = false
	var S: Array = G.city.stalls
	var C: Array = S.filter(func(q: Dictionary) -> bool: return q.txt.begins_with("Hot")); var F: Array = S.filter(func(q: Dictionary) -> bool: return q.txt.begins_with("Fresh"))
	var i := 0
	for s: Dictionary in [C[6], F[3], F[8]]:
		var q := Basis(Vector3.UP, s.f)
		p.global_position = s.p + q * Vector3(4, 1.7, -4.5); p.reset_physics_interpolation(); p.cam.look_at_from_position(p.global_position, s.p + Vector3.UP * 1.1); p.cam.fov = 65
		await wait(800); await shot("cl%d" % i); i += 1
	for k in 1:
		var b := G.city.benches.filter(func(x: Transform3D) -> bool: return x.origin.distance_to(p.global_position) < 60.0 and G.city.seats.has(G.city.benches.find(x) * 2))
		if b.size(): p.cam.look_at_from_position(b[0] * Vector3(3, 1.6, -3.5), b[0] * Vector3(0, 0.9, 0)); await wait(3); await shot("cl3")
	G.ui.visible = true; p.set_process(true); p.set_physics_process(true); p.arms.visible = true
	var sp: Array = Jobs.SPOTS[2]; p.global_position = G.city.block_c(Vector2i(sp[1], sp[2])) + Vector3(28.2, 0.3, 36); p.yaw = 0.0; await wait(80); await shot("cl4")
	G.jobs.start("courier", p.global_position); G.crime(2.0); G.last_crime -= 5.0; p.yaw = atan2(-(G.jobs.goal.x - p.global_position.x), -(G.jobs.goal.z - p.global_position.z)); await wait(30); await shot("cl5")

func jobs() -> void:
	var p := G.player; G.world.god = true; var J := G.jobs; seed(int(args[2]) if args.size() > 2 else 1); G.world.police = false
	print("spots ", G.places.spots.size(), " cases ", J.cases.size(), "/", J.case_n, " stalls ", G.city.stalls.size(), " kerb ", G.city.kerb.size())
	for k: String in args[1].split(","):
		var c0: int = G.cash
		if k == "food":
			var s: Dictionary = G.city.stalls.filter(func(q: Dictionary) -> bool: return q.has("v"))[4]
			p.global_position = s.p + Basis(Vector3.UP, s.f) * Vector3(0, 0.2, -1.3); await wait(240); G.cash = 50; p.hp = 40.0
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; print("food prompt ", G.places.prompt.get("txt")); Input.action_press("rotate"); await wait(40); Input.action_release("rotate"); await wait(5); print("hp ", p.hp, " cash ", G.cash); continue
		if k == "case":
			var m: MeshInstance3D = J.cases.values()[3]; p.global_position = m.position; await wait(5); print("case ", J.cases.size(), " cash ", G.cash - c0); continue
		if k == "ride":
			G.world.police = true; G.crime(3.0); p.global_position = Vector3(42, 0.4, 200); var a := 0.0
			G.seen_pos = Vector3(-200, 0, -200)
			while G.wanted > 0 and a < 60.0: await wait(30); a += 0.5; if fmod(a, 5.0) == 0.0: print("t", a, " stars ", G.wanted, " unseen ", snappedf(G.unseen(), 0.1), " cops ", G.npcs.filter(func(x: NPCBody) -> bool: return x.role == "cop").size())
			print("escaped after ", a); G.world.police = false; continue
		if k == "taxi": var t := G.spawn("car", "taxi", Vector3(42, 0.5, 60), 0.0); await wait(20); p.enter_car(t); await wait(20); print("taxi prompt ", G.places.prompt.get("txt"))
		var sp: Array = Jobs.SPOTS.filter(func(q: Array) -> bool: return q[0] == k)
		if sp.size(): p.global_position = G.city.block_c(Vector2i(sp[0][1], sp[0][2])) + Basis(Vector3.UP, sp[0][3] * PI / 2) * Vector3(28.2, 0.3, 31.4)
		await wait(30)
		print(k, " prompt: ", G.places.prompt.get("txt"))
		if k == "dice": G.cash = 500; for i in 5: J.start("dice", Vector3.ZERO)
		if k == "dice": print("dice cash ", G.cash); continue
		J.start(k, p.global_position)
		if k == "chop": await wait(5); var c := G.spawn("car", J.job.want, J.goal + Vector3(0, 0.4, 0), 0.0); await wait(20); p.enter_car(c)
		for i in 1500:
			if J.job.is_empty(): break
			if i % 200 == 0: print("  ", J.text)
			if J.goal != Vector3.INF and i % 12 == 0 and k != "chop":
				if p.car: p.car.global_position = J.goal + Vector3(0, 0.3, 0); p.car.linear_velocity = Vector3.ZERO
				else: p.global_position = J.goal + Vector3(0, 0.3, 0)
			for n: Variant in J.job.get("mob", []):
				if is_instance_valid(n) and n.alive and i % 90 == 80: n.die(n.global_position + Vector3.UP, Vector3.ZERO, p)
			if k == "taxi" and J.job.n >= 2: p.exit_car(true)
			await wait(1)
		print(k, " done ", J.job.is_empty(), " cash ", G.cash - c0, " obj '", J.text, "'")

func buy() -> void:
	var p := G.player; G.world.police = false; G.world.gangs = 0; G.set_meta("bot", true)
	for t: String in ["Hot", "Fresh", "Soda"]:
		var s: Dictionary = G.city.stalls.filter(func(q: Dictionary) -> bool: return q.txt.begins_with(t))[2]
		p.global_position = s.p + Basis(Vector3.UP, s.f) * Vector3(0, 0.2, -1.3); await wait(200)
		G.cash = 50; p.hp = 40.0
		var pr: Variant = G.places.prompt.get("txt")
		await hold(50); print(t, " prompt ", pr, " hp ", p.hp, " cash ", G.cash)
	var sp: Array = Jobs.SPOTS[2]; p.global_position = G.city.block_c(Vector2i(sp[1], sp[2])) + Vector3(28.2, 0.3, 31.4); await wait(40); await hold(50); print("job ", G.jobs.job.get("k"), " ", G.jobs.text)

func sights() -> void:
	var p := G.player; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; G.world.police = false
	p.global_position = Vector3(-30, 0.1, 25); p.yaw = -1.2; await wait(60)
	for q in args[1].split(","):
		var a := q.split("/"); p.atts[a[0]] = [false, a[1]]; _gunset(p, "bat"); _gunset(p, a[0]); await wait(30)
		Input.action_press("aim"); await wait(35); await shot("s_%s_%s" % [a[0], a[1]]); Input.action_release("aim"); await wait(10)

func feel() -> void:
	var p := G.player; G.set_meta("bot", true); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; G.world.police = false; G.world.gangs = 0; G.world.peds = 0; G.world.ammo = true
	p.global_position = Vector3(-30, 0.1, 25); p.yaw = -1.2; await wait(40)
	for id in args[1].split(","):
		p.atts[id] = [false, ""]; _gunset(p, "bat"); _gunset(p, id); await wait(40)
		for aim in [false, true]:
			if aim: Input.action_press("aim"); await wait(40)
			var py := p.pitch; var kz := 0.0; var kn := 0.0; var sw := 0.0; var ang := 0.0
			Input.action_press("fire")
			for i in 60: await wait(1); kz = maxf(kz, p.kickz); kn = minf(kn, p.kickz); ang = maxf(ang, (p.cam.global_basis.inverse() * p.fpgun.global_basis).z.angle_to(Vector3.BACK))
			Input.action_release("fire"); await wait(50)
			var rest := p.kickz; p.sway += Vector2(0.05, 0)
			var tr := ""
			for i in 40: await wait(1); if i % 6 == 0: tr += "%.3f " % p.sway.x
			print(id, " aim " if aim else " hip ", "climb %.1f° kick %.2f..%.2f rest %.3f gun angle %.1f° sway %s" % [rad_to_deg(p.pitch - py), kn, kz, rest, rad_to_deg(ang), tr])
			if aim: Input.action_release("aim"); await wait(30)
