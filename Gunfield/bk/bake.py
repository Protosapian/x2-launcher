from ret import *
import sys
from grip import solve,surf
import os,pickle
def K(xc,zc): return np.array([[-1,0,0,xc],[0,1,0,0],[0,0,-1,zc],[0,0,0,1.]])
C={
'm4':dict(f='9c0503',rig='mix',base='ARMA_',K=K(-.2356,.553),idle=2.0,parts=dict(mag='CARGADOR',trigger='GATILLO',charge='PALANCAARGA',bolt='CAMARA'),
  clips=dict(idle=(1.95,2.3),draw=(.2,1.6),charge=(.3,1.6),check=(2.45,7.7),reload=(8.45,14.2),reload_empty=(14.95,21.3))),
'akm':dict(f='a0e1e5',rig='mix',base='ARMA_',K=K(0,-.045),idle=1.0,parts=dict(mag='CARGADOR',trigger='GATILLO',bolt='CAMARA'),
  clips=dict(idle=(.8,1.2),draw=(.1,.8),charge=(17.85,20.45),check=(1.4,5.7),reload=(6.65,12.3),reload_empty=(14.45,20.45))),
}
C['glock']=dict(f='0d7a34',rig='ccr',base='PBody',K=K(0,.028),idle=.1,parts=dict(mag='Pmag',trigger='Trigger',slide='Rif'),
  clips=dict(idle=(0,1.9,0),reload=(0,1.31,3),reload_empty=(0,1.64,4)))
k=K(0,5.6); k=np.diag([.01,.01,.01,1])@k
C['m870']=dict(f='e68ef6',rig='ccr',base='Body_',K=k,idle=.1,parts=dict(trigger='Trig',pump='Slide_',shell='12ge_low'),
  clips=dict(idle=(0,2.4,0),pump=(.28,.98,2),reload_start=(0,1.75,3),reload_loop=(1.75,2.95,3),reload_end=(5.45,6.6,3)))
import dj
def J(w,**c): C[w]=dict(f=dj.D[w]['f'],rig='dj',base='base',K=dj.Kof(w)[2],idle=0.,parts={v:[k for k in dj.D[w]['m'] if dj.D[w]['m'][k]==v][0] for v in set(dj.D[w]['m'].values())-{'base'}},clips=dict(idle=(0,0.04),**c))
J('fal',draw=(7.7,8.3),charge=(5.5,6.55),reload=(2.95,4.95),reload_empty=(.25,2.85))
J('awm',draw=(5.6,6.5),bolt=(.3,2.),reload=(2.,3.9))
J('cz550',draw=(4.7,5.3),bolt=(.35,1.7),reload=(1.65,3.1))
J('ump',draw=(7.2,7.85),charge=(1.6,2.7),reload=(2.7,4.3),reload_empty=(.2,2.7))
C['m1911']=dict(C['glock'],parts=dict(mag='Pmag',trigger='Trigger',slide='Rif'))
FPS=30
GR={'fal':dict(on='gun'),'awm':dict(on='gun'),'m4':dict(z=-.19,y=.030,on='gun',only=['base'],zr=(-.33,-.06)),'akm':dict(z=-.245,y=-.012,on='gun',only=['base'],zr=(-.36,-.08)),'m870':dict(z=-.42,y=.005,on='pump',only=['pump'],zr=(-.55,-.28))}
DIR=dict(y=(.80,.22,-.55),mx=.010,my=-.013,thumb=(-.40,.80,-.45))
for w in [a for a in sys.argv[1:] if a!='mosin']:
    c=C[w]; s=G(f"~/obj/{c['f']}.glb"); B=s.rest(); m=dict(mix=mix,ccr=ccr,dj=djr)[c['rig']](s); b=fnm(s,c['base']); Bi=Bi_=np.linalg.inv
    for j_ in [fnm(s,k) for k in ([] if c['rig']=='dj' else c['parts'].values())]:
        if np.abs(B[j_][:3,3]).sum()<1e-6 and c['rig']=='ccr' and '12ge' not in s.N[j_]['name']:
            q=s.glob(np.array([0.]),0); B[j_]=B[b]@Bi_(q[b][0])@q[j_][0]
    if c['rig']=='dj':
        q=s.glob(np.array([0.]),0)
        for k in ['base',*c['parts'].values()]: j_=[i for n,i in s.name.items() if n==k][0]; B[j_]=q[j_][0]
        b=[i for n,i in s.name.items() if n=='base'][0]
    G0=s.glob(np.array([c['idle']]),0); Ki=Bi(c['K']); rootW=G0[b][0]@Bi(B[b])@Ki
    data={}
    gr=None
    if w in GR:
        q=GR[w]; pf=f'out/{w}.grip'
        if not os.path.exists(pf):
            from fit import fit
            pickle.dump(fit(f'out/{w}.glb',q['only'],q['z'],None,DIR['y']),open(pf,'wb'))
        pose=pickle.load(open(pf,'rb'))
        X0=Bi(rootW)@G0[m['L']['wrist']][0]; gr=dict(L=dict(pose=pose,H0=X0))
    if w in('glock','m1911'):
        q=pickle.load(open('out/glock.grip','rb')); gr={h:dict(pose=q[h],H0=Bi(rootW)@G0[m[h]['wrist']][0]) for h in 'LR'}
    for n,cl in c['clips'].items():
        a,z=cl[:2]; ai=cl[2] if len(cl)>2 else 0
        ts=np.arange(a,z+1e-6,1/FPS); Gs=s.glob(ts,ai); W=Gs[b]@Bi(B[b]); g=Bi(rootW)@W@Ki
        tr={'gun':g}
        for p,k in c['parts'].items(): j=s.name[k] if c['rig']=='dj' else fnm(s,k); tr[p]=c['K']@Bi(W)@(Gs[j]@Bi(B[j]))@Ki
        arms=retarget(s,m,Gs,rootW,shift=c.get('shift'),grip=gr,ref=None if gr is None else (g if w not in GR or GR[w]['on']=='gun' else g@tr['pump']))
        o={'len':len(ts),'nodes':{},'bones':{}}
        for k,M in tr.items():
            R=rot(M); o['nodes'][k]=np.concatenate([M[:,:3,3],Ro.from_matrix(R).as_quat()],1).round(5).tolist()
        for k,(p,q) in arms.items(): o['bones'][k]=np.concatenate([p,q],1).round(5).tolist()
        data[n]=o
        print(w,n,len(ts),{k:np.abs(v[:,:3,3]-v[0,:3,3]).max(0).round(3).tolist() for k,v in tr.items()})
    json.dump({'fps':FPS,'clips':data},open(f'out/{w}.json','w'))
