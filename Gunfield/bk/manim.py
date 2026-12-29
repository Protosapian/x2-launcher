from gl import *
from scipy.spatial.transform import Rotation as Ro
import json,sys,os,glob
rot=lambda M:M[...,:3,:3]/np.linalg.norm(M[...,:3,:3],axis=-2,keepdims=True)
T=G('~/ppl/o/fsb.glb'); TB=T.rest(); tn={T.N[i]['name']:i for i in TB}
U1=glob.glob(os.path.expanduser('~/an/u2/*/Godot/*.glb'))[0]; U2=glob.glob(os.path.expanduser('~/an/u1/*/Unreal-Godot/UAL2*.glb'))[0]
def m1():
    m=dict(Hips='DEF-hips',Spine='DEF-spine.001',Spine1='DEF-spine.002',Spine2='DEF-spine.003',Neck='DEF-neck',Head='DEF-head')
    for a,b in(('Left','L'),('Right','R')):
        for k,v in dict(Shoulder='shoulder',Arm='upper_arm',ForeArm='forearm',Hand='hand',UpLeg='thigh',Leg='shin',Foot='foot',ToeBase='toe').items(): m[a+k]=f'DEF-{v}.{b}'
        for k,v in dict(Thumb='thumb',Index='f_index',Middle='f_middle',Ring='f_ring',Pinky='f_pinky').items():
            for i in(1,2,3): m[f'{a}Hand{k}{i}']=f'DEF-{v}.0{i}.{b}'
    return m
def m2():
    m=dict(Hips='pelvis',Spine='spine_01',Spine1='spine_02',Spine2='spine_03',Neck='neck_01',Head='Head')
    for a,b in(('Left','l'),('Right','r')):
        for k,v in dict(Shoulder='clavicle',Arm='upperarm',ForeArm='lowerarm',Hand='hand',UpLeg='thigh',Leg='calf',Foot='foot',ToeBase='ball').items(): m[a+k]=f'{v}_{b}'
        for k in('Thumb','Index','Middle','Ring','Pinky'):
            for i in(1,2,3): m[f'{a}Hand{k}{i}']=f'{k.lower()}_0{i}_{b}'
    return m
order=[i for i in T.order if i in TB]; nm={i:T.N[i]['name'] for i in order}
CH=dict(Hips='Spine',Spine='Spine1',Spine1='Spine2',Spine2='Neck',Neck='Head')
for a in('Left','Right'):
    CH.update({a+'Shoulder':a+'Arm',a+'Arm':a+'ForeArm',a+'ForeArm':a+'Hand',a+'Hand':a+'HandMiddle1',a+'UpLeg':a+'Leg',a+'Leg':a+'Foot',a+'Foot':a+'ToeBase'})
    for k in('Thumb','Index','Middle','Ring','Pinky'): CH.update({f'{a}Hand{k}1':f'{a}Hand{k}2',f'{a}Hand{k}2':f'{a}Hand{k}3'})
def mr(a,b):
    a=a/np.linalg.norm(a);b=b/np.linalg.norm(b); c=np.cross(a,b); s=np.linalg.norm(c)
    return np.eye(3) if s<1e-8 else Ro.from_rotvec(c/s*np.arctan2(s,a@b)).as_matrix()
p=lambda k:TB[tn[k]][:3,3]
OUT={}
def emit(name,R,hip,loop):
    n=len(hip); o={}
    for i in order:
        k=nm[i]
        if k not in R: continue
        j=T.par[i]
        while j in TB and nm[j] not in R: j=T.par[j]
        P=R[nm[j]] if j in TB else np.repeat(rot(TB[T.par[i]])[None],n,0) if T.par[i] in TB else np.repeat(np.eye(3)[None],n,0)
        q=Ro.from_matrix(np.swapaxes(P,1,2)@R[k]).as_quat()
        for t in range(1,n):
            if q[t]@q[t-1]<0: q[t]*=-1
        o[k]=q.round(5).tolist()
    rj=T.par[tn['Hips']]; Mi=np.linalg.inv(TB[rj]) if rj in TB else np.eye(4)
    h=(np.c_[hip,np.ones(n)]@Mi.T)[:,:3]
    OUT[name]=dict(n=n,loop=loop,rot=o,hip=h.round(5).tolist())
def conv(S,m,clips):
    B=S.rest(); mm={k:S.name[v] if v in S.name else [i for i,q in enumerate(S.N) if q['name']==v][0] for k,v in m.items()}
    leg=lambda P,f:sum(np.linalg.norm(P(a)-P(b)) for a,b in(('LeftUpLeg','LeftLeg'),('LeftLeg','LeftFoot')))
    ps=lambda k:B[mm[k]][:3,3]; r=leg(p,0)/leg(ps,0); print('ratio',round(r,3),'src left x',ps('LeftUpLeg').round(3),'toe',(ps('LeftToeBase')-ps('LeftFoot')).round(3),'hips',ps('Hips').round(3),'tgt',p('Hips').round(3))
    Q={}
    for k in mm:
        if k in CH: d0=p(CH[k])-p(k); d1=ps(CH[k])-ps(k); Q[k]=mr(d0,d1) if k not in('Hips','LeftFoot','RightFoot') else np.eye(3)
        elif k in('Head','LeftToeBase','RightToeBase'): Q[k]=np.eye(3)
        else: Q[k]=Q[k[:-1]+'2']
    nA={a.get('name'):i for i,a in enumerate(S.j['animations'])}
    for c,out,loop in clips:
        a=S.j['animations'][nA[c]]; T1=max(S.j['accessors'][q['input']]['max'][0] for q in a['samplers']); ts=np.arange(0,T1+1e-4,1/30)
        Gs=S.glob(ts,nA[c]); R={k:rot(Gs[i])@rot(B[i]).T@Q[k]@rot(TB[tn[k]]) for k,i in mm.items()}
        hip=(Gs[mm['Hips']][:,:3,3]-ps('Hips'))*r+p('Hips'); emit(out,R,hip,loop); print(out,len(ts),'hip y',hip[:,1].min().round(3),hip[:,1].max().round(3))
    return Q
Q=conv(G(U1),m1(),[('Idle_Loop','idle',1),('Walk_Loop','walk',1),('Jog_Fwd_Loop','jog',1),('Sprint_Loop','sprint',1),('Crouch_Idle_Loop','crouch',1),('Crouch_Fwd_Loop','crouch_walk',1),('Hit_Chest','hit_chest',0),('Hit_Head','hit_head',0),('Death01','death',0),('Jump_Loop','fall',1),('Idle_Talking_Loop','talk',1)])
conv(G(U2),m2(),[('Hit_Knockback','knock',0),('Zombie_Walk_Fwd_Loop','stagger',1),('Zombie_Idle_Loop','hurt_idle',1),('Idle_No_Loop','idle2',1),('LayToIdle','getup',0)])
def E(ax,deg): return Ro.from_euler(ax,deg,degrees=True).as_matrix()
def prone(name,amp,n):
    i0={k:Ro.from_quat(v[0]).as_matrix() for k,v in OUT['idle']['rot'].items()}; R={k:[] for k in i0}; hip=[]
    for t in range(n):
        ph=2*np.pi*t/max(n-1,1); W={}
        for i in order:
            k=nm[i]
            if k not in i0: continue
            W[k]=(rot(TB[i]))
        F=E('x',90); up=lambda d:E('x',-d)
        for k in W:
            X=F
            if k in('Spine','Spine1','Spine2'): X=up({'Spine':8,'Spine1':18,'Spine2':28}[k])@F
            elif k in('Neck','Head'): X=up(58 if k=='Neck' else 78)@F
            elif 'Shoulder' in k or 'Arm' in k or 'Hand' in k: X=up(28)@F@E('x',-70 if 'Shoulder' not in k else 0)
            for a,sg,o in(('Left',1,0),('Right',-1,np.pi)):
                if k.startswith(a) and any(q in k for q in('UpLeg','Leg','Foot','Toe')):
                    s=max(0,np.sin(ph+o))*amp; yw=E('y',sg*(12+42*s)); X=yw@F
                    if k==a+'Leg' or 'Foot' in k or 'Toe' in k: X=E('y',sg*(12-38*s))@F
                    if 'Foot' in k or 'Toe' in k: X=X@E('y',sg*20)@E('x',62)
            R[k].append(X@W[k])
        hip.append([np.sin(ph)*.02*amp,.15,-.02])
    emit(name,{k:np.array(v) for k,v in R.items()},np.array(hip),1)
prone('prone',0,2); prone('crawl',1,41)
json.dump(OUT,open(os.path.expanduser('~/ppl/o/anim.json'),'w'))
