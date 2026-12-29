import pickle,sys,numpy as np
k,dy,dz,dx=[float(x) for x in sys.argv[1:5]]; r=pickle.load(open('out/glock_art.pkl','rb')); c=np.array([.0005,-.02,.0705-.35*0]); g=np.array([dx,-.02+dy,.060+dz]); o={}
S0=.00983; print('S',S0*k)
for h in 'LR': o[h]={b:(R,(g+k*(r[h][1]-c)) if b=='wrist' else None) for b,R in r[h][0].items()}
pickle.dump(o,open('out/glock.grip','wb'))
