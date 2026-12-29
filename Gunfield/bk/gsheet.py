import bpy,sys,mathutils as M,math
out=sys.argv[-2]; ids=sys.argv[-1].split(',')
for p in ids:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'/root/obj/{p}.glb'); sc=bpy.context.scene; dg=bpy.context.evaluated_depsgraph_get()
    pts=[]
    for o in bpy.data.objects:
        if o.name.startswith('Icosphere'): o.hide_render=True; continue
        if o.type=='MESH': e=o.evaluated_get(dg); pts+=[e.matrix_world@M.Vector(c) for c in e.bound_box]
    lo=M.Vector([min(q[i] for q in pts) for i in range(3)]); hi=M.Vector([max(q[i] for q in pts) for i in range(3)]); c=(lo+hi)/2; r=(hi-lo).length/2
    print('DIM',p,[round(x,3) for x in hi-lo],[(o.name[:22],len(o.data.vertices)) for o in bpy.data.objects if o.type=='MESH'][:24])
    w=bpy.data.worlds.new('w'); sc.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.7,.75,.8,1)
    s=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); s.data.energy=3; s.rotation_euler=(.6,.3,0); sc.collection.objects.link(s)
    cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera=cam; cam.data.clip_start=r*.01; cam.data.clip_end=r*20; cam.data.lens=60
    d=hi-lo; a=(1,.45,.35) if d.x<d.y else (.45,-1,.35)
    v=M.Vector(a).normalized(); cam.location=c+v*r*3.6; cam.rotation_euler=(c-cam.location).to_track_quat('-Z','Y').to_euler()
    sc.render.engine='CYCLES'; sc.cycles.samples=6; sc.cycles.max_bounces=2; sc.render.resolution_x=480; sc.render.resolution_y=300; sc.render.filepath=f'{out}/{p}.png'; bpy.ops.render.render(write_still=True)
