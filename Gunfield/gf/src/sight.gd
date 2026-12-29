extends SceneTree
func _init():
	await process_frame
	var e=WorldEnvironment.new();e.environment=Environment.new();e.environment.background_mode=1;e.environment.background_color=Color(.6,.7,.8);e.environment.ambient_light_source=2;e.environment.ambient_light_color=Color.WHITE;e.environment.ambient_light_energy=.8;root.add_child(e)
	var s=DirectionalLight3D.new();s.rotation_degrees=Vector3(-50,30,0);root.add_child(s)
	var c=Camera3D.new();c.near=.005;root.add_child(c)
	for q in OS.get_cmdline_user_args():
		var z=q.split(",");var g=load("res://a/guns/%s.glb"%z[0]).instantiate();root.add_child(g);c.fov=float(z[7]);c.look_at_from_position(Vector3(float(z[1]),float(z[2]),float(z[3])),Vector3(float(z[4]),float(z[5]),float(z[6])))
		for i in 3: await process_frame
		root.get_texture().get_image().save_jpg("/root/pv/o/si_%s_%s.jpg"%[z[0],z[8]]);g.free()
	quit()
