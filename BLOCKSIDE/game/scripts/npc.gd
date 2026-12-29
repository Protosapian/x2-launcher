class_name NPCBody
extends CharacterBody3D

var id := ""
var d := {}
var role := "civ"
var person: Person
var alive := true
var hp := 100.0
var tall := 1.0
var pinned := false
var state := "walk"
var goal := Vector3.ZERO
var bi := Vector2i.ZERO
var ci := 0
var turn := 1
var off := 0.0
var walk_anim := "walk_a"
var idle_anim := "idle_a"
var pace := 1.3
var t := 0.0
var think := 0.0
var threat := Vector3.ZERO
var target: Node3D
var see := false
var seen_t := 0.0
var shot_t := 0.0
var burst := 0
var mag := 30
var gd := {}
var kb := Vector3.ZERO
var face := 0.0
var strafe := 0.0
var dead_t := 0.0
var fem := false
var vo := 0
var pitch := 1.0
var stuck_t := 0.0
var react := 0.0
var bleed := 0.0
var drip := 0.0
var pal: NPCBody
var run_anim := "run"
var act := ""
var bench := -1
var look_t := 0.0
var gang := -1
var lead: NPCBody
var mad := false
var hot := 0.0
var foe: NPCBody
var warn := 0.0
var beef_t := 0.0
var shop := {}
var way: Array[Vector3] = []
var called := false
var gs_t := 0.0
const GANGS := [{name = "Vipers", col = Color(0.42, 0.13, 0.55)}, {name = "Dock Kings", col = Color(0.08, 0.42, 0.2)}]
const SPD := {walk_a = 1.46, walk_b = 1.72, walk_c = 1.01, walk_d = 0.85, brisk = 2.07, limp = 0.62}
const CORN: Array[Vector2] = [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]

static func make(id_: String) -> NPCBody:
	var n := NPCBody.new()
	n.id = id_
	n.d = Data.PEOPLE[id_]
	n.role = n.d.role
	n.hp = n.d.hp
	var used := {}
	for o in G.npcs: used[o.person.skin] = true
	var free: Array = n.d.skins.filter(func(q: String) -> bool: return not used.has(q))
	var sk: String = (free if free.size() else n.d.skins).pick_random()
	n.fem = sk.begins_with("f")
	n.vo = randi() % (3 if n.fem else 4)
	n.pitch = randf_range(0.97, 1.03)
	n.person = Person.make(sk)
	n.add_child(n.person)
	n.tall = randf_range(0.97, 1.04)
	n.person.scale = Vector3.ONE * n.tall
	n.person.lo.visibility_range_end = 130.0
	n.collision_layer = G.NPC
	n.collision_mask = G.WORLD | G.CAR | G.PROP
	n.floor_max_angle = deg_to_rad(56)
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.27
	c.height = 1.76 * n.tall
	cs.shape = c
	cs.position.y = c.height / 2
	n.add_child(cs)
	n.walk_anim = (["walk_a", "walk_c", "walk_c", "walk_d"] if n.fem else ["walk_a", "walk_b", "walk_c", "walk_a", "brisk"]).pick_random()
	n.idle_anim = ["idle_a", "idle_b", "idle_c", "idle_d"].pick_random()
	n.pace = SPD[n.walk_anim] * randf_range(0.92, 1.12) * n.tall
	n.off = randf_range(-1.1, 1.3)
	if n.d.has("guns"):
		var g: String = n.d.guns[randi() % n.d.guns.size()]
		n.gd = Data.GUNS[g]
		n.set_meta("gun", g)
		n.mag = n.gd.mag
	return n

func _ready() -> void:
	G.npcs.append(self)
	face = rotation.y
	rotation.y = 0
	person.rotation.y = face
	if goal == Vector3.ZERO:
		var b := Vector2i(clampi(int((global_position.x + City.HALF) / City.PITCH), 0, City.N - 1), clampi(int((global_position.z + City.HALF) / City.PITCH), 0, City.N - 1))
		set_block(b, randi() % 4, 1 if randf() < 0.5 else -1)
	if role == "dance": state = "dance"
	elif role != "civ": state = "guard"
	elif pinned: state = "idle"; t = randf_range(3, 9)
	person.play(idle_anim, 1.0, 0.0)
	person.blink = randf_range(0.5, 5.0)
	if gang >= 0:
		state = "crew"
		person.mesh.set_instance_shader_parameter("gang", GANGS[gang].col)
		if person.lo: person.lo.set_instance_shader_parameter("gang", GANGS[gang].col)
		beef_t = randf_range(4, 12)
	elif role in ["gang", "guard"]:
		mad = role == "gang"
		person.set_gun(get_meta("gun"))

func _exit_tree() -> void:
	G.npcs.erase(self)
	_stop_act()

func _stop_act() -> void:
	if bench >= 0:
		G.city.seats.erase(bench)
		bench = -1
	person.talk = 0.0
	if person.prop: person.hold("")
	act = ""

func relax() -> void:
	state = "idle"
	t = randf_range(7, 20)
	act = ["text", "text", "call", "drink", "idle_a", "idle_b", "idle_c", "idle_d", idle_anim].pick_random()
	person.hold({text = "phone", call = "phone", drink = "cup"}.get(act, ""))
	person.talk = 0.6 if act == "call" else 0.0
	if G.city.night < 0.6 and randf() < 0.4:
		for i in G.city.benches.size() * 2:
			if G.city.seats.has(i) or G.city.benches[i / 2].origin.distance_squared_to(global_position) > 200.0: continue
			sit(i)
			break

func sit(i: int) -> void:
	bench = i
	G.city.seats[i] = true
	var b: Transform3D = G.city.benches[i / 2]
	goal = b * Vector3(0.4 if i % 2 else -0.4, 0.0, -0.75)
	state = "tosit"
	t = 14.0
	act = "sit_text" if randf() < 0.4 else "sit"

func chat_with(o: NPCBody) -> void:
	for q: NPCBody in [self, o]:
		q._stop_act()
		q.state = "chat"
		q.velocity = Vector3.ZERO
		q.t = randf_range(14, 40)
		q.look_t = 0.0
	pal = o; o.pal = self
	o.t = t
	set_meta("turn", 0)

func film(p: Vector3) -> void:
	_stop_act()
	state = "film"
	threat = p
	t = randf_range(5, 11)
	person.hold("phone")

func hear(p: Vector3, radius: float, dir := Vector3.ZERO) -> void:
	var v := global_position - p
	var l := v.length()
	if l > radius: return
	var k := v.dot(dir)
	var close := l < 12.0 or (dir != Vector3.ZERO and k > 0.0 and (v - dir * k).length() < 2.5)
	if shop.size():
		if l < 14.0: G.places.shock(shop, p)
		return
	if state == "flee":
		threat = p; t = maxf(t, 6.0)
		return
	if state in ["hands", "cower", "startle"]:
		if close: t = minf(t, 0.4) if state == "startle" else maxf(t, 2.5)
		return
	_stop_act()
	pal = null; foe = null
	state = "startle"
	threat = p
	t = randf_range(0.08, 0.35) + minf(l, 60.0) * 0.006
	person.ik.look = p + Vector3.UP * 1.4
	person.scream = 0.5
	if close:
		person.ik.flinch("Head", Vector3(randf_range(-0.4, 0.4), 0, 1), 0.7)
		if randf() < 0.5: G.play3("gasp", global_position + Vector3.UP * 1.6, -4.0, 5.0)

func _panic() -> void:
	person.ik.look = Vector3.INF
	var l := global_position.distance_to(threat)
	var q := randf()
	if l < 9.0 and q < 0.16: surrender(threat); return
	if l > 48.0 and q < 0.3: film(threat); return
	if q < 0.3 and l > 6.0:
		state = "cower"; t = randf_range(5, 10)
		person.scream = 0.4
	else:
		state = "calm"
		flee_from(threat)
	if randf() < 0.55: G.say(self, ("vf_" if fem else "vm_") + "panic", 2.0, 1.4)

func surrender(p: Vector3) -> void:
	if state in ["flee", "hands", "cower"] or not alive: return
	if shop.size(): G.places.holdup(shop); return
	if gang >= 0: return
	_stop_act()
	state = "hands"
	threat = p
	t = randf_range(3.5, 6.0)
	if not G.say(self, ("vf_" if fem else "vm_") + "beg", 1.0, 2.5) and fem and randf() < 0.3: G.play3("scream_f", global_position + Vector3.UP * 1.6, -9.0, 6.0, 0.04)

func corner(b: Vector2i, i: int) -> Vector3:
	var e := City.PITCH / 2 - City.ROAD - 2.6 - off
	return G.city.block_c(b) + Vector3(CORN[i].x * e, City.WALK, CORN[i].y * e)

func set_block(b: Vector2i, i: int, tn: int) -> void:
	bi = b; ci = i; turn = tn
	goal = corner(b, i)

func _next() -> void:
	if randf() < 0.45:
		var c: Vector2 = CORN[ci]
		var opts := [Vector2i(int(c.x), 0), Vector2i(0, int(c.y))]
		var o: Vector2i = opts[randi() % 2]
		var nb := bi + o
		if nb.x >= 0 and nb.y >= 0 and nb.x < City.N and nb.y < City.N:
			bi = nb
			ci = {Vector2i(1, 0): {1: 0, 2: 3}, Vector2i(-1, 0): {0: 1, 3: 2}, Vector2i(0, 1): {2: 1, 3: 0}, Vector2i(0, -1): {0: 3, 1: 2}}[o][ci]
			goal = corner(bi, ci)
			state = "cross"
			t = 0
			set_meta("ax", 0 if o.x != 0 else 1)
			return
	ci = posmod(ci + turn, 4)
	goal = corner(bi, ci)
	state = "walk"

func flee_from(p: Vector3) -> void:
	if gang >= 0: return
	if state in ["cower", "hands"] and t > 0.0 and hp >= d.hp:
		threat = p
		return
	_stop_act()
	pal = null
	if state != "flee" and hp >= d.hp and global_position.distance_to(p) > 5.0 and randf() < 0.16:
		state = "cower"
		threat = p
		t = randf_range(6, 12)
		return
	if state != "flee": run_anim = ["run", "run_b", "run_panic", "run_panic"].pick_random(); person.scream = 0.9
	if state != "flee" and randf() < 0.45 and global_position.distance_to(G.cam.global_position) < 50:
		if fem: G.play3("scream_f", global_position + Vector3.UP * 1.6, -3.0, 7.0, 0.04)
	state = "flee"
	threat = p
	t = randf_range(8, 14)
	think = 0

func damage(a: float, pos: Vector3, imp: Vector3, who: Node) -> void:
	if not alive:
		return
	hp -= a
	react = maxf(react, 0.3)
	if shop.size(): G.places.shock(shop, pos)
	if gang >= 0 and is_instance_valid(who) and who is Node3D and not (who is NPCBody and who.gang == gang): rally(who)
	if hp < d.hp * 0.45 and bleed == 0.0: bleed = 0.01
	if role == "civ" or role == "dance":
		if state in ["hands", "cower"]: t = 0.0
		role = "civ"
		flee_from(who.global_position if is_instance_valid(who) and who is Node3D else pos)
	elif is_instance_valid(who) and who is Node3D and who != self and not (who is NPCBody and who.role == role):
		target = who
		seen_t = 8.0
	if who == G.player and role == "guard": mad = true
	if who == G.player and role != "gang":
		G.crime(0.4 if role == "civ" else 0.8)
	if hp <= 0:
		die(pos, imp, who)
	elif randf() < 0.4:
		G.play3(G.voice(self, "grunt"), global_position + Vector3.UP * 1.6, -5.0, 6.0, 0.12)

func die(pos: Vector3, imp: Vector3, who: Node) -> void:
	G.hush(self)
	alive = false
	collision_layer = 0
	collision_mask = 0
	if who == G.player:
		G.kills += 1
		if role != "gang": G.crime(0.7 if role == "civ" else 1.1)
	var g: String = get_meta("gun", "") if person.gun else ""
	person.ragdoll(velocity * 0.9 + imp * 0.3, absf(pos.y - global_position.y - 1.62) < 0.17)
	person.push(pos, imp * 5.5)
	if g != "":
		G.main.drop_gun(g, global_position + Vector3.UP * 1.1)
	if randf() < 0.5:
		G.play3(G.voice(self, "grunt"), global_position + Vector3.UP * 1.6, -3.0, 6.0, 0.12)
	G.npcs.erase(self)
	G.main.add_corpse(self)
	if role == "gang" or randf() < 0.55: G.main.drop_cash(randi_range(30, 160) if role == "gang" else randi_range(5, 60), global_position + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.6, 0.6)), false)
	if gang >= 0:
		if is_instance_valid(who) and who is Node3D: rally(who)
		if lead == self or lead == null:
			var next: NPCBody
			for o in crew():
				if next == null: next = o; next.set_block(bi, ci, turn)
				o.lead = next

func crew() -> Array:
	return G.npcs.filter(func(o: NPCBody) -> bool: return o != self and o.alive and o.gang == gang and gang >= 0 and o.global_position.distance_squared_to(global_position) < 2500.0)

func rally(who: Node3D) -> void:
	if who is NPCBody and who.role in ["civ", "dance"]:
		if state != "brawl" and state != "guard": brawl(who)
		return
	var fresh := hot <= 0.0
	for o: NPCBody in crew() + [self]:
		if who == G.player: o.mad = true
		o.hot = 40.0
		o.person.talk = 0.0
		o.foe = null
		if o.state != "guard":
			o.state = "guard"; o.think = randf_range(0.0, 0.4); o.react = randf_range(0.4, 1.1); o.target = null
	if fresh: G.say(self, "vm_beef", 3.0, 3.0)

func _calm() -> void:
	state = "crew"
	mad = false; warn = 0.0; target = null
	beef_t = randf_range(10, 20)
	person.set_gun("")
	person.ik.target_weight = 0.0; person.ik.target_carry = 0.0; person.ik.legs_yaw = 0.0; person.ik.pitch = 0.0
	_rejoin()
	state = "crew"

func brawl(o: NPCBody) -> void:
	for q: NPCBody in [self, o]:
		if q.state == "brawl": continue
		q._stop_act()
		q.pal = null
		q.state = "brawl"
		q.foe = o if q == self else self
		q.t = randf_range(12, 20)
		q.think = randf_range(0.2, 0.8)
	if not fem: G.say(self, "vm_beef", 1.0, 3.0)
	var seen := 0
	for q in G.npcs:
		if q.role == "civ" and q != self and q != o and q.shop.is_empty() and q.state in ["walk", "idle", "chat"] and q.global_position.distance_squared_to(global_position) < 200.0 and seen < 3:
			seen += 1
			q.film(global_position)

func _brawl(dt: float) -> void:
	if not is_instance_valid(foe) or not foe.alive or t < 0 or foe.state not in ["brawl", "startle"]:
		if gang >= 0:
			if t > 0 and randf() < 0.5: person.play("laugh")
			foe = null; _calm()
		elif is_instance_valid(foe) and foe.alive: flee_from(foe.global_position); foe = null
		else: foe = null; _rejoin()
		return
	var v := foe.global_position - global_position
	v.y = 0
	think -= dt
	if v.length() > 1.05:
		person.play("jog", 1.0)
		_move(foe.global_position, 3.2, dt, true)
		return
	face = rotate_toward(face, atan2(-v.x, -v.z), dt * 9.0)
	_slide(v.normalized() * (0.4 if v.length() > 0.85 else -0.5), dt)
	if person.ap.current_animation != "punch": person.play("idle_b", 1.6, 0.15)
	if think < 0:
		think = randf_range(0.75, 1.5)
		person.play("punch", 1.25, 0.08)
		await get_tree().create_timer(0.28, false).timeout
		if alive and is_instance_valid(foe) and foe.alive and state == "brawl" and foe.global_position.distance_to(global_position) < 1.6: foe.struck(self)

func struck(o: NPCBody) -> void:
	var dv := (global_position - o.global_position).normalized()
	hp -= randf_range(6, 13)
	person.flinch("Head", dv, 0.9)
	G.play3("punch", global_position + Vector3.UP * 1.6, -3.0, 6.0, 0.12)
	if randf() < 0.45: G.play3(G.voice(self, "grunt"), global_position + Vector3.UP * 1.6, -6.0, 5.0, 0.1)
	if randf() < 0.35:
		G.gore.hit(global_position + Vector3.UP * 1.6, dv, 0.18)
		person.wound("Head", global_position + Vector3.UP * 1.62 - dv * 0.09, 0.03)
	if hp <= 0: die(global_position + Vector3.UP * 1.6, dv * 1.6, o)
	elif gang < 0 and hp < 45 and randf() < 0.5: role = "civ"; state = "calm"; flee_from(o.global_position)

func press(c: NPCBody) -> void:
	c._stop_act()
	c.pal = null
	c.state = "pressed"; c.t = 14.0; c.threat = global_position
	foe = c
	state = "hassle"; t = 14.0; think = 0.0; stuck_t = -1.0

func _hassle(dt: float) -> void:
	if not is_instance_valid(foe) or not foe.alive or foe.state != "pressed" or t < 0:
		foe = null; _calm(); return
	var v := foe.global_position - global_position
	foe.threat = global_position
	if v.length() > 1.5 and stuck_t < 0:
		person.play("brisk", 1.0)
		_move(foe.global_position, 2.6, dt, true)
		return
	if stuck_t < 0:
		stuck_t = randf_range(3.5, 6.0)
		person.play("talk_a", 1.2); person.talk = 1.0
		G.say(self, "vm_gang", 2.0, 1.0)
	face = rotate_toward(face, atan2(-v.x, -v.z), dt * 6.0)
	stuck_t -= dt
	if stuck_t > 0: return
	person.talk = 0.0
	var c := foe
	var q := randf()
	if q < 0.36:
		G.main.drop_cash(randi_range(10, 60), c.global_position.lerp(global_position, 0.5) + Vector3.UP, false)
		c.state = "calm"; c.surrender(global_position); c.t = 2.2
		foe = null; _calm()
		person.play("laugh")
	elif q < 0.82:
		brawl(c)
		for o: NPCBody in crew():
			if randf() < 0.35 and o.state == "crew": o.brawl(c)
	else:
		foe = null
		c.state = "calm"; c.flee_from(global_position)
		target = c; vic = c; hot = 14.0; state = "guard"; react = 0.7; seen_t = 6.0
		G.say(self, "vm_beef", 3.0, 0.0)
var vic: NPCBody

func _crew(dt: float) -> void:
	think -= dt
	beef_t -= dt
	var boss := lead if is_instance_valid(lead) and lead.alive else self
	if think < 0:
		think = 0.5
		var p := G.player
		var l := p.global_position.distance_to(global_position)
		if p.alive and not p.car and not G.world.ignore and l < 3.0 and boss == self:
			warn += 0.5
			person.ik.look = p.global_position + Vector3.UP * 1.6
			if warn == 1.5 or warn == 5.0: G.say(self, "vm_gang", 3.0, 1.0)
			if warn > 9.0: rally(p); return
		else:
			warn = maxf(warn - 0.15, 0.0)
			person.ik.look = Vector3.INF
		if boss == self and beef_t < 0:
			beef_t = randf_range(3, 7)
			for o in G.npcs:
				var k := o.global_position.distance_to(global_position)
				if o.gang >= 0 and o.gang != gang and k < 46.0 and _los(o):
					rally(o); o.rally(self); return
				if o.role == "civ" and o.shop.is_empty() and o.gang < 0 and k < 24.0 and o.state in ["walk", "idle", "chat", "film"] and randf() < 0.75 and _los(o):
					beef_t = randf_range(16, 34)
					press(o); return
	var busy := boss != self and boss.state in ["hassle", "brawl"]
	if boss == self:
		if act != "":
			person.play(act); velocity = Vector3.ZERO
			if t < 0: act = ""; person.talk = 0.0
			return
		person.play(walk_anim, pace / SPD[walk_anim] / tall)
		if _move(goal, pace, dt, false):
			if randf() < 0.4: act = ["talk_a", "idle_b", "laugh"].pick_random(); t = randf_range(5, 14); person.talk = 1.0 if act == "talk_a" else 0.0
			_next(); state = "crew"
		return
	var slot := Basis(Vector3.UP, boss.face) * (Vector3(-0.95, 0, 0.9) if get_meta("slot", 0) == 0 else (Vector3(0.95, 0, 1.1) if get_meta("slot") == 1 else Vector3(0.1, 0, 2.0)))
	var to := boss.global_position + slot
	var far := to.distance_to(global_position)
	if far > 0.6 and (boss.act == "" or far > 1.6):
		var sp := clampf(boss.pace + (far - 0.7) * 0.9, 0.8, 4.2)
		person.play(walk_anim if sp < 2.3 else "jog", sp / SPD[walk_anim] / tall if sp < 2.3 else sp / 3.0)
		_move(to, sp, dt, far > 5.0)
	else:
		velocity = Vector3.ZERO
		var v := boss.global_position - global_position
		if busy and is_instance_valid(boss.foe): v = boss.foe.global_position - global_position
		if boss.act != "" or busy: face = rotate_toward(face, atan2(-v.x, -v.z), dt * 4.0)
		person.play("listen" if boss.act == "talk_a" else ("laugh" if busy and get_instance_id() % 2 else idle_anim))

func center() -> Vector3:
	return person.bones[0].global_position if not alive and person.bones.size() else global_position + Vector3.UP

func _bleed(dt: float) -> void:
	hp -= dt * 1.1
	drip -= dt
	if drip < 0:
		drip = randf_range(0.2, 0.5)
		if G.cfg.blood: G.gore.drop(global_position + Vector3(randf_range(-0.15, 0.15), 0.9, randf_range(-0.15, 0.15)), velocity * 0.5, randf_range(0.013, 0.024))
	if hp <= 0: die(global_position + Vector3.UP, Vector3.ZERO, null)

func _move(to: Vector3, sp: float, dt: float, solid: bool) -> bool:
	if bleed > 0: sp *= 0.62
	if person.hit_t > 0: sp *= 0.35
	var v := to - global_position
	v.y = 0
	var l := v.length()
	if l < 0.35:
		return true
	var dv := v / l
	face = rotate_toward(face, atan2(-dv.x, -dv.z), dt * 7.0)
	if solid:
		_slide(dv * sp, dt)
	else:
		var p := global_position + dv * minf(sp * dt, l)
		p.y = move_toward(p.y, G.city.ground_y(p.x, p.z), dt * 1.4)
		velocity = dv * sp
		global_position = p
	return false

func _slide(h: Vector3, dt: float) -> void:
	if h.length_squared() < 0.0001 and velocity.length_squared() < 0.0004 and is_on_floor(): return
	velocity.x = lerpf(velocity.x, h.x, minf(dt * 9, 1)); velocity.z = lerpf(velocity.z, h.z, minf(dt * 9, 1))
	velocity.y = velocity.y - 14.0 * G.world.gravity * dt if not is_on_floor() else maxf(velocity.y, -0.5)
	move_and_slide()

func _physics_process(dt: float) -> void:
	if not alive:
		return
	var d2 := global_position.distance_squared_to(G.cam.global_position)
	person.tick(dt, d2)
	person.rotation.y = face
	if bleed > 0.0:
		_bleed(dt)
		if not alive: return
	if global_position.y < -8.0:
		queue_free()
		return
	t -= dt
	match state:
		"walk", "cross":
			if state == "cross" and t < 0 and t > -20:
				var ax: int = get_meta("ax")
				var here := G.city.ground_y(global_position.x, global_position.z)
				if here > 0.05 and G.city.light_for(1 - ax) != "g" and global_position.distance_to(goal) > 14.0:
					person.play(idle_anim)
					velocity = Vector3.ZERO
					_glance(dt)
					return
			_glance(dt)
			think -= dt
			if think < 0:
				think = 0.35
				stuck_t = 0.0
				for n: Node3D in [G.player] + G.npcs:
					if n != self and n.global_position.distance_squared_to(global_position) < 1.0 and (n.global_position - global_position).dot(goal - global_position) > 0:
						stuck_t = 1.0 if get_instance_id() > n.get_instance_id() or n == G.player else 0.0
				for c in G.cars:
					if c.global_position.distance_squared_to(global_position) < 30.0:
						var l := c.to_local(global_position + (goal - global_position).normalized() * 0.9)
						if absf(l.x) < c.size.x * 0.5 + 0.3 and absf(l.z) < c.size.z * 0.5 + 0.3:
							stuck_t = 1.0
							if not c.ai: off = -off; goal += Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
			if stuck_t > 0:
				person.play(idle_anim)
				velocity = Vector3.ZERO
				if absf(global_position.x) < 9999 and randf() < dt * 0.4: goal += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)); stuck_t = 0
			else:
				if bleed > 0.0: person.play("limp", 1.1)
				else: person.play(walk_anim, pace / SPD[walk_anim] / tall)
				if _move(goal, pace, dt, false):
					if randf() < 0.22: relax()
					else: _next()
		"idle":
			person.play(act if act != "" else idle_anim)
			_glance(dt)
			if t < 0:
				_stop_act()
				_next()
		"tosit":
			person.play(walk_anim, pace / SPD[walk_anim] / tall)
			if _move(goal, pace, dt, false):
				state = "sit"
				t = randf_range(20, 60)
				person.hold("phone" if act == "sit_text" else "")
			elif t < 0: _stop_act(); _next()
		"sit":
			var b: Transform3D = G.city.benches[bench / 2]
			face = rotate_toward(face, b.basis.get_euler().y, dt * 5.0)
			if absf(angle_difference(face, b.basis.get_euler().y)) < 0.3 or t < 0:
				var up := t < 0.0
				person.play(idle_anim if up else act, 1.0, 0.45)
				global_position = global_position.move_toward(b * Vector3(0.4 if bench % 2 else -0.4, 0.0, -0.75 if up else 0.0), dt * 1.5)
			_glance(dt)
			if t < -0.8: _stop_act(); _next()
		"chat":
			if not is_instance_valid(pal) or not pal.alive or pal.state != "chat" or t < 0:
				if is_instance_valid(pal) and pal.alive and pal.state == "chat" and t < 0 and not (fem and pal.fem) and randf() < 0.14:
					brawl(pal)
					return
				if is_instance_valid(pal) and pal.state == "chat": pal.t = minf(pal.t, 0.5)
				pal = null
				person.talk = 0.0
				_next()
				return
			var v := pal.global_position - global_position
			face = rotate_toward(face, atan2(-v.x, -v.z), dt * 3.5)
			person.ik.look = pal.global_position + Vector3.UP * 1.6
			if has_meta("turn"):
				look_t -= dt
				if look_t < 0:
					look_t = randf_range(2.5, 6.0)
					var me := randf() < 0.5
					for q: NPCBody in [self, pal]:
						var on: bool = (q == self) == me
						q.person.talk = 1.0 if on else 0.0
						q.person.play(["talk_a", "talk_b", "talk_a"].pick_random() if on else ["listen", "listen", "idle_c", "laugh"].pick_random(), 1.0, 0.4)
		"crew": _crew(dt)
		"hassle": _hassle(dt)
		"brawl": _brawl(dt)
		"clerk":
			person.play(idle_anim)
			_glance(dt)
		"startle", "pressed":
			velocity = Vector3.ZERO
			var v := threat - global_position
			if v.length() > 0.5: face = rotate_toward(face, atan2(-v.x, -v.z), dt * 9.0)
			person.play("idle_b" if state == "startle" else "listen", 2.0 if state == "startle" else 1.0, 0.12)
			_slide(Vector3.ZERO, dt)
			if t < 0:
				if state == "startle": _panic()
				else: _rejoin()
		"report":
			velocity = Vector3.ZERO
			person.play("call", 1.3)
			person.talk = 1.0
			if t < 0:
				_stop_act(); _rejoin()
				if G.shooter == G.player and G.world.police and G.player.alive:
					if G.wanted == 0: G.notify("Someone called the cops"); G.crime(0.7)
					else: G.last_crime = Time.get_ticks_msec() / 1000.0
		"film", "hands", "cower":
			velocity = Vector3.ZERO
			var v := threat - global_position
			if state != "cower": face = rotate_toward(face, atan2(-v.x, -v.z), dt * 6.0)
			person.play({film = "film", hands = "handsup", cower = "cower"}[state], 1.0, 0.18)
			person.scream = move_toward(person.scream, 0.0 if state == "film" else 0.25, dt)
			_slide(Vector3.ZERO, dt)
			if t < 0:
				_stop_act()
				person.scream = 0.0
				if state == "film": _rejoin()
				else: flee_from(threat)
		"dance":
			person.play("dance_a" if get_instance_id() % 2 else "dance_b")
		"flee":
			think -= dt
			if think < 0:
				think = 0.6
				if global_position.distance_to(threat) < 70.0:
					for o in G.npcs:
						if o.role == "civ" and o != self and o.state in ["walk", "idle", "chat", "sit", "film"] and o.global_position.distance_squared_to(global_position) < 40.0 and randf() < 0.3: o.hear(threat, 999.0)
				var away := global_position - threat
				away.y = 0
				away = away.normalized() if away.length() > 0.1 else Vector3.RIGHT
				var best := -1e9
				for i in 8:
					var q := away.rotated(Vector3.UP, (i - 3.5) * 0.4)
					var h := G.ray(global_position + Vector3.UP * 0.9, global_position + Vector3.UP * 0.9 + q * 7.0, G.WORLD | G.CAR)
					var s: float = q.dot(away) * 3.0 + (h.position.distance_to(global_position) if h else 7.0)
					if s > best:
						best = s
						goal = global_position + q * 8.0
				if way.size():
					goal = way[0]
					if global_position.distance_to(goal) < 1.1: way.remove_at(0)
			if bleed > 0.0: person.play("limp", 2.1)
			else: person.play(run_anim, 1.65 if run_anim == "run_b" else 1.28)
			_move(goal, 5.1 if bleed == 0.0 else 2.2, dt, true)
			person.scream = maxf(person.scream - dt * 0.3, 0.15)
			if t < 0:
				person.scream = 0.0
				if not called and randf() < 0.3 and global_position.distance_to(threat) > 25.0:
					called = true
					state = "report"; t = 5.0; person.hold("phone")
				else: _rejoin()
		"guard":
			_combat(dt)

func _glance(dt: float) -> void:
	look_t -= dt
	if look_t > 0: return
	look_t = 0.4
	person.ik.look = Vector3.INF
	if state != "idle" and state != "walk" and state != "sit" and state != "clerk": return
	var p := G.player
	var v := p.global_position - global_position
	var l := v.length()
	if l > 7.0 or p.car: return
	if act in ["", "idle_a", "idle_b", "idle_c", "idle_d", "sit"] and v.dot(Vector3(-sin(face), 0, -cos(face))) > 0.1 * l:
		person.ik.look = p.global_position + Vector3.UP * 1.6
		if l < 1.7 and state == "walk" and randf() < 0.12: G.say(self, ("vf_" if fem else "vm_") + "chat", -2.0, 14.0)
		if l < 3.6 and state == "idle" and t < 1e6 and act != "wave" and randf() < 0.05: act = "wave"; t = 3.0; person.hold("")
	if state != "idle" or l > 5.0 or t > 1e6: return
	for o in G.npcs:
		if o != self and o.alive and o.role == "civ" and o.state == "idle" and o.t < 1e6 and o.global_position.distance_squared_to(global_position) < 4.0: chat_with(o); return

func _rejoin() -> void:
	state = "walk"
	bi = Vector2i(clampi(int((global_position.x + City.HALF) / City.PITCH), 0, City.N - 1), clampi(int((global_position.z + City.HALF) / City.PITCH), 0, City.N - 1))
	var best := 1e9
	for i in 4:
		var k := corner(bi, i).distance_to(global_position)
		if k < best:
			best = k; ci = i
	goal = corner(bi, ci)

func _hostile(o: Node3D) -> bool:
	if o == G.player:
		if not G.player.alive or G.world.ignore: return false
		return mad or (role == "cop" and G.wanted > 0)
	if o is NPCBody:
		if not o.alive or o == self: return false
		match role:
			"gang": return o.role in ["cop", "guard"] and (gang < 0 or hot > 0) or o == vic or (gang >= 0 and o.role == "gang" and o.gang != gang)
			"cop": return o.role == "gang" and (o.gang < 0 or o.hot > 0) or (o.role == "guard" and G.wanted > 0 and not o.mad and o.pinned)
			"guard": return pinned and shop.is_empty() and not has_meta("post") and (o.role == "gang" or (o.role == "cop" and G.wanted > 0))
	return false

func _los(o: Node3D) -> bool:
	var e: Vector3 = o.car.global_position + Vector3.UP if o == G.player and G.player.car else o.global_position + Vector3.UP * 1.3
	var h := G.ray(global_position + Vector3.UP * 1.5, e, G.WORLD | G.PROP | G.CAR)
	if h and h.collider is Breakable and h.collider.kind == "glass": h = {}
	return h.is_empty() or (o == G.player and h.collider == G.player.car)

func _combat(dt: float) -> void:
	think -= dt
	seen_t -= dt
	hot -= dt
	gs_t -= dt
	if gang >= 0 and hot < 0 and (target == null or seen_t < -4.0): vic = null; _calm(); return
	if think < 0:
		think = 0.25 + randf() * 0.15
		var best := 70.0
		var pick: Node3D = null
		for o: Node3D in [G.player] + G.npcs:
			if _hostile(o):
				var k := o.global_position.distance_to(global_position)
				if o == G.player and role == "cop" and k > 48.0: continue
				if o == target: k *= 0.7
				if k < best:
					best = k; pick = o
		if pick != target and not (is_instance_valid(target) and _hostile(target) and seen_t > 0 and pick == null):
			target = pick
			react = randf_range(0.35, 0.9)
		if not is_instance_valid(target) or (target != G.player and not target.alive) or (target == G.player and not _hostile(target)): target = null
		see = target != null and _los(target)
		if see: seen_t = 6.0
		strafe = [0.0, 0.0, -1.0, 1.0][randi() % 4]
	if (role != "gang" or gang >= 0) and (target != null) != (person.gun != null) and (role != "guard" or has_meta("post")):
		person.set_gun(get_meta("gun") if target else "")
	person.ik.target_weight = 1.0 if target and person.gun else 0.0
	person.ik.target_carry = 0.0
	if target == null:
		person.ik.pitch = 0
		person.ik.legs_yaw = 0
		if role == "guard" and not has_meta("post") and G.player.global_position.distance_to(global_position) > 4.5:
			var far := G.player.global_position.distance_to(global_position) > 9
			person.play("run" if far else walk_anim, 1.2)
			_move(G.player.global_position, 5.2 if far else 1.8, dt, true)
			if far and global_position.distance_to(G.player.global_position) > 60: global_position = G.player.global_position + Vector3(2, 0.2, 2)
		elif role == "cop" and has_meta("leave"):
			person.play(walk_anim, 1.2)
			if _move(goal, 1.6, dt, true): _next(); state = "guard"
		else:
			person.play(idle_anim)
			_slide(Vector3.ZERO, dt)
		return
	var tp := target.global_position + Vector3.UP * (1.25 if not (target == G.player and G.player.crouch) else 0.8)
	var v := tp - (global_position + Vector3.UP * 1.45)
	var dist := v.length()
	var fr: float = {shotgun = 11.0, pistol = 20.0, smg = 22.0}.get(get_meta("gun"), 32.0)
	if see and dist < fr:
		face = rotate_toward(face, atan2(-v.x, -v.z), dt * 6.0)
		person.ik.pitch = lerpf(person.ik.pitch, atan2(v.y, Vector2(v.x, v.z).length()), minf(dt * 8, 1))
		var side := Vector3(-v.z, 0, v.x).normalized() * strafe
		if strafe != 0 and dist > 5:
			person.play("walk_a", 1.4)
			person.ik.legs_yaw = lerpf(person.ik.legs_yaw, -strafe * 1.2, minf(dt * 8, 1))
			_slide(side * 1.9, dt)
		else:
			person.play("kneel" if dist > 13.0 and get_instance_id() % 3 == 0 else "idle_a", 1.0, 0.3)
			person.ik.legs_yaw = lerpf(person.ik.legs_yaw, 0, minf(dt * 8, 1))
			_slide(Vector3.ZERO, dt)
		react -= dt
		shot_t -= dt
		if shot_t < 0 and react < 0 and absf(angle_difference(face, atan2(-v.x, -v.z))) < 0.2 and person.ik.weight > 0.9:
			_shoot(v.normalized(), dist)
	else:
		person.ik.legs_yaw = lerpf(person.ik.legs_yaw, 0, minf(dt * 8, 1))
		person.ik.pitch = lerpf(person.ik.pitch, -0.5, minf(dt * 5, 1))
		var lost := not see and role == "cop" and target == G.player
		var last: Vector3 = G.seen_pos if lost else target.global_position
		var to := last
		if lost and global_position.distance_to(last) < 5.0:
			person.ik.target_carry = 1.0
			person.play("idle_a")
			face += sin(Time.get_ticks_msec() * 0.0008 + get_instance_id() % 7) * dt * 1.6
			_slide(Vector3.ZERO, dt)
			return
		if not see and dist > 6:
			stuck_t -= dt
			if stuck_t < 0:
				stuck_t = 0.8
				var best := 1e9
				for c in G.city.corners:
					var a := c.distance_to(global_position)
					if a < 3.0 or a > 75.0: continue
					var k := c.distance_to(last) + a * 0.55
					if k < best:
						var h := G.ray(global_position + Vector3.UP * 0.8, c + Vector3.UP * 0.8, G.WORLD)
						if h.is_empty():
							best = k; goal = c
			if best_goal_ok(): to = goal
		person.ik.target_carry = 1.0
		person.play("run", 1.05)
		_move(to, 4.4, dt, true)

func best_goal_ok() -> bool:
	return goal.distance_to(global_position) > 1.0

func _shoot(v: Vector3, dist: float) -> void:
	if not person.gun or absf(v.y) > 0.98: return
	if burst <= 0:
		burst = randi_range(3, 7) if gd.auto else randi_range(1, 3)
	burst -= 1
	shot_t = 60.0 / gd.rpm * (1.0 if gd.auto else 2.2) if burst > 0 else randf_range(0.6, 1.5)
	mag -= 1
	if mag <= 0:
		mag = gd.mag
		shot_t = gd.reload + 0.4
		person.ik.reload_t = gd.reload
		G.play3("mag_out", global_position, -6.0, 5.0)
	var sp := deg_to_rad(2.4 + gd.hip * 0.5 + (2.0 if target == G.player and Vector2(target.velocity.x, target.velocity.z).length() > 5 else 0.0))
	var mz := person.gun.global_transform * person.gun.pt("muzzle")
	person.gun.bang()
	person.ik.kick = 1.0
	G.fx.muzzle(mz, v, false)
	G.shot3(gd.snd, mz)
	for i in gd.get("pellets", 1):
		var q := v.rotated(Vector3.UP, randfn(0, sp * 0.6)).rotated(v.cross(Vector3.UP).normalized(), randfn(0, sp * 0.5))
		var e := G.hitscan(global_position + Vector3.UP * 1.45 + v * 0.35, q, 160.0, gd.dmg * (0.25 if target == G.player else 0.8), self, [get_rid()])
		if i < 3: G.fx.tracer(mz, e)
	if gang >= 0: hot = maxf(hot, 10.0)
	G.shooter = self
	if gs_t < 0: gs_t = 0.35; G.gunshot(global_position, 60.0, v)
	if target == G.player and randf() < 0.35: G.play3("whiz", G.cam.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), -4.0, 5.0, 0.15)
	if role == "cop" and randf() < 0.06 or role == "gang" and randf() < 0.05: G.say(self, "vm_cop" if role == "cop" else "vm_beef", 3.0, 7.0)
