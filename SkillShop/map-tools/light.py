import numpy as np
from numba import njit, prange
CLEAR=[0,6,10,11,20,26,27,28,31,32,37,38,39,40,50,51,52,54,55,59,63,64,65,66,68,69,70,71,72,75,76,77,78,81,83,85,90,92,95,96,101,102,104,105,106,107,111,113,115,116,117,118,120,122,127,130,131,132,138,139,140,141,142,143,145,146,147,148,151,157,160,165,167,171,175,*range(176,179),*range(183,198),254,255]
OP=np.full(256,255,np.uint8); OP[CLEAR]=0; OP[[18,161,30]]=1; OP[[8,9,79]]=3
LV=np.zeros(256,np.uint8)
for i,v in {10:15,11:15,50:14,51:15,62:13,76:7,89:15,91:15,138:15,169:15,39:1,124:15,254:9,255:13}.items(): LV[i]=v
@njit
def spread(op,L):
    W,H,D=L.shape
    for lv in range(15,1,-1):
        for x in range(W):
            for y in range(H):
                for z in range(D):
                    if L[x,y,z]!=lv: continue
                    for dx,dy,dz in ((1,0,0),(-1,0,0),(0,1,0),(0,-1,0),(0,0,1),(0,0,-1)):
                        a,b,c=x+dx,y+dy,z+dz
                        if a<0 or b<0 or c<0 or a>=W or b>=H or c>=D: continue
                        o=op[a,b,c]; v=lv-(o if o>1 else 1)
                        if v>L[a,b,c]: L[a,b,c]=v
def bake(A):
    ids=(A>>4).astype(np.uint8); op=OP[ids]
    sky=np.where(np.maximum.accumulate(op[:,::-1],1)[:,::-1]==0,15,0).astype(np.int16)
    blk=LV[ids].astype(np.int16); o=op.astype(np.int16)
    spread(o,sky); spread(o,blk)
    return (sky<<4|blk).astype(np.uint8)
