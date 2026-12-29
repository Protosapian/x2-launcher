extends SceneTree
var m
var last
var free
func dump(n):
	var o="hp %.0f dead %s "%[n.hp,n.dead]
	for k in n.rb: o+="%s %s v%.2f | "%[k,str(n.rb[k].global_position.snappedf(.01)),n.rb[k].linear_velocity.length()]
	return o
func _init():
	await process_frame
	World.lite=OS.has_environment("LITE")
	m=load("res://main.tscn").instantiate(); root.add_child(m)
	while m.ui==null: await process_frame
	print("load ms ",Time.get_ticks_msec())
	var p=m.player
	RenderingServer.render_loop_enabled=false
	for q in OS.get_cmdline_user_args():
		var a=q.split(":")
		match a[0]:
			"w": for i in int(a[1]): await process_frame
			"d": Input.action_press(a[1])
			"u": Input.action_release(a[1])
			"t": var e=InputEventAction.new();e.action=a[1];e.pressed=true;Input.parse_input_event(e);await process_frame;await process_frame;var e2=InputEventAction.new();e2.action=a[1];Input.parse_input_event(e2);await process_frame
			"look": p.yaw=deg_to_rad(float(a[1]));p.pitch=deg_to_rad(float(a[2]))
			"at": p.position=Vector3(float(a[1]),m.world.h(float(a[1]),float(a[2]))+.05,float(a[2]));p.reset_physics_interpolation()
			"hat": var H=Transform3D(Basis(Vector3.UP,deg_to_rad(-50.)),Vector3(31,0,-25));var hp=H*Vector3(float(a[1]),0,float(a[2]));p.position=Vector3(hp.x,m.world.h(hp.x,hp.z)+(float(a[4]) if a.size()>4 else .05),hp.z);p.yaw=deg_to_rad(-50.+float(a[3]));p.pitch=0.;p.reset_physics_interpolation()
			"hp": var H=Transform3D(Basis(Vector3.UP,deg_to_rad(-50.)),Vector3(31,0,-25));print("HP ",(H.affine_inverse()*p.global_position).snappedf(.01))
			"menu": m.ui.toggle_menu()
			"spawn": m.spawn(int(a[1]))
			"ani": last=m.put_animal(a[1],Vector3(float(a[2]),m.world.h(float(a[2]),float(a[3])),float(a[3])),float(a[4]) if a.size()>4 else 0.);last.st_t=99.;last.fear=float(a[5]) if a.size()>5 else 0.
			"look1": last.look=int(a[1])
			"npcl": var e=m.put_npc(Vector3(float(a[1]),m.world.h(float(a[1]),float(a[2])),float(a[2])),float(a[3]),int(a[4]));e.st_t=99.;last=e
			"npc": var e=m.put_npc(Vector3(float(a[1]),m.world.h(float(a[1]),float(a[2])),float(a[2])),float(a[3]) if a.size()>3 else 0.);e.st_t=99.;last=e
			"snpc": last=m.spawn_npc()
			"nst": for o in get_nodes_in_group("npc"): print("NPC ",o.global_position.snappedf(.01)," v ",Vector2(o.velocity.x,o.velocity.z).length()," fear ",snappedf(o.fear,.1)," clip ",o.clip," dead ",o.dead)
			"npcs": for i in int(a[1]): m.put_npc(Vector3(i%5*2.-4,m.world.h(i%5*2.-4,-8.-i/5*2),-8.-i/5*2),i)
			"probe":
				await physics_frame
				for iy in 38:
					var row=""
					for ix in 27: 
						var o=last.global_position+Vector3((ix-13)*.03,1.88-iy*.05,3);var h=m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o,o+Vector3(0,0,-6),8));row+="." if h.is_empty() else h.collider.get_meta("bone").left(1)
					print("PR ",row)
			"kill": last.vel_was=Vector3(0,0,0);last.die()
			"shoot": # part:cal:fromx:fromz
				var b=last.rb[a[1]];var cp=b.get_child(0).global_position;var o2=last.global_position+Vector3(float(a[3]),1.5,float(a[4]));var dv=(cp-o2).normalized()
				var N=9 if a[2].begins_with("12") else 1
				for i in N: m.fx.bullets.append([cp-dv*1.2+Vector3(randfn(0,.03),randfn(0,.03),randfn(0,.03))*float(N>1),dv*(400. if N>1 else 800.),.001,0.,a[2],N,i])
			"cam": free=Camera3D.new();m.add_child(free);free.fov=float(a[7]) if a.size()>7 else 40.;free.global_position=Vector3(float(a[1]),m.world.h(float(a[1]),float(a[3]))+float(a[2]),float(a[3]));free.look_at(Vector3(float(a[4]),m.world.h(float(a[4]),float(a[6]))+float(a[5]),float(a[6])));free.make_current();m.player.wep.visible=false
			"camb":
				var hb=last.rb[a[1]].get_child(0).global_position;free=Camera3D.new();m.add_child(free);free.fov=float(a[5]);free.global_position=hb+Vector3(float(a[2]),float(a[3]),float(a[4]));free.look_at(hb);free.make_current();m.player.wep.visible=false
			"rag": var o3="";o3=dump(last);print(o3)#"%s %s v%.2f | "%[k,str(last.rb[k].global_position.snappedf(.01)),last.rb[k].linear_velocity.length()]
			"hud": m.ui.visible=a[1]=="1"
			"p": print(a[1] if a.size()>1 else ""," pos ",p.global_position.snappedf(.01)," v ",p.velocity.length()," st ",int(p.stamina)," ammo ",p.wep.ammo[p.wep.id],"/",p.wep.chamber[p.wep.id]," act ",p.wep.act," rai ",snappedf(p.wep.raised,.01)," ads ",snappedf(p.wep.ads,.01)," eye ",snappedf(p.eye_h,.01)," jam ",p.wep.jam)
			"zero":
				var dd=float(a[1]);var w=StaticBody3D.new();w.set_meta("mat","wood");var c=CollisionShape3D.new();c.shape=BoxShape3D.new();c.shape.size=Vector3(12,12,.1);w.add_child(c);m.add_child(w)
				p.look=Vector2.ZERO;w.global_transform=p.rig.global_transform*Transform3D(Basis(),Vector3(0,0,-dd-.05));await physics_frame;await physics_frame
				var W=p.wep;W.sway=Vector2.ZERO;W.lag=Vector2.ZERO;W.rec=Vector3.ZERO;W.place();W.chamber[W.id]=true;var poa=p.rig.global_transform*Vector3(0,0,-dd)
				m.fx.decals.clear();W.shoot()
				for i in 60: await physics_frame
				var sm=Vector3.ZERO
				for d in m.fx.decals: sm+=d.global_position
				if m.fx.decals.size(): print(W.id," at ",dd,"m zero ",W.g.zero[W.zero[W.id]]," hits ",m.fx.decals.size()," offset cm ",((sm/m.fx.decals.size()-poa)*100).snappedf(.1)," moa-ish ",snappedf((sm/m.fx.decals.size()-poa).length()/dd*3438,.1))
				w.free()
			"perf": 
				RenderingServer.render_loop_enabled=true
				for i in 3: await process_frame
				var I=RenderingServer; print("prims ",I.get_rendering_info(I.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," draws ",I.get_rendering_info(I.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," vram MB ",I.get_rendering_info(I.RENDERING_INFO_VIDEO_MEM_USED)/1e6," cpu process ms ",Performance.get_monitor(Performance.TIME_PROCESS)*1000," phys ms ",Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000)
				RenderingServer.render_loop_enabled=false
			"rec": print("cam pitch deg ",snappedf(rad_to_deg(p.pitch),.01)," yaw ",snappedf(rad_to_deg(p.yaw),.01))
			"s":
				RenderingServer.render_loop_enabled=true
				for i in 3: await process_frame
				root.get_texture().get_image().save_jpg("/root/pv/o/%s.jpg"%a[1],.92)
				RenderingServer.render_loop_enabled=false
	OS.kill(OS.get_process_id())
