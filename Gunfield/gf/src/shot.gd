extends SceneTree
# usage: gun cam|x,y,z,yaw,pitch clip:time ...
func _init():
	var a=OS.get_cmdline_user_args()
	var w=Node3D.new(); root.add_child(w)
	var we=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_SKY; e.sky=Sky.new(); var pm=PanoramaSkyMaterial.new(); pm.panorama=load("res://a/sky/day.hdr"); e.sky.sky_material=pm; e.tonemap_mode=Environment.TONE_MAPPER_AGX; e.ssao_enabled=true; we.environment=e; w.add_child(we)
	var s=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-45,-30,0); s.light_energy=2.; s.shadow_enabled=true; w.add_child(s)
	var cam=Camera3D.new(); w.add_child(cam); cam.near=.01; cam.fov=float(a[2]) 
	var c=a[1].split(","); cam.position=Vector3(float(c[0]),float(c[1]),float(c[2])); cam.rotation_degrees=Vector3(float(c[4]),float(c[3]),0)
	var v=View.new(); w.add_child(v); v.setup(a[0])
	var n=0
	await process_frame
	for q in a.slice(3):
		if q.begins_with("@"):
			var z=q.substr(1).split(","); cam.position=Vector3(float(z[0]),float(z[1]),float(z[2])); cam.look_at(Vector3(float(z[3]),float(z[4]),float(z[5]))); n+=1; continue
		if q.begins_with("%"):
			v.stance("pistol" if a[0]=="glock" else "rifle",float(q.substr(1))); n+=1; continue
		var p=q.split(":"); v.anim.play(p[0]); v.anim.seek(float(p[1]),true); v.anim.pause()
		for i in 3: await process_frame
		root.get_texture().get_image().save_jpg("/root/pv/o/s_%s_%d_%s_%s.jpg"%[a[0],n,p[0],p[1]],.9)
	quit()
