import bpy,sys,math,glob,os
from mathutils import Vector
D=sys.argv[1]
for f in sorted(glob.glob(D+'/Models/FBX/*/*.fbx')):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.wm.fbx_import(filepath=f)
    n=os.path.basename(f)[:-4]; O=[o for o in bpy.context.scene.objects if o.type=='MESH']
    P=[o.matrix_world@Vector(c) for o in O for c in o.bound_box]; lo=Vector([min(p[i] for p in P) for i in range(3)]); hi=Vector([max(p[i] for p in P) for i in range(3)])
    print('##',n,'size',[round(x,3) for x in hi-lo],'lo',[round(x,2) for x in lo])
    for o in O: print('  ',o.name,'tris',sum(len(p.vertices)-2 for p in o.data.polygons),[(m.name,[round(x,2) for x in m.diffuse_color[:3]]) if m else None for m in o.data.materials], 'uv',len(o.data.uv_layers))
    s=bpy.context.scene; s.render.engine='BLENDER_WORKBENCH'; s.display.shading.color_type='MATERIAL'; s.display.shading.light='STUDIO'; s.display.shading.show_cavity=True
    s.render.engine='CYCLES'; s.cycles.samples=6; s.cycles.device='CPU'; w=bpy.data.worlds.new('w'); s.world=w; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.data.type='ORTHO'; d=hi-lo; m=(hi+lo)/2; c.data.ortho_scale=max(d)*1.08; c.data.clip_end=1e5
    v=Vector((-1,0,.25)) if d.y>=d.x else Vector((0,-1,.25)); c.location=m+v*max(d)*3; c.rotation_euler=(m-c.location).to_track_quat('-Z','Y').to_euler()
    l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=3; l.rotation_euler=(.6,-.7,.2) ; s.collection.objects.link(l)
    s.render.resolution_x=560; s.render.resolution_y=280; s.render.filepath='/tmp/fb_'+n.replace(' ','_')+'.png'; s.view_settings.view_transform='Standard'; bpy.ops.render.render(write_still=True)
