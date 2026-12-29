extends Node

const WORLD := 1
const PLAYER := 2
const NPC := 4
const CAR := 8
const PROP := 16
const RAG := 32
const SOLID := WORLD | CAR | PROP

var main: Node3D
var city: City
var player: Player
var fx: FX
var gore: Gore
var ui: UI
var places: Places
var shooter: Node
var cash := 0
var loot := 0
var cam: Camera3D

var cfg := {quality = 2, scale = 1.0, vsync = true, fps_cap = 0, fov = 80.0, sens = 1.0, master = 0.8, sfx = 1.0, ambient = 0.6, invert = false, show_fps = false, blood = true, fullscreen = true, auto = true}
var world := {god = false, ammo = false, police = true, ignore = false, gangs = 2, paid = false, peds = 55, cars = 24, parked = 26, gravity = 1.0, timescale = 1.0, day_len = 20.0, freeze_time = false, weather = 0}

var npcs: Array[NPCBody] = []
var cars: Array[Car] = []
var spawned: Array[Node] = []
var wanted := 0
var heat := 0.0
var seen_pos := Vector3.ZERO
var cases := []
var jobs: Jobs
var last_crime := -100.0
var kills := 0
var mats := {}
var _snd := {}
var _pool3: Array[AudioStreamPlayer3D] = []
var _pool2: Array[AudioStreamPlayer] = []
var _scenes := {}
var rng := RandomNumberGenerator.new()

const MATS := {
	metal = [Color(0.085, 0.087, 0.094), 0.85, 0.4], steel = [Color(0.36, 0.37, 0.39), 1.0, 0.3], poly = [Color(0.055, 0.055, 0.058), 0.0, 0.62],
	rubber = [Color(0.02, 0.02, 0.02), 0.0, 0.88], wood = [Color(0.24, 0.095, 0.035), 0.0, 0.42], brass = [Color(0.72, 0.5, 0.2), 1.0, 0.3],
	lens = [Color(0.02, 0.05, 0.09), 0.6, 0.05], olive = [Color(0.13, 0.14, 0.075), 0.1, 0.6], red = [Color(0.6, 0.02, 0.02), 0.0, 0.4],
	white = [Color(0.7, 0.7, 0.7), 0.0, 0.45], dark = [Color(0.008, 0.008, 0.009), 0.2, 0.7],
}

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	rng.randomize()
	AudioServer.add_bus(1); AudioServer.set_bus_name(1, "SFX")
	AudioServer.add_bus(2); AudioServer.set_bus_name(2, "Ambient")
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)
	for f in ResourceLoader.list_directory("res://assets/snd"):
		if f.ends_with(".ogg"):
			var k := f.get_basename()
			_snd[k] = load("res://assets/snd/" + f)
			var b := k.rsplit("_", true, 1)
			if b.size() == 2 and b[1].is_valid_int(): _snd[b[0]] = _snd.get(b[0], []) + [_snd[k]]
	for n in ["engine", "skid", "wind", "city", "siren", "rain", "spin", "hum", "fire", "heli", "alarm", "drill", "crowd"]:
		_snd[n].loop = true
	for i in 36:
		var p := AudioStreamPlayer3D.new()
		p.bus = "SFX"
		p.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		add_child(p)
		_pool3.append(p)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_pool2.append(p)
	load_cfg()
	var cf := ConfigFile.new()
	if cf.load("user://career.cfg") == OK: cash = cf.get_value("p", "cash", 0); cases = cf.get_value("p", "cases", [])

func load_cfg() -> void:
	var c := ConfigFile.new()
	if c.load("user://settings.cfg") == OK:
		for k in cfg:
			cfg[k] = c.get_value("s", k, cfg[k])
	else:
		var n := RenderingServer.get_video_adapter_name().to_lower()
		if n.contains("intel") and not n.contains("arc") or n.contains("radeon(tm) graphics") or n.contains("vega") and n.contains("radeon(tm)"): cfg.quality = 1

func save_cfg() -> void:
	var c := ConfigFile.new()
	for k in cfg:
		c.set_value("s", k, cfg[k])
	c.save("user://settings.cfg")

func apply_cfg() -> void:
	var q: int = cfg.quality
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	if not cfg.auto: dyn = 1.0
	vp.scaling_3d_scale = cfg.scale * [0.7, 1.0, 1.0, 1.0][q] * dyn
	vp.mesh_lod_threshold = [5.0, 2.5, 1.5, 1.0][q]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 3072, 4096][q], true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if cfg.vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = cfg.fps_cap
	if not OS.has_feature("editor") and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	AudioServer.set_bus_volume_db(0, linear_to_db(cfg.master))
	AudioServer.set_bus_volume_db(1, linear_to_db(cfg.sfx))
	AudioServer.set_bus_volume_db(2, linear_to_db(cfg.ambient))
	if main:
		main.apply_quality(q)

var dyn := 1.0
var dyn_t := 0.0
var dyn_n := 0
var dyn_cap := 1.0
var dyn_up := -100.0
func _process(dt: float) -> void:
	_follow()
	if not cfg.auto or not main or main.loading or get_tree().paused or not get_window().has_focus(): dyn_t = 0.0; dyn_n = 0; return
	dyn_t += dt / Engine.time_scale; dyn_n += 1
	if dyn_t < 2.0: return
	var fps := dyn_n / dyn_t
	var now := Time.get_ticks_msec() / 1000.0
	dyn_t = 0.0; dyn_n = 0
	var hz := DisplayServer.screen_get_refresh_rate()
	var want := minf(60.0, hz if hz > 20.0 else 60.0)
	if cfg.fps_cap > 0: want = minf(want, cfg.fps_cap)
	var old := dyn
	if fps < want * 0.92 and dyn > 0.55:
		if now - dyn_up < 7.0: dyn_cap = dyn - 0.1
		dyn = maxf(dyn - 0.1, 0.55)
	elif fps > want * 0.985 and dyn < dyn_cap - 0.01 and now - dyn_up > 12.0:
		dyn = minf(dyn + 0.1, dyn_cap)
		dyn_up = now
	if dyn != old: get_viewport().scaling_3d_scale = cfg.scale * [0.7, 1.0, 1.0, 1.0][cfg.quality] * dyn

func snd(n: String) -> AudioStream:
	return _snd[n].pick_random() if _snd[n] is Array else _snd[n]

func shot3(n: String, pos: Vector3) -> void:
	if pos.distance_to(cam.global_position) > 65.0: play3("far", pos, 1.0, 40.0)
	else: play3(n, pos, 1.0, 16.0)

var _said := {}
func say(who: Node3D, k: String, vol := 0.0, gap := 1.2) -> bool:
	var t := Time.get_ticks_msec() / 1000.0
	if t < _said.get(k.get_slice("_", 1), -9.0) + gap or t < _said.get("any", -9.0) + 0.35: return false
	if who.global_position.distance_to(cam.global_position) > 45.0: return false
	_said[k.get_slice("_", 1)] = t; _said.any = t
	var p := play3(voice(who, k.get_slice("_", 1)), who.global_position + Vector3.UP * 1.6, vol, 5.0, 0.0)
	p.pitch_scale = who.pitch if who is NPCBody else 1.0
	_talk.append([who, p, p.stream])
	return true

var _talk := []
func voice(who: Node3D, k: String) -> String:
	return "%s%d_%s" % ["vf" if who is NPCBody and who.fem else "vm", who.vo if who is NPCBody else 0, k]

func hush(who: Node3D) -> void:
	for t: Array in _talk:
		if t[0] == who and t[1].stream == t[2]: t[1].stop()

func _follow() -> void:
	for t: Array in _talk.duplicate():
		if not t[1].playing or t[1].stream != t[2] or not is_instance_valid(t[0]) or not t[0].is_inside_tree(): _talk.erase(t); continue
		t[1].global_position = t[0].global_position + Vector3.UP * 1.6

func play3(n: String, pos: Vector3, vol := 0.0, size := 8.0, pitch := 0.06) -> AudioStreamPlayer3D:
	var best: AudioStreamPlayer3D = _pool3[0]
	for p in _pool3:
		if not p.playing:
			best = p
			break
		if p.get_playback_position() > best.get_playback_position():
			best = p
	best.stream = snd(n)
	best.global_position = pos
	best.volume_db = vol
	best.unit_size = size
	best.max_distance = size * 40.0
	best.pitch_scale = rng.randf_range(1.0 - pitch, 1.0 + pitch) * lerpf(1.0, Engine.time_scale, 0.6)
	best.play()
	return best

func play2(n: String, vol := 0.0, pitch := 0.03) -> void:
	for p in _pool2:
		if not p.playing:
			p.stream = snd(n)
			p.volume_db = vol
			p.pitch_scale = rng.randf_range(1.0 - pitch, 1.0 + pitch)
			p.play()
			return

var _tex := {}
func tex(n: String) -> Texture2D:
	if not _tex.has(n): _tex[n] = load("res://assets/tex/%s" % n)
	return _tex[n]

func scene(path: String) -> Node3D:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path].instantiate()

func held(k: String) -> Mesh:
	var key := "held/" + k
	if mats.has(key): return mats[key]
	var am := ArrayMesh.new()
	if k == "phone":
		var a := BoxMesh.new(); a.size = Vector3(0.074, 0.15, 0.009)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a.get_mesh_arrays())
		var q := QuadMesh.new(); q.size = Vector2(0.066, 0.138); q.center_offset = Vector3(0, 0, 0.0051)
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, q.get_mesh_arrays())
		var m := StandardMaterial3D.new(); m.albedo_color = Color(0.03, 0.03, 0.035); m.roughness = 0.3; am.surface_set_material(0, m)
		var e := StandardMaterial3D.new(); e.albedo_color = Color(0.1, 0.12, 0.16); e.emission_enabled = true; e.emission = Color(0.35, 0.5, 0.75); e.emission_energy_multiplier = 0.7; e.roughness = 0.1; am.surface_set_material(1, e)
	else:
		for c: Array in [[0.04, 0.03, 0.105, 0.0, Color(0.85, 0.83, 0.78)], [0.042, 0.042, 0.012, 0.056, Color(0.09, 0.07, 0.06)], [0.0385, 0.0355, 0.045, -0.002, Color(0.35, 0.2, 0.1)]]:
			var a := CylinderMesh.new(); a.top_radius = c[0]; a.bottom_radius = c[1]; a.height = c[2]; a.radial_segments = 14; a.rings = 1
			var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.append_from(a, 0, Transform3D(Basis(), Vector3(0, c[3], 0)))
			var m := StandardMaterial3D.new(); m.albedo_color = c[4]; m.roughness = 0.7
			st.set_material(m); st.commit(am)
	mats[key] = am
	return am

func surf_mat(src: BaseMaterial3D, kind: String) -> BaseMaterial3D:
	var key := kind + "/" + src.resource_name
	if mats.has(key):
		return mats[key]
	var m: StandardMaterial3D = src.duplicate()
	if kind == "gun" and MATS.has(src.resource_name):
		var d: Array = MATS[src.resource_name]
		m.albedo_color = d[0]
		m.metallic = d[1]
		m.roughness = d[2]
	m.vertex_color_use_as_albedo = true
	if src.resource_name not in ["glass", "lens", "paint", "chrome", "head", "tail", "lamp", "glow", "dotr", "bluel", "redl"]:
		m.roughness_texture = tex("grunge.webp")
		m.roughness = minf(m.roughness * 1.9, 1.0)
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * (7.0 if kind == "gun" else 0.8)
		if kind == "gun":
			m.normal_enabled = true
			m.normal_texture = tex("micro_n.webp")
			m.normal_scale = 0.35
	if src.resource_name == "dotr":
		m.emission_enabled = true
		m.emission = Color(1, 0.02, 0.01)
		m.emission_energy_multiplier = 4.0
	if src.resource_name in ["sightg", "sighto", "sightw"]:
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 0.35 if src.resource_name == "sightw" else 1.2
	if src.resource_name == "glow":
		m.emission_enabled = true
		m.emission = m.albedo_color
		m.emission_energy_multiplier = 2.5
	mats[key] = m
	return m

func gun_mat(id: String) -> StandardMaterial3D:
	if not mats.has("gunm/" + id):
		var m := StandardMaterial3D.new()
		var p := "res://assets/guns/%s_" % id
		m.albedo_texture = load(p + "c.webp")
		m.normal_enabled = true
		m.normal_texture = load(p + "n.webp")
		var o: Texture2D = load(p + "o.webp")
		m.ao_enabled = true
		m.ao_texture = o
		m.ao_light_affect = 0.4
		m.roughness_texture = o
		m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
		m.metallic = 1.0
		m.metallic_texture = o
		m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		mats["gunm/" + id] = m
	return mats["gunm/" + id]

func gun_mats(n: Node, id: String) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var s := mi.mesh.surface_get_material(i)
			mi.set_surface_override_material(i, gun_mat(id) if s.resource_name == "gun" else surf_mat(s, "gun"))

func skin_mats(n: Node, kind: String) -> void:
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var s := mi.mesh.surface_get_material(i)
			if s is BaseMaterial3D:
				mi.set_surface_override_material(i, surf_mat(s, kind))

var _mesh := {}
func mesh_of(path: String) -> ArrayMesh:
	if _mesh.has(path): return _mesh[path]
	var n := scene(path)
	var mi: MeshInstance3D = n.find_children("*", "MeshInstance3D", true, false)[0]
	var m: ArrayMesh = mi.mesh
	for i in m.get_surface_count():
		var s := m.surface_get_material(i)
		if s is BaseMaterial3D and not mats.values().has(s):
			m.surface_set_material(i, surf_mat(s, "prop"))
	n.free()
	_mesh[path] = m
	return m

func merge_arrays(path: String) -> Array:
	var src := mesh_of(path)
	var A := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), PackedInt32Array()]
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i)
		var c := (src.surface_get_material(i) as BaseMaterial3D).albedo_color.srgb_to_linear()
		var n0: int = A[0].size()
		A[0].append_array(a[Mesh.ARRAY_VERTEX]); A[1].append_array(a[Mesh.ARRAY_NORMAL])
		for j in a[Mesh.ARRAY_VERTEX].size(): A[2].append(c * a[Mesh.ARRAY_COLOR][j] if a[Mesh.ARRAY_COLOR] else c)
		for j: int in a[Mesh.ARRAY_INDEX]: A[3].append(n0 + j)
	var o := []; o.resize(Mesh.ARRAY_MAX)
	o[Mesh.ARRAY_VERTEX] = A[0]; o[Mesh.ARRAY_NORMAL] = A[1]; o[Mesh.ARRAY_COLOR] = A[2]; o[Mesh.ARRAY_INDEX] = A[3]
	return o

func merged(n: String) -> ArrayMesh:
	var m: ArrayMesh = load("res://assets/merged/%s.res" % n)
	if not mats.has("merged"):
		var q := StandardMaterial3D.new()
		q.vertex_color_use_as_albedo = true
		q.cull_mode = BaseMaterial3D.CULL_DISABLED
		q.roughness_texture = tex("grunge.webp"); q.roughness = 1.0
		q.uv1_triplanar = true; q.uv1_scale = Vector3.ONE * 0.8
		mats.merged = q
	m.surface_set_material(0, mats.merged)
	return m

func preload_all() -> void:
	for d: String in ["people", "guns", "cars", "props", "gore"]:
		for f in ResourceLoader.list_directory("res://assets/%s" % d):
			var p := "res://assets/%s/%s" % [d, f]
			if f.ends_with(".glb"):
				if not p.contains("anims"): _scenes[p] = load(p)
			elif f.ends_with(".webp") or f.ends_with(".png") or f.ends_with(".res"): _tex[p] = load(p)
	for f in ResourceLoader.list_directory("res://assets/tex"):
		if f.ends_with(".png") or f.ends_with(".webp") or f.ends_with(".jpg"): tex(f)

func ray(a: Vector3, b: Vector3, mask: int, skip: Array[RID] = []) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask, skip)
	return main.get_world_3d().direct_space_state.intersect_ray(q)

func crime(amount: float) -> void:
	if not world.police:
		return
	heat = minf(heat + amount, 5.0)
	last_crime = Time.get_ticks_msec() / 1000.0
	seen_pos = player.global_position
	if wanted == 0: main.resp_t = minf(main.resp_t, 2.0)
	wanted = maxi(wanted, int(ceil(heat - 0.01)))

func unseen() -> float:
	return Time.get_ticks_msec() / 1000.0 - last_crime if wanted > 0 else 0.0

func cool(n: int, msg: String) -> void:
	wanted = maxi(wanted - n, 0); heat = wanted
	last_crime = Time.get_ticks_msec() / 1000.0 - 3.0
	if wanted == 0:
		notify(msg)
		for o in npcs:
			if o.has_meta("resp"): o._rejoin(); o.state = "guard"; o.set_meta("leave", true)

func gunshot(pos: Vector3, radius: float, dir := Vector3.ZERO) -> void:
	for n in npcs:
		if n.alive and n.role == "civ": n.hear(pos, radius, dir)
	for c in cars:
		if c.ai and not c.resp and c.global_position.distance_to(pos) < radius * 0.6: c.panic(pos)

func earn(n: int, stolen := false) -> void:
	if stolen and world.police: loot += n
	else: cash += n
	play2("cash", -5.0)
	ui.gain(n)
	if not stolen or not world.police: save_game()

func save_game() -> void:
	if has_meta("bot"): return
	var c := ConfigFile.new()
	c.set_value("p", "cash", cash); c.set_value("p", "cases", cases)
	c.save("user://career.cfg")

func scare(pos: Vector3, radius: float) -> void:
	for n in npcs:
		if not n.alive or n.role != "civ": continue
		var k := n.global_position.distance_squared_to(pos)
		if k < radius * radius: n.hear(pos, radius)
		elif k < 90.0 * 90.0 and n.state in ["walk", "idle", "chat"] and randf() < 0.25: n.film(pos)

func explode(pos: Vector3, power: float, radius: float, who: Node) -> void:
	fx.explosion(pos, radius)
	play3("explosion", pos, 6.0, 30.0)
	scare(pos, 70.0)
	player.shake(clampf(1.6 - pos.distance_to(cam.global_position) / 40.0, 0.0, 1.0) * 0.9)
	var ground := ray(pos + Vector3.UP * 0.4, pos + Vector3.DOWN * 2.0, WORLD)
	if ground:
		fx.decal("scorch", ground.position, ground.normal, radius * 0.7)
	var late := 0
	for n in npcs.duplicate():
		if not is_instance_valid(n): continue
		var d: Vector3 = n.global_position + Vector3.UP - pos
		if d.length() < radius:
			var k := 1.0 - d.length() / radius
			hit_later(n, k, power, d, who, late)
			late += 1
	for c in cars.duplicate():
		if not is_instance_valid(c): continue
		var d: Vector3 = c.global_position + Vector3.UP * 0.5 - pos
		if d.length() < radius * 1.2 and is_instance_valid(c):
			var k := 1.0 - d.length() / (radius * 1.2)
			c.wake()
			c.apply_impulse((d.normalized() + Vector3.UP * 0.8) * k * c.mass * 7.0, Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)))
			c.damage(power * k, pos, Vector3.ZERO, who)
	for p in get_tree().get_nodes_in_group("prop"):
		if not is_instance_valid(p): continue
		var d: Vector3 = p.global_position + Vector3.UP * 0.3 - pos
		if d.length() < radius * 1.2:
			var k := 1.0 - d.length() / (radius * 1.2)
			if p is RigidBody3D and not p.freeze:
				p.apply_impulse((d.normalized() + Vector3.UP * 0.6) * k * minf(p.mass, 150.0) * 11.0, Vector3(0, 0.1, 0))
			if p.has_method("damage"):
				p.damage(power * k, pos, Vector3.ZERO, who)
	for n in main.corpses.duplicate():
		if is_instance_valid(n) and n.center().distance_to(pos) < radius * 0.48: n.person.gib_all(pos, power * 0.045, late); late += 3
	for b in get_tree().get_nodes_in_group("limb"):
		var d: Vector3 = b.global_position - pos
		if d.length() < radius: b.apply_central_impulse((d.normalized() + Vector3.UP * 0.6) * (1.0 - d.length() / radius) * b.mass * 9.0)
	for b in get_tree().get_nodes_in_group("rag"):
		var d: Vector3 = b.global_position - pos
		if d.length() < radius:
			b.apply_central_impulse((d.normalized() + Vector3.UP * 0.7) * (1.0 - d.length() / radius) * b.mass * 10.0)
	var pd := player.global_position + Vector3.UP - pos
	if pd.length() < radius and not player.car:
		player.damage(power * (1.0 - pd.length() / radius) * 0.8, pos, pd.normalized() * 8.0, who)

func hit_later(n: NPCBody, k: float, power: float, d: Vector3, who: Node, wait: int) -> void:
	for i in wait: await get_tree().physics_frame
	if not is_instance_valid(n) or not n.alive: return
	n.person.soak(k * 0.4)
	n.damage(power * k * 1.4, n.global_position + Vector3.UP, (d.normalized() + Vector3.UP * 0.6) * k * 9.0, who if is_instance_valid(who) else null)

func hitscan(from: Vector3, dir: Vector3, reach: float, dmg: float, who: Node, skip: Array[RID]) -> Vector3:
	var h := ray(from, from + dir * reach, WORLD | CAR | PROP | NPC | RAG | PLAYER, skip)
	if not h:
		return from + dir * reach
	var o: Object = h.collider
	var p: Vector3 = h.position
	if o is NPCBody:
		var hb: Dictionary = o.person.trace(from, dir)
		var head: bool = hb.bone == "Head"
		var was: bool = o.alive
		p = hb.pos
		var pw := clampf(dmg / 80.0, 0.15, 1.4)
		o.person.wound(hb.bone, p, 0.03 + 0.035 * pw)
		if dmg > 20: o.person.wound(hb.bone, hb.out, 0.045 + 0.06 * pw)
		gore.hit(p, dir, pw * (1.6 if head else 1.0))
		play3("hit", p, -3.0, 6.0, 0.15)
		if randf() < 0.5: play3("splat", p, -8.0, 5.0, 0.2)
		o.person.flinch(hb.bone, dir, 0.25 + pw * 0.6)
		o.damage(dmg * (4.0 if head else (0.7 if Person.KIDS.has(hb.bone) else 1.0)), p, dir * minf(0.8 + dmg * 0.03, 3.6), who)
		if not o.alive: o.person.wreck(hb.bone, dmg, dir, p)
		if who == player:
			ui.hitmark(was and not o.alive, head)
	elif o is PhysicalBone3D:
		var pr: Person = o.get_meta("person")
		var pw := clampf(dmg / 80.0, 0.15, 1.4)
		gore.hit(p, dir, pw)
		play3("splat" if randf() < 0.5 else "hit", p, -5.0, 5.0, 0.2)
		o.apply_impulse(dir * minf(dmg * 0.32, 26.0), p - o.global_position)
		pr.wound(o.bone_name, p, 0.035 + 0.04 * pw)
		pr.wreck(o.bone_name, dmg, dir, p)
	elif o is RigidBody3D and o.has_meta("limb"):
		gore.hit(p, dir, 0.4)
		o.apply_impulse(dir * minf(dmg * 0.1, 7.0), p - o.global_position)
	elif o is Player:
		o.damage(dmg, from, dir * 2.0, who)
	elif o is Car:
		fx.impact(p, h.normal, o)
		o.damage(dmg * 0.22, p, dir, who)
		if who == player:
			ui.hitmark(false, false)
	elif o is Breakable:
		fx.impact(p, h.normal, o)
		o.damage(dmg, p, dir, who)
		if o.kind == "glass": return hitscan(p + dir * 0.05, dir, reach - from.distance_to(p), dmg, who, skip)
	elif o is Prop:
		fx.impact(p, h.normal, o)
		if not o.freeze:
			o.apply_impulse(dir * minf(dmg * 1.1, 90.0), p - o.global_position)
		o.damage(dmg, p, dir, who)
	else:
		fx.impact(p, h.normal, o)
	return p

func notify(t: String) -> void:
	if ui:
		ui.toast(t)

func add_spawned(n: Node) -> void:
	spawned.append(n)

func undo() -> void:
	while spawned.size():
		var n = spawned.pop_back()
		if is_instance_valid(n) and not n.is_queued_for_deletion():
			n.queue_free()
			play2("grab", -6.0)
			notify("Undone")
			return
	notify("Nothing to undo")

func spawn(kind: String, id: String, pos: Vector3, yaw: float) -> Node3D:
	var n: Node3D
	match kind:
		"prop": n = Prop.make(id)
		"car": n = Car.make(id)
		"npc": n = NPCBody.make(id)
	n.rotation.y = yaw
	n.position = pos + Vector3.UP * (0.05 if kind != "car" else 0.35)
	main.add_child(n)
	n.reset_physics_interpolation()
	if kind == "npc":
		n.pinned = true
	add_spawned(n)
	return n
