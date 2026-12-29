import bpy, sys, math, mathutils
# usage: view.py out.png W H dist height targetz file[:tex] ...
out, W, H, dist, cz, tz, yaw = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), *map(float, sys.argv[4:8]); fs = sys.argv[8:]
bpy.ops.wm.read_factory_settings(use_empty=True)
s = bpy.context.scene; sp = 0.9 if len(fs) > 1 else 0
import os
SP = float(os.environ.get('SP', sp))
for i, f in enumerate(fs):
    p, _, t = f.partition(':'); before = set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=p)
    new = [o for o in bpy.data.objects if o not in before]
    r = [o for o in new if o.parent is None]
    for o in r: o.location.x += (i-(len(fs)-1)/2)*SP
    if t:
        for o in new:
            if o.type == 'MESH':
                m = bpy.data.materials.new('m'); nt = m.node_tree; b = nt.nodes.get('Principled BSDF'); im = nt.nodes.new('ShaderNodeTexImage'); im.image = bpy.data.images.load(t)
                nt.links.new(im.outputs[0], b.inputs['Base Color']); nt.links.new(im.outputs[1], b.inputs['Alpha']); b.inputs['Roughness'].default_value = .7
                o.data.materials.clear(); o.data.materials.append(m)
w = bpy.data.worlds.new('w'); s.world = w; w.node_tree.nodes['Background'].inputs[0].default_value = (.6, .7, .85, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .7
l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = 3; l.data.angle = .05; l.rotation_euler = (.8, .2, .6); s.collection.objects.link(l)
c = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera = c; c.data.lens = 50; c.data.clip_start = .01
a = math.radians(yaw); c.location = (dist*math.sin(a), -dist*math.cos(a), cz)
c.rotation_euler = (mathutils.Vector((0, 0, tz))-c.location).to_track_quat('-Z', 'Y').to_euler()
s.render.engine = 'CYCLES'; s.cycles.samples = 12; s.cycles.use_denoising = False; s.render.resolution_x = W; s.render.resolution_y = H; s.render.filepath = out; s.view_settings.view_transform = 'Standard'
bpy.ops.render.render(write_still=True)
