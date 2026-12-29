from hull import *
import pickle,sys
from scipy.spatial import cKDTree
from scipy.optimize import least_squares
def flat(s,nodes=None):
    A=[]
    for i,k in enumerate(s.N):
        if 'mesh' not in k or 'skin' not in k: continue
        for p in s.j['meshes'][k['mesh']]['primitives']:
            a=p['attributes']; sk=np.array(s.j['skins'][k['skin']]['joints']); w=s.acc(a['WEIGHTS_0']).astype(float)
            A.append((s.acc(a['POSITION']).astype(float),s.acc(a['TEXCOORD_0']).astype(float),sk[s.acc(a['JOINTS_0']).astype(int)],w/w.sum(1,keepdims=True)))
    return [np.concatenate(x) for x in zip(*A)]
sv,su,sj,sw=flat(s:=G('~/obj/0d7a34.glb')); tv,tu,tj,tw=flat(T); m=ccr(s)
def posed(t,ai=0):
    g=s.glob(np.array([t]),ai); B=s.rest(); o=np.zeros_like(sv)
    for i in np.unique(sj):
        A=g[i][0]@np.linalg.inv(B[i]); w=(sw*(sj==i)).sum(1)[:,None]; o+=w*(sv@A[:3,:3].T+A[:3,3])
    return o,g
def sides(j,w,M):
    r={}
    for h in 'LR':
        ids=[v for k,v in M[h].items() if k not in('arm','elbow')]; r[h]=(np.isin(j,ids)*w).sum(1)
    return r
if __name__=='__main__':
    K=np.array([[-1,0,0,0],[0,1,0,0],[0,0,-1,.028],[0,0,0,1.]]); b=fnm(s,'PBody'); B=s.rest(); P,g=posed(.1)
    if np.abs(B[b][:3,3]).sum()<1e-6: q=s.glob(np.array([0.]),0); B[b]=B[b]
    W=np.linalg.inv(g[b][0]@np.linalg.inv(B[b])@np.linalg.inv(K)); P=P@W[:3,:3].T+W[:3,3]
    gun=[]
    for i,k in enumerate(s.N):
        if 'mesh' in k:
            for p in s.j['meshes'][k['mesh']]['primitives']:
                if 'Material' in s.j['materials'][p['material']]['name']:
                    v=s.acc(p['attributes']['POSITION']).astype(float); a=p['attributes']; sk=np.array(s.j['skins'][k['skin']]['joints']); j=sk[s.acc(a['JOINTS_0']).astype(int)]; w=s.acc(a['WEIGHTS_0']).astype(float); R0=s.rest(); o=np.zeros_like(v)
                    for q in np.unique(j):
                        A=W@g[q][0]@np.linalg.inv(R0[q]); o+=(w*(j==q)).sum(1)[:,None]*(v@A[:3,:3].T+A[:3,3])
                    gun.append(o)
    gun=np.concatenate(gun); print('xd',gun.min(0).round(3),gun.max(0).round(3))
    ss=sides(sj,sw,m); ts=sides(tj,tw,TT); out={}
    for h in 'LR':
        si=np.where(ss[h]>.5)[0]; ti=np.where(ts[h]>.6)[0]; d,k=cKDTree(su[si]).query(tu[ti]); print(h,len(si),len(ti),'uv match',np.percentile(d,[50,90,99]).round(5))
        ok=d<2e-3; out[h]=(ti[ok],P[si[k[ok]]])
        X=tv[ti[ok]]; Y=P[si[k[ok]]]; wr=(tw[ti[ok]]*(tj[ti[ok]]==TT[h]['wrist'])).sum(1)>.5; a=X[wr]-X[wr].mean(0); c=Y[wr]-Y[wr].mean(0); U,D,Vt=np.linalg.svd(c.T@a); sg=np.sign(np.linalg.det(U@Vt)); print(h,'n',ok.sum(),wr.sum(),'S',(D*[1,1,sg]).sum()/(a**2).sum(),'resid mm',np.abs(c-a@(U@np.diag([1,1,sg])@Vt).T*((D*[1,1,sg]).sum()/(a**2).sum())).max()*1000)
    pickle.dump(dict(out=out,gun=gun),open('/tmp/src/pose.pkl','wb'))
