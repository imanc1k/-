"""Stylised fire-dragon head. Forward = +Y, up = +Z. Usage: dragon.py OUT.glb [RENDER_DIR]"""
import bpy, bmesh, sys, math, random
from mathutils import Vector, Matrix
args = sys.argv[1:]; random.seed(4)
bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
COL = {'Upper': (1, .62, .06), 'Lower': (1, .62, .06), 'Mane': (1, .27, .015), 'ManeOuter': (.75, .06, .01), 'TeethUpper': (1, .95, .75), 'TeethLower': (1, .95, .75), 'Eyes': (1, 1, .85), 'Brow': (.35, .02, .005), 'Mouth': (1, .9, .45)}
bms = {k: bmesh.new() for k in COL}
def skin(bm, rings, tip0=None, tip1=None):
    R = [[bm.verts.new(p) for p in r] for r in rings]; n = len(R[0])
    for a, b in zip(R, R[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i+1) % n], b[(i+1) % n], b[i]))
    for r, t in ((R[0], tip0), (R[-1], tip1)):
        if t is None: bm.faces.new(r)
        else:
            v = bm.verts.new(t)
            for i in range(n): bm.faces.new((r[i], r[(i+1) % n], v))
def loft(name, S, prof):
    """S: (y, z base, half width, height); prof: (x, z) outline in unit coordinates"""
    skin(bms[name], [[Vector((px*w, y, z+pz*h)) for px, pz in prof] for y, z, w, h in S])
def spike(name, p, d, L, r, bend=(0, 0, 0), flat=1.0, seg=5, n=5):
    p, d, bend = Vector(p), Vector(d).normalized(), Vector(bend); side = d.cross(Vector((0, 0, 1))); side = side.normalized() if side.length > .01 else Vector((1, 0, 0)); rings = []
    for i in range(seg):
        t = i/seg; c = p+d*L*t+bend*L*t*t; tan = (d+bend*2*t).normalized(); u = (side-tan*side.dot(tan)).normalized(); v = tan.cross(u); q = r*(1-t)**.8*(1+.35*math.sin(t*3.1))
        rings.append([c+u*math.cos(2*math.pi*k/n)*q*flat+v*math.sin(2*math.pi*k/n)*q for k in range(n)])
    skin(bms[name], rings, None, p+d*L+bend*L)
both = lambda f: [f(s) for s in (-1, 1)]
top = [(-1, 0), (-.98, .42), (-.62, .80), (-.22, 1.0), (.22, 1.0), (.62, .80), (.98, .42), (1, 0), (.45, -.06), (-.45, -.06)]
loft('Upper', [(-1.0, .02, .50, .62), (-.60, .02, .64, .80), (-.22, .0, .66, .82), (.08, .0, .54, .60), (.42, .02, .42, .42), (.80, .03, .37, .36), (1.10, .03, .36, .42), (1.30, .06, .26, .36), (1.38, .12, .14, .22)], top)
low = [(-1, 0), (-.9, -.55), (-.45, -1), (.45, -1), (.9, -.55), (1, 0), (.5, .05), (-.5, .05)]
loft('Lower', [(-.75, -.06, .46, .34), (-.30, -.08, .50, .34), (.15, -.10, .40, .24), (.60, -.10, .32, .19), (.95, -.08, .28, .20), (1.15, -.03, .16, .16)], low)
loft('Mouth', [(-.85, -.10, .38, .18), (-.35, -.09, .42, .18), (.05, -.06, .30, .10)], [(-1, 0), (-.7, .7), (.7, .7), (1, 0), (.7, -.7), (-.7, -.7)])
for s in (-1, 1):
    # nostril horns, brow ridges, eyes
    spike('Upper', (s*.20, 1.18, .40), (s*.25, -.15, 1), .34, .11, (0, -.35, 0))
    spike('Brow', (s*.40, .22, .50), (s*.35, -1, .22), .80, .13, (s*.1, 0, .25), .7)
    spike('Eyes', (s*.505, .10, .40), (s*.16, -1, .18), .34, .085, (0, 0, .1), .55)
    # main horns, cheek and jaw flames
    spike('Mane', (s*.34, -.35, .66), (s*.38, -1, .55), 1.55, .20, (s*.10, -.1, .45))
    spike('Mane', (s*.56, -.35, .36), (s*.75, -1, .20), 1.15, .20, (-s*.1, -.3, .25))
    spike('Mane', (s*.56, -.42, .08), (s*.70, -1, -.15), .95, .18, (-s*.2, -.3, .15))
    spike('Lower', (s*.38, -.45, -.20), (s*.60, -1, -.35), .80, .15, (-s*.2, -.2, .3))
    spike('Lower', (s*.14, .92, -.22), (s*.1, .1, -1), .30, .08, (0, .5, 0))
    spike('Upper', (s*.42, .30, .30), (s*.6, -1, .5), .42, .09)
    for i in range(4):
        z = .60-.24*i; spike('ManeOuter', (s*(.30+.09*i), -.72, z), (s*(.40+.16*i), -1, .45-.28*i), 1.5-.14*i, .21, (-s*.25, -.2, .35))
    for i, (y, L) in enumerate(((1.16, .30), (.98, .20), (.80, .24), (.62, .17), (.44, .21), (.27, .15))):
        w = .33 if y > .4 else .38; spike('TeethUpper', (s*(w-(.10 if y > 1.1 else 0)), y, .05), (0, .12, -1), L, .055, (0, -.15, 0), 1, 3, 4)
        if y < 1.1: spike('TeethLower', (s*(w-.05-(.05 if y > .9 else 0)), y-.09, -.10), (0, .1, 1), L*.85, .05, (0, -.12, 0), 1, 3, 4)
for i, y in enumerate((.02, -.25, -.52, -.80)): spike('Mane' if i % 2 else 'ManeOuter', (0, y, .76-.05*i), (0, -1, .95-.12*i), .85+.12*i, .16, (0, -.3, .2), .6)
for k in range(9):
    a = 2*math.pi*k/9; spike('ManeOuter' if k % 2 else 'Mane', (math.cos(a)*.34, -.85, .25+math.sin(a)*.34), (math.cos(a)*.28, -1, math.sin(a)*.28), random.uniform(1.0, 1.7), .20, (-math.cos(a)*.35, 0, -math.sin(a)*.35))
objs = {}
for k, bm in bms.items():
    bmesh.ops.triangulate(bm, faces=bm.faces); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(k); bm.to_mesh(me); o = bpy.data.objects.new(k, me); sc.collection.objects.link(o); objs[k] = o
    m = bpy.data.materials.new(k); m.use_nodes = True; b = next(n for n in m.node_tree.nodes if n.type == 'BSDF_PRINCIPLED')
    b.inputs['Base Color'].default_value = (*COL[k], 1); m.diffuse_color = (*COL[k], 1); me.materials.append(m); print(k, len(me.polygons))
bpy.ops.export_scene.gltf(filepath=args[0], export_format='GLB', export_yup=True)
if len(args) > 1:
    for k, o in objs.items():
        b = next(n for n in o.data.materials[0].node_tree.nodes if n.type == 'BSDF_PRINCIPLED'); b.inputs['Emission Color'].default_value = (*COL[k], 1); b.inputs['Emission Strength'].default_value = .55
    jaw = Matrix.Translation((0, -.45, -.02)) @ Matrix.Rotation(math.radians(-26), 4, 'X') @ Matrix.Translation((0, .45, .02))
    for k in ('Lower', 'TeethLower'): objs[k].matrix_world = jaw
    sc.render.engine = 'CYCLES'; sc.cycles.samples = 24; sc.render.resolution_x = 640; sc.render.resolution_y = 520; sc.view_settings.view_transform = 'Standard'
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; bg = next(n for n in w.node_tree.nodes if n.type == 'BACKGROUND'); bg.inputs[0].default_value = (.015, .015, .02, 1)
    d = bpy.data.lights.new('s', 'SUN'); d.energy = 2.2; so = bpy.data.objects.new('s', d); so.rotation_euler = (.6, .5, .3); sc.collection.objects.link(so)
    cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); sc.collection.objects.link(cam); sc.camera = cam
    for i, p in enumerate(((6, 3.2, 1.6), (6.5, -1, 1.2), (1.4, 6.5, 1.5))):
        cam.location = p; cam.rotation_euler = (Vector((0, -.35, .2))-Vector(p)).to_track_quat('-Z', 'Y').to_euler(); sc.render.filepath = f"{args[1]}/d{i}.png"; bpy.ops.render.render(write_still=True)
