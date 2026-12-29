import bpy, sys, math, mathutils
# gv.py out W H yaw pitch name dist cy cz
o, W, H, yaw, pit, nm, d, cy, cz = sys.argv[1:]; W, H, yaw, pit, d, cy, cz = int(W), int(H), *map(float, (yaw, pit, d, cy, cz)); import os; A = os.environ.get('GD', os.path.expanduser('~/city/game/assets/guns/'))
bpy.ops.wm.read_factory_settings(use_empty=True); s = bpy.context.scene; bpy.ops.import_scene.gltf(filepath=A+nm+'.glb')
m = bpy.data.materials.get('gun'); nt = m.node_tree; b = nt.nodes['Principled BSDF']
def im(k, nc): i = nt.nodes.new('ShaderNodeTexImage'); i.image = bpy.data.images.load(A+f'{nm}_{k}.webp'); i.image.colorspace_settings.name = 'Non-Color' if nc else 'sRGB'; return i
c = im('c', 0); nt.links.new(c.outputs[0], b.inputs['Base Color']); q = im('o', 1); sp = nt.nodes.new('ShaderNodeSeparateColor'); nt.links.new(q.outputs[0], sp.inputs[0]); nt.links.new(sp.outputs[1], b.inputs['Roughness']); nt.links.new(sp.outputs[2], b.inputs['Metallic']); n = im('n', 1); nm_ = nt.nodes.new('ShaderNodeNormalMap'); nt.links.new(n.outputs[0], nm_.inputs[1]); nt.links.new(nm_.outputs[0], b.inputs['Normal'])
w = bpy.data.worlds.new('w'); s.world = w; w.node_tree.nodes['Background'].inputs[0].default_value = (.62, .7, .82, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8
for r, e in (((.8, .2, -.9), 4), ((-.9, .3, .5), 1.5)): l = bpy.data.objects.new('l', bpy.data.lights.new('l', 'SUN')); l.data.energy = e; l.data.angle = .1; l.rotation_euler = r; s.collection.objects.link(l)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera = cam; cam.data.lens = 60; cam.data.clip_start = .01; t = mathutils.Vector((0, cy, cz)); a, p = math.radians(yaw), math.radians(pit); cam.location = t+d*mathutils.Vector((-math.cos(a)*math.cos(p), math.sin(a)*math.cos(p), math.sin(p))); cam.rotation_euler = (t-cam.location).to_track_quat('-Z', 'Y').to_euler()
s.render.engine = 'CYCLES'; s.cycles.samples = 16; s.cycles.use_denoising = False; s.render.resolution_x = W; s.render.resolution_y = H; s.render.filepath = o; s.view_settings.view_transform = 'AgX'; bpy.ops.render.render(write_still=True)
