class_name Life extends Node
const HERDS := [["deer", 4, Vector2(-30, -120)], ["deer", 3, Vector2(120, -120)], ["deer", 3, Vector2(-120, 90)], ["wolf", 3, Vector2(-150, -40)], ["fox", 1, Vector2(40, 60)], ["fox", 1, Vector2(-20, -70)], ["fox", 1, Vector2(140, 70)], ["cow", 5, Vector2(80, -88)], ["cow", 2, Vector2(-92, 48)], ["wolf", 2, Vector2(60, 110)], ["deer", 2, Vector2(-110, -100)]]
const PATROLS := [
	[0, [Vector2(-56, -84), Vector2(-72, -104), Vector2(-54, -112), Vector2(-40, -96)]], [3, [Vector2(-72, -104), Vector2(-54, -112), Vector2(-40, -96), Vector2(-56, -84)]],
	[2, [Vector2(-60, -76), Vector2(-68, -34), Vector2(-62, 2), Vector2(-28, 20)]], [1, [Vector2(76, -34), Vector2(52, -26), Vector2(36, -8), Vector2(52, -26)]],
	[4, [Vector2(98, -60), Vector2(88, -48), Vector2(76, -34), Vector2(74, -16)]], [5, [Vector2(100, -8), Vector2(128, 14), Vector2(150, 20), Vector2(128, 14)]]]
var main: Node3D
var herds := []
var squads := []
var t := 0.

func _ready() -> void:
	for h: Array in HERDS:
		var l := []
		for i in h[1]:
			l.append(animal(h, h[2]))
		herds.append(l)
	for p: Array in PATROLS:
		squads.append(soldier(p, 0))

func open_spot(c: Vector2, r: float) -> Vector3:
	var q := c
	for i in 30:
		q = c + Vector2(randf_range(-r, r), randf_range(-r, r))
		if Town.clear_of(q.x, q.y, 1.):
			break
	return Vector3(q.x, main.world.h(q.x, q.y), q.y)

func animal(h: Array, c: Vector2) -> Animal:
	return main.put_animal(h[0], open_spot(c, 9.), randf() * TAU)

func soldier(p: Array, i: int) -> Npc:
	var a: Vector2 = p[1][i]
	var n: Npc = main.put_npc(Vector3(a.x, main.world.h(a.x, a.y), a.y), randf() * TAU, p[0])
	n.patrol = p[1]
	n.patrol_i = i
	return n

func gone(n: Variant) -> bool:
	return not is_instance_valid(n) or (n.dead and n.global_position.distance_to(main.player.global_position) > 90.)

func _process(dt: float) -> void:
	t += dt
	if t < 6.:
		return
	t = 0.
	var me: Vector3 = main.player.global_position
	for i in herds.size():
		for k in herds[i].size():
			if gone(herds[i][k]):
				var c: Vector2 = HERDS[i][2]
				if c.distance_to(Vector2(me.x, me.z)) < 110.:
					c = Vector2(-c.y, c.x)
				if c.distance_to(Vector2(me.x, me.z)) < 110.:
					continue
				if is_instance_valid(herds[i][k]):
					herds[i][k].queue_free()
				herds[i][k] = animal(HERDS[i], c)
				return
	for i in squads.size():
		if gone(squads[i]):
			for j in (PATROLS[i][1] as Array).size():
				var a: Vector2 = PATROLS[i][1][j]
				if a.distance_to(Vector2(me.x, me.z)) > 100.:
					if is_instance_valid(squads[i]):
						squads[i].queue_free()
					squads[i] = soldier(PATROLS[i], j)
					return
