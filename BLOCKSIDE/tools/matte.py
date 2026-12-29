import sys, os, numpy as np
from PIL import Image
H = os.path.expanduser('~/city/'); rng = np.random.default_rng(4)
def grain(n, s):
    a = rng.normal(size=(n//s, n//s)); a = np.asarray(Image.fromarray(np.uint8((a*40+128).clip(0, 255))).resize((n, n), 3), np.float32)/128-1; return a
for k in sys.argv[1:]:
    c, n, o = (np.asarray(Image.open(f'{H}tools/baked/{k}_{q}.webp').convert('RGB').resize((r, r), 3), np.float32)/255 for q, r in (('c', 2048), ('n', 2048), ('o', 1024)))
    fine, mid = grain(2048, 1), grain(2048, 5); met = np.asarray(Image.fromarray(np.uint8(o[..., 2]*255)).resize((2048, 2048), 3), np.float32)/255
    l = c.mean(2, keepdims=True); sat = c.max(2, keepdims=True)-c.min(2, keepdims=True); grey = np.clip(1-sat*6, 0, 1)
    # bright blotches on dark metal read as chipped toy paint, so they are pulled down hard; thin edge wear survives
    lim = .2+.55*(np.clip(l, 0, 1)-.2); d = np.where((l > .2) & (l < .52), lim/np.maximum(l, .01), 1); c = c*(1+(d-1)*grey)
    st = np.clip((l-.5)*6, 0, 1)*grey*np.clip(met[..., None]*2-.8, 0, 1); c = c*(1-.36*st)
    c = c.mean(2, keepdims=True)*(1-.82)+c*.82; c *= np.array([1.07, 1.01, .9])*grey+(1-grey)*np.array([.9, .86, .82])
    c = c*(1+(fine[..., None]*.1+mid[..., None]*.09)*(1-st*.75))+.006
    n[..., 0] += (np.roll(fine, 1, 1)-fine)*.032*(1-st[..., 0]*.85); n[..., 1] += (np.roll(fine, 1, 0)-fine)*.032*(1-st[..., 0]*.85)
    r = .4+o[..., 1]*.58+grain(1024, 2)*.05; m = o[..., 2]*.5
    s1 = np.asarray(Image.fromarray(np.uint8(st[..., 0]*255)).resize((1024, 1024), 3), np.float32)/255; r = r*(1-s1)+(.24+o[..., 1]*.5)*s1; m = m*(1-s1)+o[..., 2]*.85*s1
    for q, a, z in (('c', c, 88), ('n', n, 88), ('o', np.dstack([o[..., 0]**1.25, r, m]), 84)): Image.fromarray(np.uint8(a.clip(0, 1)*255+.5)).save(f'{H}game/assets/guns/{k}_{q}.webp', quality=z, method=4)
