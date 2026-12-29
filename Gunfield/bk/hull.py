from grip import *
from scipy.spatial import ConvexHull
prim=[(i,m) for i,k in enumerate(T.N) if 'mesh' in k for m in T.j['meshes'][k['mesh']]['primitives']]
VS=[];JS=[];WS=[]
for i,p in prim:
    a=p['attributes']; sk=T.j['skins'][T.N[i]['skin']]['joints']; VS.append(T.acc(a['POSITION']).astype(float)); JS.append(np.array(sk)[T.acc(a['JOINTS_0']).astype(int)]); w=T.acc(a['WEIGHTS_0']).astype(float); WS.append(w/w.sum(1,keepdims=True))
V=np.concatenate(VS);J=np.concatenate(JS);W=np.concatenate(WS)
def hand(side):
    t=TT[side]; D=[t['wrist']]
    for i in T.order:
        if T.par[i] in D and i not in D: D.append(i)
    ok=(np.isin(J,D)*W).sum(1)>.6
    return t,D,ok
def radii(side='L'):
    t,D,ok=hand(side); r={}
    for f in FN:
        for k in (1,2,3):
            q=(J==t[f+str(k)])*W; m=q.sum(1)>.75; a=TB[t[f+str(k)]][:3,3]; b=(TB[t[f+str(k+1)]] if t[f+str(k+1)] in TB else TB[t[f+str(k)]]@LOC[t[f+str(k+1)]])[:3,3]; v=V[m]
            if len(v)<4: continue
            d=b-a; L=np.linalg.norm(d); d/=L; u=(v-a)@d; rr=np.linalg.norm(v-a-u[:,None]*d,axis=1); r[f+str(k)]=(round(L*S*1000,1),(np.percentile(rr,[20,50,80])*S*1000).round(1).tolist(),round(u.max()*S*1000,1))
    return r
def skin(pose,side='L'):
    t,D,ok=hand(side); M={}
    for i in D:
        if i==t['wrist']: g=np.eye(4); g[:3,:3]=pose['wrist'][0]*S; g[:3,3]=pose['wrist'][1]
        else: g=M[T.par[i]]@(LOC[i] if i in LOC else np.eye(4))
        for f in FN:
            for k in (1,2,3):
                if t[f+str(k)]==i and f+str(k) in pose: g=g.copy(); g[:3,:3]=pose[f+str(k)][0]*S
        M[i]=g
    v=np.c_[V[ok],np.ones(ok.sum())]; o=np.zeros((len(v),3)); ws=np.zeros(len(v))
    for c in range(J.shape[1]):
        for i in D:
            if i not in TB: continue
            m=J[ok][:,c]==i
            if m.any(): A=M[i]@np.linalg.inv(TB[i]); o[m]+=(v[m]@A.T)[:,:3]*W[ok][m,c][:,None]; ws[m]+=W[ok][m,c]
    return o/ws[:,None],M
if __name__=='__main__':
    print(len(V))
    for k,v in radii().items(): print(k,v)
    for g,q in dict(m4=(['base'],(-.33,-.06)),akm=(['base'],(-.36,-.10)),m870=(['pump'],(-.52,-.30))).items():
        p=surf(f'out/{g}.glb',q[0],None)
        for z in np.linspace(q[1][0],q[1][1],8):
            s=p[abs(p[:,2]-z)<.01]; print(g,round(z,3),s[:,:2].min(0).round(3),s[:,:2].max(0).round(3)) if len(s) else 0
