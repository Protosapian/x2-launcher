from fit import *
import sys,pickle,os
from art import art
A={'m4':('base',-.215,'fal'),'akm':('base',-.265,'fal'),'m870':('pump',-.43,'fal'),'fal':('base',-.345,'fal'),'mosin':('base',-.35,'cz550'),'awm':('base',-.345,'awm')}
g=sys.argv[1]; part,z,src=A[g]; o,mc,_=art(src); SQ=float(os.environ.get('SQ','-.0015'))
Rw=o['wrist'][0]; C=CT_['L']; PSI,PX=float(os.environ.get('PSI','.4')),[float(x) for x in os.environ.get('PX','-.02,.1').split(',')]
FA=Rw@C['wrist']; FA=RV(np.array([0,-PSI,0]))@FA
def orient(px):
    y=FA[:,1]; r=min(np.linspace(-1.5,1.5,301),key=lambda r:abs(-(FA@RV(np.array([0,r,0])))[0,2]-px)+.2*abs(r)); return FA@RV(np.array([0,r,0]))
F0=orient(PX[0])
pts=surf(f'out/{g}.glb',[part],(z-.05,z+.05)); q=pts[:,:2]; lo=np.percentile(q[:,1],.3); q=q[(q[:,1]>lo)&(q[:,1]<lo+.062)]; h=q[ConvexHull(q).vertices]; rx=h[:,0].max(); lx=h[:,0].min()
f=Fit('L'); sub=np.random.default_rng(1).permutation(len(f.idx))[:1100]; f.P=f.P[:,sub]; f.dom=f.dom[sub]; f.grp=[(m[sub],w) for m,w in f.grp]
seg={(a,k):f.dom==f.D.index(f.t[n+str(k)]) for a,n in enumerate(FN) for k in(1,2,3)}; core=~np.any(list(seg.values()),0)
def ev(p): v=f.verts(f.pose(p,F0)); return v,sdf(h,v[:,:2])
def close(p,ix,beg,end,masks,n=36):
    p=p.copy(); act=np.ones(len(ix),bool); beg=np.array(beg,float); end=np.array(end,float); last=beg.copy()
    for t in np.linspace(0,1,n):
        c=beg+(end-beg)*t; p[ix]=np.where(act,c,last); _,d=ev(p)
        for i in range(len(ix)):
            if act[i]:
                if d[masks[i]].min()<SQ: act[i]=False
                else: last[i]=c[i]
        if not act.any(): break
    p[ix]=last; return p
ya,pa=F0[:,1],F0[:,2]*f.sg; art_ang=[]
for n in FN[1:]:
    th=[np.arctan2(d@pa,d@ya) for d in((o[n+str(k)][0]@C[n+str(k)])[:,1] for k in(1,2,3))]; art_ang.append([th[0],th[1]-th[0],th[2]-th[1]])
print(g,'artist',np.round(art_ang,2).tolist())
def thumb():
    B=F0.T@o['thumb1'][0]@f.th[0].T; tb=Ro.from_matrix(B).as_rotvec(); best=None
    for e1 in np.linspace(-.6,.9,31):
        e2=min(np.linspace(-.6,.9,31),key=lambda e:-(np.trace(F0@B@RV(f.tax*(e1+e))@f.th[2]@o['thumb3'][0].T))); r=-np.trace(F0@B@RV(f.tax*e1)@f.th[1]@o['thumb2'][0].T)
        if best is None or r<best[0]: best=(r,e1,e2)
    _,te1,te2=best
    return B,tb,te1,te2
I=lambda k:[6+4*q+k for q in range(4)]; M=lambda ks:[np.any([seg[(q+1,k)] for k in ks],0) for q in range(4)]
res=[]
for px,mx in [(x,m) for x in PX for m in (-.014,-.005,.004)]:
    F0=orient(px); B,tb,te1,te2=thumb()
    p=np.zeros(27); p[3:6]=np.array([mx,0,z])/.05
    for k in range(4): p[6+4*k:10+4*k]=[-.2,.1,.05,[.05,.01,-.03,-.06][k]]
    p[22:27]=[*tb,te1,te2]; a,b=lo-.07,lo+.03
    for _ in range(11):
        c=(a+b)/2; p[4]=c/.05; _,d=ev(p)
        if d[core].min()<-.0025: b=c
        else: a=c
    p[4]=a/.05
    CB=[(a_,b_,c_) for a_ in np.arange(-.45,1.35,.13) for b_ in np.arange(.2,1.75,.15) for c_ in (.5*b_,.5*b_+.3)]; K=np.zeros((4,len(CB))); CA=np.array(CB)
    for n_,(a_,b_,c_) in enumerate(CB):
        p[I(0)]=a_; p[I(1)]=b_; p[I(2)]=c_; v_,d=ev(p)
        for q_ in range(4):
            al=seg[(q_+1,1)]|seg[(q_+1,2)]|seg[(q_+1,3)]; pn=np.minimum(d[al]+.0015,0); gs=f.grp[3+3*q_:6+3*q_]; tp=v_[seg[(q_+1,3)]].mean(0)
            K[q_,n_]=3e6*(pn**2).mean()+60*sum(min(np.abs(d[m]).mean(),.025)*w for m,w in gs)+.5*abs(b_-.9)+80*max(0,lo+.024-tp[1])+40*max(0,rx-tp[0])
    T_=.9*np.abs(CA[:,None,0]-CA[None,:,0])+.9*np.abs(CA[:,None,1]-CA[None,:,1])+.3*np.abs(CA[:,None,2]-CA[None,:,2]); c=K[0]; bk=[]
    for q_ in(1,2,3): m_=c[:,None]+T_; bk.append(m_.argmin(0)); c=m_.min(0)+K[q_]
    j=int(c.argmin()); sc=c[j]; ix=[j]
    for bb in bk[::-1]: j=int(bb[j]); ix.append(j)
    for q_,j in enumerate(ix[::-1]): p[6+4*q_:9+4*q_]=CB[j]
    res.append((sc,mx,p.copy(),F0.copy(),px))
k,mx,p,F0,px=min(res,key=lambda r:r[0]); B=thumb()[0]; print([(r[4],round(r[1],3),round(r[0],2)) for r in res]); tm=seg[(0,1)]|seg[(0,2)]|seg[(0,3)]; ok=None
for u in np.arange(-.5,.31,.1):
    for w in np.arange(-1.1,.11,.1):
        for e in(-.25,0.,.25):
            q=p.copy(); q[22:25]=Ro.from_matrix(F0.T@RV(np.array([0,w,0]))@RV(np.array([0,0,u]))@F0@B).as_rotvec(); q[25]+=e; q[26]+=e*.6; _,d=ev(q); pn=np.minimum(d[tm]+.0015,0)
            c=4e6*(pn**2).mean()+60*sum(np.abs(d[m]).mean()*w_ for m,w_ in f.grp[:3])+.7*abs(u)+.5*abs(w)+.6*abs(e)
            if ok is None or c<ok[0]: ok=(c,q,(round(u,1),round(w,1),e))
p=ok[1]; v,d=ev(p)
print(' px',px,'y',F0[:,1].round(2),'score',round(k,2),'mx',round(mx,3),'thumb turn',ok[2],'deep mm',round(d.min()*1000,1),'angles',p[6:22].reshape(4,4).round(2).tolist()); print(' gap',[round(np.abs(d[m]).mean()*1000,1) for m,_ in f.grp])
pickle.dump(f.pose(p,F0),open(f'out/{g}.grip','wb'))
