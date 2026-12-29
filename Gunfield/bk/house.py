import bpy,math,sys
from mathutils import Vector as V, Matrix as Mx
F=.45; H=2.7; X=5.; Y=4.; T=.28; C=F+H; RZ=2.5; OV=.55
SC=dict(ext_plaster=2.8,trim=1.4,worn_plaster_wall=2.4,decrepit_wallpaper=1.9,painted_plaster_wall=2.4,old_wood_floor=2.2,clay_roof_tiles_02=2.0,plaster_stone_wall_01=2.,wood_peeling_paint_weathered=1.6,weathered_planks=2.2,green_rough_planks=1.5,white_planks_clean=2.2,raw_plank_wall=2.4,glass=1.)
class M:
    def __init__(s): s.v=[];s.f=[];s.u=[];s.m=[];s.c=[]
    def quad(s,p,mat,rot=False,flip=False):
        p=[V(q) for q in p]; n=(p[1]-p[0]).cross(p[2]-p[0]).normalized(); 
        if flip: p.reverse(); n=-n
        a=max(range(3),key=lambda i:abs(n[i])); k=1/SC[mat]
        for q in p:
            if a==2: u=(q.x*k,q.y*k)
            elif a==0: u=(q.y*k,q.z*k)
            else: u=(q.x*k,q.z*k)
            if rot: u=(u[1],u[0])
            s.v.append(q); s.u.append(u)
            g=1.
            if mat in('ext_plaster','weathered_planks') : g=.55+.45*min(1,max(0,(q.z-F)/.9))
            s.c.append((g,g*.985,g*.95,1))
        i=len(s.v)-len(p); s.f.append(tuple(range(i,i+len(p)))); s.m.append(mat)
    def box(s,lo,hi,mat,rot=False,skip=''):
        f=mat if callable(mat) else lambda n:mat
        x0,y0,z0=lo;x1,y1,z1=hi
        for n,p in {'-x':[(x0,y1,z0),(x0,y0,z0),(x0,y0,z1),(x0,y1,z1)],'+x':[(x1,y0,z0),(x1,y1,z0),(x1,y1,z1),(x1,y0,z1)],'-y':[(x0,y0,z0),(x1,y0,z0),(x1,y0,z1),(x0,y0,z1)],'+y':[(x1,y1,z0),(x0,y1,z0),(x0,y1,z1),(x1,y1,z1)],'-z':[(x0,y1,z0),(x1,y1,z0),(x1,y0,z0),(x0,y0,z0)],'+z':[(x0,y0,z1),(x1,y0,z1),(x1,y1,z1),(x0,y1,z1)]}.items():
            if n in skip.split(): continue
            q=f(n)
            if q: s.quad(p,q,rot)
    def out(s,name,org=(0,0,0),split=True):
        for mat in sorted(set(s.m)) if split else [None]:
            v=[];f=[];u=[];c=[]
            for fc,m in zip(s.f,s.m):
                if split and m!=mat: continue
                f.append(tuple(range(len(v),len(v)+len(fc))))
                for i in fc: v.append(s.v[i]-V(org));u.append(s.u[i]);c.append(s.c[i])
            me=bpy.data.meshes.new(name); me.from_pydata(v,[],f)
            uv=me.uv_layers.new(name='UVMap'); ca=me.color_attributes.new('Color','BYTE_COLOR','POINT')
            for l in range(len(u)): uv.data[l].uv=u[l]; ca.data[l].color=c[l]
            me.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat)) if split else [me.materials.append(bpy.data.materials.get(q) or bpy.data.materials.new(q)) for q in sorted(set(s.m))]
            if not split:
                ix=sorted(set(s.m))
                for p,m in zip(me.polygons,s.m): p.material_index=ix.index(m)
            o=bpy.data.objects.new(f'{name}_{mat}' if split else name,me); o.location=org; bpy.context.scene.collection.objects.link(o)
bpy.ops.wm.read_factory_settings(use_empty=True)
W=M(); N=M()   # W collides, N visual only
PL='ext_plaster'; ST='plaster_stone_wall_01'; TR='trim'; IN1='painted_plaster_wall'; IN2='decrepit_wallpaper'
def wall(ax,c,a0,a1,ops,out,inner,breaks=(),t=T):
    "wall along axis ax (0=x,1=y) at centre c; out=+1/-1 side outside; inner(a)->mat"
    cuts=sorted({a0,a1,*breaks,*[q for o in ops for q in o[:2]]})
    lo,hi=c-t/2,c+t/2
    for p,q in zip(cuts,cuts[1:]):
        mid=(p+q)/2; op=[o for o in ops if o[0]<mid<o[1]]; sp=[(F,C)] if not op else [(F,F+op[0][2]),(F+op[0][3],C)]
        for z0,z1 in sp:
            if z1-z0<.01: continue
            def mt(n):
                if n[1]=='z': return TR if op else None
                if (n[1]=='x')==(ax==0): return TR if not op and ((n[0]=='-' and any(abs(o[1]-p)<1e-6 for o in ops)) or (n[0]=='+' and any(abs(o[0]-q)<1e-6 for o in ops))) else None
                o=(1 if n[0]=='+' else -1)==out
                return PL if o and out else inner(mid if ax==0 else (mid,n[0]))
            zs=[z0]+[z for z in(F+.9,) if z0<z<z1-.01]+[z1]
            for za,zb in zip(zs,zs[1:]):
                sk='' if len(zs)==2 else ('+z' if za==z0 else '-z')
                W.box((p,lo,za) if ax==0 else (lo,p,za),(q,hi,zb) if ax==0 else (hi,q,zb),mt,skip=sk)
WN=(.9,2.2)
front=[(1.,2.,0,2.1),(-3.4,-2.,*WN),(3.1,4.4,*WN)]; back=[(-3.2,-1.8,*WN),(1.8,3.2,*WN)]; side=[(-.7,.7,*WN)]
room=lambda x:IN2 if x<0 else IN1
wall(0,-Y+T/2,-X,X,front,-1,room,(0,)); wall(0,Y-T/2,-X,X,back,1,room,(0,))
wall(1,-X+T/2,-Y+T,Y-T,side,-1,lambda a:IN2); wall(1,X-T/2,-Y+T,Y-T,side,1,lambda a:IN1)
wall(1,0.,-Y+T,Y-T,[(-2.6,-1.7,0,2.05)],0,lambda a:IN2 if a[1]=='-' else IN1,t=.14)
W.box((-X-.05,-Y-.05,-1.2),(X+.05,Y+.05,F-.0),lambda n:ST if n!='+z' else None)
W.quad([(-X-.05,-Y-.05,F),(X+.05,-Y-.05,F),(X+.05,-Y,F),(-X-.05,-Y,F)],ST); W.quad([(-X-.05,Y,F),(X+.05,Y,F),(X+.05,Y+.05,F),(-X-.05,Y+.05,F)],ST)
W.quad([(-X-.05,-Y,F),(-X,-Y,F),(-X,Y,F),(-X-.05,Y,F)],ST); W.quad([(X,-Y,F),(X+.05,-Y,F),(X+.05,Y,F),(X,Y,F)],ST)
W.quad([(-X,-Y,F),(X,-Y,F),(X,Y,F),(-X,Y,F)],'old_wood_floor')
W.quad([(-X,-Y,C),(-X,Y,C),(X,Y,C),(X,-Y,C)],'white_planks_clean')
for x in(-3.3,-1.7,1.6,3.3): N.box((x-.08,-Y+T,C-.16),(x+.08,Y-T,C),'raw_plank_wall',skip='+z',rot=True)
for x0,x1 in((-X+T,-.07),(.07,X-T)):
    for y,s in((-Y+T,1),(Y-T,-1)):
        gaps=[(1.,2.)] if y<0 and x0>0 else []
        seg=[(x0,x1)] if not gaps else [(x0,1.),(2.,x1)]
        for a,b in seg: N.box((a,min(y,y+s*.02),F),(b,max(y,y+s*.02),F+.11),TR)
    for x,s in((x0,1),(x1,-1)):
        inn=abs(x)<.2; seg=[(-Y+T,-2.6),(-1.7,Y-T)] if inn else [(-Y+T,Y-T)]
        for a,b in seg: N.box((min(x,x+s*.02),a,F),(max(x,x+s*.02),b,F+.11),TR)
def frame(ax,c,a0,a1,z0,z1,out,door=False):
    P=lambda a,d,z:(a,c+d,z) if ax==0 else (c+d,a,z)
    def bx(a,b,d0,d1,za,zb,m=TR,w=N): 
        p,q=P(a,d0,za),P(b,d1,zb); w.box(tuple(map(min,p,q)),tuple(map(max,p,q)),m)
    o=out*(T/2); e=out*(T/2+.03)
    for a,b in((a0-.12,a0),(a1,a1+.12)): bx(a,b,o,e,z0-(0 if door else .12),z1+.12)
    bx(a0,a1,o,e,z1,z1+.12)
    i=-out*(T/2); ie=-out*(T/2+.02)
    for a,b in((a0-.1,a0),(a1,a1+.1)): bx(a,b,i,ie,z0-(0 if door else .1),z1+.1)
    bx(a0,a1,i,ie,z1,z1+.1)
    if door: return
    bx(a0-.16,a1+.16,o,out*(T/2+.09),z0-.06,z0); bx(a0-.1,a1+.1,i,-out*(T/2+.14),z0-.04,z0)
    w=.05
    for a,b in((a0,a0+w),(a1-w,a1),((a0+a1)/2-w/2,(a0+a1)/2+w/2)): bx(a,b,-.03,.03,z0,z1)
    for a,b in((z0,z0+w),(z1-w,z1),(z0+(z1-z0)*.68-w/2,z0+(z1-z0)*.68+w/2)): bx(a0,a1,-.025,.025,a,b)
    q=[P(a0,0,z0),P(a1,0,z0),P(a1,0,z1),P(a0,0,z1)]; N.quad(q,'glass')
for o in front: frame(0,-Y+T/2,o[0],o[1],F+o[2],F+o[3],-1,o[2]==0)
for o in back: frame(0,Y-T/2,o[0],o[1],F+o[2],F+o[3],1)
for o in side: frame(1,-X+T/2,o[0],o[1],F+o[2],F+o[3],-1); frame(1,X-T/2,o[0],o[1],F+o[2],F+o[3],1)
for s in(-1,1):
    x=s*.07; xs=sorted((x,x+s*.02))
    for a,b in((-2.7,-2.6),(-1.7,-1.6)): N.box((xs[0],a,F),(xs[1],b,F+2.15),TR)
    N.box((xs[0],-2.6,F+2.05),(xs[1],-1.7,F+2.15),TR)
# gables
for s in(-1,1):
    x=s*(X-.02); p=[(x,-Y,C),(x,Y,C),(x,0,C+RZ)]
    W.quad(p if s>0 else p[::-1],'weathered_planks'); q=[(s*(X-.1),a[1],a[2]) for a in p]; W.quad(q[::-1] if s>0 else q,'raw_plank_wall')
    W.box((x-.06 if s>0 else x-.06,-Y,C-.12),(x+.06,Y,C+.06),TR)
# roof
sl=RZ/Y; ex=X+.45; ey=Y+OV; ze=C-OV*sl; th=.12
for s in(-1,1):
    a=[(-ex,s*ey,ze+th),(ex,s*ey,ze+th),(ex,0,C+RZ+th),(-ex,0,C+RZ+th)]
    b=[(p[0],p[1],p[2]-th) for p in a]
    W.quad(a if s<0 else a[::-1],'clay_roof_tiles_02'); W.quad(b[::-1] if s<0 else b,'raw_plank_wall')
    e=[a[0],a[1],b[1],b[0]]; N.quad(e[::-1] if s<0 else e,TR)
    for sx in(-1,1):
        x=sx*ex; k=[(x,s*ey,ze-.08),(x,0,C+RZ-.08),(x,0,C+RZ+th+.03),(x,s*ey,ze+th+.03)]; N.quad(k,TR); N.quad([(p[0]-sx*.03,*p[1:]) for p in k][::-1],TR)
        kk=[(x,s*ey,ze+th+.03),(x,0,C+RZ+th+.03),(x-sx*.03,0,C+RZ+th+.03),(x-sx*.03,s*ey,ze+th+.03)]; N.quad(kk,TR); N.quad(kk[::-1],TR)
N.box((-ex,-.11,C+RZ+th-.03),(ex,.11,C+RZ+th+.05),'clay_roof_tiles_02')
W.box((3.9,1.1,C),(4.5,1.7,C+RZ+.75),ST); W.box((3.82,1.02,C+RZ+.75),(4.58,1.78,C+RZ+.87),ST)
# porch
W.box((.2,-Y-1.7,F-.14),(2.9,-Y-.05,F-.02),'raw_plank_wall'); 
for x in(.25,2.73):
    W.box((x,-Y-1.65,-.8),(x+.12,-Y-1.53,F+2.25),TR)
    N.box((x+.03,-Y-1.55,F+.85),(x+.09,-Y,F+.93),TR); 
    for k in range(1,9): N.box((x+.04,-Y-1.53+k*.17,F-.02),(x+.08,-Y-1.49+k*.17,F+.85),TR)
    W.box((x+.05,-Y-1.55,F),(x+.07,-Y,F+.9),lambda n:None)
N.box((.2,-Y-1.67,F+2.17),(2.9,-Y-1.52,F+2.3),TR)
pa=[(.0,-Y-2.,F+2.24),(3.1,-Y-2.,F+2.24),(3.1,-Y,C-.02),(0,-Y,C-.02)]; W.quad([(p[0],p[1],p[2]+.08) for p in pa],'clay_roof_tiles_02'); W.quad(pa[::-1],'raw_plank_wall')
N.box((0,-Y-2.03,F+2.2),(3.1,-Y-1.99,F+2.36),TR)
for x in(0,3.07):
    k=[(x,-Y-2.,F+2.2),(x,-Y,C-.06),(x,-Y,C+.08),(x,-Y-2.,F+2.36)]; N.quad(k,TR); N.quad(k[::-1],TR)
for i in range(3): N.box((.55,-Y-1.7-.3*(i+1),-.8),(2.55,-Y-1.7-.3*i,F-.02-.15*(i+1)),'raw_plank_wall')
W.out('w'); N.out('n')
R=M(); R.quad([(.5,-Y-2.75,-.12),(2.6,-Y-2.75,-.12),(2.6,-Y-1.7,F-.02),(.5,-Y-1.7,F-.02)],'raw_plank_wall'); R.out('ramp',split=False)
def door(name,ax,h,hinge,wd,mat):
    D=M(); x,y=hinge; g=.01
    f=lambda a,b,d0,d1,z0,z1,m:D.box(*((x+a,y+d0,z0),(x+b,y+d1,z1)) if ax==0 else ((x+d0,y+a,z0),(x+d1,y+b,z1)),m)
    f(g,wd-g,-.022,.022,F+.01,F+h-.01,mat)
    for z in(.15,h/2-.05,h-.3):
        for s in(-1,1): f(g+.03,wd-g-.03,*sorted((s*.022,s*.04)),F+z,F+z+.13,TR)
    for s in(-1,1): f(wd-.12,wd-.09,*sorted((s*.022,s*.075)),F+1.,F+1.03,'plaster_stone_wall_01'); f(wd-.2,wd-.09,*sorted((s*.06,s*.078)),F+1.,F+1.03,'plaster_stone_wall_01')
    D.out(name,(x,y,F),False)
door('door_a',0,2.1,(1.,-Y+T/2),1.,'green_rough_planks'); door('door_b',1,2.05,(0.,-2.6),.9,'raw_plank_wall')
bpy.ops.export_scene.gltf(filepath='/root/gf/a/map/house.glb',export_format='GLB',export_tangents=True,export_vertex_color='ACTIVE',export_all_vertex_colors=True)
print('OK',len(W.f),len(N.f),[o.name for o in bpy.context.scene.objects])
