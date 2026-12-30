from sim import *;from draw import render
b=Base('t');S=1.5
for i in range(5):
    for j in range(5): b.put('Block_Foundation',i*S,0,j*S)
def sq(n,l,i0,i1,j0,j1,rot=(0,180,90,270),**k):
    for i in range(i0,i1+1): b.put(n,i*S,l,j1*S+.75,rot[0]);b.put(n,i*S,l,j0*S-.75,rot[1])
    for j in range(j0,j1+1): b.put(n,i1*S+.75,l,j*S,rot[2]);b.put(n,i0*S-.75,l,j*S,rot[3])
sq('Block_Wall_Wood',0,1,3,1,3)
for i in range(1,4): 
    for j in range(1,4): b.put('Block_Floor_Wood',i*S,2.42,j*S,d=3)
b.put('Block_Roof_Corner_Wood',S,2.42,3*S,0,d=3)
b.put('Block_Roof_Straight_Wood',2*S,2.42,3*S+.75,0,d=3)
b.put('Block_Roof_Straight_Wood',3*S+.75,2.42,2*S,90,d=3)
b.put('Block_Roof_Corner_Wood',3*S,2.42,3*S,90,d=3)
b.put('Block_Stair',0,0,0,0)
b.put('Placeable_CollectionNet_Basic',5*S,0,0)
for e in b.err: print(e)
render(b.b,'t.png',(-8,8,14),(3,1,3))
