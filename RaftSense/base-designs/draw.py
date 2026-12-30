import numpy as np,ctypes,pickle,math
from PIL import Image
from sim import *
L=ctypes.CDLL('/tmp/w/base/ras.so');MM,AB=pickle.load(open('/tmp/w/ass/M.pkl','rb'))
def boxt(lo,hi):
    x0,y0,z0=lo;x1,y1,z1=hi
    v=np.array([[x,y,z] for x in(x0,x1) for y in(y0,y1) for z in(z0,z1)],float)
    f=[(0,1,3),(0,3,2),(4,6,7),(4,7,5),(0,4,5),(0,5,1),(2,3,7),(2,7,6),(0,2,6),(0,6,4),(1,5,7),(1,7,3)]
    return v[np.array(f)]
def poly(*q): return np.array([[q[0],q[i],q[i+1]] for i in range(1,len(q)-1)],float)
def shape(n,d):
    if 'Triang' in n:
        h=.6 if 'Found' in n else .14;a,b,c=[(-.75,0,-.75),(.75,0,-.75),(-.75,0,.75)];A,B,C=[(p[0],-h,p[2]) for p in(a,b,c)];return np.concatenate([poly(a,b,c),poly(b,c,C,B),poly(a,b,B,A),poly(a,c,C,A)])
    w=1.06 if d==5 else .75
    if 'Wall' in n:
        h=1.21 if 'Half' in n else 2.42
        if 'Fence' in n: return np.concatenate([boxt((-w,.8,-.03),(w,.88,.03)),boxt((-w,.4,-.03),(w,.46,.03))]+[boxt((x-.04,0,-.04),(x+.04,.9,.04)) for x in(-w,0,w)])
        if 'VSlope' in n: return poly((-.75,0,0),(.75,0,0),(0,.62,0))
        if 'Slope' in n: return poly((-.75,0,0),(-.75,1.21,0),(.75,0,0)) if 'Inverted' not in n else poly((-.75,0,0),(-.75,1.21,0),(.75,1.21,0))
        if 'Door' in n: return np.concatenate([boxt((-w,0,-.04),(-.45,h,.04)),boxt((.45,0,-.04),(w,h,.04)),boxt((-.45,2.05,-.04),(.45,h,.04)),boxt((-.45,0,-.01),(.45,2.05,.01))])
        if 'Window' in n: return np.concatenate([boxt((-w,0,-.04),(w,h*.35,.04)),boxt((-w,h*.78,-.04),(w,h,.04)),boxt((-w,h*.35,-.04),(-w+.25,h*.78,.04)),boxt((w-.25,h*.35,-.04),(w,h*.78,.04)),boxt((-.03,h*.35,-.02),(.03,h*.78,.02))])
        return boxt((-w,0,-.04),(w,h,.04))
    if 'Roof' in n and d==3:
        if 'StraightV' in n: return np.concatenate([poly((-.75,0,.75),(.75,0,.75),(.75,.62,0),(-.75,.62,0)),poly((-.75,0,-.75),(.75,0,-.75),(.75,.62,0),(-.75,.62,0))])
        if 'EndCap' in n: return np.concatenate([poly((.75,0,.75),(-.75,0,.75),(-.75,.62,0),(0,.62,0)),poly((.75,0,-.75),(-.75,0,-.75),(-.75,.62,0),(0,.62,0)),poly((.75,0,-.75),(.75,0,.75),(0,.62,0))])
        if 'Pyramid' in n: return np.concatenate([poly(a,b,(0,.62,0)) for a,b in(((-.75,0,-.75),(.75,0,-.75)),((.75,0,-.75),(.75,0,.75)),((.75,0,.75),(-.75,0,.75)),((-.75,0,.75),(-.75,0,-.75)))])
        if 'Straight' in n: return poly((-.75,0,0),(.75,0,0),(.75,1.21,-1.5),(-.75,1.21,-1.5))
        if 'InvCorner' in n: return np.concatenate([poly((-.75,0,.75),(-.75,1.21,-.75),(.75,1.21,-.75)),poly((-.75,0,.75),(.75,1.21,-.75),(.75,1.21,.75))])
        if 'Corner' in n: return np.concatenate([poly((-.75,0,.75),(.75,0,.75),(.75,1.21,-.75)),poly((-.75,0,.75),(.75,1.21,-.75),(-.75,0,-.75))])
    if 'Stair' in n and 'Spiral' not in n:
        h=1.21 if 'Half' in n else 2.42;D=1.35 if 'Half' in n else 2.7;k=6 if 'Half' in n else 11
        return np.concatenate([boxt((-.5,h*(i+1)/k-.06,-.6+D*i/k),(.5,h*(i+1)/k,-.6+D*(i+1.2)/k)) for i in range(k)])
    return None
COL={'Wood':(150,105,64),'Plank':(160,118,76),'Thatch':(196,170,92),'Tier3':(196,190,176)}
PAINT=pickle.load(open('/tmp/w/base/paint.pkl','rb'))
import zlib
def color(b):
    if b.col: return PAINT[b.col[0] if not isinstance(b.col,int) else b.col]
    if 'Roof' in b.n and 'Wood' in b.n: return (120,72,50)
    if 'Foundation' in b.n: return (128,98,66) if 'Tier3' not in b.n else (170,164,150)
    if 'CollectionNet' in b.n: return (205,195,160)
    for k,c in COL.items():
        if k in b.n and b.n.startswith('Block'): return c
    if b.n.startswith('Block'): return (140,100,62)
    if any(k in b.n for k in('Crop','Plant','Flower','Grass')): return (86,150,62)
    if any(k in b.n for k in('Lantern','Light','Candl')): return (255,222,130)
    if any(k in b.n for k in('Tank','Pipe','Reciever','Purifier','Motor','Turbine','Battery','Fridge','Electric','Recycler','Extractor','Sprinkler')): return (120,142,158)
    h=zlib.crc32(b.n.encode());return (110+h%70,90+(h>>8)%60,70+(h>>16)%60)
cache={}
def tris(b):
    k=(b.n,b.d)
    if k not in cache:
        s=shape(b.n,b.d);r=[]
        if s is not None: r=[s]
        else:
            for m,M,_ in b.v['mesh']:
                if m in MM and len(MM[m][1]):
                    v,t=MM[m];q=v[t]
                else:
                    c,e=AB.get(m,((0,0,0),(0,0,0)));q=boxt(np.array(c)-e,np.array(c)+e)
                    if np.max(e)>6: continue
                r.append(q@M[:3,:3].T+M[:3,3])
            if len(b.v['mesh'])>12 or not r:
                r=[boxt(np.array(c)-np.array(s)/2,np.array(c)+np.array(s)/2)@M[:3,:3].T+M[:3,3] for l,c,s,M in b.v['col'] if l==10]
        cache[k]=np.concatenate(r) if r else np.zeros((0,3,3))
    return cache[k]@b.W[:3,:3].T+b.W[:3,3]
def render(blocks,path,eye,at,W=1100,H=700,fov=45,skip=lambda b:False,ss=2,bg=True):
    W*=ss;H*=ss;eye,at=np.array(eye,float),np.array(at,float);f=at-eye;f/=np.linalg.norm(f);r=np.cross((0,1,0),f);r/=np.linalg.norm(r);u=np.cross(f,r);R=np.stack([r,u,f])
    im=np.zeros((H,W,3),np.uint8);z=np.zeros((H,W),np.float32)
    im[:]=np.linspace((112,170,215),(200,224,236),H)[:,None]
    sun=np.array([.45,.8,-.35]);sun/=np.linalg.norm(sun)
    T=[];C=[]
    if bg:
        g=np.arange(-60,61,4);q=np.array([[[a,-.45,b],[a+4,-.45,b],[a+4,-.45,b+4]] for a in g for b in g]+[[[a,-.45,b],[a+4,-.45,b+4],[a,-.45,b+4]] for a in g for b in g],float);T.append(q);C.append(np.tile((38,112,140),(len(q),1)))
    for b in blocks:
        if skip(b): continue
        t=tris(b)
        if len(t): T.append(t);n=np.cross(t[:,1]-t[:,0],t[:,2]-t[:,0]);n/=np.linalg.norm(n,axis=1)[:,None]+1e-9;C.append(np.array(color(b))*(.45+.55*np.abs(n@sun))[:,None])
    T=np.concatenate(T);C=np.clip(np.concatenate(C),0,255).astype(np.uint8)
    v=(T-eye)@R.T;s=H/2/math.tan(math.radians(fov)/2);k=(v[...,2]>.1).all(1);v=v[k];C=C[k]
    o=np.stack([W/2+v[...,0]/v[...,2]*s,H/2-v[...,1]/v[...,2]*s,v[...,2]],-1).astype(np.float32).reshape(-1);C=np.ascontiguousarray(C)
    L.tri(z.ctypes.data_as(ctypes.c_void_p),im.ctypes.data_as(ctypes.c_void_p),W,H,o.ctypes.data_as(ctypes.c_void_p),C.ctypes.data_as(ctypes.c_void_p),len(C))
    Image.fromarray(im).resize((W//ss,H//ss),Image.LANCZOS).save(path)
