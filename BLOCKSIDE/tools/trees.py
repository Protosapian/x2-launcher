import numpy as np, os
from glb import *
from PIL import Image, ImageDraw
O = os.path.expanduser('~/city/game/assets/')
rng = np.random.default_rng(5)
S = 1024; im = Image.new('RGBA', (S, S), (52, 74, 28, 0)); d = ImageDraw.Draw(im)
def leaf(x, y, a, l, c):
    p = []
    for t in np.linspace(0, np.pi*2, 14, endpoint=False): u, v = np.cos(t)*l/2+l/2, np.sin(t)*l*.24*(1-.35*np.cos(t)); p.append((x+u*np.cos(a)-v*np.sin(a), y+u*np.sin(a)+v*np.cos(a)))
    d.polygon(p, fill=c+(255,)); d.line([(x, y), (x+l*np.cos(a), y+l*np.sin(a))], fill=tuple(int(q*1.25) for q in c)+(255,), width=1)
def twig(x, y, a, n):
    for i in range(n):
        x2, y2 = x+np.cos(a)*26, y+np.sin(a)*26; d.line([(x, y), (x2, y2)], fill=(60, 46, 30, 255), width=3); x, y = x2, y2; a += rng.normal(0, .18)
        for s in (-1, 1): k = rng.uniform(.62, 1.15); leaf(x, y, a+s*rng.uniform(.5, 1.2), rng.uniform(44, 70), (int(62*k), int(92*k), int(32*k)))
for b in range(26):
    a = b/26*2*np.pi+rng.normal(0, .1); r0 = rng.uniform(0, 150); twig(S/2+np.cos(a)*r0, S/2+np.sin(a)*r0, a, int((S/2-60-r0)/26))
im = im.resize((512, 512), Image.LANCZOS); a = np.array(im); m = a[..., 3] > 60; a[~m, :3] = a[m][:, :3].mean(0); Image.fromarray(a).save(O+'tex/leaves.png')
im = Image.new('RGBA', (256, 512), (60, 90, 40, 0)); d = ImageDraw.Draw(im); d.line([(128, 512), (128, 10)], fill=(96, 100, 50, 255), width=7)
for i in range(60): y = 500-i*8; l = 118*np.sin(min(1, (i+6)/22)*np.pi/2)*(1-max(0, i-35)/32); [d.polygon([(128, y), (128+s*l*.6, y-22), (128+s*l, y-10-rng.uniform(0, 30)), (128+s*l*.6, y-12), (128, y+4)], fill=(int(50+rng.uniform(0, 26)), int(88+rng.uniform(0, 26)), 38, 255)) for s in (-1, 1)]
a = np.array(im); m = a[..., 3] > 60; a[~m, :3] = a[m][:, :3].mean(0); Image.fromarray(a).save(O+'tex/palm.png')
def tube(P, R, seg=7):
    v, n, u, f = [], [], [], []
    for i, (p, r) in enumerate(zip(P, R)):
        q = P[min(i+1, len(P)-1)]-P[max(i-1, 0)]; q /= np.linalg.norm(q); a = np.cross(q, [0, 0, 1.0] if abs(q[2]) < .9 else [1.0, 0, 0]); a /= np.linalg.norm(a); b = np.cross(q, a)
        for s in range(seg+1): t = s/seg*2*np.pi; k = a*np.cos(t)+b*np.sin(t); v.append(p+k*r); n.append(k); u.append([s/seg*2, i*.7])
    for i in range(len(P)-1):
        for s in range(seg): a = i*(seg+1)+s; b = a+seg+1; f += [[a, a+1, b], [a+1, b+1, b]]
    return map(np.array, (v, n, u, f))
def out(name, prims):
    b = Buf(); pr = []
    for k, (v, n, u, f) in enumerate(prims): pr.append(dict(attributes=dict(POSITION=b.add(v.astype('float32'), 'VEC3', 34962, True), NORMAL=b.add(n.astype('float32'), 'VEC3', 34962), TEXCOORD_0=b.add(u.astype('float32'), 'VEC2', 34962)), indices=b.add(f.astype('uint32').ravel(), 'SCALAR', 34963), material=k))
    save(O+f'props/{name}.glb', dict(meshes=[dict(name=name, primitives=pr)], nodes=[dict(name=name, mesh=0)], materials=[dict(name='bark'), dict(name='leaves', doubleSided=True, alphaMode='MASK')], scenes=[dict(nodes=[0])]), b); print(name, sum(len(p[3]) for p in prims))
def merge(L):
    o = 0; V, N, U, F = [], [], [], []
    for v, n, u, f in L: V.append(v); N.append(n); U.append(u); F.append(f+o); o += len(v)
    return tuple(map(np.concatenate, (V, N, U, F)))
def card(c, nrm, up, w, h, ctr):
    r = np.cross(up, nrm); r /= np.linalg.norm(r); up = np.cross(nrm, r); v = np.array([c-r*w-up*h, c+r*w-up*h, c+r*w+up*h, c-r*w+up*h]); n = v-ctr; n /= np.linalg.norm(n, axis=1, keepdims=True); n[:, 1] += .35; n /= np.linalg.norm(n, axis=1, keepdims=True)
    return v, n, np.array([[0, 1], [1, 1], [1, 0], [0, 0.]]), np.array([[0, 1, 2], [0, 2, 3]])
def tree(name, h, rad, nb, leafs, seed):
    global rng; rng = np.random.default_rng(seed); T, L = [], []; P = np.array([[0, 0, 0], [.04, h*.25, .02], [-.03, h*.45, .05], [.06, h*.7, 0], [0, h*.92, .03]]); T.append(tuple(tube(P, np.array([.2, .15, .13, .08, .03])*h/8))); ctr = np.array([0, h*.62, 0]); tips = [P[4]]
    for i in range(nb):
        t = rng.uniform(.38, .8); a = i*2.4+rng.normal(0, .3); p = np.array([0, h*t, 0]); l = rad*rng.uniform(.65, 1)*(1.15-abs(t-.55)); d = np.array([np.cos(a), rng.uniform(.35, .8), np.sin(a)]); q = [p, p+d*l*.45, p+d*l*.8+[0, .15, 0], p+d*l+[0, .35, 0]]; T.append(tuple(tube(np.array(q), np.array([.07, .05, .03, .012])*h/8, 5))); tips += [q[2], q[3]]
    for i in range(leafs):
        c = tips[i % len(tips)]+rng.normal(0, rad*.2, 3); nr = c-ctr+rng.normal(0, .7, 3); nr /= np.linalg.norm(nr); s = rng.uniform(.75, 1.15)*rad*.42; L.append(card(c, nr, np.array([rng.normal(0, .5), 1, rng.normal(0, .5)]), s, s, ctr))
    out(name, [merge(T), merge(L)])
tree('tree_a', 7.5, 2.5, 13, 62, 1); tree('tree_b', 9.5, 2.9, 16, 74, 2); tree('tree_c', 6, 2.1, 10, 48, 3)
rng = np.random.default_rng(9); T = [tuple(tube(np.array([[0, 0, 0], [.1, 2.2, 0], [.35, 4.6, .05], [.8, 7.2, .1]]), np.array([.2, .15, .13, .12])))]; L = []
for i in range(15):
    a = i*2.4; top = np.array([.8, 7.2, .1]); dr = np.array([np.cos(a), 0, np.sin(a)]); el = .9-i*.075; pts = []; p = top.copy(); 
    for k in range(5): pts.append(p.copy()); p = p+(dr*np.cos(el)+np.array([0, 1, 0])*np.sin(el))*.62; el -= .42
    s = np.cross(dr, [0, 1, 0]); v, n, u, f = [], [], [], []
    for k, q in enumerate(pts):
        for j, x in enumerate((-1, 0, 1)): v.append(q+s*x*.42+np.array([0, -abs(x)*.12, 0])); n.append([dr[0]*.3+s[0]*x*.3, .9, dr[2]*.3+s[2]*x*.3]); u.append([.5+x*.5, 1-k/4])
    for k in range(4):
        for j in range(2): a0 = k*3+j; f += [[a0, a0+1, a0+4], [a0, a0+4, a0+3]]
    L.append(tuple(map(np.array, (v, n, u, f))))
out('palm', [merge(T), merge(L)])
rng = np.random.default_rng(4); L = [card(np.array([rng.normal(0, .35), rng.uniform(.25, .75), rng.normal(0, .3)]), (lambda k: k/np.linalg.norm(k))(rng.normal(0, 1, 3)+[0, .3, 0]), np.array([0, 1, .1]), .5, .5, np.array([0, .2, 0])) for _ in range(16)]
out('bush', [tuple(tube(np.array([[0, 0, 0], [0, .4, 0]]), np.array([.05, .02]), 4)), merge(L)])
