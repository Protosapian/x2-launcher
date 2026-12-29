import os, sys, json, struct, re, numpy as np
from PIL import Image, ImageDraw
R = os.path.expanduser('~/city/raw/refs/')
def glb(f):
    d = open(f, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20+n]); b = d[28+n:]
    def acc(i):
        a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; t = {5126: 'f4', 5123: 'u2', 5125: 'u4', 5121: 'u1'}[a['componentType']]; c = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3, 'VEC4': 4}[a['type']]
        return np.frombuffer(b, t, a['count']*c, v.get('byteOffset', 0)+a.get('byteOffset', 0)).reshape(-1, c)
    P = []; F = []; o = 0
    def go(i, T):
        nonlocal o
        q = j['nodes'][i]; T = T+np.array(q.get('translation', [0, 0, 0]))
        if 'mesh' in q:
            for p in j['meshes'][q['mesh']]['primitives']: v = acc(p['attributes']['POSITION'])+T; P.append(v); F.append(acc(p['indices']).reshape(-1, 3).astype(int)+o); o += len(v)
        for c in q.get('children', []): go(c, T)
    for i in j['scenes'][0]['nodes']: go(i, np.zeros(3))
    return np.concatenate(P), np.concatenate(F)
def side(f, W, H, flip=False):
    P, F = glb(f); y = -P[:, 2]; z = P[:, 1]; s = min(W/np.ptp(y), H/np.ptp(z))*.97; X = (y-y.min())*s; Z = (z.max()-z)*s
    T = P[F]; N = np.cross(T[:, 1]-T[:, 0], T[:, 2]-T[:, 0]); N /= np.linalg.norm(N, axis=1)[:, None]+1e-12; im = Image.new('L', (W, H), 255); d = ImageDraw.Draw(im)
    for k in np.argsort(-T[:, :, 0].mean(1) if flip else T[:, :, 0].mean(1)):
        c = int(40+150*max(0, N[k] @ (np.array([.75, .6, .3]) if not flip else np.array([-.75, .6, .3]))/1.01)); d.polygon([(X[i], Z[i]) for i in F[k]], fill=c)
    return im, s
def poly(n):
    t = open(R+n+'.svg').read(); O = []
    for m in list(re.finditer(r'<path([^>]*)d="([^"]+)"', t))[:1]:
        for sub in re.split(r'(?=M)', m[2]):
            v = [float(x) for x in re.findall(r'-?\d*\.?\d+', sub)]
            if len(v) > 5: O.append(np.array(v).reshape(-1, 2))
    return O, ('L' in t or 'C' in t or 'l' in re.sub('[^a-z]', '', ''))
def ref(n, W, H, k=4):
    O, _ = poly(n); A = np.concatenate(O); a, b = A.min(0), A.max(0); s = min(W/(b-a)[0], H/(b-a)[1])*.97
    m = np.zeros((H*2, W*2), bool)
    for p in O:
        i = Image.new('1', (W*2, H*2)); ImageDraw.Draw(i).polygon([tuple(q) for q in (p-a)*s*2], fill=1); m ^= np.array(i)
    return Image.fromarray(np.where(m, 60, 255).astype('u1')).resize((W, H)), s
if __name__ == '__main__':
    H_ = os.environ.get('GD', '/root/city/game/assets/guns/'); W, H = 960, 330; prs = [a.split('=') for a in sys.argv[2:]]
    o = Image.new('L', (W*2, H*len(prs)), 255)
    for i, (g, r) in enumerate(prs):
        a, s = side(H_+g+'.glb', W, H); o.paste(a, (W, i*H))
        if r: b, s = ref(r, W, H); o.paste(b.transpose(Image.FLIP_LEFT_RIGHT) if b.size[0] else b, (0, i*H))
        ImageDraw.Draw(o).text((4, i*H+H-14), f'{g} {r}', fill=0)
    o.save(sys.argv[1])
