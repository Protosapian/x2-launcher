from hull import *
import pickle
from scipy.optimize import least_squares
q=pickle.load(open('/tmp/src/pose.pkl','rb')); FJ=[f+str(k) for f in FN for k in(1,2,3)]; res={}
for h in 'LR':
    ti,Y=q['out'][h]; rs=np.random.default_rng(0).permutation(len(ti))[:900]; ti=ti[rs]; Y=Y[rs]; t=TT[h]; D=[t['wrist']]
    for i in T.order:
        if T.par[i] in D and i not in D: D.append(i)
    inv={v:k for k,v in t.items()}; v=np.c_[V[ti],np.ones(len(ti))]; Pm=[]; tot=0
    for i in D:
        if i in TB: w=((J[ti]==i)*W[ti]).sum(1); Pm.append((i,(v@np.linalg.inv(TB[i]).T)*w[:,None])); tot=tot+w
    Rr={k:rot(TB[t[k]]) for k in ['wrist']+FJ}; rel={}
    for k in FJ:
        p=t[k]
        while True:
            p=T.par[p]
            if p in inv and (inv[p] in FJ or inv[p]=='wrist'): break
        rel[k]=inv[p]
    from scipy.spatial.transform import Rotation as Ro
    def build(p):
        s_=p[0]*.01; R={'wrist':Ro.from_rotvec(p[4:7]).as_matrix()@Rr['wrist']}
        rv=Ro.from_rotvec(p[7:].reshape(-1,3)).as_matrix()
        for i,k in enumerate(FJ): R[k]=R[rel[k]]@Rr[rel[k]].T@rv[i]@Rr[k]
        M={}
        for i in D:
            if i==t['wrist']: g=np.eye(4); g[:3,:3]=R['wrist']*s_; g[:3,3]=p[1:4]*.1
            else: g=M[T.par[i]]@LOC[i]
            if inv.get(i) in R and i!=t['wrist']: g=g.copy(); g[:3,:3]=R[inv[i]]*s_
            M[i]=g
        return R,M
    def ver(p):
        R,M=build(p); o=0
        for i,P in Pm: o=o+P@M[i][:3].T
        return o/tot[:,None]
    X=V[ti]; a=X-X.mean(0); c=Y-Y.mean(0); U,d_,Vt=np.linalg.svd(c.T@a); R0=U@np.diag([1,1,np.sign(np.linalg.det(U@Vt))])@Vt
    p0=np.zeros(7+45); p0[0]=.95; p0[4:7]=Ro.from_matrix(R0).as_rotvec(); p0[1:4]=(Y.mean(0)-R0@(X.mean(0)-TB[t['wrist']][:3,3])*.0095)/.1
    f=lambda p:np.r_[((ver(p)-Y)*1000).ravel(),p[7:]*.8]
    r=least_squares(f,p0,loss='soft_l1',f_scale=3.,max_nfev=60); e=np.linalg.norm(ver(r.x)-Y,axis=1)*1000; print(h,'S',r.x[0]*.01,'err mm 50/90/max',np.percentile(e,[50,90,100]).round(1),'nfev',r.nfev,flush=True)
    R,M=build(r.x); res[h]=(R,r.x[1:4]*.1,r.x[0]*.01)
pickle.dump(res,open('out/glock_art.pkl','wb'))
g=q['gun']; gl=surf('out/glock.glb',['base','mag','trigger'],None)
for nm,G_ in (('xd',g),('glock',gl)):
    print(nm)
    for y in (.02,0,-.01,-.02,-.03,-.04,-.05,-.06,-.07,-.08): a=G_[abs(G_[:,1]-y)<.004]; print(y,a.min(0).round(3),a.max(0).round(3)) if len(a) else 0
