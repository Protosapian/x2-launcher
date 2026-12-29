import sys, os, json, re, numpy as np
from PIL import Image, ImageEnhance, ImageDraw
import bpy, bmesh
H = os.path.expanduser('~')
MP = H + '/dl/assets/mpfb/mpfb2-master/src/mpfb/data/'
MH = H + '/dl/assets/mh/makehuman-master/makehuman/data/targets/macrodetails/'
PD = H + '/dl/assets/mhdata/package/public/data/'
OUT = H + '/city/game/assets/people/'
os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, H + '/city/tools')
from glb import write_glb
from mathutils.bvhtree import BVHTree
from scipy.spatial import cKDTree
EX = H + '/dl/assets/mh/makehuman-master/makehuman/data/targets/expression/units/'

V, VT, groups, g = [], [], {}, None
for l in open(MP + '3dobjs/base.obj'):
    p = l.split()
    if not p: continue
    if p[0] == 'v': V.append([float(x) for x in p[1:4]])
    elif p[0] == 'vt': VT.append([float(x) for x in p[1:3]])
    elif p[0] == 'g': g = p[1]; groups.setdefault(g, [])
    elif p[0] == 'f': groups[g].append([[int(y) if y else 0 for y in x.split('/')[:2]] for x in p[1:]])
V, VT = np.array(V), np.array(VT)
RIG = json.load(open(MP + 'rigs/standard/rig.mixamo.json'))['bones']
WG = json.load(open(MP + 'rigs/standard/weights.mixamo.json'))['weights']
order = []
def visit(n):
    order.append(n)
    for k in RIG:
        if RIG[k]['parent'] == n: visit(k)
visit('mixamorig:Hips')
NAMES = [n.split(':')[1] for n in order]
PAR = [order.index(RIG[n]['parent']) if RIG[n]['parent'] else -1 for n in order]
W = np.zeros((len(V), len(order)), np.float32)
for i, n in enumerate(order):
    for v, w in WG[n]: W[v, i] = w

def target(name):
    d = np.zeros_like(V)
    for l in open(MH + name + '.target'):
        p = l.split()
        if len(p) == 4 and p[0][0] != '#': d[int(p[0])] = [float(x) for x in p[1:]]
    return d

def body(sex, race, age, muscle='averagemuscle', weight='averageweight', mix=0.0):
    b = V + target(f'{race}-{sex}-{age}') + target(f'universal-{sex}-{age}-{muscle}-{weight}')
    return b

def expr(race, n):
    d = np.zeros_like(V)
    for l in open(EX + race + '/' + n + '.target'):
        p = l.split()
        if len(p) == 4 and p[0][0] != '#': d[int(p[0])] = [float(x) for x in p[1:]]
    return d

def ambient(P, N, I):
    t = BVHTree.FromPolygons(P.tolist(), I.reshape(-1, 3).tolist(), all_triangles=True); k = 40; i = np.arange(k)+.5; r = np.sqrt(i/k); a = i*2.399963; hz = np.sqrt(1-i/k)
    n = N/np.maximum(np.linalg.norm(N, axis=1, keepdims=True), 1e-6); up = np.where(np.abs(n[:, 1:2]) < .9, [[0, 1, 0]], [[1, 0, 0]]); x = np.cross(up, n); x /= np.maximum(np.linalg.norm(x, axis=1, keepdims=True), 1e-6); y = np.cross(n, x); o = np.ones(len(P))
    u, inv = np.unique(np.round(np.c_[P, n*4], 3), axis=0, return_inverse=True); inv = inv.ravel(); first = np.zeros(len(u), int); first[inv] = np.arange(len(P)); q = np.ones(len(u))
    for j, v in enumerate(first):
        D = x[v]*(r*np.cos(a))[:, None]+y[v]*(r*np.sin(a))[:, None]+n[v]*hz[:, None]; O = P[v]+n[v]*.006; h = 0.
        for d in D:
            c = t.ray_cast(O, d, .4)[3]
            if c is not None: h += 1-(c/.4)**.6
        q[j] = 1-h/k
    return q[inv]

def joints(B):
    J = []
    for n in order:
        h = RIG[n]['head']
        if h['strategy'] == 'CUBE':
            ids = sorted({q[0]-1 for f in groups[h['cube_name']] for q in f})
        else: ids = h['vertex_indices']
        J.append(B[ids].mean(0))
    return np.array(J)

def load_proxy(path):
    d = json.load(open(path)); f = d['faces']; i = 0; F, U = [], []
    while i < len(f):
        t = f[i]; i += 1; n = 4 if t & 1 else 3
        F.append(f[i:i+n]); i += n
        if t & 2: i += 1
        if t & 4: i += 1
        if t & 8: U.append(f[i:i+n]); i += n
        else: U.append([0]*n)
        if t & 16: i += 1
        if t & 32: i += n
        if t & 64: i += 1
        if t & 128: i += n
    m = d['metadata']
    dv = m.get('deleteVerts') or []
    return dict(ref=np.array(d['ref_vIdxs']), w=np.array(d['weights']), off=np.array(d['offsets']),
                F=F, U=U, uv=np.array(d['uvs'][0]).reshape(-1, 2), dv=np.array(dv, bool) if len(dv) else None,
                tex=os.path.join(os.path.dirname(path), d['materials'][0].get('mapDiffuse') or ''), mat=d['materials'][0])

def fit(p, B, k=1.0): return (B[p['ref']] * p['w'][:, :, None]).sum(1) + p['off'] * k
def fitw(p):
    r = (W[p['ref']] * np.clip(p['w'], 0, 1)[:, :, None]).sum(1)
    return r / np.maximum(r.sum(1, keepdims=True), 1e-6)

def make_obj(name, verts, faces, uvs, weights, ratio):
    me = bpy.data.meshes.new(name); me.from_pydata([tuple(v) for v in verts], [], faces); 
    ul = me.uv_layers.new(name='uv'); 
    ul.data.foreach_set('uv', np.array([c for f in uvs for c in f], np.float32).ravel())
    ob = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(ob)
    for j, n in enumerate(NAMES):
        idx = np.nonzero(weights[:, j] > 1e-3)[0]
        if len(idx):
            vg = ob.vertex_groups.new(name=n)
            for i in idx: vg.add([int(i)], float(weights[i, j]), 'REPLACE')
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    bm = bmesh.new(); bm.from_mesh(me)
    loose = [v for v in bm.verts if not v.link_faces]; bmesh.ops.delete(bm, geom=loose, context='VERTS'); bm.to_mesh(me); bm.free()
    if ratio < 1:
        m = ob.modifiers.new('d', 'DECIMATE'); m.ratio = ratio; m.use_collapse_triangulate = True; m.delimit = {'UV'}
        bpy.ops.object.modifier_apply(modifier='d')
    return ob

def extract(ob):
    me = ob.data; me.calc_loop_triangles(); n = len(me.loops)
    co = np.zeros(len(me.vertices)*3, np.float32); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3)
    for p in me.polygons: p.use_smooth = True
    vn = np.zeros(len(me.vertices)*3, np.float32); me.vertices.foreach_get('normal', vn); vn = vn.reshape(-1, 3)
    uv = np.zeros(n*2, np.float32); me.uv_layers[0].data.foreach_get('uv', uv); uv = uv.reshape(-1, 2)
    li = np.zeros(n, np.int32); me.loops.foreach_get('vertex_index', li)
    tr = np.zeros(len(me.loop_triangles)*3, np.int32); me.loop_triangles.foreach_get('loops', tr)
    gi = {vg.index: NAMES.index(vg.name) for vg in ob.vertex_groups}
    w = np.zeros((len(me.vertices), len(NAMES)), np.float32)
    for v in me.vertices:
        for e in v.groups: w[v.index, gi[e.group]] = e.weight
    key = np.concatenate([li[:, None], np.round(uv*8192).astype(np.int32)], 1)
    u, first, inv = np.unique(key, axis=0, return_index=True, return_inverse=True); inv = inv.ravel()
    vi = li[first]
    return co[vi], vn[vi], uv[first], w[vi], inv[tr]

def recolor(im, hue=None, sat=1.0, val=1.0, tint=None, region=None):
    a = np.asarray(im.convert('RGB')).astype(np.float32) / 255
    if tint is not None:
        if region is not None:
            k0 = region(a)[..., 0] > 0; base = np.array([.17, .36, .6]); odd = np.abs(a-base).sum(2) > .22
            a[k0 & odd] = base
        l = a.mean(2, keepdims=True); lm = l.mean() if region is None else l[region(a) > 0].mean(); t = np.clip(l / max(lm, .02) * np.array(tint)[None, None], 0, 1)
        k = 1.0 if region is None else region(a)
        a = a*(1-k) + t*k
    a = np.clip(a*val, 0, 1)
    return Image.fromarray((a*255).astype(np.uint8))

def blue_shirt(a):
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    m = np.zeros(a.shape[:2], np.float32); return m[..., None]

RECT = dict(skin=(0, 0, 512, 512), suit=(512, 0, 512, 512), hair=(0, 512, 512, 512), shoes=(512, 512, 512, 256), eyes=(512, 768, 128, 128), brow=(640, 768, 256, 128), extra=(896, 768, 128, 128), beard=(512, 896, 256, 128))
SKINS = {k: v for k, v in [
 ('mc', 'young_caucasian_male/textures/young_lightskinned_male_diffuse.png'), ('mc2', 'young_caucasian_male/textures/young_lightskinned_male_diffuse2.png'),
 ('ma', 'young_asian_male/textures/young_lightskinned_male_diffuse3.png'), ('mb', 'young_african_male/textures/young_darkskinned_male_diffuse.png'),
 ('mcm', 'middleage_caucasian_male/textures/middleage_lightskinned_male_diffuse.png'), ('mbm', 'middleage_african_male/textures/middleage_darkskinned_male_diffuse.png'),
 ('mco', 'old_caucasian_male/textures/old_lightskinned_male_diffuse.png'), ('mam', 'middleage_asian_male/textures/middleage_lightskinned_male_diffuse2.png'),
 ('fc', 'young_caucasian_female/textures/young_lightskinned_female_diffuse.png'), ('fc2', 'young_caucasian_female/textures/young_lightskinned_female_diffuse2.png'),
 ('fa', 'young_asian_female/textures/young_lightskinned_female_diffuse3.png'), ('fb', 'young_african_female/textures/young_darkskinned_female_diffuse.png'),
 ('fcm', 'middleage_caucasian_female/textures/middleage_lightskinned_female_diffuse.png'), ('fbm', 'middleage_african_female/textures/middleage_darkskinned_female_diffuse.png')]}

def build(name, sex, race, age, skin, suit, shoes, hair, eye='brown', brow='eyebrow001', muscle='averagemuscle', weight='averageweight', tint=None, tintmask=None, haircol=None, extras=(), beard=None):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    B = body(sex, race, age, muscle, weight); J = joints(B)
    atlas = Image.new('RGBA', (1024, 1024), (90, 90, 90, 255))
    def put(im, r, alpha=False):
        x, y, w, h = RECT[r]; im = im.convert('RGBA').resize((w, h), Image.LANCZOS)
        if not alpha: im.putalpha(255)
        else:
            a = np.array(im).astype(np.float32); al = a[..., 3:4]/255
            m = al[..., 0] > .5
            if m.any(): a[..., :3] = a[..., :3]*np.clip(al*2, 0, 1) + a[..., :3][m].mean(0)*(1-np.clip(al*2, 0, 1))
            im = Image.fromarray(a.astype(np.uint8))
        atlas.paste(im, (x, y))
    nrm = Image.new('RGB', (1024, 1024), (128, 128, 255))
    parts = []
    dele = np.zeros(len(V), bool)
    def add(path, r, ratio, k=1.0, alpha=False, img=None):
        p = load_proxy(PD + path)
        if p['dv'] is not None: dele[:len(p['dv'])] |= p['dv'][:len(dele)]
        im = img(Image.open(p['tex'])) if img else Image.open(p['tex'])
        td = os.path.dirname(PD + path) + '/textures'; nm = [x for x in os.listdir(td) if re.search(r'_(normal|nrm|nrml|normals)\.', x, re.I)] if os.path.isdir(td) else []
        if nm and r in ('suit', 'shoes'): x, y, w, h = RECT[r]; nrm.paste(Image.open(td + '/' + nm[0]).convert('RGB').resize((w, h), Image.LANCZOS), (x, y))
        put(im, r, alpha); parts.append((r, fit(p, B, k), p['F'], [[p['uv'][i] for i in u] for u in p['U']], fitw(p), ratio))
    ci = (lambda im: recolor(im, tint=tint, region=tintmask)) if tint is not None else None
    if suit == 'male_casualsuit06': ci = tee
    add(f'proxies/clothes/{suit}/{suit}.json', 'suit', 1 if suit not in ('male_casualsuit01', 'male_elegantsuit01') else .5, img=ci)
    add(f'proxies/clothes/{shoes}/{shoes}.json', 'shoes', .6)
    if hair:
        hf = None
        if haircol is not None:
            def hf(im):
                al = im.convert('RGBA').getchannel('A'); q = recolor(im, tint=haircol).convert('RGBA'); q.putalpha(al); return q
        add(f'proxies/hair/{hair}/{hair}.json', 'hair', .6 if hair not in ('short04',) else 1, alpha=True, img=hf)
    add('proxies/eyes/Low-Poly/Low-Poly.json', 'eyes', 1, img=lambda im: Image.open(PD + f'proxies/eyes/Low-Poly/textures/{eye}_eye.png'))
    add(f'proxies/eyebrows/{brow}/{brow}.json', 'brow', 1, alpha=True)
    if beard: add(f'proxies/hair/{beard}/{beard}.json', 'beard', 1, alpha=True)
    put(Image.open(PD + 'skins/' + SKINS[skin]), 'skin')
    F, U = [], []
    for f in groups['body']:
        if any(dele[q[0]-1] for q in f): continue
        F.append([q[0]-1 for q in f]); U.append([VT[q[1]-1] for q in f])
    parts.append(('skin', B, F, U, W/np.maximum(W.sum(1, keepdims=True), 1e-6), .9))
    lo = min(p[1][np.unique(np.concatenate([np.array(f) for f in p[2]]))][:, 1].min() for p in parts if p[0] == 'shoes')
    ex = []
    for e in extras: ex += e(parts, B, J, atlas)
    J0 = J; info = {}
    atlas.save(OUT + name + '.webp', quality=88, method=4); nrm.save(OUT + name + '_n.webp', quality=92, method=4)
    for q, tag in ((1, ''), (.2, '_lo')):
        J = J0
        P, N, T, WW, I, FW = [], [], [], [], [], []; base = 0
        jw = -expr(race, 'mouth-open')[:, 1]; lw = -(expr(race, 'eye-left-closure')+expr(race, 'eye-right-closure'))[:, 1]; jm, lm = jw.max(), max(lw.max(), -lw.min()); fw = np.where(np.abs(lw) > .02*lm, .5-lw/lm*.5*(lw > 0)*.98, .5+np.clip(jw/jm, 0, 1)*.5); used = np.unique(np.concatenate([np.array(f) for f in F])); kd = cKDTree(B[used]); info['jaw'] = round(float(jm), 3); info['lid'] = round(float(lm), 3)
        for r, v, f, u, w, ratio in parts + ex:
            ob = make_obj(r, v, f, u, w, ratio*q); p, n, t, w2, i = extract(ob)
            x, y, rw, rh = RECT[r]; t = np.stack([(x + np.clip(t[:, 0], 0.002, .998)*rw)/1024, (y + (1-np.clip(t[:, 1], .002, .998))*rh)/1024], 1)
            P.append(p); N.append(n); FW.append(fw[used][kd.query(p)[1]] if r == 'skin' else np.full(len(p), .5)); T.append(t); WW.append(w2); I.append(i + base); base += len(p); info[r+tag] = len(i)//3
        P, N, T, WW, I, FW = map(np.concatenate, (P, N, T, WW, I, FW)); AO = ambient(P*.1, N, I)
        if name == 'player' and not tag:
            am = WW[:, [i for i, n in enumerate(NAMES) if n != 'LeftShoulder' and n != 'RightShoulder' and ('Arm' in n or 'Hand' in n)]].sum(1) > .55
            T3 = I.reshape(-1, 3); T3 = T3[am[T3].all(1)]; us = np.unique(T3); mp = np.zeros(len(P), int); mp[us] = np.arange(len(us)); Ja = J.copy(); Ja[:, 1] -= lo
            Pa = P[us].copy(); Pa[:, 1] -= lo; write_glb(OUT + 'arms.glb', Pa*.1, N[us], T[us], mp[T3], WW[us], Ja*.1, PAR, NAMES, np.c_[AO[us], FW[us]])
        P[:, 1] -= lo; J = J.copy(); J[:, 1] -= lo; P *= .1; J *= .1
        write_glb(OUT + name + tag + '.glb', P, N, T, I, WW, J, PAR, NAMES, np.c_[AO, FW])
        np.save(H + f'/city/raw/{name}_J.npy', J)
    print(name, info, 'tris', len(I)//3, 'height', P[:, 1].max(), flush=True)

def lathe(prof, seg, c, sx=1, sz=1):
    v, f, u = [], [], []
    for r, y in prof:
        for s in range(seg):
            a = 2*np.pi*s/seg; v.append([c[0]+r*np.sin(a)*sx, c[1]+y, c[2]+r*np.cos(a)*sz])
    for i in range(len(prof)-1):
        for s in range(seg):
            q = [i*seg+s, i*seg+(s+1) % seg, (i+1)*seg+(s+1) % seg, (i+1)*seg+s]; f.append(q); u.append([(.2, .2), (.3, .2), (.3, .3), (.2, .3)])
    return v, f, u

def onebone(n, bone):
    w = np.zeros((n, len(NAMES)), np.float32); w[:, NAMES.index(bone)] = 1; return w

def police_cap(parts, B, J, atlas):
    d = ImageDraw.Draw(atlas); d.rectangle((896, 768, 1023, 895), fill=(16, 20, 34, 255)); d.rectangle((960, 768, 1023, 831), fill=(8, 8, 9, 255)); d.rectangle((960, 832, 1023, 895), fill=(196, 170, 90, 255))
    hv = B[[q[0]-1 for f in groups['body'] for q in f]]; hd = hv[hv[:, 1] > hv[:, 1].max()-1.6]
    top = hv[:, 1].max(); c = np.array([0, top-.75, (hd[:, 2].max()+hd[:, 2].min())/2-.05]); sx = (hd[:, 0].max()-hd[:, 0].min())/2*1.0; sz = (hd[:, 2].max()-hd[:, 2].min())/2*1.0
    prof = [(1.04, -.05), (1.06, .25), (1.25, .5), (1.2, .66), (.8, .78), (.01, .98)]
    v, f, u = lathe(prof, 20, c, sx, sz)
    n = len(v)
    for s in range(9):
        a = (s/8-.5)*1.9
        for r, y in ((1.05, .03), (1.5, -.22)): v.append([c[0]+r*np.sin(a)*sx, c[1]+y, c[2]+r*np.cos(a)*sz*(1.0 if r < 1.2 else 1.05)])
    for s in range(8):
        k = n+s*2; f.append([k, k+1, k+3, k+2]); u.append([(.7, .8)]*4); f.append([k+2, k+3, k+1, k]); u.append([(.7, .8)]*4)
    n = len(v); zf = c[2]+1.22*sz
    v += [[-.14, c[1]+.2, zf], [.14, c[1]+.2, zf], [.14, c[1]+.44, zf+.1], [-.14, c[1]+.44, zf+.1]]; f.append([n, n+1, n+2, n+3]); u.append([(.75, .25)]*4)
    return [('extra', np.array(v), f, u, onebone(len(v), 'Head'), 1)]

def vest(col, label=None):
    def fn(parts, B, J, atlas):
        d = ImageDraw.Draw(atlas); d.rectangle((768, 896, 1023, 1023), fill=col + (255,))
        rng = np.random.default_rng(3); a = np.array(atlas); a[896:, 768:, :3] = np.clip(a[896:, 768:, :3].astype(int)+rng.integers(-7, 8, (128, 256, 1)), 0, 255); atlas.paste(Image.fromarray(a))
        if label:
            from PIL import ImageFont
            ft = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 34); d.text((896, 960), label, font=ft, fill=(225, 225, 225, 255), anchor='mm')
        s = next(p for p in parts if p[0] == 'suit'); v, F, wt = s[1], s[2], s[4]
        ys = J[NAMES.index('Spine')][1]-.35; yt = J[NAMES.index('LeftArm')][1]+.35
        ax = abs(J[NAMES.index('LeftArm')][0])*.93
        arm = wt[:, [i for i, n in enumerate(NAMES) if 'Arm' in n or 'Hand' in n]].sum(1)
        ok = (v[:, 1] > ys) & (v[:, 1] < yt) & (np.abs(v[:, 0]) < ax) & (arm < .45)
        fs = [f for f in F if all(ok[i] for i in f)]
        used = np.unique(np.concatenate([np.array(f) for f in fs])); mp = {int(i): k for k, i in enumerate(used)}
        nv = np.zeros_like(v)
        for f in fs:
            q = v[f]; n = np.cross(q[2]-q[0], q[-1]-q[1]); n /= np.linalg.norm(n)+1e-9
            for i in f: nv[i] += n
        nv /= np.linalg.norm(nv, axis=1, keepdims=True)+1e-9
        vv = (v+nv*.24)[used]
        def uvf(i):
            x, y = v[i][0], v[i][1]; front = v[i][2] > np.median(v[used][:, 2])
            return (.5+(x if front else -x)/ax*.42, (y-ys)/(yt-ys)*.9+.05)
        RECT['vest'] = (768, 896, 256, 128)
        return [('vest', vv, [[mp[i] for i in f] for f in fs], [[uvf(i) for i in f] for f in fs], wt[used], .6)]
    return fn

def shirt(a):
    y, x = np.mgrid[:a.shape[0], :a.shape[1]]; return ((y < 206) | (x > 380)).astype(np.float32)[..., None]
def tee(im):
    a = np.array(im.convert('RGB')); m = (a[..., 0].astype(int)-a[..., 2] > 25); m[230:] = False
    a[m] = np.median(a[60:180, 60:120].reshape(-1, 3), 0); return Image.fromarray(a)
def shirt_all(a):
    m = np.zeros(a.shape, np.float32)[..., :1]; m[:] = 1; return m
CH = {
 'm01': dict(sex='male', race='caucasian', age='young', skin='mc', suit='male_casualsuit01', shoes='shoes04', hair='short02', eye='blue'),
 'm02': dict(sex='male', race='african', age='young', skin='mb', suit='male_casualsuit05', shoes='shoes05', hair='afro01'),
 'm03': dict(sex='male', race='asian', age='young', skin='ma', suit='male_casualsuit03', shoes='shoes06', hair='short01'),
 'm04': dict(sex='male', race='caucasian', age='old', skin='mco', suit='male_casualsuit05', shoes='shoes01', hair='short02', haircol=(.3, .29, .28), eye='grey'),
 'm05': dict(sex='male', race='caucasian', age='young', skin='mc2', suit='male_casualsuit06', shoes='shoes05', hair='short03', eye='green', muscle='maxmuscle'),
 'm06': dict(sex='male', race='caucasian', age='young', skin='mcm', suit='male_elegantsuit01', shoes='shoes03', hair='short02', eye='grey'),
 'm07': dict(sex='male', race='asian', age='young', skin='mam', suit='male_worksuit01', shoes='shoes02', hair='short04', weight='maxweight'),
 'm08': dict(sex='male', race='african', age='young', skin='mbm', suit='male_casualsuit06', shoes='shoes02', hair='short04', weight='maxweight', beard='Full_beard'),
 'f01': dict(sex='female', race='caucasian', age='young', skin='fc', suit='female_casualsuit01', shoes='shoes06', hair='long01', eye='blue', brow='eyebrow009', tint=(.42, .1, .12), tintmask=shirt),
 'f02': dict(sex='female', race='african', age='young', skin='fb', suit='female_casualsuit02', shoes='shoes05', hair='afro01', brow='eyebrow009', tint=(.62, .46, .12), tintmask=shirt),
 'f03': dict(sex='female', race='asian', age='young', skin='fa', suit='female_elegantsuit01', shoes='shoes03', hair='bob01', brow='eyebrow009'),
 'f04': dict(sex='female', race='caucasian', age='young', skin='fc2', suit='female_casualsuit01', shoes='shoes05', hair='ponytail01', eye='green', brow='eyebrow009', tint=(.16, .3, .2), tintmask=shirt),
 'f05': dict(sex='female', race='caucasian', age='old', skin='fcm', suit='female_elegantsuit01', shoes='shoes03', hair='bob02', eye='grey', brow='eyebrow009', haircol=(.35, .3, .22)),
 'm09': dict(sex='male', race='african', age='old', skin='mbm', suit='male_elegantsuit01', shoes='shoes03', hair='short04', haircol=(.32, .31, .3)),
 'm10': dict(sex='male', race='caucasian', age='young', skin='mcm', suit='male_casualsuit04', shoes='shoes04', hair='short03', beard='Full_beard', tint=(.12, .17, .26), tintmask=shirt),
 'm11': dict(sex='male', race='asian', age='young', skin='ma', suit='male_casualsuit02', shoes='shoes05', hair='short01', tint=(.09, .09, .1), tintmask=shirt),
 'm12': dict(sex='male', race='caucasian', age='young', skin='mc', suit='male_casualsuit06', shoes='shoes06', hair='short02', eye='green', weight='maxweight'),
 'f06': dict(sex='female', race='african', age='young', skin='fbm', suit='female_elegantsuit01', shoes='shoes03', hair='bob01', brow='eyebrow009'),
 'f07': dict(sex='female', race='asian', age='young', skin='fa', suit='female_casualsuit02', shoes='shoes06', hair='ponytail01', brow='eyebrow009', haircol=(.05, .045, .045), tint=(.5, .5, .52), tintmask=shirt),
 'f08': dict(sex='female', race='caucasian', age='young', skin='fc', suit='female_casualsuit02', shoes='shoes05', hair='bob02', eye='green', brow='eyebrow009', tint=(.13, .2, .36), tintmask=shirt),
 'cop1': dict(sex='male', race='caucasian', age='young', skin='mcm', suit='male_casualsuit01', shoes='shoes03', hair='short04', tint=(.055, .075, .14), extras=(police_cap, vest((14, 16, 22), 'POLICE'))),
 'cop2': dict(sex='male', race='african', age='young', skin='mbm', suit='male_casualsuit01', shoes='shoes03', hair='short04', tint=(.055, .075, .14), extras=(police_cap, vest((14, 16, 22), 'POLICE')), muscle='maxmuscle'),
 'gang1': dict(sex='male', race='caucasian', age='young', skin='mc2', suit='male_casualsuit02', shoes='shoes05', hair=None, muscle='maxmuscle', tint=(.36, .05, .05), tintmask=shirt, beard='Full_beard'),
 'gang2': dict(sex='male', race='african', age='young', skin='mb', suit='male_casualsuit04', shoes='shoes06', hair='short04', muscle='maxmuscle', tint=(.36, .05, .05), tintmask=shirt),
 'guard': dict(sex='male', race='african', age='young', skin='mb', suit='male_elegantsuit01', shoes='shoes03', hair='short04', muscle='maxmuscle'),
 'player': dict(sex='male', race='caucasian', age='young', skin='mc2', suit='male_casualsuit05', shoes='shoes02', hair='short01', eye='brown', muscle='maxmuscle', extras=()),
 'swat': dict(sex='male', race='caucasian', age='young', skin='mcm', suit='male_casualsuit02', shoes='shoes03', hair='short04', tint=(.07, .085, .07), extras=(vest((26, 30, 26), 'SWAT'),), muscle='maxmuscle'),
}
if __name__ == '__main__':
    for k in (sys.argv[1:] or CH): build(k, **CH[k])
