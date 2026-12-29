extends SceneTree
func _init():
	await process_frame
	var t=Time.get_ticks_msec(); var w=World.new(); root.add_child(w); print("world ms ",Time.get_ticks_msec()-t)
	var c=Camera3D.new(); c.fov=58; c.far=900; root.add_child(c)
	var n=0
	for q in OS.get_cmdline_user_args():
		var z=q.split(","); c.position=Vector3(float(z[0]),0,float(z[1])); c.position.y=w.h(c.position.x,c.position.z)+float(z[2]); c.rotation_degrees=Vector3(float(z[4]),float(z[3]),0); w.follow(c.position)
		for i in 4: await process_frame
		root.get_texture().get_image().save_jpg("/root/pv/o/w%d.jpg"%n,.92); n+=1
	quit()
