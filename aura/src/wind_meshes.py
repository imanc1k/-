"""The new wind hero: the storm hawk (body, wings in two pieces each, also the wings of the cloak), the feathered mantle, the wind blade, the sea of clouds. python (with bpy) wind_meshes.py OUT.glb PALETTE.png
Up is z, forward is y. Colours are the palette rows 'storm' (dark teal to white), 'gold' and 'cloud' (lilac to white) of sculpt.py."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)


def feather(root, way, up, long, wide, tones=(.2, .75), row='storm', bend=.06, steps=4):
    """A flat feather with a raised quill, a round tip and a pale edge; `up` is the side one looks at, `bend` lets the tip hang."""
    way = unit(way); up = unit(np.asarray(up, float) - way * (way @ np.asarray(up, float))); side = np.cross(way, up)
    v, t, f = [], [], []
    shape = [(i / steps, w) for i, w in enumerate(np.interp(np.arange(steps + 1) / steps, (0, .25, .7, .9, 1), (.35, .85, 1, .72, .06)))]
    for s, w in shape:
        mid = np.asarray(root, float) + way * s * long - up * bend * long * s * s
        tone = tones[0] + (tones[1] - tones[0]) * s ** 1.6
        v += [mid + up * wide * .10, mid + side * wide * w / 2, mid - side * wide * w / 2, mid - up * wide * .06]
        t += [tone * .75, min(tone + .16, 1), min(tone + .16, 1), tone * .6]
    for i in range(steps):
        a, b = i * 4, i * 4 + 4
        for p, q in ((0, 1), (2, 0), (1, 3), (3, 2)): f += [(a + p, b + p, b + q), (a + p, b + q, a + q)]
    f = np.array(f)
    m = Mesh(v, f, t, row, flat=True); a, b, c = m.v[m.f].transpose(1, 0, 2)
    core = (m.v[0] + m.v[-4]) / 2; n = np.cross(b - a, c - a); mid = (a + b + c) / 3
    spine = np.asarray(root, float) + np.outer((mid - root) @ way, way) - up * (bend * long * (((mid - root) @ way / long) ** 2)[:, None]) + up * wide * .02
    bad = (n * (mid - spine)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]
    return m


def body():  # the hawk without its wings: about 3 long, the head at +y
    c = Clay((-.55, -1.3, -.55), (.55, 1.5, .6), .022)
    c.ball((0, 0, 0), (.36, .8, .32), k=.05).ball((0, .42, .02), (.33, .45, .3), k=.12)
    c.chain([(0, .7, .06), (0, .95, .15), (0, 1.1, .19)], (.27, .21, .19), .12).ball((0, 1.14, .2), (.19, .25, .175), k=.06)
    c.chain([(0, -.6, 0), (0, -1.05, .03)], (.24, .07), .12)
    for s in (-1, 1): c.rod((s * .1, 1.2, .29), (s * .155, 1.33, .25), .05, .025, .03).ball((s * .175, 1.26, .205), (.03, .055, .04), k=.02, cut=True)  # brows over deep eyes: an angry look
    parts = [c.mesh(1500, 'storm', lambda v, free: np.clip(.1 + .3 * free * smooth(-.3, .3, v[:, 2]) + .55 * smooth(.02, -.3, v[:, 2]) + .1 * waves(v * 5, 4), .03, .9))]
    beak = [(0, 1.32, .2), (0, 1.43, .205), (0, 1.52, .165), (0, 1.555, .07), (0, 1.545, .0)]
    parts.append(sweep(beak, (.105, .09, .062, .03, 0), 6, (.55, .7, .8, .6, .35), 'gold', flat=True))
    parts.append(sweep([(0, 1.3, .115), (0, 1.42, .095), (0, 1.49, .07)], (.07, .045, 0), 6, (.4, .55, .6), 'gold', flat=True))
    for s in (-1, 1): parts.append(sphere(6, 8, .055, 1., 'gold').move(by=(s * .147, 1.265, .212)))
    for ring, (y, r, h, long, tone) in enumerate(((.98, .2, .15, .3, .5), (.8, .25, .1, .36, .42), (.56, .32, .05, .42, .36), (.28, .355, .02, .46, .3), (-.02, .36, 0, .48, .26), (-.32, .33, 0, .46, .24))):  # rows of feathers over the neck and the back
        for i in range(11):
            a = math.radians(-25 + 230 * (i + .5 * (ring % 2)) / 10.5); out = np.array((math.cos(a), 0, math.sin(a)))
            parts.append(feather(out * r * (1, 0, .93) + (0, y, h), np.array((0, -1, 0)) + out * .16, out, long, .2, (tone * .45, tone + .22), steps=3))
    for ring, (y, r, h, long, tone) in enumerate(((1.28, .1, .25, .3, .62), (1.16, .165, .215, .34, .56))):  # a pale crest over the head
        for i in range(9): a = math.radians(-20 + 220 * (i + .5 * (ring % 2)) / 8.5); out = np.array((math.cos(a), 0, math.sin(a))); parts.append(feather(out * r + (0, y, h - .03), np.array((0, -1, 0)) + out * (.22 + .2 * max(out[2], 0)), out, long, .15, (tone * .5, tone + .25), steps=3, bend=-.04))
    for i in range(9):  # the fan of the tail
        a = math.radians((i - 4) * 9.5); parts.append(feather((math.sin(a) * .1, -.85, .05 - abs(i - 4) * .012), (math.sin(a), -math.cos(a), -.06), (0, 0, 1), 1.15 - abs(i - 4) * .05, .24, (.12, .8), bend=.03))
    for s in (-1, 1):  # claws drawn up under the belly
        parts.append(sweep([(s * .16, -.2, -.25), (s * .17, -.34, -.4), (s * .17, -.2, -.47)], (.09, .06, .045), 6, .3, 'storm'))
        for k in (-1, 0, 1): parts.append(sweep([(s * .17, -.22, -.46), (s * .17 + k * .06, -.05, -.5), (s * .17 + k * .075, .03, -.58)], (.035, .028, 0), 5, (.6, .75, .4), 'gold', flat=True))
    return total(parts)


def wing():  # from the shoulder (origin) to the wrist at x = 1.3; the front edge at +y
    bone = [(0, 0, 0), (.4, .06, .05), (.85, .16, .06), (1.32, .22, .02)]
    at = lambda s: np.array([np.interp(s, (0, .3, .65, 1), [b[k] for b in bone]) for k in range(3)])
    parts = [sweep(bone, (.15, .13, .1, .085), 8, (.12, .2, .24, .3), 'storm', squash=[(1, .75)] * 4)]
    for i in range(10): s = i / 9; parts.append(feather(at(s) + (0, -.05, -.05), (.12 + .16 * s, -1, -.03), (0, .06, 1), 1.0 + .16 * s, .25, (.08, .85), bend=.09))
    for i in range(10): s = (i + .4) / 9.6; parts.append(feather(at(s) + (0, -.02, .0), (.1 + .1 * s, -1, .0), (0, .1, 1), .66, .24, (.12, .62), bend=.08))
    for i in range(11): s = i / 10; parts.append(feather(at(s) + (0, .06, .05), (.06, -1, .06), (0, .16, 1), .38, .2, (.1, .5), steps=3, bend=.1))
    for i in range(12): s = i / 11; parts.append(feather(at(s) + (-.05, .12, .045), (.3, -1, .1), (0, .5, 1), .22, .17, (.34, .8), steps=2, bend=.14))
    return total(parts)

def tip():  # the hand of the wing, origin at the wrist: long fingers from back to outwards
    parts = [sweep([(-.05, 0, 0), (.3, .06, 0), (.62, .02, -.02)], (.09, .07, .03), 7, (.25, .3, .4), 'storm', squash=[(1, .75)] * 3)]
    for i in range(10):
        s = i / 9; a = math.radians(-80 + 92 * s ** 1.15)
        parts.append(feather((s * .58, .02 + .04 * s, -.04 + .02 * s), (math.cos(a), math.sin(a), .02 + .08 * s), (0, 0, 1), 1.15 + .62 * math.sin(s * 2.3) ** 1.5, .235 - .05 * s, (.08, .95), bend=.05, steps=5))
    for i in range(8): s = i / 7; a = math.radians(-80 + 80 * s); parts.append(feather((s * .5, .05, .02), (math.cos(a), math.sin(a), .05), (0, 0, 1), .62, .2, (.12, .62)))
    for i in range(7): s = i / 6; a = math.radians(-80 + 66 * s); parts.append(feather((s * .44, .08, .055), (math.cos(a), math.sin(a), .08), (0, .2, 1), .33, .17, (.3, .75), steps=3))
    return total(parts)

mirror = np.diag([-1., 1, 1])


def mantle():  # lies on the shoulders of a body 2 wide and 1 deep, origin at the middle of the neck; the front is open, a gold clasp holds it
    parts = []
    for ring, (rx, ry, z, long, fall, tone) in enumerate(((1.02, .5, -.2, .62, -1.5, (.08, .5)), (.8, .44, -.05, .56, -.75, (.12, .62)), (.55, .4, .07, .48, -.28, (.18, .8)))):
        n = 22 - ring * 3
        for i in range(n):
            a = math.radians(-62 + 304 * i / (n - 1)) ; out = np.array((math.cos(a), math.sin(a), 0)) # the gap looks forwards after the turn below
            root = np.array((out[0] * rx, out[1] * ry, z - .12 * abs(out[0]) ** 2)); parts.append(feather(root, out * (1, .7, 0) + (0, 0, fall), out * .8 + (0, 0, .75), long, .3, tone, steps=3, bend=.12))
    for i in range(13):  # the high collar behind the neck
        a = math.radians(0 + 180 * i / 12); out = np.array((math.cos(a), math.sin(a), 0)); parts.append(feather((out[0] * .5, out[1] * .42, .02), out * .45 + (0, 0, 1), -out + (0, 0, .4), .42 + .22 * math.sin(a), .22, (.15, .7), steps=3, bend=-.12))
    m = total(parts).move(np.diag([1., -1, 1]))  # the open side looks to +y
    gold = [sweep([(-.52, .52, -.1), (-.2, .62, -.2), (0, .64, -.24), (.2, .62, -.2), (.52, .52, -.1)], (.05, .045, .04, .045, .05), 6, .6, 'gold')]
    for s in (-1, 1): gold += [sphere(6, 10, .13, .7, 'gold').move(np.diag([1, .5, 1]), (s * .52, .54, -.1))]
    gold.append(feather((0, .66, -.12), (0, 0, -1), (0, 1, 0), .5, .24, (.5, .95), 'gold', steps=3, bend=0))
    return m + total(gold)


def blade():  # a crescent of cut air, 2 wide, thin as paper at its edge; the edge looks forward
    v, f, t, n = [], [], [], 28
    for i in range(n + 1):
        a = math.radians(-82 + 164 * i / n); w = math.cos(a * .93) ** .8 * .4; out = np.array((math.sin(a), math.cos(a), 0))
        for r, z, tone in ((1, 0, 1), (1 - w * .45, .035 * w * 2, .7), (1 - w, 0, .35), (1 - w * .45, -.035 * w * 2, .7)): v.append(out * r + (0, 0, z)); t.append(tone)
    for i in range(n):
        a, b = i * 4, i * 4 + 4
        for k in range(4): m = (k + 1) % 4; f += [(a + k, a + m, b + m), (a + k, b + m, b + k)]
    m = Mesh(v, f, t, 'storm')
    a, b, c = m.v[m.f].transpose(1, 0, 2); mid = (a + b + c) / 3
    if (np.cross(b - a, c - a)[:, 2] * mid[:, 2]).sum() < 0: m.f = m.f[:, ::-1]
    return m


def bank(seed, wide, deep, high, count):  # one great cloud, about 2 wide, white and golden above, lilac in its folds and below
    def make():
        dice = np.random.default_rng(seed); c = Clay((-1.35, -1.1, -.35), (1.35, 1.1, 1.25), .036)
        for i in range(count):  # big billows, the highest in the middle; curls sit on their upper sides
            a, r = i * 2.4 + dice.uniform(-.4, .4), ((i + .3) / count) ** .55; x, y = math.cos(a) * r * wide, math.sin(a) * r * deep
            size = dice.uniform(.25, .36) * (1.12 - .45 * r); z = (1 - r * r) * high * dice.uniform(.55, .85)
            for q in np.arange(0, z + .01, size * .9): c.ball((x, y, q), size * (1.12 - .25 * q / max(z, .1)), k=.05)
            for d in around(18, i, .12):
                if d[2] > -.1: c.ball(np.array((x, y, z)) + d * size * .9, size * dice.uniform(.26, .5), k=.022)
        return c.mesh(2600, 'cloud', lambda v, free: np.clip(-.12 + .42 * smooth(-.25, high * .8, v[:, 2]) + .72 * smooth(.3, 1., free), .02, 1))
    return make


LONG = (.72, .74, .76, .8, .84, 1.5)  # the six pieces of the cloak from the shoulders to the hem; in the game they swing like links of a chain, so each has its origin in the middle of its upper edge
def cloak(piece):
    """One piece of the cloak: real folds that get deeper towards the hem, dark outside, jade inside, golden edges; the last piece hangs in rags and is embroidered with curls of wind."""
    whole, start, long, last = sum(LONG), sum(LONG[:piece]), LONG[piece], piece == len(LONG) - 1
    def skin(u, d):  # u -1..1 across, d: how far below the shoulders
        k = d / whole; half = 1. + .95 * k ** .85; deep = .035 + .13 * k
        return np.array((u * half, .42 * abs(u) ** 2.2 * (1 - .75 * k) + deep * math.sin(9.2 * u + .5) + deep * .5 * math.sin(17 * u + 2), -(d - start)))
    def dark(u, d): k = d / whole; return .15 + .13 * math.sin(9.2 * u + .5 + math.pi) + .06 * math.sin(17 * u + 2 + math.pi) + .16 * k ** 2
    across = np.r_[-1, -.97, np.linspace(-.9, .9, 41 if last else 23), .97, 1]; down = 9 if last else 4
    dice = np.random.default_rng(12); hem = np.ones(len(across))
    if last:
        rags = np.interp(across, np.linspace(-1, 1, 15), dice.uniform(.55, 1, 15)); hem = rags - dice.uniform(0, .1, len(across))
        for at in (-.72, -.38, -.05, .33, .66): i = int(np.abs(across - at).argmin()); hem[i] = dice.uniform(.1, .32); hem[i - 1] -= .1; hem[i + 1] -= .06
        hem = np.maximum(hem, .1)
    parts = []
    for side in (1, -1):  # outside, inside
        for gold in (False, True):
            v, f, t = [], [], []
            for i, u in enumerate(across):
                for j in range(down + 1): d = start + (long * 1.04) * hem[i] * j / down; v.append(skin(u, d) - (0, .018 * side, 0)); t.append((dark(u, d) + (.3 * (j / down) ** 5 if last else 0)) if side > 0 else .5 + .5 * dark(u, d) + .12 * math.sin(9.2 * u + .5))
            for i in range(len(across) - 1):
                if (i in (0, len(across) - 2)) != gold: continue
                for j in range(down): a, b = i * (down + 1) + j, (i + 1) * (down + 1) + j; q = [(a, b, b + 1), (a, b + 1, a + 1)]; f += q if side > 0 else [x[::-1] for x in q]
            if gold: t = .5 + .9 * (np.array(t) - (.15 if side > 0 else .6))
            parts.append(Mesh(v, f, t, 'gold' if gold else 'storm'))
    if last:
        thread = lambda pts, r: parts.append(sweep([skin(u, start + d) - (0, .035, 0) for u, d in pts], [r] * len(pts), 4, .7, 'gold', flat=True))
        inside = lambda u, d: d < long * np.interp(u, across, hem) - .03
        for d, r in ((.03, .022), (.1, .01)): thread([(u, d) for u in np.linspace(-.93, .93, 30)], r)
        for i, cx in enumerate(np.linspace(-.78, .78, 7)):
            way = 1 if i % 2 else -1; pts = [(cx + way * .085 * math.cos(a) * (1 - a / 9.5), .36 + .15 * math.sin(a) * (1 - a / 9.5)) for a in np.linspace(-2.2, 7.4, 24)]
            pts = [q for q in pts if inside(*q)]
            if len(pts) > 14: thread(pts, .014)
    return total(parts)


PARTS = {'HawkBody': body, 'HawkWing': wing, 'HawkWingL': lambda: wing().move(mirror), 'HawkTip': tip, 'HawkTipL': lambda: tip().move(mirror), 'WindMantle': mantle, 'WindBlade': blade,
         **{f'StormCloak{i + 1}': (lambda i=i: cloak(i)) for i in range(6)},
         'CloudBankA': bank(3, .95, .68, .7, 17), 'CloudBankB': bank(8, 1.0, .72, .38, 19), 'CloudBankC': bank(21, .78, .68, .95, 15)}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 4
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({mid[0]:.3f}, {mid[2]:.3f}, {-mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
