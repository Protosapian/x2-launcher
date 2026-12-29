from fit import *
import sys,pickle,itertools
A={'m4':('base',-.19),'akm':('base',-.25),'m870':('pump',-.42),'fal':('base',-.30),'mosin':('base',-.30),'awm':('base',-.33)}
g=sys.argv[1]; part,z=A[g]
if len(sys.argv)>2: z=float(sys.argv[2])
pts=surf(f'out/{g}.glb',[part],(z-.035,z+.045)); q=pts[:,:2]; lo=np.percentile(q[:,1],.3); q=q[(q[:,1]>lo)&(q[:,1]<lo+.062)]; h=q[ConvexHull(q).vertices]; rx=h[:,0].max(); lx=h[:,0].min(); hi=h[:,1].max()
f=Fit('L'); sub=np.random.default_rng(1).permutation(len(f.idx))[:1500]; f.P=f.P[:,sub]; f.dom=f.dom[sub]; f.grp=[(m[sub],w) for m,w in f.grp]
seg={(a,k):f.dom==f.D.index(f.t[n+str(k)]) for a,n in enumerate(FN) for k in(1,2,3)}; hand_=~np.any(list(seg.values()),0)
SQ=-.0015; F_=np.eye(3)
def ev(p): v=f.verts(f.pose(p,F0)); return v,sdf(h,v[:,:2])
def close(p,ix,beg,end,masks,n=16,sq=SQ):
    p=p.copy(); act=np.ones(len(ix),bool); cur=np.array(beg,float); p[ix]=cur; last=cur.copy()
    for t in np.linspace(0,1,n):
        c=np.array(beg)+(np.array(end)-np.array(beg))*t; p[ix]=np.where(act,c,last); _,d=ev(p)
        for i in range(len(ix)):
            if act[i]:
                if d[masks[i]].min()<sq: act[i]=False
                else: last[i]=c[i]
        if not act.any(): break
    p[ix]=last; return p
def grasp(az,up,roll,mx):
    global F0
    y=np.array([np.cos(az)*np.cos(up),np.sin(up),-np.sin(az)*np.cos(up)]); F0=frame(y,np.array([0,0,-1.])); F0=F0@RV(np.array([0,roll,0]))
    p=np.zeros(27); p[3:6]=np.array([mx,lo-.06,z])/.05
    for k in range(4): p[6+4*k:10+4*k]=[-.1,.1,.08,[.05,.0,-.05,-.1][k]]
    p[22:27]=[-.05,.65,-.04,-.1,.0]
    a,b=lo-.06,lo+.03
    core=hand_
    for _ in range(9):
        c=(a+b)/2; p[4]=c/.05; _,d=ev(p)
        if d[core].min()<-.002: b=c
        else: a=c
    p[4]=a/.05
    I=lambda k:[6+4*q+k for q in range(4)]; M=lambda ks:[np.any([seg[(q+1,k)] for k in ks],0) for q in range(4)]
    p=close(p,I(0),[-.5]*4,[1.2]*4,M((1,2,3))); p=close(p,I(1),[.1]*4,[1.75]*4,M((2,3))); p=close(p,I(2),[.08]*4,[1.15]*4,M((3,)))
    v,d=ev(p); k=0
    for i,(m,w) in enumerate(f.grp):
        if i>=3: k+=w*np.minimum(np.abs(d[m]).mean(),.02)*60
    tips=[v[seg[(q,3)]].mean(0) for q in(1,2,3,4)]
    k+=sum(max(0,rx+.004-t[0]) for t in tips)*50+sum(max(0,lo+.022-t[1]) for t in tips)*40
    ty=np.array([t[1] for t in tips]); k+=90*np.abs(np.diff(ty)).sum()+60*max(0,ty[1]-ty[0])+45*np.maximum(0,lo+.030-ty).sum()
    ang=p[6:22].reshape(4,4)[:,:3]; k+=.25*np.abs(np.diff(ang,axis=0)).sum()+sum(.8*max(0,.35-b_) for b_ in ang[:,1])+.5*np.maximum(-.1-ang[:,0],0).sum()
    k+=300*np.maximum(-d-.003,0).mean()
    k+=1.0*abs(az-.75)+.8*abs(up-.15)+.25*abs(roll)
    return k,p,F0.copy(),(ty-lo).round(3).tolist(),(az,up,roll,mx)
best=min((grasp(*x) for x in itertools.product((.35,.6,.85),(.0,.25),(-.6,-.4,-.2,0,.2,.4),np.array([-.9,-.6,-.3,0.])*rx)),key=lambda r:r[0])
k,p,F0=best[:3]; bt=None
for rx_,ry_,rz_ in itertools.product((-.5,-.25,0,.25),(.2,.5,.8,1.1),(-.5,-.2,.1,.4)):
    q=p.copy(); q[22:27]=[rx_,ry_,rz_,-.25,-.15]; tm=[seg[(0,j)] for j in(1,2,3)]; _,d=ev(q)
    if d[tm[0]|tm[1]].min()<-.004: continue
    q=close(q,[25],[-.25],[.7],[tm[1]|tm[2]]); q=close(q,[26],[q[26]],[.8],[tm[2]]); v,d=ev(q)
    c=sum(np.minimum(np.abs(d[m]).mean(),.03)*w for m,w in f.grp[:3])*60; t=v[tm[2]].mean(0); c+=60*max(0,lo+.03-t[1])+40*max(0,t[0]-lx)+.35*np.abs([rx_+.05,ry_-.65,rz_+.04]).sum()+15*max(0,t[2]-z+.0)
    if bt is None or c<bt[0]: bt=(c,q)
p=bt[1]; v,d=ev(p)
print(g,'hull',h.min(0).round(3),h.max(0).round(3),'score',round(k,2),round(bt[0],2),'mc',(p[3:6]*.05).round(3),'tips',best[3],best[4],'y',F0[:,1].round(2),'deep',round(d.min()*1000,1)); print(p[6:22].reshape(4,4).round(2).tolist(),p[22:].round(2).tolist()); print('gap',[round(np.abs(d[m]).mean()*1000,1) for m,_ in f.grp])
pickle.dump(f.pose(p,F0),open(f'out/{g}.grip','wb'))
