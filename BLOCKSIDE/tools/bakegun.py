import os, math, bpy, bmesh, numpy as np
from mathutils import Matrix, Vector
from mk import H, S, MATS
OUT = H+'/city/game/assets/guns/'
KEEP = ('lens', 'glow', 'dotr')
# base, metal, rough, wear colour, wear metal, wear amount, bump kind, bump strength
P = dict(metal=((.034, .035, .038), .55, .46, (.3, .3, .31), .9, .55, 'fine', .25), parker=((.045, .046, .048), .5, .56, (.3, .3, .3), .85, .5, 'fine', .35), steel=((.42, .42, .43), .9, .3, (.62, .62, .62), 1, .35, 'brush', .2), inner=((.34, .34, .35), .9, .34, (.6, .6, .6), 1, .3, 'brush', .2),
  poly=((.022, .022, .024), 0, .62, (.075, .075, .078), 0, .5, 'fine', .5), grip=((.017, .017, .018), 0, .85, (.06, .06, .06), 0, .35, 'stip', 1), check=((.02, .018, .017), 0, .75, (.07, .065, .06), 0, .4, 'check', 1), rubber=((.012, .012, .013), 0, .9, (.04, .04, .04), 0, .3, 'fine', .7),
  wood=((.2, .072, .022), 0, .36, (.32, .17, .08), 0, .45, 'wood', .4), bake=((.11, .022, .01), 0, .3, (.2, .07, .035), 0, .4, 'fine', .2), brass=((.62, .4, .14), .95, .28, (.8, .62, .32), 1, .3, 'brush', .15), olive=((.082, .088, .043), 0, .66, (.2, .2, .16), .1, .55, 'fine', .6), tan=((.23, .17, .11), 0, .65, (.35, .3, .24), 0, .5, 'fine', .5), fde=((.23, .17, .11), 0, .65, (.35, .3, .24), 0, .5, 'fine', .5),
  checkw=((.12, .042, .013), 0, .5, (.25, .12, .05), 0, .35, 'check', 1), checkb=((.075, .015, .007), 0, .42, (.16, .05, .025), 0, .35, 'check', 1),
  red=((.42, .012, .01), 0, .42, (.6, .2, .16), 0, .4, 'fine', .2), white=((.55, .56, .57), 0, .42, (.16, .16, .17), .3, .5, 'fine', .3), dark=((.006, .006, .007), 0, .8, (.012, .012, .012), 0, .1, 'fine', .2), paint=((.5, .5, .48), 0, .65, (.2, .2, .2), 0, .3, 'fine', .1), sight=((.1, .9, .15), 0, .4, (.1, .9, .15), 0, 0, 'fine', 0))
def mat(nm, img):
    base, me, ro, wc, wm, wa, bk, bs = P[nm]; m = bpy.data.materials.new('B_'+nm); nt = m.node_tree; nt.nodes.clear(); N = lambda t, **k: _n(nt, t, k); L = nt.links.new
    tc = N('ShaderNodeTexCoord'); geo = N('ShaderNodeNewGeometry'); mp = N('ShaderNodeMapping'); L(tc.outputs['Object'], mp.inputs[0]); mp.inputs['Scale'].default_value = (100, 100, 100)
    def noise(sc, det=4, st=(1, 1, 1), ro_=.6):
        q = N('ShaderNodeMapping'); L(mp.outputs[0], q.inputs[0]); q.inputs['Scale'].default_value = st; n = N('ShaderNodeTexNoise'); n.inputs['Scale'].default_value = sc; n.inputs['Detail'].default_value = det; n.inputs['Roughness'].default_value = ro_; L(q.outputs[0], n.inputs['Vector']); return n.outputs[0]
    def mth(op, a, b=0, cl=False):
        n = N('ShaderNodeMath', operation=op, use_clamp=cl)
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)): n.inputs[i].default_value = v
            else: L(v, n.inputs[i])
        return n.outputs[0]
    def rng(v, a, b, c=0, d=1): n = N('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); L(v, n.inputs[0]); [setattr(n.inputs[i+1], 'default_value', x) for i, x in enumerate((a, b, c, d))]; return n.outputs[0]
    def mix(f, a, b):
        n = N('ShaderNodeMix', data_type='RGBA'); I = [n.inputs[0], n.inputs[6], n.inputs[7]]
        for i, v in zip(I, (f, a, b)):
            if isinstance(v, (int, float)): i.default_value = v
            elif isinstance(v, tuple): i.default_value = (*v, 1)
            else: L(v, i)
        return n.outputs[2]
    bev = N('ShaderNodeBevel', samples=6); bev.inputs['Radius'].default_value = .0011; dt = N('ShaderNodeVectorMath', operation='DOT_PRODUCT'); L(bev.outputs[0], dt.inputs[0]); L(geo.outputs['True Normal'], dt.inputs[1])
    ao = N('ShaderNodeAmbientOcclusion', samples=8); ao.inputs['Distance'].default_value = .018; occ = ao.outputs['AO']
    convex = mth('MULTIPLY', rng(dt.outputs['Value'], .985, .86), rng(occ, .45, .75)); edge = mth('MULTIPLY', convex, rng(noise(2.2, 6), .34, .62)); big = noise(.35, 5); scr = mth('MULTIPLY', rng(noise(1.0, 3, (1.5, .1, 9)), .70, .75), rng(noise(.5, 2), .45, .62)); wear = mth('MULTIPLY', mth('ADD', edge, mth('MULTIPLY', scr, .35)), wa*1.5, True)
    col = mix(rng(big, .3, .7), tuple(c*.87 for c in base), tuple(min(c*1.13, 1) for c in base)); h = noise(9, 3)
    if bk == 'wood':
        g1 = noise(1.6, 6, (1, .055, 1), .65); g2 = noise(9, 3, (1, .05, 1)); f = mth('ADD', mth('MULTIPLY', rng(g1, .3, .7), .8), mth('MULTIPLY', rng(g2, .42, .7), .35), True); col = mix(f, (.3, .12, .038), (.075, .022, .008)); h = mth('SUBTRACT', 1, f)
    if bk == 'brush': h = noise(3, 4, (6, .2, 6))
    if bk in ('stip', 'check'):
        v = N('ShaderNodeTexVoronoi', feature='F1') if bk == 'stip' else None
        if v: L(mp.outputs[0], v.inputs['Vector']); v.inputs['Scale'].default_value = 4; h = rng(v.outputs['Distance'], .55, .1)
        else:
            sx = N('ShaderNodeSeparateXYZ'); L(mp.outputs[0], sx.inputs[0]); a = mth('ADD', sx.outputs[1], mth('MULTIPLY', sx.outputs[2], .62)); b = mth('SUBTRACT', sx.outputs[1], mth('MULTIPLY', sx.outputs[2], .62)); h = mth('MULTIPLY', mth('PINGPONG', mth('MULTIPLY', a, 4), 1), mth('PINGPONG', mth('MULTIPLY', b, 4), 1))
        col = mix(h, tuple(c*.5 for c in base), tuple(c*1.5 for c in base))
    col = mix(wear, col, wc); dirt = mth('MULTIPLY', rng(occ, .75, .25), .6); dust = mth('MULTIPLY', rng(noise(.8, 7), .56, .75), .06); col = mix(dirt, col, tuple(c*.25+.002 for c in base)); col = mix(dust, col, (.12, .1, .075))
    rr = mth('ADD', ro-.1, mth('MULTIPLY', rng(noise(1.3, 7), .25, .75), .24)); rr = mth('SUBTRACT', rr, mth('MULTIPLY', wear, .14 if wm else -.1)); rr = mth('ADD', rr, mth('MULTIPLY', dirt, .25), True); mm = mth('ADD', mth('MULTIPLY', mth('SUBTRACT', 1, wear), me), mth('MULTIPLY', wear, wm), True)
    cb = N('ShaderNodeCombineColor'); L(rng(occ, 0, 1, .12, 1), cb.inputs[0]); L(rr, cb.inputs[1]); L(mm, cb.inputs[2])
    bp = N('ShaderNodeBump'); bp.inputs['Strength'].default_value = bs*(.35 if bk == 'fine' else .5); bp.inputs['Distance'].default_value = .0002 if bk != 'stip' else .0004; L(h, bp.inputs['Height']); L(bev.outputs[0], bp.inputs['Normal'])
    e1 = N('ShaderNodeEmission'); L(col, e1.inputs[0]); e2 = N('ShaderNodeEmission'); L(cb.outputs[0], e2.inputs[0]); d = N('ShaderNodeBsdfDiffuse'); L(bp.outputs[0], d.inputs['Normal']); o = N('ShaderNodeOutputMaterial'); t = N('ShaderNodeTexImage'); nt.nodes.active = t; t.select = True; m['x'] = 1
    return m, (e1, e2, d), o, t
def _n(nt, t, k):
    n = nt.nodes.new(t)
    for a, b in k.items(): setattr(n, a, b)
    return n
def run(g, name, res):
    res = int(res); fin = []
    for n, p in g.parts.items():
        if not p['obs']: continue
        dg = bpy.context.evaluated_depsgraph_get(); bm = bmesh.new(); mats = []
        for o in p['obs']:
            me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); mn = o.data.materials[0].name
            if mn not in mats: mats.append(mn)
            for f in me.polygons: f.material_index = mats.index(mn)
            me.transform(o.matrix_world); bm.from_mesh(me)
        for o in p['obs']: bpy.data.objects.remove(o)
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4]); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=2e-6); bm.transform(Matrix.Translation(-Vector(p['pivot'])*S)); me = bpy.data.meshes.new(n); bm.to_mesh(me); bm.free()
        for k in mats: me.materials.append(bpy.data.materials[k])
        ob = bpy.data.objects.new(n, me); bpy.context.collection.objects.link(ob); ob.location = Vector(p['pivot'])*S; me.shade_smooth(); me.set_sharp_from_angle(angle=math.radians(40)); fin.append(ob)
    vl = bpy.context.view_layer; bpy.ops.object.select_all(action='DESELECT')
    for o in fin: o.select_set(True)
    vl.objects.active = fin[0]; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=1.5/res, margin_method='ADD'); bpy.ops.object.mode_set(mode='OBJECT')
    used = {m.name for o in fin for m in o.data.materials}; B = {k: mat(k, None) for k in used if k not in KEEP}; imgs = [bpy.data.images.new(k, res, res, alpha=False, float_buffer=False, is_data=k != 'c') for k in ('c', 'o', 'n')]
    dummy = bpy.data.images.new('d', 8, 8)
    for k in used & set(KEEP): t = _n(bpy.data.materials[k].node_tree, 'ShaderNodeTexImage', {}); t.image = dummy; bpy.data.materials[k].node_tree.nodes.active = t
    for o in fin:
        for i, s in enumerate(o.data.materials):
            if s.name in B: o.data.materials[i] = B[s.name][0]
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.view_settings.view_transform = 'Standard'; bk = sc.render.bake; bk.margin = 4; bk.use_clear = False; sc.world = bpy.data.worlds.new('w')
    for i, (ty, n) in enumerate((('EMIT', 4), ('EMIT', 4), ('NORMAL', 4))):
        sc.cycles.samples = n
        for m, sh, o, t in B.values(): t.image = imgs[i]; m.node_tree.links.new(sh[i].outputs[0], o.inputs[0])
        bpy.ops.object.bake(type=ty)
    from PIL import Image
    for im, k, q in zip(imgs, 'con', (86, 82, 88)):
        a = np.empty(res*res*4, np.float32); im.pixels.foreach_get(a); a = (a.reshape(res, res, 4)[::-1, :, :3]*255+.5).clip(0, 255).astype(np.uint8); Image.fromarray(a).save(f'{OUT}{name}_{k}.webp', quality=q, method=5)
    one = bpy.data.materials.new('gun')
    for o in fin:
        me = o.data; keep = [k for k in me.materials]; idx = [0]+[j for j, k in enumerate(keep) if k.name in KEEP]; new = [one]+[k for k in keep if k.name in KEEP]; mp = {j: (new.index(k) if k.name in KEEP else 0) for j, k in enumerate(keep)}; mi = [mp[f.material_index] for f in me.polygons]; me.materials.clear()
        for k in new: me.materials.append(k)
        me.polygons.foreach_set('material_index', mi)
    for k in bpy.data.materials:
        if k.name in KEEP: [k.node_tree.nodes.remove(n) for n in list(k.node_tree.nodes) if n.type == 'TEX_IMAGE']
    for k, v in g.pt.items(): e = bpy.data.objects.new(k, None); e.location = Vector(v)*S; bpy.context.collection.objects.link(e)
    bpy.ops.export_scene.gltf(filepath=OUT+name+'.glb', export_apply=True, export_yup=True, export_texcoords=True, export_vertex_color='NONE')
    print(name, 'tris', sum(sum(len(p.vertices)-2 for p in o.data.polygons) for o in fin), flush=True)
