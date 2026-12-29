from fit import *
import sys,pickle,os
def pfit(path,ctr,u,only=('base',),extra=None,tip=None,hw=.03,rot0=(.9,-.08,-.38),hc=None,mc=(-.02,-.028),th=None,Y=(1.,0,0),sl=.018,xr=.045):
    u=np.array(u,float)/np.linalg.norm(u); y=np.array(Y,float); z=-u; x=np.cross(y,z); A=np.stack([x,y,z],1)
    pts=surf(path,list(only),None)@A; c=np.array(ctr)@A; hz=(np.array(hc)@A)[2]; pts=pts[(abs(pts[:,2]-hz)<sl)&(abs(pts[:,0]-c[0])<xr)][:,:2]
    if extra is not None: e=extra@A; pts=np.r_[pts,e[abs(e[:,2]-c[2])<hw][:,:2]]
    h=pts[ConvexHull(pts).vertices]; f=Fit('L'); F_=frame(np.array(rot0),np.array([0,0,-1.])); bot=h[:,1].min(); mx=h[:,0].mean()
    p0=np.zeros(27); p0[3:6]=np.array([*mc,c[2]])/.05
    for q in range(4): p0[6+4*q:10+4*q]=[.5,.95,.5,[.06,.0,-.05,-.1][q]]
    if tip is not None: p0[6:10]=[.15,.35,.2,.08]
    p0[22:27]=[-.05,.65,-.04,.05,.15]; nat=p0.copy(); sub=np.random.default_rng(1).permutation(len(f.idx))[:1300]; f.P=f.P[:,sub]; f.grp=[(m[sub],w) for m,w in f.grp]
    tl=None if tip is None else np.array(tip)@A; ix=[f.D.index(f.t['point%d'%k]) for k in(1,2,3)]; tm=f.dom[sub]==ix[2]; hm=f.dom[sub]==f.D.index(f.t['thumb3']); hl=np.array(th)@A
    def cost(p):
        v=f.verts(f.pose(p,F_)); d=sdf(h,v[:,:2]); pen=np.minimum(d-.0005,0); k=6e5*(pen**2).mean()*3
        for q,(m,w) in enumerate(f.grp):
            if q<3 or tl is not None and 3<=q<6: continue
            k+=w*np.abs(d[m]).mean()*12
        if tl is not None: k+=9000*((v[tm].mean(0)-tl)**2).sum()
        k+=5000*((v[hm].mean(0)-hl)**2).sum()+4000*((p[3:5]*.05-np.array(mc))**2).sum()
        for q in range(4):
            a,b,e,sp=p[6+4*q:10+4*q]; k+=.25*(e-.6*b)**2+2*(sp-nat[9+4*q])**2+3*max(0,.05-b)**2+3*max(0,-.2-a)**2+3*max(0,b-1.75)**2+3*max(0,e-1.15)**2+4*max(0,.05-e)**2
            if q<3 and not(tl is not None and q==0): k+=.3*((p[6+4*q]-p[10+4*q])**2+(b-p[11+4*q])**2)
        return k+2*(p[:3]**2).sum()+4000*((p[5]*.05-c[2])**2)+.22*((p[22:25]-[0,.6,0])**2).sum()+.15*((p[25:27]-.12)**2).sum()
    print('hull',h.min(0).round(3),h.max(0).round(3),'tip',None if tl is None else tl.round(3))
    r=minimize(cost,p0,method='L-BFGS-B',bounds=[(a-b,a+b) for a,b in zip(p0,[.6]*3+[.4,.4,.6]+[1.1,1.1,.7,.3]*4+[.9]*3+[.7]*2)],options=dict(maxiter=90,maxfun=9000,eps=1e-5)); p=r.x
    v=f.verts(f.pose(p,F_)); d=sdf(h,v[:,:2]); print('fit',round(cost(p0),3),'->',round(r.fun,3),'deepest mm',round(d.min()*1000,1),'gaps',[round(np.abs(d[m]).mean()*1000,1) for m,_ in f.grp]); print(p.round(2).tolist())
    if tl is not None: print('tip off mm',((v[tm].mean(0)-tl)*1000).round(1))
    return {k:(A@R,None if w is None else A@w) for k,(R,w) in f.pose(p,F_).items()}
def mirror(o):
    M=np.diag([-1.,1,1]); r={}
    for k,(R,w) in o.items():
        F=M@R@CT_['L'][k]; x=F[:,0]*(-1 if k.startswith('thumb') else 1); r[k]=(np.stack([x,F[:,1],np.cross(x,F[:,1])],1)@np.linalg.inv(CT_['R'][k]),None if w is None else M@w)
    return r
if __name__=='__main__':
    P='out/glock.glb'; t=surf(P,['trigger']); print('trigger',t.min(0).round(3),t.max(0).round(3)); u=(0,.93,-.37)
    tc=np.array([-.006,np.median(t[:,1]),t[:,2].min()-.006]); tc[0]=-.002
    HC=(0,-.06,.065)
    R=mirror(pfit(P,(0,-.039,.055),u,tip=tc,hc=HC,th=(.021,.004,.034),mc=eval(os.environ.get('RM','(-.030,-.026)')),rot0=(.84,float(os.environ.get('RY','-.5')),float(os.environ.get('RZ','-.22')))))
    v,_=skin(R,'R'); t_,D,ok=hand('R'); dm=np.array([[((J[k]==t_[f+str(q)])*W[k]).sum() for f in FN[2:] for q in(1,2,3)] for k in np.where(ok)[0]]).sum(1)>.6
    L=pfit(P,(0,-.05,.055),u,hc=HC,extra=v[dm],rot0=(.80,float(os.environ.get('LY','.05')),-.56),mc=eval(os.environ.get('LM','(-.004,-.036)')),th=(-.025,-.004,.006))
    pickle.dump(dict(L=L,R=R),open(os.environ.get('OUT','out/glock.grip'),'wb'))
