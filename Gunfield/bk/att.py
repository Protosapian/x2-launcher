import bpy,sys,os
from mathutils import Vector,Matrix as M
f,n,s,rot,drop=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]),sys.argv[5].split(',') if len(sys.argv)>5 else []
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f'~/obj/{f}.glb')); bpy.context.view_layer.update()
O=[o for o in bpy.context.scene.objects if o.type=='MESH']
for o in O: o.data=o.data.copy(); o.data.transform(o.matrix_world)
for o in list(bpy.context.scene.objects):
    if o not in O: bpy.data.objects.remove(o)
for o in O: o.parent=None; o.matrix_world=M()
O=[o for o in O if not any(d in o.name or any(d in m.name for m in o.data.materials) for d in drop if d)]
v=[q.co.copy() for o in O for q in o.data.vertices]; mn=[min(a[i] for a in v) for i in range(3)]; mx=[max(a[i] for a in v) for i in range(3)]
X=M.Rotation(rot*3.14159265/180,4,'Z')@M.Scale(s,4)@M.Translation((-(mn[0]+mx[0])/2,-(mn[1]+mx[1])/2,-mn[2]))
if n=='holo':
    import numpy as np
    for m in bpy.data.materials:
        if m.name.startswith('optics'):
            for q in m.node_tree.nodes:
                if q.type=='TEX_IMAGE' and q.image:
                    im=q.image; a=np.array(im.pixels[:],dtype=np.float32).reshape(-1,4); r=(a[:,0]>a[:,1]*1.6+.04)&(a[:,0]>.08); print('IMG',im.name,im.size[:],[l.to_socket.name for l in q.outputs[0].links],r.sum(),'alpha',a[:,3].min(),(a[:,3]<.5).mean()); 
                    if r.sum(): a[r,3]=0 ; a[r,:3]=0; im.pixels[:]=a.ravel(); im.update(); im.pack()
for o in O:
    o.data.transform(X); w=[q.co for q in o.data.vertices]; print(o.name[:20],[m.name for m in o.data.materials],[round(min(a[i] for a in w),4) for i in range(3)],[round(max(a[i] for a in w),4) for i in range(3)])
for o in list(bpy.context.scene.objects):
    if o not in O: bpy.data.objects.remove(o)
bpy.ops.export_scene.gltf(filepath=os.path.expanduser(f'~/gf/a/guns/{n}.glb'),export_animations=False)
