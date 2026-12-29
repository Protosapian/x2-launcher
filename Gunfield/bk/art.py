import sys,pickle; from fit import *
import dj
from ret import *
def art(w):
    s,g,K=dj.Kof(w); m=djr(s); B=s.rest(); G0=s.glob(np.array([0.]),0); b=s.name['base']; Ki=np.linalg.inv(K); W=G0[b]; rootW=W[0]@np.linalg.inv(W[0])@Ki
    Wi=np.linalg.inv(rootW); w_=m['L']['wrist']; Bs=B
    for k_,j_ in m['L'].items():
        if j_ not in Bs or np.abs(Bs[j_][:3,3]).sum()<1e-6: Bs[j_]=Bs[w_]@np.linalg.inv(G0[w_][0])@G0[j_][0]
    cs,_=canon(Bs,G0,m['L']); t=TT['L']; X={k:Wi@G0[v][0] for k,v in m['L'].items()}
    R={k:rot(X[k])@cs[k]@np.linalg.inv(CT_['L'][k]) for k in CT_['L'] if k not in('arm','elbow')}
    tc=np.mean([(np.linalg.inv(TB[t['wrist']])@TB[t[f+'1']])[:3,3]*S for f in FN[1:]],0); mc=np.mean([X[f+'1'][:3,3] for f in FN[1:]],0)
    o={k:(R[k],None) for k in R}; o['wrist']=(R['wrist'],mc-R['wrist']@tc)
    return o,mc,X
if __name__=='__main__':
    for w in('fal','awm','cz550'):
        o,mc,X=art(w); F=o['wrist'][0]@CT_['L']['wrist']; print(w,'mc',mc.round(3),'finger dir',F[:,1].round(2),'lat',F[:,0].round(2),'palm',(-F[:,2]).round(2))
        fa=X['wrist'][:3,3]-X['elbow'][:3,3]; print('  forearm',nrm(fa).round(2),'thumb dir',[(o['thumb%d'%k][0]@CT_['L']['thumb%d'%k])[:,1].round(2).tolist() for k in(1,2,3)])
        for f in FN[1:]: print('  ',f,[ (o[f+str(k)][0]@CT_['L'][f+str(k)])[:,1].round(2).tolist() for k in(1,2,3)])
    for g in('m4','akm','fal'):
        for q in('old','v04'):
            try: o=pickle.load(open(f'out/{q}/{g}.grip','rb'))
            except: continue
            F=o['wrist'][0]@CT_['L']['wrist']; print(g,q,F[:,1].round(2),'palm',(-F[:,2]).round(2),'thumb',(o['thumb3'][0]@CT_['L']['thumb3'])[:,1].round(2))
