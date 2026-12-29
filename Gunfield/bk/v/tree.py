import bpy,os,sys
from mathutils import Matrix,Vector
f,n,h=sys.argv[1],sys.argv[2],float(sys.argv[3]); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f'~/obj/{f}.glb')); bpy.context.view_layer.update()
M=[o for o in bpy.context.scene.objects if o.type=='MESH']
for o in M: o.data.transform(o.matrix_world); o.parent=None; o.matrix_world=Matrix()
for o in list(bpy.context.scene.objects):
    if o not in M: bpy.data.objects.remove(o)
bpy.ops.object.select_all(action='DESELECT')
for o in M: o.select_set(True)
bpy.context.view_layer.objects.active=M[0]; bpy.ops.object.join(); o=M[0]; o.name=n; c=[Vector(q) for q in o.bound_box]; z0=min(q.z for q in c); H=max(q.z for q in c)-z0
o.data.transform(Matrix.Scale(h/H,4)@Matrix.Translation((0,0,-z0)))
bpy.ops.export_scene.gltf(filepath=os.path.expanduser(f'~/gf/a/env/{n}.glb'),export_image_format='JPEG' if 0 else 'AUTO'); print(n,len(o.data.polygons),[m.name for m in o.data.materials])
