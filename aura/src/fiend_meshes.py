"""The new demon: horns, a cage of ribs with a crystal heart in it, claws for his arms, the hands of the abyss, the frame of a gate, and the body of his true form. python (with bpy) fiend_meshes.py OUT.glb PALETTE.png [PREVIEW]
Up is z, forward is y. Palette rows of sculpt.py: 'fiend' (black flesh with a red sheen), 'gore' (what glows in it), 'basalt' (horn and claw)."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]
L = np.linspace
A3 = lambda *p: np.array(p, float)


def flesh(seed, low=0., size=6.):  # wet and black, only free edges and high places catch the light
    def tone(v, free): return np.clip(.12 + low + .27 * smooth(.6, 1., free) + .11 * waves(v * size, seed) - .16 * smooth(.5, .15, free), .02, .9)
    return tone
def horn(points, thick, rings=0., sides=9, tip=.95, base=.08, row='fiend'):  # rough at the root, its point glows
    n = len(points); t = L(0, 1, n); r = thick * (1 - t) ** .75 * (1 + rings * np.sin(t * 40)); r[-1] = 0
    return sweep(points, r, sides, base + (tip - base) * t ** 2.6, row, star=.14, twist=.9)
def bent(p, q, r, n=10):  # a curve through a corner
    t = L(0, 1, n)[:, None]; p, q, r = A3(*p), A3(*q), A3(*r); return p * (1 - t) ** 2 + 2 * q * t * (1 - t) + r * t * t
def vein(c, line, thick, way=(0, 1, 0), start=1.2, deep=2.4, tone=.6):  # glows out of a body of clay along a line: rows of places that are thrown against it from `way`
    way = A3(*way) / np.linalg.norm(way); s = L(0, deep, 220)[:, None]; q = []
    for p in line:
        ray = A3(*p) + way * start - way * s; d = c.value(ray); hit = np.nonzero(d < .004)[0]
        if len(hit): q.append(ray[hit[0]])
    if len(q) < 2: return None
    t = np.full(len(q), thick); t[-1] *= .25; t[0] *= .5
    return sweep(q, t, 4, L(tone + .22, tone - .15, len(q)), 'gore')
def jag(a, b, n, shake, seed):
    r = np.random.default_rng(seed); a, b = A3(*a), A3(*b); k = L(0, 1, n); return [a + (b - a) * t + (r.normal(0, shake, 3) if 0 < t < 1 else 0) for t in k]
def join(*parts): return total([p for p in parts if p is not None])


def horns():  # the head (1 wide) is at the origin; a great pair that sweeps back and up, a small pair in front, a row over the brow
    m = []
    for s in (-1, 1):
        t = L(0, 1, 16); p = np.column_stack([s * (.4 + .46 * np.sin(t * 2.5)), -.05 - .5 * np.sin(t * 2.2) + .2 * t ** 3, .3 + .95 * t ** 1.5]); m.append(horn(p, .135, .1, 9))
        m.append(horn(bent((s * .24, .4, .42), (s * .4, .66, .62), (s * .3, .7, .92), 9), .066, .08, 7))
        m.append(horn(bent((s * .5, .12, .08), (s * .8, .14, .08), (s * .86, .02, .34), 8), .055, .08, 7))
    return total(m)


def cage():  # ribs that hold him from behind like the fingers of two hands; in front is a gap, there beats the heart. The body in it is 2 wide, 1 deep, 1.7 high
    m = []
    spine = [(0, -.62 - .05 * math.sin(k * 3), .85 - 1.5 * k) for k in L(0, 1, 12)]; m.append(sweep(spine, .085 + .02 * np.sin(L(0, 44, 12)), 8, .2, 'fiend', star=.2))
    for i in range(6): z = .74 - 1.28 * i / 5; m.append(horn([(0, -.62, z), (0, -.8, z + .02), (0, -.98 + .02 * i, z + .14)], .06, 0, 6))
    for s in (-1, 1):
        for i, (z, drop, gap, thick) in enumerate(((.62, -.06, .3, .085), (.34, -.14, .2, .085), (.04, -.13, .23, .075), (-.27, -.08, .36, .066), (-.55, 0., .56, .055))):
            a = L(0, 1, 15); x = 1.13 * np.sin(np.pi * (.03 + .8 * a)) ** .62; y = -.64 * np.cos(np.pi * a ** .92) * 1.02; x = np.where(a > .55, x * (1 - smooth(.55, 1, a)) + gap * smooth(.55, 1, a) + (1 - smooth(.55, 1, a)) * 0, x)
            q = np.column_stack([s * x, y + .06 * smooth(.6, 1, a), z + drop * a + .1 * np.sin(np.pi * a)]); r = thick * (1.05 - .3 * a) * np.where(a > .86, np.sqrt(np.clip((1 - a) / .14, 0, 1)), 1)
            m.append(sweep(q, r, 7, .1 + .24 * a + .5 * a ** 7, 'fiend', star=.1, squash=[(1, .8)] * 15))
        m.append(horn(bent((s * .1, -.6, .8), (s * .75, -.5, 1.06), (s * .7, .3, .72), 10), .08, .05, 7))
    return total(m)


def heart():  # a rough crystal in the shape of a heart, 1 high, three veins on its top
    c = Clay((-.62, -.5, -.72), (.62, .5, .6), .035)
    c.rod((-.2, 0, .16), (.02, 0, -.46), .27, .05, .1).rod((.2, 0, .12), (0, 0, -.46), .25, .05, .1).ball((0, .02, -.05), (.3, .26, .3), k=.1)
    m = c.mesh(130, 'gore', lambda v, free: .3 + .4 * smooth(-.5, .4, v[:, 2]) + .1 * waves(v * 7, 4)).split(.13, 3)
    for p, q, r, t in (((-.12, 0, .3), (-.16, -.04, .5), (-.32, -.06, .62), .075), ((.06, 0, .3), (.06, .02, .55), (.2, .04, .68), .085), ((.2, 0, .26), (.36, .02, .4), (.46, 0, .52), .055)): m = m + sweep(bent(p, q, r, 5), (t, t * .9, t * .8, t * .75, t * .5), 5, (.5, .4, .3, .2, .12), 'gore', flat=True)
    return m


def gauntlet():  # the forearm (radius .5) goes along z, fingers point down to -1.5; the outside looks along +y
    c = Clay((-.85, -.85, -1.1), (.85, 1., 1.1), .034); p = c.p; x, y, z = p[..., 0], p[..., 1], p[..., 2]; rad = np.hypot(x, y); a = np.arctan2(x, y); d = np.full(c.d.shape, 9., np.float32)
    for i, (z0, r0) in enumerate(((.62, .6), (.12, .58), (-.38, .59))):
        point = z0 - .5 - .22 * np.cos(np.clip(a, -1.5, 1.5)) + .1 * np.abs(np.sin(a * 2.5)); d = np.minimum(d, np.maximum(np.maximum(np.abs(rad - r0 - .1 * (z0 + .3 - z)) - .045, z - z0 - .12 - .14 * np.cos(a)), point - z))
    c.d = d.astype(np.float32); m = [c.mesh(1300, 'fiend', flesh(5, .02))]
    for i, (z, l) in enumerate(((.62, .62), (.22, .5), (-.16, .38))): m.append(horn(bent((0, .5, z), (0, .86, z - .02), (0, .74 + l * .5, z + l), 8), .1, .06, 7))
    for i, x in enumerate((-.36, -.13, .12, .35)): m.append(horn(bent((x, .3 - .1 * abs(x), -.74), (x * 1.25, .42, -1.12), (x * 1.3, .1, -1.6 + abs(x) * .4), 9), .085, .04, 7, .98, .16))
    m.append(horn(bent((-.5, -.05, -.7), (-.78, 0, -.96), (-.62, -.16, -1.3), 8), .08, .04, 7, .98, .16))
    for l in (jag((-.3, .4, .5), (-.12, .4, -.6), 7, .05, 2), jag((.34, .4, .56), (.18, .4, -.5), 7, .05, 6)): m.append(vein(c, l, .024))
    return join(*m)


def pauldron():  # a shoulder of horn: overlapping scales, three spikes; the outside looks along +y, up is z; about 1.5 wide
    c = Clay((-1., -.8, -.9), (1., 1.1, 1.), .036); d = np.full(c.d.shape, 9., np.float32)
    for i, (low, r0, lift) in enumerate(((.05, .64, .3), (-.3, .7, .08), (-.62, .73, -.14))):
        q = c.p - np.array([0, .02 + .05 * i, lift - .3], np.float32); rad = np.sqrt((q[..., 0] / 1.02) ** 2 + (q[..., 1] / .95) ** 2 + (q[..., 2] / .94) ** 2)
        x = c.p[..., 0]; edge = c.p[..., 2] - low + .26 * np.abs(((x * 1.9 + .5 * i) % 1) * 2 - 1); side = q[..., 1] - .04 - .14 * np.abs(q[..., 0]); d = np.minimum(d, np.maximum(np.maximum(np.abs(rad - r0) - .046, -np.minimum(edge, side)), c.p[..., 2] - low - .56 if i else -9))
    c.d = d.astype(np.float32); m = [c.mesh(1200, 'fiend', flesh(9, .02))]
    for x, l in ((-.36, .5), (0, .82), (.36, .5)): m.append(horn(bent((x, .3, .42), (x * 1.3, .74, .6), (x * 1.5, .72 + .1 * l, .62 + l), 9), .11 if x == 0 else .08, .07, 8))
    return join(*m)


def hand(spread, curl, thumb, triangles, seed):  # origin: the wrist, fingers up, the palm looks forward. Long bones, big joints, claws as long as a joint; its veins glow
    c = Clay((-.46, -.24, -.42), (.46, .62, 1.12), .0125)
    c.chain([(0, -.02, -.42), (0, -.005, -.1), (0, .0, .06)], (.075, .06, .085), .05).ball((0, .012, .2), (.15, .058, .17), k=.05)
    base = [(-.12, .3), (-.042, .345), (.04, .34), (.115, .295)]; tips = []; lines = []
    for i, (x, z) in enumerate(base):
        a, bend, p = math.radians(spread[i]), 0., A3(x, 0., z); pts, long = [p], .62 * (.86, 1.04, 1., .8)[i]
        for j, part in enumerate((.42, .33, .27)):
            bend += math.radians(curl[j]); p = p + A3(math.sin(a) * math.cos(bend), math.sin(bend), math.cos(a) * math.cos(bend)) * long * part; pts.append(p)
        c.chain(pts, (.044, .034, .031, .02), .026)
        for q, r in zip(pts[:3], (.052, .046, .038)): c.ball(q, r, k=.016)
        c.rod((x * .3, -.035, .08), (x, -.03, z), .013, .022, .02); tips.append((pts[2], pts[3])); lines.append([A3(x * .25, 0, .02), A3(x * .6, 0, .16), A3(x * .94, 0, z - .02), pts[0] * .5 + pts[1] * .5, pts[1] * .94 + pts[2] * .06])
    p = [A3(*q) for q in thumb]; c.chain(p, (.046, .038, .03, .018), .035)
    for q, r in zip(p[1:3], (.046, .038)): c.ball(q, r, k=.016)
    tips.append((p[2], p[3])); lines.append([A3(-.04, 0, .06), p[0] * .4 + p[1] * .6, p[1] * .5 + p[2] * .5])
    for s in (-1, 1): c.rod((s * .05, .01, -.42), (s * .075, .0, .1), .03, .022, .03)
    m = [c.mesh(triangles, 'fiend', lambda v, free: np.clip(flesh(seed, .02, 9)(v, free) + .2 * smooth(.35, .95, np.linalg.norm(v, axis=1)), .02, .85))]
    for a, b in tips:
        way = b - a; s = L(0, 1, 7); hook = A3(0, .1, -.04); m.append(sweep(np.array([b + way * (k * 1.05 - .25) + hook * k * k * (1 if curl[0] < 40 else .3) for k in s]), .038 * (1 - s) ** .7, 6, .5 + .46 * s, 'fiend'))
    for i, l in enumerate(lines): m.append(vein(c, l, .0085, (0, -1, 0), .6, 1.2)); m.append(vein(c, l[:4], .0075, (0, 1, 0), .8, 1.4, .5))
    return join(*m)
def openhand(): return hand((-30, -10, 10, 29), (6, 20, 26), [(-.12, .0, .1), (-.26, .05, .24), (-.35, .11, .4), (-.38, .18, .53)], 2300, 2)
def fist(): return hand((-9, -4, 4, 9), (58, 66, 40), [(-.12, .0, .1), (-.22, .12, .2), (-.14, .27, .27), (-.02, .33, .3)], 2300, 3)


def gate():  # stands on 0, 1 wide and 2 high: two rows of claws that lean together, thorns outside, open in the middle
    m = []
    for s in (-1, 1):
        t = L(0, 1, 18); p = np.column_stack([s * (.6 * np.cos(t * 1.25) ** .8 + .06 * np.sin(t * 9)), .03 * np.sin(t * 7), 2.02 * np.sin(t * 1.52)]); m.append(horn(p, .13, .07, 9, .8))
        for i, k in enumerate((.1, .26, .42, .58, .74, .88)):
            j = int(k * 17); a = p[j]; out = A3(s * (1 - .5 * k), 0, .35 + k * .5); out /= np.linalg.norm(out); long = .42 - .16 * abs(k - .5); m.append(horn(bent(a, a + out * long * .55, a + out * long + (0, 0, .16), 7), .06, .05, 6))
            m.append(horn(bent(a, a - (s * .1, 0, -.02), a + (-s * (.17 if i < 5 else .1), .02, .13), 6), .035, 0, 5, 1., .3))
        m.append(horn(bent((s * .58, 0, .06), (s * .86, .12, .0), (s * 1.02, .3, .2), 8), .1, .05, 7)); m.append(horn(bent((s * .58, 0, .06), (s * .8, -.16, .0), (s * .9, -.36, .16), 8), .09, .05, 7))
    m.append(horn(bent((-.05, 0, 1.94), (.0, 0, 2.2), (.03, .02, 2.5), 7), .1, .06, 7)); return total(m)


# His true form. Everything hangs on shoulders 2 wide; the parts are put together in FiendFX ------------------------------------------------------
def torso():  # origin: between the shoulders; about 2.2 wide, narrow below, his chest is torn open
    c = Clay((-1.4, -.85, -1.75), (1.4, .95, .72), .036)
    for s in (-1, 1):
        c.ball((s * .46, .26, -.2), (.5, .32, .4), turn(z=-s * 10, y=s * 14), .07).ball((s * .98, -.04, .06), (.36, .36, .36), k=.12).rod((s * .2, -.12, .3), (s * .9, -.1, .22), .24, .22, .1)
        c.rod((s * .74, -.2, -.1), (s * .34, -.12, -1.1), .3, .16, .1)
        for i in range(4): c.ball((s * .19, .3 - .05 * i, -.66 - .22 * i), (.18 - .015 * i, .13, .105), k=.03)
        for i in range(4): c.rod((s * .74, -.02, -.38 - .17 * i), (s * .38, .32 - .05 * i, -.56 - .17 * i), .055, .035, .03)
        c.rod((s * .12, .38, .3), (s * .72, .16, .34), .06, .05, .04)
    c.rod((0, -.05, .4), (0, -.02, -1.6), .3, .2, .12).rod((0, .0, .3), (0, .1, .7), .2, .17, .08)
    c.ball((0, .6, -.24), (.13, .32, .27), k=.05, cut=True)
    m = [c.mesh(3000, 'fiend', flesh(31, .0, 3))]
    for s in (-1, 1):
        for k, l in enumerate(([(s * .16, 0, -.14), (s * .36, 0, -.02), (s * .58, 0, -.08), (s * .8, 0, .1), (s * .98, 0, .08)], [(s * .15, 0, -.32), (s * .32, 0, -.42), (s * .5, 0, -.36), (s * .7, 0, -.5)], [(s * .08, 0, -.52), (s * .1, 0, -.8), (s * .26, 0, -.98), (s * .2, 0, -1.2)])): m.append(vein(c, l, .026 - .003 * k))
        for i in range(3): m.append(horn(bent((s * (.36 + .3 * i), -.3, .32 - .06 * i), (s * (.44 + .42 * i), -.66, .5), (s * (.4 + .5 * i), -.76, 1. - .16 * i), 9), .12, .07, 8))
    for i in range(4): m.append(horn(bent((0, -.3, .3 - .36 * i), (0, -.66, .32 - .36 * i), (0, -.86, .62 - .36 * i), 7), .1, .06, 7))
    m.append(heart().move(size=.42, by=(0, .4, -.24))); return join(*m)


def head():  # origin: the neck; looks along y. A long skull, sunken burning eyes, a mouth full of teeth, great horns
    c = Clay((-.62, -.55, -.32), (.62, .95, .95), .0235)
    c.ball((0, .02, .42), (.36, .42, .34), k=.05).ball((0, .4, .2), (.23, .34, .19), turn(x=-10), .1).rod((0, -.1, -.1), (0, .02, .3), .2, .24, .1)
    for s in (-1, 1): c.rod((s * .08, .47, .46), (s * .36, .24, .6), .08, .07, .04).rod((s * .32, .18, .22), (s * .16, .52, .12), .075, .055, .05).ball((s * .185, .44, .36), (.115, .15, .07), turn(y=-s * 24), .03, True).ball((s * .05, .74, .24), (.03, .06, .045), k=.02, cut=True).rod((s * .26, .16, .02), (s * .1, .6, -.1), .07, .06, .05)
    c.ball((0, .56, .02), (.17, .28, .045), turn(x=-8), .02, True); c.ball((0, .62, -.14), (.1, .1, .06), k=.05)
    m = [c.mesh(2400, 'fiend', flesh(41, .04, 5))]
    for s in (-1, 1):
        m.append(sphere(6, 9, 1., .86, 'gore').move(np.diag([.075, .035, .03]) @ turn(y=-s * 22), (s * .18, .475, .365)))
        for i in range(6): y = .72 - .085 * i; x = s * (.05 + .024 * i + .02); m.append(sweep([(x, y, .075 - .004 * i), (x, y + .01, .02), (x * .96, y + .02, -.045 - (.05 if i == 1 else 0))], (.022, .018, 0), 5, (.55, .75, 1.), 'gore', flat=True)); m.append(sweep([(x * .92, y - .04, -.055), (x * .92, y - .035, -.01), (x * .9, y - .03, .035 + (.04 if i == 1 else 0))], (.02, .016, 0), 5, (.55, .75, 1.), 'gore', flat=True))
        t = L(0, 1, 18); p = np.column_stack([s * (.26 + .72 * np.sin(t * 2.3)), -.02 - .42 * np.sin(t * 2.6) + .5 * t ** 3, .62 + 1.15 * t ** 1.7]); m.append(horn(p, .155, .1, 10)); m.append(horn(bent((s * .33, .06, .3), (s * .7, -.02, .3), (s * .8, .1, .62), 9), .085, .08, 8)); m.append(horn(bent((s * .22, .14, -.02), (s * .4, .2, -.22), (s * .34, .4, -.3), 7), .05, .06, 6))
    for i in range(4): m.append(horn(bent((0, .3 - .2 * i, .72), (0, .22 - .22 * i, .9), (0, .02 - .24 * i, 1.04 - .06 * i), 7), .055, .05, 6))
    return join(*m)


def limb(seed, a, b, thorn):  # from the origin down to z = -1
    c = Clay((-.5, -.5, -1.2), (.5, .5, .2), .03); c.rod((0, 0, 0), (0, 0, -1), a, b, .05).ball((0, .06, -.32), (a * .95, a * 1.05, .3), k=.08).ball((0, 0, -1), b * 1.2, k=.05).rod((.05, -.1, -.1), (-.03, -.12, -.9), .09, .06, .05)
    m = [c.mesh(700, 'fiend', flesh(seed, .02, 4)), vein(c, jag((.02, 0, -.06), (-.02, 0, -.94), 9, .04, seed), .022), vein(c, jag((.1, 0, -.3), (.12, 0, -.8), 6, .03, seed + 1), .016)]
    for i in range(thorn): m.append(horn(bent((0, -a * .7, -.3 - .27 * i), (0, -a * 2, -.34 - .27 * i), (0, -a * 2.2, -.02 - .27 * i), 7), .07, .06, 6))
    return join(*m)


def shroud():  # below his waist he is only torn darkness: strips that hang, 1 wide at the top (0), 2 high, ragged below
    r = np.random.default_rng(5); m = []; n = 15
    for i in range(n):
        a = 2 * math.pi * i / n; out = A3(math.cos(a), math.sin(a) * .8, 0); long = r.uniform(1.4, 2.1); t = L(0, 1, 9); rad = .36 + .5 * t ** .7 - .2 * t ** 3 + .05 * np.sin(t * 7 + i)
        q = [out * k + (0, 0, -long * s + .08) for k, s in zip(rad, t)]; w = .15 * (1 - t ** 2.4) + .005; m.append(sweep(q, w, 6, .06 + .2 * t + .55 * t ** 6, 'fiend', squash=[(1, .5)] * 9))
    m.append(sweep([(0, 0, .15), (0, 0, -.2), (0, 0, -.9), (0, 0, -1.5)], (.4, .42, .4, 0), 9, .03, 'fiend')); return total(m)


PARTS = {'FiendHorns': horns, 'FiendCage': cage, 'FiendHeart': heart, 'FiendGauntlet': gauntlet, 'FiendPauldron': pauldron, 'FiendHand': openhand, 'FiendFist': fist, 'FiendGate': gate, 'FiendTorso': torso, 'FiendHead': head, 'FiendArm': lambda: limb(51, .23, .17, 2), 'FiendFore': lambda: limb(57, .2, .11, 3), 'FiendShroud': shroud}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE); only = sys.argv[4].split(',') if len(sys.argv) > 4 else None
    x, count = 0., 0; mids = []
    for name, f in PARTS.items():
        if only and name not in only: continue
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); mids.append(x); x += 2.6
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2; size = high - low
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),'); print('SIZE', name, len(m.f), *(f'{v:.4f}' for v in (size[0], size[2], size[1])))
    if not only: bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
    if len(sys.argv) > 3:  # a look at all of them, seven in a row
        from mathutils import Vector
        for i, o in enumerate([o for o in bpy.data.objects if o.type == 'MESH']): o.location = (-(i % 7) * 2.7, 0, -(i // 7) * 3.2); o.rotation_euler = (0, 0, math.radians(24))
        for a in bpy.data.materials: a.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .45
        s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 12; s.cycles.use_denoising = False; s.render.resolution_x, s.render.resolution_y = 1900, 640
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 19.5
        for e, rot in ((5, (-50, 25, 0)), (4, (-80, -140, 0))): sun = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sun.data.energy = e; sun.rotation_euler = [math.radians(v) for v in rot]; s.collection.objects.link(sun)
        s.world = bpy.data.worlds.new('w'); s.world.color = (.5, .5, .56); s.view_settings.view_transform = 'Standard'
        cam.location = (-8.1, 40, 5); cam.rotation_euler = (Vector((-8.1, 0, -1.7)) - cam.location).to_track_quat('-Z', 'Y').to_euler(); s.render.filepath = sys.argv[3]; bpy.ops.render.render(write_still=True)
