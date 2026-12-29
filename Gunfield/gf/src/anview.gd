extends SceneTree
func _init():
	var a=OS.get_cmdline_user_args(); var n=a[0]; var T=float(a[1]); var N=int(a[2]); var t0=float(a[3]) if a.size()>3 else 0.; var an=int(a[4]) if a.size()>4 else 0
	var w=Node3D.new();root.add_child(w);var we=WorldEnvironment.new();var e=Environment.new();e.background_mode=1;e.background_color=Color(.6,.65,.7);e.ambient_light_source=2;e.ambient_light_color=Color.WHITE;e.ambient_light_energy=.7;we.environment=e;w.add_child(we)
	var s=DirectionalLight3D.new();s.rotation_degrees=Vector3(-50,30,0);w.add_child(s)
	var q=load("res://a/animals/%s.glb"%n).instantiate();w.add_child(q);var ap=q.find_children("*","AnimationPlayer",true,false)[0]
	print(n," ",ap.get_animation_list())
	var l=ap.get_animation_list()[an]
	var c=Camera3D.new();w.add_child(c);c.projection=1
	await process_frame
	ap.play(l);ap.seek(t0,true);ap.pause();await process_frame
	var sk=q.find_children("*","Skeleton3D",true,false)[0]
	var bb=AABB();var f=true
	for i in sk.get_bone_count():
		var p=sk.global_transform*sk.get_bone_global_pose(i).origin
		if f:bb=AABB(p,Vector3.ZERO);f=false
		else: bb=bb.expand(p)
	print("bones box ",bb)
	var r=maxf(bb.size.x,maxf(bb.size.y,bb.size.z));r*=float(OS.get_environment("ZZ")) if OS.has_environment("ZZ") else 1.;c.size=r*1.5;var ax=Vector3.RIGHT if bb.size.z>bb.size.x else Vector3.BACK;c.look_at_from_position(bb.get_center()+ax*r*4,bb.get_center());c.far=r*10
	var W=root.size.x/8;var out=Image.create(W*8,int(W*.75)*ceili(N/8.),false,Image.FORMAT_RGB8)
	for i in N:
		ap.play(l);ap.seek(t0+T*i/N,true);ap.pause()
		for k in 2: await process_frame
		var im=root.get_texture().get_image();im.convert(Image.FORMAT_RGB8);im.resize(W,int(W*.75));out.blit_rect(im,Rect2i(0,0,W,int(W*.75)),Vector2i(i%8*W,i/8*int(W*.75)))
	out.save_jpg("/root/pv/o/an_%s.jpg"%n);quit()
