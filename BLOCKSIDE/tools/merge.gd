extends SceneTree
func _initialize() -> void:
	await process_frame
	var G: Node = root.get_node("G")
	for n: String in ["bench", "trash", "hydrant", "mailbox", "dumpster", "container", "ac", "tank", "cafe_r", "cafe_g", "cart", "stand", "newsbox", "planter", "bags", "bikes", "vending", "aboard", "awn_r", "awn_g", "awn_b", "billboard"]:
		var a: Array = G.merge_arrays("res://assets/props/%s.glb" % n)
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
		im.generate_lods(50.0, -1.0, [])
		var m := im.get_mesh()
		print(n, " ", a[Mesh.ARRAY_INDEX].size() / 3, " lods ", im.get_surface_lod_count(0))
		ResourceSaver.save(m, "res://assets/merged/%s.res" % n, ResourceSaver.FLAG_COMPRESS)
	quit()
