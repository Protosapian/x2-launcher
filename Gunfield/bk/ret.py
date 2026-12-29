from gl import *
from scipy.spatial.transform import Rotation as Ro
nrm=lambda v:v/np.linalg.norm(v,axis=-1,keepdims=True)
T=G('~/obj/8416c3.glb'); S=float(__import__('os').environ.get('HS','.0070'))
TB={k:v for k,v in T.rest().items()}; TG=T.glob(np.array([0.]))
tn=lambda p:[i for n,i in T.name.items() if n.startswith(p)][0]
FN=['thumb','point','middle','ring','pink']
def bone(side):
    q={'arm':tn(f'{side}_arm'),'elbow':tn(f'{side}_elbow'),'wrist':tn(f'{side}_wrist'),'palm':tn(f'{side}_palm')}
    for f in FN:
        for k in range(1,5): q[f+str(k)]=tn(f'{side}_{f}{k}')
    return q
TT={s:bone(s) for s in 'LR'}
def childdir(B,Gt,j,c):
    return B[j][:3,:3]@np.linalg.inv(Gt[j][0,:3,:3])@(Gt[c][0,:3,3]-Gt[j][0,:3,3])
def frame(y,lat):
    y=nrm(y); x=nrm(lat-(lat*y).sum(-1,keepdims=True)*y); return np.stack([x,y,np.cross(x,y)],-1)
def canon(B,Gt,m):
    "bone-local canonical frames"
    P=lambda k:B[m[k]][:3,3]; lat=nrm(P('point1')-P('pink1')); C={}
    mcp=np.mean([P(k+'1') for k in FN[1:]],0)
    C['wrist']=frame(mcp-P('wrist'),lat)
    nor=np.cross(lat,nrm(mcp-P('wrist')))
    for f in FN:
        for k in (1,2,3):
            if f+str(k) not in m: continue
            j=m[f+str(k)]; c=m.get(f+str(k+1))
            y=(P(f+str(k+1))-P(f+str(k))) if k<3 and f+str(k+1) in m else (childdir(B,Gt,j,c) if c is not None else P(f+str(k))-P(f+str(k-1)))
            C[f+str(k)]=frame(y,nor if f=='thumb' else lat)
    C['elbow']=frame(P('wrist')-P('elbow'),lat); C['arm']=frame(P('elbow')-P('arm'),lat)
    inv={k:np.linalg.inv(B[m[k]][:3,:3]/np.linalg.norm(B[m[k]][:3,:3],axis=0))@v for k,v in C.items()}
    return inv,mcp
CT_={s:canon(TB,TG,TT[s])[0] for s in 'LR'}
def rot(M): return M[...,:3,:3]/np.linalg.norm(M[...,:3,:3],axis=-2,keepdims=True)
order=[i for i in T.order if i in TB]; root=T.name['_rootJoint']
LOC={i:np.linalg.inv(TB[T.par[i]])@TB[i] if T.par[i] in TB else TB[i] for i in order if '4_' not in T.N[i]['name'] or True}
for s in 'LR':
    for f in FN: j=TT[s][f+'4']; p=T.par[j]; LOC[j]=np.linalg.inv(TG[p][0])@TG[j][0]
def retarget(src,m,Gs,rootW,push=.004,shift=None,grip=None,ref=None):
    n=len(next(iter(Gs.values()))); Wi=np.linalg.inv(rootW); out={}; G0=src.glob(np.array([0.]),0); Bs=src.rest()
    for s_ in 'LR':
        w_=m[s_]['wrist']
        for k_,j_ in m[s_].items():
            if j_ in Bs and np.abs(Bs[j_][:3,3]).sum()<1e-6 or j_ not in Bs: Bs[j_]=Bs[w_]@np.linalg.inv(G0[w_][0])@G0[j_][0]
    glo={}
    for s in 'LR':
        cs,_=canon(Bs,G0,m[s]); t=TT[s]; X={k:Wi@Gs[v] for k,v in m[s].items()}
        R={k:rot(X[k])@cs[k]@np.linalg.inv(CT_[s][k]) for k in CT_[s] if k not in('arm','elbow')}
        # hand
        off={f:(np.linalg.inv(TB[t['wrist']])@TB[t[f+'1']])[:3,3]*S for f in FN[1:]}
        mc=np.mean([X[f+'1'][:,:3,3] for f in FN[1:]],0); tc=np.mean(list(off.values()),0)
        fr=rot(X['wrist'])@cs['wrist']
        wp=mc-(R['wrist']@tc)+fr[:,:,2]*(push if s=='R' else push)*(1 if s=='L' else -1)*0
        if shift is not None: wp=wp+np.einsum('nij,j->ni',fr,shift[s])
        if grip is not None and s in grip:
            r_=np.linalg.inv(ref); H=r_@X['wrist']; d_=np.linalg.norm(H[:,:3,3]-grip[s]['H0'][:3,3],axis=1); w_=np.clip((.11-d_)/.075,0,1); w_=w_*w_*(3-2*w_); w_=w_[:,None]
            sl=lambda A,B_:(lambda q0,q1:Ro.from_quat((lambda s_:(q0*(1-w_)+q1*s_*w_)/np.linalg.norm(q0*(1-w_)+q1*s_*w_,axis=1,keepdims=True))(np.sign((q0*q1).sum(1,keepdims=True)+1e-9))).as_matrix())(Ro.from_matrix(A).as_quat(),Ro.from_matrix(B_).as_quat())
            rr=rot(ref); gp=grip[s]['pose']
            for k in R: R[k]=sl(R[k],rr@gp[k][0])
            wp=wp*(1-w_)+(np.einsum('nij,j->ni',rr,gp['wrist'][1])+ref[:,:3,3])*w_
            fr=R['wrist']@CT_[s]['wrist']
        glo[t['wrist']]=(R['wrist'],wp)
        # arm ik
        sh=X['arm'][:,:3,3].copy(); el=X['elbow'][:,:3,3]; a=np.linalg.norm(TB[t['elbow']][:3,3]-TB[t['arm']][:3,3])*S; b=np.linalg.norm(TB[t['wrist']][:3,3]-TB[t['elbow']][:3,3])*S
        d=wp-sh; L=np.linalg.norm(d,axis=1,keepdims=True); mx=(a+b)*.985; sh=np.where(L>mx,wp-d/L*mx,sh); d=wp-sh; L=np.linalg.norm(d,axis=1,keepdims=True); u=d/L
        pol=el-sh; pol=nrm(pol-(pol*u).sum(1,keepdims=True)*u); x=(a*a-b*b+L*L)/(2*L); h=np.sqrt(np.maximum(a*a-x*x,1e-8)); E=sh+u*x+pol*h
        lat=fr[:,:,0]
        glo[t['elbow']]=(frame(wp-E,lat)@np.linalg.inv(CT_[s]['elbow']),E)
        nl=np.cross(nrm(wp-E),nrm(E-sh)); nl=frame(wp-E,lat)[:,:,0]
        glo[t['arm']]=(frame(E-sh,nl)@np.linalg.inv(CT_[s]['arm']),sh)
        for f in FN:
            for k in (1,2,3):
                if f+str(k) in R: glo[t[f+str(k)]]=(R[f+str(k)],None)
    # locals
    M={}
    for j in order:
        p=T.par[j]; L=np.repeat(LOC[j][None],n,0); L=L.copy(); L[:,:3,3]*=S if p in TB else 0
        if p not in TB: L=np.repeat(np.eye(4)[None],n,0)
        g=(M[p]@L) if p in TB else L
        if j in glo:
            g=g.copy(); g[:,:3,:3]=glo[j][0]
            if glo[j][1] is not None: g[:,:3,3]=glo[j][1]
        M[j]=g
    for j in order:
        p=T.par[j]; l=np.linalg.inv(M[p])@M[j] if p in TB else M[j]
        out[T.N[j]['name']]=(l[:,:3,3],Ro.from_matrix(l[:,:3,:3]).as_quat())
    return out
def mix(s): 
    d={}
    for S_,L in (('L','Left'),('R','Right')):
        f=lambda k:[i for n,i in s.name.items() if n.startswith('mixamorig2:'+L+k) and '_end' not in n and '.001' not in n]
        q={'arm':f('Arm_')[0],'elbow':f('ForeArm_')[0],'wrist':f('Hand_')[0]}
        for a,b in zip(FN,['Thumb','Index','Middle','Ring','Pinky']):
            for k in (1,2,3): q[a+str(k)]=f(f'Hand{b}{k}_')[0]
        d[S_]=q
    return d
def fnm(s,p): return [i for n,i in s.name.items() if n.startswith(p) and '_end' not in n][0]
def ccr(s):
    d={}
    for S_ in 'LR':
        o={'arm':fnm(s,f'UpArm_{S_}'),'elbow':fnm(s,f'Forearm_{S_}'),'wrist':fnm(s,f'Hand_{S_}')}
        for f,(a,e) in dict(point=(5,7),middle=(9,11),ring=(13,15),pink=(17,19),thumb=(20,22)).items():
            for k in range(3): o[f+str(k+1)]=fnm(s,f'Bone_{S_}.{a+k:03d}')
            o[f+'4']=[i for n,i in s.name.items() if n.startswith(f'Bone_{S_}.{e:03d}_end')][0]
        d[S_]=o
    return d
def djr(s):
    d={}
    for S_ in 'LR':
        o={'arm':fnm(s,f'{S_}_arm'),'elbow':fnm(s,f'{S_}_elbow'),'wrist':fnm(s,f'{S_}_wrist')}
        for f in FN:
            for k in (1,2,3): o[f+str(k)]=fnm(s,f'{S_}_{f}{k}')
            o[f+'4']=[c for c in s.N[o[f+'3']].get('children',[])][0]
        d[S_]=o
    return d
