extends Node3D

var traffic_t := 0.0
var ped_t := 0.0
var aim_t := 0.0
var cop_t := 0.0
var corpses: Array[NPCBody] = []
var drops: Array[Node3D] = []
var rockets: Array[Dictionary] = []
var nades: Array[Dictionary] = []
var wheel_mat: ShaderMaterial
var hum: AudioStreamPlayer
var wind: AudioStreamPlayer
var rain_s: AudioStreamPlayer
var resp_t := 0.0
var gang_t := 0.0
var started := false

func _ready() -> void:
	G.main = self
	set_process(false); set_physics_process(false); set_process_unhandled_input(false)
	var ov := CanvasLayer.new()
	ov.layer = 50
	add_child(ov)
	var bg := ColorRect.new()
	bg.color = Color(0.035, 0.038, 0.044)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(bg)
	var tl := Label.new()
	tl.text = "BLOCKSIDE"
	tl.add_theme_font_override("font", load("res://fonts/BarlowCondensed-Bold.ttf"))
	tl.add_theme_font_size_override("font_size", 110)
	tl.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tl.offset_left = -500; tl.offset_right = 500; tl.offset_top = -120; tl.offset_bottom = 10
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bg.add_child(tl)
	bar = ProgressBar.new()
	bar.show_percentage = false
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	bar.offset_left = -210; bar.offset_right = 210; bar.offset_top = 34; bar.offset_bottom = 42
	for q: Array in [["background", Color(1, 1, 1, 0.1)], ["fill", Color("ffb224")]]:
		var sb := StyleBoxFlat.new(); sb.bg_color = q[1]; sb.set_corner_radius_all(4); bar.add_theme_stylebox_override(q[0], sb)
	bg.add_child(bar)
	await _load_step(4)
	G.preload_all()
	await _load_step(25)
	wheel_mat = ShaderMaterial.new()
	wheel_mat.shader = preload("res://shaders/car.gdshader")
	_inputs()
	G.city = City.new()
	add_child(G.city)
	G.places = Places.new()
	add_child(G.places)
	G.city.build()
	add_child(Life.new())
	await _load_step(50)
	G.gore = Gore.new()
	add_child(G.gore)
	G.fx = FX.new()
	add_child(G.fx)
	G.player = Player.new()
	G.player.position = G.city.corner_spawn()
	G.player.yaw = G.city.spawn_yaw
	add_child(G.player)
	G.ui = UI.new()
	add_child(G.ui)
	hum = _loop("city", -10); wind = _loop("wind", -22); rain_s = _loop("rain", -80)
	_parked()
	G.apply_cfg()
	G.city.update_sky()
	set_process(true); set_physics_process(true); set_process_unhandled_input(true)
	if not get_tree().root.has_meta("nowarm"): await _warm()
	G.places.set_physics_process(true); G.places.set_process(true)
	await get_tree().physics_frame
	G.jobs = Jobs.new()
	add_child(G.jobs)
	for i in 42: _ped(true)
	for i in 16: _traffic(true)
	ov.queue_free()
	loading = false
	if not get_tree().root.has_meta("skip_menu"): G.ui.open_title()

var loading := true
var bar: ProgressBar

func _load_step(v: float) -> void:
	bar.value = v
	for i in 2: await get_tree().process_frame

func _warm() -> void:
	AudioServer.set_bus_mute(0, true)
	var was: float = G.city.tod
	var pc := G.cam
	var hud := G.ui.visible
	G.ui.visible = false
	G.player.set_physics_process(false); G.player.set_process(false)
	var o := Vector3(0, 260, 0)
	var stage := Node3D.new()
	add_child(stage)
	var c := Camera3D.new()
	stage.add_child(c)
	c.fov = 80; c.far = 300
	c.look_at_from_position(o + Vector3(0, 2, 9), o)
	c.make_current()
	G.cam = c
	var i := 0
	for f in ResourceLoader.list_directory("res://assets/people"):
		if not f.ends_with(".glb") or f.contains("_lo") or f in ["anims.glb", "arms.glb"]: continue
		var q := Person.make(f.get_basename())
		stage.add_child(q)
		q.position = o + Vector3(-7 + i % 14, i / 14 * 2.0, 0)
		q.play("idle_a"); q.tick(0.1, 0)
		q.hold(["phone", "cup"][i % 2])
		if i % 3 == 0: q._own()
		q.lo.visibility_range_begin = 0.0
		i += 1
	i = 0
	for id: String in Data.GUNS:
		for fp: bool in [false, true]:
			var g := Gun.make(id, fp)
			if fp: Player.fp_mats(g)
			stage.add_child(g)
			g.position = o + Vector3(-5 + i * 0.45, -1.2, 2.5)
			g.flash.visible = true
			i += 1
	i = 0
	for id: String in Data.CARS:
		var k := Car.make(id)
		stage.add_child(k)
		k.freeze = true
		k.global_position = o + Vector3(-14 + i * 4, -2, -9)
		i += 1
	i = 0
	for id: String in Data.PROPS:
		var k := Prop.make(id)
		stage.add_child(k)
		k.freeze = true
		k.global_position = o + Vector3(-15 + i % 16 * 2, -5 - i / 16 * 3, -6)
		i += 1
	await _load_step(62)
	for s in 3:
		G.city.tod = [12.0, 23.0, 19.0][s]
		G.city.update_sky()
		G.city.rain.visible = s == 1
		G.fx.explosion(o + Vector3(0, 0, 3), 3.0)
		G.fx.muzzle(o + Vector3(1, 0, 4), Vector3.FORWARD, true)
		G.fx.tracer(o + Vector3(-6, 0, 3), o + Vector3(6, 0, 3))
		G.fx.shell("shell", o + Vector3(0, 1, 5), Vector3.ZERO)
		G.fx.shell("shell12", o + Vector3(0.3, 1, 5), Vector3.ZERO)
		G.fx.decal("hole", o + Vector3(0, -1, 5), Vector3.UP); G.fx.decal("scorch", o + Vector3(1, -1, 5), Vector3.UP)
		G.gore.splat(o + Vector3(-1, -1, 5), Vector3.UP, 1.0)
		G.gore.spray(o + Vector3(0, 0, 4), Vector3.UP, 12, 2.0, 0.5)
		G.gore.burst(o + Vector3(0, 0, 4), Vector3.UP, {chunk = 2, meat = 2, bone = 2, brain = 2, guts = 2, skull = 2}, 1.0)
		G.player.torch.visible = s == 1
		await _load_step(68 + s * 7)
	G.player.torch.visible = false
	G.city.rain.visible = false
	for s in 3:
		var n := NPCBody.make(["civ", "cop", "gang"][s])
		n.position = o + Vector3(s * 2 - 2, 0, 3)
		add_child(n)
		n.person.wound("Spine1", n.global_position + Vector3.UP, 0.1)
		await get_tree().physics_frame
		n.die(n.global_position + Vector3.UP, Vector3.ZERO, null)
		n.person.gib_all(n.global_position + Vector3(0.5, 0.5, 0), 5.0)
		await _load_step(88 + s * 3)
	for n in corpses: n.queue_free()
	corpses.clear()
	for g in drops: g.queue_free()
	drops.clear()
	G.gore.clear()
	for s: Dictionary in [G.places.shops[0], G.places.shops[2], G.places.shops[-1]]:
		c.look_at_from_position(s.xf * Vector3(2, 1.8, s.d / 2 - 1), s.xf * Vector3(-1, 1, -3))
		await _load_step(97)
	stage.queue_free()
	for d: String in G.fx.decals:
		for k in 4: G.fx.decals[d][0].set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -40, 0)))
	for t in G.gore.screen: t.modulate.a = 0.0
	G.player.trauma = 0.0
	G.city.tod = was
	G.city.update_sky()
	G.cam = pc
	pc.make_current()
	G.player.set_physics_process(true); G.player.set_process(true)
	G.ui.visible = hud
	await _load_step(100)
	AudioServer.set_bus_mute(0, false)

func _loop(n: String, v: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = G.snd(n)
	p.bus = "Ambient"
	p.volume_db = v
	p.process_mode = PROCESS_MODE_ALWAYS
	p.autoplay = true
	add_child(p)
	return p

func _inputs() -> void:
	var keys := {fwd = [KEY_W], back = [KEY_S], left = [KEY_A], right = [KEY_D], jump = [KEY_SPACE], sprint = [KEY_SHIFT], crouch = [KEY_CTRL, KEY_C], reload = [KEY_R], use = [KEY_F], view = [KEY_V], menu = [KEY_Q, KEY_TAB], undo = [KEY_Z], fly = [KEY_N], torch = [KEY_L], grenade = [KEY_G], horn = [KEY_H], rotate = [KEY_E], last = [KEY_X], silencer = [KEY_B], optic = [KEY_T], fire = [-MOUSE_BUTTON_LEFT], aim = [-MOUSE_BUTTON_RIGHT]}
	for a: String in keys:
		if InputMap.has_action(a): continue
		InputMap.add_action(a, 0.3)
		for k: int in keys[a]:
			var e: InputEvent
			if k < 0:
				e = InputEventMouseButton.new(); e.button_index = -k
			else:
				e = InputEventKey.new(); e.physical_keycode = k
			InputMap.action_add_event(a, e)

func apply_quality(q: int) -> void:
	var s := G.city.sun
	s.shadow_enabled = q > 0
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL if q == 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q < 3 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	s.directional_shadow_max_distance = [0.0, 50.0, 100.0, 170.0][q]
	G.city.env.glow_enabled = q >= 2
	G.city.env.glow_intensity = 0.5
	G.city.env.glow_bloom = 0.04
	G.city.env.glow_hdr_threshold = 1.1
	G.city.set_range([0.5, 0.75, 1.0, 1.6][q])
	G.player.cam.far = [420.0, 800.0, 1600.0, 2200.0][q]

func _parked() -> void:
	for b: Vector2i in G.city.blocks:
		if G.city.blocks[b] != "parking": continue
		var c := G.city.block_c(b)
		for r in 3:
			for i in 14:
				if randf() < 0.34:
					var car := Car.make(["sedan", "suv", "sports", "pickup", "van", "sedan", "taxi"].pick_random())
					car.position = c + Vector3(-22.2 + i * 3.2, City.WALK + 0.01, -20 + r * 20)
					car.rotation.y = PI if randf() < 0.5 else 0.0
					car.freeze = true
					car.set_meta("parked", true)
					add_child(car)

func _ped(init := false) -> void:
	var pp := G.player.global_position
	var home := Vector2i(int((pp.x + City.HALF) / City.PITCH), int((pp.z + City.HALF) / City.PITCH))
	for k in 40:
		var b := (home + Vector2i(randi_range(-1, 1), randi_range(-1, 1))).clampi(0, City.N - 1)
		var n := randi() % 4
		var c := G.city.block_c(b)
		var e := City.PITCH / 2 - City.ROAD - 2.6
		var a: Vector2 = NPCBody.CORN[n]; var z: Vector2 = NPCBody.CORN[(n + 1) % 4]
		var q := a.lerp(z, randf()) * e
		var p := c + Vector3(q.x, City.WALK, q.y)
		var ds := p.distance_to(pp)
		if ds > (70.0 if init else 82.0) or ds < (8.0 if init else 40.0): continue
		var hid := not G.ray(pp + Vector3.UP * 1.6, p + Vector3.UP * 1.6, G.WORLD).is_empty()
		if hid and k < 26: continue
		if not init and ds < 54 and G.cam.is_position_in_frustum(p + Vector3.UP) and not hid: continue
		var o := NPCBody.make("civ")
		o.position = p
		var tn := 1 if randf() < 0.5 else -1
		o.set_block(b, (n + 1) % 4 if tn == 1 else n, tn)
		add_child(o)
		o.reset_physics_interpolation()
		var r := randf()
		if r < 0.26 and G.world.peds > 3:
			var w := NPCBody.make("civ")
			var yw := randf() * TAU
			w.position = p + Vector3(sin(yw), 0, cos(yw)) * randf_range(0.95, 1.2)
			w.set_block(b, o.ci, tn)
			add_child(w)
			w.reset_physics_interpolation()
			o.chat_with(w)
		elif r < 0.4: o.relax()
		elif r < 0.68:
			var nb := G.city.benches.size() * 2
			var i0 := randi() % nb
			for j in nb:
				var i := (i0 + j) % nb
				if G.city.seats.has(i) or G.city.benches[i / 2].origin.distance_to(p) > 45.0: continue
				o.sit(i); o.global_position = o.goal; o.reset_physics_interpolation(); break
		return

func _traffic(init := false, resp := false) -> void:
	var pp := G.player.global_position
	for k in 14:
		var a := Vector2i(randi() % (City.N + 1), randi() % (City.N + 1))
		var d: Vector2i = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN].pick_random()
		var b := a + d
		if b.x < 0 or b.y < 0 or b.x > City.N or b.y > City.N: continue
		var s := randf_range(0, 45)
		var l := randi() % 2
		var p := Vector3(G.city.road_pos(a.x), 0, G.city.road_pos(a.y)) + Vector3(d.x, 0, d.y) * (9.5 + s) + Vector3(-d.y, 0, d.x) * City.LANES[l]
		var ds := p.distance_to(pp)
		if ds > 150 or ds < (22.0 if init else 80.0): continue
		if not init and ds < 130 and G.cam.is_position_in_frustum(p + Vector3.UP): continue
		if G.cars.any(func(c: Car) -> bool: return c.global_position.distance_squared_to(p) < 120.0): continue
		var id: String = "police" if resp else ["sedan", "sedan", "taxi", "suv", "suv", "pickup", "van", "sports", "bus", "police"][randi() % 10]
		if id == "police" and not resp and randf() < 0.5: id = "sedan"
		var c := Car.make(id)
		if id == "van" and randf() < 0.4 and not G.cars.any(func(x: Car) -> bool: return x.has_meta("armored")):
			c.set_meta("armored", true)
			c.d = c.d.duplicate(); c.d.name = "Armoured Truck"; c.d.hp = 330; c.hp = 330.0
			c.paint_mat.set_shader_parameter("paint", Color(0.12, 0.16, 0.14))
			for sd: float in [-1.0, 1.0]:
				var tx := Label3D.new(); tx.text = "ARMOURED CASH"; tx.font = load("res://fonts/BarlowCondensed-Bold.ttf"); tx.font_size = 64; tx.pixel_size = 0.0045; tx.outline_size = 0; tx.modulate = Color(0.95, 0.8, 0.35)
				tx.position = Vector3(sd * (c.size.x / 2 + 0.02), 1.35, 0.9); tx.rotation.y = sd * PI / 2; tx.visibility_range_end = 60.0
				c.add_child(tx)
		c.resp = resp
		c.crew = 2 if resp else 0
		add_child(c)
		c.setup_ai(a, d, l if id != "bus" else 1, s)
		return

func bail_out(c: Car) -> void:
	if c.dead: return
	var o := NPCBody.make("civ" if c.id != "police" else "cop")
	o.position = c.global_position - c.global_basis.x * (c.size.x / 2 + 0.6) + Vector3.UP * 0.1
	add_child(o)
	o.reset_physics_interpolation()
	if o.role == "civ": o.flee_from(c.global_position + c.global_basis.x)
	else: G.crime(1.0)

func unload(c: Car) -> void:
	for s: float in [-1.0, 1.0]:
		var o := NPCBody.make("swat" if G.wanted >= 3 else "cop")
		o.position = c.global_position + c.global_basis.x * s * (c.size.x / 2 + 0.6) + Vector3.UP * 0.1
		o.set_meta("resp", true)
		add_child(o)
		o.reset_physics_interpolation()
	c.crew = 0
	c.occupied = false
	G.play3("door", c.global_position, 0, 7)
	c.park()

func add_corpse(n: NPCBody) -> void:
	corpses.append(n)
	while corpses.size() > 12:
		var o = corpses.pop_front()
		if is_instance_valid(o): o.queue_free()

func drop_gun(id: String, p: Vector3) -> void:
	var g := Gun.make(id)
	var h := G.ray(p, p + Vector3.DOWN * 4, G.WORLD)
	g.position = (h.position if h else p) + Vector3.UP * 0.035
	g.rotation = Vector3(0, randf() * TAU, PI / 2)
	add_child(g)
	drops.append(g)
	if drops.size() > 12:
		var o = drops.pop_front()
		if is_instance_valid(o): o.queue_free()

var bills: Array[MeshInstance3D] = []
var _bill: Mesh
func drop_cash(n: int, p: Vector3, stolen: bool) -> void:
	if not _bill:
		var b := BoxMesh.new(); b.size = Vector3(0.17, 0.035, 0.08)
		var mt := StandardMaterial3D.new(); mt.albedo_color = Color(0.2, 0.42, 0.2); mt.emission_enabled = true; mt.emission = Color(0.06, 0.2, 0.07); mt.roughness = 0.8
		b.material = mt; _bill = b
	var h := G.ray(p, p + Vector3.DOWN * 5, G.WORLD)
	for i in clampi(n / 60, 1, 4):
		var m := MeshInstance3D.new(); m.mesh = _bill
		m.position = (h.position if h else p) + Vector3(randf_range(-0.14, 0.14) if i else 0.0, 0.02 + i * 0.03, randf_range(-0.14, 0.14) if i else 0.0)
		m.rotation.y = randf() * TAU
		m.visibility_range_end = 60.0
		m.set_meta("n", n if i == 0 else 0); m.set_meta("hot", stolen)
		add_child(m)
		bills.append(m)
	while bills.size() > 60: bills.pop_front().queue_free()

func _gang() -> void:
	var pp := G.player.global_position
	for k in 50:
		var b := Vector2i(randi() % City.N, randi() % City.N)
		var n := randi() % 4
		var p := G.city.block_c(b) + Vector3(NPCBody.CORN[n].x, 0, NPCBody.CORN[n].y) * (City.PITCH / 2 - City.ROAD - 2.6) + Vector3.UP * City.WALK
		var ds := p.distance_to(pp)
		if ds > 90.0 or ds < 38.0 or ds < 75.0 and G.cam.is_position_in_frustum(p + Vector3.UP): continue
		var gi := int(b.x + b.y > 6)
		if randf() < 0.22: gi = 1 - gi
		var boss: NPCBody
		for i in randi_range(3, 4):
			var o := NPCBody.make("gang")
			o.gang = gi
			o.position = p + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1))
			o.set_block(b, (n + 1) % 4, 1)
			o.set_meta("slot", i - 1)
			if boss: o.lead = boss
			else: boss = o; o.lead = o
			add_child(o)
			o.reset_physics_interpolation()
		return

func rocket(p: Vector3, d: Vector3, who: Node) -> void:
	var m := MeshInstance3D.new()
	var s := G.scene("res://assets/guns/rpg.glb")
	var r: Node3D = s.find_child("rocket", true, false)
	r.owner = null
	s.remove_child(r)
	s.free()
	r.position = Vector3(0, 0, 0.4)
	m.add_child(r)
	G.gun_mats(m, "rpg")
	add_child(m)
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	m.look_at_from_position(p, p + d)
	rockets.append({n = m, d = d, v = 28.0, t = 6.0, who = who})

func throw_grenade() -> void:
	var b := RigidBody3D.new()
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.045; sm.height = 0.11; sm.radial_segments = 12; sm.rings = 6
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color(0.1, 0.13, 0.06)
	mt.roughness = 0.6
	sm.material = mt
	mi.mesh = sm
	b.add_child(mi)
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 0.06
	cs.shape = sp
	b.add_child(cs)
	b.mass = 0.5
	b.collision_layer = 0
	b.collision_mask = G.WORLD | G.CAR | G.PROP | G.NPC
	b.angular_damp = 2
	b.continuous_cd = true
	b.position = G.cam.global_position - G.cam.global_basis.z * 0.6
	b.linear_velocity = -G.cam.global_basis.z * 17 + Vector3.UP * 3 + G.player.velocity * 0.5
	add_child(b)
	G.play2("swing", -5)
	nades.append({n = b, t = 2.6})

func _process(dt: float) -> void:
	for i in range(rockets.size() - 1, -1, -1):
		var r := rockets[i]
		var n: Node3D = r.n
		r.v = minf(r.v + dt * 130, 85)
		r.t -= dt
		var to: Vector3 = n.global_position + r.d * r.v * dt
		var h := G.ray(n.global_position, to, G.WORLD | G.CAR | G.PROP | G.NPC)
		G.fx.smoke.add(n.global_position, Vector3(randf_range(-0.3, 0.3), 0.3, randf_range(-0.3, 0.3)), 1.1, 0.15, 0.9, Color(0.75, 0.75, 0.75, 0.5), 1)
		G.fx.fire.add(n.global_position - r.d * 0.3, Vector3.ZERO, 0.12, 0.5, 0.1, Color(1, 0.6, 0.2, 1))
		n.global_position = to
		if h or r.t < 0:
			rockets.remove_at(i)
			n.queue_free()
			G.explode(h.position - r.d * 0.3 if h else to, 260.0, 8.5, r.who if is_instance_valid(r.who) else null)
	for i in range(nades.size() - 1, -1, -1):
		nades[i].t -= dt
		if nades[i].t < 0:
			var p: Vector3 = nades[i].n.global_position
			nades[i].n.queue_free()
			nades.remove_at(i)
			G.explode(p + Vector3.UP * 0.2, 190.0, 8.0, G.player)
	for g in drops.duplicate():
		if g.global_position.distance_squared_to(G.player.global_position) < 2.2 and G.player.alive and not G.player.car:
			var had: bool = G.player.guns.has(g.id)
			drops.erase(g)
			G.player.give(g.id, false)
			G.play2("pickup")
			G.notify(("Ammo: " if had else "Picked up ") + Data.GUNS[g.id].name)
			g.queue_free()
	for i in range(bills.size() - 1, -1, -1):
		var b := bills[i]
		if b.global_position.distance_squared_to(G.player.global_position) < 2.4 and G.player.alive and not G.player.car:
			bills.remove_at(i)
			if b.get_meta("n") > 0: G.earn(b.get_meta("n"), b.get_meta("hot"))
			b.queue_free()
	var blink := fmod(Time.get_ticks_msec() / 1000.0, 0.5) < 0.25
	var alarm := 6.0 if G.wanted > 0 or G.player.siren else 0.05
	RenderingServer.global_shader_parameter_set("blink", Vector2(alarm if blink else 0.05, 0.05 if blink else alarm))
	rain_s.volume_db = lerpf(rain_s.volume_db, -8.0 if G.world.weather == 2 else -80.0, dt)
	wind.volume_db = -24.0 + clampf(G.cam.global_position.y / 10.0, 0, 14)

func _physics_process(dt: float) -> void:
	var pp := G.player.global_position
	traffic_t -= dt
	if traffic_t < 0:
		traffic_t = 0.4
		var n := 0; var rc := 0
		for c: Car in G.cars.duplicate():
			var ds := c.global_position.distance_to(pp)
			if c.ai:
				if ds > (260.0 if c.resp else 180.0): c.queue_free()
				elif c.resp:
					rc += 1
					if c.stuck > 4.0 and ds > 45.0 and not G.cam.is_position_in_frustum(c.global_position): c.queue_free(); rc -= 1; continue
					for o: Car in G.cars:
						if o.ai and not o.resp and o.global_position.distance_squared_to(c.global_position) < 900.0: o.fear = maxf(o.fear, 1.2)
					if G.wanted == 0: c.resp = false
				else: n += 1
			elif ds > 160 and not c.has_meta("parked") and not c in G.spawned and c.driver == null: c.queue_free()
		if n < G.world.cars: _traffic()
		elif n > G.world.cars + 2:
			for c in G.cars:
				if c.ai and not c.resp and not G.cam.is_position_in_frustum(c.global_position): c.queue_free(); break
		resp_t -= 0.4
		if G.wanted > 0 and G.world.police and rc < [0, 1, 2, 2, 3, 3][G.wanted] and resp_t < 0 and G.unseen() < 4.0:
			var cops := G.npcs.filter(func(x: NPCBody) -> bool: return x.role == "cop").size()
			if cops < 2 + G.wanted:
				_traffic(false, true)
				resp_t = 3.0 if rc == 0 and G.wanted > 1 else 12.0 - G.wanted
	aim_t -= dt
	if aim_t < 0:
		aim_t = 0.15
		if G.player.alive and not G.player.car and G.player.d.dmg > 0 and (G.player.ads > 0.3 or G.player.shot_t > 0.0 and G.player.d.kind != "melee"):
			var h := G.player.look(11.0)
			if h and h.collider is NPCBody:
				var o: NPCBody = h.collider
				if o.role == "civ": o.surrender(pp)
				elif o.gang >= 0 and not o.mad:
					o.warn += 0.6
					if o.warn > 4.0: o.rally(G.player)
					elif o.warn > 0.5: G.say(o, "vm_gang", 3.0, 2.5)
	ped_t -= dt
	if ped_t < 0:
		ped_t = 0.3
		var n := 0; var gn := 0
		for o: NPCBody in G.npcs.duplicate():
			var ds := o.global_position.distance_to(pp)
			if not o.pinned and o.role == "civ":
				if ds > 105: o.queue_free()
				else: n += 1
			elif o.gang >= 0:
				if ds > 125: o.queue_free()
				elif o.lead == o: gn += 1
				elif not is_instance_valid(o.lead) or not o.lead.alive: o.lead = o
			elif o.has_meta("resp") and ds > 150: o.queue_free()
		gang_t -= 0.3
		if gn < G.world.gangs and gang_t < 0: gang_t = 5.0; _gang()
		if n < G.world.peds:
			_ped()
			if n < G.world.peds * 0.75: ped_t = 0.1
		elif n >= G.world.peds and randf() < 0.3:
			for q in 6:
				var o: NPCBody = G.npcs.pick_random()
				if o.role != "civ" or o.pinned or o.state not in ["walk", "idle", "sit"] or o.global_position.distance_to(pp) < 40.0 or G.ray(pp + Vector3.UP * 1.6, o.global_position + Vector3.UP * 1.6, G.WORLD).is_empty(): continue
				o.queue_free(); break
		if n > G.world.peds + 1:
			for o in G.npcs:
				if o.role == "civ" and not o.pinned and not G.cam.is_position_in_frustum(o.global_position): o.queue_free(); break
		for i in range(corpses.size() - 1, -1, -1):
			if not is_instance_valid(corpses[i]): corpses.remove_at(i); continue
			var o := corpses[i]
			o.dead_t += 0.3
			if o.dead_t > 45 or (o.dead_t > 12 and o.center().distance_to(G.cam.global_position) > 90): corpses.erase(o); o.queue_free()
	cop_t -= dt
	if cop_t < 0:
		cop_t = 1.0
		if G.world.police and G.wanted == 0:
			for o in G.npcs:
				if o.gang < 0 or o.hot <= 0.0: continue
				for c in G.cars:
					if c.id == "police" and c.ai and c.global_position.distance_to(o.global_position) < 45.0: unload(c); c.ai = false; break
				break
		if not G.world.police and G.wanted: G.wanted = 0; G.heat = 0
		if G.wanted > 0:
			var seen := G.npcs.any(func(x: NPCBody) -> bool: return x.role == "cop" and x.see and x.target == G.player)
			if seen: G.last_crime = Time.get_ticks_msec() / 1000.0; G.seen_pos = pp
			if G.unseen() > 9.0: G.cool(1, "You lost the cops")

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("undo") and G.player.input_ok(): G.undo()
	if e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_F3: G.cfg.show_fps = not G.cfg.show_fps; G.save_cfg()
		if e.keycode == KEY_F12:
			DirAccess.make_dir_recursive_absolute("user://screenshots")
			get_viewport().get_texture().get_image().save_png("user://screenshots/%d.png" % int(Time.get_unix_time_from_system()))
			G.notify("Screenshot saved")
