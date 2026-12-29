import numpy as np, os
from PIL import Image, ImageDraw
O = os.path.expanduser('~/city/game/assets/tex/'); N = 512
def noise(beta, seed, lo=1, hi=1e9, n=N):
    r = np.random.default_rng(seed); f = np.fft.fft2(r.normal(size=(n, n))); k = np.hypot(*np.meshgrid(np.fft.fftfreq(n)*n, np.fft.fftfreq(n)*n)); k[0, 0] = 1
    f *= k**(-beta/2)*(k >= lo)*(k <= hi); x = np.fft.ifft2(f).real; return (x-x.mean())/x.std()
def col(a, name, q=88): Image.fromarray(np.clip(a*255, 0, 255).astype(np.uint8)).save(O+name+'.webp', quality=q)
def nrm(h, name, s=2.0):
    dx = (np.roll(h, -1, 1)-np.roll(h, 1, 1))*s; dy = (np.roll(h, -1, 0)-np.roll(h, 1, 0))*s; n = np.dstack([-dx, dy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True); col(n*.5+.5, name+'_n', 92)
def C(base, *t): return np.array(base)[None, None]*(1+sum(a[..., None]*k for a, k in t))
y, x = np.mgrid[:N, :N]
f = noise(.3, 1, 40); m = noise(2.2, 2); s = noise(1.2, 3, 8); stones = np.clip(noise(0, 7, 60, 150)-1.1, 0, 2)
crack = np.abs(noise(2.6, 12, 2)); crack = np.exp(-(crack/.018)**2)*(noise(2, 13) > .5)
col(C((.2, .2, .205), (f, .11), (m, .07), (s, .05), (stones, .25))*(1-.55*crack[..., None]), 'asphalt'); nrm(f*.05+stones*.12-crack*.4, 'asphalt', 1.6)
g = np.minimum(np.minimum(x % 256, 256-x % 256), np.minimum(y % 256, 256-y % 256)); j = np.clip(1-g/3.0, 0, 1); tone = np.random.default_rng(3).normal(0, 1, (2, 2)).repeat(256, 0).repeat(256, 1); stain = np.clip(noise(2.4, 22)-1, 0, 2)
col(C((.49, .48, .46), (f, .06), (m, .06), (s, .04), (tone, .035), (stain, -.12))*(1-.5*j[..., None]), 'sidewalk'); nrm(f*.03-j*.5, 'sidewalk', 1.6)
form = np.clip(1-np.abs((y % 128)-64)/1.4, 0, 1); streak = noise(2, 31)[0][None].repeat(N, 0)*.5
col(C((.62, .61, .585), (f, .035), (m, .06), (s, .04), (streak, .05), (form, -.1)), 'concrete'); nrm(f*.02+s*.03-form*.2, 'concrete', 1.6)
R = 16; bh = N//32; bw = N//8; row = y//bh; xo = (x+(row % 2)*bw//2) % N; bx = xo//bw; u, v = xo % bw, y % bh; e = np.minimum(np.minimum(u, bw-1-u), np.minimum(v, bh-1-v)*1.0); mort = np.clip(1.6-e, 0, 1); t = np.random.default_rng(8).normal(0, 1, (32, 8))[row, bx]
br = C((.47, .225, .165), (t, .14), (f, .1), (m, .07)); mo = C((.55, .52, .48), (f, .08)); col(br*(1-mort[..., None])+mo*mort[..., None], 'brick'); nrm(-mort*.5+f*.04, 'brick', 1.5)
bl = noise(.6, 41, 20); tuft = noise(1.6, 42, 4)
gr = C((.16, .235, .075), (bl, .24), (m, .12), (tuft, .1)); gr[..., 0] *= 1+.12*noise(2, 43); col(gr, 'grass'); nrm(bl*.12, 'grass', 1.4)
col(C((.72, .63, .47), (f, .05), (m, .05), (s, .04)), 'sand'); nrm(noise(1.8, 51, 6)*.12+f*.02, 'sand', 1.4)
col(C((.30, .295, .29), (noise(0, 61, 60, 180), .22), (m, .1)), 'gravel'); nrm(noise(0, 61, 60, 180)*.12, 'gravel', 1.5)
w = np.array(Image.fromarray(np.uint8(np.clip(noise(1.4, 71)*40+128, 0, 255))).resize((N*8, N)).crop((0, 0, N, N))).astype(float)/128-1
col(np.clip(.5+.5*np.dstack([f*.1+s*.12+m*.08]*3), 0, 1), 'grunge')
g3 = np.clip(noise(.5, 81, 30)*.1+.5, 0, 1); nrm(noise(.4, 82, 30)*.035, 'micro', 1.6)
def blob(n, fn, name):
    yy, xx = np.mgrid[:n, :n]; r = np.hypot(xx-n/2+.5, yy-n/2+.5)/(n/2); a = np.arctan2(yy-n/2, xx-n/2); col4 = fn(r, a, n); Image.fromarray((np.clip(col4, 0, 1)*255).astype(np.uint8), 'RGBA').save(O+name+'.png')
def rgba(c, al): return np.dstack([np.broadcast_to(k, al.shape) for k in c]+[al])
nz = lambda n, b, s: noise(b, s, n=n)
blob(128, lambda r, a, n: rgba((1, 1, 1), np.clip(1-r, 0, 1)**1.6*np.clip(.75+.35*nz(n, 2.4, 90), 0, 1)), 'smoke')
def fl(r, a, n):
    sp = .35+.3*np.abs(np.sin(a*2.5+.6))**5+.28*np.abs(np.sin(a*4+1))**9; al = np.clip(1-r/np.maximum(sp*1.35, .01), 0, 1)**.8; return rgba((1, .8*np.clip(al*1.5+.35, 0, 1), .35+.6*al**2), np.clip(al*1.5, 0, 1))
blob(128, fl, 'flash')
def hole(r, a, n):
    k = 1+.18*nz(n, 1.5, 91); core = np.clip((.26-r*k)*20, 0, 1); rim = np.clip(1-np.abs(r*k-.32)*6, 0, 1); al = np.maximum(core, rim*.75)*np.clip((1-r)*4, 0, 1); c = .02+rim*.35*(1-core); return rgba((c, c, c), al)
blob(64, hole, 'hole')
def blood(r, a, n): k = nz(n, 2.6, 92)*.22+r; al = np.clip((.55-k)*9, 0, 1); return rgba((.22, .008, .006), al*.93)
blob(128, blood, 'blood')
blob(128, lambda r, a, n: rgba((.015, .014, .013), np.clip((.85-r+.12*nz(n, 2, 93))*1.7, 0, 1)*.9), 'scorch')
blob(64, lambda r, a, n: rgba((1, 1, 1), np.clip(1-r, 0, 1)**2.2), 'glow')
col(np.clip(.5+.17*np.dstack([noise(2.6, 101)]*3), 0, 1), 'cloud', 92)
