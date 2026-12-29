import bpy,sys,os
from mathutils import Vector
for f in ['37b7f6','27d03b','9e0692']:
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f'~/obj/{f}.glb')); bpy.context.view_layer.update()
    for o in bpy.context.scene.objects:
        if o.type=='MESH':
            c=[o.matrix_world@Vector(q) for q in o.bound_box]; print(f,o.name,len(o.data.polygons),[m.name for m in o.data.materials],[round(min(v[i] for v in c),3) for i in range(3)],[round(max(v[i] for v in c),3) for i in range(3)])
