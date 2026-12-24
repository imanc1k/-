"""The new hero of light: porcelain armour mended with gold, splinters of a halo, feathers of coloured glass, a prism, the great scales, a church window, a sword. python (with bpy) dawn_meshes.py OUT.glb PALETTE.png [PREVIEW]
Up is z, forward is y. Palette rows of sculpt.py: 'porcelain', 'gold', and three of glass: 'dawn' (warm), 'dusk' (cool), 'stained' (every hue once)."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]


def glaze(seed, lift=0.):  # white with a grey violet shadow in the folds
    def tone(v, free): return np.clip(.6 + lift + .22 * smooth(-.8, .8, v[:, 2] / max(np.abs(v[:, 2]).max(), .01)) + .04 * waves(v * 5, seed) + .16 * smooth(.7, 1., free) - .5 * smooth(.55, .2, free), .03, .97)
    return tone
def gilt(points, thick, sides=5, tone=.62, squash=None): n = len(points); return sweep(points, np.broadcast_to(thick, n), sides, tone, 'gold', squash=squash)
def crooked(a, b, n, shake, seed):  # a crack between two places of a plane
    r = np.random.default_rng(seed); a, b = np.array(a, float), np.array(b, float); way = b - a; off = np.array([-way[1], way[0]]); k = np.linspace(0, 1, n)
    return [a + way * t + off * (r.uniform(-shake, shake) if 0 < t < 1 else 0) for t in k]
def mended(c, start, lines, thick=.017, deep=3.):  # golden seams that lie on the front of a body of clay. lines: rows of (x, z)
    out = None; y = np.linspace(start, start - deep, 160)
    for line in lines:
        q = []
        for x, z in line:
            d = c.value(np.column_stack([np.full(160, x), y, np.full(160, z)])); hit = np.nonzero(d < .004)[0]
            if len(hit): q.append((x, y[hit[0]], z))
        if len(q) > 1:
            t = np.full(len(q), thick); t[-1] *= .3; m = gilt(q, t, 4, .72); out = m if out is None else out + m
    return out
def slab(poly, thick, tone, row, at=0.):  # a pane: corners (x, z) in turn, flat, looks along y
    p = np.array(poly, float); n = len(p); mid = p.mean(0); area = sum(p[i][0] * p[(i + 1) % n][1] - p[(i + 1) % n][0] * p[i][1] for i in range(n))
    if area < 0: p = p[::-1]
    v = [(x, at + s * thick / 2, z) for s in (1, -1) for x, z in p] + [(mid[0], at + thick * .8, mid[1]), (mid[0], at - thick * .8, mid[1])]; f = []
    for i in range(n): j = (i + 1) % n; f += [(j, i, 2 * n), (n + i, n + j, 2 * n + 1), (i, j, n + j), (i, n + j, n + i)]
    t = np.r_[np.full(2 * n, tone - .035), np.full(2, tone + .035)] if np.ndim(tone) == 0 else np.r_[tone, tone, np.full(2, np.mean(tone))]
    return Mesh(v, f, t, row).split(0)


def plate():  # a breastplate, the body in it is 2 wide, 1 deep and 1.7 high
    c = Clay((-1.35, -.95, -1.05), (1.35, 1.05, 1.1), .036); p = np.abs(c.p) * (1, 1, 1); x, y, z = c.p[..., 0], c.p[..., 1], c.p[..., 2]
    waist = 1 - .1 * smooth(.1, -.9, z); bulge = .1 * np.exp(-((np.abs(x) - .42) / .36) ** 2 - ((z - .3) / .34) ** 2) + .05 * np.exp(-(x / .1) ** 2)
    q = np.stack([np.maximum(np.abs(x) - .78 * waist, 0), np.maximum(np.abs(y) - .28 - np.where(y > 0, bulge, 0), 0)], -1); r = np.linalg.norm(q, axis=-1)
    shell = np.abs(r - .32) - .045
    low = z + .82 - .2 * np.abs(x) * (y > -9) + .1 * np.exp(-(x / .2) ** 2); top = .8 - .42 * np.exp(-(x / .34) ** 2) * (y > 0) - .12 * np.exp(-(x / .5) ** 2) - z
    arm = np.hypot(y, z - .5) - .5; arm = np.where(np.abs(x) > .7, arm, 9)
    edge = np.minimum(np.minimum(low, top), arm); d = np.maximum(shell, -edge)
    lip = np.maximum(np.abs(r - .335) - .07, np.abs(edge - .03) - .035)
    c.d = d.astype(np.float32); m = c.mesh(1500, 'porcelain', glaze(3))
    g = Clay((-1.35, -.95, -1.05), (1.35, 1.05, 1.1), .036); g.d = lip.astype(np.float32); m = m + g.mesh(900, 'gold', .55)
    lines = [crooked((-.1, .3), (-.86, -.42), 9, .1, 4), crooked((-.46, -.02), (-.3, -.66), 7, .13, 9), crooked((.12, .14), (.84, .16), 8, .12, 6), crooked((.42, .13), (.6, -.5), 7, .12, 12), crooked((-.05, .1), (.1, -.7), 8, .1, 17)]
    m = m + mended(c, 1., lines, .02, 1.1)
    heart = c.value(np.array([[0, .7, 0]])); m = m + slab([(0, .3), (.1, .1), (0, -.16), (-.1, .1)], .07, .62, 'dawn', .72)
    return m


def pauldron():  # shoulder: three smooth petals over each other, the outside looks along +y, up is z; about 1.4 wide
    c = Clay((-.98, -.8, -.95), (.98, 1.1, 1.), .032); p = c.p; d, g = np.full(c.d.shape, 9., np.float32), np.full(c.d.shape, 9., np.float32)
    for i, (low, r0, lift) in enumerate(((.02, .66, .3), (-.34, .72, .06), (-.7, .74, -.2))):
        q = p - np.array([0, .02 + .05 * i, lift - .3], np.float32); rad = np.sqrt((q[..., 0] / 1.02) ** 2 + (q[..., 1] / .95) ** 2 + (q[..., 2] / .94) ** 2)
        point = p[..., 2] - low + .3 * (1 - np.minimum(np.abs(p[..., 0]) / .62, 1) ** 1.6); side = q[..., 1] - .04 - .14 * np.abs(q[..., 0]); top = p[..., 2] - low - .56
        shell = np.maximum(np.maximum(np.abs(rad - r0) - .042, -np.minimum(point, side)), top if i else -9)
        d = np.minimum(d, shell); g = np.minimum(g, np.maximum(np.maximum(np.abs(rad - r0 - .012) - .055, np.abs(np.minimum(point, side) - .022) - .03), top if i else -9))
    c.d = d; m = c.mesh(1100, 'porcelain', glaze(8)); c.d = g; m = m + c.mesh(700, 'gold', .55); c.d = d
    m = m + mended(c, 1.05, [crooked((-.1, .62), (.34, .2), 7, .14, 3), crooked((.12, .44), (-.36, .16), 6, .13, 5), crooked((-.4, -.12), (.0, -.4), 6, .12, 8)], .018, 1.)
    for x, h, w in ((-.3, .42, .075), (0, .74, .1), (.3, .42, .075)): m = m + sweep([(x, .36, .36), (x * 1.2, .44, .42 + h * .4), (x * 1.35, .3, .4 + h)], (w, w * .8, 0), 4, (.55, .75, .95), 'porcelain', flat=True, squash=[(1, .4)] * 3)
    return m


def bracer():  # round an arm that runs along z (radius 1), 2 high; its back looks along +y, a blade of glass stands on it
    c = Clay((-1.4, -1.4, -1.2), (1.4, 1.5, 1.4), .045); p = c.p; a = np.arctan2(p[..., 0], p[..., 1]); rad = np.hypot(p[..., 0], p[..., 1]); z = p[..., 2]; wide = 1.03 + .1 * z
    high = .72 + .5 * np.exp(-(a / .5) ** 2); low = -.86 - .16 * np.exp(-(a / .6) ** 2); edge = np.minimum(high - z, z - low)
    d = np.maximum(np.abs(rad - wide - .06 * np.exp(-(a / .12) ** 2)) - .06, -edge); c.d = d.astype(np.float32); m = c.mesh(800, 'porcelain', glaze(5)); body = c.d
    c.d = np.maximum(np.abs(rad - wide - .02) - .085, np.abs(edge - .04) - .05).astype(np.float32); m = m + c.mesh(500, 'gold', .55); c.d = body
    m = m + mended(c, 1.45, [crooked((-.1, .6), (.6, -.1), 7, .13, 2), crooked((.2, .1), (-.5, -.6), 7, .13, 7)], .028, 1.4)
    return m + slab([(-.0, 1.2), (.13, .4), (0, -.6), (-.13, .4)], .16, .55, 'dawn', 1.14)


def splinter():  # of the broken halo: 1 long, stands on its blunt end
    m = sweep([(0, 0, -.5), (.02, 0, -.34), (-.03, 0, .06), (0, 0, .5)], (.05, .13, .1, 0), 4, (.5, .7, .85, 1), 'gold', flat=True, squash=[(1, .42)] * 4)
    return m


def feather(row, seed):  # 1 long, its root at 0, panes of glass on both sides of a golden quill, flat, looks along y
    r = np.random.default_rng(seed); n = 7; k = np.linspace(.1, .97, n + 1); bend = lambda t: .05 * math.sin(t * 2.6); m = None
    wide = lambda t: .135 * (np.clip(t * 5, 0, 1) ** .6) * (1 - np.clip((t - .55) / .5, 0, 1) ** 1.7)
    for s in (-1, 1):
        for i in range(n):
            a, b = k[i] + .006, k[i + 1] - .008; drop = .1; w0, w1 = wide(a) * (1.1 if s > 0 else .85), wide(b) * (1.1 if s > 0 else .85)
            poly = [(bend(a) + s * .006, a), (bend(a) + s * w0, a + drop * .8), (bend(b) + s * w1, b + drop * (.9 if i < n - 1 else .3)), (bend(b) + s * .006, b)]
            tone = .9 - .78 * (i + .5) / n + r.uniform(-.05, .05); q = slab(poly, .016, float(np.clip(tone, .06, .94)), row); m = q if m is None else m + q
    q = [(bend(t), 0, t) for t in np.linspace(0, .99, 9)]; return m + gilt(q, np.linspace(.017, .003, 9), 5, .7)


def prism():  # three sides, 1 high round the middle, golden caps and edges
    a = [math.pi / 2 + 2 * math.pi * i / 3 for i in range(3)]; c = np.array([(math.cos(t), math.sin(t)) for t in a]) * .3; m = None
    for i in range(3):
        p, q = c[i], c[(i + 1) % 3]
        for j in range(4):
            z0, z1 = -.42 + .21 * j, -.42 + .21 * (j + 1); v = [(*p, z0), (*q, z0), (*q, z1), (*p, z1)]; t = (.7 + .06 * i, .84, .95 - .1 * i, .8); w = Mesh(v, [(0, 1, 2), (0, 2, 3)], t, 'dusk').split(0); m = w if m is None else m + w
        m = m + gilt([(*p, -.44), (*p, .44)], .016, 5, .75)
    for s in (-1, 1): m = m + sweep([(0, 0, s * .5), (0, 0, s * .475), (0, 0, s * .43), (0, 0, s * .42)], (.1, .3, .345, .3), 3, (.9, .7, .6, .5), 'gold', flat=True).move(turn(z=-90))
    return m


def post():  # the middle of the scales: a blade that hangs point down, 1 high, the beam turns at 0
    m = sweep([(0, 0, -.62), (0, 0, -.3), (0, 0, -.06), (0, 0, .06)], (0, .055, .07, .05), 4, (.5, .7, .85, .8), 'porcelain', flat=True, squash=[(1, .4)] * 4)
    m = m + sweep([(0, 0, .05), (0, 0, .12), (0, 0, .38)], (.05, .07, 0), 4, (.5, .7, 1), 'gold', flat=True, squash=[(1, .4)] * 3)
    for s in (-1, 1):
        for h, w in ((.3, .2), (.2, .26), (.1, .28)): m = m + sweep([(s * .03, 0, .06), (s * w * .55, 0, .06 + h * .25), (s * w, 0, .08 + h)], (.026, .03, 0), 4, (.5, .7, .95), 'gold', flat=True, squash=[(1, .4)] * 3)
    return m + slab([(0, .09), (.065, 0), (0, -.09), (-.065, 0)], .09, .5, 'dawn')


def beam():  # 1 long from side to side, turns round its middle, its ends curl up
    q = np.linspace(-1, 1, 23); p = [(x * .5, 0, .05 * math.cos(x * math.pi) + .035 * abs(x) ** 6 - .05) for x in q]; m = sweep(p, .014 + .02 * (1 - np.abs(q)) + .008 * np.abs(np.sin(q * 9)), 6, .62 + .2 * np.abs(np.sin(q * 9)), 'gold', flat=True)
    for s in (-1, 1):
        for a in (.16, .3): m = m + sweep([(s * a, 0, .0), (s * (a + .05), 0, .07), (s * (a + .12), 0, .085)], (.012, .01, 0), 4, (.5, .7, .95), 'gold', flat=True)
        m = m + sweep([(s * .5, 0, -.07), (s * .5, 0, -.09), (s * .5, 0, -.115)], (.004, .018, .004), 6, .8, 'gold')
    return m


def pan():  # hangs from 0 on three chains, the dish is 1 wide and 1.05 below
    q = np.linspace(0, 1, 7); m = None; n = 24; prof = [(.02, -1.13), (.3, -1.1), (.44, -1.03), (.5, -.96), (.515, -.945), (.47, -.97), (.3, -1.05), (.02, -1.075)]
    v = [(r * math.cos(2 * math.pi * j / n), r * math.sin(2 * math.pi * j / n), z) for r, z in prof for j in range(n)]; f = []
    for i in range(len(prof) - 1):
        for j in range(n): a, b, c, d = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; f += [(a, b, c), (a, c, d)]
    m = Mesh(v, f, np.repeat([.35, .5, .62, .85, .95, .7, .55, .5], n), 'gold')
    for i in range(3):
        a = 2 * math.pi * (i + .25) / 3; e = np.array([.49 * math.cos(a), .49 * math.sin(a), -.95])
        for j in range(11): u, w = e * (j / 11), e * ((j + .82) / 11); m = m + sweep([u, (u + w) / 2, w], (.004, .015, .004), 4, .62 + .2 * (j % 2), 'gold', flat=True)
        m = m + sweep([e * 1.0 + (0, 0, -.02), e * 1.02 + (0, 0, -.14)], (.03, 0), 4, (.8, 1), 'gold', flat=True)
    return m


ARCH = .5  # half of its width; it stands on 0, the arch begins at .75 and ends in a point at 1.5
def rim(a, mid=(0, .72)):  # how far it is from the middle to the edge of the window
    d = np.array([math.cos(a), math.sin(a)]); lo, hi = 0., 2.
    def inside(x, z): return 0 < z and abs(x) < ARCH and (z < .75 or math.hypot(abs(x) + .3125, z - .75) < .8125)
    for _ in range(40): t = (lo + hi) / 2; lo, hi = (t, hi) if inside(mid[0] + d[0] * t, mid[1] + d[1] * t) else (lo, t)
    return lo
def window():
    panes, lead, mid = None, None, np.array([0, .72]); count = 12; r = np.random.default_rng(6); angles = [2 * math.pi * (i + .5) / count for i in range(count)]; corners = [math.atan2(-.72, s * .5) % (2 * math.pi) for s in (1, -1)]
    at = lambda a, k: mid + np.array([math.cos(a), math.sin(a)]) * (max(k * rim(a), 0))
    tone = lambda i: (int(i) % 8) / 7
    panes = slab([mid + .1 * np.array([math.cos(a), math.sin(a)]) for a in angles], .03, tone(2), 'stained')
    for i in range(count):
        a, b = angles[i], angles[i] + 2 * math.pi / count; steps = sorted([a, b, (a + b) / 2] + [c + 2 * math.pi * k for c in corners for k in (0, 1) if a < c + 2 * math.pi * k < b])
        cut = .42 + .12 * (i % 2)
        for lo, hi, t in ((None, cut, i * 5 + 1), (cut, .97, i * 3 + 4)):
            inner = [mid + .11 * np.array([math.cos(x), math.sin(x)]) for x in (a, b)] if lo is None else [at(x, lo + .02) for x in steps]; outer = [at(x, hi) for x in steps]
            panes = panes + slab(inner + outer[::-1], .03, tone(t), 'stained')
        q = [(*x,) for x in (mid + .1 * np.array([math.cos(a), math.sin(a)]), at(a, .5), at(a, 1))]; m = gilt([(x, 0, z) for x, z in q], (.013, .012, .012), 4, .6); lead = m if lead is None else lead + m
        q = [at(x, cut + .01) for x in steps]; lead = lead + gilt([(x, 0, z) for x, z in q], .011, 4, .6); q = [mid + .105 * np.array([math.cos(x), math.sin(x)]) for x in (a, b)]; lead = lead + gilt([(x, 0, z) for x, z in q], .013, 4, .75)
    edge = [(-ARCH, 0), (-ARCH, .75)] + [(-ARCH + ARCH * k, .75 + math.sqrt(max(.8125 ** 2 - (.3125 + ARCH * (1 - k)) ** 2, 0))) for k in np.linspace(.12, 1, 8)]; edge = edge + [(-x, z) for x, z in edge[-2::-1]]
    e = [(x * 1.03, 0, z) for x, z in edge]; lead = lead + sweep(e, [.036] * len(e), 6, .5, 'gold', flat=True) + sweep([(x * 1.09, 0, z * 1.012 + .01) for x, _, z in e], [.03] * len(e), 6, .75, 'porcelain', flat=True) + sweep([(-.6, 0, 0), (.6, 0, 0)], [.05, .05], 6, .7, 'porcelain', flat=True)
    lead = lead + sweep([(0, 0, 1.5), (0, 0, 1.56), (0, 0, 1.8)], (.03, .06, 0), 4, (.6, .8, 1), 'gold', flat=True, squash=[(1, .5)] * 3)
    return panes, lead


def sword():  # the hand is at 0, the point at 1 along z, narrow; its flat side looks along y
    m = sweep([(0, 0, .06), (0, 0, .1), (0, 0, .8), (0, 0, 1)], (.018, .03, .021, 0), 4, (.55, .72, .88, 1), 'porcelain', flat=True, squash=[(1, .3)] * 4)
    q = crooked((0, .1), (.0, .86), 15, .012, 4); m = m + gilt([(x, .0, z) for x, z in q], np.linspace(.0095, .003, 15), 4, .8, [(.6, 1)] * 15)
    for s in (-1, 1):
        for h, w in ((.1, .055), (.05, .085), (0., .1)): m = m + sweep([(0, 0, .045), (s * w * .6, 0, .05 + h * .3), (s * w, 0, .06 + h)], (.012, .013, 0), 4, (.45, .65, .95), 'gold', flat=True, squash=[(1, .5)] * 3)
    m = m + sweep([(0, 0, .05), (0, 0, -.1)], (.0105, .0105), 6, (.3, .4), 'dusk', flat=True)
    for z in (-.08, -.04, 0, .04): m = m + sweep([(0, 0, z - .005), (0, 0, z + .005)], (.0135, .0135), 6, .6, 'gold', flat=True)
    return m + sweep([(0, 0, -.1), (0, 0, -.115), (0, 0, -.15)], (.01, .02, 0), 4, (.6, .8, 1), 'gold', flat=True)


def chip(): return slab([(-.5, -.28), (.42, -.5), (.5, .1), (-.06, .5)], .14, .85, 'porcelain')  # a piece of broken glass; the game gives it its colour


GLASS = window()
PARTS = {'DawnPlate': plate, 'DawnPauldron': pauldron, 'DawnBracer': bracer, 'DawnSplinter': splinter, 'DawnFeatherA': lambda: feather('dawn', 2), 'DawnFeatherB': lambda: feather('dusk', 5), 'DawnPrism': prism, 'DawnPost': post, 'DawnBeam': beam, 'DawnPan': pan, 'DawnFrame': lambda: GLASS[1], 'DawnGlass': lambda: GLASS[0], 'DawnSword': sword, 'DawnChip': chip}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 2.4
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2; size = high - low
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),'); print('SIZE', name, len(m.f), *(f'{v:.4f}' for v in (size[0], size[2], size[1])))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
    if len(sys.argv) > 3:  # a look at all of them
        from mathutils import Vector
        s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 8; s.cycles.use_denoising = False; s.render.resolution_x, s.render.resolution_y = 2000, 420
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 34
        sun = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sun.data.energy = 3; sun.rotation_euler = (math.radians(-50), math.radians(25), 0); s.collection.objects.link(sun)
        s.world = bpy.data.worlds.new('w'); s.world.color = (.25, .27, .32); s.view_settings.view_transform = 'Standard'
        cam.location = (15.6 - 4, 40, 8); cam.rotation_euler = (Vector((15.6, 0, .2)) - cam.location).to_track_quat('-Z', 'Y').to_euler(); s.render.filepath = sys.argv[3]; bpy.ops.render.render(write_still=True)
