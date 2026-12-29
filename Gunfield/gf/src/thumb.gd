extends SceneTree
func _init():
	await process_frame
	DirAccess.make_dir_recursive_absolute("/root/gf/a/thumb")
	root.size=Vector2i(256,192); root.transparent_bg=true
	var e=WorldEnvironment.new();e.environment=Environment.new();var en=e.environment;en.background_mode=0;en.ambient_light_source=2;en.ambient_light_color=Color(.8,.86,1);en.ambient_light_energy=.8;en.tonemap_mode=Environment.TONE_MAPPER_AGX;en.tonemap_exposure=1.5;root.add_child(e)
	var s=DirectionalLight3D.new();s.rotation_degrees=Vector3(-45,35,0);s.light_energy=2.;root.add_child(s)
	var c=Camera3D.new();c.fov=25;c.near=.01;root.add_child(c)
	var a=int(OS.get_cmdline_user_args()[0]); var b=int(OS.get_cmdline_user_args()[1])
	for i in range(a,mini(b,Props.L.size())):
		var h=Node3D.new();root.add_child(h)
		var o=Props.make(i);var n=0
		for q in o:
			q.process_mode=Node.PROCESS_MODE_DISABLED; h.add_child(q);q.position=Vector3(cos(n*2.4),0,sin(n*2.4))*q.get_meta("rad")*1.5*sqrt(n)+Vector3.UP*q.get_meta("half") if n>0 else Vector3.UP*q.get_meta("half");n+=1
		await shot(h,c,"p%d"%i,Vector3(.55,.4,1))
	if a==99:
		for i in Npc.LOOKS.size():
			var h=Man.new();root.add_child(h);h.setup(Npc.LOOKS[i][1],Npc.LOOKS[i][2]);h.helmet.visible=i!=5;h.anim.seek(.5,true);await process_frame;c.look_at_from_position(Vector3(.7,1.55,2.6),Vector3(0,1.36,0))
			for k in 3: await process_frame
			root.get_texture().get_image().save_png("/root/gf/a/thumb/npc%d.png"%i);h.free()
		for k in Animal.D:
			var h=Animal.new();h.kind=k;h.doe=false;h.rotation.y=.9;h.process_mode=4;root.add_child(h);await shot(h,c,"ani_"+k,Vector3(.3,.25,1))
		quit();return
	if a==0:
		for g in Guns.ORDER:
			var h=load("res://a/guns/%s.glb"%g).instantiate();root.add_child(h);await shot(h,c,"gun_"+g,Vector3(1,.02,.01))
	quit()
func shot(h,c,n,d):
	await process_frame
	var bb=AABB();var f=true
	for m in h.find_children("*","MeshInstance3D",true,false).filter(func(q): return q.is_visible_in_tree()):
		var x=m.global_transform*m.get_aabb();bb=x if f else bb.merge(x);f=false
	var r=bb.size.length()*.5; c.look_at_from_position(bb.get_center()+d.normalized()*r*(4.4 if n.begins_with("p") else 3.6),bb.get_center())
	for k in 3: await process_frame
	root.get_texture().get_image().save_png("/root/gf/a/thumb/%s.png"%n);h.free()
