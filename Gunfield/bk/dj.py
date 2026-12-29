import sys,os,json
if __name__=="__main__": import bpy
from gl import *
if __name__=="__main__": from mathutils import Matrix as Mx
B=np.array([[1,0,0,0],[0,0,-1,0],[0,1,0,0],[0,0,0,1.]])
D={
'fal':dict(f='83307e',s=.0085,t=0.,m=dict(base='base',handle='base',magrelease='base',clip='mag',bullet='mag',bullet_2='mag',trigger='trigger',bolt='bolt')),
'awm':dict(f='eae1ba',s=.0083,t=0.,m=dict(base='base',release='base',scope='base',boltback='bolt',bolt='bolt',mag='mag',bullet='mag',trigger='trigger')),
'cz550':dict(f='d6b5bc',s=.0080,t=0.,m=dict(base='base',magrelease='base',bolt='bolt',clip='mag',bullet='mag',trigger='trigger')),
'ump':dict(f='ea3dad',s=.0087,t=0.,m=dict(base='base',carrier='bolt2',bolt='bolt',clip='mag',bullet='mag',trigger='trigger')),
}
def Kof(w):
    c=D[w]; s=G(f"~/obj/{c['f']}.glb"); g=s.glob(np.array([c['t']]),0); r=[g[i][0,:3,3] for n,i in s.name.items() if n.startswith('R_wrist')][0]
    k=c['s']; return s,g,np.array([[-k,0,0,0],[0,k,0,-.052-k*r[1]],[0,0,-k,.062+k*r[2]],[0,0,0,1.]])
if __name__=='__main__':
    for w in sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else sys.argv[1:]:
        s,g,K=Kof(w); c=D[w]
        bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f"~/obj/{c['f']}.glb"))
        P={}
        for i,k in enumerate(s.N):
            if 'mesh' not in k or 'skin' in k: continue
            n=k['name']; q=s.N[s.par[i]]['name']; o=bpy.data.objects.get(n)
            if q not in c['m']: print('skip',n); continue
            o.data=o.data.copy(); o.parent=None; o.animation_data_clear(); o.data.transform(Mx((B@K@g[i][0]@np.linalg.inv(B)).tolist())); o.matrix_world=Mx(); P.setdefault(c['m'][q],[]).append(o)
        keep={o for l in P.values() for o in l}
        for o in list(bpy.context.scene.objects):
            if o not in keep: bpy.data.objects.remove(o)
        for a in list(bpy.data.actions): bpy.data.actions.remove(a)
        for k,l in P.items():
            bpy.ops.object.select_all(action='DESELECT')
            for o in l: o.select_set(True); o.hide_set(False)
            bpy.context.view_layer.objects.active=l[0]
            if len(l)>1: bpy.ops.object.join()
            l[0].name=k; v=np.array([p.co for p in l[0].data.vertices]); lo,hi=v.min(0),v.max(0)
            print(w,k,len(l[0].data.polygons),'x',lo[0].round(3),hi[0].round(3),'y',lo[2].round(3),hi[2].round(3),'z',(-hi[1]).round(3),(-lo[1]).round(3),[m.name for m in l[0].data.materials])
        if w=='cz550':
            v=[]
            s_=[i for i,k in enumerate(s.N) if k.get('name','').startswith('bullet_')][0]
            bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.expanduser(f"~/obj/{c['f']}.glb"))
            o=bpy.data.objects[s.N[s_]['name']]; o.data=o.data.copy(); o.parent=None; o.animation_data_clear(); o.data.transform(Mx((B@K@g[s_][0]@np.linalg.inv(B)).tolist())); o.matrix_world=Mx()
            for q in list(bpy.context.scene.objects):
                if q!=o: bpy.data.objects.remove(q)
            for a in list(bpy.data.actions): bpy.data.actions.remove(a)
            q=np.array([p.co for p in o.data.vertices]); m=(q.min(0)+q.max(0))/2; print(w,'round',q.max(0)-q.min(0))
            o.data.transform(Mx.Translation((-m).tolist())); o.name='round'; w='round'
        bpy.ops.export_scene.gltf(filepath=os.path.expanduser(f'~/bk/out/{w}.glb'),export_format='GLB',export_tangents=True,export_animations=False)
