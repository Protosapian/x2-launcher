from ret import *
from scipy.spatial import cKDTree
def surf(path,only=None,zr=None,n=60000):
    g=G(path); G0=g.glob(np.array([0.])); P=[]
    for i,k in enumerate(g.N):
        if 'mesh' not in k or (only and k['name'] not in only): continue
        for m in g.j['meshes'][k['mesh']]['primitives']:
            v=g.acc(m['attributes']['POSITION']).astype(float)@G0[i][0,:3,:3].T+G0[i][0,:3,3]; f=g.acc(m['indices']).reshape(-1,3); P.append(v[f])
    t=np.concatenate(P); a=np.linalg.norm(np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]),axis=1); rng=np.random.default_rng(0); q=rng.choice(len(t),n*4,p=a/a.sum()); u=rng.random((n*4,2)); u=np.where(u.sum(1,keepdims=True)>1,1-u,u)
    p=t[q,0]+(t[q,1]-t[q,0])*u[:,:1]+(t[q,2]-t[q,0])*u[:,1:]
    if zr: p=p[(p[:,2]>zr[0])&(p[:,2]<zr[1])]
    return p
RAD=dict(thumb=.0105,point=.0088,middle=.0088,ring=.0085,pink=.008)
def solve(pts,mcp,y,side='L',fwd=np.array([0,0,-1.]),spread=(.03,.0,-.02,-.05),thumbdir=None,r0=(-15,95)):
    tree=cKDTree(pts); t=TT[side]; F=frame(np.array(y,float),fwd); C=CT_[side]; Rw=F@np.linalg.inv(C['wrist'])
    loc=lambda a,b:(np.linalg.inv(TB[a])@TB[b])[:3,3]*S
    tc=np.mean([loc(t['wrist'],t[f+'1']) for f in FN[1:]],0); wp=np.array(mcp)-Rw@tc
    out={'wrist':(Rw,wp)}; x,yy,z=F.T; sg=-1 if side=='L' else 1   # palm is -z for left, +z for right
    pal=z*sg
    seg=lambda a,b,r:tree.query(a+(b-a)*np.linspace(.45,1,7)[:,None])[0].min()<r
    L={}
    for f in FN:
        L[f]=[np.linalg.norm(loc(t[f+'1'],t[f+'2'])),np.linalg.norm(loc(t[f+'2'],t[f+'3'])),np.linalg.norm(LOC[t[f+'4']][:3,3])*S]
    for q,f in enumerate(FN[1:]):
        p=wp+Rw@loc(t['wrist'],t[f+'1']); ax=yy+x*spread[q]; ax/=np.linalg.norm(ax); th=np.radians(r0[0]); 
        for k in range(3):
            st=th; mx=st+np.radians([100,110,80][k]); a=st
            while a<mx:
                d=ax*np.cos(a)+pal*np.sin(a)
                if seg(p,p+d*L[f][k],RAD[f]): break
                a+=np.radians(1.5)
            d=ax*np.cos(a)+pal*np.sin(a); out[f+str(k+1)]=(frame(d,x+0*d)@np.linalg.inv(C[f+str(k+1)]),None); p=p+d*L[f][k]; th=a
    # thumb: base direction, then curl toward gun about axis perpendicular to dir and toward palm
    p=wp+Rw@loc(t['wrist'],t['thumb1']); d0=np.array(thumbdir,float); d0/=np.linalg.norm(d0)
    nor=np.cross(x,yy); c=np.array([0,pts[:,1].mean(),p[2]-.03])
    for k in range(3):
        to=c-p; to-=d0*(to@d0); to/=np.linalg.norm(to); a=np.radians(-35 if k==0 else 0); mx=a+np.radians([75,45,45][k])
        while a<mx:
            d=d0*np.cos(a)+to*np.sin(a)
            if seg(p,p+d*L['thumb'][k],RAD['thumb']): break
            a+=np.radians(1.5)
        d=d0*np.cos(a)+to*np.sin(a); out['thumb'+str(k+1)]=(frame(d,nor)@np.linalg.inv(C['thumb'+str(k+1)]),None); p=p+d*L['thumb'][k]; d0=d
    return out
