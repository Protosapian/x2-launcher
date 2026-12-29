extends Node3D
var world: World
var player: Player
var fx: Fx
var life: Life
var ui: Ui
var gore: Gore
var npc_scene: PackedScene
var swat_scene: PackedScene
var spawned := []

func key(n: String, k: Key) -> void:
	if not InputMap.has_action(n):
		InputMap.add_action(n)
	var e := InputEventKey.new()
	e.physical_keycode = k
	InputMap.action_add_event(n, e)

func mouse(n: String, b: MouseButton) -> void:
	InputMap.add_action(n)
	var e := InputEventMouseButton.new()
	e.button_index = b
	InputMap.action_add_event(n, e)

func _ready() -> void:
	for a: Array in [["fwd", KEY_W], ["back", KEY_S], ["left", KEY_A], ["right", KEY_D], ["sprint", KEY_SHIFT], ["walk", KEY_CTRL], ["crouch", KEY_C], ["prone", KEY_Z], ["jump", KEY_SPACE], ["lean_l", KEY_Q], ["lean_r", KEY_E], ["freelook", KEY_ALT], ["reload", KEY_R], ["mode", KEY_X], ["check", KEY_T], ["sight", KEY_V], ["zero_up", KEY_PAGEUP], ["zero_down", KEY_PAGEDOWN], ["menu", KEY_TAB], ["menu", KEY_B], ["grab", KEY_F], ["undo", KEY_BACKSPACE], ["remove", KEY_DELETE], ["slot1", KEY_1], ["slot2", KEY_2], ["slot3", KEY_3], ["slot4", KEY_4], ["slot5", KEY_5], ["slot6", KEY_6], ["slot7", KEY_7], ["slot8", KEY_8], ["slot9", KEY_9]]:
		key(a[0], a[1])
	mouse("fire", MOUSE_BUTTON_LEFT)
	mouse("aim", MOUSE_BUTTON_RIGHT)
	mouse("gun_up", MOUSE_BUTTON_WHEEL_UP)
	mouse("gun_down", MOUSE_BUTTON_WHEEL_DOWN)
	Sfx.host = self
	var cl := CanvasLayer.new()
	var bg := ColorRect.new()
	bg.color = Color(.05, .055, .05)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var tx := Label.new()
	tx.text = "GUNFIELD\nloading"
	tx.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tx.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	tx.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bg.add_child(tx)
	cl.add_child(bg)
	cl.layer = 5
	add_child(cl)
	await get_tree().process_frame
	await get_tree().process_frame
	world = World.new()
	add_child(world)
	player = Player.new()
	player.world = world
	player.position = Vector3(0, world.h(0, 0) + .05, 0)
	add_child(player)
	fx = Fx.new()
	fx.player = player
	add_child(fx)
	player.wep.fired.connect(fx.fire)
	player.wep.ejected.connect(fx.eject)
	gore = Gore.new()
	gore.world = world
	add_child(gore)
	npc_scene = load("res://a/man/fsb.scn")
	var warm := npc_scene.instantiate()
	Man.tri["fsb"] = (warm.get_node("Skel/Body") as MeshInstance3D).mesh.generate_triangle_mesh()
	warm.free()
	swat_scene = load("res://a/man/swat.scn")
	warm = swat_scene.instantiate()
	Man.tri["swat"] = (warm.get_node("Skel/Body") as MeshInstance3D).mesh.generate_triangle_mesh()
	warm.free()
	for k: String in Animal.D:
		Animal.kit(k)
	ui = Ui.new()
	ui.main = self
	add_child(ui)
	var w := AudioStreamPlayer.new()
	var s: AudioStreamWAV = load("res://a/snd/wind.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	w.stream = s
	w.volume_db = -17.
	add_child(w)
	w.play()
	for i in 3:
		var d: float = [25., 50., 100.][i]
		put(0, Vector3([-3., 1.5, 5.][i], 0, -d), 0.)
	put(1, Vector3(-1.2, 0, -12), 0.)
	put(7, Vector3(3.2, 0, -5.5), .4)
	put(9, Vector3(3.2, .8, -5.5), .2)
	put(2, Vector3(-4., 0, -8), 0.)
	put(3, Vector3(-4.8, 0, -8.3), 1.)
	put(21, Vector3(-6., 0, -2.), 1.2)
	spawned.clear()
	if not OS.has_environment("EMPTY"):
		life = Life.new()
		life.main = self
		add_child(life)
	await get_tree().process_frame
	await get_tree().process_frame
	cl.queue_free()

func put(i: int, p: Vector3, yaw: float) -> Array:
	var out := Props.make(i)
	var n := 0
	for b: Node3D in out:
		var r: float = b.get_meta("rad")
		var q := p + (Vector3(cos(n * 2.4), 0, sin(n * 2.4)) * r * 1.5 * sqrt(n) if n > 0 else Vector3.ZERO)
		q.y = maxf(world.h(q.x, q.z), p.y if p.y > -50. else -99.) if absf(p.y) > .01 and p.y != .8 else world.h(q.x, q.z) + p.y
		b.position = q + Vector3.UP * (float(b.get_meta("half")) + (.04 if b is RigidBody3D else -.03))
		b.rotation.y = yaw
		add_child(b)
		b.reset_physics_interpolation()
		n += 1
	return out

func aim_ray(d := 40., mask := 1) -> Dictionary:
	var c := player.cam.global_transform
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.origin, c.origin - c.basis.z * d, mask, [player.get_rid()]))

func spawn_npc(look := 0) -> Npc:
	var h := aim_ray(40.)
	var c := player.cam.global_transform
	var p: Vector3 = h.position if not h.is_empty() else c.origin - c.basis.z * 8.
	if h.is_empty():
		p.y = world.h(p.x, p.z)
	return put_npc(p, player.yaw, look)

func spawn_animal(k: String) -> void:
	var h := aim_ray(60.)
	var c := player.cam.global_transform
	var p: Vector3 = h.position if not h.is_empty() else c.origin - c.basis.z * 14.
	if h.is_empty():
		p.y = world.h(p.x, p.z)
	spawned.append([put_animal(k, p, player.yaw + PI / 2)])

func put_animal(k: String, p: Vector3, yaw: float) -> Animal:
	var n := Animal.new()
	n.kind = k
	n.world = world
	n.player = player
	n.position = p + Vector3.UP * .03
	n.rotation.y = yaw
	add_child(n)
	n.reset_physics_interpolation()
	return n

func put_npc(p: Vector3, yaw: float, look := 0) -> Npc:
	var n := Npc.new()
	n.look = look
	n.world = world
	n.player = player
	n.position = p + Vector3.UP * .03
	n.rotation.y = yaw
	add_child(n)
	n.reset_physics_interpolation()
	spawned.append([n])
	return n

func spawn(i: int) -> void:
	var h := aim_ray(14.)
	var c := player.cam.global_transform
	var p: Vector3 = h.position if not h.is_empty() else c.origin - c.basis.z * 5.
	if h.is_empty():
		p.y = world.h(p.x, p.z)
	var out := Props.make(i)
	var n := 0
	for b: Node3D in out:
		var q := p + (Vector3(cos(n * 2.4), 0, sin(n * 2.4)) * float(b.get_meta("rad")) * 1.6 * sqrt(n) if n > 0 else Vector3.ZERO)
		if n > 0:
			q.y = maxf(q.y, world.h(q.x, q.z))
		b.position = q + Vector3.UP * (float(b.get_meta("half")) + (.05 if b is RigidBody3D else -.02))
		b.rotation.y = player.yaw
		add_child(b)
		b.reset_physics_interpolation()
		n += 1
	spawned.append(out)
	Sfx.play("step_1", -8., .8)

func _unhandled_input(e: InputEvent) -> void:
	if ui == null:
		return
	if e.is_action_pressed("menu"):
		ui.toggle_menu()
	elif e.is_action_pressed("ui_cancel"):
		ui.toggle_pause()
	elif not player.active:
		return
	elif e.is_action_pressed("undo") and not spawned.is_empty():
		for b: Variant in spawned.pop_back():
			if is_instance_valid(b):
				b.queue_free()
	elif e.is_action_pressed("remove"):
		var h := aim_ray(14., 25)
		if not h.is_empty():
			var o: Node = h.collider
			while o and not o.has_meta("prop"):
				o = o.get_parent()
			if o:
				o.queue_free()
	elif e.is_action_pressed("grab"):
		if player.carry:
			player.carry.gravity_scale = 1.
			player.carry = null
			return
		var h := aim_ray(2.8)
		if not h.is_empty() and h.collider.has_meta("door"):
			var d: Node3D = h.collider
			var open: bool = absf(d.rotation.y) < .1
			Sfx.at("wood_%d" % (randi() % 3), d.global_position, -6., .6)
			create_tween().set_trans(Tween.TRANS_SINE).tween_property(d, "rotation:y", 1.75 * float(d.get_meta("door")) if open else 0., .55)
			return
		if not h.is_empty() and h.collider is RigidBody3D and not h.collider.has_meta("gong") and h.collider.mass <= 30.:
			player.carry = h.collider
			player.carry_d = clampf(player.rig.global_position.distance_to(h.collider.global_position), 1.1, 2.2)
