import sys,os
from gl import *
def ray(w,z0,z1,xs,ys,part='base'):
    f=G(f'out/{w}.glb'); T=[]
    for i,k in enumerate(f.N):
        if 'mesh' in k and k['name']==part:
            for p in f.j['meshes'][k['mesh']]['primitives']: v=f.acc(p['attributes']['POSITION']).astype(float); T.append(v[f.acc(p['indices'])[:,0].astype(int).reshape(-1,3)])
    T=np.concatenate(T); T=T[(T[:,:,2].max(1)>z0)&(T[:,:,2].min(1)<z1)]
    a,b,c=[T[:,i,:2] for i in range(3)]; cr=lambda p,q:p[...,0]*q[...,1]-p[...,1]*q[...,0]
    for y in ys:
        s=''
        for x in xs:
            p=np.array([x,y]); d1,d2,d3=cr(b-a,p-a),cr(c-b,p-b),cr(a-c,p-c); s+='#' if (((d1>=0)&(d2>=0)&(d3>=0))|((d1<=0)&(d2<=0)&(d3<=0))).any() else '.'
        print(round(y,4),s)
w=sys.argv[1]; z0,z1,x0,x1,y0,y1=map(float,sys.argv[2:8]); print(w,z0); ray(w,z0,z1,np.linspace(x0,x1,41),np.linspace(y1,y0,22))
