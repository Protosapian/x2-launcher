class_name Weapon extends View
const RAIL := .0819
const SCOPE_LAYERS := 1
signal fired(from: Vector3, dir: Vector3, g: Dictionary)
signal ejected(xf: Transform3D, id: String, live: bool)
var id := ""
var g := {}
var ammo := {}
var chamber := {}
var mode := {}
var zero := {}
var jam := false
var act := ""
var act_t := 0.
var act_speed := 1.
var ev := []
var cool := 0.
var cyc := 1.
var need_pump := false
var ads := 0.
var raised := 0.
var low_block := 0.
var want_ads := false
var trigger := false
var trigger_was := false
var raise_hold := 0.
var tube_stop := false
var pull := 0.
var lag := Vector2.ZERO
var lag_v := Vector2.ZERO
var sway := Vector2.ZERO
var sway_t := 0.
var sway_amt := .3
var bob := Vector3.ZERO
var tilt := 0.
var rec := Vector3.ZERO
var rec_v := Vector3.ZERO
var cam_v := Vector2.ZERO
var shake := 0.
var sprint := 0.
var drop := 0.
var move := 0.
var walk_t := 0.
var shell: MeshInstance3D
var rng := RandomNumberGenerator.new()
var sight := {}
var optic := 0
var optics := {}
var lens: ShaderMaterial
var scope_view: SubViewport
var scope_cam: Camera3D
var zoom := 0
var low_x: Transform3D
var up_x: Transform3D
var high_x: Transform3D
var hold := 1
var high := 0.
var ads_x: Transform3D
var run_x: Transform3D

func equip(n: String) -> void:
	for c in get_children():
		remove_child(c)
		c.free()
	parts.clear()
	id = n
	g = Guns.D[n]
	setup(n)
	anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if not ammo.has(n):
		ammo[n] = g.mag
		chamber[n] = true
		mode[n] = 0
		zero[n] = 0
	shell = null
	if g.has("shell"):
		var q: Node = load("res://a/guns/%s.glb" % g.shell[0]).instantiate()
		shell = q.find_children("*", "MeshInstance3D", true, false)[0]
		shell.owner = null
		shell.get_parent().remove_child(shell)
		q.free()
		shell.name = "shell" if n == "m870" else "round"
		gun.add_child(shell)
		shell.visible = false
	lens = null
	if g.has("scope"):
		mount_scope()
	sight = {}
	if n == "m4":
		mount()
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.layers = 2
		m.extra_cull_margin = 1.
	jam = false
	act = ""
	need_pump = false
	poses()
	drop = 1.
	raised = 0.
	ads = 0.
	if anim.has_animation("draw"):
		play_act("draw", 1.25)
	else:
		Sfx.play("draw", -8.)
		anim.play("idle")

func mount() -> void:
	optics.clear()
	for o: Array in [["holo", -.062, .0497, .0102, Vector2(.0374, .0289), .0150, .0010, .0038], ["reflex", -.04, .0432, -.042, Vector2(.042, .029), 0., .0017, .0107]]:
		var h: Node3D = load("res://a/guns/%s.glb" % o[0]).instantiate()
		h.position = Vector3(0, RAIL - o[7], o[1])
		gun.add_child(h)
		var q := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = o[4]
		q.mesh = qm
		q.position = Vector3(0, o[2], o[3])
		var sm := ShaderMaterial.new()
		sm.shader = load("res://src/sh/reticle.gdshader")
		sm.set_shader_parameter("ring", o[5])
		sm.set_shader_parameter("dot_r", o[6])
		if o[0] == "reflex":
			for m: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
				var bm: StandardMaterial3D = m.mesh.surface_get_material(0)
				if m.name.contains("Glass"):
					bm.albedo_color = Color(.9, .35, .3, .07)
				else:
					bm.albedo_color = Color(.38, .38, .38)
					bm.metallic = .2
					bm.roughness = .7
			sm.set_shader_parameter("col", Color(1., .07, .04))
		q.material_override = sm
		if o[0] == "holo":
			for m: Node3D in h.find_children("*", "MeshInstance3D", true, false):
				m.transform = Transform3D(Basis.from_scale(Vector3.ONE * .85), Vector3.ZERO) * m.transform
		h.add_child(q)
		optics[o[0]] = [h, RAIL - float(o[7]) + float(o[2]), float(o[1]) + float(o[3])]
	set_optic(optic)

func set_optic(i: int) -> void:
	optic = i
	var n: String = ["iron", "holo", "reflex"][i]
	for k: String in optics:
		(optics[k][0] as Node3D).visible = k == n
	(parts.carry as Node3D).visible = i == 0
	sight = {}
	if i > 0:
		var y: float = optics[n][1]
		sight = {"rear": Vector3(0, y, 0), "front": Vector3(0, y, -1), "eye": .13}
	poses()

func mount_scope() -> void:
	var s: Dictionary = g.scope
	scope_view = SubViewport.new()
	scope_view.size = Vector2i(720, 720)
	scope_view.msaa_3d = Viewport.MSAA_2X
	scope_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(scope_view)
	scope_cam = Camera3D.new()
	scope_cam.cull_mask = SCOPE_LAYERS
	scope_cam.near = .4
	scope_cam.far = 2500.
	scope_view.use_hdr_2d = true
	var e: Environment = get_viewport().world_3d.environment
	if e:
		e = e.duplicate()
		e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		e.tonemap_exposure = 1.
		e.glow_enabled = false
		e.adjustment_enabled = false
		e.ssao_enabled = false
		scope_cam.environment = e
	scope_view.add_child(scope_cam)
	scope_cam.current = true
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * float(s.r) * 2.
	q.mesh = qm
	q.position = s.at
	lens = ShaderMaterial.new()
	lens.shader = load("res://src/sh/scope.gdshader")
	lens.set_shader_parameter("view", scope_view.get_texture())
	q.material_override = lens
	gun.add_child(q)

func tick_scope() -> void:
	var live := ads > .25
	scope_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if live else SubViewport.UPDATE_DISABLED
	lens.set_shader_parameter("on", smoothstep(.45, .9, ads))
	if live:
		var half := atan(float(g.scope.r) / float(g.eye)) / float(g.scope.zoom[zoom])
		scope_cam.fov = rad_to_deg(half) * 2.
		var x := gun.global_transform.orthonormalized()
		scope_cam.global_transform = Transform3D(x.basis, x * (g.scope.at as Vector3 * float(g.big)) - x.basis.z * .35)

func next_sight() -> void:
	if g.has("scope"):
		zoom = 1 - zoom
		Sfx.play("switch", -6., 1.2)
	if id == "m4" and act == "":
		drop = .55
		Sfx.play("switch", -3., .8)
		set_optic((optic + 1) % 3)

func poses() -> void:
	var rear: Vector3 = sight.get("rear", g.rear)
	var front: Vector3 = sight.get("front", g.front)
	var b := Basis(Quaternion((front - rear).normalized(), Vector3.FORWARD))
	var k: float = g.big
	ads_x = Transform3D(b, Vector3(0, 0, -float(sight.get("eye", g.eye))) - b * rear * k)
	var pistol: bool = g.kind == "pistol"
	var o := Vector3(.045, -.05, -.02) if pistol else Vector3(.056, -.042, -.03)
	up_x = Transform3D(Basis.from_euler(Vector3(.02, .065, -.03)), ads_x.origin + o)
	up_x.origin.z = minf(up_x.origin.z, -.2)
	var dy: float = (.058 - g.bore) * k
	low_x = Transform3D(Basis.from_euler(Vector3(-.36, .2, .04) if pistol else Vector3(-.23, .62, .28)), Vector3(.055, -.135, -.40) if pistol else Vector3(.105, -.20 + dy, -.285))
	high_x = Transform3D(Basis.from_euler(Vector3(.85, .22, -.06) if pistol else Vector3(.92, .30, .10)), Vector3(.055, -.115, -.33) if pistol else Vector3(.10, -.245 + dy * .5, -.27))
	run_x = Transform3D(Basis.from_euler(Vector3(-.75, .35, .1) if pistol else Vector3(-.12, .95, .5)), Vector3(.07, -.25, -.33) if pistol else Vector3(.12, -.235 + dy, -.31))

func play_act(n: String, speed := -1.) -> void:
	act = n
	act_t = 0.
	act_speed = float(g.speed) if speed < 0. else speed
	ev = (g.ev as Dictionary).get(n, []).duplicate()
	anim.play(n, .13 if n != "draw" else 0.)

func busy() -> bool:
	return act != "" and act != "draw"

func manual() -> bool:
	return not (g.modes as Array).has("SEMI")

func cycle_act() -> String:
	return "pump" if id == "m870" else "bolt"

func reload() -> void:
	if act != "":
		return
	if jam or (not chamber[id] and ammo[id] > 0 and not manual()):
		if anim.has_animation("charge"):
			play_act("charge", 1.35)
		else:
			cyc = 0.
			jam = false
			chamber[id] = ammo[id] > 0
			ammo[id] = maxi(ammo[id] - 1, 0)
			Sfx.play("slide_back", -5.)
		return
	if g.has("single"):
		if ammo[id] < g.mag:
			tube_stop = false
			play_act("reload_start")
		elif not chamber[id]:
			play_act(cycle_act())
		return
	if ammo[id] >= g.mag:
		if manual() and not chamber[id]:
			play_act(cycle_act())
		return
	play_act("reload" if chamber[id] or manual() else "reload_empty")

func check() -> void:
	if act == "" and anim.has_animation("check"):
		play_act("check", 1.5)

func next_mode() -> void:
	if (g.modes as Array).size() > 1 and act == "":
		mode[id] = (mode[id] + 1) % (g.modes as Array).size()
		Sfx.play("switch", -4.)

func do_event(e: String) -> void:
	match e:
		"@mag":
			ammo[id] = g.mag
		"@chamber":
			jam = false
			need_pump = false
			if not chamber[id] and ammo[id] > 0:
				chamber[id] = true
				ammo[id] -= 1
			elif act == "charge" and ammo[id] > 0:
				ammo[id] -= 1
		"@shell":
			ammo[id] = mini(ammo[id] + 1, g.mag)
		"@eject":
			if manual() and not need_pump:
				return
			if manual():
				need_pump = false
				ejected.emit(gun.global_transform * Transform3D(Basis(), g.eject), id, false)
			elif chamber[id]:
				ejected.emit(gun.global_transform * Transform3D(Basis(), g.eject), id, true)
		_:
			Sfx.play(e, -5., rng.randf_range(.96, 1.04))

func finish() -> void:
	match act:
		"reload_start", "reload_loop":
			if ammo[id] < g.mag and not tube_stop:
				play_act("reload_loop")
				return
			if not chamber[id] or id == "mosin":
				play_act("reload_end")
				return
		"reload":
			if manual() and not chamber[id]:
				play_act("bolt")
				return
	act = ""
	anim.play("idle", .22)

func shoot() -> void:
	chamber[id] = false
	cool = 60. / float(g.rpm)
	cyc = 0.
	pull = 1.
	var aim := global_transform.orthonormalized()
	var mz: Vector3 = gun.global_transform * (g.muzzle as Vector3)
	var rig: Node3D = get_parent()
	var z: float = (g.zero as Array)[zero[id]]
	var tz := z / float(g.v) * (1. + float(g.k) * z * .5)
	var eye := rig.global_position
	var fwd := -(rig.global_transform.basis * Basis.from_euler(Vector3(sway.y + lag.y, sway.x + lag.x, 0))).z
	var hip := (aim.basis * gun.transform.basis * Vector3.FORWARD).normalized()
	var target := eye + fwd * z + Vector3.UP * (4.9 * tz * tz)
	var dir := (target - mz).normalized().slerp((eye + fwd.slerp(hip, .35) * z - mz).normalized(), 1. - ads)
	dir = dir.rotated(rig.global_basis.x, rec.x * .35 * ads)
	fired.emit(mz, dir, g)
	Sfx.play("%s_%d" % [id, rng.randi() % 4], -3., rng.randf_range(.97, 1.03))
	var w := .85 if ads > .6 else 1.
	var kick: Vector2 = g.kick
	cam_v += Vector2(deg_to_rad(kick.x) * rng.randf_range(.8, 1.15), deg_to_rad(kick.y) * rng.randf_range(-1., .8)) * w
	rec_v += Vector3(deg_to_rad(float(g.rise)) * rng.randf_range(.85, 1.2) * 36., deg_to_rad(rng.randf_range(-.6, .6)) * 32., float(g.back) * 42.)
	shake = minf(shake + kick.x * .28, 1.8)
	if manual():
		need_pump = true
		return
	ejected.emit(gun.global_transform * Transform3D(Basis(), g.eject), id, false)
	if rng.randf() < .0022:
		jam = true
		return
	if ammo[id] > 0:
		ammo[id] -= 1
		chamber[id] = true

func spring(x: Vector3, v: Vector3, k: float, c: float, dt: float) -> Array:
	var n := ceili(dt / .004)
	var h := dt / n
	for i in n:
		v += (-k * x - c * v) * h
		x += v * h
	return [x, v]

func tick(dt: float) -> void:
	cool -= dt
	if act != "":
		act_t += dt * act_speed
		while not ev.is_empty() and act_t >= float(ev[0][0]):
			var e: String = ev.pop_front()[1]
			do_event(e)
	anim.advance(dt * (act_speed if act != "" else 1.))
	if act != "" and (not anim.is_playing() or act_t >= anim.get_animation(act).length):
		finish()
	if act.begins_with("reload_") and g.has("single") and trigger:
		tube_stop = true
	if shell:
		if id == "m870":
			shell.visible = act in ["reload_start", "reload_loop"] and not (act == "reload_start" and act_t > 1.1 and act_t < 1.3)
		else:
			shell.visible = act == "reload_loop" and act_t > float(g.shell[1]) and act_t < float(g.shell[2])
	var press := trigger and not trigger_was
	trigger_was = trigger
	if trigger or need_pump:
		raise_hold = .5
	raise_hold -= dt
	var up := want_ads or raise_hold > 0. or busy() or hold == 1
	if sprint > .5 or low_block > .5:
		up = busy()
	high = move_toward(high, 1. if hold == 2 and sprint < .5 else 0., dt / (.3 * float(g.weight)))
	drop = move_toward(drop, 0., dt / .38)
	raised = move_toward(raised, 1. if up else 0., dt / (.24 * float(g.weight)))
	ads = move_toward(ads, 1. if want_ads and not busy() and sprint < .5 and low_block < .5 and raised > .55 else 0., dt / (.2 * float(g.weight)))
	if act == "" and cool <= 0.:
		if need_pump:
			if not trigger or cool < -.25:
				play_act(cycle_act())
		elif raised > .93 and (press or (trigger and (g.modes as Array)[mode[id]] == "AUTO")):
			if chamber[id] and not jam:
				shoot()
			elif press:
				Sfx.play("dry", -6.)
	pull = move_toward(pull, 1. if trigger and raised > .8 and act == "" else 0., dt * 14.)
	if parts.has("trigger"):
		(parts.trigger as Node3D).rotation.x += -pull * .28
	cyc = minf(cyc + dt / (.085 if id != "akm" else .1), 1.)
	var off := sin(cyc * PI) if cyc < 1. else 0.
	for p: String in g.cycle:
		(parts[p] as Node3D).position.z += float(g.cycle[p]) * off
	if act == "" and (jam or (not chamber[id] and ammo[id] == 0)):
		for p: String in (g.cycle if jam else g.lock):
			(parts[p] as Node3D).position.z += float(g.cycle[p]) * (.45 if jam else 1.) * smoothstep(0., .5, cyc) - float(g.cycle[p]) * off
	elif act == "reload_empty" and act_t < float(g.get("hold_open", 0.)):
		(parts.bolt as Node3D).position.z = maxf((parts.bolt as Node3D).position.z, float(g.lock.bolt))
	var rk := 250. / float(g.weight)
	var s := spring(rec, rec_v, rk, 2.1 * sqrt(rk), dt)
	rec = s[0]
	rec_v = s[1]
	var l := spring(Vector3(lag.x, lag.y, 0), Vector3(lag_v.x, lag_v.y, 0), 120., 17., dt)
	lag = Vector2(l[0].x, l[0].y).limit_length(.075)
	lag_v = Vector2(l[1].x, l[1].y)
	sway_t += dt
	var a := deg_to_rad(sway_amt)
	sway = Vector2(sin(sway_t * .83) + .55 * sin(sway_t * 1.93 + 1.2) + .16 * sin(sway_t * 5.7), .9 * sin(sway_t * 1.31 + .4) + .5 * sin(sway_t * 2.47) + .16 * sin(sway_t * 6.9 + 2.)) * a * .55
	place()

func ease_(x: float) -> float:
	return x * x * (3. - 2. * x)

func place() -> void:
	var t := low_x.interpolate_with(high_x, ease_(high)).interpolate_with(run_x, ease_(sprint))
	t = t.interpolate_with(up_x, ease_(raised))
	t = t.interpolate_with(ads_x, ease_(ads))
	var arc := sin(raised * PI) * .02 * (1. - ads)
	t.origin += Vector3(0, -arc, 0)
	t.origin += Vector3(0, -.32, .06) * ease_(drop)
	t.basis = Basis.from_euler(Vector3(-.7 * ease_(drop), 0, 0)) * t.basis
	if low_block > 0.:
		t.origin += Vector3(0, -.03, .08) * low_block
		t.basis = Basis.from_euler(Vector3(-.35 * low_block, .2 * low_block, 0)) * t.basis
	var free := 1. - ads * .86
	var bx := sin(walk_t) * move
	var by := absf(cos(walk_t)) * move
	t.origin += Vector3(bx * .011, -by * .012, absf(sin(walk_t)) * move * .004) * free * (1. + sprint * 1.8)
	t.basis = Basis.from_euler(Vector3(by * .012, bx * .016, bx * .02 + tilt) * free * (1. + sprint * 1.5)) * t.basis
	var piv := Vector3(.08, -.14, .05)
	var rb := Basis.from_euler(Vector3(rec.x * lerpf(1., .5, ads), rec.y, rec.y * .8))
	t.origin = piv + rb * (t.origin - piv) + Vector3(0, 0, rec.z)
	t.basis = rb * t.basis
	var ab := Basis.from_euler(Vector3(sway.y + lag.y, sway.x + lag.x, 0))
	transform = Transform3D(ab * t.basis, ab * t.origin).scaled_local(Vector3.ONE * float(g.big))
	if lens:
		tick_scope()
