import bpy,os
from mathutils import Matrix as M
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser('~/obj/e68ef6.glb'))
o=[o for o in bpy.data.objects if o.type=='MESH' and '94' in o.name][0]; o.parent=None; o.modifiers.clear(); o.vertex_groups.clear()
B=M(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1))); K=M(((-1,0,0,0),(0,1,0,0),(0,0,-1,.056),(0,0,0,1)))
o.matrix_world=M(); o.data.transform(B@K@B.inverted()); print('SH',[round(x,3) for x in o.dimensions]); o.name='shell'
for x in list(bpy.data.objects):
    if x!=o: bpy.data.objects.remove(x)
bpy.ops.export_scene.gltf(filepath=os.path.expanduser('~/bk/out/shell12.glb'),export_format='GLB',export_animations=False)
