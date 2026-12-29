class_name ArmIK extends SkeletonModifier3D
const REACH := .985
var shoulder := {"L": Vector3(-.17, -.24, .06), "R": Vector3(.18, -.24, .08)}
var pole := {"L": Vector3(-.45, -1, .1), "R": Vector3(.6, -1, .15)}
var elbow := {"L": Vector3(-.36, -.21, .04), "R": Vector3(.25, -.26, .08)}
var gun_kind := "rifle"
var bones := {}
var axis := {}

func _ready() -> void:
	var sk := get_skeleton()
	for s: String in ["L", "R"]:
		var b := []
		for part: String in ["arm", "elbow", "wrist"]:
			for i in sk.get_bone_count():
				if sk.get_bone_name(i).begins_with("%s_%s" % [s, part]):
					b.append(i)
					break
		bones[s] = b

func _process_modification() -> void:
	var sk := get_skeleton()
	var to_sk := sk.global_transform.affine_inverse() * (get_node("../..").get_parent() as Node3D).global_transform
	for s: String in bones:
		var b: Array = bones[s]
		var arm := sk.get_bone_global_pose(b[0])
		var elb := sk.get_bone_global_pose(b[1])
		var wri := sk.get_bone_global_pose(b[2])
		var la := arm.origin.distance_to(elb.origin)
		var lb := elb.origin.distance_to(wri.origin)
		var sh: Vector3 = to_sk * ((shoulder[s] as Vector3))
		var d := wri.origin - sh
		if d.length() > (la + lb) * REACH:
			sh = wri.origin - d.normalized() * (la + lb) * REACH
			d = wri.origin - sh
		var l := d.length()
		var u := d / l
		var p: Vector3 = to_sk.basis * (Vector3(-.12, -1, .12) if s == "L" and gun_kind == "rifle" else pole[s] as Vector3)
		p = (p - u * p.dot(u)).normalized()
		var x := (la * la - lb * lb + l * l) / (2. * l)
		var e := sh + u * x + p * sqrt(maxf(la * la - x * x, 1e-8))
		if gun_kind == "pistol":
			var to: Vector3 = to_sk * (elbow[s] as Vector3)
			e = wri.origin + (to - wri.origin).normalized() * lb
			sh = e + to_sk.basis * (Vector3(0, .35, 1).normalized() * la)
		var old_f := (wri.origin - elb.origin).normalized()
		var old_u := (elb.origin - arm.origin).normalized()
		elb.basis = Basis(Quaternion(old_f, (wri.origin - e).normalized())) * elb.basis
		arm.basis = Basis(Quaternion(old_u, (e - sh).normalized())) * arm.basis
		arm.origin = sh
		elb.origin = e
		sk.set_bone_global_pose(b[0], arm)
		sk.set_bone_global_pose(b[1], elb)
		sk.set_bone_global_pose(b[2], wri)
