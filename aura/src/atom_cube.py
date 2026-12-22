"""The atom ultimate in Blender: a glass cube with a galaxy inside. Usage: atom_cube.py OUT.png stage [width height samples]
stages: open (plates fly out of the core), cube, small (pressed together), blast"""
import sys; sys.path.insert(0, __file__.rsplit('/', 1)[0]); from fx_scene import *
C = Vector((0, 0, 14)); look((-13, -52, 10.5), (1.5, 0, 10.2), 25); HERO = (-10.5, -25, 0); lamp = light((-22, -40, 14), 5200, (170, 150, 255), 4.); spin = Euler((.42, .3, .62)).to_matrix()

if STAGE == 'open':
    floor(True, 2.2); hero(HERO, -.35); core = glow('Core', (255, 235, 255), 26.); ball(C, 1.3, core); light(C, 12000, MAIN, 2.); rays(C, 26, 19, .9, 5.)
    g = glass(430.); rim = glow('Rim', PALE, 3.5); hues = [glow('H%d' % i, c, 2.2) for i, c in enumerate(((90, 230, 255), (255, 90, 220), (255, 200, 110), (150, 110, 255)))]; N = 40
    for i in range(N):
        z = 1-2*(i+.5)/N; a = i*2.39996; d = Vector((math.cos(a)*math.sqrt(1-z*z), math.sin(a)*math.sqrt(1-z*z), z)); L = rng.uniform(5., 8.6); wd = rng.uniform(1.6, 3.); r0 = rng.uniform(3.2, 5.); q = d.to_track_quat('Z', 'Y').to_matrix() @ Euler((0, 0, rng.uniform(0, 6))).to_matrix(); at = C+d*(r0+L/2)
        box(at, (wd, .32, L), g, q, .05, 2)
        for k, (x, y) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1))): box(at+q @ Vector((x*wd/2, y*.16, 0)), (.05, .05, L), rim if k % 2 else hues[(i+k) % 4], q)
        for e in (-1, 1): box(at+q @ Vector((0, 0, e*L/2)), (wd, .34, .06), hues[i % 4], q)
elif STAGE == 'cube':
    floor(True, 2.4); hero(HERO, -.35); cube(C, 16, spin, .95); stars(C, 7.2, spin, 120, .05); light(C, 17000, MAIN, 3.); rays(C, 26, 30, 1.5, 2.2, near=7.5)
elif STAGE == 'small':
    floor(True, 3.2); hero(HERO, -.35); c = Vector((0, 0, 9.5)); cube(c, 5, Euler((.6, .5, .9)).to_matrix(), 5.5); light(c, 42000, (225, 120, 255), 2.); rays(c, 46, 36, 1.5, 7., near=3.2)
    swirl(c, 17, 4.4, .2, 9.)
elif STAGE == 'blast':
    lamp.data.energy = 2500; floor(False, 0); hero(HERO, -.35); c = Vector((0, 0, 8)); sigil((0, 0, .07), 62, 2.6, .8, picture='ult_ground_atom.png'); light(c, 32000, (200, 90, 255), 4.)
    m, n = material('Galaxy'); p = n('ShaderNodeTexCoord', _out=3); w = n('ShaderNodeTexNoise', _out=1, _Vector=p, _Scale=.11, _Detail=4.); q = n('ShaderNodeVectorMath', operation='ADD', _0=p, _1=n('ShaderNodeVectorMath', operation='SCALE', _0=n('ShaderNodeVectorMath', operation='SUBTRACT', _0=w, _1=(.5, .5, .5)), _Scale=9.))
    x = m.node_tree.nodes.new('ShaderNodeSeparateXYZ'); m.node_tree.links.new(q, x.inputs[0]); X, Y, Z = x.outputs; r = n.m('SQRT', n.m('ADD', n.m('MULTIPLY', X, X), n.m('MULTIPLY', Y, Y))); th = n.m('ARCTAN2', Y, X); gauss = lambda v, w: n.m('POWER', 2.718, n.m('MULTIPLY', n.m('POWER', n.m('ABSOLUTE', n.m('DIVIDE', v, w)), 2.), -1.))
    arm = n.m('POWER', n.m('MULTIPLY_ADD', n.m('COSINE', n.m('SUBTRACT', n.m('MULTIPLY', th, 3.), n.m('MULTIPLY', n.m('LOGARITHM', n.m('ADD', r, 3.), 2.718), 6.))), .5, .5), 2.2); puff = n('ShaderNodeMapRange', _Value=n('ShaderNodeTexNoise', _Vector=q, _Scale=.23, _Detail=6., _Roughness=.65), _1=.36, _2=.72)
    disc = n.m('MULTIPLY', n.m('MULTIPLY', n.m('MULTIPLY', arm, puff), gauss(r, 24.)), gauss(Z, 3.4)); mid = n('ShaderNodeVectorMath', operation='LENGTH', _out=1, _0=q); heart = n.m('MULTIPLY', gauss(mid, 6.5), n.m('ADD', puff, .35))
    col = n.ramp(n.m('DIVIDE', r, 30.), (0., lin((255, 225, 255))), (.2, lin((255, 120, 245))), (.45, lin((190, 40, 255))), (.8, lin((70, 40, 255)))); finish(m, vol=n('ShaderNodeEmission', _Color=col, _Strength=n.m('ADD', n.m('MULTIPLY', disc, 1.25), n.m('MULTIPLY', heart, .42))))
    box(c, (76, 76, 26), m, Euler((.5, -.16, 0)).to_matrix()); rays(c, 34, 50, 2., 3., near=6.); swirl(c, 36, 7, .45, 7.)
    for z, k, b in ((.5, 84, 3.), (9, 62, 1.6)): sigil((0, 0, z), k, b, picture='fx_ring_white.png', tint=lin((235, 130, 255)))
    g = glass(430.); rims = [glow('H%d' % i, k, 4.) for i, k in enumerate((PALE, (90, 230, 255), (255, 90, 220), (255, 200, 110)))]
    for i in range(46): # the glass flies apart in a spiral
        a, d = i*2.39996, rng.uniform(9, 30); at = c+Vector((math.cos(a)*d, math.sin(a)*d, rng.uniform(-5, 11))); q = Euler(rng.uniform(0, 6, 3)).to_matrix(); s = rng.uniform(.9, 2.6, 2); box(at, (s[0], .16, s[1]), g, q, .03, 1)
        for e in (-1, 1): box(at+q @ Vector((e*s[0]/2, 0, 0)), (.09, .2, s[1]), rims[i % 4], q); box(at+q @ Vector((0, 0, e*s[1]/2)), (s[0], .2, .09), rims[(i+1) % 4], q)
sc.render.image_settings.file_format = 'PNG'
if STAGE != 'test': bpy.ops.render.render(write_still=True)
