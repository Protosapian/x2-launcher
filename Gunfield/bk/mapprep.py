import bpy,sys,os
from mathutils import Matrix as Mx,Vector as V
# name: src, scale, ground(y of source ground, None=min), decimate ratio, split
D=dict(cars=('632d4e',.01,None,1,1),oldcar=('544aa4',.01,None,1,0),truck=('a9f888',.01,None,1,0),van=('5ed2b4',1,None,1,0),izh=('07bc48',.0265,None,1,0),tent=('979c07',.01,None,1,0),camo=('016f79',.25,None,1,0),tower=('042f32',.01,None,1,0),tower2=('522147',.01,None,1,0),well=('7fa297',.0026,None,1,0),hay=('6b7750',1,None,1,0),barn=('1d0b76',.054,None,1,0),barn2=('177216',.01,None,1,0),shed=('4dcc2c',.55,None,1,0),log1=('ebdeb3',1,None,.3,0),log2=('2f4b44',1,None,.3,0),ruin=('9e85d8',1,0.,1,0))
def ex(n,obs,gy,s):
    bpy.ops.object.select_all(action='DESELECT')
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active=obs[0]
    if len(obs)>1: bpy.ops.object.join()
    o=obs[0]; o.name=n; c=[v.co for v in o.data.vertices]; lo=[min(p[i] for p in c) for i in range(3)]; hi=[max(p[i] for p in c) for i in range(3)]
    o.data.transform(Mx.Translation((-(lo[0]+hi[0])/2,-(lo[1]+hi[1])/2,-(lo[2] if gy is None else gy))))
    print('OK',n,len(o.data.polygons),[round(hi[i]-lo[i],2) for i in range(3)],[m.name for m in o.data.materials][:8])
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'/root/gf/a/map/{n}.glb',export_format='GLB',use_selection=True,export_tangents=False,export_animations=False,export_image_format='JPEG' if n not in('camo','tent') else 'AUTO',export_jpeg_quality=88)
for n in sys.argv[sys.argv.index('--')+1:]:
    f,s,gy,r,sp=D[n]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f'/root/obj/{f}.glb'); bpy.context.view_layer.update()
    for im in bpy.data.images:
        if im.size[0]>1024: im.scale(1024,max(1,im.size[1]*1024//im.size[0]))
    ob=[o for o in bpy.context.scene.objects if o.type=='MESH']
    for o in ob:
        w=o.matrix_world.copy(); o.parent=None; o.data=o.data.copy(); o.data.transform(Mx.Scale(s,4)@w); o.matrix_world=Mx()
        for m in list(o.modifiers): o.modifiers.remove(m)
        if w.determinant()<0: o.data.flip_normals()
        if r<1:
            m=o.modifiers.new('d','DECIMATE'); m.ratio=r; bpy.context.view_layer.objects.active=o; bpy.ops.object.modifier_apply(modifier='d')
    if sp:
        for i,o in enumerate(ob): ex(f'car{i}',[o],gy,s)
    else: ex(n,ob,gy,s)
