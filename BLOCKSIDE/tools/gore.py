import bpy, bmesh, math, os, random, json, struct, glob, sys, numpy as np
from mathutils import Vector, noise, Matrix
H = os.path.expanduser('~'); A = H+'/city/game/assets/'; random.seed(4)
def lin(c): return tuple(x for x in c)+(1,)
def out(name, bm, colf):
    me = bpy.data.meshes.new(name); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free(); me.shade_smooth(); ca = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); me.color_attributes.active_color = ca
    for v in me.vertices: ca.data[v.index].color = lin(colf(v.co, v.normal))
    me.materials.append(bpy.data.materials.new('gore')); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.context.view_layer.objects.active = o
    bpy.ops.export_scene.gltf(filepath=A+f'gore/{name}.glb', use_selection=True, export_yup=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False); print(name, len(me.polygons)); bpy.data.objects.remove(o)
os.makedirs(A+'gore', exist_ok=True); bpy.ops.wm.read_factory_settings(use_empty=True)
F = lambda p, s: noise.fractal(p*s, 1, 2, 4)
def flesh(p, s=60): t = F(p, s)*.5+.5; a, b = Vector((.09, .003, .003)), Vector((.36, .035, .028)); c = a.lerp(b, max(0, min(1, t))); return tuple(c.lerp(Vector((.5, .33, .16)), max(0, F(p+Vector((3, 1, 2)), s*.7)-.42)*2))
def blob(r, sc, amp, sub=3, off=0):
    bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r)
    for v in bm.verts: n = v.co.normalized(); q = v.co+Vector((off, 0, 0)); v.co = Vector((v.co.x*sc[0], v.co.y*sc[1], v.co.z*sc[2]))+n*(F(q, .9/r)*amp*r+abs(noise.noise(q*2.6/r))*amp*.5*r)
    return bm
out('chunk', blob(.03, (1, 1.5, .7), .75), flesh); out('meat', blob(.055, (1, 1.9, .6), .7, 3, 5), flesh)
def brain(p, n): t = abs(noise.noise(p*110)); return tuple(Vector((.3, .03, .03)).lerp(Vector((.62, .3, .27)), min(1, t*3)))
bm = blob(.035, (1, 1.3, .8), .35, 4, 9)
for v in bm.verts: v.co -= v.co.normalized()*.006*max(0, 1-abs(noise.noise(v.co*110))*6)
out('brain', bm, brain)
bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=9, radius1=.011, radius2=.009, depth=.085); bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs(e.verts[0].co.z-e.verts[1].co.z) > .01], cuts=6)
for v in bm.verts:
    e = abs(v.co.z)/.042; v.co *= 1; v.co.x *= 1+.5*e**4; v.co.y *= 1+.35*e**4
    if e > .9: v.co.z += (noise.noise(v.co*300))*.022
bm.transform(Matrix.Rotation(math.pi/2, 4, 'X')); out('bone', bm, lambda p, n: tuple(Vector((.62, .52, .38)).lerp(Vector((.32, .02, .015)), max(0, min(1, F(p, 50)*.9+.35+(abs(p.y)/.045)**3*.6)))))
bm = bmesh.new(); pts = []
for i in range(40): t = i/39; pts.append(Vector((.055*math.sin(t*13)*(1-.2*t), .16*(t-.5)+.02*math.sin(t*21), .028*math.cos(t*17))))
R = []
for i, p in enumerate(pts):
    d = (pts[min(i+1, 39)]-pts[max(i-1, 0)]).normalized(); x = d.cross(Vector((0, 0, 1))).normalized(); y = d.cross(x); r = .0125*(1+.16*math.sin(i*1.9))*(.55 if i in (0, 39) else 1); R.append([bm.verts.new(p+(x*math.cos(a*math.pi/4)+y*math.sin(a*math.pi/4))*r) for a in range(8)])
for a, b in zip(R, R[1:]):
    for j in range(8): bm.faces.new((a[j], a[(j+1) % 8], b[(j+1) % 8], b[j]))
bm.faces.new(R[0]); bm.faces.new(R[-1]); out('guts', bm, lambda p, n: tuple(Vector((.34, .05, .045)).lerp(Vector((.6, .27, .22)), max(0, min(1, F(p, 45)*.6+.45)))))
bm = bmesh.new(); S = 26; rings = []   # stump: unit radius, +z outward
for k, (z, r) in enumerate(((-.55, 1.0), (-.2, 1.06), (.02, 1.02), (.12, .9), (.06, .72), (.1, .5), (.04, .34))):
    rings.append([bm.verts.new((r*math.cos(a)*(1+.09*noise.noise(Vector((math.cos(a)*2, math.sin(a)*2, k*.7)))), r*math.sin(a)*(1+.09*noise.noise(Vector((math.cos(a)*2+5, math.sin(a)*2, k*.7)))), z+.24*noise.noise(Vector((math.cos(a)*3.1, math.sin(a)*3.1, k*.9)))*(k > 1))) for a in (2*math.pi*j/S for j in range(S))])
for a, b in zip(rings, rings[1:]):
    for j in range(S): bm.faces.new((a[j], a[(j+1) % S], b[(j+1) % S], b[j]))
bm.faces.new(rings[-1]); q = []
for z, r in ((0, .27), (.42, .24), (.55, .27), (.5, .13), (.3, .1)): q.append([bm.verts.new((.08+r*math.cos(a), r*math.sin(a), z+(.13*noise.noise(Vector((math.cos(a)*2.7, math.sin(a)*2.7, 9))) if z > .4 else 0))) for a in (2*math.pi*j/12 for j in range(12))])
for a, b in zip(q, q[1:]):
    for j in range(12): bm.faces.new((a[j], a[(j+1) % 12], b[(j+1) % 12], b[j]))
bm.faces.new(q[-1])
def stc(p, n):
    r = math.hypot(p.x-.08, p.y)
    if r < .3 and p.z > .16: return (.12, .01, .01) if r < .12 else tuple(Vector((.62, .5, .36)).lerp(Vector((.35, .02, .02)), max(0, min(1, F(p, 3)+.35))))
    rr = math.hypot(p.x, p.y); c = Vector(flesh(p, 3.2))
    return tuple(c.lerp(Vector((.55, .38, .16)), .55*max(0, 1-abs(rr-.9)/.08) if p.z > -.05 else 0))
out('stump', bm, stc)
bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=4, radius=.09); bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.x < .035+.02*noise.noise(v.co*40) or abs(v.co.y) > .06], context='VERTS'); bm.transform(Matrix.Translation((-.07, 0, 0)))
out('skull', bm, lambda p, n: (.3, .02, .015) if n.x < -.1 else tuple(Vector((.6, .5, .36)).lerp(Vector((.3, .02, .015)), max(0, min(1, F(p, 35)+.35)))))
# blood atlas 2x2: splat, spray (+y), pool, drip (+y down)
N = 512; yy, xx = np.mgrid[0:N, 0:N]/N*2-1; rng = np.random.default_rng(3); im = np.zeros((N*2, N*2), np.float32)
def fbm(sc, seed, o=5):
    from scipy.ndimage import zoom; r = np.random.default_rng(seed); y = np.zeros((N, N))
    for k in range(o): m = sc*2**k+3; z = zoom(r.random((m, m)), N/(m-2), order=3)[:N, :N]; y += z*.5**k
    return (y-y.min())/(y.max()-y.min())
def disc(m, x, y, r, st=1, a=0):
    c, s = math.cos(a), math.sin(a); dx, dy = xx-x, yy-y; u, v = dx*c+dy*s, (-dx*s+dy*c); e = np.sqrt((u/st)**2+v**2)/r; np.maximum(m, np.clip((1.05-e)*6, 0, 1), out=m)
n1 = fbm(4, 1); n2 = fbm(5, 2); r = np.hypot(xx, yy); th = np.arctan2(yy, xx); s = np.clip((.30+.32*(n1-.35)-r)*14, 0, 1)
for i in range(16):
    a = rng.uniform(0, 2*math.pi); l = rng.uniform(.3, .55); 
    for t in np.linspace(.15, l, 14): disc(s, t*math.cos(a), t*math.sin(a), .022*(1-t)+.004, 1.6, a)
    d = min(l+rng.exponential(.12), .93); disc(s, d*math.cos(a), d*math.sin(a), rng.uniform(.008, .032), rng.uniform(1, 2.2), a)
for i in range(120): a = rng.uniform(0, 2*math.pi); d = min(.35+rng.exponential(.2), .96); disc(s, d*math.cos(a), d*math.sin(a), rng.uniform(.003, .012))
im[:N, :N] = s; s = np.zeros((N, N))
for i in range(260):
    t = rng.beta(1.2, 1.6); a = rng.normal(0, .2); x = math.sin(a)*t*1.5; y = -.9+t*1.75; disc(s, x, y, rng.uniform(.006, .036)*(1.15-t*.7), rng.uniform(1.5, 5), math.pi/2-a)
s = np.maximum(s, np.clip((.25-np.hypot(xx*1.5, yy+.68)+.22*(n2-.5))*12, 0, 1)); im[:N, N:] = s
im[N:, :N] = np.clip((.74+.34*(n2-.5)+.1*(n1-.5)-r)*16, 0, 1); s = np.clip((.22-np.hypot(xx*.8, yy+.62)+.2*(n1-.5))*14, 0, 1)
for i in range(13): x = rng.uniform(-.24, .24); l = rng.uniform(.2, 1.5)*(1-abs(x)*1.7); w = rng.uniform(.008, .02); s = np.maximum(s, np.clip((w-abs(xx-x-.008*np.sin(yy*14+i)))*90, 0, 1)*(yy > -.65)*(yy < -.65+l)); disc(s, x, min(-.65+l, .93), w*1.7, 1.7, math.pi/2)
for i in range(60): disc(s, rng.normal(0, .3), -.62+rng.normal(0, .16), rng.uniform(.004, .016))
im[N:, N:] = s
from PIL import Image
var = np.zeros((2*N, 2*N)); var[:N, :N] = fbm(9, 7); var[:N, N:] = fbm(9, 8); var[N:, :N] = fbm(5, 9); var[N:, N:] = fbm(9, 10)
for a in (0, N): im[a:a+3] = 0; im[a+N-3:a+N] = 0; im[:, a:a+3] = 0; im[:, a+N-3:a+N] = 0
L = np.stack([im, var, im], -1); Image.fromarray((L*255).astype('uint8')).save(A+'tex/bloodatlas.png')
z = zoom_ = np.stack([fbm(6, 21), fbm(12, 22), fbm(24, 23)], -1); Image.fromarray((z*255).astype('uint8')).resize((256, 256)).save(A+'tex/gnoise.png')
sys.path.insert(0, H+'/city/tools')
for f in glob.glob(A+'people/*.glb'):
    if 'anims' in f: continue
    d = open(f, 'rb').read(); n = struct.unpack('<I', d[12:16])[0]; j = json.loads(d[20:20+n]); b = bytearray(d[28+n:]); pr = j['meshes'][0]['primitives'][0]
    if 'COLOR_0' in pr['attributes']: continue
    a = j['accessors'][pr['attributes']['POSITION']]; v = j['bufferViews'][a['bufferView']]; o = v.get('byteOffset', 0)+a.get('byteOffset', 0); P = np.frombuffer(bytes(b[o:o+a['count']*12]), '<f4').reshape(-1, 3)
    c = np.concatenate([(P[:, :1]+1)/2, P[:, 1:2]/2, P[:, 2:]+.5, np.ones((len(P), 1))], 1).clip(0, 1); q = (c*65535+.5).astype('<u2').tobytes()
    b += b'\0'*(-len(b) % 4); j['bufferViews'].append(dict(buffer=0, byteOffset=len(b), byteLength=len(q), target=34962)); b += q; b += b'\0'*(-len(b) % 4); j['buffers'][0]['byteLength'] = len(b); j['accessors'].append(dict(bufferView=len(j['bufferViews'])-1, componentType=5123, normalized=True, count=len(P), type='VEC4')); pr['attributes']['COLOR_0'] = len(j['accessors'])-1
    js = json.dumps(j, separators=(',', ':')).encode(); js += b' '*(-len(js) % 4); open(f, 'wb').write(struct.pack('<III', 0x46546C67, 2, 28+len(js)+len(b))+struct.pack('<II', len(js), 0x4E4F534A)+js+struct.pack('<II', len(b), 0x4E4942)+bytes(b))
print('people patched')
