extends Node
func _ready() -> void:
	G.main = Node3D.new(); add_child(G.main); G.main.set_script(load("res://icon_main.gd"))
	var vp := SubViewport.new(); vp.size = Vector2i(512, 400); vp.transparent_bg = true; vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new(); env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR; env.environment.background_color = Color(0, 0, 0, 0); env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.environment.ambient_light_color = Color(0.8, 0.86, 0.95); env.environment.ambient_light_energy = 1.1
	var sk := Sky.new(); sk.sky_material = ProceduralSkyMaterial.new(); env.environment.sky = sk; env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	vp.add_child(env)
	var l := DirectionalLight3D.new(); l.rotation_degrees = Vector3(-40, 35, 0); l.light_energy = 1.8; vp.add_child(l)
	var c := Camera3D.new(); c.fov = 24; vp.add_child(c); c.current = true
	DirAccess.make_dir_recursive_absolute("res://assets/icons")
	var L := []
	for k in Data.GUNS: L.append(["gun", k])
	for k in Data.CARS: L.append(["car", k])
	for k in Data.PEOPLE: L.append(["npc", k])
	for k in Data.PROPS: L.append(["prop", k])
	for i in L:
		var n := Node3D.new(); vp.add_child(n)
		var ang := Vector3(0, 0, 0); var box := AABB()
		match i[0]:
			"gun": n.add_child(Gun.make(i[1])); ang = Vector3(-12, 68, 0)
			"car":
				var s := G.scene("res://assets/cars/%s.glb" % i[1]); n.add_child(s); G.skin_mats(s, "car")
				var mi: MeshInstance3D = s.find_children("*", "MeshInstance3D", true, false)[0]
				var m := StandardMaterial3D.new(); m.albedo_color = Data.CARS[i[1]].get("paint", {sedan = Data.PAINTS[2], sports = Data.PAINTS[0], suv = Data.PAINTS[1], pickup = Data.PAINTS[8], van = Data.PAINTS[3]}.get(i[1], Data.PAINTS[1])); m.metallic = 0.35; m.roughness = 0.24; m.vertex_color_use_as_albedo = true
				for q in mi.mesh.get_surface_count(): if mi.mesh.surface_get_material(q).resource_name == "paint": mi.set_surface_override_material(q, m)
				var wm := G.mesh_of("res://assets/cars/wheel.glb"); var r: float = Data.CARS[i[1]].wheel
				for w in ["wf", "wr"]:
					for sx in [-1.0, 1.0]:
						var a := MeshInstance3D.new(); a.mesh = wm; var o: Vector3 = s.find_child(w).position; a.position = Vector3(o.x * sx, r, o.z); a.scale = Vector3.ONE * r / 0.34; a.rotation.y = PI if sx < 0 else 0.0; n.add_child(a)
				ang = Vector3(-14, 145, 0)
			"npc":
				var d: Dictionary = Data.PEOPLE[i[1]]; var p := Person.make(d.skins[0] if i[1] != "dancer" else "f04"); n.add_child(p); p.play("dance_a" if i[1] == "dancer" else "idle_b", 1, 0); p.ap.advance(0.2)
				if d.has("guns"): p.set_gun(d.guns[0]); p.ik.weight = 1.0; p.ik.target_weight = 1.0
				ang = Vector3(-4, 160, 0); box = AABB(Vector3(-0.35, 0.95, -0.2), Vector3(0.7, 0.85, 0.4))
			"prop":
				var a := MeshInstance3D.new(); a.mesh = G.mesh_of("res://assets/props/%s.glb" % i[1]); n.add_child(a); ang = Vector3(-18, 215, 0)
		await get_tree().process_frame
		await get_tree().process_frame
		if box.size == Vector3.ZERO:
			for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				if mi.is_visible_in_tree():
					var b := n.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb(); box = b if box.size == Vector3.ZERO else box.merge(b)
		c.rotation_degrees = ang
		var ext := Vector2.ZERO
		for k in 8:
			var e := c.basis.inverse() * (box.get_endpoint(k) - box.get_center()); ext = Vector2(maxf(ext.x, absf(e.x)), maxf(ext.y, absf(e.y)))
		var dist := maxf(ext.y, ext.x / 1.28) / tan(deg_to_rad(12)) * 1.06 + box.size.length() * 0.25
		c.position = box.get_center() + c.basis.z * dist
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(256, 200, Image.INTERPOLATE_LANCZOS); im.save_png("res://assets/icons/%s_%s.png" % i)
		n.free()
	get_tree().quit()
