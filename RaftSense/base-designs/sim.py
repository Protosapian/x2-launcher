import pickle,numpy as np,math
P=pickle.load(open('/tmp/w/ass/P.pkl','rb'))
IDX={}
for (n,d),v in P.items(): IDX[n]=v['idx']
def ry(a):
    a=math.radians(a);c,s=math.cos(a),math.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def euler(x,y,z):
    x,z=math.radians(x),math.radians(z)
    X=np.array([[1,0,0],[0,math.cos(x),-math.sin(x)],[0,math.sin(x),math.cos(x)]]);Z=np.array([[math.cos(z),-math.sin(z),0],[math.sin(z),math.cos(z),0],[0,0,1]])
    return ry(y)@X@Z
class Obb:
    __slots__=('c','R','h','lo','hi')
    def __init__(s,W,b,k=1.0):
        c,size,M=b;N=W@M;L=N[:3,:3];sc=np.linalg.norm(L,axis=0);s.R=L/np.where(sc==0,1,sc);s.h=np.abs(np.asarray(size)*sc)/2*k;s.c=N[:3,:3]@np.asarray(c)+N[:3,3]
        e=np.abs(s.R)@s.h;s.lo=s.c-e;s.hi=s.c+e
def hit(a,b,eps=1e-4):
    if (a.lo>b.hi-eps).any() or (b.lo>a.hi-eps).any(): return False
    R=a.R.T@b.R;t=a.R.T@(b.c-a.c);A=np.abs(R)+1e-9
    for i in range(3):
        if abs(t[i])>=a.h[i]+A[i]@b.h-eps: return False
        if abs(t@R[:,i])>=b.h[i]+a.h@A[:,i]-eps: return False
    for i in range(3):
        for j in range(3):
            i1,i2=(i+1)%3,(i+2)%3;j1,j2=(j+1)%3,(j+2)%3
            if A[i,j]>.9999: continue
            if abs(t[i2]*R[i1,j]-t[i1]*R[i2,j])>a.h[i1]*A[i2,j]+a.h[i2]*A[i1,j]+b.h[j1]*A[i,j2]+b.h[j2]*A[i,j1]-eps: return False
    return True
class Blk:
    def __init__(s,n,d,p,e,col=None):
        s.n,s.d,s.p,s.e,s.col=n,d,np.array(p,float),e,col;s.v=v=P[(n,d)]
        W=np.eye(4);W[:3,:3]=euler(*e);W[:3,3]=s.p;s.W=W
        s.adv=[Obb(W,b) for b in v['adv']];s.phys=[Obb(W,b[1:]) for b in v['col'] if b[0] in(10,)]
        if v['hascol'] and not s.phys: s.phys=[Obb(W,(c,z,M_)) for c,z,M_ in v['adv']]
        if 'Triang' in n:
            y=v['adv'][0];I=np.eye(4);s.phys=[Obb(W,((-.375+.2*q,y[0][1],-.375-.2*q),(.75,y[1][1],.75),I)) for q in(-1,0,1)]
        s.lo=np.min([o.lo for o in s.phys] or [s.p],0);s.hi=np.max([o.hi for o in s.phys] or [s.p],0)
def ign(m,v): return bool(m['all'] or (m['np'] and not v['pl']) or (m['pl'] and v['pl']) or v['idx'] in m['l'])
class Base:
    def __init__(s,name): s.name=name;s.b=[];s.err=[]
    def near(s,lo,hi): return [b for b in s.b if (b.lo<=hi).all() and (b.hi>=lo).all()]
    def check(s,k):
        v=k.v;m=v['mask'];r=[]
        if not(m and m['all'] and not m['self']):
            for o in k.adv:
                for b in s.near(o.lo,o.hi):
                    if any(hit(o,q) for q in b.phys):
                        bm=b.v['mask']
                        if np.linalg.norm(b.p-k.p)<.05: 
                            r.append('same '+b.n);continue
                        if m is None: bad=bm is None or not bm['all']
                        else: bad=not(bm and(bm['all'] or ign(bm,v))) and not ign(m,b.v)
                        if bad: r.append('hits %s@%s'%(b.n,b.p.round(2).tolist()))
        if v['stable'] and v['stable'][1]>0:
            al,n,g=v['stable'];c=0
            for q in g:
                o=Obb(k.W,q,.99)
                if any(hit(o,x) for b in s.near(o.lo,o.hi) for x in b.phys): c+=1
            if (c<len(g) if al else c<n): r.append('unstable %d/%d'%(c,len(g)))
        ok=False;why=set()
        for b in s.b:
            if np.abs(b.p-k.p).max()>4: continue
            for q in b.v['quads']:
                N=b.W@q['M'];qp=N[:3,3];o=Obb(b.W,q['box'])
                if v['idx'] not in q['acc']: continue
                L=o.R.T@(k.p-o.c)
                if v['snap'] or q['spos']:
                    if np.linalg.norm(qp-k.p)>.16+max(map(abs,v['piv'])): continue
                elif (np.abs(L)>o.h+.06+max(map(abs,v['piv']))).any(): continue
                if any(d in(k.d,) or (d==4 and k.d in(1,3)) for _,d in q['sides']): ok=True;break
                why.add(str(q['sides']))
            if ok:break
        if not ok and len(s.b)>1: r.append('no quad '+';'.join(why))
        return r
    def put(s,n,x,y,z,yaw=0,d=None,e=None,col=None):
        if (n,d) not in P and d is None:
            d=[k[1] for k in P if k[0]==n][0]
        k=Blk(n,d,(x,y,z),e or (0,yaw%360,0),col)
        r=s.check(k)
        if r: s.err.append((len(s.b),n,d,k.p.round(2).tolist(),yaw,sorted(set(r))[:3]))
        s.b.append(k);return k
AXN=['X','Y','Z','NX','NY','NZ','All','None']
def ray(o,d,L,bs):
    e=o+d*L;lo=np.minimum(o,e);hi=np.maximum(o,e)
    for b in bs:
        if (b.lo>hi).any() or (b.hi<lo).any() or 'Pipe_' in b.n: continue
        for q in b.phys:
            p=q.R.T@(o-q.c);v=q.R.T@d
            if (np.abs(p)<q.h).all(): continue
            with np.errstate(divide='ignore',invalid='ignore'):
                a=(-q.h-p)/v;c=(q.h-p)/v
            t0=np.nanmax(np.minimum(a,c));t1=np.nanmin(np.maximum(a,c))
            if any(abs(v[i])<1e-9 and abs(p[i])>q.h[i] for i in range(3)): continue
            if t0<=t1 and 0<=t0<=L: return b.n
    return None
def pipes(bs):
    N=[]
    for b in bs:
        for t,M_ in b.v['pipes']:
            W=b.W@M_;N.append((b,t,W))
    key=lambda t,p:(t['bitmaskType'],round(p[0]/1.5),round(p[1]/1.21),round(p[2]/1.5))
    D={}
    for k,(b,t,W) in enumerate(N):
        kk=key(t,W[:3,3])
        if kk in D: print('two pipes at',kk,b.n,N[D[kk]][0].n)
        D[kk]=k
    ax=lambda t,W:{ 'X':W[:3,0],'NX':-W[:3,0],'Y':W[:3,1],'NY':-W[:3,1],'Z':W[:3,2],'NZ':-W[:3,2]}
    par=list(range(len(N)))
    def fd(x):
        while par[x]!=x: x=par[x]
        return x
    warn=[]
    for kk,k in D.items():
        b,t,W=N[k]
        for d in((1,0,0),(0,1,0),(0,0,1)):
            o=D.get((kk[0],kk[1]+d[0],kk[2]+d[1],kk[3]+d[2]))
            if o is None: continue
            b2,t2,W2=N[o];ok=True
            for T,Q,sg in((t,W,1),(t2,W2,-1)):
                a=AXN[T['axisConnection']]
                if a!='All' and np.dot(ax(T,Q)[a],np.array(d)*sg)<.9: ok=False
            if not ok: continue
            see=[]
            for X,Y,T in((W,W2,t2),(W2,W,t)):
                v=Y[:3,3]-X[:3,3];L=np.linalg.norm(v);see.append(None if not(t['useRaycastNeighbourCheck'] and t2['useRaycastNeighbourCheck']) else ray(X[:3,3],v/L,L*.95,bs))
            if see[0] and see[1]: warn.append('blocked %s-%s by %s'%(b.n[10:],b2.n[10:],see));continue
            if see[0] or see[1]: warn.append('half blocked %s-%s %s'%(b.n[10:],b2.n[10:],see))
            par[fd(k)]=fd(o)
    G={}
    for k,(b,t,W) in enumerate(N): G.setdefault(fd(k),[]).append(b.n[10:]+('@%.0f'%W[0,3] if 'Tank' in b.n else ''))
    import collections
    for g in G.values(): print('   net',dict(collections.Counter(g)))
    for w in warn: print('   ',w)
