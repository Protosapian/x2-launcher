from sim import *
from draw import render
S=1.5;H=1.21
YAW={'N':0,'S':180,'E':90,'W':270};OFF={'N':(0,.5),'S':(0,-.5),'E':(.5,0),'W':(-.5,0)}
M={'w':dict(wall='Block_Wall_Wood',win='Block_Wall_Window_Wood',door='Block_Wall_Door_Wood',gate='Block_Wall_Gate_Wood',half='Block_HalfWall_Wood',hwin='Block_Wall_Window_Wood_Half',fence='Block_Wall_Fence_Plank',rope='Block_Wall_Fence_Rope',floor='Block_Floor_Wood',f='Block_Foundation',pil='Block_Pillar_Wood',hpil='Block_HalfPillar_Wood',st='Block_Roof_Straight_Wood',co='Block_Roof_Corner_Wood',v='Block_Roof_Wood_StraightV',cap='Block_Roof_Wood_EndCap',py='Block_Roof_Wood_Pyramid',sl='Block_Wall_Slope_Wood',sli='Block_Wall_Slope_Wood_Inverted',vs='Block_Wall_VSlope_Wood',stair='Block_Stair',ladder='Block_Ladder'),
'3':dict(wall='Block_Wall_Tier3',win='Block_Wall_Window_Tier3',door='Block_Wall_Door_Tier3',gate='Block_Wall_Gate_Tier3',half='Block_Wall_Tier3_Half',hwin='Block_Wall_Window_Tier3_Half',fence='Block_Wall_Fence_Tier3',rope='Block_Wall_Fence_Rope',floor='Block_Floor_Tier3',f='Block_Foundation_Tier3',pil='Block_Pillar_Tier3',hpil='Block_Pillar_Tier3_Half',st='Block_Roof_Tier3_Straight',co='Block_Roof_Tier3_Corner',v='Block_Roof_Tier3_StraightV',cap='Block_Roof_Tier3_EndCap',py='Block_Roof_Tier3_Pyramid',sl='Block_Wall_Slope_Tier3',sli='Block_Wall_Slope_Tier3_Inverted',vs='Block_Wall_VSlope_Tier3',stair='Block_Stair_Tier3',ladder='Block_Ladder_Tier3')}
M['t']=dict(M['w'],wall='Block_Wall_Thatch',st='Block_Roof_Straight_Thatch',co='Block_Roof_Corner_Thatch',v='Block_Roof_Thatch_StraightV',cap='Block_Roof_Thatch_EndCap',py='Block_Roof_Thatch_Pyramid')
class Kit(Base):
    def __init__(s,name,about=''): super().__init__(name);s.about=about;s.edges=set();s.vert=set()
    def k(s,m,kind,x,l,z,yaw=0,col=None,d=None):
        n=M[m][kind];d=d or (3 if kind in('floor','st','co','v','cap','py') else 1);return s.put(n,x*S,l*H,z*S,yaw,d,col=col)
    def deck(s,cells,m='w',m2=None,edge=None):
        cs=sorted(cells,key=lambda c:(abs(c[0])+abs(c[1]),c));seen=[]
        q=[cs[0]];left=set(cs)-{cs[0]}
        while q:
            c=q.pop(0);seen.append(c)
            for d in((1,0),(-1,0),(0,1),(0,-1)):
                n=(c[0]+d[0],c[1]+d[1])
                if n in left: left.discard(n);q.append(n)
        assert not left,left
        for i,j in seen: s.k(m2 if m2 and ((i+j)%2 if not edge else edge(i,j)) else m,'f',i,0,j)
    def nets(s,cells,adv=True):
        for i,j in cells: s.put('Placeable_CollectionNet_'+('Advanced' if adv else 'Basic'),i*S,0,j*S)
    def w(s,i,j,side,l,kind='wall',m='w',col=None):
        o=OFF[side];key=(i+o[0],j+o[1],l)
        if key in s.edges: s.err.append((len(s.b),'dup edge',key));return
        s.edges.add(key);return s.k(m,kind,i+o[0],l,j+o[1],YAW[side],col)
    def room(s,i0,i1,j0,j1,l,sp={},m='w',col=None,base='wall',vcol=None):
        for side,cells in(('N',[(i,j1) for i in range(i0,i1+1)]),('S',[(i,j0) for i in range(i0,i1+1)]),('E',[(i1,j) for j in range(j0,j1+1)]),('W',[(i0,j) for j in range(j0,j1+1)])):
            for c in cells:
                kd=sp.get((c[0],c[1],side),base)
                if kd: s.w(*c,side,l,kd,m,col)
        return s
    def pil(s,x,z,l,m='w',half=False,col=None):
        if (x,z,l) in s.vert: return
        s.vert.add((x,z,l));s.k(m,'hpil' if half else 'pil',x,l,z,0,col)
    def floor(s,i0,i1,j0,j1,l,skip=(),m='w',col=None,posts=False,pm=None,auto=False,avoid=()):
        cs=[(i,j) for i in range(i0,i1+1) for j in range(j0,j1+1) if (i,j) not in skip]
        if posts:
            for x in range(i0,i1+2,2):
                for z in range(j0,j1+2,2): s.pil(min(x,i1+1)-.5,min(z,j1+1)-.5,l-2,pm or m)
        if auto: s.auto(cs,l,pm or m,avoid)
        for i,j in cs: s.k(m,'floor',i,l,j,0,col)
    def auto(s,cs,l,m='w',avoid=(),col=None):
        cs=set(cs);held=set()
        vx=lambda c:[(c[0]+a,c[1]+b) for a in(-.5,.5) for b in(-.5,.5)]
        def sup(x,z): 
            o=np.array([x*S,l*H-.25,z*S]);return any((b.lo<=o+.17).all() and (b.hi>=o-.17).all() and any((q.lo<=o+.17).all() and (q.hi>=o-.17).all() for q in b.phys) for b in s.near(o-.17,o+.17))
        need={c for c in cs if not any(sup(*v) for v in vx(c))}
        while need:
            cand={}
            for c in need:
                for v in vx(c):
                    if v not in avoid: cand.setdefault(v,set()).add(c)
            v=max(cand,key=lambda v:(len(cand[v]),-abs(v[0])-abs(v[1])));s.pil(*v,l-2,m,col=col);need-=cand[v]
        return cs
    def hip(s,i0,i1,j0,j1,l,m='w',col=None):
        while i0<=i1 and j0<=j1:
            W,D=i1-i0+1,j1-j0+1
            if W==1 and D==1: s.k(m,'py',i0,l,j0,0,col);return
            if W==1:
                s.k(m,'cap',i0,l,j0,90,col)
                for j in range(j0+1,j1): s.k(m,'v',i0,l,j,90,col)
                s.k(m,'cap',i0,l,j1,270,col);return
            if D==1:
                s.k(m,'cap',i0,l,j0,180,col)
                for i in range(i0+1,i1): s.k(m,'v',i,l,j0,0,col)
                s.k(m,'cap',i1,l,j0,0,col);return
            for i in range(i0+1,i1): s.k(m,'st',i,l,j1+.5,0,col);s.k(m,'st',i,l,j0-.5,180,col)
            for j in range(j0+1,j1): s.k(m,'st',i1+.5,l,j,90,col);s.k(m,'st',i0-.5,l,j,270,col)
            for x,z,y in((i0,j1,0),(i1,j1,90),(i1,j0,180),(i0,j0,270)): s.k(m,'co',x,l,z,y,col)
            i0+=1;i1-=1;j0+=1;j1-=1;l+=1
    def gable(s,i0,i1,j0,j1,l,ax='x',m='w',col=None,wm='w',wcol=None,ends=True):
        a0,a1,b0,b1=(i0,i1,j0,j1) if ax=='x' else (j0,j1,i0,i1)
        def P2(a,b): return (a,b) if ax=='x' else (b,a)
        up,dn=('N','S') if ax=='x' else ('E','W')
        L=l;lo,hi=b0,b1
        while lo<=hi:
            if ends:
                for a,sd in((a0,'W' if ax=='x' else 'S'),(a1,'E' if ax=='x' else 'N')):
                    ox,oz=OFF[sd]
                    for b in range(lo,hi+1):
                        x,z=P2(a,b);x+=ox;z+=oz
                        if lo==hi: s.k(wm,'vs',x,L,z,90 if ax=='x' else 0,wcol)
                        elif b in(lo,hi): 
                            y={('x',0):90,('x',1):270,('z',0):180,('z',1):0}[(ax,int(b==hi))]
                            s.k(wm,'sl',x,L,z,y,wcol)
                        else: s.k(wm,'half',x,L,z,90 if ax=='x' else 0,wcol)
            for a in range(a0,a1+1):
                if lo==hi: x,z=P2(a,lo);s.k(m,'v',x,L,z,0 if ax=='x' else 90,col)
                else:
                    x,z=P2(a,hi+.5);s.k(m,'st',x,L,z,YAW[up],col);x,z=P2(a,lo-.5);s.k(m,'st',x,L,z,YAW[dn],col)
            lo+=1;hi-=1;L+=1
    def at(s,n,x,z,yaw=0,l=0,y=0,col=None):
        k=n if n[:5]=='Block' else 'Placeable_'+n;return s.put(k,x*S,l*H+y+P[(k,1)]['piv'][1],z*S,yaw,1,col=col)
    def on(s,n,i,j,side,l,h=1.3,dx=0,inside=True,col=None):
        k='Placeable_'+n;v=P[(k,2)];o=OFF[side];a=YAW[side]+(180 if inside else 0)
        r=math.radians(YAW[side]);x=(i+o[0])*S+math.cos(r)*dx;z=(j+o[1])*S-math.sin(r)*dx
        W=[b for b in s.b if 'Wall' in b.n and np.linalg.norm(b.p-((i+o[0])*S,l*H,(j+o[1])*S))<.05][0];q=[q for q in W.v['quads'] if q['type']=='Quad_Wall'][0];q=Obb(W.W,q['box'])
        nm=np.array([o[0]*2,0,o[1]*2])*(-1 if inside else 1);t=abs(nm);c=(q.hi if (nm*t).sum()>0 else q.lo);f=float((c*nm).sum()-((i+o[0])*S*nm[0]+(j+o[1])*S*nm[2]))+v['piv'][2]
        x+=nm[0]*f;z+=nm[2]*f
        return s.put(k,x,l*H+h,z,a+(180 if v['axis']==5 else 90 if v['axis']==3 else 0),2,col=col)
    def hang(s,n,x,z,l,yaw=0,dy=0): return s.put('Placeable_'+n,x*S,l*H-(.143 if s.near(np.array([x*S-.1,l*H-.1,z*S-.1]),np.array([x*S+.1,l*H,z*S+.1])) else 0)-P[('Placeable_'+n,3)]['piv'][1],z*S,yaw,3)
    def pipe(s,kind,pts,l=0):
        for i,j in pts: s.put('Placeable_Pipe_'+kind,i*S,l*H+.14,j*S,0,8)
    def steps(s,i,j,side,l,m='w',col=None): return s.k(m,'stair',i,l,j,YAW[side],col)
    def rep(s):
        print('%s: %d blocks, %d problems'%(s.name,len(s.b),len(s.err)-(1 if s.err and s.err[0][0]==0 else 0)))
        for e in s.err: 
            if e[0]: print('  ',e)

def show(b,views,cols=2,size=(900,570)):
    from PIL import Image
    im=[]
    for k,v in enumerate(views):
        render(b.b,'/tmp/w/base/_v.png',*v[:2],**(v[2] if len(v)>2 else {}));im.append(Image.open('/tmp/w/base/_v.png').convert('RGB').resize(size))
    r=(len(im)+cols-1)//cols;o=Image.new('RGB',(size[0]*cols,size[1]*r))
    for k,x in enumerate(im): o.paste(x,(k%cols*size[0],k//cols*size[1]))
    o.save('/tmp/w/base/o.png')
def cut(l,lo=-1): return dict(skip=lambda k:k.p[1]>l*H-.2 or k.p[1]<lo*H-.2)
