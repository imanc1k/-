"""The lord of the eclipse: a horned giant of black plates over a burning core. python (with bpy) titan_meshes.py OUT.glb PALETTE.png
Every part turns round its joint (the origin); limbs hang down, y is forward. <Name> are the plates, <Name>Core is the light between them."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
from scipy.spatial import cKDTree
import bpy

OUT, PALETTE = sys.argv[1:3]
STEP = .02


def cells(low, high, size, seed):  # one seed per cube of the given size, shaken
    axes = [np.arange(l - size, h + size, size) for l, h in zip(low, high)]
    p = np.stack(np.meshgrid(*axes, indexing='ij'), -1).reshape(-1, 3)
    return cKDTree(p + np.random.default_rng(seed).uniform(-.46, .46, p.shape) * size)

def border(tree, p):  # distance to the next crack
    d, i = tree.query(p.reshape(-1, 3), 2, workers=4)
    a, b = tree.data[i[:, 0]], tree.data[i[:, 1]]
    return ((d[:, 1] ** 2 - d[:, 0] ** 2) / 2 / np.maximum(np.linalg.norm(a - b, axis=1), 1e-6)).reshape(p.shape[:-1])

def armour(body, size, triangles, core, seed, spikes=(), gap=.02, holes=None, puff=.3, calm=None, lamps=None):
    """body: Clay. Plates grow out between the cracks; the core is the same body, thinner."""
    low, high = body.low, body.low + body.step * np.array(body.d.shape)
    tree = cells(low, high, size, seed)
    q = body.p + np.stack([waves(body.p * 2.2, seed + 40 + i) for i in range(3)], -1) * size * .16  # bent cracks
    far = border(tree, q).astype(np.float32)
    if calm is not None: far = far + calm(body.p).astype(np.float32)  # no cracks here
    wide = gap * (1 + .45 * waves(body.p * 3, seed + 9))
    d = np.maximum(body.d - puff * size * smooth(0, .4 * size, far), (wide - far) * .9)
    if holes is not None: d = np.maximum(d, -holes.d)
    shell = Clay(low, high, body.step); shell.d = np.maximum(d, -(body.d + .085)).astype(np.float32)  # hollow: nobody sees the inside
    m = shell.mesh(triangles, 'basalt')
    warp = lambda v: v + np.stack([waves(v * 2.2, seed + 40 + i) for i in range(3)], -1) * size * .16
    m = m.split()
    mid = m.v.reshape(-1, 3, 3).mean(1)
    near, deep = border(tree, warp(mid)) + (0 if calm is None else calm(mid)), body.value(mid)
    n = np.cross(m.v[1::3] - m.v[0::3], m.v[2::3] - m.v[0::3]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
    dice = np.random.default_rng(seed)
    lit = near < gap * 1.55 + .012
    tone = .16 + .2 * np.clip(n[:, 2], 0, 1) + .34 * smooth(.02, .3 * size, deep) + dice.uniform(-.07, .07, len(mid))
    glow = np.clip(.22 + .5 * smooth(.0, -.06, deep) + dice.uniform(-.06, .06, len(mid)), 0, .8)
    row = np.where(lit, ORDER.index('magma'), ORDER.index('basalt'))
    m.uv = np.repeat(np.column_stack([.012 + .976 * np.clip(np.where(lit, glow, tone), 0, 1), 1 - (row + .5) / len(ORDER)]), 3, 0)
    parts = [m]
    for foot, way, long, thick in spikes:  # burning thorns
        foot, way = np.asarray(foot, float), np.asarray(way, float) / np.linalg.norm(way)
        bend = np.array((0, -.25, .55)) if way[2] < .9 else np.array((0, -.4, 0)); t = np.linspace(-.12, 1, 8)
        r = thick * np.clip(1 - np.maximum(t, 0), 0, 1) ** .8 * (1 + .1 * np.sin(t * 30))
        parts.append(sweep(np.array([foot + way * long * k + bend * long * .45 * max(k, 0) ** 2 for k in t]), r, 7, .2 + .2 * t, 'basalt', star=.22, twist=.8).split(.08, seed))
        t2 = np.linspace(.62, 1.0, 5); r2 = thick * (1 - t2) ** .8 * 1.12 + .004
        r2[-1] = 0; parts.append(sweep(np.array([foot + way * long * k * 1.03 + bend * long * .45 * k ** 2 for k in t2]), r2, 7, .35 + .55 * (t2 - .62) / .38, 'magma', star=.22, twist=.8).split())
    inner = Clay(low, high, body.step); inner.d = body.d + .034 + .012 * waves(body.p * 5, seed + 3)
    if holes is not None: inner.d = np.maximum(inner.d, -(holes.d + .07))
    if lamps is not None: inner.d = np.minimum(inner.d, lamps.d)
    c = inner.mesh(core, 'magma', lambda v, free: .62 + .24 * waves(v * 4, seed + 5))
    return total(parts), c

def clay(low, high): return Clay(low, high, STEP)
PARTS = {}
def part(f): PARTS[f.__name__] = f; return f

@part
def TitanTorso():
    c = clay((-1.25, -.72, -.32), (1.25, .8, 1.75))
    c.chain([(0, 0, -.02), (0, -.02, .3), (0, .02, .62)], (.33, .29, .4), .1).ball((0, .03, .92), (.66, .43, .42), turn(12), .12).ball((0, -.12, 1.16), (.56, .36, .3), turn(20), .12)
    for s in (-1, 1):
        c.ball((s * .3, .3, .92), (.31, .17, .25), turn(8, s * 8), .05).ball((s * .82, 0, 1.18), (.34, .32, .3), k=.1).rod((s * .5, -.06, 1.3), (s * .12, .1, 1.46), .2, .17, .1).ball((s * .27, 0, -.1), (.22, .24, .2), k=.08)
        for i in range(3): c.ball((s * .13, .27 + .02 * i, .2 + .18 * i), (.12, .09, .085), k=.025)  # belly
        c.rod((s * .5, .12, .56), (s * .34, .16, .2), .15, .1, .08)
    c.rod((0, .06, 1.36), (0, .24, 1.55), .21, .19, .08)
    sp = []
    for s in (-1, 1):
        sp += [((s * .98, -.05, 1.36), (s * .75, -.1, .9), .5, .115), ((s * .78, -.12, 1.43), (s * .35, -.3, 1), .58, .125), ((s * 1.09, .06, 1.16), (s * 1, 0, .35), .36, .09), ((s * .55, -.24, 1.42), (s * .2, -.6, 1), .5, .11), ((s * .92, .2, 1.32), (s * .5, .6, .7), .3, .08), ((s * .3, -.42, 1.05), (s * .3, -1, .5), .42, .1), ((s * .24, -.36, .7), (s * .25, -1, .3), .32, .08)]
    sp += [((0, -.45, 1.3), (0, -.8, .8), .5, .11), ((0, -.42, .92), (0, -1, .35), .38, .09), ((0, -.3, .5), (0, -1, .2), .3, .075)]
    return armour(c, .3, 7600, 1500, 3, sp)
@part
def TitanHead():  # turns at the neck, looks forward
    c = clay((-.7, -.5, -.42), (.7, .66, 1.05))
    c.ball((0, .1, .16), (.28, .31, .27), k=.05).ball((0, .25, .0), (.22, .24, .22), turn(-12), .06).rod((0, -.1, -.1), (0, -.02, .05), .19, .2, .06)
    for s in (-1, 1): c.rod((s * .25, .28, .3), (s * .03, .47, .15), .06, .055, .03).ball((s * .16, .36, .0), (.075, .1, .07), k=.03).rod((s * .19, .14, -.14), (s * .06, .42, -.25), .08, .065, .04)  # brows, cheeks, jaw
    c.rod((0, .47, .15), (0, .53, .0), .03, .042, .03)
    h = clay((-.7, -.5, -.42), (.7, .66, 1.05))
    for s in (-1, 1):  # angry eyes, burning tears below and scars above them
        h.ball((s * .135, .5, .1), (.104, .2, .034), turn(0, s * -25, s * -10), .008).ball((s * .175, .47, -.0), (.013, .2, .1), turn(0, s * 10), .012).ball((s * .1, .44, .26), (.014, .2, .13), turn(0, s * -14), .012)
    for i in range(9): x = (i - 4) * .046; h.ball((x, .5, -.13 - .011 * abs(i - 4) ** 1.3 + .014 * (i % 2)), (.027, .2, .07 if i % 2 else .03), k=.008)
    eyes = clay((-.7, -.5, -.42), (.7, .66, 1.05))
    for s in (-1, 1): eyes.ball((s * .137, .385, .103), (.112, .07, .036), turn(0, s * -25, s * -22), .005)
    sp = []
    for s in (-1, 1): sp += [((s * .2, -.04, .36), (s * .45, -.45, .8), .3, .075), ((s * .24, .1, .1), (s * 1, -.35, .15), .26, .06), ((s * .1, .3, .36), (s * .2, .15, 1), .22, .05), ((s * .13, .36, -.24), (s * .25, .4, -.8), .16, .05)]
    plates, core = armour(c, .36, 4600, 900, 12, sp, .013, h, .14, lambda p: .3 * smooth(.3, .2, np.linalg.norm((p - (0, .46, .0)) * (.8, .5, .9), axis=-1)), eyes)
    for s in (-1, 1):  # the antlers
        t = np.linspace(0, 1, 13); p = np.column_stack([s * (.17 + .43 * np.sin(t * 2.0)), .1 - .28 * np.sin(t * 2.6) + .1 * t ** 2, .3 + .72 * t ** 1.35]); r = .1 * (1 - t) ** .7 * (1 + .08 * np.sin(t * 40))
        plates = plates + sweep(p, r, 8, .16 + .3 * t, 'basalt', star=.16, twist=s).split(.07, 4)
        k = slice(8, 13); r2 = r[k] * 1.14 + .004; r2[-1] = 0; plates = plates + sweep(p[k] + (0, 0, .004), r2, 8, .3 + .15 * np.arange(5), 'magma', star=.16, twist=s * 5 / 13).split()
        for q, way, long in ((3, (s * .9, .5, .5), .26), (6, (s * .7, .7, .7), .24), (8, (-s * .5, .5, .9), .2)):
            t = np.linspace(0, 1, 6); foot = p[q]; way = np.array(way) / np.linalg.norm(way)
            plates = plates + sweep(np.array([foot + way * long * j + (0, 0, .1 * j * j) for j in t]), .05 * (1 - t) ** .8, 6, .2 + .75 * t ** 2, 'magma', star=.16).split()
    return plates, core
@part
def TitanArm():
    c = clay((-.42, -.42, -1.06), (.42, .42, .34)); c.chain([(0, 0, 0), (0, .02, -.3), (0, 0, -.62), (0, 0, -.86)], (.24, .25, .17, .17), .08).ball((0, .1, -.36), (.18, .16, .26), k=.06).ball((0, -.09, -.4), (.16, .14, .28), k=.06)
    return armour(c, .23, 2300, 500, 21, [((0, -.2, -.82), (0, -1, .2), .34, .085), ((0, -.24, -.3), (0, -1, .5), .26, .07)])
@part
def TitanForearm():
    c = clay((-.5, -.5, -1.16), (.5, .5, .3)); c.chain([(0, 0, 0), (0, 0, -.25), (0, 0, -.62), (0, 0, -.92)], (.18, .23, .3, .22), .08).ball((0, -.1, -.5), (.24, .22, .34), k=.06)
    sp = [((s * .24, -.06 - .05 * i, -.24 - .22 * i), (s * .8, -.7, .55), .4 - .05 * i, .085) for s in (-1, 1) for i in range(3)] + [((0, -.28, -.34), (0, -1, .6), .44, .09), ((0, -.28, -.64), (0, -1, .4), .34, .08)]
    return armour(c, .24, 2800, 600, 31, sp)
@part
def TitanHand():  # three fingers and a thumb on each side: the same for left and right
    c = clay((-.56, -.4, -.98), (.56, .56, .22)); c.chain([(0, 0, .04), (0, .02, -.16), (0, .04, -.3)], (.18, .22, .23), .06)
    claws = []
    for x, a, long in ((-.17, -10, .92), (0, 0, 1.), (.17, 10, .92)):
        p, bend, pts = np.array((x, .06, -.36)), 0, [np.array((x, .06, -.36))]
        for part_, curl in ((.24, 14), (.2, 34), (.12, 26)): bend += math.radians(curl); p = p + np.array((math.sin(math.radians(a)) * math.cos(bend), math.sin(bend), -math.cos(bend))) * part_ * long; pts.append(p)
        c.chain(pts, (.115, .1, .088, .066), .03); claws.append((pts[2], pts[3]))
    for s in (-1, 1): pts = [np.array(q) for q in ((s * .17, .06, -.12), (s * .34, .18, -.24), (s * .33, .32, -.38), (s * .28, .38, -.48))]; c.chain(pts, (.115, .098, .08, .06), .03); claws.append((pts[2], pts[3]))
    plates, core = armour(c, .27, 3000, 700, 41, [((s * .12, -.16, -.16), (s * .3, -.8, .5), .24, .06) for s in (-1, 1)], .014, puff=.16)
    for a, b in claws: way = (b - a) / np.linalg.norm(b - a); t = np.linspace(0, 1, 7); plates = plates + sweep(np.array([b - way * .03 + way * .26 * k + np.array((0, .07, -.03)) * k * k for k in t]), .07 * (1 - t) ** .7, 7, .25 + .7 * t, 'magma').split()
    return plates, core
@part
def TitanThigh():
    c = clay((-.44, -.44, -1.04), (.44, .44, .34)); c.chain([(0, 0, 0), (0, .04, -.36), (0, .02, -.8)], (.28, .29, .2), .08).ball((0, .13, -.4), (.2, .2, .32), k=.06)
    return armour(c, .25, 2200, 500, 51, [((0, .22, -.78), (0, 1, .5), .24, .08)])
@part
def TitanShin():
    c = clay((-.5, -.56, -1.2), (.5, .74, .3)); c.chain([(0, 0, 0), (0, -.05, -.34), (0, 0, -.86)], (.2, .23, .2), .08).ball((0, .16, -1.0), (.24, .4, .15), k=.08)
    for s in (-1, 0, 1): c.rod((s * .14, .36, -1.02), (s * .2, .56, -1.07), .1, .07, .03)
    sp = [((0, .16, -.06), (0, .9, .9), .34, .09), ((0, -.24, -.4), (0, -1, .4), .3, .075)] + [((s * .19, .0, -.3), (s * 1, -.3, .6), .24, .065) for s in (-1, 1)]
    return armour(c, .24, 2600, 600, 61, sp)

@part
def Shard():  # floats in the black sky
    dice = np.random.default_rng(5); t = np.array([-1, -.62, -.1, .4, .78, 1]); w = np.array([0, .13, .24, .2, .1, 0]); v, f = [], []
    a = np.array([0, 1.3, 2.4, 3.6, 5.]) ; n = len(a); shift = np.cumsum(dice.uniform(-.05, .05, (6, 2)), 0)
    for i in range(6):
        for j in range(n): r = w[i] * dice.uniform(.72, 1.25) + 1e-4; v.append((shift[i, 0] + math.cos(a[j]) * r, shift[i, 1] + math.sin(a[j]) * r * .6, t[i] * .8 + dice.uniform(-.05, .05) * (0 < i < 5)))
    for i in range(5):
        for j in range(n): p, q, r_, s = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; f += [(p, q, r_), (p, r_, s)]
    m = Mesh(v, f, .3, 'basalt').split(.12, 6); mid = m.v.reshape(-1, 3, 3).mean(1); hot = np.random.default_rng(8).random(len(mid)) < .2
    m.uv = np.repeat(np.column_stack([np.where(hot, .45, m.uv[::3, 0]), np.where(hot, 1 - (ORDER.index('magma') + .5) / len(ORDER), m.uv[::3, 1])]), 3, 0)
    return m, None

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    x, count = 0., 0
    for name, f in PARTS.items():
        if sys.argv[3:] and name not in sys.argv[3:]: continue
        plates, core = f()
        for n, m in ((name, plates), (name + 'Core', core)):
            if m is None: continue
            o = publish(n, m, PALETTE); o.location.x = x; count += len(m.f)
        x += 3
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
