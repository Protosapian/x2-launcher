import sys, os, json, struct, math, bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from shapely.geometry import Point, Polygon, box as sbox
from shapely.ops import unary_union as U
from guns3 import R, PG, S, reset, fil
from guns4 import M
import bakegun as BG
BG.KEEP += ('sightw', 'sightg', 'sighto')
BG.P.update(sightk=((.036, .035, .033), .25, .6, (.2, .2, .2), .7, .5, 'fine', .5), hood=((.062, .06, .055), .15, .58, (.27, .27, .265), .7, .6, 'fine', .6), plate=((.075, .073, .067), .1, .62, (.3, .3, .295), .6, .45, 'fine', .7))
OUT = os.path.expanduser('~/city/game/assets/guns/')
PISTOL = ('pistol', 'm1911', 'ruger')
# boxes hold the pack's own sights: y0, y1, z0 (cm)
KILL = dict(ar=[(25.5, 31, 20.2), (61, 67.2, 16)], ak=[(47.4, 54.6, 23.9), (85, 86.7, 24.6), (29.2, 38.3, 17.7)], scar=[(24.5, 32, 23.2), (66.5, 71, 21.9)], mp7=[(27.5, 31.2, 23.2), (47.4, 51, 23.2)], vector=[(28, 31.3, 25.9), (54.6, 57.8, 26.1)],
  smg=[(25.8, 29.5, 22.4), (58.4, 61.3, 21.9)], autosg=[(35, 40.8, 17.6), (95.3, 99.8, 16.9)], lever=[(51, 59.1, 19.5), (91, 96.5, 19.6)], shotgun=[(97.2, 99.5, 17.6)], stubby=[(13.5, 16.8, 15.4), (64.7, 66.6, 14.6)],
  pistol=[(1, 3.3, 12.9), (17, 18.9, 12.9)], m1911=[(3.4, 5.7, 13.1), (19.9, 21.5, 13.1)], ruger=[(2.4, 4.5, 14.1), (23.9, 26.9, 14.3)])
H = dict(ar=24.3, ak=26.3, scar=27.0, mp7=26.6, vector=29.8, smg=24.9, autosg=20.9, lever=21.6, shotgun=20.6, stubby=18.2, pistol=13.95, m1911=14.2, ruger=15.4)
REAR = dict(ar=29, ak=50, scar=28.4, mp7=29, vector=30, smg=27.8, autosg=39, lever=52, shotgun=47, stubby=21, pistol=2.2, m1911=4.4, ruger=3.4)
def org(k): q = M[k]['pt']['grip']; P = k in PISTOL; return (-5.2 if P else -8)-q[1], (-5.7 if P else -6.5)-q[2]
def strip(k):
    p = OUT+k+'.glb'; b = bytearray(open(p, 'rb').read()); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20+n]); o = 28+n; dy, dz = org(k); tot = 0
    for nd in j['nodes']:
        if 'mesh' not in nd: continue
        T = np.array(nd.get('translation', [0, 0, 0]))
        for q in j['meshes'][nd['mesh']]['primitives']:
            def arr(i, t, c): a = j['accessors'][i]; v = j['bufferViews'][a['bufferView']]; s = o+v.get('byteOffset', 0)+a.get('byteOffset', 0); return np.frombuffer(b, t, a['count']*c, s).reshape(-1, c), s
            V, _ = arr(q['attributes']['POSITION'], '<f4', 3); I, s = arr(q['indices'], '<u2', 1); I = I.reshape(-1, 3); W = (V+T)*100; C = np.c_[W[:, 0], -W[:, 2]-dy, W[:, 1]-dz]
            u, inv = np.unique(V.round(5), axis=0, return_inverse=True); inv = inv.ravel(); par = np.arange(len(u))
            from scipy.sparse import coo_matrix
            from scipy.sparse.csgraph import connected_components
            F = inv[I]; e = np.r_[F[:, :2], F[:, 1:]]; lab = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(u),)*2), False)[1][inv]; lo = np.full((lab.max()+1, 3), 1e9); hi = -lo; np.minimum.at(lo, lab, C); np.maximum.at(hi, lab, C); K = np.zeros(len(I), bool)
            for y0, y1, z0 in KILL[k]:
                c = (lo[:, 1] >= y0-.1) & (hi[:, 1] <= y1+.1) & (lo[:, 2] >= z0-.1); K |= c[lab[I[:, 0]]]
                if k in ('smg', 'ar') : t = C[I]; K |= ((t[..., 1] >= y0) & (t[..., 1] <= y1) & (t[..., 2] >= z0)).all(1)
            I2 = I.copy(); I2[K] = I2[K][:, :1]; b[s:s+I2.nbytes] = I2.tobytes(); tot += K.sum()
    open(p, 'wb').write(b); print(k, 'stripped', tot, flush=True)
class I(R):
    def fr(s, P, w, y, mat, bev=.03):
        o = s.cv(P, w, mat, bev, seg=2); bm = bmesh.new(); bm.from_mesh(o.data)
        for v in bm.verts: h, a, b = v.co; v.co = (a, h+y*S, b)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o
def ring(z, r, t): return Point(0, z).buffer(r+t, 24)-Point(0, z).buffer(r, 24)
def aperture(g, y, z0, h, r=.62):
    g.box((0, y, z0+.3), (2.1, 2.7, .6), 'sightk', .08); w = .5 if h-z0 > 3 else .8
    g.fr(U([ring(h, r, .13), Polygon([(-w, z0+.4), (w, z0+.4), (.3, h-r-.05), (-.3, h-r-.05)])]), .34, y, 'sightk')
    for q in (-1, 1): g.cyl((q*1.05, y, z0+.45), (q*1.35, y, z0+.45), .34, 'sightk', 18, .05)
def post(g, y, z0, h, w=.2, hood=0, ears=1.05, dot=None, base=True, d=2.6):
    if base: g.box((0, y, z0+.3), (1.9, d, .6), 'sightk', .08)
    g.fr(Polygon([(-w*1.5, z0+.3), (w*1.5, z0+.3), (w/2, h-.9), (w/2, h), (-w/2, h), (-w/2, h-.9)]), .3, y, 'sightk', .015)
    if dot: g.cyl((0, y-.16, h-.17), (0, y-.19, h-.17), w*.38, dot, 14, 0)
    if hood: g.fr(U([ring(h, hood, .13), sbox(-.35, z0+.3, .35, h-hood)-sbox(-.2, h-hood, .2, h)]), 1.3, y, 'sightk')
    elif ears:
        e = ring(h, ears, .16)-Polygon([(0, h-.2), (-3, h+2.4), (3, h+2.4)]); g.fr(U([e, sbox(-.5, z0+.3, .5, h-ears+.05)]), .9, y, 'sightk')
def notch(g, y, h, z0, W=1.75, n=.36, dp=.38, d=1.1, dots='sightw'):
    g.fr(Polygon([(-W/2, z0), (W/2, z0), (W/2-.08, h), (n/2, h), (n/2, h-dp), (-n/2, h-dp), (-n/2, h), (-W/2+.08, h)]), d, y, 'sightk')
    if dots:
        for q in (-1, 1): g.cyl((q*(n/2+.26), y-d/2, h-.24), (q*(n/2+.26), y-d/2-.02, h-.24), .11, dots, 16, 0)
def blade(g, y, h, z0, w=.3, L=1.5, dot='sightw'):
    g.cv(Polygon([(y-L/2, z0), (y+L/2, z0), (y+L/2-.35, h), (y-L/2+.05, h)]), w, 'sightk', .03)
    if dot: g.cyl((0, y-L/2+.04, h-.24), (0, y-L/2-.01, h-.24), w*.38, dot, 16, 0)
def irons(k):
    g = I(); g.pt = {}; g.part('body'); h, y = H[k], REAR[k]
    if k == 'ar':
        aperture(g, y, 20.4, h); post(g, 65, 21, h, .17, ears=1.0, base=False); g.cyl((0, 62.2, 18.2), (0, 66.4, 18.2), 1.15, 'sightk', 28, .1)
        g.cv(PG((62.2, 18.8, .3), (66.4, 18.8, .3), (65.8, 23.2, .3), (64.3, 23.2, .3))-PG((63.9, 19.7, .3), (65.3, 19.7, .3), (65.2, 21.7, .2), (64.6, 21.7, .2)), 1.1, 'sightk', .1)
    elif k == 'ak':
        g.cv(PG((47.6, 23.6, .2), (54.4, 23.6, .2), (54.0, 24.9, .3), (51, 25.2, .3), (49.7, 25.3, .1), (47.8, 24.5, .2)), 1.5, 'sightk', .08); notch(g, y, h, 24.8, 1.7, .4, .42, .5, None); post(g, 85.5, 24.5, h, .2, ears=.95, base=False); g.box((0, 85.5, 24.7), (1.0, 2.2, .5), 'sightk', .1)
    elif k == 'scar': aperture(g, y, 23.4, h); post(g, 68.8, 22.1, h, .19, hood=1.05)
    elif k == 'mp7': aperture(g, y, 23.3, h); post(g, 49.4, 23.3, h, .13, ears=.72)
    elif k == 'vector': aperture(g, y, 26.3, h); post(g, 56.2, 26.3, h, .14, ears=.8)
    elif k == 'smg':
        g.box((0, y, 22.9), (1.5, 3.2, .8), 'sightk', .1); g.fr(U([ring(h, .55, .16), sbox(-.55, 22.8, .55, h-.6)]), 1.5, y, 'sightk'); g.cyl((0, 60, 20.7), (0, 61.2, 20.7), 1.5, 'sightk', 28, .1); g.fr(sbox(-.45, 21.3, .45, 24.0), 1.3, 60.2, 'sightk'); post(g, 60.2, 23, h, .15, hood=.86, base=False)
    elif k == 'autosg': aperture(g, y, 17.9, h, .68); g.box((0, 97.5, 18.1), (1.0, 3.6, 1.6), 'sightk', .1); post(g, 97.5, 18.3, h, .24, ears=1.05, base=False)
    elif k == 'shotgun': aperture(g, y, 17.8, h, .72); g.cv(PG((92.5, 17.5), (99.4, 17.5), (99.2, 19.6, .2), (98.6, 19.8, .1), (97.2, 19.3, .4)), .7, 'sightk', .06); post(g, 98.6, 19, h, .3, ears=0, base=False, dot='sighto')
    elif k == 'stubby': aperture(g, y, 15.2, h, .7); g.cv(PG((60, 14.9), (66.6, 14.9), (66.3, 17.2, .2), (65.4, 17.4, .1)), .7, 'sightk', .06); post(g, 65.8, 16.6, h, .26, ears=0, base=False, dot='sightg')
    elif k == 'lever':
        g.cv(PG((51, 19.6), (59, 19.6), (58.6, 20.0, .1), (52.8, 20.9, .3), (51.2, 20.9, .1)), 1.0, 'sightk', .06); c = Point(0, h+.05).buffer(.5, 20); g.fr((Polygon([(-.8, 20.2), (.8, 20.2), (.95, h+.35), (-.95, h+.35)])-c-sbox(-.55, h+.2, .55, h+2)-sbox(-.12, h-.62, .12, h)), .35, y, 'sightk')
        g.cv(PG((90.6, 19.6), (96.6, 19.6), (96.2, 20.6, .1), (92.8, 20.6, .4)), .7, 'sightk', .06); post(g, 94.7, 20.3, h, .16, ears=0, base=False, dot='brass'); g.fr(ring(h-.1, .82, .08)-sbox(-2, h-3, 2, h-.75), 2.0, 94.4, 'sightk')
    elif k == 'pistol': notch(g, y, h, 12.8); blade(g, 17.9, h, 12.9)
    elif k == 'm1911': notch(g, y, h, 13.1, 1.45, .34, .36, 1.3); blade(g, 20.6, h, 13.2, .27)
    elif k == 'ruger': notch(g, y, h, 14.1, 1.5, .36, .4, 1.2, None); blade(g, 25.6, h, 14.3, .28, 2.0, 'sighto')
    g.pts(sight=(0, y, h)); g.rel(*org(k)); return g
def reddot():
    g = I(); g.pt = {}; g.part('body'); z = 3.6; g.cv(PG((-3.1, -1.0, .1), (3.1, -1.0, .1), (3.1, .5, .3), (2.0, 1.2, .5), (1.7, 2.6, .3), (-1.7, 2.6, .3), (-2.0, 1.2, .5), (-3.1, .5, .3)), 2.0, 'sightk', .12)
    for y, w, r in ((0, 5.4, 1.5), (-2.75, .8, 1.62), (2.75, .8, 1.62)): g.fr(Point(0, z).buffer(r+.18, 32)-Point(0, z).buffer(1.42, 32), w, y, 'sightk', .06)
    g.cyl((0, .3, z+1.5), (0, .3, z+2.15), .62, 'sightk', 24, .08); g.cyl((1.5, .3, z), (2.15, .3, z), .62, 'sightk', 24, .08); g.cyl((-1.5, .3, z-.1), (-2.1, .3, z-.1), .85, 'metal', 28, .1)
    for y in (-1.8, 1.8): g.cyl((-1.05, y, .1), (-1.5, y, .1), .36, 'steel', 6, .04)
    g.pts(sight=(0, -3.1, z)); return g
def torx(g, x, z, y, r=.42):
    g.cyl((x, y, z), (x, y-.13, z), r, 'hood', 28, .05); a = [Point(0, 0).buffer(r*.34, 16)]+[Point(math.cos(t*math.pi/3)*r*.42, math.sin(t*math.pi/3)*r*.42).buffer(r*.13, 8) for t in range(6)]
    o = U(a); from_ = __import__('shapely.affinity', fromlist=['translate']).translate(o, x, z); g.fr(from_, .03, y-.135, 'dark', .005)
def holo():
    g = I(); g.pt = {}; g.part('body'); z = 4.35
    g.cv(PG((-4.4, -1.2, .1), (4.8, -1.2, .1), (4.8, 1.3, .5), (3.8, 2.1, .4), (-4.4, 2.1, .3)), 4.7, 'hood', .15)
    pl = lambda w, a, b, r: Polygon(fil([(-w, a, r), (w, a, r), (w, b, r), (-w, b, r)], 5))
    g.fr(pl(2.6, -1.5, 2.35, .25), .5, -4.6, 'plate', .07); g.fr(pl(2.6, -1.5, 2.35, .25)-pl(2.42, -1.32, 2.17, .2), .1, -4.88, 'hood', .03)
    for x in (-1, 1):
        for q in (-.95, 1.75): torx(g, x*2.0, q, -4.85, .36)
    f = Polygon(fil([(-2.55, 2.0, .2), (2.55, 2.0, .2), (2.6, 5.3, .5), (1.85, 6.35, .5), (-1.85, 6.35, .5), (-2.6, 5.3, .5)], 6)); wn = lambda e: Polygon(fil([(-2.05-e, 2.8-e, .45), (2.05+e, 2.8-e, .45), (2.05+e, 5.1, .5), (1.5+e*.5, 5.75+e, .5), (-1.5-e*.5, 5.75+e, .5), (-2.05-e, 5.1, .5)], 6))
    g.fr(f-wn(0), 2.6, .9, 'hood', .14); g.fr(f.buffer(-.12)-wn(.2), .3, -.45, 'hood', .1)
    arch = lambda e: Polygon(fil([(-3.35+e, -1.6), (-3.35+e, 3.6, 1), (-3.0+e, 6.0, .6), (-2.1+e*.5, 7.15-e, .6), (2.1-e*.5, 7.15-e, .6), (3.0-e, 6.0, .6), (3.35-e, 3.6, 1), (3.35-e, -1.6)], 6))
    g.fr(arch(0)-arch(.27), 4.4, 1.5, 'hood', .09)
    for q in (-1, 1): g.box((q*2.75, 1.5, .4), (.9, 3.2, 1.5), 'hood', .1); g.cyl((q*3.3, 2.3, .6), (q*3.52, 2.3, .6), .5, 'steel', 6, .05); g.cyl((q*3.3, .3, 1.9), (q*3.45, .3, 1.9), .3, 'steel', 24, .05)
    g.box((-3.0, -3.0, .5), (.75, 2.6, 3.4), 'hood', .12)
    for q in (-.5, .6, 1.6): g.box((-3.12, -4.35, q), (.55, .35, .75), 'rubber', .09)
    g.box((3.0, -2.6, -.6), (.6, 3.0, 1.2), 'plate', .1)
    g.pts(sight=(0, -.1, z)); return g
def outward(g):
    # recalc_face_normals turns some ring shapes inside out, so the signed volume decides
    for p in g.parts.values():
        for o in p['obs']:
            bm = bmesh.new(); bm.from_mesh(o.data)
            if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(o.data)
            bm.free()
    return g
if __name__ == '__main__':
    for k in sys.argv[1:]:
        reset()
        for n, c, m, r in (('hood', (.1, .1, .1), 0, .6), ('plate', (.1, .1, .1), 0, .6), ('sightk', (.02, .021, .023), .3, .62), ('sightw', (.85, .85, .8), 0, .5), ('sightg', (.1, .95, .2), 0, .4), ('sighto', (1, .28, .03), 0, .4)):
            t = bpy.data.materials.new(n); b = t.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Metallic'].default_value = m; b.inputs['Roughness'].default_value = r
        if k in H:
            if not os.path.exists('/tmp/gbak/'+k+'.glb'): os.makedirs('/tmp/gbak', exist_ok=True); __import__('shutil').copy(OUT+k+'.glb', '/tmp/gbak/')
            __import__('shutil').copy('/tmp/gbak/'+k+'.glb', OUT); strip(k); BG.run(outward(irons(k)), 'irons_'+k, 512)
        else: BG.run(outward(globals()[k]()), k, 1024)
