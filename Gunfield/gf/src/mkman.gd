extends SceneTree
const CH := [["LeftArm", "LeftForeArm", "LeftHand"], ["RightArm", "RightForeArm", "RightHand"], ["LeftUpLeg", "LeftLeg", "LeftFoot"], ["RightUpLeg", "RightLeg", "RightFoot"], ["Neck", "Head", "HeadTop_End"]]
func _init() -> void:
	for id: String in ["fsb", "swat"]:
		var n: Node3D = load("res://a/man/%s.glb" % id).instantiate()
		var sk: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var body := ArrayMesh.new()
		var helm := ArrayMesh.new()
		var skin: Skin
		for m: MeshInstance3D in n.find_children("P_*", "MeshInstance3D", true, false):
			skin = m.skin
			var chain := {}
			for b in skin.get_bind_count():
				var bi := sk.find_bone(skin.get_bind_name(b)) if skin.get_bind_name(b) != "" else skin.get_bind_bone(b)
				var q := bi
				while q >= 0:
					for c in 5:
						if sk.get_bone_name(q) == CH[c][0]:
							chain[b] = c
					q = sk.get_bone_parent(q)
			var A := m.mesh.surface_get_arrays(0)
			var v: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = A[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = A[Mesh.ARRAY_WEIGHTS]
			var per := bo.size() / v.size()
			var col := PackedColorArray()
			var cu := PackedFloat32Array()
			var uv2 := PackedVector2Array()
			for i in v.size():
				var w := [0., 0., 0., 0., 0.]
				for k in per:
					if chain.has(bo[i * per + k]):
						w[chain[bo[i * per + k]]] += we[i * per + k]
				col.append(Color(w[0], w[1], w[2], w[3]))
				cu.append_array([v[i].x, v[i].y, v[i].z, w[4]])
				var best := w.find(w.max())
				var j: Array = CH[best].map(func(s: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(s)).origin)
				var a := Geometry3D.get_closest_point_to_segment(v[i], j[0], j[1])
				var b := Geometry3D.get_closest_point_to_segment_uncapped(v[i], j[1], j[2])
				var l0: float = j[0].distance_to(j[1])
				var t: float = (a - j[0]).dot((j[1] - j[0]).normalized())
				if (v[i] - b).dot(v[i] - b) < (v[i] - a).dot(v[i] - a) or t > l0 - .001:
					t = maxf(l0 + (b - j[1]).dot((j[2] - j[1]).normalized()), l0 * .6)
				if best == 4:
					t = (v[i] - j[0]).dot((j[2] - j[0]).normalized())
				uv2.append(Vector2(t, 0))
			A[Mesh.ARRAY_COLOR] = col
			A[Mesh.ARRAY_CUSTOM0] = cu
			A[Mesh.ARRAY_TEX_UV2] = uv2
			var into := helm if m.name in ["P_helmet", "P_night_vis_goggles"] else body
			into.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A, [], {}, (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT))
			var s := into.get_surface_count() - 1
			into.surface_set_name(s, m.name.trim_prefix("P_"))
			into.surface_set_material(s, m.mesh.surface_get_material(0))
			var mt: BaseMaterial3D = m.mesh.surface_get_material(0)
			print(id, " ", m.name, " verts ", v.size(), " alb ", mt.albedo_texture != null, " n ", mt.normal_texture != null, " r ", mt.roughness_texture != null, " met ", mt.metallic, " ch ", mt.roughness_texture_channel, " tr ", mt.transparency)
		sk.owner = null
		for c in sk.get_children():
			c.owner = null
			sk.remove_child(c)
		var root := Node3D.new()
		sk.get_parent().remove_child(sk)
		sk.name = "Skel"
		sk.transform = Transform3D.IDENTITY
		root.add_child(sk)
		sk.owner = root
		for q: Array in [["Body", body], ["Helmet", helm]]:
			ResourceSaver.save(q[1], "res://a/man/%s_%s.res" % [id, q[0].to_lower()], ResourceSaver.FLAG_COMPRESS)
			var mi := MeshInstance3D.new()
			mi.name = q[0]
			mi.mesh = load("res://a/man/%s_%s.res" % [id, q[0].to_lower()])
			mi.skin = skin
			sk.add_child(mi)
			mi.owner = root
			mi.skeleton = NodePath("..")
		var ps := PackedScene.new()
		ps.pack(root)
		print(ResourceSaver.save(ps, "res://a/man/%s.scn" % id), " bones ", sk.get_bone_count())
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://build/man.json"))
	var lib := AnimationLibrary.new()
	for k: String in d:
		var a := Animation.new()
		a.length = (d[k].n - 1) / 30.
		a.loop_mode = Animation.LOOP_LINEAR if d[k].loop else Animation.LOOP_NONE
		var pt := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(pt, "Skel:Hips")
		for i in d[k].hip.size():
			var h: Array = d[k].hip[i]
			a.position_track_insert_key(pt, i / 30., Vector3(h[0], h[1], h[2]))
		for b: String in d[k].rot:
			var t := a.add_track(Animation.TYPE_ROTATION_3D)
			a.track_set_path(t, "Skel:" + b)
			for i in d[k].rot[b].size():
				var q: Array = d[k].rot[b][i]
				a.rotation_track_insert_key(t, i / 30., Quaternion(q[0], q[1], q[2], q[3]).normalized())
		a.optimize(.002, .004, 3)
		lib.add_animation(k, a)
	print(ResourceSaver.save(lib, "res://a/man/anim.res", ResourceSaver.FLAG_COMPRESS))
	quit()
