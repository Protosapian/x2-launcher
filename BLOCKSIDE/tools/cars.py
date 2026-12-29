import sys, math
import mk
from mk import *
from mathutils.bvhtree import BVHTree
OUT = H+'/city/game/assets/cars/'
mk.S = 1.0
MATS.clear(); MATS.update(paint=((.5, .03, .03), .3, .25), paint2=((.85, .85, .85), .1, .3), glass=((.012, .016, .02), .4, .05), trim=((.015, .015, .016), 0, .6), chrome=((.6, .6, .62), 1, .18), rubber=((.016, .016, .016), 0, .9), head=((.9, .92, .95), .1, .1), tail=((.45, .01, .01), 0, .2), amber=((.8, .3, .02), 0, .3), plate=((.75, .75, .72), 0, .5), bluel=((.02, .08, .9), 0, .2), redl=((.9, .02, .02), 0, .2), sign=((.95, .75, .1), 0, .4), rim=((.42, .43, .45), .9, .3), brake=((.2, .2, .21), 1, .4), under=((.02, .02, .02), 0, .9))
def cat(p, n=1): return p
def body(g, st, arches, wr, sub=2, crown=.02):
    bm = bmesh.new(); rows = []
    for y, hw, zb, zs, zt in st:
        half = [(0, zb), (hw*.72, zb), (hw*.955, zb+.05), (hw, zb+(zs-zb)*.48), (hw*.992, zs-.05), (hw*.955, zs), (hw*.86, zt-.012), (hw*.45, zt+crown*.7), (0, zt+crown)]
        ring = [(x, z) for x, z in half]+[(-x, z) for x, z in half[-2:0:-1]]; rows.append([bm.verts.new((x, y, z)) for x, z in ring])
    n = len(rows[0])
    for A, B in zip(rows, rows[1:]):
        for i in range(n): bm.faces.new((A[i], A[(i+1) % n], B[(i+1) % n], B[i]))
    for R in (rows[0], rows[-1]):
        h = n//2
        for i in range(h):
            a, b, c, d = R[i], R[(i+1)], R[(n-i-1) % n], R[(n-i) % n]
            f = [a, b, c] if i == 0 else ([a, b, d] if b == c else [a, b, c, d])
            bm.faces.new(f)
    ob = g._ob(bm, 'paint'); m = ob.modifiers.new('s', 'SUBSURF'); m.levels = sub; m.render_levels = sub
    bpy.context.view_layer.objects.active = ob; bpy.ops.object.modifier_apply(modifier='s')
    hw = max(s[1] for s in st)
    for y in arches: 
        for q in (-1, 1): g.cut(ob, (q*(hw-.02), y, wr-.0), (.56, wr*2.24, wr*2.24), cyl=True)
        for q in (-1, 1): g.cyl((q*(hw-.29), y, wr), (q*(hw-.05), y, wr), wr*1.12, 'under', 24, 0); w = g.parts[g.cur]['obs'].pop(); bm = bmesh.new(); bm.from_mesh(w.data); bmesh.ops.delete(bm, geom=[f for f in bm.faces if abs(f.normal.x) > .9 or f.calc_center_median().z < max(.3, st[4][2]+.06)], context='FACES'); bmesh.ops.reverse_faces(bm, faces=bm.faces); bm.to_mesh(w.data); bm.free(); g.parts[g.cur]['obs'].append(w)
    zb = st[4][2]; g.box((0, (arches[0]+arches[1])/2, zb+.2), ((hw-.32)*2, arches[0]-arches[1]+1.0, .34), 'under', 0)
    dg = bpy.context.evaluated_depsgraph_get(); b2 = bmesh.new(); b2.from_object(ob, dg); g.bvh = BVHTree.FromBMesh(b2); return ob
def side(g, path, w, mat, off=.004, res=.08):
    P = [Vector(path[0])]
    for a, b in zip(path, path[1:]):
        a, b = Vector(a), Vector(b); k = max(1, int((b-a).length/res)); P += [a+(b-a)*(i+1)/k for i in range(k)]
    for q in (-1, 1):
        bm = bmesh.new(); L = []
        for i, p in enumerate(P):
            d = (P[min(i+1, len(P)-1)]-P[max(i-1, 0)]).normalized(); k = Vector((-d.y, d.x))*w/2; r = []
            for s in (1, -1):
                o = p+k*s; h = g.bvh.ray_cast(Vector((q*3, o.x, o.y)), Vector((-q, 0, 0))); r.append(bm.verts.new((h[0].x+q*off, o.x, o.y)) if h[0] else None)
            L.append(r)
        for A, B in zip(L, L[1:]):
            if None not in A+B: bm.faces.new((A[1], A[0], B[0], B[1]) if q < 0 else (A[0], A[1], B[1], B[0]))
        me = bpy.data.meshes.new('d'); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new('d', me); bpy.context.collection.objects.link(ob); me.materials.append(bpy.data.materials[mat]); g.parts[g.cur]['obs'].append(ob)
def patch(g, front, x0, x1, z0, z1, mat, off=.011, n=14, m=6, sl=0, both=True, cutc=0):
    for q in ((-1, 1) if both else (1,)):
        bm = bmesh.new(); V = []
        for j in range(m+1):
            r = []
            for i in range(n+1):
                u, v = i/n, j/m; x = x0+(x1-x0)*u; z = z0+(z1-z0)*v+sl*u*(1 if j == m else .55); x *= q
                h = g.bvh.ray_cast(Vector((x, 6 if front else -6, z)), Vector((0, -1 if front else 1, 0))); r.append(bm.verts.new((x, h[0].y+(off if front else -off), z)) if h[0] else None)
            V.append(r)
        for a, b in zip(V, V[1:]):
            for i in range(n):
                f = [a[i], a[i+1], b[i+1], b[i]]
                if None not in f: bm.faces.new(f if (q > 0) != front else f[::-1])
        me = bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free(); ob = bpy.data.objects.new('p', me); bpy.context.collection.objects.link(ob); me.materials.append(bpy.data.materials[mat]); g.parts[g.cur]['obs'].append(ob)
def green(g, lo, hi, pill, roofth=.05, rake=None, bev=.05):
    """lo/hi: (yfront, yrear, halfwidth, z)"""
    (yf, yr, w, z), (rf, rr, rw, rz) = lo, hi
    def hull(grow, mat, zt=None, b=.07):
        bm = bmesh.new(); A = [(w+grow, yf+grow), (-w-grow, yf+grow), (-w-grow, yr-grow), (w+grow, yr-grow)]; B = [(rw+grow, rf+grow), (-rw-grow, rf+grow), (-rw-grow, rr-grow), (rw+grow, rr-grow)]
        a = [bm.verts.new((x, y, z)) for x, y in A]; c = [bm.verts.new((x, y, rz)) for x, y in B]; bm.faces.new(a); bm.faces.new(c[::-1])
        for i in range(4): bm.faces.new((a[i], a[(i+1) % 4], c[(i+1) % 4], c[i]))
        return g._ob(bm, mat, b, 3, 20)
    hull(0, 'glass')
    n = 5; bm = bmesh.new(); V = []
    for j in range(7):
        v = j/6; r = []
        for i in range(n*2+1): u = i/n-1; x = u*(rw+.012); r.append(bm.verts.new((x, rf+.02+(rr-rf-.04)*v, rz-.015+.05*(1-u*u)*(1-(2*v-1)**4)*1.0+.012)))
        V.append(r)
    for a, b in zip(V, V[1:]):
        for i in range(n*2): bm.faces.new((a[i], a[i+1], b[i+1], b[i]))
    r = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces)); 
    for e in r['geom']:
        if isinstance(e, bmesh.types.BMVert): e.co.z -= roofth
    g._ob(bm, 'paint', .012, 2, 50)
    def bar(p, q, tw, mat='paint', th=.03):
        for s in (-1, 1):
            a, b = Vector((p[0]*s, p[1], p[2])), Vector((q[0]*s, q[1], q[2])); d = b-a; bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); M = Matrix.Translation((a+b)/2) @ d.to_track_quat('Z', 'X').to_matrix().to_4x4() @ Matrix.Diagonal((th, tw, d.length*1.03, 1))
            ax = Matrix.Translation((a+b)/2); fz = d.normalized(); fx = Vector((s, 0, .3)); fx = (fx-fz*fx.dot(fz)).normalized(); fy = fz.cross(fx); R = Matrix((fx, fy, fz)).transposed().to_4x4()
            bm.transform(ax @ R @ Matrix.Diagonal((th, tw, d.length*1.04, 1))); g._ob(bm, mat, .01, 2)
    k = .9
    bar((w-.02, yf-.03, z), (rw-.02, rf-.02, rz), .07)
    for t, tw, m in pill: bar((w+.002, yf+(yr-yf)*t[0], z), (rw+.002, rf+(rr-rf)*t[1], rz), tw, m, .02)
    bar((w-.02, yr+.05, z), (rw-.02, rr+.04, rz), .12)
    for s in (-1, 1): g.box((s*(rw+.0), (rf+rr)/2, rz-.012), (.05, rf-rr-.03, .05), 'paint', .012); g.box((s*(w+.004), (yf+yr)/2, z+.012), (.03, yf-yr-.05, .03), 'trim', .006)
def common(g, L, hw, belt, doors, zb, handle=True, mir=None):
    for d in doors: side(g, d, .012, 'trim')
    for y in handle or []: 
        for q in (-1, 1):
            h = g.bvh.ray_cast(Vector((q*3, y, belt-.1)), Vector((-q, 0, 0))); g.box((h[0].x+q*.014, y, belt-.1), (.03, .17, .028), 'chrome' if False else 'paint', .01)
    if mir:
        for q in (-1, 1): g.box((q*(mir[0]+.09), mir[1], mir[2]+.05), (.2, .1, .14), 'paint', .035, seg=3); g.box((q*(mir[0]+.09), mir[1]-.052, mir[2]+.05), (.16, .01, .1), 'chrome', 0); g.box((q*(mir[0]-.02), mir[1]+.01, mir[2]), (.1, .05, .04), 'trim', .01)
def plate(g, yf, yr, zf, zr): g.box((0, yf, zf), (.32, .012, .15), 'plate', .004); g.box((0, yr, zr), (.32, .012, .15), 'plate', .004)
def hit(g, front, x, z): h = g.bvh.ray_cast(Vector((x, 6 if front else -6, z)), Vector((0, -1 if front else 1, 0))); return h[0].y
def exhaust(g, yr, x=.5, z=.27): g.cyl((x, yr+.25, z), (x, yr-.02, z), .035, 'chrome', 14, 0); g.cyl((x, yr, z), (x, yr-.023, z), .028, 'under', 12, 0)
def sedan(g, kind=None):
    st = [(2.33, .66, .33, .52, .60), (2.28, .78, .26, .60, .68), (2.1, .87, .2, .69, .76), (1.6, .91, .19, .80, .87), (.95, .92, .19, .88, .955), (.6, .92, .19, .90, .975), (-.4, .925, .19, .93, .99), (-1.2, .925, .19, .95, 1.02), (-1.75, .91, .2, .96, 1.045), (-2.15, .87, .24, .94, 1.04), (-2.33, .78, .32, .84, .97), (-2.38, .68, .42, .72, .84)]
    body(g, st, (1.42, -1.38), .335); green(g, (.98, -1.72, .80, .95), (.18, -1.02, .60, 1.43), [((.42, .48), .07, 'trim'), ((.8, .9), .05, 'trim')])
    common(g, 0, .92, .93, [[(.92, .9), (.86, .3), (.7, .25)], [(-.16, .93), (-.16, .26)], [(-1.02, .95), (-1.0, .75), (-.86, .5), (-.8, .26)], [(.7, .25), (-.8, .26)]], .2, [-.02, -.88], (.84, .72, .98))
    side(g, [(1.0, .235), (-.95, .235)], .09, 'trim', .006); patch(g, 1, .5, .82, .60, .70, 'head', sl=.02); patch(g, 1, 0, .42, .50, .66, 'trim'); patch(g, 1, 0, .62, .28, .42, 'trim'); patch(g, 1, .66, .74, .36, .42, 'head', n=3)
    for i in range(4): patch(g, 1, 0, .41, .525+i*.034, .537+i*.034, 'chrome', .012, m=1)
    patch(g, 0, .5, .84, .78, .90, 'tail', sl=.0); patch(g, 0, .5, .6, .8, .85, 'head', .01, n=3); patch(g, 0, 0, .7, .36, .46, 'trim'); side(g, [(-2.03, .84), (-2.24, .86)], .09, 'tail', .006)
    plate(g, hit(g, 1, 0, .45)+.012, hit(g, 0, 0, .68)-.01, .45, .68); exhaust(g, -2.36)
    if kind == 'taxi': g.box((0, -.4, 1.56), (.62, .22, .16), 'sign', .03); side(g, [(1.7, .62), (-2.0, .62)], .07, 'trim', .005)
    if kind == 'police':
        [side(g, [(.84, .335+.07*i), (-.8, .335+.07*i)], .072, 'paint2', .004) for i in range(8)]; side(g, [(-.16, .9), (-.16, .3)], .014, 'trim', .009); g.box((0, -.35, 1.54), (1.1, .1, .06), 'trim', .01)
        g.box((-.33, -.35, 1.575), (.44, .26, .1), 'redl', .03); g.box((.33, -.35, 1.575), (.44, .26, .1), 'bluel', .03); g.box((0, -.35, 1.575), (.2, .26, .1), 'head', .02)
        g.strip([(2.36, .32), (2.42, .4), (2.42, .74), (2.3, .78)], .05, .05, 'trim', x=.3); g.strip([(2.36, .32), (2.42, .4), (2.42, .74), (2.3, .78)], .05, .05, 'trim', x=-.3); g.box((0, 2.42, .6), (.9, .05, .05), 'trim', .01)
        w = side
    g.pts(wf=(.77, 1.42, .335), wr=(.77, -1.38, .335), head=(.66, 2.3, .65), tail=(.66, -2.4, .85), seat=(-.38, .1, .3), smoke=(0, 1.7, .9))
def sports(g):
    st = [(2.24, .7, .2, .42, .46), (2.18, .84, .14, .50, .54), (1.95, .92, .12, .62, .63), (1.45, .97, .12, .74, .74), (.9, .955, .12, .76, .79), (.2, .93, .12, .78, .83), (-.6, .95, .12, .83, .88), (-1.2, .99, .12, .90, .93), (-1.65, .985, .14, .90, .955), (-2.0, .94, .2, .86, .95), (-2.18, .86, .3, .78, .93), (-2.22, .76, .4, .7, .86)]
    body(g, st, (1.36, -1.3), .34); green(g, (.86, -1.72, .76, .80), (-.1, -.72, .52, 1.17), [((.52, .75), .08, 'trim')])
    common(g, 0, .95, .8, [[(.62, .74), (.55, .3), (.45, .2)], [(-.62, .84), (-.66, .5), (-.52, .2)], [(.45, .2), (-.52, .2)]], .12, [-.48], (.8, .55, .84))
    side(g, [(-.72, .66), (-.95, .60)], .16, 'trim', .006); side(g, [(1.0, .16), (-.9, .16)], .08, 'trim', .008); patch(g, 1, .52, .86, .50, .57, 'head', sl=.03); patch(g, 1, 0, .4, .2, .36, 'trim'); patch(g, 1, .5, .82, .2, .38, 'trim')
    patch(g, 0, .1, .84, .74, .80, 'tail'); patch(g, 0, 0, .74, .32, .5, 'trim'); plate(g, hit(g, 1, 0, .4)+.012, hit(g, 0, 0, .62)-.01, .4, .62)
    for q in (-1, 1): exhaust(g, -2.2, q*.3, .36); g.box((q*.62, -1.95, 1.02), (.04, .16, .2), 'trim', .01)
    g.box((0, -2.0, 1.13), (1.62, .3, .035), 'paint', .015, rx=5); g.box((0, 2.08, .16), (1.5, .2, .025), 'trim', .005)
    for i in range(3): g.box((0, -1.35-i*.12, 1.0-i*.035), (.8, .07, .02), 'trim', .005, rx=-10)
    g.pts(wf=(.82, 1.36, .34), wr=(.82, -1.3, .34), head=(.7, 2.2, .55), tail=(.6, -2.25, .77), seat=(-.38, -.1, .15), smoke=(0, -1.6, .95))
def suv(g):
    st = [(2.33, .74, .42, .68, .82), (2.28, .84, .34, .78, .93), (2.05, .92, .28, .88, 1.0), (1.5, .95, .27, .97, 1.06), (.95, .955, .27, 1.02, 1.1), (0, .955, .27, 1.05, 1.12), (-1.2, .955, .27, 1.07, 1.14), (-1.9, .94, .29, 1.08, 1.15), (-2.25, .89, .36, 1.05, 1.14), (-2.34, .8, .46, .98, 1.1)]
    body(g, st, (1.44, -1.42), .39); green(g, (1.02, -2.26, .84, 1.08), (.4, -2.0, .68, 1.7), [((.34, .3), .08, 'trim'), ((.68, .68), .09, 'trim')], .06)
    common(g, 0, .95, 1.05, [[(.95, 1.02), (.88, .4), (.75, .33)], [(-.12, 1.05), (-.12, .34)], [(-1.12, 1.07), (-1.08, .85), (-.92, .6), (-.85, .34)], [(.75, .33), (-.85, .34)]], .3, [.0, -.95], (.88, .78, 1.12))
    side(g, [(.95, .33), (-.9, .33)], .13, 'trim', .008); patch(g, 1, .54, .86, .78, .92, 'head'); patch(g, 1, 0, .5, .66, .9, 'trim'); patch(g, 1, 0, .74, .42, .56, 'trim')
    for i in range(3): patch(g, 1, 0, .48, .7+i*.07, .725+i*.07, 'chrome', .014, m=1)
    patch(g, 0, .68, .86, .74, 1.06, 'tail', n=3); patch(g, 0, 0, .78, .46, .6, 'trim'); plate(g, hit(g, 1, 0, .6)+.01, hit(g, 0, 0, .84)-.01, .6, .84); exhaust(g, -2.32, .5, .34)
    for q in (-1, 1): g.box((q*.6, -.75, 1.765), (.04, 2.1, .04), 'trim', .012)
    g.pts(wf=(.80, 1.44, .39), wr=(.80, -1.42, .39), head=(.7, 2.3, .85), tail=(.76, -2.36, .9), seat=(-.4, .1, .5), smoke=(0, 1.7, 1.1))
def pickup(g):
    st = [(2.72, .78, .5, .8, .95), (2.67, .9, .42, .92, 1.05), (2.4, .97, .34, 1.0, 1.1), (1.8, .99, .33, 1.05, 1.14), (1.2, .99, .33, 1.08, 1.17), (.2, .99, .33, 1.1, 1.18), (-.6, .99, .33, 1.1, 1.17), (-2.3, .99, .35, 1.1, 1.16), (-2.6, .98, .4, 1.1, 1.16), (-2.68, .94, .5, 1.08, 1.13)]
    b = body(g, st, (1.75, -1.65), .42); g.cut(b, (0, -1.62, 1.1), (1.62, 1.92, .9)); g.box((0, -1.62, .66), (1.63, 1.93, .04), 'under', .01)
    green(g, (1.3, -.58, .87, 1.14), (.72, -.46, .72, 1.76), [((.5, .42), .09, 'trim')], .06)
    common(g, 0, .99, 1.09, [[(1.12, 1.08), (1.08, .5), (.95, .4)], [(.28, 1.1), (.28, .4)], [(-.52, 1.1), (-.52, .4)], [(.95, .4), (-.52, .4)]], .35, [.42, -.38], (.92, 1.05, 1.17))
    side(g, [(1.15, .38), (-.95, .38)], .1, 'trim', .01); patch(g, 1, .6, .92, .86, 1.03, 'head'); patch(g, 1, 0, .56, .74, 1.02, 'trim'); g.box((0, 2.7, .56), (1.84, .2, .2), 'chrome', .05, seg=3); g.box((0, -2.74, .58), (1.9, .18, .16), 'chrome', .04)
    for i in range(3): patch(g, 1, 0, .54, .79+i*.08, .82+i*.08, 'chrome', .014, m=1)
    patch(g, 0, .82, .93, .76, 1.05, 'tail', n=2); plate(g, 2.83, hit(g, 0, 0, .8)-.01, .58, .8); exhaust(g, -2.6, .62, .4)
    g.pts(wf=(.84, 1.75, .42), wr=(.84, -1.65, .42), head=(.76, 2.7, .95), tail=(.86, -2.7, .9), seat=(-.4, .4, .6), smoke=(0, 2.1, 1.15))
def van(g):
    st = [(2.6, .78, .42, .74, .92), (2.55, .9, .34, .86, 1.02), (2.3, .97, .28, .98, 1.12), (1.95, .99, .27, 1.08, 1.22), (1.5, .995, .27, 1.12, 1.26), (0, .995, .27, 1.14, 1.26), (-2.2, .995, .28, 1.14, 1.26), (-2.55, .99, .32, 1.14, 1.26), (-2.6, .96, .4, 1.12, 1.24)]
    body(g, st, (1.65, -1.6), .37); green(g, (2.05, -2.56, .93, 1.2), (1.05, -2.5, .85, 2.15), [((.31, .12), .09, 'paint')], .08)
    for q in (-1, 1): g.box((q*.905, -.97, 1.68), (.05, 3.12, .92), 'paint', .02, ry=q*-4.8)
    g.box((0, -2.55, 1.98), (1.6, .04, .3), 'paint', .01); common(g, 0, 1, 1.14, [[(1.32, 1.12), (1.2, .5), (1.05, .34)], [(.4, 1.14), (.4, .34)], [(-.95, 1.14), (-.95, .34)], [(1.05, .34), (.4, .34)]], .3, [.56, .22], (.95, 1.35, 1.24))
    side(g, [(1.1, .33), (-1.05, .33)], .1, 'trim', .01); side(g, [(.35, 1.0), (-2.4, 1.0)], .02, 'trim', .006); patch(g, 1, .58, .9, .84, 1.02, 'head'); patch(g, 1, 0, .52, .7, .96, 'trim'); patch(g, 1, 0, .76, .42, .56, 'trim'); patch(g, 0, .85, .95, .7, 1.12, 'tail', n=2); g.box((0, -2.64, .44), (1.8, .1, .16), 'trim', .03); plate(g, hit(g, 1, 0, .6)+.01, -2.63, .6, .85); g.box((0, -2.615, .9), (.012, .02, .8), 'trim', 0)
    g.pts(wf=(.82, 1.65, .37), wr=(.82, -1.6, .37), head=(.74, 2.6, .93), tail=(.9, -2.65, .9), seat=(-.45, 1.0, .6), smoke=(0, 2.2, 1.1))
def bus(g):
    b = g.box((0, 0, 1.68), (2.5, 11, 2.7), 'paint', .16, seg=4)
    dg = bpy.context.evaluated_depsgraph_get(); b2 = bmesh.new(); b2.from_object(b, dg); g.bvh = BVHTree.FromBMesh(b2)
    for y in (3.4, -2.9):
        for q in (-1, 1): g.cut(b, (q*1.1, y, .5), (.7, 1.15, 1.15), cyl=True); g.cyl((q*.72, y, .5), (q*.78, y, .5), .56, 'under', 20, 0)
    for q in (-1, 1): 
        for i in range(8): g.box((q*1.235, 3.9-i*1.17, 2.05), (.05, 1.08, 1.0), 'glass', .02)
        g.box((q*1.245, 0, 1.36), (.03, 10.6, .1), 'paint2', .01)
    g.box((0, 5.47, 2.0), (2.2, .08, 1.35), 'glass', .04); g.box((0, 5.5, 2.83), (1.7, .04, .26), 'trim', .02); g.box((0, 5.52, 2.83), (1.4, .02, .14), 'sign', 0); g.box((0, -5.47, 2.2), (1.9, .08, .8), 'glass', .04); g.box((0, 5.52, .5), (2.4, .14, .3), 'trim', .05); g.box((0, -5.52, .5), (2.4, .14, .3), 'trim', .05)
    for q in (-1, 1): g.box((q*.92, 5.5, .9), (.38, .06, .2), 'head', .03); g.box((q*1.05, -5.5, 1.1), (.16, .06, .5), 'tail', .03); g.box((q*1.4, 5.35, 2.3), (.12, .2, .42), 'trim', .04); g.box((q*1.25, 5.4, 2.52), (.35, .05, .05), 'trim', .01)
    for y in (4.75, .4): g.box((1.245, y, 1.45), (.04, 1.0, 2.1), 'trim', .02); g.box((1.262, y-.24, 1.5), (.02, .44, 1.9), 'glass', .01); g.box((1.262, y+.24, 1.5), (.02, .44, 1.9), 'glass', .01)
    g.box((0, -3.6, 3.12), (1.6, 2.2, .24), 'paint2', .08); g.box((0, 1.5, 3.1), (1.4, 1.6, .2), 'paint2', .08); plate(g, 5.6, -5.6, .5, .5)
    g.pts(wf=(1.08, 3.4, .5), wr=(1.08, -2.9, .5), head=(.92, 5.5, .9), tail=(1.05, -5.5, 1.1), seat=(-.7, 4.6, .9), smoke=(0, -5, 1.6))
def wheel(g):
    g.rev([(-.115, .235), (-.12, .30), (-.105, .332), (-.09, .34), (.09, .34), (.105, .332), (.12, .30), (.115, .235)], 'rubber', ax='x', seg=28)
    g.rev([(-.1, .238), (.108, .238), (.112, .25), (.118, .25), (.119, .236), (.1, .222), (.02, .21), (.0, .21)], 'rim', ax='x', seg=28); g.cyl((-.05, 0, 0), (.0, 0, 0), .17, 'brake', 20, .005); g.cyl((-.06, 0, 0), (.02, 0, 0), .215, 'under', 20, 0)
    for i in range(5):
        a = 2*math.pi*i/5
        for d in (-.13, .13):
            c, s = math.cos(a+d), math.sin(a+d); c0, s0 = math.cos(a+d*.2), math.sin(a+d*.2); A, B = Vector((.085, c0*.03, s0*.03)), Vector((.095, c*.228, s*.228)); m = (A+B)/2
            g.box(tuple(m), (.03, .038, (B-A).length), 'rim', .008, rx=math.degrees(math.atan2(s*.228-s0*.03, c*.228-c0*.03))-90)
    g.cyl((.03, 0, 0), (.105, 0, 0), .05, 'rim', 16, .01)
def buswheel(g): wheel(g)
A = dict(sedan=sedan, taxi=lambda g: sedan(g, 'taxi'), police=lambda g: sedan(g, 'police'), sports=sports, suv=suv, pickup=pickup, van=van, bus=bus, wheel=wheel)
for k in sys.argv[1:] or A: reset(); g = G(); g.part('body'); A[k](g); g.finish(OUT+k+'.glb', ao=.5 if k != 'wheel' else .1)
