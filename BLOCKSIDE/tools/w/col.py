import bpy,sys,math,os,colorsys
from mathutils import Vector
D=sys.argv[1]
for n in sys.argv[2:]:
    bpy.ops.wm.read_factory_settings(use_empty=True); g='Attachments' if os.path.exists(D+f'/Models/FBX/Attachments/{n}.fbx') else 'Weapons'; bpy.ops.wm.fbx_import(filepath=D+f'/Models/FBX/{g}/{n}.fbx')
    s=bpy.context.scene; O=[o for o in s.objects if o.type=='MESH']
    P=[o.matrix_world@Vector(c) for o in O for c in o.bound_box]; lo=Vector([min(p[i] for p in P) for i in range(3)]); hi=Vector([max(p[i] for p in P) for i in range(3)])
    for i,o in enumerate(O):
        m=bpy.data.materials.new('c'); b=m.node_tree.nodes['Principled BSDF'] if m.node_tree else None
        c=colorsys.hsv_to_rgb(i/len(O),.75,.55); b.inputs[0].default_value=(*c,1); b.inputs['Roughness'].default_value=.6; o.data.materials.clear(); o.data.materials.append(m); print(n,o.name,[round(255*x**.45) for x in c])
    s.render.engine='CYCLES'; s.cycles.samples=8; s.cycles.use_denoising=False; w=bpy.data.worlds.new('w'); s.world=w; w.node_tree.nodes['Background'].inputs[0].default_value=(.4,.45,.5,1)
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.data.type='ORTHO'; d=hi-lo; m=(hi+lo)/2; c.data.clip_end=1e5
    l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=3; l.rotation_euler=(.5,-.8,.3); s.collection.objects.link(l); s.view_settings.view_transform='Standard'
    l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=2; l.rotation_euler=(-.5,.8,.3); s.collection.objects.link(l)
    for k,v in enumerate((Vector((-1,.0,.0)),Vector((1,-.35,.3)))):
        if d.x>d.y: v=Vector((-v.y,v.x,v.z))
        v.normalize(); c.location=m+v*max(d)*3; c.rotation_euler=(m-c.location).to_track_quat('-Z','Y').to_euler(); L=max(d); h=d.z*1.12; c.data.ortho_scale=L*1.05
        s.render.resolution_x=760; s.render.resolution_y=min(500,int(760*h/(L*1.05))+(60 if k else 10)); s.render.filepath=f'/tmp/fc_{n.replace(" ","_")}_{k}.png'; bpy.ops.render.render(write_still=True)
