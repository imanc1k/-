"""Models for the abilities of the ten heroes. python (with bpy) hero_meshes.py OUT.glb PALETTE.png ICE.png EYE.png HEX.png [name ...]
Up is z, forward is y: in the game a model lies with its front at -Z. Colours come from the palette of sculpt.py, plain ones are painted by the game."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE, ICE, EYE, HEX = sys.argv[1:6]
ONLY = sys.argv[6:]
SHAPES = {}
def shape(picture=PALETTE):
    def add(f): SHAPES[f.__name__] = (f, picture); return f
    return add


# Ice --------------------------------------------------------------------------------------------------
@shape()
def FrostBall():  # white light in the valleys, blue spikes in ridges round it
    dice, parts = np.random.default_rng(4), [sphere(9, 16, .3, .99, 'ice')]
    for d in around(250, 3, .035):
        ridge = float(np.clip(.5 + .62 * waves(d[None] * 1.7, 5)[0], 0, 1))
        far = .33 + .2 * ridge ** 1.3 * dice.uniform(.72, 1.12) + dice.uniform(0, .02)
        lean = d + dice.normal(0, .11, 3)
        side = np.cross(d, dice.normal(size=3)); side /= np.linalg.norm(side)
        up, w = np.cross(d, side), .045 + .02 * ridge
        ring = [d * .27 + (side * math.cos(a) + up * math.sin(a)) * w * (1.35 if i % 2 else .8) for i, a in enumerate(np.arange(4) * math.pi / 2)]
        mid = [p * .52 + lean * far * .5 for p in ring]
        top = lean / np.linalg.norm(lean) * far
        v = np.array(ring + mid + [top])
        f = [t for i in range(4) for t in ((i, (i + 1) % 4, 4 + (i + 1) % 4), (i, 4 + (i + 1) % 4, 4 + i), (4 + i, 4 + (i + 1) % 4, 8))]
        parts.append(Mesh(v, f, [.97] * 4 + [.7 - .2 * ridge] * 4 + [.36 - .16 * ridge], 'ice'))
    return total(parts)


def spire(seed, sides, extra):
    """A tower of ice; every facet shows the whole width of the ice picture, whose bright borders become the edges."""
    dice, parts = np.random.default_rng(seed), []
    def crystal(foot, tip, wide, n):
        foot, tip = np.asarray(foot, float), np.asarray(tip, float)
        axis = tip - foot; long = np.linalg.norm(axis); axis /= long
        side = np.cross(axis, (0, 1, .1)); side /= np.linalg.norm(side); up = np.cross(axis, side)
        turned, v, f, uv = dice.uniform(0, 6), [], [], []
        corner = [(turned + 2 * math.pi * (j + dice.uniform(-.2, .2)) / n, dice.uniform(.8, 1.15)) for j in range(n)]
        levels = [(0, .86), (.22, 1.), (dice.uniform(.55, .68), .74), (dice.uniform(.84, .9), .3)]
        cuts = [[h + dice.uniform(-.05, .05) * (0 < k) for _ in range(n)] for k, (h, _) in enumerate(levels)]
        def at(k, j): h, (a, s) = cuts[k][j % n], corner[j % n]; return foot + axis * h * long + (side * math.cos(a) + up * math.sin(a)) * wide * levels[k][1] * s
        for j in range(n):
            for k in range(len(levels) - 1):
                b = len(v); v += [at(k, j), at(k, j + 1), at(k + 1, j + 1), at(k + 1, j)]
                uv += [(0, cuts[k][j]), (1, cuts[k][(j + 1) % n]), (1, cuts[k + 1][(j + 1) % n]), (0, cuts[k + 1][j])]
                f += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
            b, k = len(v), len(levels) - 1
            v += [at(k, j), at(k, j + 1), tip]; uv += [(0, cuts[k][j]), (1, cuts[k][(j + 1) % n]), (.5, 1)]; f.append((b, b + 1, b + 2))
        m = Mesh(v, f, uv=np.clip(np.array(uv), .004, .996), flat=True)
        a, b, c = m.v[m.f].transpose(1, 0, 2); middle = (foot + tip) / 2
        away = a - middle - ((a - middle) @ axis)[:, None] * axis
        bad = (np.cross(b - a, c - a) * away).sum(1) < 0
        m.f[bad] = m.f[bad][:, ::-1]
        parts.append(m)
    crystal((0, 0, 0), (dice.uniform(-.04, .04), .05, 1), .125, sides)
    for i in range(extra):
        a = i * 2.4 + dice.uniform(-.3, .3); out = np.array((math.cos(a), math.sin(a), 0)); h = dice.uniform(.24, .62) * (1.1 if i < 2 else .8)
        crystal(out * .06, out * (.09 + .3 * h) + (0, .03, h), dice.uniform(.045, .075) * (.7 + h * .6), 5)
    return total(parts)
@shape(ICE)
def IceSpireA(): return spire(3, 7, 6)
@shape(ICE)
def IceSpireB(): return spire(9, 6, 9)


# Demon ------------------------------------------------------------------------------------------------
@shape()
def Thorn():
    t = np.linspace(0, 1, 9)
    parts = [sweep(np.column_stack([t * 0, .3 * t ** 2.1, t]), .13 * (1 - t) ** .75 * (1 + .12 * np.sin(t * 34)), 10, .04 + .8 * t ** 1.7, 'demon', star=.34, twist=.9)]
    for a, h in ((.6, .42), (2.6, .5), (4.5, .34)):
        o = np.array((math.cos(a), math.sin(a), 0)); s = np.linspace(0, 1, 6)
        parts.append(sweep(np.array([o * (.05 + .13 * k ** .8) + (0, .3 * (k * h) ** 2.1, k * h) for k in s]), .05 * (1 - s) ** .8, 6, .04 + .7 * s ** 1.5, 'demon', star=.3))
    return total(parts)

def fingers(clay, spread, curl, reach, thick, base, thumb, k=.022):
    """Four fingers and a thumb. curl: degrees after every joint; returns the places of the claws."""
    tips = []
    for i, (x, z) in enumerate(base):
        a, bend, p = math.radians(spread[i]), 0., np.array((x, 0., z))
        points, long = [p], reach * (.86, 1.02, 1., .8)[i]
        for j, part in enumerate((.42, .33, .3)):
            bend += math.radians(curl[j])
            p = p + np.array((math.sin(a) * math.cos(bend), math.sin(bend), math.cos(a) * math.cos(bend))) * long * part
            points.append(p)
        clay.chain(points[:3], (thick * 1.12, thick * .92, thick * .8), k)
        tips.append((points[2], points[3]))
    p = [np.asarray(q, float) for q in thumb]
    clay.chain(p[:3], (thick * 1.3, thick * 1.05, thick * .85), k * 1.6)
    return tips + [(p[2], p[3])]

def hand(spread, curl, thumb, triangles, seed):
    c = Clay((-.36, -.16, -.3), (.36, .5, .92), .0095)
    c.chain([(0, -.01, -.3), (0, 0, -.06), (0, .01, .08)], (.066, .064, .085), .05).ball((0, .012, .2), (.135, .062, .15), k=.05)
    base = [(-.105, .3), (-.036, .33), (.036, .325), (.1, .29)]
    tips = fingers(c, spread, curl, .5, .031, base, thumb)
    for x, z in base: c.rod((x * .35, -.025, .1), (x, -.02, z), .012, .02, .02)  # sinews on the back
    def tone(v, free):
        up = smooth(.0, .62, np.linalg.norm(v - (0, 0, .1), axis=1))
        return .1 + .22 * smooth(-.3, .1, v[:, 2]) * .5 + .52 * up - .2 * (1 - free) + .05 * waves(v * 9, seed)
    parts = [c.mesh(triangles, 'demon', tone)]
    for a, b in tips:  # claws
        way = b - a; s = np.linspace(0, 1, 6); hook = np.array((0, .05, -.02))
        parts.append(sweep(np.array([a + way * (k * 1.25 - .12) + hook * k * k for k in s]), .031 * (1 - s) ** .7, 6, .62 + .36 * s, 'demon'))
    return total(parts)
@shape()
def DemonHand(): return hand((-27, -9, 9, 26), (4, 22, 30), [(-.1, .02, .1), (-.22, .05, .24), (-.29, .1, .36), (-.31, .16, .47)], 1500, 2)
@shape()
def DemonGrip(): return hand((-10, -4, 4, 10), (52, 62, 48), [(-.1, .02, .1), (-.17, .11, .19), (-.12, .23, .25), (-.03, .3, .27)], 1500, 3)

@shape()
def Horns():  # both at once, the head is between them
    parts = []
    for side in (-1, 1):
        t = np.linspace(0, 1, 12)
        p = np.column_stack([side * (.2 + .34 * np.sin(t * 2.3)), -.1 * np.sin(t * 3.1) + .16 * t ** 3, .02 + .72 * t ** 1.25])
        parts.append(sweep(p, .1 * (1 - t) ** .72 * (1 + .1 * np.sin(t * 46)), 9, .06 + .86 * t ** 2.2, 'demon', star=.12, twist=side * 1.4))
    return total(parts)

@shape(EYE)
def AbyssEye(): return sphere(16, 28, .5, uv=True)
@shape()
def EyeLid():  # the upper half, spikes for lashes; turned round it is the lower one
    rows, around_, v, f, t = 7, 22, [], [], []
    for shell, r in ((0, .555), (1, .505)):
        for i in range(rows + 1):
            for j in range(around_ + 1):
                a, b = math.pi / 2 * i / rows, 2 * math.pi * j / around_
                q = r * (1 + .02 * math.sin(b * 9 + i) * (shell == 0))
                v.append((math.sin(a) * math.sin(b) * q, math.sin(a) * math.cos(b) * q, math.cos(a) * q)); t.append((.12 + .4 * (i / rows) ** 3 + .08 * math.sin(b * 9 + i * 1.7)) if shell == 0 else .5)
    n = (rows + 1) * (around_ + 1)
    for shell in (0, 1):
        for i in range(rows):
            for j in range(around_):
                a = shell * n + i * (around_ + 1) + j; q = (a, a + 1, a + around_ + 2, a + around_ + 1)
                for tri in ((q[0], q[1], q[2]), (q[0], q[2], q[3])): f.append(tri if shell else tri[::-1])
    for j in range(around_): a = rows * (around_ + 1) + j; f += [(a, a + 1, n + a + 1), (a, n + a + 1, n + a)]
    parts = [Mesh(v, f, t, 'demon')]
    for a in np.linspace(-1.25, 1.25, 9):
        o = np.array((math.sin(a), math.cos(a), 0)); s = np.linspace(0, 1, 5)
        parts.append(sweep(np.array([o * (.53 + .17 * k) + (0, 0, .02 + .13 * k ** 1.6) for k in s]), .034 * (1 - s) ** .8, 5, .3 + .6 * s, 'demon'))
    return total(parts)


# Earth ------------------------------------------------------------------------------------------------
def rocky(m, seed, rough=.012):  # chips and flat faces, brighter where the light comes from
    n = m.normals
    m.v = m.v + n * (rough * waves(m.v * 13, seed) + rough * .8 * waves(m.v * 31, seed + 1))[:, None]
    return m.split(.09, seed)
def stone_tone(v, free): return np.clip(.3 + .26 * smooth(-.4, .8, v[:, 2]) + .34 * (free - .45), .05, .95)

@shape()
def StonePalm():  # a right hand, flat, the palm looks forward
    c = Clay((-.42, -.2, -.3), (.36, .24, .92), .012)
    c.box((0, 0, .16), (.2, .085, .2), .05, k=.05).box((0, -.01, -.16), (.13, .1, .16), .04, k=.06)
    for i, (x, long) in enumerate(((-.148, .4), (-.05, .48), (.05, .46), (.146, .36))):
        for j in range(3): z = .36 + long * (j + .5) / 3; c.box((x, .008 * j * j, z), (.046 - .004 * j, .056 - .006 * j, long / 6.3), .018, turn(-5 * j), .012)
    for j, p in enumerate(((-.235, .02, .13), (-.3, .045, .24), (-.335, .07, .34))): c.box(p, (.05 - .005 * j, .055, .075), .018, turn(0, -28 + 6 * j), .014)
    for x in (-.1, 0, .1): c.box((x, .088, .3), (.05, .02, .06), .015, k=.02)  # pads of the palm
    return rocky(c.mesh(1150, 'stone', stone_tone), 5)
@shape()
def StonePalmL(): return SHAPES['StonePalm'][0]().move(np.diag([-1., 1, 1]))
@shape()
def StoneFist():  # knuckles up, on a thick arm
    c = Clay((-.4, -.34, -.62), (.4, .42, .5), .0125)
    c.box((0, 0, 0), (.24, .17, .19), .06, k=.05)
    for i, x in enumerate((-.175, -.06, .06, .172)):
        c.box((x, .015, .235 - .012 * abs(i - 1.4)), (.056, .15, .085), .03, k=.014).box((x, .2, .13), (.054, .055, .13), .028, k=.014).box((x, .19, -.03), (.052, .06, .07), .025, k=.014)
    c.box((-.13, .245, -.03), (.15, .055, .06), .03, turn(0, 24), .015)
    c.chain([(0, -.02, -.1), (0, -.02, -.34), (0, 0, -.62)], (.17, .2, .27), .05)
    return rocky(c.mesh(1200, 'stone', stone_tone), 8, .014)

def prism(foot, height, wide, sides, seed, lean=(0, 0), row='stone'):
    dice = np.random.default_rng(seed); a = dice.uniform(0, 6) + 2 * math.pi * (np.arange(sides) + dice.uniform(-.15, .15, sides)) / sides
    ring = np.column_stack([np.cos(a), np.sin(a)]) * wide * dice.uniform(.86, 1.1, (sides, 1)); foot = np.asarray(foot, float)
    def level(h, k, rough): return np.column_stack([ring * k + foot[:2] + np.asarray(lean) * h, foot[2] + h * height + dice.uniform(-rough, rough, sides)])
    v = np.vstack([level(0, 1.08, 0), level(.5, 1., .05 * height), level(.93, .97, .05 * height), level(1, .74, .035 * height), [[*(foot[:2] + np.asarray(lean)), foot[2] + height * 1.005]]])
    f = [t for k in range(3) for j in range(sides) for t in ((k * sides + j, k * sides + (j + 1) % sides, (k + 1) * sides + (j + 1) % sides), (k * sides + j, (k + 1) * sides + (j + 1) % sides, (k + 1) * sides + j))]
    f += [(3 * sides + j, 3 * sides + (j + 1) % sides, 4 * sides) for j in range(sides)]
    return Mesh(v, f, [.12] * sides + [.36] * sides + [.52] * sides + [.86] * sides + [.72], row).split(.07, seed)
@shape()
def StonePillar(): return total([prism((0, 0, 0), 1., .17, 6, 2), prism((.2, .07, 0), .66, .12, 6, 3, (.03, 0)), prism((-.17, .12, 0), .5, .11, 5, 4, (-.04, .01)), prism((.02, -.19, 0), .4, .1, 6, 5, (0, -.04)), prism((-.16, -.12, 0), .28, .08, 5, 6, (-.03, -.03))])
@shape()
def Boulder():
    m = sphere(9, 14, .5, .5, 'stone'); n = m.v / .5
    k = np.full(len(n), 1.)
    for d, far in zip(around(17, 6, .16), np.random.default_rng(9).uniform(.74, .93, 17)): k = np.minimum(k, far / np.maximum(n @ d, 1e-3))
    m.v = n * .5 * (k * (1 + .03 * waves(n * 3, 4)))[:, None]
    edge = smooth(.78, .99, k); m.uv[:, 0] = .3 + .22 * smooth(-.5, .5, m.v[:, 2]) + .3 * edge
    return m.split(.06, 3)


# Light ------------------------------------------------------------------------------------------------
def blade(length, wide, thick, row='gold', tone=(.82, .97, .7)):  # tip at z = 0, a bright ridge in the middle
    t = np.linspace(0, 1, 7); w = wide * np.array([0, .55, .82, .9, .92, .96, 1.]); v, f, s = [], [], []
    for k, h in zip(w, t): v += [(-k, 0, h * length), (0, thick * min(k / wide * 1.4, 1), h * length), (k, 0, h * length), (0, -thick * min(k / wide * 1.4, 1), h * length)]; s += [tone[0], tone[1], tone[0], tone[1]]
    for i in range(6):
        for j in range(4): a, b, c, d = i * 4 + j, i * 4 + (j + 1) % 4, (i + 1) * 4 + (j + 1) % 4, (i + 1) * 4 + j; f += [(a, c, b), (a, d, c)]
    m = Mesh(v, f, s, row); a, b, c = m.v[m.f].transpose(1, 0, 2)
    if (np.cross(b - a, c - a) * (a - (0, 0, length / 2)) * (1, 1, 0)).sum() < 0: m.f = m.f[:, ::-1]
    return m
@shape()
def HolySword():  # the tip looks down
    parts = [blade(.7, .062, .02), sweep([(0, 0, .69), (0, 0, .93)], (.018, .018), 8, (.2, .3), 'gold'), sphere(6, 10, .032, .75, 'gold').move(by=(0, 0, .955))]
    for side in (-1, 1):
        t = np.linspace(0, 1, 9); parts.append(sweep(np.column_stack([side * .2 * t, t * 0, .7 - .03 * np.sin(t * 3.1) + .1 * t ** 3]), .032 * (1 - t) ** .5, 6, .5 + .4 * t, 'gold', squash=[(1, .7)] * 9))
        for k in range(3): s = np.linspace(0, 1, 5); parts.append(sweep(np.column_stack([side * (.05 + .05 * k + .05 * s), s * 0, .7 + (.12 - .025 * k) * s]), .02 * (1 - s) ** .7, 5, .6 + .35 * s, 'gold', squash=[(1, .5)] * 5))
    parts.append(sphere(6, 10, .05, .95, 'gold').move(np.diag([.8, .55, 1.1]), (0, 0, .705)))
    return total(parts)
@shape()
def LightSpear():  # flies forward
    lay = turn(90)  # up becomes backwards
    parts = [blade(.34, .05, .022).move(lay, (0, .5, 0)), sweep([(0, .17, 0), (0, -.5, 0)], (.014, .008), 6, (.8, .5), 'gold')]
    for side in (-1, 1):
        t = np.linspace(0, 1, 7); parts.append(sweep(np.column_stack([side * .11 * np.sin(t * 2.4), .17 - .06 * t + .16 * t ** 3, t * 0]), .02 * (1 - t) ** .6, 5, .55 + .4 * t, 'gold', squash=[(1, .6)] * 7))
    return total(parts)
@shape()
def Wing():  # from the shoulder to the right; seen from behind it is the other one
    dice, parts = np.random.default_rng(3), []
    bone = lambda t: np.array((.02 + .5 * t, 0, .12 + .5 * math.sin(t * 2.2) - .1 * t))
    def feather(foot, a, long, wide, y, tone):
        d = np.array((math.cos(a), 0, math.sin(a))); s = np.array((-d[2], 0, d[0])); t = [0, .3, .72, .92, 1]; w = [.35, .85, 1., .62, 0]; v, tn = [], []
        for k, q in zip(t, w): c = foot + d * long * k + (0, y - .03 * k * k, 0); v += [c + s * wide * q, c + (0, .014 * (1 - k) + .003, 0), c - s * wide * q, c - (0, .014 * (1 - k) + .003, 0)]; tn += [tone - .16, tone + .02 * k, tone - .16, tone - .1]
        f = [x for i in range(4) for j in range(4) for x in ((i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4), (i * 4 + j, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j))]
        parts.append(Mesh(v, f, np.clip(tn, 0, 1), 'gold', flat=True))
    for count, lo, hi, long, wide, y, tone in ((9, .3, 1., .62, .034, 0, .93), (8, .1, .9, .4, .036, .02, .98), (9, .05, .95, .2, .034, .038, .88)):
        for i in range(count):
            k = i / (count - 1); feather(bone(lo + (hi - lo) * k), math.radians(-92 + 100 * k ** 1.25 + dice.uniform(-3, 3)), long * (.62 + .55 * math.sin(.5 + 2 * k)), wide, y, tone)
    t = np.linspace(0, 1, 10); parts.append(sweep(np.array([bone(k) + (0, .035, 0) for k in t]), .034 * (1 - .75 * t), 7, .85, 'gold'))
    return total(parts)


# Water and venom --------------------------------------------------------------------------------------
@shape()
def Shark():  # swims forward, the mouth is open
    c = Clay((-.34, -.62, -.3), (.34, .6, .42), .0125)
    c.chain([(0, .34, .02), (0, .1, .0), (0, -.2, .01), (0, -.46, .05)], (.115, .155, .115, .035), .05).ball((0, .4, .055), (.1, .17, .07), turn(8), .05).ball((0, .33, -.055), (.082, .13, .04), turn(-24), .04)
    c.ball((0, .47, -.045), (.075, .16, .052), turn(-10), .02, True)
    c.chain([(0, .06, .12), (0, -.02, .26), (0, -.09, .33)], (.03, .018, .006), .035).chain([(0, .0, .12), (0, -.05, .22), (0, -.1, .32)], (.03, .022, .006), .03).chain([(0, -.07, .1), (0, -.09, .2), (0, -.11, .31)], (.03, .02, .006), .03)
    for s in (-1, 1): c.chain([(s * .1, .12, -.03), (s * .22, .0, -.09), (s * .32, -.09, -.13)], (.028, .018, .005), .03).chain([(s * .1, .06, -.03), (s * .2, -.05, -.08), (s * .3, -.1, -.12)], (.022, .014, .005), .03)
    for z in (1, -.75): c.chain([(0, -.44, .05), (0, -.54, .05 + .13 * z), (0, -.6, .05 + .24 * z)], (.026, .018, .005), .03)
    body = c.mesh(1700, 'water', lambda v, free: .3 + .55 * smooth(.03, -.1, v[:, 2]) - .15 * smooth(.05, .3, v[:, 2]) - .22 * (1 - free) + .04 * waves(v * 7, 3))
    parts = [body]
    for s in (-1, 1): parts.append(sphere(5, 8, .017, .98, 'ice').move(by=(s * .1, .4, .075)))
    for i in range(13):
        a = math.radians(-78 + 13 * i); x, y = math.sin(a) * .078, .4 + math.cos(a) * .13
        parts.append(sweep([(x, y, .03), (x * .96, y * .995, -.018)], (.013, 0), 4, .95, 'bone')); parts.append(sweep([(x * .85, y - .02 - .04, -.085), (x * .84, y - .06, -.045)], (.011, 0), 4, .95, 'bone'))
    return total(parts)

def serpent(row, hood, crest):
    """Upper half of a snake's head and its jaw, both turn round the origin; the neck ends at y = -.3."""
    c = Clay((-.42, -.36, -.12), (.42, .62, .42), .0125)
    if hood:
        c.chain([(0, -.36, .02), (0, -.12, .06), (0, .06, .09)], (.12, .13, .14), .05).ball((0, .14, .1), (.21, .22, .1), turn(-2), .05).ball((0, .34, .08), (.125, .16, .072), turn(-10), .05)
        for s in (-1, 1): c.ball((s * .135, .06, .08), (.1, .15, .085), k=.04).ball((s * .125, .2, .18), (.06, .12, .032), turn(-10, s * 24, s * 22), .02).ball((s * .05, .46, .1), (.02, .03, .014), k=.02).ball((s * .24, -.17, .07), (.22, .2, .032), turn(0, s * -16, s * 14), .06)
        c.ball((0, .28, -.02), (.15, .3, .055), k=.02, cut=True)
    else:
        c.chain([(0, -.36, .02), (0, -.12, .07), (0, .1, .1)], (.13, .15, .15), .05).ball((0, .2, .1), (.155, .26, .085), turn(-3), .05).ball((0, .43, .075), (.092, .14, .062), turn(-8), .05)
        for s in (-1, 1): c.ball((s * .1, .14, .165), (.05, .1, .035), turn(0, s * 16, s * -14), .03).ball((s * .045, .54, .1), (.02, .03, .014), k=.02)
        c.ball((0, .3, -.02), (.12, .32, .055), k=.02, cut=True)
    def tone(v, free): return .28 + .3 * smooth(-.35, .5, v[:, 1]) + .2 * smooth(.02, .16, v[:, 2]) - .3 * (1 - free) + .06 * np.sin(v[:, 1] * 60) * smooth(.05, .25, np.abs(v[:, 0]) + .1)
    top = [c.mesh(1500, row, tone)]
    for s in (-1, 1):
        top.append(sphere(6, 10, .038, .72, 'ember').move(np.diag([.8, 1.2, .9]), (s * .165, .235, .135)) if hood else sphere(6, 10, .034, .99, 'ice').move(by=(s * .125, .2, .14)))
        if hood: top.append(sphere(5, 8, .016, .02, 'ember').move(np.diag([.7, .8, 2.1]), (s * .192, .252, .137)))
        t = np.linspace(0, 1, 6); top.append(sweep(np.column_stack([s * (.055 + .01 * t), (.42 if hood else .47) - .06 * t * t, .045 - .19 * t]), .023 * (1 - t) ** .7, 6, .55 + .44 * t, 'bone')); top.append(sweep([(s * .1, .3, .035), (s * .1, .28, -.035)], (.014, 0), 5, .9, 'bone'))
        if crest:
            for i in range(3): t = np.linspace(0, 1, 7); top.append(sweep(np.column_stack([s * (.12 + (.13 + .1 * i) * t), .06 - .06 * i - .3 * t - .04 * i * t, .13 - .05 * i + (.2 - .12 * i) * t ** 1.4]), .036 * (1 - t) ** .8, 6, .35 + .6 * t, row))
    if crest:
        for i in range(5): t = np.linspace(0, 1, 5); top.append(sweep(np.column_stack([t * 0, .22 - .11 * i - .12 * t, .16 + (.17 - .012 * i) * t]), .032 * (1 - t) ** .8, 5, .4 + .55 * t, row, squash=[(.5, 1.3)] * 5))
    j = Clay((-.24, -.2, -.2), (.24, .58, .12), .0125)
    wide, long = (.17, .27) if hood else (.125, .3)
    j.chain([(0, -.14, -.02), (0, .14, -.035), (0, .34 if hood else .4, -.03)], (.09, .085, .055), .05).ball((0, .16, -.03), (wide, long, .045), k=.05).ball((0, .2, .035), (wide * .74, long * .92, .045), k=.02, cut=True)
    jaw = [j.mesh(700, row, lambda v, free: .5 + .3 * smooth(0, -.08, v[:, 2]) - .3 * (1 - free))]
    t = np.linspace(0, 1, 8); jaw.append(sweep(np.column_stack([.03 * np.sin(t * 5), .05 + (.62 if hood else .5) * t, -.005 + .05 * np.sin(t * 3)]), .02 * (1 - t) ** .4, 6, .75, 'demon', squash=[(1.4, .5)] * 8))
    for s in (-1, 1):
        for y, h in ((.36, .1), (.27, .06), (.18, .05)): x = s * wide * .84 * math.sqrt(max(1 - ((y - .16) / long) ** 2, .1)); jaw.append(sweep([(x, y, -.01), (x, y - .01, h)], (.013, 0), 5, .9, 'bone'))
    return total(top), total(jaw)
@shape()
def SnakeTop(): return serpent('poison', True, False)[0]
@shape()
def SnakeJaw(): return serpent('poison', True, False)[1]
@shape()
def LeviTop(): return serpent('water', False, True)[0]
@shape()
def LeviJaw(): return serpent('water', False, True)[1]

@shape()
def Tsunami():  # rolls forward; one stud wide, the crest falls over
    profile = [(-.42, 0), (-.3, .1), (-.2, .24), (-.12, .4), (-.03, .54), (.08, .645), (.2, .69), (.315, .67), (.39, .6), (.41, .52), (.385, .5), (.33, .55), (.24, .575), (.15, .54), (.08, .44), (.04, .3), (.05, .16), (.1, .05), (.17, 0)]
    tones = [.28, .34, .42, .5, .6, .72, .84, .95, 1, 1, .97, .86, .72, .58, .46, .4, .36, .42, .5]
    n, k, v, t, f = 25, len(profile), [], [], []
    for i in range(n):
        x = i / (n - 1) - .5; edge = 1 - .45 * abs(2 * x) ** 3
        for j, (y, z) in enumerate(profile):
            w = waves([[x * 5, 1, 0]], 3)[0] * .06 + waves([[x * 13, j * .35, 2]], 8)[0] * .022 * smooth(.3, .6, z)
            v.append((x + .012 * math.sin(j * 2 + i), y + w * .8 - .12 * abs(2 * x) ** 2, z * (edge + w))); t.append(tones[j] + .09 * math.sin(i * 1.9 + j * .8) * (.35 < tones[j] < .9))
    for i in range(n - 1):
        for j in range(k - 1): a, b, c, d = i * k + j, i * k + j + 1, (i + 1) * k + j + 1, (i + 1) * k + j; f += [(a, b, c), (a, c, d)]
    for i, flip in ((0, 1), (n - 1, 0)):  # the ends
        mid = len(v); v.append((i / (n - 1) - .5, .0, .3)); t.append(.6)
        for j in range(k - 1): a, b = i * k + j, i * k + j + 1; f.append((mid, b, a) if flip else (mid, a, b))
    parts, dice = [Mesh(v, f, t, 'water')], np.random.default_rng(2)
    a, b, c = parts[0].v[parts[0].f[:len(f) // 2]].transpose(1, 0, 2)
    if (np.cross(b - a, c - a)[:, 2] * (a[:, 2] > .6)).sum() < 0: parts[0].f = parts[0].f[:, ::-1]
    for i in range(26): x = dice.uniform(-.47, .47); r = dice.uniform(.012, .038); parts.append(sphere(4, 7, r, .97, 'water').move(by=(x, .36 + dice.uniform(-.1, .08) - .12 * abs(2 * x) ** 2, .6 * (1 - .45 * abs(2 * x) ** 3) + dice.uniform(-.06, .08))))
    return total(parts)

@shape()
def VineCoil():  # winds itself round whoever stands in the middle
    parts, dice = [], np.random.default_rng(5)
    for start, turns, high, wide in ((0, 2.1, 1., .4), (2.2, 1.7, .82, .43), (4.2, 1.4, .62, .46)):
        t = np.linspace(0, 1, 34); a = start + turns * 2 * math.pi * t; r = wide * (1 - .34 * t) + .02 * np.sin(t * 20 + start)
        p = np.column_stack([np.cos(a) * r, np.sin(a) * r, high * t ** 1.15]); parts.append(sweep(p, .05 * (1 - t) ** .55 + .004, 7, .24 + .36 * t + .1 * np.sin(t * 40), 'vine'))
        for i in range(2, 32, 3):
            o = p[i] - (0, 0, p[i][2]); o /= np.linalg.norm(o); d = o * .8 + np.array((0, 0, dice.uniform(-.2, .7))); parts.append(sweep([p[i], p[i] + d * .07, p[i] + d * .13 + (0, 0, .015)], (.022, .012, 0), 5, (.4, .7, .98), 'poison'))
    return total(parts)
@shape()
def Lotus():
    parts = []
    for ring, (n, lean, long, wide, tone) in enumerate(((9, 74, .5, .135, .72), (8, 48, .45, .125, .84), (6, 24, .38, .105, .94))):
        for i in range(n):
            a = 2 * math.pi * (i + .5 * ring) / n; v, t = [], []
            for k, w in ((0, .22), (.25, .75), (.55, 1.), (.82, .66), (1, 0)):
                tilt = math.radians(lean * (1 - .5 * k)); y, z = math.sin(tilt) * long * k + .02, math.cos(tilt) * long * k + .02 * k
                v += [(-wide * w, y, z + .035 * w), (0, y + .012, z), (wide * w, y, z + .035 * w), (0, y - .012, z + .012)]; t += [tone + .04, tone - .3 * (1 - k), tone + .04, tone - .12]
            f = [x for q in range(4) for j in range(4) for x in ((q * 4 + j, q * 4 + (j + 1) % 4, q * 4 + 4 + (j + 1) % 4), (q * 4 + j, q * 4 + 4 + (j + 1) % 4, q * 4 + 4 + j))]
            parts.append(Mesh(v, f, np.clip(t, 0, 1), 'ice').move(turn(z=math.degrees(a))))
    parts.append(sphere(5, 10, .06, .9, 'gold').move(by=(0, 0, .07)))
    return total(parts)


# For everybody, painted by the game ---------------------------------------------------------------------
@shape(None)
def Torus():
    p = [(math.cos(a) * .47, math.sin(a) * .47, 0) for a in np.linspace(0, 2 * math.pi, 41)[:-1]]; v, f = [], []
    for i, q in enumerate(p):
        o = np.array(q) / .47
        for j in range(6): a = 2 * math.pi * j / 6; v.append(np.array(q) + o * math.cos(a) * .03 + (0, 0, math.sin(a) * .03))
    for i in range(40):
        for j in range(6): a, b, c, d = i * 6 + j, i * 6 + (j + 1) % 6, (i + 1) % 40 * 6 + (j + 1) % 6, (i + 1) % 40 * 6 + j; f += [(a, c, b), (a, d, c)]
    m = Mesh(v, f); a, b, c = m.v[m.f].transpose(1, 0, 2); o = a - a * (1, 1, 0) / np.linalg.norm(a[:, :2], axis=1)[:, None] * .47
    if (np.cross(b - a, c - a) * o).sum() < 0: m.f = m.f[:, ::-1]
    return m
@shape(None)
def Crescent():  # a flying blade, its edge looks forward
    t = np.linspace(-1, 1, 25); v, f = [], []
    for k in t:
        a, w = k * 1.25, .17 * (1 - abs(k) ** 1.7) + 1e-3; o = np.array((math.sin(a), math.cos(a), 0)) * .52 - (0, .3, 0); d = np.array((math.sin(a * .8), math.cos(a * .8), 0))
        v += [o, o - d * w * .5 + (0, 0, w * .16), o - d * w, o - d * w * .5 - (0, 0, w * .16)]
    for i in range(24):
        for j in range(4): a, b, c, d = i * 4 + j, i * 4 + (j + 1) % 4, i * 4 + 4 + (j + 1) % 4, i * 4 + 4 + j; f += [(a, b, c), (a, c, d)]
    m = Mesh(v, f, flat=True); a, b, c = m.v[m.f].transpose(1, 0, 2)
    if (np.cross(b - a, c - a)[:, 2] * a[:, 2]).sum() < 0: m.f = m.f[:, ::-1]
    return m
@shape(None)
def Crown():  # tongues that fly outwards and up: every kind of splash
    parts, dice = [], np.random.default_rng(7)
    for i in range(26):
        a = 2 * math.pi * i / 26 + dice.uniform(-.07, .07); h, o = dice.uniform(.55, 1.), np.array((math.cos(a), math.sin(a), 0)); s = np.array((-o[1], o[0], 0)); t = np.linspace(0, 1, 6); v = []
        for k in t: w = .075 * (1 - k ** 1.6) * (.7 + .3 * h) + 1e-4; c = o * (.27 + .23 * k * h) + (0, 0, .5 * h * math.sin(k * 1.9)); v += [c - s * w, c + s * w, c - o * .012 * (1 - k)]
        f = [x for q in range(5) for x in ((q * 3, q * 3 + 1, q * 3 + 4), (q * 3, q * 3 + 4, q * 3 + 3), (q * 3 + 1, q * 3 + 2, q * 3 + 5), (q * 3 + 1, q * 3 + 5, q * 3 + 4), (q * 3 + 2, q * 3, q * 3 + 3), (q * 3 + 2, q * 3 + 3, q * 3 + 5))]
        parts.append(Mesh(v, f))
    return total(parts)
@shape(HEX)
def ShieldBall(): return sphere(16, 28, .5, uv=True)
@shape(None)
def Drop():  # falls down, the tail is up
    t = np.linspace(0, 1, 9); r = np.sin(np.pi * np.clip(t * 1.02, 0, 1) ** .55) * .24 * (1 - t) ** .25
    r[0] = 0; r[-1] = 0; return sweep(np.column_stack([t * 0, t * 0, t]), r, 10)


if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    done, x = [], 0.
    for name, (f, picture) in SHAPES.items():
        if ONLY and name not in ONLY: continue
        o = publish(name, f(), picture)
        o.location.x = x; x += 1.6
        done.append(o)
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, len(done), 'shapes,', sum(len(o.data.polygons) for o in done), 'triangles')
