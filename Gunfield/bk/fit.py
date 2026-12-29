from hull import *
from scipy.optimize import minimize
RV=lambda r:Ro.from_rotvec(r).as_matrix()
class Fit:
    def __init__(s,side='L'):
        s.side=side; t,D,ok=hand(side); s.t=t; s.C=CT_[side]
        s.D=[i for i in D if i in TB]; idx=np.where(ok)[0]; s.idx=idx; v=np.c_[V[idx],np.ones(len(idx))]
        s.P=np.zeros((len(s.D),len(idx),4)); w=np.zeros(len(idx))
        for q,i in enumerate(s.D):
            ww=((J[idx]==i)*W[idx]).sum(1); s.P[q]=(v@np.linalg.inv(TB[i]).T)*ww[:,None]; w+=ww
        s.P/=w[None,:,None]
        F0=rot(TB[t['wrist']])@s.C['wrist']; s.F0=F0
        P=lambda k:TB[t[k]][:3,3]
        s.tc=np.mean([(np.linalg.inv(TB[t['wrist']])@TB[t[f+'1']])[:3,3]*S for f in FN[1:]],0)
        s.th=[F0.T@rot(TB[t['thumb%d'%k]]) for k in(1,2,3)]
        d1=F0.T@nrm(P('thumb2')-P('thumb1')); d3=F0.T@(rot(TB[t['thumb3']])@s.C['thumb3'])[:,1]; s.tax=nrm(np.cross(d1,d3)); s.d1=d1; s.sg=-1 if side=='L' else 1
        s.par=[s.D.index(T.par[i]) if T.par[i] in s.D else -1 for i in s.D]
        s.loc=[LOC[i].copy() for i in s.D]
        for l in s.loc: l[:3,3]*=1
        dom=np.array([[((J[k]==i)*W[k]).sum() for i in s.D] for k in idx]).argmax(1); s.dom=dom
        rest=V[idx]; pal=F0[:,2]*s.sg; s.grp=[]
        for f in FN:
            for k in(1,2,3):
                q=s.D.index(t[f+str(k)]); m=dom==q; a=P(f+str(k)); y=(rot(TB[t[f+str(k)]])@s.C[f+str(k)])[:,1]; u=rest-a; u=u-(u@y)[:,None]*y
                if f=='thumb': pd=np.cross(F0@s.tax,y)
                else: pd=pal-y*(pal@y)
                pr=u@nrm(pd); th=np.percentile(pr[m],78); s.grp.append((m&(pr>th),{1:.6,2:1.,3:1.6}[k]*(.8 if f=='thumb' else 1)))
        m=np.isin(dom,[s.D.index(t['wrist'])]+[s.D.index(i) for i in s.D if 'palm' in T.N[i]['name']]); pr=(rest-P('wrist'))@pal; y=(rest-P('wrist'))@F0[:,1]*S; m&=y>.045
        s.grp.append((m&(pr>np.percentile(pr[m],75)),2.5))
    def pose(s,p,F_):
        F=F_@RV(p[:3]); Rw=F@np.linalg.inv(s.C['wrist']); wp=p[3:6]*.05-Rw@s.tc; o={'wrist':(Rw,wp)}; x,y,z=F.T; pal=z*s.sg
        for q,f in enumerate(FN[1:]):
            a,b,c,sp=p[6+4*q:10+4*q]; ax=y+x*sp; ax/=np.linalg.norm(ax); th=0
            for k,e in enumerate((a,b,c)): th+=e; o[f+str(k+1)]=(frame(ax*np.cos(th)+pal*np.sin(th),x)@np.linalg.inv(s.C[f+str(k+1)]),None)
        B=RV(p[22:25])
        for k,e in enumerate((0,p[25],p[25]+p[26])): o['thumb%d'%(k+1)]=(F@B@RV(s.tax*e)@s.th[k],None)
        return o
    def verts(s,o):
        inv={v:k for k,v in s.t.items()}; M=[]
        for q,i in enumerate(s.D):
            n=inv.get(i)
            if n=='wrist': g=np.eye(4); g[:3,:3]=o['wrist'][0]*S; g[:3,3]=o['wrist'][1]
            else:
                g=M[s.par[q]]@s.loc[q]
                if n in o: g[:3,:3]=o[n][0]*S
            M.append(g)
        return np.einsum('bij,bnj->ni',np.array(M)[:,:3],s.P)
def sdf(poly,p):
    a=poly; b=np.roll(poly,-1,0); e=b-a; n=np.c_[e[:,1],-e[:,0]]/np.linalg.norm(e,axis=1)[:,None]
    pl=((p[:,None]-a[None])*n[None]).sum(2); ins=pl.max(1)
    u=np.clip(((p[:,None]-a[None])*e[None]).sum(2)/(e*e).sum(1),0,1); d=np.linalg.norm(p[:,None]-a[None]-u[...,None]*e[None],axis=2).min(1)
    return np.where(ins<0,ins,d)
def fit(path,only,z,zr,y,side='L',verbose=True):
    pts=surf(path,only,(z-.05,z+.05))[:,:2]; h=pts[ConvexHull(pts).vertices]; f=Fit(side); F_=frame(np.array(y,float),np.array([0,0,-1.]))
    bot=h[:,1].min(); rx=h[:,0].max(); H=h[:,1].max()-bot
    p0=np.zeros(27); p0[3:6]=np.array([rx*.45,bot-.022,z])/.05
    for q in range(4): p0[6+4*q:10+4*q]=[.45,.75,.4,[.06,.0,-.05,-.1][q]]
    p0[22:27]=[-.05,.65,-.04,-.07,.18]; p0[:3]=[-.1,0,.38]
    nat=p0.copy(); sub=np.random.default_rng(1).permutation(len(f.idx))[:1300]
    f.P=f.P[:,sub]; f.grp=[(m[sub],w) for m,w in f.grp]
    def cost(p):
        v=f.verts(f.pose(p,F_)); d=sdf(h,v[:,:2]); pen=np.minimum(d-.0005,0); c=4e5*(pen**2).mean()*3
        for m,w in f.grp: c+=w*np.abs(d[m]).mean()*12
        for q in range(4):
            a,b,k,sp=p[6+4*q:10+4*q]; c+=.25*(k-.6*b)**2+.06*(b-.9)**2+2*(sp-nat[9+4*q])**2+3*max(0,.35-b)**2+3*max(0,-.1-a)**2+3*max(0,b-1.7)**2+3*max(0,k-1.1)**2+4*max(0,.12-k)**2
            if q<3: c+=.35*((p[6+4*q]-p[10+4*q])**2+(b-p[11+4*q])**2)
        c+=.5*(p[:3]**2).sum()+300*((p[5]*.05-z)**2)+.22*((p[22:25]-[0,.6,0])**2).sum()+.12*(p[25:27]-.2)@(p[25:27]-.2)+3*max(0,-.25-p[25])**2+3*max(0,-.2-p[26])**2
        return c
    r=minimize(cost,p0,method='L-BFGS-B',bounds=[(a-b,a+b) for a,b in zip(p0,[.7]*3+[.6,.5,.6]+[.9,.9,.6,.25]*4+[.9]*3+[.7]*2)],options=dict(maxiter=90,maxfun=9000,eps=1e-5)); p=r.x
    if verbose:
        v=f.verts(f.pose(p,F_)); d=sdf(h,v[:,:2]); print('fit',round(cost(p0),3),'->',round(r.fun,3),'deepest mm',round(d.min()*1000,1),'share >2mm in',round((d<-.002).mean(),3)); print(p.round(2).tolist())
        print('gaps mm',[round(np.abs(d[m]).mean()*1000,1) for m,_ in f.grp])
    return f.pose(p,F_)
