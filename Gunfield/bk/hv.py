from hull import *
import pickle,sys,matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
P='out/glock.glb'; g=surf(P,None,None,9000); o=pickle.load(open(sys.argv[1] if len(sys.argv)>1 else 'out/glock.grip','rb')); fig,ax=plt.subplots(2,3,figsize=(15,10))
cols=dict(zip(FN,['red','orange','gold','green','blue']))
for r,h in enumerate('RL'):
    v,_=skin(o[h],h); t,D,ok=hand(h); jj=J[ok][np.arange(ok.sum()),W[ok].argmax(1)]; nm={t[f+str(k)]:cols[f] for f in FN for k in(1,2,3)}; c=[nm.get(i,'grey') for i in jj]
    for q,(a,b,s,ti) in enumerate(((2,1,1,'from left'),(2,1,-1,'from right'),(0,2,1,'top'))):
        d=v[:,0]*(-1 if q==0 else 1) if q<2 else v[:,1]; i=np.argsort(d); X=ax[r,q]
        X.scatter(g[:,a]*s,g[:,b],s=.3,c='k',alpha=.25); X.scatter(v[i,a]*s,v[i,b],s=5,c=np.array(c)[i]); X.set_aspect('equal'); X.set_title(h+' '+ti)
        if q==2: X.invert_yaxis()
plt.tight_layout(); plt.savefig(sys.argv[2] if len(sys.argv)>2 else '/root/pv/hv.jpg',dpi=60)
