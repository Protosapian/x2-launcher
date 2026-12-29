class_name Ui extends CanvasLayer
var main: Node3D
var menu: Control
var pause: Control
var ammo: Label
var info: Label
var stam: ColorRect
var stam_bg: ColorRect
var stance: Label
var note: Label
var note_t := 0.
var fps: Label
var show_fps := false
var opts := {"sens": 1., "fov": 54., "vol": .8, "scale": 1., "grass": 2, "shadow": 1, "fps": 0, "full": 1}
const PATH := "user://settings.cfg"

func lab(size: int, col := Color(.92, .92, .9)) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, .7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 1)
	return l

func box(c: Color, r := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(10)
	return s

func _ready() -> void:
	var th := Theme.new()
	th.default_font = SystemFont.new()
	(th.default_font as SystemFont).font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Roboto Condensed", "DejaVu Sans"])
	th.set_stylebox("normal", "Button", box(Color(.13, .14, .13, .85)))
	th.set_stylebox("hover", "Button", box(Color(.28, .29, .25, .95)))
	th.set_stylebox("pressed", "Button", box(Color(.40, .38, .28, .95)))
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	var hud := Control.new()
	hud.theme = th
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	var br := VBoxContainer.new()
	br.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 34)
	br.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	br.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud.add_child(br)
	ammo = lab(26)
	info = lab(14, Color(.78, .78, .74))
	for l: Label in [ammo, info]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		br.add_child(l)
	var bl := VBoxContainer.new()
	bl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 34)
	bl.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hud.add_child(bl)
	stance = lab(14, Color(.78, .78, .74))
	bl.add_child(stance)
	stam_bg = ColorRect.new()
	stam_bg.color = Color(0, 0, 0, .4)
	stam_bg.custom_minimum_size = Vector2(170, 5)
	bl.add_child(stam_bg)
	stam = ColorRect.new()
	stam.color = Color(.85, .85, .8, .85)
	stam.size = Vector2(170, 5)
	stam_bg.add_child(stam)
	note = lab(18)
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)
	note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hud.add_child(note)
	fps = lab(14)
	fps.position = Vector2(14, 10)
	hud.add_child(fps)
	build_menu(th)
	build_pause(th)
	var cf := ConfigFile.new()
	if cf.load(PATH) == OK:
		for k: String in opts:
			if k != "fov" or cf.get_value("s", "ver", 1) >= 2:
				opts[k] = cf.get_value("s", k, opts[k])
	apply()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	say("Tab: spawn menu    Wheel: gun up / ready / low    Right mouse: aim    1-9: guns    Esc: controls", 7.)
	(main.fx as Fx).hit_steel.connect(func(d: float) -> void: say("Steel, %d m" % roundi(d), 1.6))

func say(t: String, s := 2.) -> void:
	note.text = t
	note_t = s

func panel(th: Theme) -> Control:
	var c := ColorRect.new()
	c.theme = th
	c.color = Color(.02, .025, .02, .62)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	add_child(c)
	return c

func build_menu(th: Theme) -> void:
	menu = panel(th)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s: String in ["left", "right"]:
		m.add_theme_constant_override("margin_" + s, 90)
	for s: String in ["top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 50)
	menu.add_child(m)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	m.add_child(v)
	var t := lab(26)
	t.text = "SPAWN MENU"
	v.add_child(t)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	sc.add_child(col)
	var f := section(col, "Guns")
	for id: String in Guns.ORDER:
		var b := tile(Guns.D[id].name, "gun_" + id, Vector2(190, 112))
		b.pressed.connect(func() -> void:
			main.player.wep.equip(id)
			toggle_menu())
		f.add_child(b)
	f = section(col, "People and animals")
	for i in Npc.LOOKS.size():
		var b := tile(Npc.LOOKS[i][0], "npc%d" % i, Vector2(150, 138))
		b.pressed.connect(func() -> void: main.spawn_npc(i))
		f.add_child(b)
	for k: String in Animal.D:
		var b := tile(Animal.D[k].name, "ani_" + k, Vector2(150, 138))
		b.pressed.connect(func() -> void: main.spawn_animal(k))
		f.add_child(b)
	f = section(col, "Props")
	for i in Props.L.size():
		var b := tile(Props.L[i][0], "p%d" % i, Vector2(150, 138))
		b.pressed.connect(func() -> void: main.spawn(i))
		f.add_child(b)
	var h := lab(14, Color(.75, .75, .7))
	h.text = "Click to spawn where you are looking.   F: pick up    Backspace: undo    Delete: remove what you look at    Tab: close"
	v.add_child(h)

func section(col: VBoxContainer, n: String) -> HFlowContainer:
	var l := lab(16, Color(.75, .75, .7))
	l.text = n
	col.add_child(l)
	var f := HFlowContainer.new()
	f.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	f.add_theme_constant_override("h_separation", 10)
	f.add_theme_constant_override("v_separation", 10)
	col.add_child(f)
	return f

func tile(n: String, img: String, s: Vector2) -> Button:
	var b := Button.new()
	b.custom_minimum_size = s
	b.focus_mode = Control.FOCUS_NONE
	b.text = n
	b.add_theme_font_size_override("font_size", 14)
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	var p := "res://a/thumb/%s.png" % img
	if ResourceLoader.exists(p):
		b.icon = load(p)
	return b

func slider(v: VBoxContainer, n: String, k: String, a: float, b: float, st: float) -> void:
	var h := HBoxContainer.new()
	var l := lab(16)
	l.text = n
	l.custom_minimum_size.x = 210
	var s := HSlider.new()
	s.min_value = a
	s.max_value = b
	s.step = st
	s.custom_minimum_size.x = 260
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var q := lab(16)
	h.add_child(l)
	h.add_child(s)
	h.add_child(q)
	v.add_child(h)
	s.set_meta("k", k)
	s.set_meta("q", q)
	s.value_changed.connect(func(x: float) -> void:
		opts[k] = x
		q.text = str(snappedf(x, .01))
		apply())

func choice(v: VBoxContainer, n: String, k: String, names: Array) -> void:
	var h := HBoxContainer.new()
	var l := lab(16)
	l.text = n
	l.custom_minimum_size.x = 210
	var o := Button.new()
	o.custom_minimum_size.x = 260
	o.focus_mode = Control.FOCUS_NONE
	h.add_child(l)
	h.add_child(o)
	v.add_child(h)
	o.set_meta("k", k)
	o.set_meta("names", names)
	o.pressed.connect(func() -> void:
		opts[k] = (int(opts[k]) + 1) % names.size()
		o.text = names[int(opts[k])]
		apply())

func build_pause(th: Theme) -> void:
	pause = panel(th)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for s: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + s, 80)
	pause.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 90)
	m.add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	h.add_child(v)
	var t := lab(30)
	t.text = "GUNFIELD"
	v.add_child(t)
	slider(v, "Mouse sensitivity", "sens", .1, 4., .05)
	slider(v, "Field of view", "fov", 45., 80., 1.)
	slider(v, "Volume", "vol", 0., 1., .05)
	slider(v, "Render scale", "scale", .5, 1., .05)
	choice(v, "Grass", "grass", ["Low", "Medium", "High"])
	choice(v, "Shadows", "shadow", ["Low", "Medium", "High"])
	choice(v, "Show FPS", "fps", ["Off", "On"])
	choice(v, "Fullscreen", "full", ["Off", "On"])
	for a: Array in [["Resume", toggle_pause], ["Quit", func() -> void: get_tree().quit()]]:
		var b := Button.new()
		b.text = a[0]
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(200, 40)
		b.pressed.connect(a[1])
		v.add_child(b)
	var k := lab(16, Color(.85, .85, .8))
	k.text = "WASD  move\nShift  sprint / hold breath while aiming\nCtrl  walk slowly\nC  crouch\nZ  prone\nSpace  jump / climb over\nQ E  lean\nAlt  look around freely\n\nMouse wheel  gun up / shooting stance / low\nRight mouse  aim down sights\nLeft mouse  fire\nR  reload / clear a jam\nX  fire mode\nT  check magazine\nV  change M4 sight / AWM zoom\nPage Up / Down  zeroing\n1-9  guns\n\nTab or B  spawn menu\nF  pick up / drop, open doors\nBackspace  undo spawn\nDelete  remove what you look at"
	h.add_child(k)

func apply() -> void:
	var p: Player = main.player
	p.sens = .0021 * float(opts.sens)
	p.fov = opts.fov
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(float(opts.vol), .0001)))
	get_viewport().scaling_3d_scale = opts.scale
	show_fps = int(opts.fps) == 1
	(main.world as World).quality(int(opts.grass), int(opts.shadow))
	if DisplayServer.get_name() != "headless" and not OS.has_environment("GF_SHOT"):
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if int(opts.full) == 1 else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	for s: Node in pause.find_children("*", "", true, false):
		if s is HSlider and s.has_meta("k"):
			(s as HSlider).set_value_no_signal(opts[s.get_meta("k")])
			(s.get_meta("q") as Label).text = str(snappedf(opts[s.get_meta("k")], .01))
		elif s is Button and s.has_meta("k"):
			(s as Button).text = s.get_meta("names")[int(opts[s.get_meta("k")])]

func mouse_state() -> void:
	var open := menu.visible or pause.visible
	main.player.active = not open
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if open else Input.MOUSE_MODE_CAPTURED

func toggle_menu() -> void:
	if pause.visible:
		return
	menu.visible = not menu.visible
	mouse_state()

func toggle_pause() -> void:
	if menu.visible:
		menu.visible = false
	else:
		pause.visible = not pause.visible
		if not pause.visible:
			var cf := ConfigFile.new()
			for k: String in opts:
				cf.set_value("s", k, opts[k])
			cf.set_value("s", "ver", 2)
			cf.save(PATH)
	mouse_state()

func _process(dt: float) -> void:
	var p: Player = main.player
	var w := p.wep
	ammo.text = "%d + %d" % [w.ammo[w.id], 1 if w.chamber[w.id] else 0]
	info.text = "%s   %s\n%s   zero %d m" % [w.g.name, w.g.modes[w.mode[w.id]], w.g.cal, w.g.zero[w.zero[w.id]]]
	if w.jam:
		info.text = "JAMMED, press R\n" + info.text
	stance.text = ["Standing", "Crouched", "Prone"][p.stance]
	stam.size.x = 170. * p.stamina / 100.
	stam.color = Color(.85, .45, .35, .9) if p.winded > 0. else Color(.85, .85, .8, .8)
	note_t -= dt
	note.modulate.a = clampf(note_t * 2., 0., 1.)
	fps.text = "%d FPS" % Engine.get_frames_per_second() if show_fps else ""
