import json,os,numpy as np
CT={5120:np.int8,5121:np.uint8,5122:np.int16,5123:np.uint16,5125:np.uint32,5126:np.float32}; NC={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4,'MAT4':16}
def q2m(q):
    x,y,z,w=np.moveaxis(np.asarray(q,float),-1,0); n=np.sqrt(x*x+y*y+z*z+w*w); x,y,z,w=x/n,y/n,z/n,w/n
    return np.stack([np.stack([1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],-1),np.stack([2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],-1),np.stack([2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)],-1)],-2)
class G:
    def __init__(s,p):
        b=open(os.path.expanduser(p),'rb').read(); n=int.from_bytes(b[12:16],'little'); s.j=json.loads(b[20:20+n]); s.b=b[28+n:]; s.N=s.j['nodes']; s.par=[-1]*len(s.N)
        for i,k in enumerate(s.N):
            for c in k.get('children',[]): s.par[c]=i
        s.order=[]; st=[i for i in range(len(s.N)) if s.par[i]<0]
        while st: i=st.pop(); s.order.append(i); st+=s.N[i].get('children',[])
        s.name={k.get('name',str(i)):i for i,k in enumerate(s.N)}
    def acc(s,i):
        a=s.j['accessors'][i]; v=s.j['bufferViews'][a['bufferView']]; d=CT[a['componentType']]; c=NC[a['type']]; o=v.get('byteOffset',0)+a.get('byteOffset',0); st=v.get('byteStride',0); w=np.dtype(d).itemsize*c
        if st and st!=w: r=np.stack([np.frombuffer(s.b,d,c,o+k*st) for k in range(a['count'])])
        else: r=np.frombuffer(s.b,d,a['count']*c,o).reshape(a['count'],c)
        if a.get('normalized'): r=r/np.iinfo(d).max
        return r
    def trs(s,i):
        k=s.N[i]
        if 'matrix' in k:
            m=np.array(k['matrix'],float).reshape(4,4).T; return None,None,None,m
        return np.array(k.get('translation',[0,0,0]),float),np.array(k.get('rotation',[0,0,0,1]),float),np.array(k.get('scale',[1,1,1]),float),None
    def glob(s,times,anim=None):
        T=len(times); ch={}
        if anim is not None:
            a=s.j['animations'][anim]
            for c in a['channels']:
                if 'node' in c['target']: ch[(c['target']['node'],c['target']['path'])]=a['samplers'][c['sampler']]
        L={}
        for i in range(len(s.N)):
            t,r,sc,m=s.trs(i)
            if m is not None: L[i]=np.repeat(m[None],T,0); continue
            v={'translation':np.repeat(t[None],T,0),'rotation':np.repeat(r[None],T,0),'scale':np.repeat(sc[None],T,0)}
            for p in v:
                if (i,p) in ch:
                    sm=ch[(i,p)]; x=s.acc(sm['input'])[:,0].astype(float); y=s.acc(sm['output']).astype(float)
                    if sm.get('interpolation')=='CUBICSPLINE': y=y[1::3]
                    if sm.get('interpolation')=='STEP': v[p]=y[np.clip(np.searchsorted(x,times,'right')-1,0,len(x)-1)]; continue
                    if p=='rotation':
                        y=y.copy()
                        for q in range(1,len(y)):
                            if y[q]@y[q-1]<0: y[q]*=-1
                    v[p]=np.stack([np.interp(times,x,y[:,c]) for c in range(y.shape[1])],-1)
            M=np.zeros((T,4,4)); M[:,:3,:3]=q2m(v['rotation'])*v['scale'][:,None,:]; M[:,:3,3]=v['translation']; M[:,3,3]=1; L[i]=M
        R={}
        for i in s.order: R[i]=L[i] if s.par[i]<0 else R[s.par[i]]@L[i]
        return R
    def rest(s):
        "joint bind globals from inverse binds, mesh space"
        o={}
        for sk in s.j['skins']:
            ib=s.acc(sk['inverseBindMatrices']).reshape(-1,4,4).transpose(0,2,1)
            for jn,m in zip(sk['joints'],ib): o[jn]=np.linalg.inv(m.astype(float))
        return o
