import numpy as np,os
from PIL import Image,ImageFilter
from scipy.ndimage import gaussian_filter as gf,gaussian_filter1d as g1
r=np.random.default_rng(4); D=os.path.expanduser('~/gf/a/man/')
nz=lambda s,n=512:(lambda a:(a-a.min())/(a.max()-a.min()))(gf(r.random((n,n)),s,mode='wrap'))
fib=(lambda a:(a-a.min())/(a.max()-a.min()))(gf(r.random((512,512)),(26,1.6),mode='wrap')); fib2=(lambda a:(a-a.min())/(a.max()-a.min()))(gf(r.random((512,512)),(9,1.),mode='wrap'))
lo=nz(22); md=nz(7); hi=nz(2)
base=np.stack([.33+.22*fib+.12*fib2,.035+.06*fib*fib2+.02*hi,.03+.045*fib*fib2+.015*hi],-1)*(.55+.75*md[...,None])
fat=np.clip((lo*.7+hi*.45-.72)*9,0,1)[...,None]; base=base*(1-fat)+np.stack([.62+.1*hi,.40+.12*hi,.22+.08*hi],-1)*fat*.9
clot=np.clip((nz(14)-.58)*8,0,1)[...,None]; base=base*(1-clot*.75)+np.array([.075,.004,.006])*clot*.75
Image.fromarray((np.clip(base,0,1)**(1/2.2)*255).astype('u1')).save(D+'flesh.png')
h=gf(fib*.6+fib2*.35+md*.5,1,mode='wrap'); gx=np.roll(h,-1,1)-np.roll(h,1,1); gy=np.roll(h,-1,0)-np.roll(h,1,0); n=np.stack([-gx*9,-gy*9,np.ones_like(h)],-1); n/=np.linalg.norm(n,axis=2,keepdims=True); Image.fromarray(((n*.5+.5)*255).astype('u1')).save(D+'flesh_n.png')
Image.fromarray(np.stack([(q*255).astype('u1') for q in(nz(16),nz(6),nz(2.2))],-1)).save(D+'noise.png')
def splat(n,kind):
    y,x=np.mgrid[:n,:n]; x=x/n*2-1; y=y/n*2-1; a=np.zeros((n,n))
    def blob(cx,cy,R,wob=.3,st=1.,an=0):
        dx,dy=x-cx,y-cy; u=dx*np.cos(an)+dy*np.sin(an); v=-dx*np.sin(an)+dy*np.cos(an); u=u/st; t=np.arctan2(v,u); w=1+sum(wob/k*np.sin(k*t+r.random()*6.28) for k in(2,3,5,7,11)); return np.clip((R*w-np.hypot(u,v))/.012+.5,0,1)
    if kind=='pool':
        a=blob(0,0,.66,.16); f=nz(n/14,n); a=np.clip((.74+f*.22-np.hypot(x,y)*(1+.25*nz(n/6,n)))/.05,0,1)
    elif kind=='drop':
        a=blob(0,0,.42,.10)
        for _ in range(14): t=r.random()*6.28; d=.5+.4*r.random(); a=np.maximum(a,blob(d*np.cos(t),d*np.sin(t),.012+.03*r.random()**2,.1,1.5,t))
    else:
        a=blob(0,0,.2+.06*r.random(),.45)
        for _ in range(70):
            t=r.normal(0,.55) if kind=='spray' else r.random()*6.28; d=.95*r.random()**.6; R=.075*r.random()**2.6*(1.15-d)+.007; a=np.maximum(a,blob(d*np.cos(t)-(.45 if kind=='spray' else 0),d*np.sin(t),R,.18,1+2.2*d*r.random(),t))
    e=np.maximum(np.abs(x),np.abs(y)); a*=np.clip((1-e)*14,0,1); return a
for i,k in enumerate(['splat','splat','spray','spray','drop','pool']):
    n=512 if k!='drop' else 128; a=splat(n,k); th=gf(a,n/28); c=np.stack([.095-.07*th,.0022*np.ones_like(th),.0026*np.ones_like(th)],-1)
    Image.fromarray(np.dstack([(np.clip(c,0,1)**(1/2.2)*255).astype('u1'),(a*(.82+.18*th)*255).astype('u1')])).save(D+f'blood{i}.png')
    if k=='pool': Image.fromarray(np.stack([np.full_like(a,255),np.full_like(a,18),np.zeros_like(a)],-1).astype('u1')).save(D+'wet.png')
