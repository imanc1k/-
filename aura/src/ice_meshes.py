"""The new ice hero: his armour, the wave he rides, spears, mirrors, the giant ball, the great sword, tombs. python (with bpy) ice_meshes.py OUT.glb PALETTE.png
Up is z, forward is y. Everything is cut ice out of the palette row 'ice' of sculpt.py: dark at the root, white at the tips, every facet with a tone of its own."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)


def gem(foot, tip, wide, dice, n=6, tones=(.1, .34, .6, .97), flat=1., shake=.13, out=None):
    """One crystal: a prism that swells a little and ends in a point. `flat` squeezes it along `out`."""
    foot, tip = np.asarray(foot, float), np.asarray(tip, float)
    axis = unit(tip - foot); long = np.linalg.norm(tip - foot)
    side = np.cross(axis, out if out is not None else ((0, 1, .1) if abs(axis[1]) < .9 else (1, 0, .1))); side = unit(side); up = np.cross(axis, side)
    start = 0 if out is not None else dice.uniform(0, 6)
    corner = [(start + 2 * math.pi * (j + dice.uniform(-.15, .15)) / n, dice.uniform(.85, 1.12)) for j in range(n)]
    shoulder = dice.uniform(.56, .74)
    rings = []
    for k, (h, r) in enumerate(((0, .72), (.2, 1.), (shoulder, .74))):
        rings.append([foot + axis * long * (h + dice.uniform(-.05, .05) * (k > 0)) + (side * math.cos(a) + up * math.sin(a) * flat) * wide * r * s for a, s in corner])
    v, f, t = [], [], []
    for j in range(n):
        own = dice.uniform(-shake, shake); m = (j + 1) % n
        for k in range(2):
            b = len(v); v += [rings[k][j], rings[k][m], rings[k + 1][m], rings[k + 1][j]]; t += [tones[k] + own, tones[k] + own, tones[k + 1] + own, tones[k + 1] + own]
            f += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
        b = len(v); v += [rings[2][j], rings[2][m], tip]; t += [tones[2] + own, tones[2] + own, tones[3]]; f.append((b, b + 1, b + 2))
    return outwards(Mesh(v, f, np.clip(t, 0, 1), 'ice', flat=True), (foot + tip) / 2, axis)

def outwards(m, middle, axis=None):
    a, b, c = m.v[m.f].transpose(1, 0, 2); away = (a + b + c) / 3 - middle
    if axis is not None: away = away - (away @ axis)[:, None] * axis
    bad = (np.cross(b - a, c - a) * away).sum(1) < 0
    m.f[bad] = m.f[bad][:, ::-1]
    return m


def pauldron():  # sits on a shoulder, outwards is x; front and back alike, so half a turn makes the other shoulder of it
    dice, parts = np.random.default_rng(3), []
    for i, (z, r, w) in enumerate(((-.2, .5, .25), (.0, .56, .3), (.17, .5, .3))):  # plates that overlap like tiles
        for a in (-46, 0, 46):
            o = np.array((math.cos(math.radians(a)), math.sin(math.radians(a)) * .9, 0))
            parts.append(gem(o * r * .5 + (0, 0, z + .22), o * (r + .1) + (0, 0, z - .24), w * .85, dice, 5, (.3, .46, .66, .95), .4, out=o + (0, 0, .5)))
    for a, lean, h, w in ((0, .62, 1.05, .17), (-34, .7, .8, .14), (34, .7, .82, .14), (-70, .75, .56, .11), (70, .75, .56, .11), (-12, .3, .62, .12), (14, .28, .6, .11)):
        o = np.array((math.cos(math.radians(a)) * lean, math.sin(math.radians(a)) * lean, 1.)); o = unit(o)
        foot = np.array((.16, .12 * math.sin(math.radians(a)), .12))
        parts.append(gem(foot, foot + o * h, w, dice))
    return total(parts)

def gauntlet():  # round a forearm: the wrist is at z = -.5, the elbow at .5, the long blade stands off to x
    dice, parts = np.random.default_rng(8), []
    for ring_, z in enumerate((-.42, -.16, .1)):
        for i in range(6):
            a = 2 * math.pi * (i + .5 * (ring_ % 2)) / 6; o = np.array((math.cos(a), math.sin(a), 0))
            parts.append(gem(o * .3 + (0, 0, z - .1), o * (.46 + .05 * ring_) + (0, 0, z + .42), .17, dice, 5, (.22, .4, .62, .95), .42, out=o))
    for z, h, w in ((-.2, 1.05, .13), (-.36, .7, .11), (.08, .72, .11)): parts.append(gem((.26, 0, z), (.66 + .12 * h, 0, z + h), w, dice, 5, flat=.6, out=(0, 1, 0)))
    return total(parts)

def crown():  # round a head, the front is y
    dice, parts = np.random.default_rng(5), []
    n = 13
    for i in range(n):
        a = 2 * math.pi * i / n; o = np.array((math.sin(a), math.cos(a), 0)); front = (1 + math.cos(a)) / 2
        h = (.34 + .62 * front ** 2.2) * (1 if i % 2 == 0 else .68) + (.12 if i == 0 else 0)
        parts.append(gem(o * .47 - (0, 0, .1), o * (.56 + .1 * h) + (0, 0, h), .105 if i % 2 == 0 else .085, dice, 5, (.24, .42, .64, 1), .62, out=o))
    parts.append(sweep([(math.sin(a) * .49, math.cos(a) * .49, .0) for a in np.linspace(0, 2 * math.pi, 27)], [.05] * 27, 5, .55, 'ice', flat=True))
    o = np.array((0, .575, .1)); parts.append(outwards(Mesh([o + (0, .05, 0), o + (0, 0, .13), o + (.075, 0, 0), o - (0, 0, .13), o - (.075, 0, 0), o - (0, .05, 0)], [(0, 1, 2), (0, 2, 3), (0, 3, 4), (0, 4, 1), (5, 1, 2), (5, 2, 3), (5, 3, 4), (5, 4, 1)], [.1, .3, .05, .2, .12, .1], 'ice', flat=True), o))
    return total(parts)

def wave():  # a breaker that froze while it was breaking: he stands on its back, (0, -.1, .8)
    dice, parts = np.random.default_rng(11), []
    side = [(-1.25, 0), (-.95, .17), (-.66, .4), (-.38, .63), (-.12, .79), (.1, .86), (.3, .86), (.47, .78), (.58, .64), (.61, .5), (.5, .58), (.36, .62), (.22, .55), (.13, .4), (.13, .22), (.24, .08), (.42, 0)]
    tone = [.2, .3, .42, .56, .74, .9, 1., 1., .96, .92, .6, .42, .3, .22, .18, .2, .34]
    NX, NP = 25, len(side); v = np.zeros((NX, NP, 3)); t = np.zeros((NX, NP))
    for i, x in enumerate(np.linspace(-1, 1, NX)):
        k = 1 - .62 * abs(x) ** 2.4; back = .5 * abs(x) ** 2
        for j, (y, z) in enumerate(side):
            wob = .035 * math.sin(i * 1.9 + j * .8) + .03 * dice.normal()
            v[i, j] = (x + .03 * dice.normal() * (0 < i < NX - 1), y * (.55 + .45 * k) - back + wob * (0 < j < NP - 1), z * k * (1 + (.07 * math.sin(i * 2.6) + .04 * dice.normal()) * (z > .3)))
            t[i, j] = np.clip(tone[j] + .08 * dice.normal() + .1 * math.sin(i * 1.3 + j * .5) * (j < 5), .03, 1)
    f = []
    for i in range(NX - 1):
        for j in range(NP - 1):
            a, b, c, d = i * NP + j, i * NP + j + 1, (i + 1) * NP + j + 1, (i + 1) * NP + j
            f += [(a, d, b), (d, c, b)] if (i + j) % 2 else [(a, d, c), (a, c, b)]
    skin = Mesh(v.reshape(-1, 3), f, t.ravel(), 'ice', flat=True)
    a, b, c = skin.v[skin.f[0]]
    if np.cross(b - a, c - a)[2] < 0: skin.f = skin.f[:, ::-1]
    parts.append(skin.split(.06))
    for i in range(1, NX - 1):  # fangs along the lip
        at = v[i, 8]; k = 1 - .62 * abs(at[0]) ** 2.4; long = dice.uniform(.2, .42) * k
        parts.append(gem(v[i, 6], at + (dice.uniform(-.05, .05), long * .62, -long * .78), .05 + .03 * dice.random(), dice, 5, (.7, .9, .97, 1), .8))
        if i % 2: parts.append(gem(v[i, 5] - (0, .05, .05), v[i, 5] + (dice.uniform(-.08, .08), .1, dice.uniform(.1, .22) * k), .045, dice, 5, (.7, .85, .95, 1)))
    for s in (-1, 1):  # spikes that break out at both ends
        for i in range(7):
            foot = np.array((s * (.7 + .06 * i), -.75 + .17 * i - .3, .02)); parts.append(gem(foot, foot + (s * dice.uniform(.16, .34), dice.uniform(-.2, .05), dice.uniform(.26, .56)), dice.uniform(.05, .085), dice, 6))
    return total(parts)

def spear():  # lies along y, the tip is at .5
    dice, parts = np.random.default_rng(6), []
    parts.append(gem((0, -.42, 0), (0, .3, 0), .026, dice, 6, (.3, .5, .6, .8)))
    parts.append(gem((0, .02, 0), (0, .5, 0), .072, dice, 6, (.2, .5, .8, 1), .55, out=(0, 0, 1)))
    for i in range(4):
        a = i * math.pi / 2; o = np.array((math.cos(a), 0, math.sin(a))); k = 1 if i % 2 == 0 else .6
        parts.append(gem(o * .02 + (0, .1, 0), o * .16 * k + (0, -.08, 0), .028, dice, 5)); parts.append(gem(o * .02 + (0, .06, 0), o * .11 * k + (0, .22, 0), .024, dice, 5))
        parts.append(gem(o * .012 + (0, -.36, 0), o * .06 + (0, -.5, 0), .02, dice, 5))
    return total(parts)

PLATE = [(-.2, .03), (.2, .03), (.29, .3), (.27, .72), (.13, .97), (-.13, .97), (-.27, .72), (-.29, .3)]
def mirror():  # the frame, it stands on its foot and looks along y
    dice, parts = np.random.default_rng(14), []
    n = len(PLATE)
    for i in range(n):
        a, b = np.array(PLATE[i]), np.array(PLATE[(i + 1) % n]); mid = np.array((0, .5))
        for k in np.linspace(.1, .9, 4 if i in (1, 2, 6, 7) else 3):
            p = a + (b - a) * k; o = unit((p - mid) * (1.6, 1)); long = dice.uniform(.09, .17) + .1 * (p[1] > .9)
            parts.append(gem((p[0] - o[0] * .03, dice.uniform(-.015, .015), p[1] - o[1] * .03), (p[0] + o[0] * long, dice.uniform(-.03, .03), p[1] + o[1] * long), .042, dice, 5, (.3, .5, .72, 1), .8))
    for i in range(9):
        s = (i - 4) / 4; parts.append(gem((s * .24, 0, -.02), (s * .42, dice.uniform(-.12, .16), .1 + .2 * dice.random()), .055, dice, 6))
    return total(parts)
def glass():  # the plate itself, a thin cut stone; the game colours it
    n = len(PLATE); mid = (0, .5); v, f, t = [], [], []
    for s in (1, -1):
        b = len(v); v += [(x, s * .012, z) for x, z in PLATE] + [(x * .72, s * .03, .5 + (z - .5) * .8) for x, z in PLATE] + [(0, s * .03, .5)]
        for i in range(n): m = (i + 1) % n; f += [(b + i, b + m, b + n + m), (b + i, b + n + m, b + n + i), (b + n + i, b + n + m, b + 2 * n)]
    return outwards(Mesh(v, f, .8, 'ice', flat=True), np.array((0, 0, .5)), np.array((0, 0, 1.)))

def ball():  # snow and ice pressed together, with crystals that look out
    dice, parts = np.random.default_rng(21), []
    s = sphere(15, 24, .46); r = 1 + .07 * waves(s.v * 7, 3) + .035 * waves(s.v * 17, 4)
    n = s.v / .46; s.v = s.v * r[:, None]
    parts.append(Mesh(s.v, s.f, np.clip(.68 + 1.5 * (r - 1) + .16 * waves(n * 4, 8), .12, 1), 'ice', flat=True).split(.09))
    for i, d in enumerate(around(34, 2, .12)):
        lean = unit(d + dice.normal(0, .25, 3)); parts.append(gem(d * .38, d * .42 + lean * dice.uniform(.1, .24), dice.uniform(.045, .085), dice, 6, (.1, .3, .55, .95)))
    return total(parts)

def blade():  # the great sword: the grip is round 0, the point at z = 1
    dice, parts = np.random.default_rng(17), []
    h = np.array((.05, .12, .2, .3, .42, .55, .68, .8, .9, 1.)); w = np.array((.05, .078, .07, .086, .08, .092, .084, .088, .06, 0.)); v, f, t = [], [], []
    for i, (z, r) in enumerate(zip(h, w)):  # edge, bevel, ridge, bevel on both sides
        jag = .012 * (-1) ** i * (0 < i < 9)
        v += [(-r - jag, 0, z), (-r * .55, .017, z), (0, .024 * (i < 9), z), (r * .55, .017, z), (r - jag, 0, z), (r * .55, -.017, z), (0, -.024 * (i < 9), z), (-r * .55, -.017, z)]
        t += [1, .66, .3, .66, 1, .66, .3, .66]
    for i in range(9):
        for j in range(8): a, b, c, d = i * 8 + j, i * 8 + (j + 1) % 8, i * 8 + 8 + (j + 1) % 8, i * 8 + 8 + j; f += [(a, b, c), (a, c, d)]
    parts.append(outwards(Mesh(v, f, np.clip(np.array(t) - .1 * (np.repeat(h, 8) < .15), 0, 1), 'ice', flat=True), np.array((0, 0, .5)), np.array((0, 0, 1.))).split(.05))
    for s in (-1, 1):
        for z, l, up in ((.03, .2, .07), (.05, .15, .15), (.01, .13, -.05)): parts.append(gem((s * .01, 0, z), (s * l, 0, z + up), .026, dice, 6, flat=.8, out=(0, 1, 0)))
        for z in (.24, .47, .66): parts.append(gem((s * .06, 0, z), (s * dice.uniform(.115, .14), 0, z + dice.uniform(.08, .13)), .022, dice, 5, (.6, .8, .95, 1), .6, out=(0, 1, 0)))
    parts.append(sweep([(0, 0, z) for z in np.linspace(-.13, .04, 7)], [.014, .017, .014, .017, .014, .017, .02], 6, [.1, .2] * 3 + [.3], 'ice', flat=True)); parts.append(gem((0, 0, -.12), (0, 0, -.2), .03, dice, 6))
    return total(parts)
def blade_core():  # the light that runs in the middle of it
    return sweep([(0, 0, z) for z in (.06, .1, .4, .75, .93)], [.0, .013, .011, .009, 0], 4, .9, 'ice', squash=[(1, 2.5)] * 5)

def tomb():  # ice that has closed round a body, 1 high, open to the eye where the game makes it clear
    dice, parts = np.random.default_rng(29), []
    parts.append(gem((0, 0, -.03), (.02, 0, 1.), .27, dice, 7, (.2, .45, .62, .95), .85))
    for i in range(10):
        a = i * 2.4; o = np.array((math.cos(a), math.sin(a) * .9, 0)); h = dice.uniform(.32, .8) * (1.1 if i % 3 == 0 else .75)
        parts.append(gem(o * .13 - (0, 0, .03), o * (.24 + .16 * (1 - h)) + (0, 0, h), dice.uniform(.09, .14), dice, 6))
    for i in range(8): a = i * .785 + .3; o = np.array((math.cos(a), math.sin(a), 0)); parts.append(gem(o * .2, o * dice.uniform(.4, .5) + (0, 0, dice.uniform(.08, .2)), .07, dice, 5))
    return total(parts)

def burst():  # a flower of spikes that breaks out of the floor
    dice, parts = np.random.default_rng(31), []
    for ring_, (n, foot, lean, h, w) in enumerate(((1, 0, 0, 1., .13), (6, .1, .42, .82, .1), (10, .2, .9, .62, .085), (13, .3, 1.5, .4, .06))):
        for i in range(n):
            a = 2 * math.pi * (i + dice.uniform(-.22, .22)) / n + ring_; o = np.array((math.cos(a), math.sin(a), 0)); way = unit(o * lean + (0, 0, 1)); long = h * dice.uniform(.8, 1.15)
            parts.append(gem(o * foot - (0, 0, .06), o * foot + way * long, w * dice.uniform(.8, 1.2), dice, 6))
    return total(parts)

PARTS = {'IcePauldron': pauldron, 'IceGauntlet': gauntlet, 'IceCrown': crown, 'IceWave': wave, 'IceSpear': spear, 'IceMirror': mirror, 'IceMirrorGlass': glass, 'IceBall': ball, 'IceBlade': blade, 'IceBladeCore': blade_core, 'IceTomb': tomb, 'IceBurst': burst}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 3
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
