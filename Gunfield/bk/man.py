import bpy,sys,os
from mathutils import Matrix as M,Vector
src,out=sys.argv[1],sys.argv[2]
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f'~/obj/{src}.glb'))
A=[o for o in bpy.data.objects if o.type=='ARMATURE'][0]
bpy.context.scene.frame_set(1); bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
from mathutils.kdtree import KDTree
U=[o for o in bpy.data.objects if o.type=='MESH' and any(k.type=='ARMATURE' for k in o.modifiers) and o.data.materials and o.data.materials[0].name=='uniform']
pts=[]
for o in U:
    e=o.evaluated_get(dg); me=e.to_mesh()
    for q,v in zip(me.vertices,o.data.vertices):
        g=max(v.groups,key=lambda g:g.weight); pts.append((e.matrix_world@q.co,o.vertex_groups[g.group].name))
kd=KDTree(len(pts)); [kd.insert(p,i) for i,(p,_) in enumerate(pts)]; kd.balance(); ACC={}
from collections import Counter
for o in [o for o in bpy.data.objects if o.type=='MESH' and not any(k.type=='ARMATURE' for k in o.modifiers)]:
    c=o.matrix_world@(sum((Vector(b) for b in o.bound_box),Vector())/8); n=Counter(pts[i][1] for _,i,_ in kd.find_n(c,12)); b=n.most_common(1)[0][0]; d=kd.find(c)[2]
    pb=A.pose.bones[b]; ACC[o.name]=(b,A.matrix_world@pb.bone.matrix_local@pb.matrix.inverted()@A.matrix_world.inverted()@o.matrix_world,d); print('ACC',o.name,b,round(d,3))
A.animation_data_clear()
for a in list(bpy.data.actions): bpy.data.actions.remove(a)
A.data.pose_position='REST'; bpy.context.view_layer.update()
SKIP=('Magazine_x','Krinkov','Null.001','material','material_11','material_12','material_13')
G={}; dg=bpy.context.evaluated_depsgraph_get()
for o in [o for o in bpy.data.objects if o.type=='MESH']:
    if not o.data.materials: continue
    m=o.data.materials[0].name; sk=any(k.type=='ARMATURE' for k in o.modifiers)
    if (not sk and (m in SKIP or m=='lambert1.003')) or len(o.data.polygons)>30000: continue
    p=o; bone=None
    while p and not bone:
        if p.parent_type=='BONE': bone=p.parent_bone
        p=p.parent
    W=o.matrix_world.copy()
    if not sk:
        bone,W,_=ACC[o.name]
        if bone.startswith('mixamorig:Hips'): continue
    if not sk and len(o.data.polygons)>1500:
        md=o.modifiers.new('d','DECIMATE'); md.ratio=.35; bpy.context.view_layer.update(); dg=bpy.context.evaluated_depsgraph_get()
        o.data=bpy.data.meshes.new_from_object(o.evaluated_get(dg)); o.modifiers.clear()
    if not sk:
        print('acc',o.name,m,bone,len(o.data.polygons)); 
        if not bone: continue
        g=o.vertex_groups.new(name=bone); g.add(range(len(o.data.vertices)),1,'REPLACE')
    if o.data.users>1: o.data=o.data.copy()
    o.data.transform(W); G.setdefault(m,[]).append(o)
    o.parent=None; o.matrix_world=M()
R=M(((1,0,0,0),(0,0,1,0),(0,-1,0,0),(0,0,0,1)))
for l in G.values():
    for o in l: o.data.transform(R)
AW=R@A.matrix_world; print('arm world',[round(x,4) for r in AW for x in r])
A.parent=None; A.matrix_world=M(); A.data.transform(AW)
v=[q.co for l in G.values() for o in l for q in o.data.vertices]; z0=min(q.z for q in v); z1=max(q.z for q in v); print('z',z0,z1,'x',min(q.x for q in v),max(q.x for q in v),'y',min(q.y for q in v),max(q.y for q in v))
s=1.84/(z1-z0); print('scale',s); X=M.Scale(s,4)@M.Translation((0,0,-z0))
A.data.transform(X)
for l in G.values():
    for o in l: o.data.transform(X)
bpy.context.view_layer.objects.active=A; bpy.ops.object.mode_set(mode='EDIT')
for b in A.data.edit_bones: b.use_connect=False
bpy.ops.object.mode_set(mode='OBJECT')
import re
ren={b.name:re.sub(r'_\d+$','',b.name).replace('mixamorig:','') for b in A.data.bones}
for b in A.data.bones: b.name=ren[b.name]
print('bones',[(b.name,[round(x,3) for x in b.head_local]) for b in A.data.bones if 'Hand' not in b.name[4:] or b.name.endswith('Hand')])
keep=set()
for m,l in G.items():
    for o in l:
        for g in o.vertex_groups:
            if g.name in ren: g.name=ren[g.name]
    bpy.ops.object.select_all(action='DESELECT')
    for o in l: o.select_set(True)
    bpy.context.view_layer.objects.active=l[0]
    if len(l)>1: bpy.ops.object.join()
    o=l[0]; o.name=o.data.name='P_'+m.replace('.','_'); keep.add(o.name); o.modifiers.clear(); k=o.modifiers.new('a','ARMATURE'); k.object=A; o.parent=A; print(o.name,len(o.data.polygons),[n.image.name+str(tuple(n.image.size)) for n in o.data.materials[0].node_tree.nodes if n.type=='TEX_IMAGE' and n.image])
for o in list(bpy.data.objects):
    if o!=A and o.name not in keep: bpy.data.objects.remove(o)
for im in bpy.data.images:
    if im.size[0]>2048: im.scale(2048,2048)
A.data.pose_position='POSE'; A.name='Man'
bpy.ops.export_scene.gltf(filepath=out,export_animations=False,export_image_format='AUTO',export_skins=True,export_all_influences=False)
