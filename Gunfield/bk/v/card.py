import bpy,sys,os,math,random,numpy as np
from mathutils import Vector,Matrix
mode=sys.argv[1]
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=24; s.cycles.use_denoising=False; s.cycles.max_bounces=2; s.cycles.transparent_max_bounces=64; s.render.film_transparent=True; s.view_settings.view_transform='Standard'; s.render.image_settings.file_format='PNG'; s.render.image_settings.color_mode='RGBA'; s.cycles.pixel_filter_type='BOX'; return s
def flat(mat,alpha=None,shade=.0):
    nt=mat.node_tree; o=[n for n in nt.nodes if n.type=='OUTPUT_MATERIAL'][0]; b=[n for n in nt.nodes if n.type=='BSDF_PRINCIPLED'][0]
    bc=b.inputs['Base Color']; al=b.inputs['Alpha']
    e=nt.nodes.new('ShaderNodeEmission'); t=nt.nodes.new('ShaderNodeBsdfTransparent'); mx=nt.nodes.new('ShaderNodeMixShader')
    if bc.links: nt.links.new(bc.links[0].from_socket,e.inputs[0])
    else: e.inputs[0].default_value=bc.default_value
    if shade:
        ao=nt.nodes.new('ShaderNodeAmbientOcclusion'); ao.inputs['Distance'].default_value=shade; ao.samples=8
        mm=nt.nodes.new('ShaderNodeMath'); mm.operation='MULTIPLY_ADD'; mm.inputs[1].default_value=.6; mm.inputs[2].default_value=.45; nt.links.new(ao.outputs['AO'],mm.inputs[0]); nt.links.new(mm.outputs[0],e.inputs[1])
    if alpha:
        im=nt.nodes.new('ShaderNodeTexImage'); im.image=bpy.data.images.load(alpha); im.image.colorspace_settings.name='Non-Color'; nt.links.new(im.outputs[0],mx.inputs[0])
    elif al.links:
        nt.links.new(al.links[0].from_socket,mx.inputs[0])
    else: mx.inputs[0].default_value=1
    nt.links.new(t.outputs[0],mx.inputs[1]); nt.links.new(e.outputs[0],mx.inputs[2]); nt.links.new(mx.outputs[0],o.inputs[0])
def cam(s,w,h,cz,rx,ry,y=-30):
    c=bpy.data.cameras.new('c'); c.type='ORTHO'; c.ortho_scale=max(w,h); o=bpy.data.objects.new('c',c); s.collection.objects.link(o); o.location=(0,y,cz); o.rotation_euler=(math.pi/2,0,0); s.camera=o; s.render.resolution_x=rx; s.render.resolution_y=ry
if mode=='grass':
    k=int(sys.argv[2]); s=reset(); P=os.path.expanduser('~/gf/a/ph/'); src={}
    for g in ['grass_medium_01','grass_medium_02']:
        bpy.ops.import_scene.gltf(filepath=P+g+'/'+g+'.gltf')
        for o in list(bpy.context.selected_objects):
            if o.type=='MESH':
                o.data.transform(o.matrix_world); src[o.name.replace('_LOD0','')]=o.data; s.collection.objects.unlink(o)
        flat(bpy.data.materials[g],P+g+'/alpha.png')
    for n,m in src.items():
        v=np.empty(len(m.vertices)*3); m.vertices.foreach_get('co',v); v=v.reshape(-1,3); src[n]=(m,v[:,2].max()-0,(v[:,0].min()+v[:,0].max())/2,(v[:,1].min()+v[:,1].max())/2); print(n,v.min(0).round(2),v.max(0).round(2))
    random.seed(k); a='grass_medium_01_'; b='grass_medium_02_'
    sets=[([a+'tall_a',a+'tall_b',a+'tall_c',a+'mid_b',a+'mid_c',a+'small_a'],80,(.26,.46)),([a+'tall_a',a+'tall_b',b+'a',b+'b',b+'c',a+'small_a'],64,(.24,.48)),([a+'small_a',a+'small_b',a+'mid_c',a+'tall_c'],70,(.14,.27)),([b+'a',b+'c',b+'b',a+'tall_a',a+'tall_c'],38,(.26,.49))]
    N,cnt,hr=sets[k]
    for i in range(cnt):
        m,h,cx,cy=src[random.choice(N)]; H=random.uniform(*hr); x=random.gauss(0,.2); x=max(-.4,min(.4,x)); H*=1-.45*(abs(x)/.4)**2
        sc=H/h; o=bpy.data.objects.new('g',m); s.collection.objects.link(o); r=random.uniform(0,6.28)
        o.matrix_world=Matrix.Translation((x,random.uniform(-.1,.1),-.01))@Matrix.Rotation(r,4,'Z')@Matrix.Diagonal((sc,sc,sc,1))@Matrix.Translation((-cx,-cy,0))
    cam(s,1,.5,.25,1024,512); s.render.filepath=os.path.expanduser(f'~/bk/v/g{k}.png'); bpy.ops.render.render(write_still=True)
else:
    f=sys.argv[2]; s=reset(); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f'~/obj/{f}.glb'))
    for m in bpy.data.materials:
        if m.node_tree and any(n.type=='BSDF_PRINCIPLED' for n in m.node_tree.nodes): flat(m,None,1.)
    bpy.context.view_layer.update()
    pts=np.array([o.matrix_world@Vector(c) for o in s.objects if o.type=='MESH' for c in o.bound_box]); mn=pts.min(0); mx=pts.max(0); H=mx[2]-mn[2]; W=max(mx[0]-mn[0],mx[1]-mn[1]); print(f,mn.round(2),mx.round(2),[(o.name,len(o.data.polygons)) for o in s.objects if o.type=='MESH'][:12])
    c=(mn+mx)/2; cam(s,W*1.02,H*1.02,c[2],int(700*min(1,W/H)) if W<H else 900,700 if W<H else int(900*H/W),y=mn[1]-H*3); s.camera.location.x=c[0]; s.camera.data.clip_end=1e6; s.render.filepath=os.path.expanduser(f'~/bk/v/t_{f}.png'); s.render.film_transparent=True; bpy.ops.render.render(write_still=True)
