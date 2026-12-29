import pickle,sys
from scipy.spatial.transform import Rotation as Ro,Slerp
a,b=[pickle.load(open(p,'rb')) for p in sys.argv[1:3]]; w=float(sys.argv[3]); o={}
sl=lambda A,B:Slerp([0,1],Ro.from_matrix([A,B]))(w).as_matrix()
R={k:(sl(a['R'][k][0],b['R'][k][0]),None if v[1] is None else v[1]*(1-w)+b['R'][k][1]*w) for k,v in a['R'].items()}
W=R['wrist'][0]@a['R']['wrist'][0].T
for k in R:
    if k.startswith('thumb'): R[k]=(W@a['R'][k][0],None)
pickle.dump(dict(L=a['L'],R=R),open(sys.argv[4],'wb'))
