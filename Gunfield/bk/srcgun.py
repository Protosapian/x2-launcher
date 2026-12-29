from gl import *
from PIL import Image,ImageDraw
def verts(g,skip=(),bind=True):
    G0=g.glob(np.array([0.])); o=[]
    for i,k in enumerate(g.N):
        if 'mesh' not in k: continue
        for m in g.j['meshes'][k['mesh']]['primitives']:
            v=g.acc(m['attributes']['POSITION']).astype(float); f=g.acc(m['indices']).reshape(-1,3)
            mat=g.j['materials'][m['material']]['name'] if 'material' in m else ''
            if not(bind and 'skin' in k): v=v@G0[i][0,:3,:3].T+G0[i][0,:3,3]
            o.append((k['name'],mat,v,f))
    return o
def side(parts,ax,fn,W=1600,rng=None,H=700):
    # ax=(horizontal axis idx, sign, vert idx)
    im=Image.new('RGB',(W,H),'white'); d=ImageDraw.Draw(im,'RGBA'); cols=[(200,60,60,70),(60,60,200,70),(60,160,60,90),(200,160,0,90),(160,0,160,90),(0,160,160,90),(90,90,90,70)]
    a=np.concatenate([p[2] for p in parts]); h,s,v=ax; lo=a[:,h].min() if rng is None else rng[0]; hi=a[:,h].max() if rng is None else rng[1]; vm=a[:,v].max()+.01*(hi-lo); sc=(W-60)/(hi-lo)
    for q,p in enumerate(parts):
        X=(p[2][:,h]-lo)*sc+50; X=X if s>0 else W-X; Y=(vm-p[2][:,v])*sc+20
        for t in p[3]: d.polygon([(X[k],Y[k]) for k in t],fill=cols[q%7])
        d.text((60+q%6*250,H-60+q//6*20),p[0][:30],fill=cols[q%7][:3])
    for k in range(0,41):
        u=lo+(hi-lo)*k/40; x=(u-lo)*sc+50; x=x if s>0 else W-x; d.line([(x,0),(x,12 if k%5 else 25)],fill='black'); 
        if k%5==0: d.text((x+2,12),f'{u:.3f}',fill='black')
    for k in range(0,30):
        y=20+k*sc*(hi-lo)/40
        if y<H: d.line([(0,y),(8,y)],fill='black'); d.text((9,y-5),f'{vm-k*(hi-lo)/40:.3f}',fill='black')
    im.save(fn)
if __name__=='__main__':
    import sys
    a=verts(G('~/obj/9c0503.glb')); side([p for p in a if p[0]!='Object_51'],(2,1,1),'hk.png')
    a=verts(G('~/obj/a0e1e5.glb')); side([p for p in a if p[0]!='Object_65'],(2,1,1),'akm.png')
    a=verts(G('~/obj/9bb8f1.glb')); print([(p[0],p[2].min(0).round(3),p[2].max(0).round(3)) for p in a]); side(a,(0,1,1),'m4.png')
    a=verts(G('~/obj/384565.glb')); print([(p[0],p[2].min(0).round(2),p[2].max(0).round(2)) for p in a]); side(a,(0,1,1),'ak.png')
