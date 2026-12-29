class_name ManMod extends SkeletonModifier3D
var twist := 0.
var bend := 0.
var look := Vector2.ZERO
var rag: Array = []
var pose: Array = []
var chain: Array[int] = []

func _process_modification() -> void:
	var sk := get_skeleton()
	if not pose.is_empty():
		for i in pose.size():
			sk.set_bone_pose_position(i, pose[i].origin)
			sk.set_bone_pose_rotation(i, pose[i].basis.get_rotation_quaternion())
		return
	if not rag.is_empty():
		var inv := sk.global_transform.affine_inverse()
		for r: Array in rag:
			if is_instance_valid(r[1]):
				sk.set_bone_global_pose(r[0], inv * (r[1] as Node3D).global_transform)
		return
	if chain.is_empty():
		for n: String in ["Spine", "Spine1", "Spine2", "Neck", "Head"]:
			chain.append(sk.find_bone(n))
	for i in 5:
		var sp := i < 3
		var y := (-twist / 3. if sp else 0.) + (look.x * .5 if not sp else 0.)
		var x := (bend / 3. if sp else look.y * .5)
		if absf(x) + absf(y) > .001:
			var t := sk.get_bone_global_pose(chain[i])
			t.basis = Basis(Vector3.UP, y) * Basis(Vector3.RIGHT, x) * t.basis
			sk.set_bone_global_pose(chain[i], t)
