import bpy, bmesh, math, os
from mathutils import Vector, Matrix
H = os.path.expanduser('~')
MATS = dict(metal=((.045, .046, .05), .85, .38), steel=((.32, .33, .35), 1, .3), poly=((.028, .028, .03), 0, .62), rubber=((.018, .018, .018), 0, .85), wood=((.24, .095, .035), 0, .42), brass=((.7, .48, .18), 1, .3),
  lens=((.02, .05, .09), .6, .05), olive=((.13, .14, .075), .1, .6), tan=((.36, .27, .17), 0, .65), red=((.6, .02, .02), 0, .4), white=((.8, .8, .8), 0, .4), glow=((.1, .9, 1), 0, .3), dark=((.006, .006, .007), .2, .7), sight=((.1, .9, .15), 0, .4))
S = .01
def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for k, (c, m, r) in MATS.items():
        t = bpy.data.materials.new(k); b = t.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Metallic'].default_value = m; b.inputs['Roughness'].default_value = r
class G:
    def __init__(s): s.parts = {}; s.cur = 'body'; s.pt = {}
    def part(s, n, pivot=(0, 0, 0)): s.cur = n; s.parts.setdefault(n, dict(obs=[], pivot=pivot)); return s
    def _ob(s, bm, mat, bev=0, seg=2, ang=35, smooth=True):
        me = bpy.data.meshes.new('m'); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        ob = bpy.data.objects.new('o', me); bpy.context.collection.objects.link(ob); me.materials.append(bpy.data.materials[mat])
        if bev:
            m = ob.modifiers.new('b', 'BEVEL'); m.width = bev*S; m.segments = seg; m.limit_method = 'ANGLE'; m.angle_limit = math.radians(ang); m.harden_normals = False; m.use_clamp_overlap = True
        ob['sm'] = 1; s.parts.setdefault(s.cur, dict(obs=[], pivot=(0, 0, 0)))['obs'].append(ob); return ob
    def ext(s, pts, w, mat, bev=.12, x=0, seg=2, taper=1):
        bm = bmesh.new(); a = [bm.verts.new(((x-w/2)*S, y*S, z*S)) for y, z in pts]; b = [bm.verts.new(((x+w/2)*S, y*S, z*S)) for y, z in pts]
        bm.faces.new(a); bm.faces.new(b[::-1]); n = len(pts)
        for i in range(n): bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i]))
        return s._ob(bm, mat, bev, seg)
    def box(s, c, d, mat, bev=.08, rx=0, ry=0, rz=0, seg=2):
        bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); M = Matrix.Translation(Vector(c)*S) @ Matrix.Rotation(math.radians(rz), 4, 'Z') @ Matrix.Rotation(math.radians(ry), 4, 'Y') @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Diagonal((d[0]*S, d[1]*S, d[2]*S, 1))
        bm.transform(M); return s._ob(bm, mat, bev, seg)
    def rev(s, prof, mat, o=(0, 0, 0), ax='y', seg=20, bev=0, sx=1, sz=1):
        bm = bmesh.new(); R = []
        for t, r in prof:
            ring = []
            for i in range(seg):
                a = 2*math.pi*(i+.5)/seg; u, v = r*math.cos(a)*sx, r*math.sin(a)*sz; p = {'y': (u, t, v), 'x': (t, u, v), 'z': (u, v, t)}[ax]
                ring.append(bm.verts.new((Vector(p)+Vector(o))*S))
            R.append(ring)
        for A, B in zip(R, R[1:]):
            for i in range(seg): bm.faces.new((A[i], A[(i+1) % seg], B[(i+1) % seg], B[i]))
        bm.faces.new(R[0]); bm.faces.new(R[-1]); return s._ob(bm, mat, bev)
    def cyl(s, a, b, r, mat, seg=16, bev=.05, r2=None):
        a, b = Vector(a), Vector(b); d = b-a; bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=seg, radius1=r, radius2=r if r2 is None else r2, depth=d.length)
        bm.transform(Matrix.Scale(S, 4) @ Matrix.Translation((a+b)/2) @ d.to_track_quat('Z', 'Y').to_matrix().to_4x4()); return s._ob(bm, mat, bev, 1)
    def strip(s, path, w, t, mat, x=0, bev=.05, closed=False):
        n = len(path); L, R = [], []
        for i in range(n):
            p = Vector(path[i]); q = Vector(path[(i+1) % n] if closed or i < n-1 else path[i]); o = Vector(path[i-1] if closed or i > 0 else path[i]); d = (q-o).normalized(); k = Vector((-d.y, d.x)); L.append(p+k*t/2); R.append(p-k*t/2)
        bm = bmesh.new(); V = [[bm.verts.new((sx*S, p.x*S, p.y*S)) for sx, p in ((x-w/2, l), (x+w/2, l), (x+w/2, r), (x-w/2, r))] for l, r in zip(L, R)]
        for i in range(n if closed else n-1):
            A, B = V[i], V[(i+1) % n]
            for j in range(4): bm.faces.new((A[j], A[(j+1) % 4], B[(j+1) % 4], B[j]))
        if not closed: bm.faces.new(V[0]); bm.faces.new(V[-1])
        return s._ob(bm, mat, bev, 1)
    def cut(s, ob, c, d, rx=0, cyl=False, bmx=None):
        bm = bmesh.new()
        if cyl: bmesh.ops.create_cone(bm, cap_ends=True, segments=24, radius1=.5, radius2=.5, depth=1); bm.transform(Matrix.Rotation(math.pi/2, 4, 'Y'))
        else: bmesh.ops.create_cube(bm, size=1)
        bm.transform(Matrix.Translation(Vector(c)*S) @ Matrix.Rotation(math.radians(rx), 4, 'X') @ Matrix.Diagonal((d[0]*S, d[1]*S, d[2]*S, 1))); me = bpy.data.meshes.new('c'); bm.to_mesh(me); bm.free(); t = bpy.data.objects.new('c', me); bpy.context.collection.objects.link(t)
        bev = [m for m in ob.modifiers if m.type == 'BEVEL']; w = [(m.width, m.segments) for m in bev]
        for m in bev: ob.modifiers.remove(m)
        m = ob.modifiers.new('x', 'BOOLEAN'); m.object = t; m.operation = 'DIFFERENCE'; m.solver = 'EXACT'
        bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier='x'); bpy.data.objects.remove(t)
        for a, b in w: q = ob.modifiers.new('b', 'BEVEL'); q.width = a; q.segments = b; q.limit_method = 'ANGLE'; q.angle_limit = math.radians(35)
        return ob
    def rail(s, y0, y1, z, mat='metal', w=2.1, up=1, x=0):
        s.box((x, (y0+y1)/2, z), (w*.72, y1-y0, .35), mat, .03); n = int((y1-y0)/1.0)
        for i in range(n): s.box((x, y0+.5+i*(y1-y0)/n, z+.3*up), (w, .52, .32), mat, .05, seg=1)
    def mirror(s, fn):
        for q in (-1, 1): fn(q)
    def pts(s, **k): s.pt.update(k)
    def finish(s, path, ao=True, scale=1, up=None):
        bpy.ops.object.select_all(action='DESELECT'); finals = []
        for n, p in s.parts.items():
            if not p['obs']: continue
            dg = bpy.context.evaluated_depsgraph_get(); bm = bmesh.new(); mats = []
            for o in p['obs']:
                e = o.evaluated_get(dg); me = bpy.data.meshes.new_from_object(e); mn = o.data.materials[0].name
                if mn not in mats: mats.append(mn)
                for f in me.polygons: f.material_index = mats.index(mn)
                me.transform(o.matrix_world); bm.from_mesh(me)
            for o in p['obs']: bpy.data.objects.remove(o)
            bm.transform(Matrix.Translation(-Vector(p['pivot'])*S)); me = bpy.data.meshes.new(n); bm.to_mesh(me); bm.free()
            for k in mats: me.materials.append(bpy.data.materials[k])
            ob = bpy.data.objects.new(n, me); bpy.context.collection.objects.link(ob); ob.location = Vector(p['pivot'])*S; me.shade_smooth(); finals.append(ob)
            me.set_sharp_from_angle(angle=math.radians(42)); 
            m = ob.modifiers.new('w', 'WEIGHTED_NORMAL'); m.keep_sharp = True
            ca = me.color_attributes.new('Col', 'BYTE_COLOR', 'CORNER'); me.color_attributes.active_color = ca
        if ao:
            sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; w = bpy.data.worlds.new('w'); sc.world = w; w.light_settings.distance = ao if ao is not True else .06
            for ob in finals: ob.select_set(True)
            bpy.context.view_layer.objects.active = finals[0]; sc.render.bake.target = 'VERTEX_COLORS'
            bpy.ops.object.bake(type='AO')
        for k, v in s.pt.items(): e = bpy.data.objects.new(k, None); e.location = Vector(v)*S; bpy.context.collection.objects.link(e)
        bpy.ops.export_scene.gltf(filepath=path, export_apply=True, export_vertex_color='ACTIVE', export_yup=True, export_texcoords=False)
        print(os.path.basename(path), sum(len(o.data.loop_triangles) or len(o.data.polygons) for o in finals), flush=True)
