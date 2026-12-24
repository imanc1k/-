"""The new water hero: the great shark, the giant whale of the ultimate, the ocean wave, torn sheets of water, a drop. python (with bpy) water_meshes.py OUT.glb PALETTE.png
Up is z, forward is y. Colours are the palette rows 'sea' (black blue to foam), 'flesh' and 'bone' of sculpt.py."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy
from scipy.ndimage import gaussian_filter

OUT, PALETTE = sys.argv[1:3]
mirror = np.diag([-1., 1, 1])


def outwards(m, core):  # turns every triangle away from the nearest point of `core`
    core = np.asarray(core, float).reshape(-1, 3); a, b, c = m.v[m.f].transpose(1, 0, 2); mid = (a + b + c) / 3
    near = core[np.linalg.norm(mid[:, None] - core[None], axis=2).argmin(1)]
    bad = (np.cross(b - a, c - a) * (mid - near)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]
    return m


def fin(sections, tone=(.12, .3), row='sea', knobs=0.):
    """A fin through sections (front edge, back edge, thickness): thick and round in front, thin as a blade behind."""
    rows = []; n = len(sections)
    P = [np.array([np.asarray(s[k], float) for s in sections]) for k in (0, 1)]; th = np.array([s[2] for s in sections])
    fine = np.linspace(0, n - 1, (n - 1) * 4 + 1); at = lambda arr: np.column_stack([np.interp(fine, range(n), arr[:, i]) for i in range(3)])
    lead, back, thick = at(P[0]), at(P[1]), np.interp(fine, range(n), th)
    way = np.gradient((lead + back) / 2, axis=0); v, t = [], []
    for i in range(len(fine)):
        chord = back[i] - lead[i]; side = np.cross(way[i], chord); side /= np.linalg.norm(side) + 1e-9
        front = lead[i] - chord * knobs * max(0, math.sin(i * 2.3))
        for k, w in ((0, 0), (.12, .8), (.35, 1), (.7, .5), (1, 0), (.7, -.5), (.35, -1), (.12, -.8)): v.append(front + (back[i] - front) * k + side * thick[i] * w / 2); t.append(tone[0] + (tone[1] - tone[0]) * k + .06 * math.sin(i * 1.7 + k * 9))
    f = []
    for i in range(len(fine) - 1):
        for k in range(8): m = (k + 1) % 8; a, b = i * 8, i * 8 + 8; f += [(a + k, a + m, b + m), (a + k, b + m, b + k)]
    for i, end in ((0, 0), (len(fine) - 1, 1)):
        for k in range(1, 7): f.append((i * 8, i * 8 + k, i * 8 + k + 1))
    return outwards(Mesh(v, f, np.clip(t, .02, .95), row), (lead + back) / 2)


def tooth(at, way, long, wide, row='bone'): at, way = np.asarray(at, float), np.asarray(way, float); return sweep([at - way * long * .2, at + way * long * .45, at + way * long], (wide, wide * .65, 0), 5, (.6, .85, 1), row, flat=True)


def skin(v, free, belly, seed=3, line=.07):  # dark back, pale belly with a hard wavy border, scars and mottles
    border = smooth(belly - line, belly + line, v[:, 2] + .05 * waves(v * 4, seed)); mottle = waves(v * 11, seed + 1)
    dark = .17 + .07 * waves(v * 3, seed + 2) + .035 * mottle; pale = .72 + .06 * mottle
    scars = np.exp(-(np.abs(waves(v * np.array([7, 2.2, 7]), seed + 5)) / .03) ** 2) * (waves(v * 2.5, seed + 6) > .5) * .16
    return np.clip((pale * (1 - border) + dark * border + scars) * (.45 + .55 * free), .02, .95)


def shark():  # head and body, about 2.2 long, the nose at +y, the tail hangs at y = -.6
    c = Clay((-.62, -.95, -.62), (.62, 1.66, .62), .022)
    c.chain([(0, 1.52, .07), (0, 1.3, .06), (0, .95, .03), (0, .45, 0), (0, -.05, 0), (0, -.5, .03), (0, -.75, .05)], (.055, .15, .27, .37, .39, .27, .19), .1); c.d = gaussian_filter(c.d, 5)
    c.ball((0, 1.05, -.27), (.225, .33, .16), k=.025, cut=True)  # the open mouth
    for s in (-1, 1):
        c.ball((s * .235, 1.12, .07), (.05, .06, .05), k=.02, cut=True); c.rod((s * .13, 1.42, .0), (s * .15, 1.38, .03), .018, k=.01, cut=True)
        for i in range(5): y = .56 - i * .065; c.rod((s * .33, y + .02, -.17), (s * .4, y - .02, .12), .012, .016, .008, cut=True)
    parts = [c.mesh(4200, 'sea', lambda v, free: skin(v, free, -.06))]
    for s in (-1, 1): parts.append(sphere(6, 9, .04, .04, 'sea').move(by=(s * .222, 1.12, .07))); parts.append(sphere(4, 6, .013, 1., 'sea').move(by=(s * .262, 1.14, .09)))
    lining = sphere(7, 12, 1., .3, 'flesh').move(np.diag([.205, .3, .15]), (0, 1.04, -.25)); lining.f = lining.f[:, ::-1]; keep = lining.v[lining.f].mean(1)[:, 2] > -.22; lining.f, lining.flat = lining.f[keep], lining.flat[keep]; parts.append(lining)
    for i in range(17):  # upper teeth, two rows
        a = math.radians(-105 + 210 * i / 16); x, y = .2 * math.sin(a), 1.05 + .3 * math.cos(a)
        parts.append(tooth((x, y, -.175 - .02 * math.cos(a)), (-.15 * math.sin(a), -.12, -1), .085 - .02 * abs(math.sin(a)), .022))
        if i % 2: parts.append(tooth((x * .86, y - .03, -.17), (0, -.35, -.9), .055, .018))
    parts.append(fin([((0, .32, .3), (0, -.2, .3), .09), ((0, .13, .52), (0, -.2, .5), .06), ((0, -.09, .74), (0, -.25, .72), .03), ((0, -.24, .86), (0, -.3, .85), .008)], (.1, .2)))
    for s in (-1, 1):
        parts.append(fin([((s * .27, .42, -.13), (s * .27, .06, -.17), .09), ((s * .62, .22, -.27), (s * .56, -.02, -.29), .05), ((s * .95, -.06, -.42), (s * .86, -.16, -.42), .025), ((s * 1.13, -.28, -.5), (s * 1.09, -.3, -.5), .006)], (.12, .28)))
        parts.append(fin([((s * .12, -.42, -.2), (s * .1, -.6, -.18), .04), ((s * .27, -.62, -.33), (s * .22, -.7, -.32), .01)], (.14, .3)))
    return total(parts)

def shark_tail():  # origin: the hinge
    c = Clay((-.35, -1.2, -.4), (.35, .25, .4), .02); c.chain([(0, .1, 0), (0, -.35, .02), (0, -.75, .05), (0, -.92, .07)], (.235, .15, .07, .05), .06)
    parts = [c.mesh(900, 'sea', lambda v, free: skin(v, free, -.04))]
    parts.append(fin([((0, -.72, .06), (0, -.95, .06), .06), ((0, -.98, .38), (0, -1.12, .3), .04), ((0, -1.27, .72), (0, -1.33, .66), .02), ((0, -1.45, .9), (0, -1.46, .88), .005)], (.1, .2)))
    parts.append(fin([((0, -.72, .06), (0, -.95, .06), .06), ((0, -.93, -.18), (0, -1.05, -.14), .035), ((0, -1.12, -.46), (0, -1.14, -.44), .005)], (.12, .22)))
    parts.append(fin([((0, -.2, .15), (0, -.36, .1), .03), ((0, -.4, .27), (0, -.44, .26), .006)], (.1, .2)))
    return total(parts)

def shark_jaw():  # origin: the hinge at the corners of the mouth; closed it lies along +y
    c = Clay((-.35, -.12, -.3), (.35, .55, .2), .018); c.ball((0, .16, -.03), (.215, .335, .1), k=.03).ball((0, .17, .05), (.17, .29, .1), k=.02, cut=True)
    parts = [c.mesh(800, 'sea', lambda v, free: np.clip(.7 + .06 * waves(v * 9, 4), 0, 1) * (.5 + .5 * free))]
    tongue = sphere(6, 10, 1., .5, 'flesh').move(np.diag([.15, .25, .05]), (0, .15, -.035)); parts.append(tongue)
    for i in range(15): a = math.radians(-100 + 200 * i / 14); parts.append(tooth((.185 * math.sin(a), .16 + .3 * math.cos(a), .01), (-.1 * math.sin(a), -.1, 1), .08 - .02 * abs(math.sin(a)), .02))
    return total(parts)


# The whale: a humpback as old as the sea. Four units long, in the game about 80 studs.
def grooves(x): return .5 + .5 * np.cos(x * 62)

def whale():  # head and body; the tail hangs at y = -1.15, the jaw at y = .42
    c = Clay((-.85, -1.55, -.85), (.85, 2.2, .75), .034)
    c.chain([(0, .75, .02), (0, .2, 0), (0, -.45, .0), (0, -1.0, .06), (0, -1.4, .1)], (.5, .6, .54, .34, .24), .16)
    c.ball((0, 1.2, .2), (.47, .93, .2), k=.12).ball((0, .95, .28), (.2, .85, .17), k=.12); c.d = gaussian_filter(c.d, 4)
    c.ball((0, 1.15, -.22), (.42, .98, .36), k=.03, cut=True)  # the throat
    c.box((0, 1.5, -.55), (.7, .85, .5), .03, k=.03, cut=True)
    for s in (-1, 1): c.ball((s * .5, .52, .02), (.07, .1, .07), k=.05); c.ball((s * .565, .54, .02), (.03, .05, .03), k=.015, cut=True)
    parts = [c.mesh(5200, 'sea', lambda v, free: skin(v, free, -.2 - .1 * smooth(0, -1, v[:, 1]), 8, .05))]
    for s in (-1, 1): parts.append(sphere(6, 9, .036, .03, 'sea').move(by=(s * .555, .54, .02))); parts.append(sphere(4, 6, .011, 1., 'sea').move(by=(s * .586, .555, .035)))
    deep = sphere(9, 16, 1., .2, 'flesh'); deep.uv[:, 0] = .02 + .5 * smooth(-.2, .8, deep.v[:, 1]); deep = deep.move(np.diag([.41, .96, .35]), (0, 1.15, -.215)); deep.f = deep.f[:, ::-1]
    keep = deep.v[deep.f].mean(1)[:, 2] > -.1; deep.f, deep.flat = deep.f[keep], deep.flat[keep]; parts.append(deep)
    dice = np.random.default_rng(5)
    for i in range(110):  # baleen: hundreds of dark blades, pale and frayed at the ends
        a = math.radians(-128 + 256 * i / 109); x, y = .395 * math.sin(a), 1.18 + .87 * math.cos(a) * (1 if abs(a) < 1.57 else .9); long = .2 + .1 * abs(math.sin(a)) + dice.uniform(-.045, .045)
        way = np.array((math.cos(a), -math.sin(a), 0)) * .0125; at = np.array((x, y, .1)); q = [at - way, at + way, at + way * .8 + (0, 0, -long * .7), at - way * .8 + (0, 0, -long * .7), at + (-.1 * x, 0, -long)]
        for flip in (0, 1): f = [(0, 1, 2), (0, 2, 3), (3, 2, 4)]; parts.append(Mesh(q, f if flip else [t[::-1] for t in f], (.12, .12, .42, .42, .75), 'sea', flat=True))
    for i in range(26):  # knobs and barnacles on the head
        a, y = dice.uniform(-1.15, 1.15), dice.uniform(.95, 2.0); x = .43 * math.sin(a) * math.sqrt(max(1 - ((y - 1.2) / .95) ** 2, .02)); z = .2 + .2 * math.cos(a) * math.sqrt(max(1 - ((y - 1.2) / .95) ** 2, .02)) + .1 * math.exp(-(x / .16) ** 2) * max(1 - ((y - .95) / .85) ** 2, 0) ** .5 - .035
        parts.append(sphere(4, 7, dice.uniform(.02, .04), dice.choice((.25, .3, .62)), 'sea').move(by=(x, y, z)))
    parts.append(fin([((0, -.45, .5), (0, -.85, .42), .1), ((0, -.72, .66), (0, -.9, .58), .05), ((0, -.86, .72), (0, -.93, .7), .01)], (.12, .2)))
    return total(parts)

def whale_jaw():  # origin: the hinge; a scoop with deep pleats
    c = Clay((-.62, -.5, -.72), (.62, 1.8, .3), .032); c.ball((0, .72, -.02), (.47, 1.0, .44), k=.03).ball((0, .1, -.12), (.46, .55, .4), k=.12)
    c.box((0, .7, .5), (.8, 1.6, .5), .01, k=.02, cut=True); c.ball((0, .78, .04), (.4, .9, .36), k=.02, cut=True)
    side = np.arctan2(c.p[..., 0], -c.p[..., 2] + .02); c.d = c.d + .013 * np.cos(side * 24) * smooth(.05, -.12, c.p[..., 2])
    parts = [c.mesh(5000, 'sea', lambda v, free: np.clip((.62 + .1 * waves(v * 3, 2) - .3 * smooth(-.12, .02, v[:, 2]) - .22 * (.5 + .5 * np.cos(np.arctan2(v[:, 0], -v[:, 2] + .02) * 24)) * (v[:, 2] < -.08)) * (.6 + .4 * free), .03, .95))]
    parts.append(sphere(8, 14, 1., .42, 'flesh').move(np.diag([.33, .78, .13]), (0, .72, -.27)))
    return total(parts)

def whale_tail():  # origin: the hinge
    c = Clay((-.5, -1.35, -.45), (.5, .4, .45), .03); c.chain([(0, .15, 0), (0, -.35, .0), (0, -.8, .01), (0, -1.15, .02)], (.29, .2, .115, .07), .1); c.d = gaussian_filter(c.d, 3)
    parts = [c.mesh(900, 'sea', lambda v, free: skin(v, free, -.1, 8))]
    for s in (-1, 1): parts.append(fin([((s * .0, -.88, .02), (s * .0, -1.3, .02), .09), ((s * .32, -.98, .03), (s * .3, -1.45, .03), .07), ((s * .72, -1.24, .06), (s * .64, -1.55, .06), .045), ((s * 1.02, -1.56, .1), (s * .95, -1.66, .1), .02), ((s * 1.12, -1.74, .12), (s * 1.1, -1.75, .12), .005)], (.1, .3)))
    return total(parts)

def whale_fin():  # origin: the shoulder, reaches out to +x
    return fin([((0, .2, 0), (0, -.22, 0), .13), ((.4, .2, -.03), (.42, -.2, -.03), .1), ((.85, .04, -.08), (.86, -.27, -.08), .07), ((1.25, -.2, -.14), (1.2, -.42, -.14), .04), ((1.5, -.45, -.18), (1.46, -.52, -.18), .008)], (.15, .75), knobs=.12)


def sheet(point, across, high, tone, closed=False):  # a skin of water seen from both sides
    v, t, f = [], [], []
    for i in range(across + 1):
        for j in range(high + 1): v.append(point(i / across, j / high)); t.append(tone(i / across, j / high))
    for i in range(across):
        for j in range(high): a, b = i * (high + 1) + j, (i + 1) * (high + 1) + j; f += [(a, b, b + 1), (a, b + 1, a + 1)]
    a = Mesh(v, f, np.clip(t, .03, 1), 'sea'); return a + Mesh(v, [q[::-1] for q in f], np.clip(np.array(t) * .92, .03, 1), 'sea')

def beads(points, sizes, tones): return [sphere(5, 7, s, t, 'sea').move(np.diag([.85, .85, 1.25]), p) for p, s, t in zip(points, sizes, tones)]

def ocean():  # the wave of the ultimate, 4 wide, 1 high; it rolls to +y, the lip hangs over
    r = np.random.default_rng(2); profile = [(-1.5, 0), (-1.0, .1), (-.62, .32), (-.34, .62), (-.12, .86), (.1, .97), (.3, .96), (.44, .86), (.5, .72)]; inner = [(.5, .72), (.38, .8), (.2, .8), (.08, .68), (.02, .5), (.05, .3), (.16, .12), (.34, 0)]
    whole = np.array(profile + inner[1:], float); s = np.linspace(0, len(whole) - 1, 46); path = np.column_stack([np.interp(s, range(len(whole)), whole[:, i]) for i in (0, 1)])
    for _ in range(3): path[1:-1] = (path[:-2] + 2 * path[1:-1] + path[2:]) / 4
    lip = np.exp(-((np.arange(46) - 23.5) / 2.6) ** 2); n = 80; hang = np.convolve(r.uniform(0, 1, n + 9), np.ones(3) / 3, 'same')[4:n + 5]
    v, t, f = [], [], []
    for i in range(n + 1):
        x = -2 + 4 * i / n; tall = 1 - .22 * abs(x / 2) ** 2.5 + .035 * math.sin(x * 3.1 + 1); push = .1 * math.sin(x * 2.2) - .3 * abs(x / 2) ** 2
        for j in range(46):
            y, z = path[j]; rough = .014 * math.sin(x * 17 + j * .6) + .02 * math.sin(x * 6 + j * .25); v.append((x, y * (1 if j > 8 else 1) + push + rough + .1 * lip[j] * hang[i], z * tall + rough * .6 - .13 * lip[j] * hang[i]))
            streak = .5 + .5 * math.sin(x * 21 + 2.2 * math.sin(x * 3) + j * .1); t.append(np.clip(.1 + .16 * z + .13 * streak * (.3 + z) + .75 * lip[j] ** .7 * (.65 + .35 * hang[i]) + (.45 * streak ** 6 * z if j > 26 else 0) + .5 * smooth(41, 45, j), .02, 1))
    for i in range(n):
        for j in range(45): a, b = i * 46 + j, (i + 1) * 46 + j; f += [(a, b, b + 1), (a, b + 1, a + 1)]
    m = Mesh(v, f, t, 'sea'); a, b, c = m.v[m.f[20:22]].transpose(1, 0, 2)
    if np.cross(b - a, c - a)[0][2] < 0: m.f = m.f[:, ::-1]
    x = r.uniform(-1.9, 1.9, 60); return total([m] + beads([(a, .5 + .35 * r.uniform(-.4, 1), .78 + r.uniform(-.3, .3)) for a in x], r.uniform(.008, .025, 60), r.uniform(.7, 1, 60)))

def drop():  # hangs in the air, 1 high
    v = [(0, 0, .62)]; t = [1.]; f = []; rings = [(.02, .5), (.07, .33), (.15, .1), (.215, -.08), (.225, -.2), (.16, -.31), (.07, -.37)]; n = 9
    for rad, z in rings:
        for j in range(n): a = 2 * math.pi * j / n; v.append((rad * math.cos(a), rad * math.sin(a), z)); t.append(np.clip(.4 + 1.1 * max(math.cos(a - 1), 0) ** 3 * (z > -.15) + .5 * (z < -.28), 0, 1))
    v.append((0, 0, -.385)); t.append(.8)
    for j in range(n):
        m = (j + 1) % n; f.append((0, 1 + j, 1 + m)); e = 1 + (len(rings) - 1) * n; f.append((e + j, len(v) - 1, e + m))
        for i in range(len(rings) - 1): a, b = 1 + i * n, 1 + (i + 1) * n; f += [(a + j, b + j, b + m), (a + j, b + m, a + m)]
    return outwards(Mesh(v, f, t, 'sea'), (0, 0, 0))


PARTS = {'SeaShark': shark, 'SeaSharkTail': shark_tail, 'SeaSharkJaw': shark_jaw, 'WhaleBody': whale, 'WhaleJaw': whale_jaw, 'WhaleTail': whale_tail, 'WhaleFin': whale_fin, 'WhaleFinL': lambda: whale_fin().move(mirror),
         'OceanWave': ocean, 'SeaDrop': drop}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 5
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({mid[0]:.3f}, {mid[2]:.3f}, {-mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
