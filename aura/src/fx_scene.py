"""Night arena, glowing materials and helpers for the pictures of the abilities (atom_cube.py, circles.py)."""
import sys, math, bpy, numpy as np
from mathutils import Matrix, Vector, Euler
OUT, STAGE = sys.argv[1:3]; W, H, S = (int(x) for x in (sys.argv[3:6] or (960, 540, 48))) # output, what to draw, size, samples
TEX = __file__.rsplit('/', 2)[0]+'/textures/'
bpy.ops.wm.read_factory_settings(use_empty=True); import addon_utils; addon_utils.enable('cycles', default_set=True)
sc = bpy.context.scene; sc.render.engine = 'CYCLES'; cy = sc.cycles; cy.device = 'CPU'; cy.samples = S; cy.use_denoising = True; cy.use_adaptive_sampling = True; cy.adaptive_threshold = .04
cy.max_bounces, cy.transmission_bounces, cy.transparent_max_bounces, cy.volume_bounces, cy.diffuse_bounces, cy.glossy_bounces = 8, 7, 24, 0, 1, 3; cy.caustics_reflective = cy.caustics_refractive = False
sc.render.resolution_x, sc.render.resolution_y = W, H; sc.view_settings.view_transform = 'AgX'; sc.view_settings.look = 'AgX - Punchy'; sc.render.filepath = OUT
lin = lambda c: tuple(x/12.92 if x <= .04045 else ((x+.055)/1.055)**2.4 for x in (v/255 for v in c))
PALE, MAIN, DEEP = (245, 215, 255), (215, 85, 255), (105, 30, 235); rng = np.random.default_rng(5)

class Nodes:
    """short way to write node trees: n('ShaderNodeMath', operation='ADD', _0=a, _1=2.)"""
    def __init__(s, tree): s.t = tree; tree.nodes.clear()
    def __call__(s, kind, _out=0, **k):
        n = s.t.nodes.new(kind)
        for a, v in k.items():
            if a[0] != '_': setattr(n, a, v); continue
            i = n.inputs[int(a[1:]) if a[1:].isdigit() else a[1:].replace('_', ' ')]
            if isinstance(v, bpy.types.NodeSocket): s.t.links.new(v, i)
            else: i.default_value = v
        n.outputs[_out]; return n.outputs[_out]
    def m(s, op, a, b=0., c=0.): return s('ShaderNodeMath', operation=op, _0=a, _1=b, _2=c)
    def ramp(s, x, *stops):
        n = s.t.nodes.new('ShaderNodeValToRGB'); s.t.links.new(x, n.inputs[0]); e = n.color_ramp.elements
        while len(e) < len(stops): e.new(.5)
        for q, (p, c) in zip(e, stops): q.position = p; q.color = (*c, 1) if len(c) == 3 else c
        return n.outputs[0]
def material(name):
    m = bpy.data.materials.new(name); m.use_nodes = True; return m, Nodes(m.node_tree)
def glow(name, color, power, alpha=1.):
    m, n = material(name); e = n('ShaderNodeEmission', _Color=(*lin(color), 1), _Strength=power)
    return finish(m, e if alpha == 1 else n('ShaderNodeMixShader', _0=alpha, _1=n('ShaderNodeBsdfTransparent'), _2=e))
def surface(name, color, rough=.5, metal=0.):
    m, n = material(name); return finish(m, n('ShaderNodeBsdfPrincipled', _Base_Color=(*lin(color), 1), _Roughness=rough, _Metallic=metal))
def finish(m, surf=None, vol=None):
    o = m.node_tree.nodes.new('ShaderNodeOutputMaterial')
    if surf: m.node_tree.links.new(surf, o.inputs[0])
    if vol: m.node_tree.links.new(vol, o.inputs[1])
    return m
def box(at, size, mat, rot=None, bevel=0., seg=3):
    bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.data.materials.append(mat); o.scale = size; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel: b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = seg
    o.matrix_world = Matrix.Translation(at) @ (rot.to_4x4() if rot is not None else Matrix()); return o
def ball(at, r, mat, seg=32):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg//2, radius=r, location=at); o = bpy.context.object; o.data.shade_smooth(); o.data.materials.append(mat); return o
def light(at, power, color, size=2.):
    l = bpy.data.lights.new('l', 'POINT'); l.energy = power; l.color = lin(color); l.shadow_soft_size = size; o = bpy.data.objects.new('l', l); o.location = at; o.visible_camera = o.visible_transmission = o.visible_glossy = False; sc.collection.objects.link(o); return o
def tube(points, r, mat, taper=True):
    c = bpy.data.curves.new('t', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 2; s = c.splines.new('POLY'); s.points.add(len(points)-1)
    for i, (p, q) in enumerate(zip(s.points, points)): p.co = (*q, 1); p.radius = i/(len(points)-1) if taper else 1
    o = bpy.data.objects.new('t', c); c.materials.append(mat); sc.collection.objects.link(o); return o

# glass with a thin film: rainbow colours in the reflections, like the pictures the player sent
def glass(film=480., tint=(255, 255, 255), ior=1.22):
    m, n = material('Glass'); b = n('ShaderNodeBsdfPrincipled', _Base_Color=(*lin(tint), 1), _Roughness=.02, _IOR=ior, _Transmission_Weight=1., _Thin_Film_Thickness=film, _Thin_Film_IOR=1.7)
    t = n('ShaderNodeBsdfTransparent', _Color=(.93, .93, 1, 1)); lp = m.node_tree.nodes.new('ShaderNodeLightPath'); x = n('ShaderNodeMixShader', _0=lp.outputs['Is Shadow Ray'], _1=b, _2=t); return finish(m, x)
def nebula(size, power, swirl=0.):
    """a galaxy that fills a cube: glowing clouds in violet, blue and pink"""
    m, n = material('Nebula'); p = n('ShaderNodeTexCoord', _out=3); k = 1/size
    q = n('ShaderNodeVectorMath', operation='SCALE', _0=p, _Scale=k*2)
    if swirl: q = n('ShaderNodeVectorRotate', rotation_type='Z_AXIS', _Vector=q, _Angle=n.m('MULTIPLY', n('ShaderNodeVectorMath', operation='LENGTH', _out=1, _0=q), swirl))
    w = n('ShaderNodeTexNoise', _out=1, _Vector=q, _Scale=1.3, _Detail=3.); w = n('ShaderNodeVectorMath', operation='SCALE', _0=w, _Scale=.9); q2 = n('ShaderNodeVectorMath', operation='ADD', _0=q, _1=w)
    a = n('ShaderNodeTexNoise', _Vector=q2, _Scale=1.9, _Detail=6., _Roughness=.62); b = n('ShaderNodeTexNoise', _Vector=q2, _Scale=1.1, _Detail=2.)
    r = n('ShaderNodeVectorMath', operation='LENGTH', _out=1, _0=q); d = n.m('POWER', n('ShaderNodeMapRange', _Value=a, _1=.46, _2=.8), 1.6); core = n.m('POWER', 2.718, n.m('MULTIPLY', n.m('MULTIPLY', r, r), -9.))
    col = n.ramp(b, (.34, lin((20, 40, 220))), (.46, lin((85, 20, 235))), (.55, lin((190, 35, 240))), (.66, lin((255, 110, 215))))
    e = n.m('ADD', n.m('MULTIPLY', d, power), n.m('MULTIPLY', core, power*1.3)); return finish(m, vol=n('ShaderNodeEmission', _Color=col, _Strength=e))

def floor(circle, bright, size=53., turn=.3):
    m, n = material('Floor'); p = n('ShaderNodeTexCoord', _out=3); v = n('ShaderNodeTexVoronoi', _Vector=p, _Scale=.22, feature='DISTANCE_TO_EDGE'); e = n('ShaderNodeMapRange', _Value=v, _1=0., _2=.05); no = n('ShaderNodeTexNoise', _Vector=p, _Scale=.7, _Detail=6.)
    c = n.ramp(n.m('MULTIPLY', e, no), (0., lin((22, 20, 30))), (.7, lin((78, 74, 92)))); bump = n('ShaderNodeBump', _Strength=.35, _Height=n.m('MULTIPLY', e, no)); b = n('ShaderNodeBsdfPrincipled', _Base_Color=c, _Roughness=.42, _Normal=bump)
    bpy.ops.mesh.primitive_plane_add(size=400); bpy.context.object.data.materials.append(finish(m, b))
    if circle: sigil((0, 0, .06), size, bright, turn)
def sigil(at, size, bright, turn=0., rot=None, picture='ult_circle_atom.png', tint=(1, 1, 1)):
    m, n = material('Sigil'); im = bpy.data.images.load(TEX+picture, check_existing=True); t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = im
    c = n('ShaderNodeVectorMath', operation='MULTIPLY', _0=t.outputs[0], _1=tint); e = n('ShaderNodeEmission', _Color=c, _Strength=bright); x = n('ShaderNodeMixShader', _0=t.outputs[1], _1=n('ShaderNodeBsdfTransparent'), _2=e); finish(m, x)
    bpy.ops.mesh.primitive_plane_add(size=size); o = bpy.context.object; o.data.materials.append(m); o.matrix_world = Matrix.Translation(at) @ (rot.to_matrix().to_4x4() if rot else Matrix()) @ Matrix.Rotation(turn, 4, 'Z'); o.visible_shadow = False; return o
def hero(at, turn=0., up=True, color=MAIN):
    skin, shirt, dark = surface('Skin', (232, 190, 160), .6), surface('Shirt', (72, 30, 120), .55), surface('Dark', (26, 24, 40), .5); eye = glow('Eye', color, 6.)
    base = Matrix.Translation(at) @ Matrix.Rotation(turn, 4, 'Z')
    def part(p, s, m, r=None, b=.12): o = box((0, 0, 0), s, m, bevel=b); o.matrix_world = base @ Matrix.Translation(p) @ (r.to_matrix().to_4x4() if r else Matrix()); return o
    part((0, 0, 3), (2, 1, 2), shirt); part((0, 0, 4.62), (1.2, 1.1, 1.2), skin, b=.3); part((0, .02, 4.98), (1.36, 1.28, .72), dark, b=.25); part((-.52, 0, 1), (.94, .96, 2), dark); part((.52, .1, 1), (.94, .96, 2), dark)
    for s in (-1, 1): part((s*1.62, .1, 4.75) if up else (s*1.5, 0, 3), (.92, .92, 2), skin, Euler((-.12, s*.2, 0)) if up else None)
def rays(at, count, length, width, power, color=(222, 105, 255), near=0.):
    """long glowing blades from the light; brightness falls off outwards"""
    m, n = material('Ray'); u = n('ShaderNodeTexCoord', _out=2); s = m.node_tree.nodes.new('ShaderNodeSeparateXYZ'); m.node_tree.links.new(u, s.inputs[0])
    f = n.m('MULTIPLY', n.m('POWER', n.m('SUBTRACT', 1., s.outputs[1]), 1.7), n.m('SUBTRACT', 1., n.m('POWER', n.m('ABSOLUTE', n.m('SUBTRACT', n.m('MULTIPLY', s.outputs[0], 2.), 1.)), 1.5)))
    finish(m, n('ShaderNodeAddShader', _0=n('ShaderNodeBsdfTransparent'), _1=n('ShaderNodeEmission', _Color=(*lin(color), 1), _Strength=n.m('MULTIPLY', f, power))))
    cam = sc.camera.location
    for i in range(count):
        z = 1-2*(i+.5)/count; a = i*2.39996+.4; d = Vector((math.cos(a)*math.sqrt(1-z*z), math.sin(a)*math.sqrt(1-z*z), z)); L = length*rng.uniform(.6, 1.15); w = width*rng.uniform(.5, 1.3); c = Vector(at); side = d.cross(cam-c).normalized()
        p = [c+d*near-side*w*.1, c+d*near+side*w*.1, c+d*L+side*w, c+d*L-side*w]; me = bpy.data.meshes.new('r'); me.from_pydata(p, [], [(0, 1, 2, 3)]); uv = me.uv_layers.new()
        for l, q in zip(uv.data, ((0, 0), (1, 0), (1, 1), (0, 1))): l.uv = q
        me.materials.append(m); o = bpy.data.objects.new('r', me); sc.collection.objects.link(o); o.visible_shadow = o.visible_glossy = False
def swirl(at, start, end, width, power): # streaks winding round the light
    for k, col in enumerate((PALE, MAIN, (120, 90, 255))):
        m = glow('T%d' % k, col, power)
        for j in range(3):
            a0 = j*2.094+k*.5; tube([at+Euler((.35, .2*k, 0)).to_matrix() @ Vector((math.cos(a0+t*4.6)*(start+(end-start)*t), math.sin(a0+t*4.6)*(start+(end-start)*t), (1-t)*2.*math.sin(k+j))) for t in np.linspace(0, 1, 60)], width, m)
def stars(at, half, rot, count, r=.07):
    m = [glow('S%d' % i, c, 26.) for i, c in enumerate(((255, 255, 255), (190, 200, 255), (255, 170, 245)))]
    for i in range(count): ball(Vector(at)+rot @ Vector(rng.uniform(-half, half, 3)), r*rng.uniform(.6, 1.9), m[i % 3], 8)
def cube(at, size, rot, neb, film=480.):
    g = glass(film); edge = glow('Edge', PALE, 5.); sub = [glow('E%d' % i, c, 2.6) for i, c in enumerate(((90, 230, 255), (255, 90, 220), (255, 200, 110)))]
    box(at, (size,)*3, g, rot, size*.028, 4); o = box(at, (size*.955,)*3, nebula(size, neb, 1.6), rot)
    for ax in range(3):
        for i, (u, v) in enumerate(((-.5, -.5), (.5, -.5), (.5, .5), (-.5, .5))):
            c = [u, v]; c.insert(ax, 0); s = [size*.008]*3; s[ax] = size*.955
            box(Vector(at)+rot @ (Vector(c)*size*1.002), [x*1.35 if x < size*.5 else x for x in s], edge, rot); box(Vector(at)+rot @ (Vector(c)*size*.945), [x*.9 if x < size*.5 else x for x in s], sub[(ax+i) % 3], rot)

cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); sc.collection.objects.link(cam); sc.camera = cam
def look(at, to, lens): cam.location = at; cam.data.lens = lens; cam.rotation_euler = (Vector(to)-Vector(at)).to_track_quat('-Z', 'Y').to_euler(); bpy.context.view_layer.update()
w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; n = Nodes(w.node_tree); g = n('ShaderNodeTexCoord'); z = w.node_tree.nodes.new('ShaderNodeSeparateXYZ'); w.node_tree.links.new(g, z.inputs[0])
sky = n.ramp(z.outputs[2], (0., lin((36, 22, 62))), (.25, lin((16, 14, 38))), (.8, lin((6, 6, 18)))); bg = n('ShaderNodeBackground', _Color=sky, _Strength=.9); o = w.node_tree.nodes.new('ShaderNodeOutputWorld'); w.node_tree.links.new(bg, o.inputs[0])
