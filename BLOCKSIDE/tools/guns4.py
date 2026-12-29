import sys, os, math, time, bpy, bmesh
from mathutils import Vector, Matrix
from mk import reset, S, MATS
from guns3 import R
PK = os.environ.get('PK', os.path.expanduser('~/city/tools/pack'))
# file, length cm, muzzle direction (+1/-1 on Y), width scale
F = dict(pistol=('USP', 19.4, 1), m1911=('1911', 22, 1), ruger=('Ruger 22', 27, 1), smg=('MP5', 68, -1), mp7=('MP7', 60, -1), vector=('Vector', 62, 1), ar=('M4A1', 84, -1), ak=('AK47', 88, 1), scar=('SCAR', 88, -1), shotgun=('Mossberg Shotgun', 100, 1), autosg=('Auto Shotgun', 101, 1), stubby=('Pump Shotgun', 70, -1), lever=('Lever Action', 97, -1), hunting=('Hunting Rifle', 110, -1), sniper=('AWP', 118, -1))
def load(k):
    f, L, d = F[k]; return raw(f'{PK}/Models/FBX/Weapons/{f}.fbx', L, d)
def raw(path, L, d):
    n0 = set(bpy.data.objects); bpy.ops.wm.fbx_import(filepath=path); O = [o for o in bpy.data.objects if o not in n0 and o.type == 'MESH']; out = []
    for o in O:
        me = o.data; me.transform(o.matrix_world); o.matrix_world = Matrix()
        if o.matrix_world.determinant() < 0: me.flip_normals()
    ys = [v.co.y for o in O for v in o.data.vertices]; xs = [v.co.x for o in O for v in o.data.vertices]; k = L/(max(ys)-min(ys)); T = Matrix.Scale(k, 4)
    if d < 0: T = Matrix.Rotation(math.pi, 4, 'Z') @ T
    for o in O: o.data.transform(T)
    y0 = min(v.co.y for o in O for v in o.data.vertices); z0 = min(v.co.z for o in O for v in o.data.vertices)
    for o in O: o.data.transform(Matrix.Translation((0, -y0, -z0)))
    return O
if __name__ == '__main__' and sys.argv[1] == 'grid':
    from PIL import Image, ImageDraw
    for k in sys.argv[2:]:
        reset(); O = load(k); P = [v.co for o in O for v in o.data.vertices]; Y = max(p.y for p in P); Z = max(p.z for p in P); X = [p.x for p in P]; s = bpy.context.scene
        import colorsys
        for i, o in enumerate(O):
            m = bpy.data.materials.new('q'); m.diffuse_color = (*colorsys.hsv_to_rgb(i/len(O), .6, .8), 1); o.data.materials.clear(); o.data.materials.append(m)
            m.node_tree.nodes['Principled BSDF'].inputs[0].default_value = m.diffuse_color
        W = 1500; sc = W/(Y+2); H = int(sc*(Z+2)); c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera = c; c.data.type = 'ORTHO'; c.data.ortho_scale = Y+2 if W >= H else (Y+2)*H/W; c.data.clip_end = 1e4
        c.location = (500, Y/2, Z/2); c.rotation_euler = (math.pi/2, 0, math.pi/2); s.render.engine = 'CYCLES'; s.cycles.samples = 4; w = bpy.data.worlds.new('w'); s.world = w; w.node_tree.nodes['Background'].inputs[0].default_value = (.5, .5, .5, 1)
        l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 2.5; l.rotation_euler = (.6, .8, 0); s.collection.objects.link(l); s.view_settings.view_transform = 'Standard'
        s.render.resolution_x = W; s.render.resolution_y = H; s.render.filepath = f'/tmp/gd_{k}.png'; bpy.ops.render.render(write_still=True)
        im = Image.open(f'/tmp/gd_{k}.png').convert('RGB'); D = ImageDraw.Draw(im); st = 5 if Y > 40 else 2
        for y in range(0, int(Y)+1, st): x = (y+1)*sc; D.line((x, 0, x, H), fill=(0, 0, 0)); D.text((x+2, 2), str(y), fill=(255, 0, 0))
        for z in range(0, int(Z)+1, st): q = H-(z+1)*sc; D.line((0, q, W, q), fill=(0, 0, 0)); D.text((2, q-10), str(z), fill=(255, 0, 0))
        im.save(f'/tmp/gd_{k}.png'); print(k, round(Y, 1), round(Z, 1), round(min(X), 2), round(max(X), 2), [(o.name, [round(min(v.co[a] for v in o.data.vertices), 1) for a in (1, 2)], [round(max(v.co[a] for v in o.data.vertices), 1) for a in (1, 2)]) for o in O], flush=True)
# part, material per source object; None drops it. 'where' retargets faces by centre (y0, y1, z0, z1)
M = dict(
 ar=dict(ob={'': ('body', 'metal'), 'Cube.001': ('slide', 'steel'), 'Cube.006': ('mag', 'parker'), 'Cylinder.002': ('mag', 'brass')}, where=[('Cube', -1, 17.1, 0, 30, 'body', 'poly'), ('Cube', 19, 29.6, 0, 12.6, 'body', 'grip'), ('Cube', 43.7, 61.6, 0, 30, 'body', 'poly'), ('Cube.001', 0, 33, 0, 30, 'body', 'metal')],
  pt=dict(muzzle=(0, 84.3, 18.2), eject=(1.8, 38.5, 18.6), sight=(0, 29.5, 23.9), grip=(0, 26, 10.9), fore=(-.6, 51, 16), rail=(0, 37.5, 20.6))),
 ak=dict(ob={'': ('body', 'parker'), 'Cube.001': ('slide', 'steel'), 'Cube.002': ('body', 'wood'), 'Cube.003': ('mag', 'parker'), 'Cylinder': ('mag', 'brass')}, where=[],
  pt=dict(muzzle=(0, 88.3, 20.1), eject=(1.8, 44, 21.7), sight=(0, 50, 24.9), grip=(0, 27.3, 11.4), fore=(-.8, 59, 16.9), rail=(0, 34, 24.5))),
 scar=dict(ob={'': ('body', 'fde'), 'Cube.001': ('slide', 'steel'), 'Cylinder': ('slide', 'steel'), 'Cube.002': ('mag', 'parker'), 'Cylinder.001': ('mag', 'brass'), 'Cube.003': ('body', 'metal'), 'Cube.004': ('body', 'poly')}, where=[('Cube', 24, 33.6, 0, 13.6, 'body', 'grip'), ('Cube', 67, 99, 0, 30, 'body', 'metal'), ('Cube', -1, 2, 0, 30, 'body', 'rubber'), ('Cube', 33.6, 38.8, 0, 14, 'body', 'metal'), ('Cube', 27, 67, 23.2, 24, 'body', 'metal')],
  pt=dict(muzzle=(0, 88.3, 18.7), eject=(1.8, 43, 19), sight=(0, 28.6, 27.6), grip=(0, 30, 11.2), fore=(-.6, 57, 15.7), rail=(0, 45, 23.5))),
 smg=dict(ob={'': ('body', 'metal'), 'Cube.002': ('slide', 'steel'), 'Cube.003': ('mag', 'parker'), 'Cylinder': ('mag', 'brass'), 'Cylinder.001': None}, where=[('Cube', -1, 20.4, 0, 30, 'body', 'poly'), ('Cube', 22, 31.6, 0, 14.3, 'body', 'grip'), ('Cube', 20.4, 39, 14, 18.6, 'body', 'poly'), ('Cube', 42.6, 60.4, 0, 21.6, 'body', 'poly')],
  pt=dict(muzzle=(0, 68.2, 19.7), eject=(1.9, 41.5, 20.2), sight=(0, 27.6, 24.4), grip=(0, 27.4, 11), fore=(-.8, 52, 17.7), rail=(0, 35, 23.2))),
 mp7=dict(ob={'': ('body', 'poly'), 'Cube.001': ('mag', 'parker'), 'Cylinder': ('mag', 'brass'), 'Cube.002': ('body', 'metal'), 'Cube.003': ('slide', 'steel')}, where=[('Cube', 46, 53.5, 0, 17.35, None, ''), ('Cube', 2.9, 22, 18.4, 30, 'body', 'metal'), ('Cube', 56, 99, 0, 30, 'body', 'metal'), ('Cube', 27, 52, 23.6, 30, 'body', 'metal'), ('Cube', 32, 39, 0, 16.4, 'body', 'grip')],
  pt=dict(muzzle=(0, 60.2, 19.3), eject=(2, 35.8, 19.5), sight=(0, 28.8, 26.4), grip=(0, 35.6, 12.4), fore=(-.6, 49.5, 17.5), rail=(0, 38, 23.7))),
 vector=dict(ob={'': ('body', 'poly'), 'Cube.001': ('body', 'metal'), 'Cube.002': ('body', 'metal'), 'Cube.003': ('body', 'parker'), 'Cube.004': ('mag', 'steel'), 'Cylinder': ('mag', 'brass')}, where=[('Cube', 58.4, 99, 0, 23, 'body', 'metal'), ('Cube', 25, 59, 26.3, 40, 'body', 'metal'), ('Cube', 22, 30, 11, 22.6, 'body', 'grip')],
  pt=dict(muzzle=(0, 62.2, 21), eject=(1.8, 46, 23.6), sight=(0, 29, 28.8), grip=(0, 27.6, 18), fore=(-.8, 53, 18.9), rail=(0, 40, 26.6))),
 sniper=dict(ob={'': ('body', 'metal'), 'Cube': ('body', 'olive'), 'Cube.001': ('body', 'rubber'), 'Cube.002': ('slide', 'steel'), 'Cube.003': ('slide', 'steel'), 'Cube.004': ('mag', 'parker'), 'Cube.006': ('body', 'dark')}, where=[('Cylinder.002', 0, 27.4, 0, 30, 'body', 'lens'), ('Cylinder.002', 55.5, 99, 0, 30, 'body', 'lens')],
  pt=dict(muzzle=(0, 118.3, 13.2), eject=(2, 42, 14.2), sight=(0, 26.6, 18.4), grip=(0, 27, 6.3), fore=(-1, 58, 8.7))),
 hunting=dict(ob={'': ('body', 'metal'), 'Cube': ('body', 'wood'), 'Cube.001': ('body', 'steel'), 'Cylinder.001': ('slide', 'steel'), 'Cylinder.002': ('body', 'brass'), 'Cylinder.003': ('body', 'lens')}, where=[('Cylinder.003', 31.5, 58, 0, 30, 'body', 'metal')],
  pt=dict(muzzle=(0, 110.2, 16.4), eject=(1.9, 43, 16.8), sight=(0, 30, 19.9), grip=(0, 27.8, 10), fore=(-1, 62, 12.8))),
 lever=dict(ob={'': ('body', 'metal'), 'Cube.001': ('lever', 'metal'), 'Cube.002': ('body', 'steel'), 'Cube.003': ('body', 'brass'), 'Cube.004': ('body', 'wood')}, where=[('Cube', -1, 2, 0, 14, 'body', 'brass')], piv=dict(lever=(0, 41, 14)),
  pt=dict(muzzle=(0, 97.2, 19.3), eject=(1.5, 43, 18.8), sight=(0, 52, 21.1), grip=(0, 31.5, 12.6), fore=(-1, 60, 14.9))),
 autosg=dict(ob={'': ('body', 'metal'), 'Cube.001': ('slide', 'steel'), 'Cube.002': ('body', 'poly')}, where=[],
  pt=dict(muzzle=(0, 101.2, 16.3), eject=(2, 46, 16.9), sight=(0, 37, 19.9), grip=(0, 30.2, 8.6), fore=(-.6, 64, 11.8), rail=(0, 46, 18.7))),
 shotgun=dict(ob={'': ('body', 'metal'), 'Cube.001': ('body', 'rubber'), 'Cube.002': ('slide', 'wood'), 'Cube.003': ('slide', 'steel'), 'Cube.005': ('body', 'wood')}, where=[],
  pt=dict(muzzle=(0, 100.2, 16.7), eject=(2, 45.5, 16.2), sight=(0, 36, 18.9), grip=(0, 27.8, 11.4), fore=(-.6, 66, 11.6))),
 stubby=dict(ob={'': ('body', 'parker'), 'Cube.001': ('slide', 'steel'), 'Cylinder': ('slide', 'poly')}, where=[('Cube', -1, 8.2, 0, 9.7, 'body', 'grip')],
  pt=dict(muzzle=(0, 70.2, 13.9), eject=(2, 21, 14.2), sight=(0, 15, 16.7), grip=(0, 5.4, 7), fore=(-.6, 44, 9.6))),
 pistol=dict(ob={'': ('slide', 'metal'), 'Cube.001': ('body', 'poly'), 'Cube.002': ('barrel', 'steel'), 'Cube.003': ('mag', 'parker')}, where=[('Cube.001', 1, 6.2, 1, 7.6, 'body', 'grip')],
  pt=dict(muzzle=(0, 19.6, 12), eject=(1.2, 10, 12.7), sight=(0, 1.8, 13.6), grip=(0, 4.3, 6.4), fore=(-.6, 4.5, 5.5))),
 m1911=dict(ob={'': ('body', 'steel'), 'Cube.001': ('body', 'checkw'), 'Cube.002': ('slide', 'steel'), 'Cube.003': ('barrel', 'inner'), 'Cube.005': ('mag', 'parker'), 'Cube.004': ('body', 'metal'), 'Cylinder': ('barrel', 'metal')}, where=[],
  pt=dict(muzzle=(0, 22.2, 12.4), eject=(1.2, 11, 13), sight=(0, 4, 13.9), grip=(0, 4.6, 6.2), fore=(-.6, 4.8, 5.3))),
 ruger=dict(ob={'': ('body', 'metal'), 'Cube.001': ('body', 'steel'), 'Cube.002': ('body', 'check'), 'Cube.003': ('mag', 'steel'), 'Cylinder.001': ('slide', 'steel'), 'Cylinder.002': ('body', 'steel'), 'Cylinder.003': ('body', 'steel')}, where=[],
  pt=dict(muzzle=(0, 27.2, 13.4), eject=(1.2, 9, 13.9), sight=(0, 3, 15.1), grip=(0, 4.4, 6.9), fore=(-.6, 4.6, 6))))
AT = dict(silencer=('Silencer', 17, 'x', 'parker'), holo=('EOTechSight', 9.6, 'y', 'metal'), reddot=('Red_Dot_Sight', 9.6, '-x', 'metal'), x2=('2xRedDotOptic', 12, '-x', 'metal'))
def add(g, part, mat, bm, src):
    g.part(part); me = bpy.data.meshes.new('m'); bm.to_mesh(me); me.materials.clear(); me.materials.append(bpy.data.materials[mat]); o = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(o); g.parts[part]['obs'].append(o)
def split(g, o, rule):
    bm0 = bmesh.new(); bm0.from_mesh(o.data); tag = [rule(f.calc_center_median()) for f in bm0.faces]
    for t in dict.fromkeys(tag):
        if not t or t[0] is None: continue
        bm = bm0.copy(); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f, u in zip(bm.faces, tag) if u != t], context='FACES')
        for f in bm.faces: f.material_index = 0
        bm.transform(Matrix.Scale(S, 4)); add(g, t[0], t[1], bm, o); bm.free()
    bm0.free(); bpy.data.objects.remove(o)
def build(k):
    g = R(); g.pt = {}; m = M[k]; g.part('body')
    for n, p in m.get('piv', {}).items(): g.parts[n] = dict(obs=[], pivot=p)
    for o in load(k):
        n = o.name; d = m['ob'].get(n, m['ob']['']); W = [w for w in m['where'] if w[0] == n]
        if d: split(g, o, lambda c: next(((w[5], w[6]) for w in W if w[1] <= c.y < w[2] and w[3] <= c.z < w[4]), d))
        else: bpy.data.objects.remove(o)
    g.pts(**m['pt']); q = m['pt']['grip']; P = k in ('pistol', 'm1911', 'ruger'); g.rel((-5.2 if P else -8)-q[1], (-5.7 if P else -6.5)-q[2]); return g
def attach(k):
    f, L, ax, mt = AT[k]; g = R(); g.pt = {}; g.part('body'); n0 = set(bpy.data.objects); bpy.ops.wm.fbx_import(filepath=f'{PK}/Models/FBX/Attachments/{f}.fbx'); O = [o for o in bpy.data.objects if o not in n0 and o.type == 'MESH']
    T = {'y': Matrix(), 'x': Matrix.Rotation(math.pi/2, 4, 'Z'), '-x': Matrix.Rotation(-math.pi/2, 4, 'Z')}[ax]
    for o in O: o.data.transform(T @ o.matrix_world); o.matrix_world = Matrix()
    V = [v.co for o in O for v in o.data.vertices]; lo = [min(v[i] for v in V) for i in range(3)]; hi = [max(v[i] for v in V) for i in range(3)]; s = L/(hi[1]-lo[1])
    c = Vector(((lo[0]+hi[0])/2, lo[1] if k == 'silencer' else (lo[1]+hi[1])/2, (lo[2]+hi[2])/2 if k == 'silencer' else lo[2]))
    if k in ('reddot', 'holo', 'x2'): c.x = 0
    for o in O: o.data.transform(Matrix.Scale(s, 4) @ Matrix.Translation(-c))
    H = (hi[2]-lo[2])*s; print(k, 'size', [round((hi[i]-lo[i])*s, 2) for i in range(3)], 'x', round(lo[0]*s, 2), round(hi[0]*s, 2))
    for o in O:
        if k == 'reddot' and o.name == 'Cube.001': bpy.data.objects.remove(o); continue
        split(g, o, lambda q: ('body', 'rubber' if k == 'holo' and o.name == 'Cube.001' else mt))
    if k == 'silencer': g.pts(muzzle=(0, L, 0))
    else:
        z, y = dict(holo=(H*.70, 1.5), reddot=(H*.735, 3.3), x2=(4.6, 3))[k]; g.cyl((0, y, z), (0, y+.02, z), .05, 'dotr', 12, 0); g.pts(sight=(0, -L/2, z))
        if k == 'holo': g.ring(y, y+.02, z, .55, .5, 'dotr', 40)
    return g
if __name__ == '__main__' and sys.argv[1] != 'grid':
    import bakegun
    for k in sys.argv[2:]:
        t = time.time(); reset(); g = attach(k) if k in AT else build(k)
        if int(sys.argv[1]) < 1000: bakegun.OUT = '/tmp/gp/'
        bakegun.run(g, k, sys.argv[1]); print(k, 'done %.0fs' % (time.time()-t), flush=True)
