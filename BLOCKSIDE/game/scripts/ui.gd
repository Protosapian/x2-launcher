class_name UI
extends CanvasLayer

const ACC := Color("ffb224")
const INK := Color(0.055, 0.06, 0.068, 0.93)
const LINE := Color(1, 1, 1, 0.09)
const DIM := Color(0.72, 0.74, 0.77)

var hud: HUD
var menu: Control
var pause: Control
var title: Control
var settings: Control
var overlay: ColorRect
var toasts: VBoxContainer
var hint_l: Label
var hint_t := 0.0
var grid: HFlowContainer
var world_box: Control
var scroll: ScrollContainer
var search: LineEdit
var tabs := {}
var tab := "Weapons"
var bold: Font
var semi: Font
var med: Font
var title_cam: Camera3D
var from_title := false
var theme_: Theme

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	bold = load("res://fonts/BarlowCondensed-Bold.ttf")
	semi = load("res://fonts/BarlowCondensed-SemiBold.ttf")
	med = load("res://fonts/BarlowCondensed-Medium.ttf")
	_theme()
	hud = HUD.new()
	hud.ui = self
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	toasts = VBoxContainer.new()
	toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toasts.offset_left = -300; toasts.offset_right = 300; toasts.offset_top = -210; toasts.offset_bottom = -120
	toasts.alignment = BoxContainer.ALIGNMENT_END
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toasts)
	hint_l = _label("", 22, DIM)
	hint_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_l.offset_left = -600; hint_l.offset_right = 600; hint_l.offset_top = -62; hint_l.offset_bottom = -28
	hint_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_shadow(hint_l)
	add_child(hint_l)
	_build_menu()
	_build_pause()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hint("Q spawn menu   F enter car   E rob or use   V third person   G grenade   B silencer   T sight   Esc pause", 14)

func _sb(c: Color, r := 6, m := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(m)
	return s

func _theme() -> void:
	theme_ = Theme.new()
	theme_.default_font = semi
	theme_.default_font_size = 21
	var n := _sb(Color(1, 1, 1, 0.055)); var h := _sb(Color(1, 1, 1, 0.13)); var p := _sb(Color(ACC, 0.9)); var f := _sb(Color(0, 0, 0, 0))
	f.border_color = ACC; f.set_border_width_all(2)
	for t in ["Button", "OptionButton"]:
		theme_.set_stylebox("normal", t, n); theme_.set_stylebox("hover", t, h); theme_.set_stylebox("pressed", t, p); theme_.set_stylebox("focus", t, f)
		theme_.set_color("font_color", t, Color(0.92, 0.93, 0.94)); theme_.set_color("font_pressed_color", t, Color(0.08, 0.07, 0.05)); theme_.set_color("font_hover_color", t, Color.WHITE)
	theme_.set_stylebox("normal", "LineEdit", n); theme_.set_stylebox("focus", "LineEdit", f)
	var tr := _sb(Color(1, 1, 1, 0.14), 3, 0); tr.content_margin_top = 3; tr.content_margin_bottom = 3
	var fl := _sb(ACC, 3, 0); fl.content_margin_top = 3; fl.content_margin_bottom = 3
	theme_.set_stylebox("slider", "HSlider", tr); theme_.set_stylebox("grabber_area", "HSlider", fl); theme_.set_stylebox("grabber_area_highlight", "HSlider", fl)
	theme_.set_stylebox("normal", "CheckButton", f if false else _sb(Color(0, 0, 0, 0), 4, 4)); theme_.set_stylebox("pressed", "CheckButton", _sb(Color(0, 0, 0, 0), 4, 4)); theme_.set_stylebox("hover", "CheckButton", _sb(Color(1, 1, 1, 0.05), 4, 4)); theme_.set_stylebox("hover_pressed", "CheckButton", _sb(Color(1, 1, 1, 0.05), 4, 4)); theme_.set_stylebox("focus", "CheckButton", _sb(Color(0, 0, 0, 0), 4, 4))
	theme_.set_color("font_pressed_color", "CheckButton", ACC); theme_.set_color("font_hover_pressed_color", "CheckButton", ACC)

func _label(t: String, s := 21, c := Color.WHITE, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f else semi)
	l.add_theme_font_size_override("font_size", s)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _shadow(l: Label) -> void:
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)

func _btn(t: String, cb: Callable, w := 0) -> Button:
	var b := Button.new()
	b.text = t
	b.custom_minimum_size = Vector2(w, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func() -> void: G.play2("ui", -10); cb.call())
	return b

func _build_menu() -> void:
	menu = Control.new()
	menu.theme = theme_
	menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.visible = false
	add_child(menu)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.28)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	menu.add_child(shade)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _sb(INK, 10, 22))
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.anchor_left = 0.11; p.anchor_right = 0.89; p.anchor_top = 0.09; p.anchor_bottom = 0.91
	menu.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 16)
	p.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	v.add_child(top)
	for t in ["Weapons", "Vehicles", "People", "Props", "World"]:
		var b := Button.new()
		b.text = t
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(118, 46)
		b.add_theme_font_size_override("font_size", 25)
		b.pressed.connect(func() -> void: G.play2("ui", -10); show_tab(t))
		top.add_child(b)
		tabs[t] = b
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(sp)
	search = LineEdit.new()
	search.placeholder_text = "Search"
	search.custom_minimum_size = Vector2(240, 46)
	search.text_changed.connect(func(_t: String) -> void: show_tab(tab))
	top.add_child(search)
	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	grid = HFlowContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	world_box = _world()
	world_box.visible = false
	world_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(world_box)
	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 10)
	v.add_child(foot)
	var h := _label("Click to spawn where you are looking. Right-click spawns five. Z undoes the last one.", 20, DIM)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(h)
	foot.add_child(_btn("Clear everything I spawned", clear_spawned))

func _items(t: String) -> Array:
	match t:
		"Weapons": return Data.GUN_ORDER.map(func(k: String) -> Array: return ["gun", k, Data.GUNS[k].name])
		"Vehicles": return Data.CARS.keys().map(func(k: String) -> Array: return ["car", k, Data.CARS[k].name])
		"People": return Data.PEOPLE.keys().map(func(k: String) -> Array: return ["npc", k, Data.PEOPLE[k].name])
		"Props": return Data.PROPS.keys().map(func(k: String) -> Array: return ["prop", k, Data.PROPS[k].name])
	return []

func show_tab(t: String) -> void:
	tab = t
	for k: String in tabs: tabs[k].set_pressed_no_signal(k == t and search.text == "")
	var q := search.text.strip_edges().to_lower()
	world_box.visible = t == "World" and q == ""
	scroll.visible = not world_box.visible
	for c in grid.get_children(): c.queue_free()
	var list := []
	if q != "":
		for k in ["Weapons", "Vehicles", "People", "Props"]: list += _items(k)
		list = list.filter(func(i: Array) -> bool: return i[2].to_lower().contains(q))
	else: list = _items(t)
	for i: Array in list: grid.add_child(_tile(i))
	if list.is_empty() and q != "": grid.add_child(_label("Nothing called \"%s\"" % search.text, 24, DIM))

func _tile(i: Array) -> Control:
	var b := Button.new()
	b.custom_minimum_size = Vector2(191, 172)
	for q: Array in [["normal", Color(0.3, 0.34, 0.39, 0.85)], ["hover", Color(0.44, 0.49, 0.55, 0.95)], ["pressed", Color(0.95, 0.65, 0.12)]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = q[1]
		sb.set_corner_radius_all(4)
		b.add_theme_stylebox_override(q[0], sb)
	b.focus_mode = Control.FOCUS_NONE
	b.button_mask = MOUSE_BUTTON_MASK_LEFT | MOUSE_BUTTON_MASK_RIGHT
	var ic := "res://assets/icons/%s_%s.png" % [i[0], i[1]]
	if ResourceLoader.exists(ic):
		var tr := TextureRect.new()
		tr.texture = load(ic)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.set_anchors_preset(Control.PRESET_FULL_RECT)
		tr.offset_left = 8; tr.offset_right = -8; tr.offset_top = 6; tr.offset_bottom = -34
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(tr)
	var l := _label(i[2], 20)
	l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	l.offset_top = -34; l.offset_bottom = -6
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(l)
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			spawn_item(i[0], i[1], 5 if e.button_index == MOUSE_BUTTON_RIGHT and i[0] != "gun" else 1))
	return b

func spawn_item(kind: String, id: String, n := 1) -> void:
	if G.world.paid and kind in ["gun", "car"] and not (kind == "gun" and Data.GUNS[id].price == 0):
		var cost: int = n * (Data.GUNS[id].price if kind == "gun" else {sedan = 900, taxi = 900, police = 3500, sports = 6000, suv = 1600, pickup = 1500, van = 1300, bus = 4000}[id])
		if G.cash < cost: toast("You need $%d" % cost); G.play2("ui", -6); return
		G.cash -= cost
		G.save_game()
	G.play2("ui_ok", -8)
	if kind == "gun":
		G.player.give(id)
		toast(Data.GUNS[id].name)
		return
	var p := G.player
	var h := p.look(70.0, G.WORLD | G.CAR | G.PROP)
	var fw := -p.cam.global_basis.z
	var pos: Vector3 = h.position if h else p.cam.global_position + fw * 14
	var nrm: Vector3 = h.normal if h else Vector3.UP
	if nrm.y < 0.5: pos += nrm * (2.0 if kind == "car" else 0.8)
	if not h or nrm.y < 0.5:
		var g := G.ray(pos, pos + Vector3.DOWN * 80, G.WORLD | G.CAR | G.PROP)
		if g: pos = g.position
	var flat := Vector3(pos.x - p.global_position.x, 0, pos.z - p.global_position.z)
	var need := 5.0 if kind == "car" else 1.4
	if id == "bus" or id == "container": need = 8.0
	if flat.length() < need: pos += Vector3(fw.x, 0, fw.z).normalized() * (need - flat.length())
	var yaw := p.yaw + (PI / 2 if kind == "car" else (PI if kind == "npc" else 0.0))
	var side := Vector3(-fw.z, 0, fw.x).normalized()
	for i in n:
		var o := side * (i - (n - 1) / 2.0) * (5.6 if kind == "car" else 1.5) if kind != "car" else Vector3(fw.x, 0, fw.z).normalized() * i * 3.2
		G.spawn(kind, id, pos + o, yaw)
	toast({car = Data.CARS, npc = Data.PEOPLE, prop = Data.PROPS}[kind][id].name + ("  x5" if n > 1 else ""))

var shop: PanelContainer
func open_shop(t: String, items: Array) -> void:
	if shop: shop.queue_free()
	shop = PanelContainer.new()
	shop.theme = theme_
	shop.add_theme_stylebox_override("panel", _sb(INK, 10, 24))
	shop.set_anchors_preset(Control.PRESET_FULL_RECT)
	shop.anchor_left = 0.3; shop.anchor_right = 0.7; shop.anchor_top = 0.14; shop.anchor_bottom = 0.86
	add_child(shop)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	shop.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	var a := _label(t, 40, Color.WHITE, bold)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var m := _label("$%d" % G.cash, 34, Color(0.62, 0.9, 0.6), bold)
	h.add_child(m)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var L := VBoxContainer.new()
	L.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	L.add_theme_constant_override("separation", 6)
	sc.add_child(L)
	for i: Array in items:
		var b := _btn("", func() -> void:
			if G.cash < i[2]: toast("Not enough cash"); return
			G.cash -= i[2]
			G.save_game()
			i[3].call()
			G.play2("cash", -4)
			toast(i[0])
			m.text = "$%d" % G.cash)
		b.custom_minimum_size.y = 56
		var r := HBoxContainer.new()
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 10)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.add_theme_constant_override("separation", 14)
		b.add_child(r)
		var ic := "res://assets/icons/%s.png" % i[4]
		if i[4] != "" and ResourceLoader.exists(ic):
			var tr := TextureRect.new()
			tr.texture = load(ic); tr.custom_minimum_size = Vector2(96, 0)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.add_child(tr)
		r.add_child(_label(i[0], 25))
		var s := _label(i[1], 20, DIM)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r.add_child(s)
		r.add_child(_label("$%d" % i[2], 26, Color(0.62, 0.9, 0.6)))
		L.add_child(b)
	v.add_child(_btn("Leave", close_all))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func gain(n: int) -> void:
	hud.gain_n = n + (hud.gain_n if hud.gain_t > 0.0 else 0)
	hud.gain_t = 1.8

func clear_spawned() -> void:
	for n in G.spawned:
		if is_instance_valid(n):
			if n == G.player.car: G.player.exit_car(true)
			n.queue_free()
	G.spawned.clear()
	toast("Cleared")

func _slider(par: Control, t: String, lo: float, hi: float, st: float, v: float, fmt: Callable, cb: Callable) -> HSlider:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	var l := _label(t, 21, DIM)
	l.custom_minimum_size.x = 160
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = lo; s.max_value = hi; s.step = st; s.value = v
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.focus_mode = Control.FOCUS_NONE
	h.add_child(s)
	var r := _label(fmt.call(v), 21)
	r.custom_minimum_size.x = 74
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(r)
	s.value_changed.connect(func(x: float) -> void: r.text = fmt.call(x); cb.call(x))
	par.add_child(h)
	return s

func _check(par: Control, t: String, v: bool, cb: Callable) -> CheckButton:
	var c := CheckButton.new()
	c.text = t
	c.button_pressed = v
	c.focus_mode = Control.FOCUS_NONE
	c.toggled.connect(func(x: bool) -> void: G.play2("ui", -10); cb.call(x))
	par.add_child(c)
	return c

func _choice(par: Control, t: String, opts: Array, cur: int, cb: Callable) -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	if t != "":
		var l := _label(t, 21, DIM)
		l.custom_minimum_size.x = 160
		h.add_child(l)
	var bs := []
	for i in opts.size():
		var b := Button.new()
		b.text = opts[i]
		b.toggle_mode = true
		b.button_pressed = i == cur
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(0, 40)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void:
			G.play2("ui", -10)
			for k in bs.size(): bs[k].set_pressed_no_signal(k == i)
			cb.call(i))
		bs.append(b)
		h.add_child(b)
	par.add_child(h)

func _world() -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 48)
	var a := VBoxContainer.new(); var b := VBoxContainer.new()
	for c in [a, b]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.add_theme_constant_override("separation", 14)
		h.add_child(c)
	var clock := func(x: float) -> String: return "%d:%02d" % [int(x), int(fmod(x, 1.0) * 60)]
	var ts := _slider(a, "Time of day", 0, 23.95, 0.05, G.city.tod, clock, func(x: float) -> void:
		if absf(x - G.city.tod) > 0.06: G.city.tod = x; G.city.update_sky())
	menu.visibility_changed.connect(func() -> void: ts.value = G.city.tod)
	_check(a, "Freeze time", false, func(x: bool) -> void: G.world.freeze_time = x)
	_choice(a, "Weather", ["Clear", "Cloudy", "Rain"], 0, func(i: int) -> void: G.world.weather = i; G.city.update_sky())
	_slider(a, "People", 0, 90, 1, G.world.peds, func(x: float) -> String: return str(int(x)), func(x: float) -> void: G.world.peds = int(x))
	_slider(a, "Gang crews", 0, 5, 1, G.world.gangs, func(x: float) -> String: return str(int(x)), func(x: float) -> void: G.world.gangs = int(x))
	_slider(a, "Traffic", 0, 45, 1, G.world.cars, func(x: float) -> String: return str(int(x)), func(x: float) -> void: G.world.cars = int(x))
	_slider(a, "Parked cars", 0, 40, 1, G.world.parked, func(x: float) -> String: return str(int(x)), func(x: float) -> void: G.world.parked = int(x))
	_slider(a, "Gravity", 0.05, 2, 0.05, 1, func(x: float) -> String: return "%d%%" % int(x * 100), func(x: float) -> void:
		G.world.gravity = x
		PhysicsServer3D.area_set_param(get_viewport().world_3d.space, PhysicsServer3D.AREA_PARAM_GRAVITY, 14.0 * x))
	_slider(a, "Game speed", 0.1, 2, 0.05, 1, func(x: float) -> String: return "%d%%" % int(x * 100), func(x: float) -> void: G.world.timescale = x; Engine.time_scale = x)
	_check(b, "God mode", false, func(x: bool) -> void: G.world.god = x)
	_check(b, "Infinite ammo", false, func(x: bool) -> void: G.world.ammo = x)
	_check(b, "Police respond to crimes", true, func(x: bool) -> void: G.world.police = x)
	_check(b, "Guns and vehicles cost cash", false, func(x: bool) -> void: G.world.paid = x)
	_check(b, "Everyone ignores me", false, func(x: bool) -> void: G.world.ignore = x)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	b.add_child(g)
	for q: Array in [["Heal me", func() -> void: G.player.hp = 100.0], ["Lose the cops", func() -> void: G.wanted = 0; G.heat = 0],
		["Clean up gore", func() -> void:
			G.gore.clear()
			for n in G.main.corpses:
				if is_instance_valid(n): n.queue_free()],
		["Remove all people", func() -> void:
			for n in G.npcs + G.main.corpses:
				if is_instance_valid(n): n.queue_free()],
		["Blow up every car", func() -> void:
			for c in G.cars.duplicate():
				if is_instance_valid(c) and c != G.player.car: c.blow()],
		["Remove all cars", func() -> void:
			for c in G.cars.duplicate():
				if c != G.player.car: c.queue_free()],
		["Gang war here", func() -> void:
			for i in 5: spawn_item("npc", ["gang", "gang_ak", "gang_sg"].pick_random()); spawn_item("npc", "swat")]]:
		var bt := _btn(q[0], q[1], 200)
		bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(bt)
	return h

func _col_panel(w: int) -> Array:
	var c := Control.new()
	c.theme = theme_
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	add_child(c)
	var g := TextureRect.new()
	var gt := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.set_color(0, Color(0.03, 0.035, 0.04, 0.93)); gr.set_color(1, Color(0.03, 0.035, 0.04, 0.0))
	gt.gradient = gr
	g.texture = gt
	g.set_anchors_preset(Control.PRESET_FULL_RECT)
	g.anchor_right = 0.62
	g.stretch_mode = TextureRect.STRETCH_SCALE
	g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	c.add_child(g)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	v.offset_left = 110; v.offset_right = 110 + w
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	return [c, v]

func _build_pause() -> void:
	var r := _col_panel(300)
	pause = r[0]
	r[1].add_child(_label("Paused", 64, Color.WHITE, bold))
	for q: Array in [["Resume", close_all], ["Settings", func() -> void: from_title = false; open_settings()], ["Respawn", func() -> void: close_all(); G.world.god = false if false else G.world.god; _respawn()], ["Quit to desktop", func() -> void: G.save_cfg(); get_tree().quit()]]:
		var b := _btn(q[0], q[1])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 26)
		r[1].add_child(b)
	r = _col_panel(330)
	title = r[0]
	r[1].add_child(_label("BLOCKSIDE", 118, Color.WHITE, bold))
	var s := _label("Open city. Spawn anything. Rob everything.", 28, DIM)
	r[1].add_child(s)
	var gap := Control.new(); gap.custom_minimum_size.y = 18
	r[1].add_child(gap)
	for q: Array in [["Play", close_all], ["Settings", func() -> void: from_title = true; open_settings()], ["Quit", func() -> void: get_tree().quit()]]:
		var b := _btn(q[0], q[1])
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 28)
		if q[0] == "Play": b.add_theme_stylebox_override("normal", _sb(ACC)); b.add_theme_stylebox_override("hover", _sb(ACC.lightened(0.2))); b.add_theme_color_override("font_color", Color(0.08, 0.07, 0.05)); b.add_theme_color_override("font_hover_color", Color(0.08, 0.07, 0.05))
		r[1].add_child(b)
	r = _col_panel(620)
	settings = r[0]
	var v: VBoxContainer = r[1]
	v.add_child(_label("Settings", 64, Color.WHITE, bold))
	var ap := func() -> void: G.apply_cfg(); G.save_cfg()
	var pc := func(x: float) -> String: return "%d%%" % int(round(x * 100))
	_choice(v, "Graphics", ["Potato", "Low", "Medium", "High"], G.cfg.quality, func(i: int) -> void: G.cfg.quality = i; ap.call())
	_slider(v, "Resolution scale", 0.4, 1, 0.05, G.cfg.scale, pc, func(x: float) -> void: G.cfg.scale = x; ap.call())
	_choice(v, "FPS limit", ["Off", "60", "120", "144", "240"], [0, 60, 120, 144, 240].find(G.cfg.fps_cap), func(i: int) -> void: G.cfg.fps_cap = [0, 60, 120, 144, 240][i]; ap.call())
	_slider(v, "Field of view", 60, 110, 1, G.cfg.fov, func(x: float) -> String: return str(int(x)), func(x: float) -> void: G.cfg.fov = x; G.save_cfg())
	_slider(v, "Mouse sensitivity", 0.1, 3, 0.05, G.cfg.sens, func(x: float) -> String: return "%.2f" % x, func(x: float) -> void: G.cfg.sens = x; G.save_cfg())
	for q: Array in [["Volume", "master"], ["Effects", "sfx"], ["City ambience", "ambient"]]:
		_slider(v, q[0], 0, 1, 0.05, G.cfg[q[1]], pc, func(x: float) -> void: G.cfg[q[1]] = x; ap.call())
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 30)
	v.add_child(g)
	for q: Array in [["Fullscreen", "fullscreen"], ["VSync", "vsync"], ["Auto resolution (keeps FPS up)", "auto"], ["Show FPS", "show_fps"], ["Gore", "blood"], ["Invert mouse", "invert"]]:
		_check(g, q[0], G.cfg[q[1]], func(x: bool) -> void: G.cfg[q[1]] = x; ap.call())
	v.add_child(_btn("Back", func() -> void: settings.visible = false; (title if from_title else pause).visible = true))

func _respawn() -> void:
	var p := G.player
	if p.car: p.exit_car(true)
	if not p.alive: p.dead_t = 0
	else:
		p.global_position = G.city.corner_spawn()
		p.velocity = Vector3.ZERO
		p.reset_physics_interpolation()
	G.wanted = 0; G.heat = 0

func open_settings() -> void:
	pause.visible = false
	title.visible = false
	settings.visible = true

func open_title() -> void:
	title.visible = true
	hud.visible = false
	hint_l.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	title_cam = Camera3D.new()
	title_cam.fov = 58
	title_cam.far = 1600
	title_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	G.main.add_child(title_cam)
	title_cam.make_current()
	G.cam = title_cam

func close_all() -> void:
	for c in [menu, pause, title, settings]: c.visible = false
	if shop: shop.queue_free(); shop = null
	hud.visible = true
	hint_l.visible = true
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if title_cam:
		title_cam.queue_free()
		title_cam = null
		G.cam = G.player.cam
		G.player.cam.make_current()
		hint_t = 14

func toggle_menu() -> void:
	if menu.visible: close_all()
	elif G.player.alive:
		menu.visible = true
		search.text = ""
		show_tab(tab)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _input(e: InputEvent) -> void:
	if title.visible or (settings.visible and from_title):
		if e.is_action_pressed("ui_cancel") and settings.visible: settings.visible = false; title.visible = true
		return
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if menu.visible or shop: close_all()
		elif settings.visible: settings.visible = false; pause.visible = true
		elif pause.visible: close_all()
		else:
			pause.visible = true
			get_tree().paused = true
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif shop and (e.is_action_pressed("rotate") or e.is_action_pressed("menu")):
		get_viewport().set_input_as_handled()
		close_all()
	elif e.is_action_pressed("menu") and not pause.visible and not settings.visible and not (search.has_focus() and e is InputEventKey and e.physical_keycode == KEY_Q):
		get_viewport().set_input_as_handled()
		toggle_menu()

func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and pause and not title.visible and not menu.visible and not settings.visible and not pause.visible and OS.has_feature("template"):
		pause.visible = true
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func toast(t: String) -> void:
	var l := _label(t, 25)
	_shadow(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toasts.add_child(l)
	if toasts.get_child_count() > 4: toasts.get_child(0).queue_free()
	var tw := l.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)

func hint(t: String, s := 8.0) -> void:
	hint_l.text = t
	hint_t = s

func hitmark(kill: bool, head: bool) -> void:
	hud.hm = 1.0
	hud.hk = kill
	G.play2("hitmark", -9.0 if not kill else -4.0, 0.02)
	if kill and head: toast("Headshot")

func hurt(from: Vector3, a: float) -> void:
	hud.red = minf(hud.red + a * 0.025, 1.0)
	hud.dmg_dir = from
	hud.dmg_t = 1.0

func dead(on: bool) -> void: hud.isdead = on
func scope(on: bool) -> void: hud.scoped = on

func _process(dt: float) -> void:
	hint_t -= dt
	hint_l.modulate.a = clampf(hint_t, 0, 1)
	if title_cam:
		var t := Time.get_ticks_msec() * 0.00003
		title_cam.look_at_from_position(Vector3(sin(t + 0.6) * 150, 46 + sin(t * 3) * 9, cos(t + 0.6) * 150), Vector3(0, 27, 0))
