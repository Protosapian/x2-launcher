from ret import *
import dj
FPS=30; s=G('~/obj/d6b5bc.glb'); K=dj.Kof('cz550')[2]; Ki=np.linalg.inv(K); m=djr(s)
b,bo,tg=[s.name[k] for k in('base','bolt','trigger')]; G0=s.glob(np.array([0.]),0); rootW=G0[b][0]@np.linalg.inv(G0[b][0])@Ki
B0=G0[b][0]; Bo=G0[bo][0]
sm=lambda x:(lambda x:x*x*(3-2*x))(np.clip(x,0,1))
CB=np.array([.052,-.042,-.108]); MB=np.array([.058,-.005,-.167]); AX=np.array([0,-.0092,0]); LIFT=np.radians(72); PULL=.098
def go(ts,off=None):
    Gs=s.glob(ts,0); W=Gs[b]@np.linalg.inv(B0); g=K@W@Ki; n=len(ts)
    cz=K@np.linalg.inv(W)@(Gs[bo]@np.linalg.inv(Bo))@Ki; R=rot(cz)
    th=np.arctan2(R[:,1,0],R[:,0,0]); zz=(cz[:,:3,:3]@CB+cz[:,:3,3])[:,2]-CB[2]
    a=np.clip(th/TM,0,1); z=np.clip(zz/ZM,0,1)
    M=np.repeat(np.eye(4)[None],n,0); c,si=np.cos(a*LIFT),np.sin(a*LIFT); M[:,0,0]=c; M[:,0,1]=-si; M[:,1,0]=si; M[:,1,1]=c; M[:,:3,3]=AX-(M[:,:3,:3]@AX); M[:,2,3]+=z*PULL
    ball=M[:,:3,:3]@MB+M[:,:3,3]; cb=cz[:,:3,:3]@CB+cz[:,:3,3]
    w=(np.linalg.inv(W)@Gs[m['R']['wrist']])[:,:3,3]; wt=sm(np.linalg.norm((w-w0)*np.abs(K[1,1]),axis=1)/.05)[:,None]
    d=(ball-cb)*wt
    if off is not None: d=d+off
    X={}
    for i in Gs: X[i]=Gs[i]
    dw=np.einsum('nij,nj->ni',(W@Ki)[:,:3,:3],d)
    for i in set(m['R'].values()): X[i]=X[i].copy(); X[i][:,:3,3]+=dw
    arms=retarget(s,m,X,rootW,grip=dict(L=dict(pose=GP,H0=np.linalg.inv(rootW)@G0[m['L']['wrist']][0])) if 'L' in m else None,ref=g); tr={'gun':g,'bolt':M,'trigger':K@np.linalg.inv(W)@Gs[tg]@np.linalg.inv(G0[tg][0])@Ki}
    P=np.repeat(np.eye(4)[None],n,0); P[:,:3,3]=ball+np.array([-.012,.012,-.02])+(0 if off is None else off); tr['round']=P
    o={'len':n,'nodes':{},'bones':{}}
    for k,M_ in tr.items(): o['nodes'][k]=np.concatenate([M_[:,:3,3],Ro.from_matrix(rot(M_)).as_quat()],1).round(5).tolist()
    for k,(p,q) in arms.items(): o['bones'][k]=np.concatenate([p,q],1).round(5).tolist()
    return o
w0=(np.linalg.inv(np.eye(4))@G0[m['R']['wrist']])[0,:3,3]
ts=np.arange(.35,1.7,1/FPS); Gs=s.glob(ts,0); W=Gs[b]@np.linalg.inv(B0); cz=K@np.linalg.inv(W)@(Gs[bo]@np.linalg.inv(Bo))@Ki; R=rot(cz); th=np.arctan2(R[:,1,0],R[:,0,0]); zz=(cz[:,:3,:3]@CB+cz[:,:3,3])[:,2]-CB[2]
TM=th[np.abs(th).argmax()]; ZM=zz.max(); print('lift',np.degrees(TM),'pull',ZM); print(np.c_[ts,np.degrees(th),zz].round(3)[8:28].tolist())
OPEN=float(__import__('sys').argv[1]) if len(__import__('sys').argv)>1 else 1.0
def path(keys,t):
    k=np.array(keys,float); from scipy.interpolate import PchipInterpolator as Pc
    return Pc(k[:,0],k[:,1:],axis=0)(t)
HOVER=[-.02,.055,-.20]; PRESS=[-.03,.012,-.20]; POUCH=[.02,-.24,.03]
import pickle; GP=pickle.load(open('out/mosin.grip','rb'))
C={}
C['idle']=go(np.array([0.,1/30])); C['draw']=go(np.arange(4.7,5.3,1/FPS)); C['bolt']=go(np.arange(.35,1.7,1/FPS))
C['reload_start']=go(np.arange(.35,OPEN+.001,1/FPS))
t=np.arange(0,1.001,1/FPS); C['reload_loop']=go(np.full(len(t),OPEN),path([[0,0,0,0],[.28,*POUCH],[.36,*POUCH],[.62,*HOVER],[.74,*PRESS],[.82,*PRESS],[1.,0,0,0]],t))
C['reload_end']=go(np.arange(OPEN,1.7,1/FPS))
json.dump({'fps':FPS,'clips':C},open('out/mosin.json','w'))
