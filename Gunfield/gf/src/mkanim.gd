extends SceneTree
var S=.0070
func _init():
	for g in OS.get_cmdline_user_args():
		var d=JSON.parse_string(FileAccess.get_file_as_string("res://build/%s.json"%g))
		S=.00786 if g in ["glock","m1911"] else .0070
		var lib=AnimationLibrary.new()
		for n in d.clips:
			var c=d.clips[n]; var a=Animation.new(); var L=int(c.len); a.length=(L-1)/float(d.fps)
			for k in c.nodes:
				var p="Gun" if k=="gun" else "Gun/"+k; var ti=a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(ti,p); var ri=a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(ri,p)
				add(a,ti,ri,c.nodes[k],d.fps,1.)
			for b in c.bones:
				if b=="_rootJoint": continue
				var nb=b.replace(":","_"); var ti=-1
				if "arm" in b or "elbow" in b or "wrist" in b: ti=a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(ti,"Skel:"+nb)
				var ri=a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(ri,"Skel:"+nb)
				add(a,ti,ri,c.bones[b],d.fps,1./S)
			a.optimize(.0005,.002,3)
			lib.add_animation(n,a)
		print(g," ",ResourceSaver.save(lib,"res://a/guns/%s_anim.res"%g,ResourceSaver.FLAG_COMPRESS))
	quit()
func add(a,ti,ri,f,fps,sc):
	for i in f.size():
		var v=f[i]
		if ti>=0: a.position_track_insert_key(ti,i/float(fps),Vector3(v[0],v[1],v[2])*sc)
		a.rotation_track_insert_key(ri,i/float(fps),Quaternion(v[3],v[4],v[5],v[6]).normalized())
