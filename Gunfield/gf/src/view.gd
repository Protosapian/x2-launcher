class_name View extends Node3D
var gun: Node3D
var skel: Skeleton3D
var anim: AnimationPlayer
var parts := {}
const LOW := {"rifle": [Vector3(.11, -.215, -.30), Vector3(-13, 36, 16)], "pistol": [Vector3(.05, -.22, -.33), Vector3(-30, 16, 0)]}
const UP := {"rifle": [Vector3(.062, -.118, -.225), Vector3(1.5, 4, -2)], "pistol": [Vector3(.05, -.12, -.40), Vector3(1, 3, 0)]}

func stance(kind: String, raised: float) -> void:
	var a: Array = LOW[kind]
	var b: Array = UP[kind]
	position = (a[0] as Vector3).lerp(b[0], raised)
	quaternion = Quaternion.from_euler(a[1] * PI / 180.).slerp(Quaternion.from_euler(b[1] * PI / 180.), raised)

func setup(id: String) -> void:
	gun = Node3D.new()
	gun.name = "Gun"
	add_child(gun)
	var src: Node3D = load("res://a/guns/%s.glb" % id).instantiate()
	for m: Node in src.find_children("*", "MeshInstance3D", true, false):
		m.owner = null
		m.get_parent().remove_child(m)
		gun.add_child(m)
		parts[str(m.name)] = m
	src.free()
	var arms: Node3D = load("res://a/arms/arms.glb").instantiate()
	skel = arms.find_children("*", "Skeleton3D", true, false)[0]
	skel.owner = null
	for c in skel.find_children("*", "", true, false):
		c.owner = null
	skel.get_parent().remove_child(skel)
	arms.free()
	skel.name = "Skel"
	skel.transform = Transform3D.IDENTITY
	add_child(skel)
	skel.set_bone_pose_scale(0, Vector3.ONE * (.00786 if Guns.D[id].kind == "pistol" else .0070))
	skel.set_bone_pose_position(0, Vector3.ZERO)
	skel.set_bone_pose_rotation(0, Quaternion.IDENTITY)
	anim = AnimationPlayer.new()
	add_child(anim)
	anim.add_animation_library("", load("res://a/guns/%s_anim.res" % id))
	anim.play("idle")
	var ik := ArmIK.new()
	ik.gun_kind = Guns.D[id].kind
	skel.add_child(ik)
