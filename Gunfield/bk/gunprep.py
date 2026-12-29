import bpy,sys,mathutils,json,os
from mathutils import Matrix as Mx
sys.path.insert(0,os.path.expanduser('~/bk'))
B=Mx(((1,0,0,0),(0,0,-1,0),(0,1,0,0),(0,0,0,1)))
def go(src,out,A,rule,split=(),drop=()):
    bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f'~/obj/{src}.glb')); bpy.context.view_layer.update()
    A=B@Mx(A)@B.inverted(); ob=[o for o in bpy.context.scene.objects if o.type=='MESH']
    for o in ob:
        w=o.matrix_world.copy(); o.parent=None; o.data=o.data.copy(); o.data.transform(A@w); o.matrix_world=Mx()
        for m in list(o.modifiers): o.modifiers.remove(m)
        if (A@w).determinant()<0: o.data.flip_normals()
    for o in list(bpy.context.scene.objects):
        if o.type!='MESH': bpy.data.objects.remove(o)
    ob=[o for o in bpy.context.scene.objects]
    for o in ob:
        if any(k in o.name for k in split):
            bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active=o
            bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.remove_doubles(threshold=1e-6,use_sharp_edge_from_normals=True); bpy.ops.mesh.separate(type='LOOSE'); bpy.ops.object.mode_set(mode='OBJECT')
    P={}
    for o in list(bpy.context.scene.objects):
        v=[p.co for p in o.data.vertices]; 
        if not v: continue
        lo=[min(p[i] for p in v) for i in range(3)]; hi=[max(p[i] for p in v) for i in range(3)]
        # to y-up gun space
        L=(lo[0],lo[2],-hi[1]); H=(hi[0],hi[2],-lo[1])
        P.setdefault(rule(o.name,L,H),[]).append(o)
    for k,l in P.items():
        if k is None:
            for o in l: bpy.data.objects.remove(o)
            continue
        bpy.ops.object.select_all(action='DESELECT')
        for o in l: o.select_set(True)
        bpy.context.view_layer.objects.active=l[0]
        if len(l)>1: bpy.ops.object.join()
        l[0].name=k; print(out,k,len(l[0].data.polygons),[round(x,3) for x in l[0].dimensions])
    bpy.ops.export_scene.gltf(filepath=os.path.expanduser(f'~/bk/out/{out}.glb'),export_format='GLB',export_tangents=True,export_animations=False)
if __name__=='__main__':
    # m4: src (x fwd, y up, z lat) -> gunspace X=z, Z=-x
    s=.233; zt=.553
    A=((0,0,s,-16.671*s),(0,s,0,.057-.225*s),(-s,0,0,zt-(.586+16.30*s)),(0,0,0,1))
    def r(n,L,H):
        if 'Bullet' in n: return None
        if 'Magazine' in n: return 'mag'
        if 'Scope' in n: return 'carry'
        if 'Body' in n:
            u=lambda x:-(x-(zt-(.586+16.30*s)))/s   # gun z -> src x
            x0,x1=u(H[2]),u(L[2]); y0=(L[1]-(.057-.225*s))/s
            near=lambda a,b,c:abs(x0-a)<.006 and abs(x1-b)<.006 and abs(y0-c)<.006
            if near(-16.459,-16.415,-.061): return 'trigger'
            if near(-16.342,-16.051,.205): return 'bolt'
            if near(-16.738,-16.643,.294): return 'charge'
        return 'base'
    if 'm4' in sys.argv: go('9bb8f1','m4',A,r,split=('Body',))
    s=.437; zt=-.045
    A=((0,0,s,-.38*s),(0,s,0,.010-.225*s),(-s,0,0,zt-(.013-4.557*s)),(0,0,0,1))
    def r(n,L,H):
        if 'magazine' in n: return 'mag'
        if 'bm_trigger_' in n: return 'trigger'
        if 'r_flap' in n or 'u_dustcoverHolder' in n: return 'bolt'
        if 'safetyswitch' in n: return 'safety'
        return 'base'
    if 'akm' in sys.argv: go('384565','akm',A,r)

    s=.0094
    A=((0,0,-s,0),(0,s,0,.016-13.22*s),(s,0,0,.005+s),(0,0,0,1))
    def r(n,L,H):
        if 'Bullet' in n: return None
        lo,hi=(L[2]-.005-s)/s,(H[2]-.005-s)/s; y0,y1=(L[1]-.016)/s+13.22,(H[1]-.016)/s+13.22
        near=lambda a,b:abs(lo-a)<.06 and abs(hi-b)<.06
        if near(-1.98,.48): return 'trigger'
        if near(.7,8.72) or near(4.16,8.74): return 'mag'
        if near(-12.11,7.59) or near(-11.65,-10.19) or near(-.16,1.22) or near(6.05,6.72) or near(7.32,7.62): return 'slide'
        return 'base'
    if 'glock' in sys.argv: go('374ba7','glock',A,r,split=('Pistol',))
    s=.974
    A=((0,0,s,0),(0,s,0,-.033),(-s,0,0,-.1617),(0,0,0,1))
    def r(n,L,H):
        lo,hi=-(H[2]+.1617)/s,-(L[2]+.1617)/s
        near=lambda a,b:abs(lo-a)<.004 and abs(hi-b)<.004
        if near(.157,.361) or near(-.066,.25): return 'pump'
        if near(-.082,.023): return 'bolt'
        if near(-.174,-.158): return 'trigger'
        return 'base'
    if 'm870' in sys.argv: go('6db0ad','m870',A,r,split=('Rem',))

    s=1.05
    A=((s,0,0,0),(0,s,0,-.093),(0,0,s,.2175),(0,0,0,1))
    def r(n,L,H):
        if '.001' not in n: return None
        if n.startswith('magazine_low') or n.startswith('follower'): return 'mag'
        if n.startswith('pad_trigger'): return 'trigger'
        if n.startswith(('slide_low','sight','pin_firing','firing_pin','extractor','bushing','plunger_recoil')): return 'slide'
        return 'base'
    if 'm1911' in sys.argv: go('80a0b8','m1911',A,r)
    s=.8
    A=((s,0,0,0),(0,s,0,-.027),(0,0,s,-.261),(0,0,0,1))
    def r(n,L,H):
        if n.startswith(('bolt_base','bolt_handle','combat_part','hammer')): return 'bolt'
        if n.startswith('trigger'): return 'trigger'
        return 'base'
    if 'mosin' in sys.argv: go('99cbe3','mosin',A,r)
