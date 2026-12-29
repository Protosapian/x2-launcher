extends SceneTree
func _init():
	var a=OS.get_cmdline_user_args(); var w=Node3D.new(); root.add_child(w); await process_frame
	var we=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_COLOR; e.background_color=Color(.45,.5,.55); e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.7,.75,.8); e.tonemap_mode=Environment.TONE_MAPPER_AGX; we.environment=e; w.add_child(we)
	var s=DirectionalLight3D.new(); s.rotation_degrees=Vector3(-40,30,0); s.light_energy=1.6; w.add_child(s)
	var fl=MeshInstance3D.new(); var pm=PlaneMesh.new(); pm.size=Vector2(60,60); fl.mesh=pm; w.add_child(fl)
	var cam=Camera3D.new(); w.add_child(cam); cam.fov=24
	var x=0
	for q in a.slice(1):
		var p=q.split(":"); var n=load("res://a/man/%s.scn"%a[0]).instantiate(); w.add_child(n); n.position.x=x*1.25; x+=1
		n.rotation.y=float(p[2]) if p.size()>2 else .9
		var ap=AnimationPlayer.new(); n.add_child(ap); ap.add_animation_library("",load("res://a/man/anim.res")); ap.play(p[0]); ap.seek(float(p[1]),true); ap.pause()
	var c=Vector3((x-1)*.625,.85,0); cam.position=c+Vector3(0,.8,maxf(x*1.25,3.)*1.45); cam.look_at(c)
	for i in 4: await process_frame
	root.get_texture().get_image().save_jpg("/root/pv/mv.jpg",.92); quit()
