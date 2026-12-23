"""The fire dragon that breaks out of the hands. python (with bpy) wave_dragon.py OUT.glb PALETTE.png
Up is z, forward is y. <Name> is the scaly skin (palette of sculpt.py), <Name>Core the glow between the scales (the game paints it).
Head and jaw turn round the origin, the hinge; a body piece reaches from y = -.5 to .5 and overlaps the next one; the claw hangs from its shoulder."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)


def scale(at, way, out, long, wide, tone, row='ember', lift=.16, keel=.3):
    """One scale: a pointed shield with a ridge. It lies along `way`, its tip stands off the skin by `lift`."""
    way, out = unit(way), unit(out)
    side = np.cross(way, out); side /= np.linalg.norm(side); out = np.cross(side, way)
    at = np.asarray(at, float); rise = lambda k: out * long * lift * k
    ridge = [at + out * wide * .1, at + way * long * .5 + rise(.6) + out * wide * keel, at + way * long + rise(1)]
    left = [at - side * wide * .72, at - side * wide + way * long * .45 + rise(.4), at + way * long + rise(1)]
    right = [at + side * wide * .72, at + side * wide + way * long * .45 + rise(.4), at + way * long + rise(1)]
    v = [ridge[0], ridge[1], ridge[2], left[0], left[1], right[0], right[1]]
    f = [(3, 4, 1), (3, 1, 0), (4, 2, 1), (0, 1, 6), (0, 6, 5), (1, 2, 6)]
    t = np.clip(np.array([.0, .16, .42, -.14, .05, -.14, .05]) + tone, 0, 1)
    m = Mesh(v, f, t, row, flat=True)
    a, b, c = m.v[m.f[1]]
    if np.cross(b - a, c - a) @ out < 0: m.f = m.f[:, ::-1]
    return m

def horn(points, radii, tones, row='gold', sides=7, star=.18, twist=1.4, **more):
    return sweep(points, radii, sides, tones, row, star=star, twist=twist, **more)

def bow(foot, way, bend, long, thick, tones=(.12, .8), n=8, row='gold', **more):  # a horn that starts along `way` and leans towards `bend`
    t = np.linspace(0, 1, n); way, bend = unit(way), np.asarray(bend, float)
    return horn(np.array([np.asarray(foot, float) + way * long * k + bend * long * k * k for k in t]), thick * (1 - t) ** .72 * (1 + .05 * np.sin(t * 34)), np.linspace(*tones, n), row, **more)


def skull():
    c = Clay((-.46, -.5, -.2), (.46, .98, .5), .0125)
    c.chain([(0, -.46, .02), (0, -.2, .07), (0, .02, .12)], (.2, .21, .2), .06)
    c.ball((0, .16, .12), (.2, .27, .125), turn(-4), .06).ball((0, .44, .085), (.125, .28, .085), turn(-6), .06).box((0, .69, .075), (.085, .1, .058), .035, turn(-8), .05)
    c.chain([(0, .1, .25), (0, .4, .19), (0, .64, .15)], (.05, .036, .03), .03)  # the bridge of the nose
    for s in (-1, 1):
        c.chain([(s * .2, -.04, .29), (s * .165, .17, .235), (s * .07, .37, .185)], (.05, .06, .03), .02)  # angry brows
        c.ball((s * .062, .73, .135), (.036, .062, .034), turn(-14, s * 24), .015).ball((s * .06, .785, .138), (.015, .034, .012), turn(-20, 0, s * -30), .006, True)  # nostrils
        c.ball((s * .165, .05, .02), (.085, .17, .09), k=.05).chain([(s * .1, .2, .0), (s * .118, .46, .015), (s * .078, .74, .01)], (.052, .036, .032), .02)  # cheeks and lips
        c.ball((s * .175, .215, .142), (.06, .092, .03), turn(-20, s * 14, s * -20), .01, True)  # sockets
        for i in range(4): c.rod((s * (.128 - .008 * i), .36 + .085 * i, .055), (s * (.075 - .004 * i), .43 + .085 * i, .15 - .008 * i), .017, .012, .014)  # folds of the snarl
    c.ball((0, .42, -.075), (.105, .46, .085), turn(-2), .02, True)  # the open mouth
    def tone(v, free):
        ridge = smooth(.12, .3, v[:, 2])
        return .3 + .2 * ridge + .12 * smooth(.3, .85, v[:, 1]) - .24 * (1 - free) + .05 * waves(v * 7, 3)
    parts = [c.mesh(3600, 'ember', tone)]
    # scales: they start behind the eyes and grow towards the neck
    dice = np.random.default_rng(5)
    for row_ in range(6):
        y = .1 - .095 * row_; r = .205 + .01 * min(row_, 3); mid = np.array((0, y, .12 - .018 * row_ if row_ else .12)); count = 13
        for i in range(count):
            a = math.radians(-32 + 244 * (i + .5 * (row_ % 2)) / count); o = np.array((math.cos(a), 0, math.sin(a)))
            foot = mid + o * r; foot = foot - o * float(c.value(foot[None])[0]) * .95
            parts.append(scale(foot, (o[0] * .1, -1, o[2] * .1), o, .16, .058, .3 + .16 * o[2] + dice.uniform(-.05, .05), lift=.3))
    def stuck(at, out, *a, **k):  # on the skin below `at`
        at, out = np.array(at, float), unit(out)
        for _ in range(4): at = at - out * float(c.value(at[None])[0]) * .9
        parts.append(scale(at - out * .006, a[0], out, *a[1:], **k))
    for i in range(6): stuck((0, .3 + .07 * i, .26), (0, 0, 1), (0, -1, .1), .11, .042 - .003 * i, .46, lift=.45)  # along the nose
    for s in (-1, 1):
        for i in range(5): stuck((s * (.075 + .032 * i), .37 - .085 * i, .3), (s * .35, .1, 1), (s * .22, -1, .1), .13, .042 + .004 * i, .42, lift=.5)  # brows
        for q in range(3):
            for i in range(5 - q): stuck((s * .24, .12 - .07 * q + .062 * i - .03 * (q % 2), .035 + .035 * q * (1 - .12 * i) - .035 * (i < 2)), (s, .1, .1), (0, -1, -.05), .1, .034, .36 + dice.uniform(-.05, .05), lift=.35)  # cheeks
        for i in range(5): stuck((s * .2, .36 + .078 * i, .1 - .004 * i), (s, 0, .45), (0, -1, .25), .075, .026, .38 + dice.uniform(-.05, .05), lift=.4)
    for s in (-1, 1):
        parts.append(bow((s * .125, -.02, .27), (s * .42, -.8, .62), (s * .12, -.42, .28), .72, .078, (.08, .9), 13, twist=3))  # the great horns
        parts.append(bow((s * .19, -.05, .2), (s * .8, -.75, .25), (s * -.05, -.55, .22), .42, .05, (.1, .85), 9))
        parts.append(bow((s * .205, .0, .06), (s * .95, -.55, -.08), (s * -.1, -.62, .02), .34, .042, (.1, .8), 8))
        parts.append(bow((s * .19, .04, -.06), (s * .85, -.5, -.4), (s * -.1, -.6, .0), .24, .034, (.1, .8), 7))
        parts.append(bow((s * .085, .36, .215), (s * .3, -.5, .75), (0, -.4, .1), .15, .026, (.1, .8), 6))
        for i in range(6):  # upper teeth: the second is the great fang
            y, h = .75 - .085 * i, (.12, .24, .13, .15, .11, .1)[i]; x = .07 + .05 * smooth(.76, .4, y)
            parts.append(sweep([(s * x, y, .02), (s * (x + .008), y + .014, .02 - h * .5), (s * (x - .004), y - .025, .02 - h)], (.024 + .008 * (i == 1), .018 + .004 * (i == 1), 0), 6, (.55, .8, 1), 'bone'))
        # mane: tongues of flame turned to blades
        for i in range(7):
            a = math.radians((8, 34, 62, 84, 20, 48, 74)[i]); back = i > 3; o = np.array((s * math.cos(a), 0, math.sin(a)))
            foot = np.array((0, -.2 - .13 * back, .06)) + o * .2; t = np.linspace(0, 1, 7); long = (.5 if back else .4) * dice.uniform(.85, 1.12)
            path = np.array([foot + (o * .42 + (0, -.9, .04)) * long * k + o * long * .18 * math.sin(k * 4.4 + i) * k for k in t])
            parts.append(sweep(path, .062 * np.sin(np.pi * np.clip(t * .8 + .2, 0, 1)) ** .8 + 1e-4 * (t < 1), 5, .26 + .6 * t ** 1.3, 'ember', squash=[(.45, 1.3)] * 7, flat=True))
    for i in range(4): parts.append(sweep(np.column_stack([np.zeros(5), -.08 - .11 * i - .17 * np.linspace(0, 1, 5), .27 - .03 * i + (.24 - .02 * i) * np.linspace(0, 1, 5) ** .8]), .05 * (1 - np.linspace(0, 1, 5)) ** .8, 5, .16 + .7 * np.linspace(0, 1, 5), 'gold', squash=[(.45, 1.35)] * 5))
    for s in (-1, 1): parts.append(sphere(5, 8, 1, .0, 'ember').move(turn(-20, s * 14, s * -20) @ np.diag([.02, .009, .027]), (s * .176, .222, .139)))  # the slit of the eye
    glow = []
    for s in (-1, 1): glow.append(sphere(7, 10, 1, .95, 'ember').move(turn(-20, s * 14, s * -20) @ np.diag([.034, .07, .03]), (s * .152, .215, .138)))
    glow.append(sphere(7, 10, 1, .6, 'ember').move(np.diag([.08, .36, .03]), (0, .28, .02)))  # the hot roof of the mouth
    glow.append(sweep([(0, -.48, .02), (0, -.2, .07), (0, .0, .1)], (.196, .205, .17), 14, .5, 'ember'))  # between the scales
    return total(parts), total(glow)

def chin():
    c = Clay((-.3, -.3, -.3), (.3, .9, .16), .0125)
    c.chain([(0, -.16, -.08), (0, .1, -.085), (0, .42, -.07), (0, .64, -.05)], (.1, .1, .075, .055), .05).ball((0, .24, -.075), (.14, .37, .055), k=.05).ball((0, .66, -.05), (.08, .07, .052), k=.04)
    for s in (-1, 1): c.chain([(s * .15, -.02, -.02), (s * .12, .3, -.025), (s * .066, .66, -.01)], (.045, .036, .03), .03)
    c.ball((0, .32, .012), (.088, .38, .05), k=.02, cut=True)
    parts = [c.mesh(1300, 'ember', lambda v, free: .3 + .22 * smooth(-.04, -.16, v[:, 2]) - .2 * (1 - free) + .05 * waves(v * 7, 8))]
    for s in (-1, 1):
        for i in range(6):
            y, h = .655 - .085 * i, (.17, .12, .1, .11, .08, .07)[i]; x = .066 + .055 * smooth(.7, .3, y)
            parts.append(sweep([(s * x, y, -.015), (s * (x + .008), y + .012, h * .5), (s * x, y - .02, h)], (.022, .016, 0), 6, (.62, .8, 1), 'bone'))
        parts.append(bow((s * .13, .0, -.1), (s * .5, -.8, -.45), (0, -.4, .1), .24, .035, (.1, .8), 7))
        parts.append(bow((s * .1, .2, -.12), (s * .35, -.7, -.65), (0, -.4, .1), .16, .026, (.1, .8), 6))
    for s in (-1, 1):
        for i in range(6): parts.append(scale((s * (.135 - .008 * i), .02 + .095 * i, -.055 + .004 * i), (0, -1, -.05), (s, 0, -.35), .1, .034, .34, lift=.4))
    for i in range(6): parts.append(scale((0, .06 + .1 * i, -.158 + .008 * i), (0, -1, 0), (0, 0, -1), .13, .06 - .005 * i, .5, 'gold', lift=.2))
    for i in range(3):  # a beard of flames
        t = np.linspace(0, 1, 7); s = (0, -1, 1)[i]
        parts.append(sweep(np.column_stack([s * (.03 + .06 * t), .6 - .06 * abs(s) - .34 * t, -.08 - .2 * t + .035 * np.sin(t * 6)]), .036 * np.sin(np.pi * np.clip(t * .8 + .2, 0, 1)) ** .8 + 1e-4 * (t < 1), 5, .3 + .6 * t, 'ember', squash=[(.6, 1.2)] * 7, flat=True))
    t = np.linspace(0, 1, 9)
    tongue = sweep(np.column_stack([.025 * np.sin(t * 5), .02 + .66 * t, -.012 + .05 * np.sin(t * 3.4)]), .034 * (1 - t) ** .35, 7, .62 + .2 * t, 'ember', squash=[(1.4, .5)] * 9)
    return total(parts), tongue + sphere(6, 10, 1, .5, 'ember').move(np.diag([.085, .38, .02]), (0, .3, -.022))

def trunk():
    parts, dice = [], np.random.default_rng(9)
    R = .3
    for row_ in range(4):  # overlapping scales, the tips point back
        y = .5 - .25 * row_; count = 14
        for i in range(count):
            a = math.radians(-34 + 248 * (i + .5 * (row_ % 2) + .25) / count); o = np.array((math.cos(a), 0, math.sin(a)))
            parts.append(scale(np.array((0, y, 0)) + o * R, (0, -1, 0), o, .37, .088, .2 + .2 * o[2] + dice.uniform(-.06, .06), lift=.2, keel=.34))
        for i in range(2):  # belly plates
            yy = y - .125 * i; v = []
            for k in range(7): a = math.radians(-142 + 104 * k / 6); o = np.array((math.cos(a), 0, math.sin(a))); v += [(0, yy, 0) + o * R * .97, (0, yy - .15, 0) + o * R * 1.08]
            f = [q for k in range(6) for q in ((2 * k, 2 * k + 1, 2 * k + 3), (2 * k, 2 * k + 3, 2 * k + 2))]
            m = Mesh(v, f, [.42, .78] * 7, 'gold', flat=True); a_, b_, c_ = m.v[m.f[4]]
            if np.cross(b_ - a_, c_ - a_)[2] > 0: m.f = m.f[:, ::-1]
            parts.append(m)
    for i in range(2):  # crest
        t = np.linspace(0, 1, 6); y = .34 - .5 * i
        parts.append(sweep(np.column_stack([t * 0, y - .34 * t ** 1.3, R * .92 + .36 * t ** .85]), .085 * (1 - t) ** .75, 5, .14 + .78 * t, 'gold', squash=[(.42, 1.5)] * 6, flat=True))
        for s in (-1, 1): parts.append(bow((s * .16, y - .04, R * .84), (s * .45, -.75, .55), (0, -.35, .1), .22, .034, (.12, .85), 5, sides=5))
    return total(parts), sweep([(0, .56, 0), (0, .46, 0), (0, .22, 0), (0, -.22, 0), (0, -.46, 0), (0, -.56, 0)], (.17, .255, .293, .293, .255, .17), 14, .5, 'ember')

def claw():
    c = Clay((-.3, -.4, -.95), (.3, .55, .2), .0125)
    c.chain([(0, 0, .02), (0, -.12, -.3), (0, .06, -.62)], (.13, .1, .07), .05).ball((0, .13, -.68), (.085, .12, .05), k=.05)
    toes = [((-.09, .2, -.7), (-.17, .34, -.69)), ((0, .22, -.7), (0, .39, -.68)), ((.09, .2, -.7), (.17, .34, -.69)), ((0, .04, -.68), (0, -.12, -.72))]
    for a, b in toes: c.chain([a, b], (.042, .032), .03)
    parts = [c.mesh(1100, 'ember', lambda v, free: .34 - .2 * (1 - free) + .05 * waves(v * 7, 2))]
    for a, b in toes:
        a, b = np.array(a), np.array(b); d = unit(b - a); t = np.linspace(0, 1, 6)
        parts.append(sweep(np.array([b + d * .15 * k - np.array((0, 0, .15 * k * k)) for k in t]), .032 * (1 - t) ** .7, 6, .35 + .6 * t, 'gold'))
    for i in range(9): z = -.02 - .065 * i; parts += [scale((s * .07, -.02 - .3 * abs(z) * (z > -.32) - .02, z), (s * .1, -.35, -1), (s * .8, -.6, 0), .15, .055, .34, lift=.35) for s in (-1, 1)]
    for i in range(3): parts.append(bow((0, -.12 - .05 * i, -.14 - .09 * i), (0, -.9, .1), (0, -.1, .5), .26 - .04 * i, .036, (.12, .85), 6))
    return total(parts), None

def tail():  # the end: a brush of flame blades, it starts at y = .5
    parts, dice = [], np.random.default_rng(12)
    for i in range(15):
        a = i * 2.4; far = (i / 15) ** .6; t = np.linspace(0, 1, 8); o = np.array((math.cos(a), 0, math.sin(a))); long = 1.5 - .7 * far + dice.uniform(-.1, .1)
        path = np.array([(0, .5, 0) + o * .1 + np.array((0, -1, .06)) * long * k + o * (.42 * far * math.sin(k * 2.2) + .05 * math.sin(k * 7 + i)) for k in t])
        parts.append(sweep(path, .085 * np.sin(np.pi * np.clip(t * .82 + .18, 0, 1)) ** .8 + 1e-4 * (t < 1), 5, .24 + .66 * t ** 1.2, 'ember' if i % 3 else 'gold', squash=[(.45, 1.3)] * 8, flat=True))
    return total(parts), None

PARTS = {'WyrmHead': skull, 'WyrmJaw': chin, 'WyrmBody': trunk, 'WyrmClaw': claw, 'WyrmTail': tail}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    x, count = 0., 0
    for name, f in PARTS.items():
        skin, core = f()
        for n, m in ((name, skin), (name + 'Core', core)):
            if m is None: continue
            o = publish(n, m, PALETTE); o.location.x = x; count += len(m.f)
        x += 2
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
