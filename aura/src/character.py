"""Render a blocky character in Blender: ambient pass and blue aura-light pass. Usage: character.py OUT_DIR"""
import sys, bpy, math
from mathutils import Vector
out = sys.argv[-1]
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'
sc.cycles.samples = 48; sc.cycles.use_denoising = False
sc.render.resolution_x = sc.render.resolution_y = 1080
sc.view_settings.view_transform = 'Standard'
def mat(n, c, r=.55):
    m = bpy.data.materials.new(n); m.use_nodes = True
    b = next(k for k in m.node_tree.nodes if k.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*c, 1); b.inputs['Roughness'].default_value = r; return m
skin, shirt, pants, black, floor = mat('s',(.55,.5,.47)), mat('t',(.10,.11,.15)), mat('p',(.05,.055,.08)), mat('b',(.01,.01,.01)), mat('f',(.10,.11,.13),.85)
body = []
def box(loc, dim, m, bev=.06, rot=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=loc, rotation=rot); o = bpy.context.object
    o.scale = dim; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = o.modifiers.new('b','BEVEL'); b.width = bev; b.segments = 4; o.data.materials.append(m); body.append(o)
box((0,0,3),(2,1,2),shirt); box((0,0,4.62),(1.2,1.15,1.15),skin,.28)
for s in (-1,1):
    box((s*.51,0,1),(.98,1,2),pants); box((s*1.62,0,2.98),(.96,1,2),skin,.06,(0,-s*.13,0))
    box((s*.22,-.58,4.72),(.12,.03,.24),black,.01)
box((0,-.58,4.38),(.4,.03,.06),black,.01)
bpy.ops.mesh.primitive_plane_add(size=80); fl = bpy.context.object; fl.data.materials.append(floor)
cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
cam.location = (0,-15,4.2); cam.data.lens = 50
cam.rotation_euler = (Vector((0,0,3.3))-cam.location).to_track_quat('-Z','Y').to_euler()
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True
bg = next(k for k in w.node_tree.nodes if k.type == 'BACKGROUND')
def light(loc, e, c, size=.5):
    d = bpy.data.lights.new('l','POINT'); d.energy = e; d.color = c; d.shadow_soft_size = size
    o = bpy.data.objects.new('l', d); o.location = loc; sc.collection.objects.link(o); return o
def render(n): sc.render.filepath = f"{out}/{n}.png"; bpy.ops.render.render(write_still=True)
bg.inputs[0].default_value = (.35,.42,.6,1); bg.inputs[1].default_value = .06
k = light((-5,-8,9), 350, (.7,.8,1), 2); render('ambient')
bg.inputs[1].default_value = 0; bpy.data.objects.remove(k)
B = (.12,.42,1)
for l,e in (((-2.8,.8,2),260),((2.8,.8,2),260),((0,2,4.8),300),((0,-2.4,.5),110),((-1.8,-2,4),50),((1.8,-2,4),50)): light(l,e,B)
render('lit')
# matte
fl.hide_render = True; sc.render.film_transparent = True; sc.cycles.samples = 16; render('matte')
