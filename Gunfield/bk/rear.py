from hull import *
import pickle,sys,matplotlib; matplotlib.use('Agg'); import matplotlib.pyplot as plt
g=surf('out/glock.glb',None,None,9000); n=len(sys.argv)-1; fig,ax=plt.subplots(2,n,figsize=(4.5*n,9))
for i,p in enumerate(sys.argv[1:]):
    o=pickle.load(open(p,'rb')); r,_=skin(o['R'],'R'); l,_=skin(o['L'],'L')
    P=np.r_[g,r,l]; c=np.r_[np.tile([.1,.1,.1],(len(g),1)),np.tile([.85,.45,.2],(len(r),1)),np.tile([.2,.5,.85],(len(l),1))]; s=np.r_[np.full(len(g),2),np.full(len(r)+len(l),22)]
    for q,(a,k) in enumerate(((0,2),(2,0))):
        d=np.argsort(P[:,k]*(1 if q==0 else -1)); X=ax[q,i]; X.scatter(P[d,a],P[d,1],s=s[d],c=c[d]*(.55+.45*(np.argsort(np.argsort(P[:,k]))[d]/len(P)))[:,None]); X.set_aspect('equal'); X.set_xlim((-.1,.1) if q==0 else (-.12,.16)); X.set_ylim(-.15,.06); X.set_title(p.split('/')[-1]+(' rear' if q==0 else ' left'))
plt.tight_layout(); plt.savefig('/root/pv/rear.jpg',dpi=55)
