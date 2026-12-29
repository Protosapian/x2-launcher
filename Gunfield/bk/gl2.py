from isl import *
a=verts(G('~/obj/374ba7.glb')); print([(p[0],p[2].min(0).round(2),p[2].max(0).round(2)) for p in a][:3])
n,m,v,f=[p for p in a if 'Pistol' in p[0]][0]; l=isl(v,f)
S=[(str(k),'',v[f[l==k].ravel()],np.arange((l==k).sum()*3).reshape(-1,3)) for k in range(l.max()+1)]
for s in S: print(s[0],len(s[3]),s[2].min(0).round(2),s[2].max(0).round(2))
for ax,nm in (((0,1,1),'x'),((2,1,1),'z')): side(S,ax,f'g{nm}.png',H=1300)
