extends SceneTree
func _initialize() -> void:
	var codes := {paint = 1, head = 2, tail = 3, sign = 4, redl = 5, bluel = 6}
	for id in ["sedan", "sports", "suv", "pickup", "van", "taxi", "police", "bus", "wheel"]:
		var s: Node = load("res://assets/cars/%s.glb" % id).instantiate()
		var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
		var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var U := PackedVector2Array(); var I := PackedInt32Array()
		for i in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(i)
			var m: StandardMaterial3D = mi.mesh.surface_get_material(i)
			var base := V.size()
			var code: int = codes.get(String(m.resource_name), 0)
			var col := m.albedo_color.srgb_to_linear()
			if code: col = {1: Color.WHITE, 2: Color(0.7, 0.75, 0.82), 3: Color(0.14, 0.004, 0.004), 4: Color(0.88, 0.5, 0.02), 5: col, 6: col}[code]
			V.append_array(a[Mesh.ARRAY_VERTEX]); N.append_array(a[Mesh.ARRAY_NORMAL])
			for c: Color in a[Mesh.ARRAY_COLOR]:
				C.append(Color(c.r * col.r, c.g * col.g, c.b * col.b, code / 8.0)); U.append(Vector2(m.metallic, m.roughness))
			for k: int in a[Mesh.ARRAY_INDEX]: I.append(base + k)
		var arr := []; arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = V; arr[Mesh.ARRAY_NORMAL] = N; arr[Mesh.ARRAY_COLOR] = C; arr[Mesh.ARRAY_TEX_UV] = U; arr[Mesh.ARRAY_INDEX] = I
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arr)
		im.generate_lods(60, -1, [])
		var out := im.get_mesh()
		var pts := {}
		for n in s.get_children(): if n is not MeshInstance3D: pts[String(n.name)] = n.position
		out.set_meta("pts", pts)
		print(id, " tris ", I.size() / 3, " lods ", im.get_surface_lod_count(0), " ", pts.keys())
		ResourceSaver.save(out, "res://assets/cars/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
		s.free()
	quit()
