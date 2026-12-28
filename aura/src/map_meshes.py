"""What stands on the map: trees whose crowns are made of leaves, clouds, the mountains round the island, the islands in the sky and the great crystal over the arena.
python (with bpy, scikit-image) map_meshes.py OUT.glb PALETTE.png [name,name]      prints the lines for MapShapes.SHAPES
Up is z, one unit is one stud, everything stands at 0 (clouds, crystal and rings: their middle). The mountains have no picture: the game gives them the colours of the land."""
import sys, math, struct, json
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt
from sculpt import *
import bpy

ROWS['turf'] = [(24, 82, 62), (38, 112, 66), (62, 146, 70), (94, 180, 74), (134, 208, 82), (176, 228, 98), (214, 244, 134), (240, 253, 190)]
ROWS['leaf'] = [(18, 66, 70), (26, 96, 78), (42, 130, 78), (74, 166, 74), (120, 198, 72), (170, 224, 84), (214, 242, 120), (244, 254, 180)]
ROWS['pine'] = [(12, 48, 62), (18, 70, 76), (28, 96, 88), (46, 124, 98), (78, 154, 106), (124, 184, 118), (176, 214, 146), (226, 242, 196)]
ROWS['bloom'] = [(122, 40, 110), (172, 62, 136), (218, 92, 160), (246, 130, 182), (255, 166, 202), (255, 198, 220), (255, 226, 236), (255, 248, 250)]
ROWS['bark'] = [(34, 20, 32), (56, 32, 40), (82, 48, 48), (110, 68, 58), (138, 92, 72), (168, 120, 92), (198, 154, 122), (228, 194, 164)]
ROWS['crust'] = [(44, 34, 58), (70, 54, 78), (98, 78, 96), (128, 106, 114), (158, 136, 134), (188, 168, 156), (214, 198, 180), (238, 228, 210)]
ROWS['gem'] = [(24, 34, 150), (34, 74, 206), (44, 124, 240), (66, 174, 255), (112, 214, 255), (168, 238, 255), (220, 250, 255), (255, 255, 255)]
sculpt.ORDER[:] = ['turf', 'leaf', 'pine', 'bloom', 'bark', 'crust', 'gem', 'gold', 'cloud', 'grey']


class Leafy(Mesh):  # a mesh that brings its own normals: a crown is lit like one soft ball, not like a thousand cards
    pass


def crown(clumps, count, row, size, seed, light=(.35, -.35, .87), lift=0.):
    """clumps: (x, y, z, rx, rz). Leaves lie on them like shingles, the tips hang out; inside is a dark core."""
    r = np.random.default_rng(seed); light = np.array(light) / np.linalg.norm(light)
    c = np.array(clumps, float); mid = np.average(c[:, :3], axis=0, weights=c[:, 3] ** 3); low, high = (c[:, 2] - c[:, 4]).min(), (c[:, 2] + c[:, 4]).max()
    V, F, T, N = [], [], [], []
    for x, y, z, rx, rz in clumps:
        at, rad = np.array((x, y, z)), np.array((rx, rx, rz))
        core = sphere(5, 8, 1.); p = core.v * rad * .86 + at; n0 = len(V)
        for q, o in zip(p, core.v): V.append(q); T.append(.1 + lift + .16 * max(o @ light, 0)); N.append(o)
        F += [tuple(int(i) + n0 for i in f) for f in core.f]
        for d in around(max(int(count * rx * rx / 20), 14), seed, .06):
            p = at + d * rad * r.uniform(.9, 1.04)
            if any(np.sum(((p - b[:3]) / (b[3], b[3], b[4])) ** 2) < .72 for b in c if not (b[:3] == at).all()): continue  # inside another clump
            n = d / rad; n /= np.linalg.norm(n)
            down = np.array((0, 0, -1.)) - n * -n[2]; k = np.linalg.norm(down)
            a = r.uniform(0, 6.28); side = np.cross(n, (math.cos(a), math.sin(a), 0)) if k < .25 else np.cross(n, down / k) ; side /= np.linalg.norm(side)
            way = np.cross(side, n); turn_ = r.normal(0, .38); way, side = way * math.cos(turn_) + side * math.sin(turn_), side * math.cos(turn_) - way * math.sin(turn_)
            if k >= .25 and way[2] > 0: way = -way
            s = size * r.uniform(.8, 1.25); out = n * s
            q = [p - way * s * .55 - out * .12, p + side * s * .5 + out * .06, p + way * s * .62 + out * .34, p - side * s * .5 + out * .06, p + out * .3]
            soft = n * .62 + (p - mid) / np.linalg.norm(p - mid) * .5; soft /= np.linalg.norm(soft)
            t = .22 + lift + .3 * max(soft @ light, 0) + .24 * (p[2] - low) / (high - low) + r.uniform(-.07, .09); i = len(V)
            V += q; T += [t - .1, t, t + .16, t, t + .05]; N += [soft] * 5
            tri = [(i, i + 1, i + 4), (i + 1, i + 2, i + 4), (i + 2, i + 3, i + 4), (i + 3, i, i + 4)]
            if np.cross(q[1] - q[0], q[4] - q[0]) @ n < 0: tri = [t_[::-1] for t_ in tri]
            F += tri
    m = Mesh(V, F, np.array(T), row); m.n = np.array(N); return m


def trunk(points, radii, limbs, sides=8):
    k = np.linspace(.62, .3, len(points)); m = sweep(points, radii, sides, k, 'bark', star=.14)
    for p, r in limbs: m = m + sweep(p, r, 6, np.linspace(.42, .25, len(p)), 'bark', star=.1)
    for i in range(5):  # roots
        a = i * 1.257 + .4; c, s = math.cos(a), math.sin(a); R = radii[0]
        m = m + sweep([(c * R * .3, s * R * .3, R * 1.5), (c * R * 1.05, s * R * 1.05, R * .55), (c * R * 2.1, s * R * 2.1, -.2)], (R * .5, R * .42, R * .1), 5, (.45, .4, .3), 'bark')
    return m


def join(m, leaves):  # keeps the normals of the leaves
    out = m + leaves; out.n = np.vstack([m.normals, leaves.n]); return out


def blossom(seed, bent):
    clumps = [(0 + bent, 0, 19.4, 5.6, 4.3), (5.6 + bent * .6, 1.2, 16, 4.6, 3.3), (-5.6 + bent, -1, 16.6, 4.8, 3.5), (.6 + bent, 5.4, 16.2, 4.3, 3.2), (1 + bent, -5.2, 15.4, 4.5, 3.2), (8.6 + bent * .5, -1.6, 13, 3, 2.1), (-8.4 + bent, 2.2, 13.8, 3, 2.1)]
    t = trunk([(0, 0, -.6), (.5, 0, 3), (-.4 + bent * .3, .3, 7), (bent * .8, 0, 11.5), (bent, 0, 17)], (1.35, .95, .82, .62, .25),
              [([(-.2, .2, 6.4), (2.8, .6, 10.2), (5.4 + bent * .6, 1, 14.5)], (.5, .4, .16)), ([(0, .2, 7.8), (-2.8, -.4, 11.4), (-5.4 + bent, -1, 15)], (.46, .36, .15)), ([(bent * .6, 0, 9.6), (.5, 2.6, 12.4), (.6 + bent, 4.8, 15)], (.38, .3, .12)), ([(bent * .5, 0, 9), (.6, -2.6, 11.6), (1 + bent, -4.6, 14)], (.38, .3, .12))])
    return join(t, crown(clumps, 70, 'bloom', 1.78, seed, lift=.13))


def oak(seed):
    clumps = [(0, 0, 17.6, 6.6, 5.2), (5.4, 1.5, 13.4, 4.9, 3.9), (-5.2, 1.6, 13.8, 5, 4), (.8, -5.2, 13, 4.8, 3.8), (-.6, 5.6, 13.6, 4.6, 3.6)]
    t = trunk([(0, 0, -.6), (.3, .2, 3.4), (-.2, 0, 7.4), (0, 0, 13)], (1.6, 1.1, .95, .5), [([(0, 0, 6), (2.6, .7, 8.6), (5, 1.4, 12)], (.5, .4, .15)), ([(0, 0, 6.6), (-2.6, .7, 9.4), (-5, 1.5, 12.5)], (.5, .4, .15))])
    return join(t, crown(clumps, 66, 'leaf', 1.9, seed, lift=.05))


def fir(seed):
    r = np.random.default_rng(seed); t = trunk([(0, 0, -.6), (0, 0, 6), (.1, 0, 22)], (1.05, .8, .15), [], 7); V, F, T, N = [], [], [], []
    for k in range(7):
        z, R = 4.6 + k * 2.75, 6.6 * (1 - k / 7.6) ** .9; n = 13 - k
        for layer in (0, 1):
            for j in range(n):
                a = (j + .5 * layer) / n * 6.2832 + r.uniform(-.1, .1) + k; d = np.array((math.cos(a), math.sin(a), 0)); s = np.array((-d[1], d[0], 0)); L = R * (1 - .22 * layer) * r.uniform(.88, 1.1); w = L * 6.2832 / n * .34 + .35; top = z + 2.5 + layer * .5
                q = [d * .1 + (0, 0, top), d * L * .55 + s * w + (0, 0, z + .75), d * L + (0, 0, z - .55), d * L * .55 - s * w + (0, 0, z + .75), d * L * .55 + (0, 0, z + 1.35 + layer * .3), d * L * .5 + (0, 0, z + .3)]; i = len(V); up = d * .7 + (0, 0, .7)
                b = .22 + .055 * k + .1 * layer + r.uniform(-.05, .06); V += q; T += [b - .08, b + .1, b + .3, b + .1, b + .06, .05]; N += [up] * 5 + [-up]
                F += [(i, i + 1, i + 4)[::-1], (i + 1, i + 2, i + 4)[::-1], (i + 2, i + 3, i + 4)[::-1], (i + 3, i, i + 4)[::-1], (i + 1, i + 5, i + 2)[::-1], (i + 2, i + 5, i + 3)[::-1]]
    m = Mesh(V, F, np.array(T), 'pine'); a, b, c = m.v[m.f].transpose(1, 0, 2); n = np.cross(b - a, c - a); bad = (n * np.array(N)[m.f[:, 0]]).sum(1) < 0
    m.f[bad] = m.f[bad][:, ::-1]; m.n = np.array(N) / np.linalg.norm(N, axis=1, keepdims=True); return join(t, m)


def bush(seed): return crown([(0, 0, 1.1, 2, 1.5), (1.7, .5, .8, 1.4, 1.1), (-1.6, -.3, .8, 1.5, 1.1)], 150, 'leaf', .95, seed)


def tuft(seed):  # grass, some blades with a flower
    r = np.random.default_rng(seed); m = None
    for i in range(9):
        a = i * 2.4; k = r.uniform(.1, .55); h = r.uniform(.9, 1.7); x, y = math.cos(a) * k, math.sin(a) * k; o = r.uniform(.3, .6)
        b = sweep([(x, y, -.1), (x + math.cos(a) * o * .3, y + math.sin(a) * o * .3, h * .6), (x + math.cos(a) * o, y + math.sin(a) * o, h)], (.13, .1, 0), 3, (.3, .55, .85), 'turf'); m = b if m is None else m + b
    return m


def cloud(seed, balls, tall):
    """Heaps of round billows on a flat floor, white where the sun is and lilac below."""
    r = np.random.default_rng(seed); c = Clay((-34, -17, -5), (34, 17, 27), .95); big = []
    for i in range(balls):
        x = r.uniform(-1, 1); R = (1 - abs(x) ** 1.6) * r.uniform(.75, 1.1); big.append((x * 24, r.uniform(-5, 5) * (1 - abs(x) * .5), R * tall * r.uniform(.15, 1), 4.2 + 4.6 * R))
    for x, y, z, R in big:
        c.ball((x, y, z), R, k=.5)
        for d in around(9, int(R * 100), .2):
            if d[2] > -.25: c.ball(np.array((x, y, z)) + d * R * .8, R * r.uniform(.34, .5), k=.45)
    c.box((0, 0, -12), (60, 60, 9.5), .5, k=1.8, cut=True)
    def tone(v, hollow):
        z = v[:, 2]; return np.clip(.2 + .5 * smooth(-3, 9, z) + .28 * (hollow - .45) + .2 * smooth(6, 22, z), .02, 1)
    return c.mesh(2600, 'cloud', tone)


def peaks():
    out = []
    for i in range(10):
        r = np.random.default_rng(40 + i); a0 = i * math.pi / 5
        for k, (a, far, high, wide) in enumerate(((.3, 424, 168, 94), (.68, 436, 142, 86), (.49, 398, 96, 62), (.14, 440, 98, 66), (.86, 428, 108, 70), (.22, 374, 44, 40), (.6, 370, 38, 38), (.78, 376, 52, 44), (.42, 366, 28, 30))):
            out.append((a0 + (a + r.uniform(-.05, .05)) * math.pi / 5, far + r.uniform(-9, 9), high * r.uniform(.78, 1.16), wide * r.uniform(.92, 1.1), r.uniform(0, 6.28), int(r.integers(5, 8))))
    return out


PEAKS = peaks()


def height(x, y):  # x right, y towards the angle 0 (the dragon)
    q = np.column_stack([x, y, 0 * x]); wx, wy = x + 7 * waves(q * .03, 3) + 2.6 * waves(q * .09, 4), y + 7 * waves(q * .03, 5) + 2.6 * waves(q * .09, 6); h = np.full(len(x), -9.)
    for a, far, high, wide, turn_, arms in PEAKS:
        dx, dy = wx - math.sin(a) * far, wy - math.cos(a) * far; d = np.hypot(dx, dy); near = d < wide * 1.8
        if not near.any(): continue
        b = np.arctan2(dy[near], dx[near]); e = d[near] / wide
        rib = np.abs(np.sin(b * arms / 2 + turn_ + 1.1 * e)) ** .8  # crests run down from the summit
        t = 1 - e * (1.24 - .42 * rib); g = np.where(t > 0, high * (np.abs(t) ** 1.28), t * 40)
        step = 13.; f = g / step; g = np.where(g > 3, (np.floor(f) + smooth(.12, .74, f - np.floor(f))) * step * .55 + g * .45, g)  # ledges
        h[near] = np.maximum(h[near], g)
    d = np.hypot(x, y - 395); h = np.where(d < 165, np.minimum(h, -9 + 170 * smooth(108, 165, d)), h)  # the way to the dragon stays open
    r = np.hypot(x, y); return np.minimum(h, -9 + 3.2 * np.maximum(r - 332, 0))


def ridge(i):
    n, m = 104, 84; A = np.linspace(-.004, math.pi / 5 + .004, n) + i * math.pi / 5; R = np.linspace(331, 520, m); a, r = [g.ravel() for g in np.meshgrid(A, R, indexing='ij')]
    x, y = np.sin(a) * r, np.cos(a) * r; v = np.column_stack([x, y, height(x, y)]); f = []
    for p in range(n - 1):
        for q in range(m - 1): k = p * m + q; f += [(k, k + 1, k + m + 1), (k, k + m + 1, k + m)] if (p + q) % 2 else [(k, k + 1, k + m), (k + 1, k + m + 1, k + m)]
    f = np.array(f); f = f[v[f][:, :, 2].max(1) > -4]; a_, b_, c_ = v[f].transpose(1, 0, 2); w = np.cross(b_ - a_, c_ - a_)[:, 2] < 0; f[w] = f[w][:, ::-1]
    m_ = reduce(Mesh(v, f), 4200); mid = m_.v[m_.f].mean(1); a_, b_, c_ = m_.v[m_.f].transpose(1, 0, 2); nn = np.cross(b_ - a_, c_ - a_); up = nn[:, 2] / np.linalg.norm(nn, axis=1)
    line = 78 + 13 * waves(mid * .06, 9) + 26 * (up < .5) - 16 * (up > .75); kind = np.where(mid[:, 2] > line, 2, np.where(up > .64, 1, 0)); out = []
    for k in range(3): out.append(Mesh(m_.v, m_.f[kind == k]).split())
    return out


def lump(seed):  # an island: grass that hangs over the edge, cliffs that end in long teeth. 1 wide on top
    r = np.random.default_rng(seed); c = Clay((-.62, -.62, -.92), (.62, .62, .1), .024)
    c.ball((0, 0, -.12), (.47, .47, .17), k=.05)
    for i, d in enumerate(around(26, seed, .1)):
        a, k = i * 2.4, math.sqrt((i + .5) / 26) * .4; x, y = math.cos(a) * k, math.sin(a) * k; deep = (.2 + .6 * (1 - k / .42) ** 1.2) * r.uniform(.72, 1.15); w = .105 * r.uniform(.8, 1.2)
        c.rod((x, y, -.1), (x * .72, y * .72, -.1 - deep), w, .012, k=.022)
    c.box((0, 0, .5), (.8, .8, .5), .01, k=.02, cut=True)
    def tone(v, hollow): return np.clip(.3 + .3 * hollow + .34 * smooth(-.75, -.08, v[:, 2]) + .1 * np.sin(v[:, 2] * 46 + 2 * waves(v * 3, 5)), .03, .95)
    rock = c.mesh(1900, 'crust', tone).split(.05, seed)
    n, rings = 40, []; a = np.arange(n) / n * 6.2832; wild = r.uniform(-1, 1, n); wild = wild + np.roll(wild, 1)
    V, F, T = [], [], []
    for z, k, t, hang in ((.022, .3, .56, 0), (.02, .82, .62, 0), (.008, .97, .7, 0), (-.02, 1.03, .5, 0), (-.05, 1.02, .34, .05), (-.045, .9, .16, .02)):
        q = .5 * k * (1 + .035 * np.sin(a * 5 + seed)); V += list(np.column_stack([np.cos(a) * q, np.sin(a) * q, z - hang * np.clip(wild, 0, 2)])); T += [t] * n
    for i in range(5):
        for j in range(n): p, q, u, w = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; F += [(p, u, q), (p, w, u)]
    V.append((0, 0, .024)); T.append(.54); F += [(j, (j + 1) % n, len(V) - 1) for j in range(n)]
    return rock + Mesh(V, F, np.array(T), 'turf')


def facets(rings, seed, row='gem', rim=.09):
    """A cut stone: rings of corners (height, radius, turn, how many), every facet with a bright frame and its own light, like a painted gem."""
    r = np.random.default_rng(seed); P = [[np.array((math.cos(a) * R, math.sin(a) * R, z)) for a in (np.arange(n) + t) / n * 6.2832] if R > 0 else [np.array((0., 0., z))] for z, R, t, n in rings]; faces = []
    for lo, hi, (_, _, t0, n0), (_, _, t1, n1) in zip(P, P[1:], rings, rings[1:]):
        if len(lo) == 1: faces += [[lo[0], hi[(j + 1) % n1], hi[j]] for j in range(n1)]
        elif len(hi) == 1: faces += [[lo[j], lo[(j + 1) % n0], hi[0]] for j in range(n0)]
        elif t0 == t1: faces += [[lo[j], lo[(j + 1) % n0], hi[(j + 1) % n0], hi[j]] for j in range(n0)]
        else:
            s = 1 if t1 > t0 else 0
            for j in range(n0): faces += [[lo[j], lo[(j + 1) % n0], hi[j if s else (j + 1) % n0]], [lo[j], hi[j if s else (j + 1) % n0], hi[(j - 1) % n0 if s else j]]]
    out = None; low, high = rings[0][0], rings[-1][0]
    for q in faces:
        q = np.array(q); mid = q.mean(0); n = np.cross(q[1] - q[0], q[2] - q[0]); n /= np.linalg.norm(n)
        if n @ (mid * (1, 1, .2) - (0, 0, 0)) < 0: q = q[::-1]; n = -n
        b = .3 + .3 * max(n @ (np.array((.5, -.45, .74))), 0) + .14 * r.uniform(-1, 1) + .12 * (mid[2] - low) / (high - low); small = q + (mid - q) * min(rim * 34 / np.linalg.norm(q - mid, axis=1).mean() * .3, .3) ; k = len(q)
        frame = Mesh(np.vstack([q, small]), [t for j in range(k) for t in ((j, (j + 1) % k, k + (j + 1) % k), (j, k + (j + 1) % k, k + j))], b + .34, row)
        z = small[:, 2]; g = b - .1 + .34 * (z - z.min()) / max(np.ptp(z), .01); inner = Mesh(np.vstack([small, mid]), [(j, (j + 1) % k, k) for j in range(k)], np.append(g, b + .02), row)
        m = (frame + inner).split(); out = m if out is None else out + m
    return out


def crystal():
    m = facets([(-40, 0, 0, 8), (-15, 9.6, 0, 8), (2, 14.6, .5, 8), (16, 12.4, 0, 8), (27, 6.4, .5, 8), (38, 0, 0, 8)], 5)
    for i in range(6):  # smaller stones grow out of its waist
        a = i / 6 * 6.2832 + .3; s = .34 + .1 * (i % 3); b = facets([(-14, 0, 0, 6), (-3, 5.4, 0, 6), (9, 4.6, .5, 6), (20, 0, 0, 6)], 10 + i, rim=.06)
        m = m + b.move(turn(0, 0, math.degrees(a)) @ turn(0, 34 + 14 * (i % 2), 0), (math.cos(a) * 11, math.sin(a) * 11, -6 + 5 * (i % 2)), s * 1.35)
    return m


def hoop(R, wide, thick, seed, spikes):  # a band of gold with thorns outside and stones set into it
    n = 72; a = np.arange(n) / n * 6.2832; V, F, T = [], [], []; prof = [(-thick, -wide), (thick * .7, -wide * .72), (thick * .9, 0), (thick * .7, wide * .72), (-thick, wide), (-thick * .7, 0)]; tone = (.35, .62, .8, .62, .35, .25)
    for (d, z), t in zip(prof, tone): V += list(np.column_stack([np.cos(a) * (R + d), np.sin(a) * (R + d), np.full(n, z)])); T += [t] * n
    for i in range(6):
        for j in range(n): p, q, u, w = i * n + j, i * n + (j + 1) % n, (i + 1) % 6 * n + (j + 1) % n, (i + 1) % 6 * n + j; F += [(p, q, u), (p, u, w)]
    m = Mesh(V, F, np.array(T), 'gold').split(.03, seed)
    for i in range(spikes):
        b = i / spikes * 6.2832; d = np.array((math.cos(b), math.sin(b), 0)); big = i % 2 == 0
        thorn = sweep([d * R, d * (R + thick * 1.5), d * (R + (6.4 if big else 3.2))], (wide * .8, wide * .6, 0), 4, (.5, .7, .95), 'gold', flat=True); m = m + thorn
        if big: m = m + facets([(-2.4, 0, 0, 6), (0, 1.5, 0, 6), (2.4, 0, 0, 6)], i, rim=.02).move(by=d * (R - thick * .2), size=.95)
    return m


def shard(): return facets([(-5.2, 0, 0, 6), (-.6, 2.5, 0, 6), (1.6, 2.2, .5, 6), (5.4, 0, 0, 6)], 3, 'cloud', .05)


PARTS = {'MapBlossomA': lambda: blossom(3, .8), 'MapBlossomB': lambda: blossom(8, -1.6), 'MapOak': lambda: oak(5), 'MapFir': lambda: fir(2), 'MapBush': lambda: bush(6), 'MapTuft': lambda: tuft(4),
         'MapCloudA': lambda: cloud(3, 9, 11), 'MapCloudB': lambda: cloud(12, 10, 17), 'MapCloudC': lambda: cloud(21, 6, 6), 'MapIslet': lambda: lump(7), 'MapCrystal': crystal, 'MapHoopA': lambda: hoop(27, 1.5, 1.1, 1, 16), 'MapHoopB': lambda: hoop(36, 1.1, .8, 2, 24), 'MapShard': shard}
for i in range(10):
    for k, what in enumerate(('Cliff', 'Slope', 'Cap')): PARTS[f'Map{what}{i + 1}'] = (lambda i=i, k=k: ridge(i)[k])

if __name__ == '__main__':
    OUT, PALETTE = sys.argv[1:3]; only = sys.argv[3].split(',') if len(sys.argv) > 3 else None
    bpy.ops.wm.read_factory_settings(use_empty=True); palette(PALETTE); lines, keep = [], {}
    for name, f in PARTS.items():
        if only and not any(name.startswith(o) for o in only): continue
        if name[3:8] in ('Cliff', 'Slope') or name.startswith('MapCap'):
            n = int(''.join(c for c in name if c.isdigit())); keep[n] = keep.get(n) or ridge(n - 1); m = keep[n][{'Cl': 0, 'Sl': 1, 'Ca': 2}[name[3:5]]]
        else: m = f()
        if not len(m.f): continue
        o = publish(name, m, None if name[3:8] in ('Cliff', 'Slope') or name.startswith('MapCap') else PALETTE)
        if hasattr(m, 'n'): o.data.normals_split_custom_set_from_vertices(m.n.tolist())
        mid, size = (m.v.min(0) + m.v.max(0)) / 2, np.ptp(m.v, axis=0)
        lines.append(f'\t{name} = {{ Vector3.new({mid[0]:.2f}, {mid[2]:.2f}, {-mid[1]:.2f}), Vector3.new({size[0]:.2f}, {size[2]:.2f}, {size[1]:.2f}) }},')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print('\n'.join(lines)); print(sum(len(o.data.polygons) for o in bpy.data.objects), 'triangles')
