"""The hero who takes the powers of others: feathers of pure energy, the root of a wing, a long blade, dark blue armour with a light inside, a swept back crown, the pane of a mirror, a comet of a spark.
python (with bpy) void_meshes.py OUT.glb PALETTE.png [PREVIEW]
Up is z, forward is y. Two palette rows of its own: 'void' (the energy: deep blue to white) and 'lapis' (the armour); numbers in the game are in HeroKit (OFFSET)."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt
from sculpt import *
import bpy

ROWS['void'] = [(6, 10, 60), (10, 30, 140), (14, 62, 226), (22, 112, 255), (62, 168, 255), (136, 212, 255), (212, 242, 255), (255, 255, 255)]
ROWS['lapis'] = [(5, 7, 20), (10, 14, 38), (17, 24, 62), (28, 40, 96), (46, 68, 142), (84, 116, 194), (152, 184, 236), (236, 246, 255)]
sculpt.ORDER[:] = list(ROWS)
OUT, PALETTE = sys.argv[1:3]


def leaf(spine, left, right, tone, row, thick=.012, ridge=2.2):
    """A flat blade along `spine` (x, z), `left` and `right`: how far it reaches to both sides; its middle stands out. tone: (edge, middle) for every place."""
    s = np.array(spine, float); n = len(s); way = np.gradient(s, axis=0); way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9); off = np.column_stack([way[:, 1], -way[:, 0]])
    v, t, f = [], [], []
    for i in range(n):
        a, b = s[i] - off[i] * left[i], s[i] + off[i] * right[i]; h = thick * ridge * (1 - .75 * i / (n - 1))
        v += [(a[0], 0, a[1]), (s[i][0], h, s[i][1]), (b[0], 0, b[1]), (s[i][0], -h, s[i][1])]; t += [tone[i][0], tone[i][1], tone[i][0], tone[i][1]]
    for i in range(n - 1):
        for j in range(4):
            a, b, c, d = 4 * i + j, 4 * i + (j + 1) % 4, 4 * i + 4 + (j + 1) % 4, 4 * i + 4 + j; f += [(a, c, b), (a, d, c)]
    m = Mesh(v, f, t, row); a, b, c = m.v[m.f].transpose(1, 0, 2); mid = np.column_stack([s[m.f[:, 0] // 4][:, 0], np.zeros(len(m.f)), s[m.f[:, 0] // 4][:, 1]])
    if (np.cross(b - a, c - a) * ((a + b + c) / 3 - mid)).sum() < 0: m.f = m.f[:, ::-1]
    return m.split(0)


def feather(bend, cuts, seed):  # 1 long, its root at 0, the point up; one smooth vane, a few cuts in it that point to the tip, a bright quill; the rim glows
    r = np.random.default_rng(seed); path = lambda t: (bend * t ** 1.8, t); full = lambda t: np.interp(t, (0, .1, .3, .62, .86, 1), (.012, .05, .088, .092, .058, 0))
    at = [(0, 1.), (.1, 1.), (.24, 1.)]
    for c in np.linspace(.36, .88, cuts) + r.uniform(-.02, .02, cuts): at += [(c, 1.1), (c + .022, .7)]  # out to a point, then back in
    at.append((1, 1)); k = [t for t, _ in at]
    glow = [(.82 - .3 * t, .6 - .36 * t) for t in k]
    body = leaf([path(t) for t in k], [full(t) * .62 for t in k], [full(t) * w * 1.18 for t, w in at], glow, 'void', .011, 1.4)
    q = np.linspace(0, .93, 7); return body + leaf([path(t) for t in q], .011 * (1 - q * .8), .011 * (1 - q * .8), [(.86, 1)] * 7, 'void', .02, 1.4)


def root_():  # the bone of a wing (right side): from the back at 0 out and up to (1, .55), plates of armour with short feathers under it
    q = np.linspace(0, 1, 9); bone = [(t, .02 * math.sin(3 * t), .78 * t ** .62 - .24 * t ** 3) for t in q]
    m = sweep(bone, [.05, .085, .095, .09, .08, .068, .055, .036, 0], 5, .4 + .3 * q, 'lapis', flat=True, squash=[(1, .8)] * 9)
    m = m + sweep([(x, .075 * (1 - t * .6), z + .02) for (x, _, z), t in zip(bone, q)], .016 * (1 - q * .7), 4, .95, 'void')
    for i in range(6):
        a = .1 + .15 * i; x, z = a, .78 * a ** .62 - .24 * a ** 3; ang = math.radians(168 - 21 * i); long = .4 + .05 * i; u = np.linspace(0, 1, 5); w = .07 * np.array([.8, 1, .9, .55, 0])
        m = m + leaf([(x + math.sin(ang) * long * t, z + math.cos(ang) * long * t) for t in u], w, w, [(.5 - .14 * t, .98 - .2 * t) for t in u], 'void', .012, 1.8).move(by=(0, .02 * (i % 2), 0))
    for a, h in ((.42, .3), (.72, .24)):  # thorns on the bend
        x, z = a, .78 * a ** .62 - .24 * a ** 3; m = m + sweep([(x, 0, z), (x + .03, 0, z + h * .5), (x + .11, 0, z + h)], (.05, .032, 0), 4, (.45, .6, .9), 'lapis', flat=True, squash=[(1, .5)] * 3)
    return m


def blade():  # the hand is at 0, the point at 1; long and thin, its edge glows, a wing for a guard
    q = np.linspace(0, 1, 11); w = .036 * np.array([.7, 1, 1, .94, .9, .87, .84, .8, .74, .5, 0]); s = [(.018 * math.sin(math.pi * t) - .03 * t ** 3, .075 + .925 * t) for t in q]
    m = leaf(s, w * .8, w * 1.15, [(.42 + .1 * t, .93) for t in q], 'void', .011, 1.25)
    inner = leaf([(x, z) for x, z in s[:9]], w[:9] * .28, w[:9] * .28, [(.3, .16)] * 9, 'lapis', .0165, 1.25); m = m + inner
    for sgn in (1, -1):  # the guard: three feathers on each side
        for i, (ang, long) in enumerate(((62, .17), (86, .13), (112, .085))):
            a = math.radians(ang); u = np.linspace(0, 1, 5); c = [(sgn * (.012 + math.sin(a - .5 * t) * long * t), .06 + math.cos(a - .5 * t) * long * t) for t in u]
            m = m + leaf(c, [.013, .017, .014, .008, 0], [.013, .017, .014, .008, 0], [(.55, .9 - .2 * t) for t in u], 'void' if i else 'lapis', .009, 1.6)
    m = m + sweep([(0, 0, .072), (0, 0, .03), (0, 0, -.1)], (.017, .012, .011), 6, (.5, .3, .22), 'lapis', flat=True)
    for z in (-.075, -.045, -.015): m = m + sweep([(0, 0, z - .004), (0, 0, z + .004)], (.0145, .0145), 6, .8, 'void', flat=True)
    return m + sweep([(0, 0, -.1), (0, 0, -.118), (0, 0, -.17)], (.01, .024, 0), 4, (.7, .85, 1), 'void', flat=True) + sweep([(0, 0, .035), (0, 0, .062), (0, 0, .09)], (0, .03, 0), 4, (.8, 1, .8), 'void', flat=True)


def tone(seed, lift=0.):
    def f(v, free): return np.clip(.36 + lift + .16 * smooth(-.8, .8, v[:, 2] / max(np.abs(v[:, 2]).max(), .01)) + .05 * waves(v * 5, seed) + .3 * smooth(.72, 1., free) - .3 * smooth(.55, .2, free), .03, .8)
    return f


def plate():  # a breastplate, the body in it is 2 wide, 1 deep and 1.7 high
    c = Clay((-1.4, -1.0, -1.1), (1.4, 1.1, 1.15), .036); x, y, z = (c.p[..., i] for i in range(3)); ax = np.abs(x)
    waist = 1 - .13 * smooth(.1, -.9, z); front = y > 0
    keel = .17 * np.clip(1 - ax / .8, 0, 1) * smooth(-.75, .25, z) * front  # it comes to an edge in the middle
    q = np.stack([np.maximum(ax - .8 * waist, 0), np.maximum(np.abs(y) - .27 - keel, 0)], -1); r = np.linalg.norm(q, axis=-1); steps = .035 * (((z * 2.6 - ax * 1.5 * front) % 1) > .5) * (z < .22)  # overlapping plates below the chest
    shell = np.abs(r - .32 - steps) - .045; top = .82 - .75 * np.clip(.42 - ax, 0, 1) * front - z; low = z + .92 - .5 * np.clip(ax, 0, .7) * front; arm = np.where(ax > .7, np.hypot(y, z - .5) - .5, 9)
    edge = np.minimum(np.minimum(low, top), arm); c.d = np.maximum(shell, -edge).astype(np.float32); m = c.mesh(1500, 'lapis', tone(3)); body = c.d
    c.d = np.maximum(np.abs(r - .34) - .05, np.abs(edge - .03) - .026).astype(np.float32); m = m + c.mesh(700, 'void', .7)
    c.d = body
    def on(points, w, glow):  # a line of light that lies on the front
        out = []; ys = np.linspace(1.05, 0, 160)
        for a, b in points:
            hit = np.nonzero(c.value(np.column_stack([np.full(160, a), ys, np.full(160, b)])) < .004)[0]
            if len(hit): out.append((a, ys[hit[0]] + .006, b))
        return sweep(out, np.r_[np.full(len(out) - 1, w), w * .3], 4, glow, 'void')
    for s in (-1, 1): m = m + on([(s * .12, .02), (s * .3, .16), (s * .52, .26), (s * .74, .28)], .026, .95) + on([(s * .1, -.12), (s * .26, -.26), (s * .5, -.32)], .022, .8)
    return m + sweep([(0, .72, .3), (0, .8, .02), (0, .7, -.36)], (0, .17, 0), 4, (.8, 1, .8), 'void', flat=True, squash=[(1, .5)] * 3)  # the heart of it


def pauldron():  # shoulder: three blades that sweep out and up, the outside looks along +y, up is z; about 1.4 wide
    c = Clay((-.95, -.8, -.9), (.95, 1.05, .95), .034); p = c.p; rad = np.sqrt((p[..., 0] / 1.0) ** 2 + ((p[..., 1] - .02) / .95) ** 2 + (p[..., 2] / .94) ** 2); ax = np.abs(p[..., 0])
    edge = np.minimum(p[..., 2] + .34 - .55 * np.clip(.6 - ax, 0, 1), p[..., 1] + .12); c.d = np.maximum(np.abs(rad - .68) - .05, -edge).astype(np.float32); m = c.mesh(700, 'lapis', tone(8))
    c.d = np.maximum(np.abs(rad - .69) - .062, np.abs(edge - .03) - .028).astype(np.float32); m = m + c.mesh(420, 'void', .7)
    for i, (z, y, long) in enumerate(((.42, .42, .95), (.18, .62, .72), (-.08, .68, .5))):
        u = np.linspace(0, 1, 5); b = [(-.34 * t * t * long, y + long * .62 * t, z + long * (.62 * t ** 1.4) - .02) for t in u]
        m = m + sweep(b, np.array([.2, .2, .15, .085, 0]) * (1 - .14 * i), 4, .32 + .5 * u, 'lapis', flat=True, squash=[(1, .3)] * 5) + sweep([(x, yy + .015, zz + .05 * (1 - t)) for (x, yy, zz), t in zip(b, u)], .022 * (1 - u * .8), 4, .95, 'void')
    return m


def bracer():  # round an arm that runs along z (radius 1), 2 high; its back looks along +y, a fin of three feathers stands on it
    c = Clay((-1.4, -1.4, -1.25), (1.4, 1.5, 1.4), .045); p = c.p; a = np.arctan2(p[..., 0], p[..., 1]); rad = np.hypot(p[..., 0], p[..., 1]); z = p[..., 2]; wide = 1.04 + .12 * z
    high = .7 + .55 * np.clip(1 - np.abs(a) / .8, 0, 1); low = -.9 + .3 * np.clip(1 - np.abs(np.abs(a) - 1.2) / .7, 0, 1); edge = np.minimum(high - z, z - low); step = .06 * (((z * 1.5 + .35 * np.abs(a)) % 1) > .5)
    c.d = np.maximum(np.abs(rad - wide - step - .1 * np.clip(1 - np.abs(a) / .3, 0, 1)) - .06, -edge).astype(np.float32); m = c.mesh(750, 'lapis', tone(5))
    c.d = np.maximum(np.abs(rad - wide - .03) - .09, np.abs(edge - .04) - .045).astype(np.float32); m = m + c.mesh(400, 'void', .7)
    for i, long in enumerate((1.25, .95, .65)):
        u = np.linspace(0, 1, 5); b = [(0, 1.1 + .42 * long * t, .55 - .5 * i + long * t ** 1.2) for t in u]; m = m + sweep(b, np.array([.13, .15, .12, .07, 0]), 4, .9 - .35 * u, 'void', flat=True, squash=[(.35, 1)] * 5)
    return m


def crown():  # a band round the brow (the head is a ball of radius 1 round 0) and two rows of blades swept back; the eyes stay free
    q = np.linspace(-1.9, 1.9, 21); band = [(math.sin(a) * 1.06, math.cos(a) * 1.06, .34 + .2 * math.cos(a) ** 8 - .02 * a * a) for a in q]
    m = sweep(band, .075 - .012 * np.abs(q), 4, .5, 'lapis', flat=True) + sweep([(x * 1.05, y * 1.05, z + .01) for x, y, z in band], [.024] * 21, 4, .9, 'void')
    m = m + sweep([(0, 1.04, .2), (0, 1.16, .5), (0, 1.02, 1.12)], (0, .13, 0), 4, (.8, 1, .9), 'void', flat=True, squash=[(1, .5)] * 3)
    for s in (-1, 1):
        for i, (a, long, rise) in enumerate(((1.0, 1.75, .78), (1.32, 1.4, .48), (1.62, 1.05, .2))):
            x, y = math.sin(a) * 1.05, math.cos(a) * 1.05; u = np.linspace(0, 1, 6); b = [(s * (x + .3 * long * math.sin(t * 1.9) * .6), y - long * t * .95, .36 + rise * long * t ** .85) for t in u]
            m = m + sweep(b, np.array([.12, .15, .13, .1, .055, 0]) * (1 - .12 * i), 4, .4 + .45 * u, 'lapis', flat=True, squash=[(.4, 1)] * 6) + sweep([(xx + s * .045, yy, zz + .03) for xx, yy, zz in b], .024 * (1 - u * .8), 4, .95, 'void')
    return m


def pane():  # the mirror: a long hexagon with facets, 2 high round the middle, looks along y
    r = [(0, 1), (.52, .55), (.6, -.3), (0, -1), (-.6, -.3), (-.52, .55)]; v = [(x, 0, z) for x, z in r] + [(x * .7, .07, z * .72) for x, z in r] + [(x * .7, -.07, z * .72) for x, z in r]; f, t = [], [.95] * 6 + [.62, .5, .36, .3, .42, .55] * 2
    for i in range(6): j = (i + 1) % 6; f += [(i, j, 6 + j), (i, 6 + j, 6 + i), (j, i, 12 + i), (j, 12 + i, 12 + j)]
    f += [(6, 7, 8), (6, 8, 9), (6, 9, 10), (6, 10, 11), (12, 14, 13), (12, 15, 14), (12, 16, 15), (12, 17, 16)]
    m = Mesh(v, f, t, 'void'); a, b, c = m.v[m.f].transpose(1, 0, 2); wrong = (np.cross(b - a, c - a) * (a + b + c)).sum(1) < 0; m.f[wrong] = m.f[wrong][:, ::-1]
    return m.split(.05, 3)


def comet(): return sweep([(0, 0, -.5), (0, 0, .28), (0, 0, .5)], (0, .11, 0), 4, (.3, 1, 1), 'void', flat=True)  # a spark, long in its way; the game gives it its colour


PARTS = {'VoidFeatherA': lambda: feather(.16, 5, 2), 'VoidFeatherB': lambda: feather(.05, 4, 5), 'VoidWing': root_, 'VoidWingL': lambda: root_().move(size=(-1, 1, 1)), 'VoidBlade': blade, 'VoidPlate': plate, 'VoidPauldron': pauldron,
         'VoidPauldronL': lambda: pauldron().move(size=(-1, 1, 1)), 'VoidBracer': bracer, 'VoidCrown': crown, 'VoidPane': pane, 'VoidComet': comet}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 2.9
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2; size = high - low
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),'); print('SIZE', name, *(f'{v:.4f}' for v in (size[0], size[2], size[1])))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
