import gzip,struct
from b1 import cottage; from b2 import lodge; from b3 import farm; from b4 import works; from b5 import tower,radio; from b6 import ship
from kit import *; from draw import tris,shape
from PIL import Image
A={'Cozy Cottage':('Small starter home with a bed, storage,|kitchen, garden, sail and nets.',(-6.5,7,-9.5),(5.4,1.2,5.2)),
'Two Story Lodge':('Two floors, balcony, fireplace, beds,|full kitchen, nets and a sail.',(-8,8.5,-10),(5.8,2.6,6)),
'Greenhouse Farm':('12 crop plots, purifier, sprinklers,|bees, fruit trees and an animal pen.',(-8.5,10,-11),(8,.8,6.6)),
'Engine Works':('4 engines on shared pipes, wind power,|electric smelters, recycler, controls.',(-10,11,-12),(9,1.8,7.5)),
'Radio Lighthouse':('Working receiver and antennas on top,|two floors to live in, light deck.',(-9,11,-12),(6,3.4,6)),
'The Flagship':('A ship: engines, helm, captain cabin,|anchor, sail, nets and a crew galley.',(17,10.5,34),(4.5,.8,12.5))}
out=[];shp={}
for n,fn in enumerate((cottage,lodge,farm,works,tower,ship)):
    b=fn();b.rep();pipes(b.b)
    if fn is tower: radio(b)
    assert not [e for e in b.err if e[0]],b.err
    out.append('#%s|%s'%(b.name,A[b.name][0]))
    for k in b.b:
        c=k.col or (0,0);out.append('%d %d %d %d %d %d %d %d'%(k.v['idx'],k.d,*(round(x*1000) for x in k.p),round(k.e[1])%360,*c))
        key=(k.v['idx'],k.d)
        if key not in shp:
            s=shape(k.n,k.d)
            if s is None:
                from draw import boxt
                bx=(k.v['adv'] or [((0,.03,0),(1,.03,1),np.eye(4))])
                s=np.concatenate([boxt(np.array(c)-np.array(z)/2,np.array(c)+np.array(z)/2)@M_[:3,:3].T+M_[:3,3] for c,z,M_ in bx])
            shp[key]=s
    render(b.b,'/tmp/w/base/th%d.png'%n,A[b.name][1],A[b.name][2],490,310,45)
    render(b.b,'/tmp/w/base/big%d.png'%n,A[b.name][1],A[b.name][2],1100,700,45)
    Image.open('/tmp/w/base/th%d.png'%n).convert('RGB').save('/tmp/w/raft/res/base%d.jpg'%n,quality=88)
open('/tmp/w/raft/res/bases.txt','w').write('\n'.join(out))
buf=struct.pack('<i',len(shp))
for (i,d),s in shp.items(): buf+=struct.pack('<iii',i,d,len(s))+np.round(s.reshape(-1)*200).astype('<i2').tobytes()
gzip.open('/tmp/w/raft/res/shapes.gz','wb').write(buf);print(len(out),len(shp),len(buf))
im=[Image.open('/tmp/w/base/big%d.png'%i) for i in range(6)];o=Image.new('RGB',(2200,2100))
for i,x in enumerate(im): o.paste(x,(i%2*1100,i//2*700))
o.resize((1571,1500)).save('/tmp/w/base/o.png')
