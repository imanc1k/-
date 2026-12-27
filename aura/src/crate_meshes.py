"""The crates that fall from the sky: a plain chest and a golden one, each as a body, a lid that turns round its hinge, a lock and what lies inside.
python (with bpy) crate_meshes.py OUT.glb PALETTE.png
Up is z, forward (the side with the lock) is y. The bodies stand on z = 0; the origin of a lid is the middle of its hinge, that of a lock the middle of the lock."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *

W, D, H, ROOF = 2.3, 1.5, 1.95, 1.25  # half the width, half the depth, height of the body, height of the lid
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)
AXES = {'x': (0, 1, 2), 'y': (1, 2, 0), 'z': (2, 0, 1)}


def beam(axis, low, high, row, tone=.4, cut=.05, parts=1, edge=.24, shade=.12, shake=0.):
    """A block from corner to corner with cut edges that catch the light, divided along `axis` so that it can be bent."""
    low, high = np.asarray(low, float), np.asarray(high, float)
    a, b, c = AXES[axis]
    mid, half = (low + high) / 2, (high - low) / 2
    cut = min(cut, half.min() * .7)
    B, C_ = half[b], half[c]
    outline = [(B - cut, -C_), (B, -C_ + cut), (B, C_ - cut), (B - cut, C_), (-B + cut, C_), (-B, C_ - cut), (-B, -C_ + cut), (-B + cut, -C_)]
    small = [(np.sign(p) * (abs(p) - cut), np.sign(q) * (abs(q) - cut)) for p, q in outline]
    steps = [-half[a]] + list(np.linspace(-half[a] + cut, half[a] - cut, parts + 1)) + [half[a]]
    rings = [small] + [outline] * (parts + 1) + [small]
    def point(i, j):
        p = np.zeros(3); p[a] = steps[i]; p[b], p[c] = rings[i][j % 8]
        return p + mid
    v, f, t = [], [], []
    def quad(q, bright):
        n = len(v); v.extend(q)
        for p in q: t.append(tone + (edge if bright else 0) + shade * (p[2] - mid[2]) / max(half[2], .01) + shake)
        f.extend([(n, n + 1, n + 2), (n, n + 2, n + 3)])
    for i in range(len(steps) - 1):
        for j in range(8): quad([point(i, j), point(i + 1, j), point(i + 1, j + 1), point(i, j + 1)], j % 2 == 0 or i in (0, len(steps) - 2))
    for i in (0, len(steps) - 1):
        n = len(v); v.extend(point(i, j) for j in range(8)); t += [tone + shake] * 8
        f.extend((n, n + j, n + j + 1) for j in range(1, 7))
    m = Mesh(v, f, np.clip(t, .02, .98), row, flat=True)
    p, q, r = m.v[m.f].transpose(1, 0, 2)
    bad = (np.cross(q - p, r - p) * ((p + q + r) / 3 - mid)).sum(1) < 0
    m.f[bad] = m.f[bad][:, ::-1]
    return m

def bent(m, f):  # moves every corner
    out = Mesh(np.array([f(*p) for p in m.v]), m.f, uv=m.uv); out.flat = m.flat.copy()
    return out
def taper(m): return bent(m, lambda x, y, z: (x * (.87 + .13 * z / H), y * (.84 + .16 * z / H), z))
def dome(m):  # y runs over the lid from the front (0) to the hinge (1), z is the distance from its middle
    def f(x, y, z):
        a = math.pi * y; swell = 1 + .035 * math.cos(x / W * 1.4)
        return x, D + math.cos(a) * (D - .02 + z) * 1., math.sin(a) * (ROOF + z) * swell
    return bent(m, f)
def rivet(at, out, size, row, tone=.75):
    m = sphere(4, 6, size, tone, row).split(.05)
    return m.move(by=np.asarray(at, float) + unit(out) * size * .25)
def gem(at, half, out, row, tone=.6, n=6, seed=1):  # a cut stone: a table, a girdle, facets between
    out = unit(out); side = unit(np.cross(out, (0, 0, 1) if abs(out[2]) < .9 else (1, 0, 0))); up = np.cross(side, out)
    ring = lambda r, h, o: [np.asarray(at) + side * math.cos(a) * half[0] * r + up * math.sin(a) * half[1] * r + out * half[2] * h for a in (2 * math.pi * (i + o) / n + math.pi / 2 for i in range(n))]
    top, wide, back = ring(.52, 1, .5), ring(1, .35, 0), ring(.8, -.4, 0)
    v, f, t = [], [], []; dice = np.random.default_rng(seed)
    def face(q, k):
        s = len(v); v.extend(q); t.extend([k + dice.uniform(-.12, .12)] * len(q)); f.extend((s, s + i, s + i + 1) for i in range(1, len(q) - 1))
    face(top, tone + .3)
    for i in range(n):
        j = (i + 1) % n
        face([wide[i], wide[j], top[i]], tone); face([top[i - 1], top[i], wide[i]], tone + .16); face([back[i], back[j], wide[j], wide[i]], tone - .25)
    m = Mesh(v, f, np.clip(t, .03, .98), row, flat=True)
    a, b, c = m.v[m.f].transpose(1, 0, 2); bad = (np.cross(b - a, c - a) * ((a + b + c) / 3 - np.asarray(at))).sum(1) < 0
    m.f[bad] = m.f[bad][:, ::-1]
    return m
def horn(points, thick, row, tones=(.3, .95), sides=6):
    n = len(points); return sweep(points, [thick * (1 - (i / (n - 1)) ** 1.6) for i in range(n)], sides, np.linspace(*tones, n), row).split(.04)
def curve(a, b, c, n=7): return [np.asarray(a) * (1 - t) ** 2 + 2 * np.asarray(b) * t * (1 - t) + np.asarray(c) * t * t for t in np.linspace(0, 1, n)]


def body(wood, metal, rich):
    dice, m = np.random.default_rng(4), []
    high = [.16, .72, 1.27, H - .13]
    for i in range(3):  # three planks a side
        k = dice.uniform(-.07, .07, 4); z0, z1 = high[i] + .012, high[i + 1] - .012
        for s, k_ in ((1, k[0]), (-1, k[1])):
            m.append(beam('x', (-W + .1, min(s * (D - .2), s * D), z0), (W - .1, max(s * (D - .2), s * D), z1), wood, .4, .045, shake=k_))
        for s, k_ in ((1, k[2]), (-1, k[3])):
            m.append(beam('y', (min(s * (W - .2), s * W), -D + .1, z0), (max(s * (W - .2), s * W), D - .1, z1), wood, .34, .045, shake=k_))
    m.append(beam('x', (-W + .15, -D + .15, .1), (W - .15, D - .15, .3), wood, .1, .03))  # floor
    E = .09  # the metal stands out so far
    for sx in (-1, 1):
        for sy in (-1, 1):
            c = np.array((sx * W, sy * D))
            lo, hi = np.minimum(c + (sx * E, sy * E), c - (sx * .42, sy * .42)), np.maximum(c + (sx * E, sy * E), c - (sx * .42, sy * .42))
            m.append(beam('z', (*lo, .02), (*hi, H - .1), metal, .45, .08))
            for z in (.5, 1.42): m += [rivet((c[0] - sx * .17, c[1] + sy * E, z), (0, sy, 0), .075, metal, .85), rivet((c[0] + sx * E, c[1] - sy * .17, z), (sx, 0, 0), .075, metal, .85)]
            foot = np.array((sx * (W - .06), sy * (D - .06), .2))  # a claw to stand on
            for a in (-.55, 0, .55):
                w = unit((sx * math.cos(a) - sy * math.sin(a) * .8, sy * math.cos(a) + sx * math.sin(a) * .8, 0)); m.append(horn(curve(foot + w * .05, foot + w * .5 + (0, 0, .22), foot + w * .52 - (0, 0, .2)), .17, metal, (.35, .9), 5))
    for s in (-1, 1):  # the rim, thicker than the walls
        m.append(beam('x', (-W - .1, min(s * (D - .26), s * (D + .1)), H - .16), (W + .1, max(s * (D - .26), s * (D + .1)), H), metal, .5, .05))
        m.append(beam('y', (min(s * (W - .26), s * (W + .1)), -D + .2, H - .16), (max(s * (W - .26), s * (W + .1)), D - .2, H), metal, .5, .05))
        for x in (-.95, .95): m.append(beam('z', (x - .17, min(s * D, s * (D + .07)), .1), (x + .17, max(s * D, s * (D + .07)), H - .12), metal, .42, .035))
        for x in (-.95, .95): m += [rivet((x, s * (D + .07), z), (0, s, 0), .065, metal, .85) for z in (.32, .99, 1.65)]
        m.append(beam('x', (-W + .2, min(s * D, s * (D + .06)), .12), (W - .2, max(s * D, s * (D + .06)), .3), metal, .36, .035))
        ring = [np.array((s * (W + .14 + .13 * math.sin(a) ** 2 * (math.sin(a) < 0)), math.cos(a) * .3, 1.08 + math.sin(a) * .3)) for a in np.linspace(0, 2 * math.pi, 15)]  # a handle
        m.append(sweep(ring, [.062] * 15, 6, .7, metal)); m.append(beam('y', (min(s * W, s * (W + .2)), -.16, 1.27), (max(s * W, s * (W + .2)), .16, 1.48), metal, .5, .04))
    if rich:
        for s in (-1, 1):  # flames of gold on the front, rubies between them
            for i in range(3): m.append(horn(curve((s * (1.2 + .2 * i), D + .05, .42), (s * (1.75 + .1 * i), D + .14, .62 + .2 * i), (s * (1.28 + .22 * i), D + .1, 1.15 + .17 * i)), .085, metal, (.55, .98), 5))
            m.append(gem((s * 1.62, D + .06, 1.0), (.16, .2, .14), (0, 1, 0), 'gore', .5, seed=3))
    return taper(total(m))

def lid(wood, metal, rich):
    dice, m, n = np.random.default_rng(9), [], 7
    for i in range(n):  # planks that lie round it like a barrel
        a, b = .02 + .96 * i / n + .004, .02 + .96 * (i + 1) / n - .004
        m.append(dome(bent(beam('x', (-W + .08, a * 4.3, -.2), (W - .08, b * 4.3, 0), wood, .37, .045, 1, shade=.05, shake=dice.uniform(-.06, .06)), lambda x, y, z: (x, y / 4.3, z)))) # the way round the lid is 4.3 long: the cut edges stay narrow
    for s in (-1, 1):  # the round ends
        x = s * (W - .16); v, t = [(x, D, .05)], [.3]
        for a in np.linspace(0, math.pi, 17): v.append((x, D + math.cos(a) * (D - .15), math.sin(a) * (ROOF - .12))); t.append(.42)
        f = [(0, i, i + 1) for i in range(1, 17)]
        a, b, c = (np.array(v[k]) for k in f[0])
        if np.cross(b - a, c - a)[0] * s < 0: f = [(0, k, j) for _, j, k in f]
        m += [Mesh(v, f, t, wood, flat=True), Mesh([(p[0] - s * .06, *p[1:]) for p in v], [(0, k, j) for _, j, k in f], .16, wood, flat=True)]
        for q in (.5, .22, .78): m.append(horn([(x + s * .02, D, .1), (x + s * .1, D + math.cos(math.pi * q) * .7, .1 + math.sin(math.pi * q) * .55), (x + s * .04, D + math.cos(math.pi * q) * 1.2, math.sin(math.pi * q) * 1.02)], .11, metal, (.4, .8), 5))
        m.append(rivet((x + s * .06, D, .2), (s, 0, 0), .2, metal, .7))
    def hoop(x0, x1, thick, tone):
        k = 16; v, f, t = [], [], []
        cut = .05; prof = [(x0, -.12), (x0, thick - cut), (x0 + cut, thick), (x1 - cut, thick), (x1, thick - cut), (x1, -.12)]
        for j in range(5):
            for i in range(k):
                q = [(prof[j][0], i / k, prof[j][1]), (prof[j + 1][0], i / k, prof[j + 1][1]), (prof[j + 1][0], (i + 1) / k, prof[j + 1][1]), (prof[j][0], (i + 1) / k, prof[j][1])]
                s = len(v); v += q; t += [tone + (.26 if j in (1, 3) else 0) + .12 * math.sin(math.pi * p[1]) for p in q]; f += [(s, s + 1, s + 2), (s, s + 2, s + 3)]
        h = Mesh(v, f, np.clip(t, 0, .98), metal, flat=True)
        h = dome(h); a, b, c = h.v[h.f].transpose(1, 0, 2); mid = np.array(((x0 + x1) / 2, D, .3)); bad = (np.cross(b - a, c - a) * ((a + b + c) / 3 - mid)).sum(1) < 0
        h.f[bad] = h.f[bad][:, ::-1]
        return h
    m += [hoop(-W - .08, -W + .36, .1, .46), hoop(W - .36, W + .08, .1, .46), hoop(-1.12, -.78, .075, .42), hoop(.78, 1.12, .075, .42)]
    for x in (-W + .14, -.95, .95, W - .14):
        for a in (.12, .31, .5, .69, .88):
            q = math.pi * a; o = np.array((0, math.cos(q), math.sin(q))); m.append(rivet((x, D + math.cos(q) * (D + .06), math.sin(q) * (ROOF + .1)), o, .07, metal, .88))
    for y in (0, 2 * D):  # the lower edge, and the hinge at the back
        m.append(beam('x', (-W - .1, y - .13 + (.05 if y == 0 else -.0), -.0), (W + .1, y + .13, .2), metal, .5, .05))
    for x in (-1.2, 1.2): m.append(sweep([(x - .3, -.1, .02), (x + .3, -.1, .02)], [.13, .13], 8, .5, metal, flat=True))
    if rich:  # a crest of crystals along the top and horns at the corners
        for s in (-1, 1):
            m.append(horn(curve((s * (W - .1), 2 * D - .45, .85), (s * (W + .75), 2 * D - .1, 1.0), (s * (W + .55), 2 * D - .25, 2.0), 9), .22, metal, (.35, .98), 7))
            m.append(horn(curve((s * (W - .1), .55, .85), (s * (W + .55), .35, 1.0), (s * (W + .45), .5, 1.65), 9), .17, metal, (.35, .98), 7))
        for x, h, w in ((0, .85, .2), (-.36, .55, .15), (.36, .55, .15), (-.62, .34, .1), (.62, .34, .1)):
            foot, tip = np.array((x, D, ROOF - .03)), np.array((x * 1.35, D, ROOF + h)); m.append(sweep([foot, foot * .35 + tip * .65, tip], [w * .8, w, 0], 6, (.35, .6, .98), 'gore', flat=True).split(.1, 5))
    return total(m)

def lock(metal, stone, rich):  # an amulet with a stone, it bursts off when the chest opens
    m = [sweep([(math.sin(a) * .44, .0, math.cos(a) * .5) for a in np.linspace(0, 2 * math.pi, 7)], [.12] * 7, 6, .62, metal, flat=True).split(.06), beam('x', (-.36, -.12, -.42), (.36, .04, .42), metal, .34, .08), gem((0, .06, 0), (.27, .34, .24), (0, 1, 0), stone, .5, seed=7)]
    for s in (-1, 1):
        for k in range(3 if rich else 2): m.append(horn(curve((s * .36, .0, .22 - .22 * k), (s * (.75 + .1 * (1 - k)), .06, .34 - .2 * k), (s * (.86 + .14 * (1 - k) * rich), .02, .72 - .42 * k)), .12, metal, (.45, .98), 5))
    m.append(horn(curve((0, 0, -.42), (0, .1, -.7), (0, .0, -.98)), .13, metal, (.45, .95), 5)); m.append(horn(curve((0, 0, .45), (0, .12, .65), (0, .02, .86)), .11, metal, (.45, .95), 5))
    return total(m)

def hoard(stones, seed):  # a heap of coins with a few stones
    dice = np.random.default_rng(seed); m = []; top = lambda x, y: 1.3 + .62 * math.exp(-(x / 1.5) ** 2 - (y / .85) ** 2)
    v, f, t = [], [], []; nx, ny = 14, 9
    for i in range(nx + 1):
        for j in range(ny + 1): x, y = -1.95 + 3.9 * i / nx, -1.18 + 2.36 * j / ny; v.append((x, y, top(x, y) - .1)); t.append(dice.uniform(.18, .4))
    for i in range(nx):
        for j in range(ny): a = i * (ny + 1) + j; f += [(a, a + ny + 1, a + ny + 2), (a, a + ny + 2, a + 1)]
    m.append(Mesh(v, f, t, 'gold').split(.06))
    for _ in range(95):
        x, y = dice.uniform(-1.85, 1.85), dice.uniform(-1.08, 1.08); lean = unit((dice.normal(0, .45), dice.normal(0, .45), 1)); at = np.array((x, y, top(x, y) - .03)); r = dice.uniform(.2, .26)
        coin = sweep([at, at + lean * .06], [r, r * .94], 9, .54 + dice.uniform(-.1, .1), 'gold', flat=True); m.append(coin); m.append(sweep([at + lean * .055, at + lean * .075], [r * .7, r * .62], 7, .76, 'gold', flat=True))
    for i in range(9):
        x, y = dice.uniform(-1.6, 1.6), dice.uniform(-.8, .85); m.append(gem((x, y, top(x, y) + .08), (.17, .17, .22), (dice.normal(0, .4), .4, 1), stones[i % len(stones)], .55, seed=i))
    return total(m)

PARTS = {
    'CrateBody': lambda: body('royal', 'steel', False), 'CrateLid': lambda: lid('royal', 'steel', False), 'CrateLock': lambda: lock('steel', 'ice', False), 'CrateHoard': lambda: hoard(('ice', 'night', 'toxic'), 3),
    'RichBody': lambda: body('lacquer', 'gold', True), 'RichLid': lambda: lid('lacquer', 'gold', True), 'RichLock': lambda: lock('gold', 'gore', True),
}

if __name__ == '__main__':
    import bpy
    OUT, PALETTE = sys.argv[1:3]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 8
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
