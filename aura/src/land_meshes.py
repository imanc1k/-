"""Pieces of the map that the black hole of the devourer tears out of the ground: two sods with grass on top and roots below, a tree in blossom with its ball of earth.
python (with bpy) land_meshes.py OUT.glb PALETTE.png
Up is z. A sod is about 1 wide and has its grass at 0, the tree is 1.6 high and stands at 0. Offsets are in HeroKit."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt
from sculpt import *
import bpy

ROWS['grass'] = [(30, 78, 44), (44, 104, 54), (62, 134, 66), (84, 164, 78), (108, 190, 90), (142, 212, 108), (182, 232, 138), (226, 250, 190)]
ROWS['soil'] = [(38, 24, 24), (60, 38, 32), (84, 54, 42), (110, 74, 54), (136, 96, 68), (164, 120, 86), (192, 150, 112), (224, 188, 150)]
ROWS['blossom'] = [(140, 50, 100), (186, 78, 134), (222, 112, 162), (244, 148, 186), (252, 178, 206), (255, 204, 224), (255, 226, 238), (255, 246, 250)]
sculpt.ORDER[:] = list(ROWS)


def lathe(outline, rings, row, seed, shake=.05):
    """`outline`: radius for every direction; rings: (height, share of the radius, tone, unrest). Closed at both ends, every triangle flat."""
    r = np.random.default_rng(seed); n = len(outline); a = np.arange(n) / n * 2 * math.pi; v, t, f = [], [], []
    for z, k, tone, wild in rings:
        q = outline * k * (1 + wild * r.uniform(-1, 1, n)); v += list(np.column_stack([np.cos(a) * q, np.sin(a) * q * .86, z + wild * .22 * r.uniform(-1, 1, n)])); t += [tone] * n
    for i in range(len(rings) - 1):
        for j in range(n): p, q, u, w = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; f += [(p, u, q), (p, w, u)]
    for i, up in ((0, 1), (len(rings) - 1, -1)):
        v.append(np.mean(v[i * n:i * n + n], 0)); t.append(rings[i][2]); f += [((i * n + j, i * n + (j + 1) % n) if up > 0 else (i * n + (j + 1) % n, i * n + j)) + (len(v) - 1,) for j in range(n)]
    return Mesh(v, f, t, row).split(shake, seed)


def edge(seed, n=13): r = np.random.default_rng(seed); return .5 * (1 + .1 * np.sin(np.arange(n) / n * 4 * math.pi + seed) + r.uniform(-.1, .1, n))


def sod(seed, deep):
    r = np.random.default_rng(seed); o = edge(seed); m = lathe(o, ((.035, .8, .72, .03), (0, 1, .6, .02), (-.075, 1.03, .4, .05)), 'grass', seed)
    m = m + lathe(o, ((-.05, .95, .62, .02), (-.16, .93, .5, .06), (-.17, .84, .36, .05), (-.3 * deep, .72, .44, .13), (-.46 * deep, .42, .28, .2), (-.62 * deep, .12, .2, .3)), 'soil', seed + 1, .09)
    for i in range(9):  # tufts of grass on the edge and on top
        a = i * 2.4; k = .44 * (.45 + .55 * r.random()); x, y = math.cos(a) * k, math.sin(a) * k * .86
        for s in (-1, 0, 1): m = m + sweep([(x + s * .012, y, .01), (x + s * .03, y + .008, .06), (x + s * .062, y + .02, .1 + .03 * (s == 0))], (.014, .011, 0), 3, (.45, .7, .92), 'grass', flat=True)
    for i in range(5):  # torn roots hang out of it
        a = i * 1.3 + seed; k = .3 * r.uniform(.5, 1); q = [(math.cos(a) * k * (1 + .5 * t), math.sin(a) * k * (1 + .5 * t), -.24 * deep - .42 * t + .06 * math.sin(t * 5 + i)) for t in np.linspace(0, 1, 4)]
        m = m + sweep(q, (.022, .016, .009, 0), 4, .72, 'soil', flat=True)
    for i in range(4):  # stones stick in its side
        a = i * 1.7 + seed * 2; ball = sphere(4, 6, .055 + .03 * r.random(), .6, 'grey'); m = m + ball.move(by=(math.cos(a) * .42, math.sin(a) * .37, -.15 - .08 * r.random())).split(.12, i)
    return m


def tree():
    m = lathe(edge(4) * .62, ((.03, .7, .7, .03), (0, 1, .55, .03), (-.05, 1, .4, .06)), 'grass', 4) + lathe(edge(4) * .6, ((-.03, .95, .5, .03), (-.14, .85, .42, .14), (-.28, .4, .28, .25), (-.36, .08, .2, .2)), 'soil', 5, .09)
    m = m + sweep([(0, 0, -.02), (.03, 0, .2), (-.02, .01, .42), (.03, 0, .7)], (.085, .055, .048, .035), 7, .4, 'soil', flat=True)
    for x, y, z in ((.24, .05, .72), (-.24, -.06, .68), (.02, .2, .76)): m = m + sweep([(0, 0, .38), (x * .5, y * .5, .52), (x, y, z)], (.034, .026, .014), 5, .38, 'soil', flat=True)
    for i, (x, y, z, r) in enumerate(((0, 0, .98, .33), (.27, .06, .78, .24), (-.28, -.05, .75, .25), (.03, .25, .8, .22), (.02, -.24, .82, .22), (.1, .02, 1.17, .2))):
        b = sphere(7, 11, 1, .5, 'blossom'); p = b.v * (1 + .1 * waves(b.v * 3.2, i))[:, None]; b = Mesh(p * (r, r, r * .84) + (x, y, z), b.f, np.clip(.36 + .34 * p[:, 2] + .1 * (z - .8), .08, .95), 'blossom'); m = m + b.split(.07, i)
    return m


PARTS = {'LandSodA': lambda: sod(3, 1.), 'LandSodB': lambda: sod(11, 1.35), 'LandTree': tree}

if __name__ == '__main__':
    OUT, PALETTE = sys.argv[1:3]; bpy.ops.wm.read_factory_settings(use_empty=True); palette(PALETTE)
    for i, (name, f) in enumerate(PARTS.items()):
        m = f(); o = publish(name, m, PALETTE); o.location.x = i * 2; mid = (m.v.min(0) + m.v.max(0)) / 2
        print(f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),', len(m.f), 'triangles')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
