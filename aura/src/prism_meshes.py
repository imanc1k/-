"""The devourer of powers, made anew: splintered wings of pure light on black bones, a sword as tall as he is (one half night, the other light), black armour whose seams burn, pieces for his powers.
python (with bpy) prism_meshes.py OUT.glb PALETTE.png
Up is z, forward is y. Everything called ...Lit carries no picture in the game: it is neon in a colour that changes all the time (VoidFX.hue), so it has to be a shape of its own. Offsets are in HeroKit."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt
from sculpt import *
import bpy

ROWS['abyss'] = [(4, 4, 9), (9, 9, 18), (15, 15, 29), (24, 24, 44), (38, 38, 66), (62, 63, 98), (112, 116, 160), (208, 214, 240)]
sculpt.ORDER[:] = list(ROWS)
OUT, PALETTE = sys.argv[1:3]
L = 'abyss'


def leaf(spine, left, right, tone, row=L, thick=.012, ridge=2.):
    """A flat blade along `spine` (x, z), `left` and `right`: how far it reaches to both sides; its middle stands out. tone: (edge, middle) for every place."""
    s = np.array(spine, float); n = len(s); left, right = (np.broadcast_to(k, n) for k in (left, right)); way = np.gradient(s, axis=0); way /= np.maximum(np.linalg.norm(way, axis=1, keepdims=True), 1e-9); off = np.column_stack([way[:, 1], -way[:, 0]])
    v, t, f = [], [], []
    for i in range(n):
        a, b = s[i] - off[i] * left[i], s[i] + off[i] * right[i]; h = thick * ridge * (1 - .8 * i / (n - 1))
        v += [(a[0], 0, a[1]), (s[i][0], h, s[i][1]), (b[0], 0, b[1]), (s[i][0], -h, s[i][1])]; t += [tone[i][0], tone[i][1], tone[i][0], tone[i][1]] if np.ndim(tone) else [tone] * 4
    for i in range(n - 1):
        for j in range(4): a, b, c, d = 4 * i + j, 4 * i + (j + 1) % 4, 4 * i + 4 + (j + 1) % 4, 4 * i + 4 + j; f += [(a, c, b), (a, d, c)]
    m = Mesh(v, f, t, row); a, b, c = m.v[m.f].transpose(1, 0, 2); mid = np.column_stack([s[m.f[:, 0] // 4][:, 0], np.zeros(len(m.f)), s[m.f[:, 0] // 4][:, 1]])
    if (np.cross(b - a, c - a) * ((a + b + c) / 3 - mid)).sum() < 0: m.f = m.f[:, ::-1]
    return m.split(0)


# One feather of the wings, 1 long from 0 up: a long splinter with a hooked point, thinner ones break off its rear edge like lightning. `core` gives the white-hot line inside it.
def shard(bend, barbs, seed, core=False):
    r = np.random.default_rng(seed); path = lambda t: np.column_stack([bend * t ** 2.1 - .05 * np.sin(np.pi * t), t]); t = np.linspace(0, 1, 9)
    full = np.interp(t, (0, .12, .4, .72, 1), (.02, .062, .088, .058, 0)); k = .2 if core else 1; thick = .03 if core else .016
    m = leaf(path(t) if not core else path(t * .95), full * .5 * k, full * k, .6, thick=thick)
    for i, at in enumerate(np.linspace(.16, .74, barbs)):  # they leave the rear edge and bend towards the tip
        long = (.34 - .2 * abs(at - .42)) * r.uniform(.85, 1.15); u = np.linspace(0, 1, 5); a = math.radians(48 - 20 * at); p = path(np.array([at]))[0] + (.03, 0)
        side = np.column_stack([p[0] + math.sin(a) * long * u * (1 - .28 * u), p[1] + math.cos(a) * long * u + .1 * long * u ** 2]); w = np.array([.036, .05, .036, .018, 0]) * (1.1 - .4 * at)
        m = m + leaf(side, w * .6 * k, w * k, .6, thick=thick * .8)
    if not core:
        for i in range(3):  # splinters that do not touch it any more
            at = .5 + .19 * i; p = path(np.array([at]))[0] + (.15 - .035 * i, .03); long = .13 - .02 * i; m = m + leaf([(p[0], p[1]), (p[0] + .012, p[1] + long * .5), (p[0] + .035, p[1] + long)], (0, .016, 0), (0, .02, 0), .6, thick=.01)
    return m


def bone():  # the arm of a wing (right side) from the back at 0 out and up to (1, .62): black claws, joint after joint, a hook at the end
    curve = lambda t: (t, .02 * math.sin(3 * t), .86 * t ** .7 - .24 * t ** 3); q = np.linspace(0, 1, 4); m = None
    for i in range(3):  # three long plates that overlap
        u = np.linspace(q[i] - .03 * (i > 0), min(q[i + 1] + .09, 1.12), 6); w = np.array([.05, .1, .092, .07, .04, 0]) * (1.12 - .2 * i); p = np.array([curve(max(t, 0)) for t in u]); p[-1] += (.02, 0, .07)
        k = sweep(p, w, 5, .3 + .3 * np.linspace(0, 1, 6), L, flat=True, squash=[(1, .62)] * 6); m = k if m is None else m + k
    for a, h in ((.2, .2), (.44, .3), (.7, .34), (.95, .28)):  # thorns
        x, _, z = curve(a); m = m + sweep([(x, 0, z), (x + .02, 0, z + h * .55), (x + .1, 0, z + h)], (.05, .032, 0), 4, (.3, .55, 1), L, flat=True, squash=[(1, .5)] * 3)
    return m


def bone_lit():
    curve = lambda t: (t, .02 * math.sin(3 * t), .86 * t ** .7 - .24 * t ** 3); q = np.linspace(.02, 1.02, 9); m = sweep([(x, .062, z + .01) for x, _, z in map(curve, q)], .02 * (1 - q * .6), 4, .8, L)
    m = m + sweep([(x, -.062, z + .01) for x, _, z in map(curve, q)], .02 * (1 - q * .6), 4, .8, L)
    for a in (.33, .66): x, _, z = curve(a); m = m + sweep([(x, 0, z - .075), (x, 0, z), (x, 0, z + .075)], (0, .085, 0), 4, .9, L, flat=True)
    return m


# The sword: hand at 0, point at 1. One long back of night with teeth, before it a blade of light that is wider than the back; between them a gap one can see through.
SPINE = np.linspace(.14, 1, 12)
def sword():
    q = (SPINE - .14) / .86; w = np.interp(q, (0, .08, .5, .82, 1), (.05, .068, .056, .042, 0)); m = leaf([(-.012 - .02 * math.sin(math.pi * t) + .035 * t ** 3, z) for t, z in zip(q, SPINE)], w * 1.05, w * .3, [(.62, .24)] * 12, thick=.02, ridge=1.5)
    for i, z in enumerate((.3, .45, .59, .72)):  # teeth on the back
        k = 1 - .17 * i; m = m + leaf([(-.055, z), (-.095 * k - .01, z + .045), (-.125 * k - .012, z + .105)], (.026 * k, .018 * k, 0), (.026 * k, .018 * k, 0), [(.7, .3)] * 3, thick=.014, ridge=1.5)
    for s in (1, -1):  # guard: two horns on each side, the front one sweeps along the blade
        for ang, long, w0 in ((74, .22, .034), (118, .13, .026)):
            a = math.radians(ang); u = np.linspace(0, 1, 6); c = [(s * math.sin(a - .75 * t) * long * t, .1 + math.cos(a - .75 * t) * long * t) for t in u]; w = w0 * np.array([.8, 1, .9, .66, .36, 0]); m = m + leaf(c, w, w, [(.75 - .1 * t, .3) for t in u], thick=.02, ridge=1.4)
    m = m + sweep([(0, 0, .13), (0, 0, .07), (0, 0, -.16)], (.022, .016, .013), 6, (.4, .3, .2), L, flat=True)
    for z in (-.12, -.08, -.04, 0): m = m + sweep([(0, 0, z - .006), (0, 0, z + .006)], (.018, .018), 6, .55, L, flat=True)
    return m


def sword_lit():
    q = (SPINE - .14) / .86; w = np.interp(q, (0, .07, .3, .62, .86, 1), (.03, .078, .07, .066, .05, 0)); m = leaf([(.032 - .012 * math.sin(math.pi * t) - .006 * t, z + .012) for t, z in zip(q, SPINE)], w * .16, w, .8, thick=.012, ridge=1.6)
    m = m + sweep([(0, 0, .06), (0, 0, .1), (0, 0, .15)], (0, .044, 0), 4, 1, L, flat=True) + sweep([(0, 0, -.16), (0, 0, -.19), (0, 0, -.25)], (.008, .03, 0), 4, 1, L, flat=True)  # hearts in guard and pommel
    for z in (.34, .48, .61): m = m + leaf([(-.03, z), (-.03, z + .03), (-.024, z + .06)], (0, .01, 0), (0, .01, 0), .9, thick=.03)  # holes in the back, light behind them
    return m


def tone(seed, lift=0.):
    def f(v, free): return np.clip(.3 + lift + .14 * smooth(-.8, .8, v[:, 2] / max(np.abs(v[:, 2]).max(), .01)) + .05 * waves(v * 5, seed) + .42 * smooth(.72, 1., free) - .25 * smooth(.55, .2, free), .02, .9)
    return f


def plate():  # breastplate and light: the body in it is 2 wide, 1 deep and 1.7 high
    c = Clay((-1.4, -1.0, -1.1), (1.4, 1.1, 1.15), .036); x, y, z = (c.p[..., i] for i in range(3)); ax = np.abs(x)
    waist = 1 - .15 * smooth(.1, -.9, z); front = y > 0; keel = .2 * np.clip(1 - ax / .8, 0, 1) * smooth(-.75, .25, z) * front
    q = np.stack([np.maximum(ax - .8 * waist, 0), np.maximum(np.abs(y) - .27 - keel, 0)], -1); r = np.linalg.norm(q, axis=-1); steps = .045 * (((z * 2.6 - ax * 1.7 * front) % 1) > .5) * (z < .22)
    shell = np.abs(r - .32 - steps) - .045; top = .84 - .8 * np.clip(.42 - ax, 0, 1) * front - z; low = z + .94 - .55 * np.clip(ax, 0, .7) * front; arm = np.where(ax > .7, np.hypot(y, z - .5) - .5, 9)
    edge = np.minimum(np.minimum(low, top), arm); c.d = np.maximum(shell, -edge).astype(np.float32); body = c.d.copy(); dark = c.mesh(1500, L, tone(3))
    c.d = np.maximum(np.abs(r - .335) - .052, np.abs(edge - .03) - .022).astype(np.float32); lit = c.mesh(600, L, .8); c.d = body
    def on(points, w):
        out = []; ys = np.linspace(1.05, 0, 160)
        for a, b in points:
            hit = np.nonzero(c.value(np.column_stack([np.full(160, a), ys, np.full(160, b)])) < .004)[0]
            if len(hit): out.append((a, ys[hit[0]] + .008, b))
        return sweep(out, np.r_[np.full(len(out) - 1, w), w * .3], 4, .9, L)
    for s in (-1, 1): lit = lit + on([(s * .14, .02), (s * .32, .18), (s * .54, .3), (s * .74, .34)], .034) + on([(s * .12, -.14), (s * .28, -.3), (s * .5, -.38)], .028)
    return dark, lit + sweep([(0, .74, .34), (0, .86, .02), (0, .7, -.44)], (0, .2, 0), 4, 1, L, flat=True, squash=[(1, .5)] * 3)


def pauldron():  # shoulder: three claws that sweep out and up, the outside looks along +y; about 1.5 wide
    c = Clay((-.95, -.8, -.9), (.95, 1.05, .95), .034); p = c.p; rad = np.sqrt((p[..., 0] / 1.0) ** 2 + ((p[..., 1] - .02) / .95) ** 2 + (p[..., 2] / .94) ** 2); ax = np.abs(p[..., 0])
    edge = np.minimum(p[..., 2] + .34 - .55 * np.clip(.6 - ax, 0, 1), p[..., 1] + .12); c.d = np.maximum(np.abs(rad - .68) - .05, -edge).astype(np.float32); dark = c.mesh(700, L, tone(8))
    c.d = np.maximum(np.abs(rad - .69) - .062, np.abs(edge - .03) - .028).astype(np.float32); lit = c.mesh(380, L, .8)
    for i, (z, y, long) in enumerate(((.42, .42, 1.25), (.18, .62, .92), (-.08, .68, .6))):
        u = np.linspace(0, 1, 6); b = [(-.44 * t * t * long, y + long * .6 * t, z + long * (.74 * t ** 1.5) - .02) for t in u]
        dark = dark + sweep(b, np.array([.2, .22, .19, .14, .075, 0]) * (1 - .14 * i), 4, .22 + .55 * u, L, flat=True, squash=[(1, .34)] * 6); lit = lit + sweep([(x, yy + .02, zz + .07 * (1 - t)) for (x, yy, zz), t in zip(b, u)], .028 * (1 - u * .85), 4, .9, L)
    return dark, lit


def bracer():  # round an arm that runs along z (radius 1), 2 high; its back looks along +y with a fin of light
    c = Clay((-1.4, -1.4, -1.25), (1.4, 1.5, 1.4), .045); p = c.p; a = np.arctan2(p[..., 0], p[..., 1]); rad = np.hypot(p[..., 0], p[..., 1]); z = p[..., 2]; wide = 1.04 + .12 * z
    high = .7 + .55 * np.clip(1 - np.abs(a) / .8, 0, 1); low = -.9 + .3 * np.clip(1 - np.abs(np.abs(a) - 1.2) / .7, 0, 1); edge = np.minimum(high - z, z - low); step = .07 * (((z * 1.5 + .35 * np.abs(a)) % 1) > .5)
    c.d = np.maximum(np.abs(rad - wide - step - .1 * np.clip(1 - np.abs(a) / .3, 0, 1)) - .06, -edge).astype(np.float32); dark = c.mesh(750, L, tone(5))
    c.d = np.maximum(np.abs(rad - wide - .03) - .09, np.abs(edge - .04) - .045).astype(np.float32); lit = c.mesh(360, L, .8)
    for i, long in enumerate((1.5, 1.1, .7)):
        u = np.linspace(0, 1, 5); lit = lit + sweep([(0, 1.1 + .42 * long * t, .55 - .5 * i + long * t ** 1.2) for t in u], np.array([.13, .15, .12, .07, 0]), 4, .9, L, flat=True, squash=[(.35, 1)] * 5)
    return dark, lit


def crown():  # a band round the brow (the head is a ball of radius 1 round 0), two pairs of horns swept back; the eyes stay free
    q = np.linspace(-1.9, 1.9, 21); band = [(math.sin(a) * 1.06, math.cos(a) * 1.06, .34 + .2 * math.cos(a) ** 8 - .02 * a * a) for a in q]
    dark = sweep(band, .08 - .012 * np.abs(q), 4, .5, L, flat=True); lit = sweep([(x * 1.05, y * 1.05, z + .01) for x, y, z in band], [.028] * 21, 4, .9, L) + sweep([(0, 1.04, .2), (0, 1.18, .52), (0, 1.02, 1.2)], (0, .15, 0), 4, 1, L, flat=True, squash=[(1, .5)] * 3)
    for s in (-1, 1):
        for i, (a, long, rise) in enumerate(((.95, 1.9, 1.05), (1.4, 1.5, .5))):
            x, y = math.sin(a) * 1.05, math.cos(a) * 1.05; u = np.linspace(0, 1, 7); b = [(s * (x + .3 * long * math.sin(t * 1.9) * .6), y - long * t * .9, .36 + rise * long * t ** 1.1 - .2 * math.sin(math.pi * t)) for t in u]
            dark = dark + sweep(b, np.array([.13, .17, .15, .125, .095, .05, 0]) * (1 - .12 * i), 5, .3 + .5 * u, L, flat=True, squash=[(.6, 1)] * 7); lit = lit + sweep([(xx + s * .07, yy, zz + .03) for xx, yy, zz in b], .03 * (1 - u * .85), 4, .9, L)
    return dark, lit


def crystal():  # a long cut stone, 2 high: what he tears out of people, what grows out of the floor
    n = 6; rings = ((-1, 0), (-.42, .27), (.3, .31), (1, 0)); v = [(math.cos(TAU6 * i) * r * (1 + .16 * (i % 2)), math.sin(TAU6 * i) * r, z) for z, r in rings for i in range(n)]; f = []
    for k in range(3):
        for i in range(n): a, b, c, d = k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i; f += [(a, b, c)] * (k < 2) + [(a, c, d)] * (k > 0) + [(a, b, d)] * (k == 2)
    m = Mesh(v, f, .8, L); a, b, c = m.v[m.f].transpose(1, 0, 2); wrong = (np.cross(b - a, c - a) * (a + b + c)).sum(1) < 0; m.f[wrong] = m.f[wrong][:, ::-1]
    return m.split(0)
TAU6 = 2 * math.pi / 6


def hand(lit):  # a claw of light, the wrist at 0, open towards +z, 1.3 long; the palm looks along +y
    m = None
    for i, (x, long, lean) in enumerate(((-.34, .62, -20), (-.13, .82, -7), (.1, .84, 5), (.31, .7, 18), (-.42, .5, -62))):
        root = np.array([x * .9, 0, .5 - .16 * (i == 4)]); a = math.radians(lean); u = np.linspace(0, 1, 7); bow = .42 * np.sin(u * 2.2) * long * .55
        p = np.column_stack([root[0] + math.sin(a) * long * u, .24 * np.sin(np.pi * u * .9) * -1 + bow * u * 1.7, root[2] + math.cos(a) * long * u]); w = np.array([.08, .098, .078, .088, .066, .045, 0]) * (.34 if lit else 1)
        if lit: p[:, 1] += -.075
        k = sweep(p, w, 5, .5, L, flat=True); m = k if m is None else m + k
    if not lit: m = m + sweep([(0, 0, -.12), (0, 0, .1), (-.03, 0, .36), (-.02, 0, .56)], (.13, .2, .38, .3), 8, .5, L, flat=True, squash=[(1, .42)] * 4)
    return m


def arc():  # a cut that hangs in the air: a crescent of 200 degrees round 0 in the plane x-z, outer radius 1, sharp at both ends and at its rim
    n = 33; a = np.linspace(-1.75, 1.75, n); k = np.cos(a / 1.75 * math.pi / 2) ** .7; v, f = [], []
    for b, w in zip(a, k):
        for r, h in ((1, 0), (1 - .16 * w, .035 * w), (1 - .42 * w, 0), (1 - .16 * w, -.035 * w)): v.append((math.sin(b) * r, h, math.cos(b) * r))
    for i in range(n - 1):
        for j in range(4): p, q, r, s = 4 * i + j, 4 * i + (j + 1) % 4, 4 * i + 4 + (j + 1) % 4, 4 * i + 4 + j; f += [(p, q, r), (p, r, s)]
    return Mesh(v, f, .8, L)


def arrow():  # a drill of light round somebody who falls: four bent blades that meet at the point (0, 0, 1)
    m = None
    for i in range(4):
        u = np.linspace(0, 1, 10); a = i * math.pi / 2 + 1.9 * u; r = .52 * (1 - u) ** .62; p = np.column_stack([np.cos(a) * r, np.sin(a) * r, u ** 1.1]); k = sweep(p, np.interp(u, (0, .3, .8, 1), (0, .075, .05, 0)), 4, .8, L, flat=True, squash=[(1.6, .5)] * 10); m = k if m is None else m + k
    return m


def pair(name, two): return {name: lambda: two[0], name + 'Lit': lambda: two[1]}
def mirrored(m): return m.move(size=(-1, 1, 1))
P_ = pauldron()
PARTS = {'PrismShardA': lambda: shard(.24, 4, 2), 'PrismShardB': lambda: shard(.12, 5, 7), 'PrismCoreA': lambda: shard(.24, 4, 2, True), 'PrismCoreB': lambda: shard(.12, 5, 7, True), 'PrismBone': bone, 'PrismBoneLit': bone_lit, 'PrismBoneL': lambda: mirrored(bone()), 'PrismBoneLitL': lambda: mirrored(bone_lit()),
         'PrismSword': sword, 'PrismSwordLit': sword_lit, **pair('PrismPlate', plate()), 'PrismPauldron': lambda: P_[0], 'PrismPauldronLit': lambda: P_[1], 'PrismPauldronL': lambda: mirrored(P_[0]), 'PrismPauldronLitL': lambda: mirrored(P_[1]),
         **pair('PrismBracer', bracer()), **pair('PrismCrown', crown()), 'PrismCrystal': crystal, 'PrismHand': lambda: hand(False), 'PrismHandLit': lambda: hand(True), 'PrismArc': arc, 'PrismArrow': arrow}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 2.9
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
