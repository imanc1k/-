"""The magic circles in Blender: how each hero opens his, and what falls out of it. Usage: circles.py OUT.png hero-stage [width height samples]
hero: fire, ice, atom, plain; stage: open, rain"""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0]); from fx_scene import *
KIND, STAGE = STAGE.split('-'); COL = {'fire': ((255, 225, 140), (255, 120, 25), (210, 40, 5)), 'ice': ((215, 245, 255), (95, 190, 255), (35, 110, 235)), 'atom': (PALE, MAIN, DEEP), 'plain': ((255, 243, 210), (255, 195, 85), (240, 135, 30))}[KIND]
PIC = {'fire': 'ult_circle_fire.png', 'ice': 'ult_circle_ice.png', 'atom': 'ult_circle_atom.png', 'plain': 'ult_aim.png'}[KIND]; TINT = lin((255, 205, 110)) if KIND == 'plain' else (1, 1, 1)
look((-10, -46, 7.5), (1.2, 0, 11.6), 27); floor(False, 0); hero((-7.2, -23, 0), -.25); light((-20, -40, 16), 5200, (190, 190, 255), 4.); SIZE = 34; UP = Vector((0, 0, 1)); SKY = Matrix.Translation((0, 2, 19)) @ Matrix.Rotation(math.radians(-14), 4, 'X')
light((0, 2, 16), 9000 if STAGE == 'open' else 14000, COL[1], 5.); P = lambda x, y, z=0.: SKY @ Vector((x, y, z)); rim = lambda a, k=1.: (math.cos(a)*SIZE*.475*k, math.sin(a)*SIZE*.475*k); G = [glow('G%d' % i, c, b) for i, (c, b) in enumerate(zip(COL, (9., 6., 4.)))]

def disc(size, bright, turn=0., lift=0., sweep=None, tilt=None): # the picture; `sweep` shows only what the two arms have passed
    m, n = material('Disc'); t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(TEX+PIC, check_existing=True); a = t.outputs[1]
    if sweep is not None:
        s = m.node_tree.nodes.new('ShaderNodeSeparateXYZ'); m.node_tree.links.new(n('ShaderNodeTexCoord', _out=2), s.inputs[0]); an = n.m('ARCTAN2', n.m('SUBTRACT', s.outputs[1], .5), n.m('SUBTRACT', s.outputs[0], .5)); a = n.m('MULTIPLY', a, n.m('LESS_THAN', n.m('FLOORED_MODULO', an, math.pi), sweep*math.pi))
    e = n('ShaderNodeEmission', _Color=n('ShaderNodeVectorMath', operation='MULTIPLY', _0=t.outputs[0], _1=TINT), _Strength=bright); finish(m, n('ShaderNodeMixShader', _0=a, _1=n('ShaderNodeBsdfTransparent'), _2=e))
    bpy.ops.mesh.primitive_plane_add(size=size); o = bpy.context.object; o.data.materials.append(m); o.visible_shadow = False; o.matrix_world = SKY @ Matrix.Translation((0, 0, lift)) @ (tilt or Matrix()) @ Matrix.Rotation(turn, 4, 'Z')
def card(at, size, picture, cell, grid=4, bright=1.6, up=.0, flat=False): # one frame of a sprite, turned to the camera
    m, n = material('Card'); v = n('ShaderNodeVectorMath', operation='ADD', _0=n('ShaderNodeVectorMath', operation='SCALE', _0=n('ShaderNodeTexCoord', _out=2), _Scale=1/grid), _1=(cell % grid/grid, 1-(cell//grid+1)/grid, 0))
    t = m.node_tree.nodes.new('ShaderNodeTexImage'); t.image = bpy.data.images.load(TEX+picture, check_existing=True); m.node_tree.links.new(v, t.inputs[0]); finish(m, n('ShaderNodeMixShader', _0=t.outputs[1], _1=n('ShaderNodeBsdfTransparent'), _2=n('ShaderNodeEmission', _Color=t.outputs[0], _Strength=bright)))
    bpy.ops.mesh.primitive_plane_add(size=1); o = bpy.context.object; o.data.materials.append(m); o.visible_shadow = False; at = Vector(at)
    if flat: o.matrix_world = Matrix.Translation(at) @ Matrix.Rotation(rng.uniform(0, 6), 4, 'Z') @ Matrix.Scale(size, 4); return
    y = Vector((0, 0, 1)); z = (cam.location-at); z.z *= .4; z.normalize(); x = y.cross(z).normalized(); y = z.cross(x); o.matrix_world = Matrix.Translation(at+y*size*up) @ Matrix((x, y, z)).transposed().to_4x4() @ Matrix.Scale(size, 4)
def sparks(count, inner, outer, size=.13):
    for i in range(count): a, r = rng.uniform(0, 6.28), rng.uniform(inner, outer); ball(P(math.cos(a)*r, math.sin(a)*r, rng.uniform(-3, 1.5)), size*rng.uniform(.4, 1.5), G[i % 2], 8)
def spear(at, axis, length, turn=0., bright=2.6): # the ice lance of the game: one long, tip down
    if not hasattr(spear, 'src'):
        bpy.ops.import_scene.gltf(filepath=TEX+'../models/ice_lance.glb'); spear.src = [o for o in bpy.context.selected_objects if o.type == 'MESH']
        for k, o in enumerate(sorted(spear.src, key=lambda o: o.name)): o.data.materials.clear(); o.data.materials.append(glow('L%d' % k, ((20, 75, 170), (70, 160, 235), (190, 232, 255))[k % 3], bright)); o.data.transform(o.matrix_world); o.matrix_world = Matrix(); o.hide_render = True
    q = (-Vector(axis)).to_track_quat('Z', 'Y').to_matrix().to_4x4()
    for o in spear.src: c = o.copy(); c.hide_render = False; sc.collection.objects.link(c); c.matrix_world = Matrix.Translation(at) @ q @ Matrix.Rotation(turn, 4, 'Z') @ Matrix.Scale(length, 4)
def arc(a, b, r, width, mat, wave=0.): tube([P(*rim(a+(b-a)*t, r), wave*math.sin(t*9)) for t in np.linspace(0, 1, 40)], width, mat)

spots = [(-9, -3), (-3.5, 5), (4, -4), (9.5, 3), (1, 10), (-10, 8), (12, -7), (-1.5, -8)]
if STAGE == 'open':
    k = .62
    if KIND == 'fire':
        disc(SIZE, 2.4, sweep=k); disc(SIZE*.42, 1.6, .6, -1.2)
        for s in (0, math.pi):
            e = s+k*math.pi; arc(e-1.7, e, 1., .5, G[0]); arc(e-1.25, e+.02, 1.02, .85, G[1], .15); ball(P(*rim(e)), 1.15, glow('Head', (255, 240, 190), 16.), 16)
            for j in range(9): a = e-.02-j*.13; card(P(*rim(a, 1.02), .3), 5.4-j*.42, 'dragon_fire_4x4.png', int(rng.integers(16)), up=.22, bright=1.5)
        sparks(46, 9, 19)
    elif KIND == 'ice':
        disc(SIZE*.97, 2.3); disc(SIZE*.5, 1.6, .5, -1.4)
        for i in range(6): a = i*math.pi/3; tube([P(*rim(a, t)) for t in (.06, 1.)], .12, G[0], False)
        for i in range(9): # crystals break out on the rim, one after another
            a = i/9*2*math.pi+.35; L = 6.2*min(max((8.2-i)/4, .0), 1); out = (P(*rim(a, 1.3))-P(*rim(a))).normalized()
            if L > .3: spear(P(*rim(a, 1.))+out*L*.25, out, L, i, 1.9)
        sparks(60, 6, 20)
    elif KIND == 'atom':
        for i, (w, f) in enumerate(((SIZE, .2), (SIZE*.86, .62), (SIZE*.72, 1.05))): a = i*2.1+.5; disc(w, 2.2-.3*i, i, tilt=Matrix.Rotation(a, 4, 'Z') @ Matrix.Rotation(f, 4, 'X') @ Matrix.Rotation(-a, 4, 'Z'))
        for i in range(3):
            T = Matrix.Rotation(i*2.1, 4, 'Z') @ Matrix.Rotation(.75, 4, 'X'); p = [SKY @ T @ Vector((math.cos(t)*SIZE*.52, math.sin(t)*SIZE*.52, 0)) for t in np.linspace(i, i+2.2, 40)]; tube(p, .32, G[1]); ball(p[-1], .85, glow('El', (255, 235, 255), 14.), 16)
        sparks(40, 5, 19)
    else:
        disc(SIZE, 2.6); disc(SIZE*.5, 1.8, .4, -1.4)
        for i in range(12): a = i*math.pi/6+.2; tube([P(*rim(a, .5)), P(*rim(a, .75)), P(*rim(a, 1.02))], .34, G[i % 2])
        sparks(40, 6, 20)
else:
    disc(SIZE, 2.4); disc(SIZE*.5, 1.8, .7, -3.2); sigil((0, 2, .08), 30, .5, .3, picture='fx_ring_white.png', tint=lin(COL[1]))
    if KIND == 'ice':
        for i in range(9): a = i/9*2*math.pi+.35; out = (P(*rim(a, 1.3))-P(*rim(a))).normalized(); spear(P(*rim(a))+out*1.3, out, 6.2, i, 1.9)
    for i, (x, y) in enumerate(spots):
        top = P(x*.75, (y-2)*.75); g = Vector((x, y, 0)); d = (top-g).normalized(); h = (.62, .0, .35, .0, .8, .5, .0, .22)[i]; at = g.lerp(top, h)
        if h: sigil(top, 5, 1.4, picture='fx_ring_white.png', tint=lin(COL[0]))
        if KIND == 'fire':
            if h:
                ball(at, .95, glow('Rock', (255, 235, 170), 12.), 16); tube([at.lerp(top, .9), at], .85, G[1])
                for j in range(5): card(at+d*(1.+j*1.5), 4.2-j*.5, 'dragon_fire_4x4.png', int(rng.integers(16)), up=.2, bright=1.4)
            else:
                card(g+UP*.1, 13, 'fire_crack.png', 0, 1, 2., flat=True)
                for j in range(5): card(g+Vector((rng.uniform(-2.4, 2.4), rng.uniform(-1.5, 1.5), 0)), rng.uniform(5, 8), 'dragon_fire_4x4.png', int(rng.integers(16)), up=.42, bright=1.5)
                light(g+UP*2, 1500, COL[1], 1.)
        elif KIND == 'ice':
            if h: spear(at, -d, 8.5, i, 2.); tube([at+d*9, at+d*3], .5, glow('Tail', COL[1], 1.6, .5))
            else:
                card(g+UP*.1, 13, 'ice_frost.png', 0, 1, 1.4, flat=True); spear(g+d*3.6, -d, 8.5, i, 2.); light(g+UP*2, 1300, COL[1], 1.)
                for j in range(6): a = j*1.05+i; o = Vector((math.cos(a), math.sin(a), 0)); spear(g+o*2.4+UP*.7, UP+o*.7, 3.4, j, 1.7)
        elif KIND == 'atom':
            if h:
                for j in range(6): ball(at+Vector(rng.uniform(-.5, .5, 3)), .55, G[j % 3], 12)
                for j in range(2): R = Euler((1.05, 0, j*1.6+i)).to_matrix(); tube([at+R @ Vector((math.cos(t)*2, math.sin(t)*2, 0)) for t in np.linspace(0, 5, 40)], .14, G[0])
                tube([at.lerp(top, .8), at], .3, G[1])
            else: card(g+UP*.1, 13, 'atom_crack.png', 0, 1, 2., flat=True); card(g+UP*2.2, 8.5, 'boom_atom_4x4.png', (5, 6, 4)[i % 3], bright=1.7); card(g+Vector((2.4, .5, 1.4)), 6, 'boom_atom_4x4.png', 7, bright=1.6); light(g+UP*3, 1700, COL[1], 1.)
        else:
            if h: tube([g, top], .35, G[0], False)
            else: card(g+UP*.1, 12, 'fire_crack.png', 0, 1, 1.6, flat=True); tube([g, top], .8, G[0], False); light(g+UP*2, 1300, COL[1], 1.)
    sparks(30, 3, 18)
sc.render.image_settings.file_format = 'PNG'; bpy.ops.render.render(write_still=True)
