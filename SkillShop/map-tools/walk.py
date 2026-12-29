import numpy as np
from numba import njit
A=np.load('../out/final27.npz')['A']; ids=A>>4
soft=np.isin(ids,[0,31,37,38,32,78,171,50,66,59,141,142,30,83,111,106,64,8,9])
fence=np.isin(ids,[85,188,191,113,139])
@njit
def go(soft,fence,sx,sy,sz):
    W,H,D=soft.shape; seen=np.zeros((W,H,D),np.bool_); st=[(sx,sy,sz)]; seen[sx,sy,sz]=True
    while st:
        x,y,z=st.pop()
        for dx,dz in ((1,0),(-1,0),(0,1),(0,-1)):
            a,c=x+dx,z+dz
            if a<0 or c<0 or a>=W or c>=D: continue
            for ny in (y+1,y,y-1,y-2,y-3):
                if ny<1 or ny>H-3: continue
                if ny>y and not soft[x,y+2,z]: continue
                if soft[a,ny,c] and soft[a,ny+1,c] and not soft[a,ny-1,c] and not fence[a,ny-1,c] and (ny>=y or soft[a,y+1,c] and soft[a,y,c]):
                    if not seen[a,ny,c]: seen[a,ny,c]=True; st.append((a,ny,c))
    return seen
lines=[l.split() for l in open('/root/skillshop/src/main/resources/assets/skillshop/spawns.txt')]
h=[l for l in lines if l[0]=='WARP_HUB'][0]
S=go(soft,fence,int(h[1])+512,int(h[2]),int(h[3])+512)
print(S.sum())
from collections import defaultdict
r=defaultdict(list); kept=[]
for n,x,y,z in lines:
    x,y,z=int(x)+512,int(y),int(z)+512
    r[n].append(bool(S[x-2:x+3,y-1:y+3,z-2:z+3].any()))
    if r[n][-1] or n.startswith(('WARP_','BOSS_','NPC_')): kept.append(f'{n} {x-512} {y} {z-512}')
for n,v in r.items(): print(n,sum(v),'/',len(v))

open('/root/skillshop/src/main/resources/assets/skillshop/spawns.txt','w').write('\n'.join(kept)); print('dropped',len(lines)-len(kept),'unreachable monster spots')
