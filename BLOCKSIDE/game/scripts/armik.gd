class_name ArmIK
extends SkeletonModifier3D

var sk: Skeleton3D
var ids := {}
var hand := {}
var len1 := {}
var len2 := {}
var gun: Gun
var fp := false
var gun_xf := Transform3D.IDENTITY
var weight := 0.0
var target_weight := 0.0
var pitch := 0.0
var legs_yaw := 0.0
var kick := 0.0
var left_off := Vector3.ZERO
var left_free := 0.0
var kind := ""
var look := Vector3.INF
var ly := 0.0
var lp := 0.0
var reload_t := 0.0
var carry := 0.0
var target_carry := 0.0
var lean := 0.0
var aw := 0.0

func grip_right(k: String) -> void:
	_fingers("Right", 0.75 if k == "cup" else 0.5, 0.7 if k == "cup" else 0.45)

var fl_t := 0.0
var fl_p := 0.0
var fl_a := Vector3.RIGHT
var fl_b := []

func flinch(bone: String, dir: Vector3, power: float) -> void:
	fl_t = 0.34
	fl_p = clampf(power, 0.2, 1.1)
	fl_a = Vector3.UP.cross(Vector3(dir.x, 0, dir.z)).normalized() if Vector2(dir.x, dir.z).length() > 0.05 else Vector3.RIGHT
	if bone.contains("Leg") or bone.contains("Foot"):
		fl_b = [[bone.replace("Foot", "Leg"), 0.7], ["Spine", 0.4], ["Spine2", -0.15]]
	elif bone.contains("Arm") or bone.contains("Hand"):
		fl_b = [["Spine1", 0.3], ["Left" + "Arm" if bone.begins_with("Left") else "RightArm", 0.9]]
	else:
		fl_b = [["Spine", 0.25], ["Spine1", 0.35], ["Head", -0.35 if bone != "Head" else 0.8]]

const OFFS := {pistol = Vector3(-0.045, -0.0, 0.5), rifle = Vector3(-0.075, -0.045, 0.36), rpg = Vector3(-0.17, 0.02, 0.12), heavy = Vector3(-0.16, -0.62, 0.42), melee = Vector3(-0.2, -0.3, 0.35)}

func setup(s: Skeleton3D) -> void:
	sk = s
	for i in s.get_bone_count():
		ids[s.get_bone_name(i)] = i
	for side: String in ["Left", "Right"]:
		var r := func(n: String) -> Vector3: return s.get_bone_global_rest(ids[side + n]).origin
		var h: Vector3 = (r.call("HandMiddle1") - r.call("Hand")).normalized()
		var across: Vector3 = r.call("HandIndex1") - r.call("HandPinky1")
		var p := h.cross(across).normalized()
		if p.y > 0: p = -p
		p = (p - h * p.dot(h)).normalized()
		hand[side] = Basis(h, p, h.cross(p))
		len1[side] = r.call("Arm").distance_to(r.call("ForeArm"))
		len2[side] = r.call("ForeArm").distance_to(r.call("Hand"))
	for side: String in ["Left", "Right"]:
		_fingers(side, 0.42, 0.34)

func _fingers(side: String, a: float, idx: float) -> void:
	var k: Vector3 = hand[side].z
	for f: String in ["Index", "Middle", "Ring", "Pinky"]:
		var w: float = idx if f == "Index" else a * {Middle = 1.0, Ring = 1.12, Pinky = 1.2}[f] if a < 0.8 else a
		for j in 3:
			sk.set_bone_pose_rotation(ids["%sHand%s%d" % [side, f, j + 1]], Quaternion(k, w * [0.9, 1.15, 0.8][j]))
	var h: Vector3 = hand[side].x
	for j in 3:
		sk.set_bone_pose_rotation(ids["%sHandThumb%d" % [side, j + 1]], Quaternion((k * 0.7 + h * (0.5 if side == "Left" else -0.5)).normalized(), a * [0.25, 0.5, 0.55][j]))

func _aim_finger(side: String, f: String, t: Array) -> void:
	var q := Quaternion.IDENTITY
	var rest := Vector3.ZERO
	for j in 3:
		var i: int = ids["%sHand%s%d" % [side, f, j + 1]]
		if j < 2: rest = (sk.get_bone_global_rest(ids["%sHand%s%d" % [side, f, j + 2]]).origin - sk.get_bone_global_rest(i).origin).normalized()
		var g := Quaternion(rest, (t[j] as Vector3).normalized())
		sk.set_bone_pose_rotation(i, q.inverse() * g)
		q = g

func set_gun(g: Gun) -> void:
	gun = g
	kind = g.d.kind if g else ""
	target_weight = 1.0 if g else 0.0
	if g:
		_fingers("Right", 1.15, 0.2 if kind != "melee" else 1.2)
		_fingers("Left", 0.95 if kind != "rpg" else 1.2, 0.85)
		for side: String in ["Right", "Left"]:
			var b := hand[side] as Basis
			var u: Vector3 = (sk.get_bone_global_rest(ids[side + "HandIndex1"]).origin - sk.get_bone_global_rest(ids[side + "HandPinky1"]).origin).normalized()
			if side == "Left" and kind != "pistol" and kind != "melee":
				_aim_finger(side, "Thumb", [b.x * 0.5 + u * 0.75 + b.y * 0.4, b.x * 0.8 + u * 0.4 + b.y * 0.42, b.x * 0.9 + u * 0.2 + b.y * 0.4])
				continue
			_aim_finger(side, "Thumb", [b.x * 0.75 + u * 0.55 + b.y * 0.22, b.x * 0.97 + u * 0.1 - b.y * 0.02, b.x * 0.98 - u * 0.06 - b.y * 0.02])
			if side == "Right" and kind != "melee": _aim_finger(side, "Index", [b.x * 0.95 - b.y * 0.3, b.x * 0.9 + b.y * 0.25, b.x * 0.55 + b.y * 0.8])
	else:
		for side: String in ["Left", "Right"]:
			_fingers(side, 0.42, 0.34)

func _process_modification_with_delta(dt: float) -> void:
	weight = move_toward(weight, target_weight, dt * 5.0)
	carry = move_toward(carry, target_carry, dt * (4.0 if target_carry > carry else 9.0))
	var c := smoothstep(0.0, 1.0, carry)
	aw = weight * (1.0 - c) if kind == "pistol" or kind == "melee" else weight
	kick = lerpf(kick, 0.0, minf(dt * 14.0, 1.0))
	if lean > 0.01 and not fp:
		for q: Array in [["Spine", 0.6], ["Spine1", 0.4], ["Neck", -0.25], ["Head", 0.1]]:
			var g := sk.get_bone_global_pose(ids[q[0]])
			g.basis = Basis(Vector3.RIGHT, lean * q[1]) * g.basis
			sk.set_bone_global_pose(ids[q[0]], g)
	if absf(legs_yaw) > 0.01 and not fp:
		var h := sk.get_bone_global_pose(ids.Hips)
		h.basis = Basis(Vector3.UP, legs_yaw) * h.basis
		sk.set_bone_global_pose(ids.Hips, h)
	if fl_t > 0.0:
		fl_t -= dt
		var k := sin(clampf(1.0 - fl_t / 0.34, 0.0, 1.0) * PI) * fl_p
		for q: Array in fl_b:
			var i: int = ids[q[0]]
			var g := sk.get_bone_global_pose(i)
			g.basis = Basis(fl_a, k * q[1]) * g.basis
			sk.set_bone_global_pose(i, g)
	if weight < 0.01 or not is_instance_valid(gun):
		var y := 0.0; var p := 0.0
		if look != Vector3.INF:
			var h := sk.get_bone_global_pose(ids.Head)
			var v := sk.global_transform.affine_inverse() * look - h.origin
			var f := h.basis.z
			y = angle_difference(atan2(f.x, f.z), atan2(v.x, v.z))
			p = clampf(-atan2(v.y, Vector2(v.x, v.z).length()) + asin(clampf(f.y, -1, 1)), -0.5, 0.5)
			if absf(y) > 1.7: y = 0.0; p = 0.0
			y = clampf(y, -1.05, 1.05)
		ly = lerpf(ly, y, minf(dt * 5.0, 1.0)); lp = lerpf(lp, p, minf(dt * 5.0, 1.0))
		if absf(ly) + absf(lp) > 0.01:
			for q: Array in [["Spine2", 0.15], ["Neck", 0.35], ["Head", 0.5]]:
				var g := sk.get_bone_global_pose(ids[q[0]])
				g.basis = Basis(Vector3.UP, ly * q[1]) * Basis(g.basis.x.normalized(), lp * q[1]) * g.basis
				sk.set_bone_global_pose(ids[q[0]], g)
		return
	if not fp and reload_t > 0.0:
		reload_t -= dt
		left_off = Vector3(-0.02, -0.17, 0.12) * smoothstep(0.0, 0.3, reload_t) * (0.75 + 0.25 * sin(reload_t * 9.0))
	var aim := Basis(Vector3.RIGHT, -pitch)
	if not fp:
		var tw: float = {pistol = -0.12, rifle = -0.66, rpg = -0.3, heavy = -0.35, melee = -0.2}[kind]
		for q: Array in [["Spine", 0.35], ["Spine1", 0.7], ["Spine2", 1.0]]:
			var g := sk.get_bone_global_pose(ids[q[0]])
			var t := Basis(Vector3.RIGHT, -pitch * q[1] * 0.75) * Basis(Vector3.UP, tw * q[1])
			g.basis = Basis(g.basis.get_rotation_quaternion().slerp(t.get_rotation_quaternion(), weight * (0.5 + 0.5 * q[1]) * (1.0 - c)))
			sk.set_bone_global_pose(ids[q[0]], g)
		var hd := sk.get_bone_global_pose(ids.Head)
		hd.basis = Basis(hd.basis.get_rotation_quaternion().slerp((aim * Basis(Vector3.BACK, 0.12 if kind != "pistol" else 0.0)).get_rotation_quaternion(), weight * (1.0 - c)))
		sk.set_bone_global_pose(ids.Head, hd)
		if kind == "melee":
			var hb := sk.get_bone_global_pose(ids.RightHand)
			gun.transform = Transform3D(hb.basis * hand.Right * Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)), hb.origin + hb.basis * (hand.Right.x * 0.085 + hand.Right.y * 0.03))
			return
		gun_xf = Transform3D(aim * Basis(Vector3.UP, PI), hd.origin + aim * (OFFS[kind] - Vector3(0, 0, kick * 0.06)))
		if c > 0.001 and kind != "pistol":
			var ch := sk.get_bone_global_pose(ids.Spine2)
			var cb := ch.basis.orthonormalized() * Basis.looking_at(Vector3(0.6, -0.52, 0.5).normalized(), Vector3(0.15, 1.0, 0.1))
			gun_xf = gun_xf.interpolate_with(Transform3D(cb, ch.origin + ch.basis.orthonormalized() * Vector3(-0.15, -0.13, 0.25) - cb * gun.pt("grip")), c)
		gun.transform = gun_xf
	var grip := gun_xf * gun.pt("grip")
	var gb := gun_xf.basis
	var drop := 0.0 if not fp or kind == "melee" else 0.055 if kind == "pistol" else 0.015
	_arm("Right", grip + gb * Vector3(0.03, 0.028 - drop, 0.082), Basis(gb * Vector3(-0.08, -0.22 + drop * 7.0, -0.97).normalized(), gb * Vector3(-0.97, -0.2, 0.12).normalized(), Vector3.ZERO), gb * Vector3(0.55, -0.8, 0.3))
	if not fp and kind == "pistol" and aw < 0.999:
		var hp := sk.get_bone_global_pose(ids.RightHand)
		var hx := Vector3(-0.08, -0.22, -0.97).normalized()
		var hy := Vector3(-0.97, -0.2, 0.12).normalized()
		hy = (hy - hx * hy.dot(hx)).normalized()
		var nb: Basis = hp.basis.orthonormalized() * hand.Right * Basis(hx, hy, hx.cross(hy)).transposed()
		gun.transform = Transform3D(nb, hp.origin - nb * (gun.pt("grip") + Vector3(0.03, 0.028, 0.082)))
	if kind == "melee":
		_arm("Left", grip + gb * Vector3(-0.03, 0.028, -0.03), Basis(gb * Vector3(0.1, -0.22, -0.97).normalized(), gb * Vector3(0.97, -0.2, 0.12).normalized(), Vector3.ZERO), gb * Vector3(-0.5, -0.8, 0.3))
		return
	var fore := gun_xf * (gun.pt("fore") + left_off)
	if kind == "pistol":
		_arm("Left", fore + gb * Vector3(-0.045, 0.012 - drop, 0.07), Basis(gb * Vector3(0.42, -0.3 + drop * 7.0, -0.85).normalized(), gb * Vector3(0.86, 0.1, 0.4).normalized(), Vector3.ZERO), gb * Vector3(-0.6, -0.8, 0.2))
	elif kind == "rpg":
		_arm("Left", fore + gb * Vector3(-0.04, 0.0, 0.075), Basis(gb * Vector3(0.2, -0.1, -0.95).normalized(), gb * Vector3(0.95, 0.0, 0.2).normalized(), Vector3.ZERO), gb * Vector3(-0.6, -0.8, 0.2))
	else:
		_arm("Left", fore + gb * Vector3(-0.038, -0.042, 0.058), Basis(gb * Vector3(0.58, 0.16, -0.8).normalized(), gb * Vector3(0.16, 0.95, 0.26).normalized(), Vector3.ZERO), gb * Vector3(-0.45, -0.9, 0.1))

func _arm(side: String, target: Vector3, hb: Basis, pole: Vector3) -> void:
	var ai: int = ids[side + "Arm"]; var fi: int = ids[side + "ForeArm"]; var hi: int = ids[side + "Hand"]
	var A := sk.get_bone_global_pose(ai)
	var a := A.origin
	var l1: float = len1[side]; var l2: float = len2[side]
	var v := target - a
	if fp and v.length() > (l1 + l2) * 0.97:
		a += v.normalized() * (v.length() - (l1 + l2) * 0.97)
		v = target - a
	var dist := clampf(v.length(), 0.08, (l1 + l2) * 0.995)
	var dir := v.normalized()
	target = a + dir * dist
	var ca := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	pole = (pole - dir * pole.dot(dir)).normalized()
	var e := a + dir * l1 * ca + pole * l1 * sqrt(1.0 - ca * ca)
	var r1 := (sk.get_bone_global_rest(fi).origin - sk.get_bone_global_rest(ai).origin).normalized()
	var r2 := (sk.get_bone_global_rest(hi).origin - sk.get_bone_global_rest(fi).origin).normalized()
	var q1 := Quaternion(r1, (e - a).normalized())
	var h := hb.x; var p := (hb.y - h * hb.y.dot(h)).normalized()
	var hr: Basis = Basis(h, p, h.cross(p)) * hand[side].inverse()
	var fd := (target - e).normalized()
	var q2 := Quaternion(r2, fd)
	var rel := (hr.get_rotation_quaternion() * q2.inverse()).normalized()
	var tw := 2.0 * atan2(Vector3(rel.x, rel.y, rel.z).dot(fd), rel.w)
	q2 = Quaternion(fd, wrapf(tw, -PI, PI) * 0.55) * q2
	if aw < 0.99:
		q1 = A.basis.get_rotation_quaternion().slerp(q1, aw)
	sk.set_bone_global_pose(ai, Transform3D(Basis(q1), a))
	var F := sk.get_bone_global_pose(fi)
	F.basis = Basis(q2 if aw > 0.99 else F.basis.get_rotation_quaternion().slerp(q2, aw))
	sk.set_bone_global_pose(fi, F)
	var H := sk.get_bone_global_pose(hi)
	H.basis = hr if aw > 0.99 else Basis(H.basis.get_rotation_quaternion().slerp(hr.get_rotation_quaternion(), aw))
	sk.set_bone_global_pose(hi, H)
