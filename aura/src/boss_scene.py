"""Puts the sculpted thunder dragon together in Blender and renders it. Usage: boss_scene.py DIR OUT.png view [width height samples]"""
import sys, math, bpy, numpy as np
from mathutils import Matrix, Vector
sys.path.insert(0, __file__.rsplit('/', 1)[0]); from boss_sculpt import curve, SPINE, RAD, FINGERS, claw, EYE, unit, TIPS, W0, W1, W2
D, OUT, VIEW = sys.argv[1:4]; W, H, S = (int(x) for x in (sys.argv[4:7] or (960, 720, 40)))
bpy.ops.wm.read_factory_settings(use_empty=True); import addon_utils; addon_utils.enable('cycles', default_set=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; cy = sc.cycles; cy.device = 'CPU'; cy.samples = S; cy.use_denoising = True; cy.max_bounces = 5
sc.render.resolution_x, sc.render.resolution_y = W, H; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Medium High Contrast'; sc.render.filepath = OUT
lin = lambda c: np.where(np.asarray(c) <= .04045, np.asarray(c)/12.92, ((np.asarray(c)+.055)/1.055)**2.4)

def mat(name, color=None, rough=.45, glow=None, power=0., attr=False, trans=0.):
    m = bpy.data.materials.new(name); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; L = m.node_tree.links; N = m.node_tree.nodes
    if attr:
        a = N.new('ShaderNodeVertexColor'); a.layer_name = 'Col'; L.new(a.outputs['Color'], b.inputs['Base Color']); r = N.new('ShaderNodeAttribute'); r.attribute_name = 'rough'; L.new(r.outputs['Fac'], b.inputs['Roughness'])
        g = N.new('ShaderNodeAttribute'); g.attribute_name = 'glow'; k = N.new('ShaderNodeMath'); k.operation = 'MULTIPLY'; k.inputs[1].default_value = 3.2; L.new(g.outputs['Fac'], k.inputs[0]); L.new(k.outputs[0], b.inputs['Emission Strength']); b.inputs['Emission Color'].default_value = (.10, .42, 1., 1)
    else: b.inputs['Base Color'].default_value = (*lin(color), 1); b.inputs['Roughness'].default_value = rough
    if glow is not None: b.inputs['Emission Color'].default_value = (*lin(glow), 1); b.inputs['Emission Strength'].default_value = power
    if trans: b.inputs['Transmission Weight'].default_value = trans
    return m
def obj(name, v, f, m, c=None, rough=None, flat=False, glow=None):
    me = bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set('co', np.asarray(v, np.float32).ravel()); me.loops.add(len(f)*3); me.loops.foreach_set('vertex_index', np.asarray(f, np.int32).ravel())
    me.polygons.add(len(f)); me.polygons.foreach_set('loop_start', np.arange(len(f), dtype=np.int32)*3); me.update(calc_edges=True); me.validate()
    if c is not None: a = me.color_attributes.new('Col', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.hstack([lin(c), np.ones((len(v), 1))]).astype(np.float32).ravel())
    if rough is not None: me.attributes.new('rough', 'FLOAT', 'POINT').data.foreach_set('value', rough.astype(np.float32))
    if glow is not None: me.attributes.new('glow', 'FLOAT', 'POINT').data.foreach_set('value', glow.astype(np.float32))
    if not flat: me.shade_smooth()
    o = bpy.data.objects.new(name, me); me.materials.append(m); sc.collection.objects.link(o); return o
def load(name, m): z = np.load(f'{D}/{name}.npz'); return obj(name, z['v'], z['f'], m, z['c'], z['rough'], glow=z['glow'] if 'glow' in z else None)

HEAD = Matrix.Translation((0, 3.4, 21.6)) @ Matrix.Rotation(math.radians(-16), 4, 'Z') @ Matrix.Scale(1.22, 4) @ Matrix.Rotation(math.radians(-14), 4, 'X'); JAW = HEAD @ Matrix.Translation((0, -.3, -.3)) @ Matrix.Rotation(math.radians(-27), 4, 'X') @ Matrix.Translation((0, .3, .3))
skin = mat('Skin', attr=True); CY, VI = (.25, .72, 1.), (.55, .30, 1.)
for n in ('body', 'wingbone', 'wingskin'): load(n, skin)
load('head', skin).matrix_world = HEAD; load('jaw', skin).matrix_world = JAW

def spike(pts, r, seg=9, n=9, sq=(1, 1)):
    """curved cone through 3 points"""
    C, _ = curve(pts, n); T = unit(np.gradient(C, axis=0)); s = unit(np.cross(T, [.13, .31, .94])); u = np.cross(s, T); t = np.linspace(0, 1, n); R = r*(1-t**1.35); a = np.linspace(0, 2*np.pi, seg, endpoint=False)
    v = (C[:, None]+(s[:, None]*np.cos(a)[None, :, None]*sq[0]+u[:, None]*np.sin(a)[None, :, None]*sq[1])*R[:, None, None]).reshape(-1, 3); i = np.arange((n-1)*seg); j = i//seg*seg+(i+1) % seg
    return v, np.vstack([np.stack([i, i+seg, j], 1), np.stack([j, i+seg, j+seg], 1)])
def group(name, items, m, **k):
    V, F, o = [], [], 0
    for v, f in items: V.append(v); F.append(f+o); o += len(v)
    return obj(name, np.vstack(V), np.vstack(F), m, **k)
bone = mat('Bone', (.86, .80, .68), .32); black = mat('Claw', (.09, .08, .12), .22)
lip = lambda y: -.16-.12*np.sin(y*1.35+.4)
top, low = [], []
for s in (-1, 1):
    for y, L in ((6.15, .62), (5.65, 1.20), (5.05, .60), (4.5, .85), (3.95, .52), (3.4, .78), (2.85, .48), (2.3, .66), (1.75, .42), (1.25, .5)):
        x = s*np.interp(y, [1, 1.8, 3.6, 5.2, 6.2], [1.28, 1.15, .84, .74, .40]); z = lip(y)+.14; top.append(spike([(x, y, z), (x*1.05, y+.04, z-L*.55), (x*1.02, y-.10*L-.05, z-L)], .10+.10*L))
    for y, L in ((5.75, .75), (5.3, .45), (4.8, .9), (4.2, .5), (3.65, .66), (3.1, .42), (2.5, .56), (1.95, .38), (1.4, .42)):
        x = s*np.interp(y, [1, 1.8, 3.4, 5.0, 5.9], [1.1, 1.0, .78, .58, .30]); z = lip(y)-.18; low.append(spike([(x, y, z), (x*1.05, y+.04, z+L*.55), (x*1.0, y-.1*L-.05, z+L)], .10+.09*L))
group('TeethTop', top, bone).matrix_world = HEAD; group('TeethLow', low, bone).matrix_world = JAW
group('Claws', [spike([p*[s, 1, 1] for p in np.array(claw(f))], .46, 10, 10) for f in FINGERS for s in (-1, 1)], black)
# glow: crystals along the back, eyes, throat, veins
glow = mat('Glow', (.1, .3, .6), .25, CY, 5.); hot = mat('Hot', (.4, .7, 1), .3, (.62, .88, 1.), 14.); C, t = curve(SPINE, 400); T = unit(np.gradient(C, axis=0)); R = np.interp(t, np.arange(len(RAD)), RAD); cr = []
s0 = np.cumsum(np.r_[0, np.linalg.norm(np.diff(C, axis=0), axis=1)])
for k, d in enumerate(np.arange(8.0, s0[-1]-1.2, 1.55)):
    i = np.searchsorted(s0, d); b = np.cross([1, 0, 0], T[i]); b = -b if (b@np.array([0, -1, .15]) < 0) else b; L = np.interp(d, [8, 14, 22, s0[-1]], [2.2, 3.4, 2.4, 1.2])*(1 if k % 2 else .72)
    p = C[i]+b*R[i]*.86; cr.append(spike([p, p+b*L*.55-T[i]*L*.18, p+b*L-T[i]*L*.62], .20*L+.1, 6, 7, (.62, 1.15)))
    for s in (-1, 1): q = C[i]+unit(b+np.array([s*.55, 0, 0]))*R[i]*.86; e = unit(b+np.array([s*.8, 0, 0])); cr.append(spike([q, q+e*L*.25-T[i]*L*.1, q+e*L*.42-T[i]*L*.32], .10*L+.05, 5, 5))
crystals = group('Crystals', cr, glow, flat=True)
def sphere(c, r, m, sq=(1, 1, 1)):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=14); o = bpy.context.object; o.data.materials.append(m); o.data.shade_smooth(); return o, Matrix.Translation(c) @ Matrix.Diagonal((r*sq[0], r*sq[1], r*sq[2], 1))
iris = mat('Iris', (.2, .6, 1), .2, (.30, .78, 1.), 7.); pupil = mat('Pupil', (.0, .0, .02), .1)
for s in (-1, 1):
    o, m = sphere((s*(EYE[0]-.06), EYE[1], EYE[2]-.02), .40, iris, (.72, 1.1, .74)); o.matrix_world = HEAD @ m
    o, m = sphere((s*(EYE[0]+.10), EYE[1]+.05, EYE[2]-.01), .30, pupil, (.62, .20, .92)); o.matrix_world = HEAD @ m
o, m = sphere((0, -.75, -.85), .55, hot, (1.2, 1, .8)); o.matrix_world = HEAD @ m
# cave
rock = mat('Rock', (.16, .16, .22), .9); r = np.random.default_rng(3)
def stone(at, size, seed):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3); o = bpy.context.object; g = np.random.default_rng(seed); v = np.array([x.co for x in o.data.vertices]); pl = unit(g.normal(size=(16, 3))); lim = g.uniform(.62, .95, 16)
    for p, l in zip(pl, lim): d = v@p-l; v = v-np.maximum(d, 0)[:, None]*p
    o.data.vertices.foreach_set('co', v.astype(np.float32).ravel()); o.scale = size; o.rotation_euler = g.uniform(0, 6, 3); o.location = at; o.data.materials.append(rock)
for i in range(26): a = i/26*2*np.pi+r.uniform(-.1, .1); k = r.uniform(1.4, 2.4); stone((math.cos(a)*r.uniform(12.4, 13.4)*1.02, math.sin(a)*12.2-.6, r.uniform(-.7, .1)), (k*1.2, k, k*.8), i)
for i in range(34): a = r.uniform(-.5, np.pi+.5); d = r.uniform(38, 62); k = r.uniform(2.2, 4.6); obj('Spire', *(lambda q: (q[0], q[1]))(spike([(math.cos(a)*d, -math.sin(a)*d, -1), (math.cos(a)*d+r.uniform(-1, 1), -math.sin(a)*d, k*2.6), (math.cos(a)*d+r.uniform(-2, 2), -math.sin(a)*d, k*r.uniform(4, 7))], k, 7, 6)), rock, flat=True)
def bolt(a, b, seed, w=.075, forks=2):
    g = np.random.default_rng(seed); n = 24; p = np.linspace(a, b, n); L = np.linalg.norm(np.subtract(b, a)); p[1:-1] += g.normal(size=(n-2, 3))*L*.018; out = []
    for q, z in zip(p, p[1:]): out.append(spike([q, (q+z)/2, z+(z-q)*.25], w*1.5, 5, 3))
    for _ in range(forks): i = g.integers(4, 18); out += bolt(p[i], p[i]+(p[-1]-p[i])*.45+g.normal(size=3)*L*.12, int(g.integers(1e6)), w*.6, 0)
    return out
arcs = []
for s, q in ((1, 5), (-1, 9)):
    M = np.array([s, 1, 1]); arcs += bolt(np.array(TIPS[1][2])*M, np.array([25*s, 4, 0.]), q) + bolt(np.array(TIPS[3][2])*M, np.array([17*s, 2, 0.]), q+1, .09) + bolt(W2*M+[0, 1.8, 3], np.array([9*s, -4, 31.]), q+2, .09)
group('Bolts', arcs, mat('Bolt', (.3, .6, 1), .3, (.42, .74, 1.), 5.), flat=True)
for s in (-1, 1): bl = bpy.data.lights.new('b', 'POINT'); bl.energy = 2600; bl.color = (.35, .7, 1); bl.shadow_soft_size = 1; bo = bpy.data.objects.new('b', bl); bo.location = (23*s, 4, 4); sc.collection.objects.link(bo)
bpy.ops.mesh.primitive_circle_add(vertices=64, radius=11.6, fill_type='NGON', location=(0, -.6, -5)); bpy.context.object.data.materials.append(mat('Abyss', (.02, .05, .12), .9, (.12, .42, 1.), 1.6))
a = np.linspace(0, 2*np.pi, 97); ring = np.vstack([np.stack([np.cos(a)*q, np.sin(a)*q-.6, np.zeros(97)], 1) for q in (12, 90)]); i = np.arange(96); obj('Floor', ring, np.vstack([np.stack([i, i+97, i+1], 1), np.stack([i+1, i+97, i+98], 1)]), rock)
def light(kind, at, to, power, color, size): l = bpy.data.lights.new(kind, 'AREA'); l.energy = power; l.color = color; l.size = size; o = bpy.data.objects.new(kind, l); o.location = at; o.rotation_euler = (Vector(to)-Vector(at)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o)
light('face', (-10, 34, 24), (0, 6, 21), 5000, (.9, .92, 1.), 6); light('key', (-22, 34, 40), (0, 0, 14), 36000, (.92, .90, 1.), 12); light('rimL', (-30, -26, 34), (0, 0, 16), 42000, (.62, .34, 1.), 10); light('rimR', (32, -22, 26), (0, 0, 16), 30000, (.25, .62, 1.), 10); light('fill', (26, 40, 8), (0, 0, 10), 6000, (.6, .7, 1.), 20)
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.010, .012, .034, 1); w.node_tree.nodes['Background'].inputs[1].default_value = 1.
VIEWS = {'hero': ((-15, 52, 6), (0, 0, 14.6), 34), 'face': ((-9, 19, 21.5), (0, 5.4, 20.2), 42), 'side': ((-46, 8, 14), (0, 0, 13), 35), 'player': ((3, 36, 4.5), (0, 0, 14), 24)}
def shoot(view, out):
    at, to, lens = VIEWS[view]; c = bpy.data.cameras.new('c'); c.lens = lens; o = bpy.data.objects.new('c', c); o.location = at; o.rotation_euler = (Vector(to)-Vector(at)).to_track_quat('-Z', 'Y').to_euler(); sc.collection.objects.link(o); sc.camera = o; sc.render.filepath = out
    bpy.ops.render.render(write_still=True)
if __name__ == '__main__': shoot(VIEW, OUT)
