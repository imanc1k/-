"""The places that belong to everybody: the square under the crystal, its roads, ponds and ruins, and the lair of the thunder dragon.
python (with bpy, scikit-image) world_meshes.py OUT.glb PALETTE.png [name,name]      prints the lines for MapShapes.SHAPES
Up is z, one unit is one stud, everything stands at 0; forward (+y here, -z in the game). The pieces of the lair called Rock, Gate, Floor, Well and Swirl have the middle of the lair as their origin, its entrance is at +y."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt
from base_kit import *
from sculpt import ROWS, palette, publish, reduce, waves
pi = math.pi

ROWS.update({  # the roles of base_kit.py, dark to bright
    'wall': [(74, 66, 92), (112, 102, 122), (150, 140, 150), (184, 174, 176), (210, 200, 194), (230, 222, 210), (244, 238, 226), (255, 252, 244)],
    'dark': [(16, 14, 32), (28, 26, 52), (42, 41, 74), (59, 59, 98), (80, 82, 124), (106, 112, 152), (142, 152, 186), (196, 208, 230)],
    'metal': [(18, 20, 36), (34, 38, 60), (54, 60, 88), (80, 88, 118), (112, 122, 152), (150, 162, 188), (198, 208, 226), (244, 248, 255)],
    'trim': ROWS['gold'], 'bone': ROWS['bone'],
    'glow': [(12, 40, 130), (18, 74, 196), (28, 118, 244), (52, 164, 255), (104, 206, 255), (164, 232, 255), (216, 247, 255), (255, 255, 255)],
    'cloth': [(18, 70, 58), (28, 100, 62), (48, 134, 66), (80, 168, 70), (122, 200, 78), (168, 224, 94), (210, 242, 134), (240, 253, 190)],  # what grows
    'wood': [(34, 20, 32), (56, 32, 40), (82, 48, 48), (110, 68, 58), (138, 92, 72), (168, 120, 92), (198, 154, 122), (228, 194, 164)],
    'violet': [(38, 10, 96), (66, 22, 150), (100, 42, 208), (138, 74, 246), (174, 116, 255), (206, 162, 255), (232, 208, 255), (255, 255, 255)],
    'path': [(92, 80, 92), (126, 112, 114), (158, 142, 136), (186, 170, 156), (208, 194, 174), (226, 214, 194), (240, 231, 214), (252, 247, 236)],
    'pond': [(10, 62, 130), (18, 96, 168), (32, 134, 204), (58, 170, 228), (100, 204, 242), (154, 228, 250), (208, 246, 255), (255, 255, 255)],
    'petal': [(168, 60, 110), (208, 84, 136), (238, 118, 164), (252, 156, 192), (255, 190, 214), (255, 216, 230), (255, 238, 244), (255, 255, 255)],
    'sun': [(170, 90, 10), (214, 130, 16), (244, 172, 30), (255, 206, 62), (255, 226, 112), (255, 240, 164), (255, 249, 214), (255, 255, 255)],
})
sculpt.ORDER[:] = ROLES + ['violet', 'path', 'pond', 'petal', 'sun', 'grey']


def plates(shape, z, row, b, rim=.16, high=.05):  # a flat stone on the ground with a light edge; shape: corners (x, y), against the clock
    q = np.asarray(shape, float); mid = q.mean(0); n = len(q); d = np.linalg.norm(q - mid, axis=1, keepdims=True); s = q + (mid - q) * np.minimum(rim / d, .4)
    v = np.vstack([np.column_stack([q, np.full(n, z - high)]), np.column_stack([s, np.full(n, z)]), [(*mid, z)]])
    f = [t for i in range(n) for t in ((i, (i + 1) % n, n + (i + 1) % n), (i, n + (i + 1) % n, n + i), (n + i, n + (i + 1) % n, 2 * n))]
    m = Mesh(v, f, np.r_[np.full(n, b + .2), np.full(n, b + .1), b - .02], row); m.flat[:] = True; return m
def pie(r0, r1, a0, a1, n=3):  # a piece of a ring
    a = np.linspace(a0, a1, n); return np.vstack([np.column_stack([np.sin(a), np.cos(a)]) * r1, np.column_stack([np.sin(a), np.cos(a)])[::-1] * r0])[::-1]
def disc(r, z, row, b, n=48, inner=None, edge=None):
    a = np.arange(n) / n * 2 * pi; c = np.column_stack([np.cos(a), np.sin(a)]); v = np.vstack([np.column_stack([c * r, np.full(n, z)]), [(0, 0, z)] if inner is None else np.column_stack([c * inner, np.full(n, z)])]); t = np.full(len(v), b); t[n:] = b if edge is None else edge
    f = [(i, (i + 1) % n, n) for i in range(n)] if inner is None else [t_ for i in range(n) for t_ in ((i, (i + 1) % n, n + (i + 1) % n), (i, n + (i + 1) % n, n + i))]
    return Mesh(v, f, t, row)
def stone(size, seed, row='dark', b=.42, cuts=6):  # a rough block with flat faces, its foot at 0
    r = np.random.default_rng(seed); m = sphere(5, 8, 1.); d = m.v / np.abs(m.v).max(1, keepdims=True) ** .55; q = d * (1 + r.uniform(-.16, .1, (len(d), 1))); q[:, 2] = np.maximum(q[:, 2], -.75); q = q * np.asarray(size, float) / 2; q[:, 2] -= q[:, 2].min()
    key = np.round(m.v, 4); _, first, back = np.unique(key, axis=0, return_index=True, return_inverse=True); v = q[first]; f = back.reshape(-1)[m.f]; h = v[:, 2] / max(v[:, 2].max(), .01)
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9); out = Mesh(v, f, b - .12 + .2 * h, row).split(.05, seed)
    out.uv[:, 0] = np.clip(out.uv[:, 0] + np.repeat(np.maximum(n[:, 2], 0) * .2 - .05, 3), .012, .988); return out
def cluster(seed, n=6, size=1., row='glow'):
    r = np.random.default_rng(seed); out = []
    for i in range(n):
        a = i / n * 6.28 + r.uniform(-.3, .3); k = 1.5 if i == 0 else r.uniform(.6, 1.05); lean = 0 if i == 0 else r.uniform(22, 44); R = 0 if i == 0 else 1.1
        out.append(gem([(-.6, .5, 0, 6), (2.2, .74, 0, 6), (3.6, .5, 0, 6), (4.7, 0, 0, 6)], seed + i, 'violet' if row == 'mix' and i % 3 == 1 else 'glow' if row == 'mix' else row, .04).move(turn(0, 0, math.degrees(a)) @ turn(0, lean, 0), (math.cos(a) * R * size, math.sin(a) * R * size, 0), k * size))
    return total(out)
def leaves(points, size, seed, row='cloth', b=.5):  # small cards that stand out from a place
    r = np.random.default_rng(seed); V, F, T = [], [], []
    for p in points:
        n = r.normal(size=3); n[2] = abs(n[2]) * .6; n /= np.linalg.norm(n); s = np.cross(n, (0, 0, 1.)); s /= max(np.linalg.norm(s), .01); d = np.cross(n, s); d = d if d[2] < 0 else -d; k = size * r.uniform(.7, 1.3); i = len(V); t = b + r.uniform(-.18, .2)
        V += [np.array(p) - d * k * .5, p + s * k * .42 + n * k * .15, p + d * k * .6 + n * k * .3, p - s * k * .42 + n * k * .15]; T += [t - .08, t, t + .16, t]; F += [(i, i + 1, i + 2), (i, i + 2, i + 3), (i + 2, i + 1, i), (i + 3, i + 2, i)]
    return Mesh(V, F, np.array(T), row)


# The lair ----------------------------------------------------------------------------------------------------------------------
def lair_rock():
    """A crater torn open by lightning: walls inside, slopes outside, crags on the rim. The way in is left out, the gate stands there."""
    n, gap = 150, .33; A = np.linspace(gap, 2 * pi - gap, n); r = np.random.default_rng(4); crest = np.zeros(n)
    for i in range(17):  # crags
        a = gap + .1 + (i + r.uniform(-.25, .25)) / 16.5 * (2 * pi - 2 * gap - .2); d = np.abs(A - a); crest = np.maximum(crest, r.uniform(16, 38) * (1 - np.minimum(d / r.uniform(.12, .24), 1)) ** 1.15)
    near = np.minimum(A, 2 * pi - A); H = 30 + 10 * smooth(gap, 1.1, near) + 10 * smooth(1.6, 3., near) + crest * (.55 + .45 * smooth(.4, 1.2, near)); out = 67 + 20 * smooth(.6, 1.7, near)
    prof = [(49.6, -1.5), (50.4, .045), (51.6, .12), (50.6, .2), (52, .3), (50.8, .4), (52, .52), (51.4, .64), (53, .78), (54, .9), (55.5, 1.), (.2, .86), (.34, .7), (.46, .5), (.6, .36), (.76, .2), (.9, .07), (1., -1.5)]
    V, T = [], []
    for j, (q, h) in enumerate(prof):
        R = np.full(n, q) if q > 2 else 55.5 + (out - 55.5) * q; z = H * h if h >= 0 else np.full(n, h); a = A
        p = np.column_stack([np.sin(a) * R, np.cos(a) * R, z]); w = waves(p * .055, 3) * 1.9 + waves(p * .14, 5) * 1.0; w = w * (.35 if j < 1 else 1.) ; w = np.maximum(w, -1.3) if j < 11 else w * 1.5
        p[:, 0] += np.sin(a) * w; p[:, 1] += np.cos(a) * w; p[:, 2] += (waves(p * .1, 8) * 1.6) * (0 < j < len(prof) - 1); V.append(p); T.append(np.full(n, .3))
    V = np.vstack(V); F = []
    for j in range(len(prof) - 1):
        for i in range(n - 1): a, b, c, d = j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i; F += [(a, b, c), (a, c, d)] if (i + j) % 2 else [(a, b, d), (b, c, d)]
    F = np.array(F); a, b, c = V[F].transpose(1, 0, 2); nn = np.cross(b - a, c - a); inside = F[:, 0] < 10 * n; mid = (a + b + c) / 3; flat = mid * (1, 1, 0)
    if (nn[inside] * flat[inside]).sum() > 0: F = F[:, ::-1]
    a, b, c = V[F].transpose(1, 0, 2); nn = np.cross(b - a, c - a); nn /= np.maximum(np.linalg.norm(nn, axis=1, keepdims=True), 1e-9)
    top = mid[:, 2] / 80; t = np.where(inside, .2 + .16 * np.clip(top * 1.5, 0, 1), .3 + .1 * np.clip(top, 0, 1)) + .26 * np.maximum(nn[:, 2], 0) + .1 * (nn @ (.6, -.5, .6)) + .05 * np.sin(mid[:, 2] * .8 + 2 * waves(mid * .05, 9)) + r.uniform(-.03, .03, len(F))
    m = Mesh(V[F].reshape(-1, 3), np.arange(len(F) * 3).reshape(-1, 3), np.repeat(t, 3), 'dark', flat=True); out_ = [m]
    for s in (-1, 1):  # cliffs that end the ring beside the gate
        for k, (a, R, w, h) in enumerate(((.33, 52, 13, 33), (.4, 58, 13, 25), (.43, 47.5, 8, 20), (.36, 63, 9, 14))): out_.append(stone((w, w, h), 20 + k + (s > 0) * 7, 'dark', .3).move(None, (s * math.sin(a) * R, math.cos(a) * R, -1)))
    for i in range(16):  # veins where the lightning went in
        a = .55 + i / 15.5 * (2 * pi - 1.1); z = 4 + r.uniform(0, 5); q = [(50.2 - .5, a, z)]
        for k in range(6): q.append((50 - .3 * k + r.uniform(-.2, .2), a + r.uniform(-.045, .045), z + (k + 1) * r.uniform(2.2, 4.)))
        out_.append(sweep([(math.sin(a_) * R, math.cos(a_) * R, z_) for R, a_, z_ in q], (.1, .5, .62, .5, .42, .26, 0), 4, .62, 'glow' if i % 3 else 'violet', flat=True))
    return total(out_)


def dragon_head(count=6500):
    """The head of an old dragon out of grey-blue stone, snout forward, the palate at 0: one walks in under its teeth."""
    c = Clay((-17, -13, -4), (17, 25, 20), .46)
    c.ball((0, -3, 8.5), (12.4, 9.4, 8.6), k=1).box((0, 7, 3), (6.6, 9, 2.4), 2.2, k=2.6).ball((0, 14.4, 2.6), (6, 3.8, 2.9), k=2).rod((0, 15, 4.4), (0, 4, 13), 1., 2.2, k=1.8)
    for s in (-1, 1):
        c.rod((s * 1.6, 8, 11.8), (s * 11.6, 3.4, 18), 1.7, 2.4, k=.9).rod((s * 6, 10, 4), (s * 12, 0, 6.4), 1.5, 3., k=1.6).ball((s * 12.2, -3, 4.6), (3.8, 6, 4.2), k=2).rod((s * 7, 18, 1.8), (s * 12.4, -4, 1.6), 1.3, 2.4, k=1.6).ball((s * 2.8, 16.4, 4.4), (1.3, 1.4, .9), k=.8)
        c.ball((s * 3, 17.6, 4.2), (.5, .8, .4), k=.4, cut=True).ball((s * 6.4, 8.2, 11), (4.3, 3.8, 2.7), turn(0, s * -26, 0), k=.6, cut=True)
    c.box((0, 9, -3.4), (6.2, 17, 3.6), 1.6, k=1.2, cut=True)
    def tone(v, hollow): return np.clip(.2 + .4 * hollow + .012 * (v[:, 2] + 2) + .05 * waves(v * .5, 4), .03, .95)
    m = c.mesh(count, 'dark', tone).split(.035)
    for s in (-1, 1):
        m = m + gem([(-1.6, 0, 0, 6), (-.4, 2.2, 0, 6), (.7, 1.6, .5, 6), (1.3, 0, 0, 6)], 4, 'glow', .24).move(turn(0, s * -26, 0) @ turn(-80, 0, 0) @ np.diag((1.7, .95, 1.)), (s * 6.4, 6.6, 11))
        m = m + horn((s * 8, -3, 14.6), (s * 17, -7, 22), (s * 13.5, -15, 40), 3.1, 'wall', 8, 15) + horn((s * 11, -3, 10.5), (s * 24, -5, 13), (s * 25, -13, 28), 2.3, 'wall', 7, 13) + horn((s * 12.6, 0, 5), (s * 21, -2, 4.6), (s * 24, -8, 12), 1.5, 'wall', 6, 10)
        for k in range(8): y = 16.6 - k * 2.6; x = 5 + 4.2 * smooth(17, 4, y); m = m + fang((s * x, y, 1.4), (6.6, 3.2, 5, 3, 3.8, 2.8, 3.2, 2.4)[k], (1.1, .75, .95, .75, .85, .7, .75, .6)[k], 'wall')
    for k in range(6): y = 13.6 - k * 2.9; z = 5.6 + 2. * k; m = m + horn((0, y, z - .6), (0, y - .6, z + 2), (0, y - 2.6, z + 3 + .35 * k), .75 + .07 * k, 'wall', 5, 6)
    return m + total([fang((x, 17.6 - abs(x) * .2, 1.4), 3, .7, 'wall') for x in (-2.4, 0, 2.4)])
def lair_gate():  # the way between is 24 wide and 13 high
    m = dragon_head().move(turn(-11, 0, 0), (0, 57, 19.2), 1.22)
    for s in (-1, 1):  # the lower jaw lies in the ground, a bone on each side with its teeth up
        m = m + rib(curve((s * 17.5, 47, 6), (s * 17.5, 70, -1), (s * 13.4, 82, 1.4), 9), np.linspace(4.4, 3.2, 9), np.linspace(7, 3.6, 9), 'dark', .4, up=(0, 0, 1)) + horn((s * 13.4, 81, 1), (s * 11.6, 86, 2), (s * 10.6, 84.5, 7), 1.4, 'wall', 6, 8)
        for k in range(5): y = 57 + k * 5; x = 16.6 - k * .7; m = m + horn((s * x, y, 2.6 - .2 * k), (s * (x - .8), y, 6), (s * (x - 1.9), y + .4, 8.6 - .5 * k), 1.15, 'wall', 6, 7)
        m = m + slab((9, 9, 17), (s * 19.5, 53, -1), 'dark', .34, .8, taper=.82) + slab((8.6, 8.6, 1.3), (s * 19.5, 53, 15.2), 'metal', .44, .3) + stone((9, 8, 6), 3 + s, 'dark', .36).move(None, (s * 24, 59, -1)) + cluster(9 + s, 5, 1.25, 'mix').move(None, (s * 23, 64, 0))
        for z in (4.5, 9.5): m = m + rib(np.array([(math.cos(a) * 5.4 + s * 19.5, math.sin(a) * 5.4 + 53, z + .5 * math.cos(2 * a)) for a in np.arange(16) / 16 * 2 * pi]), .6, .8, 'metal', .5, True, (0, 0, 1))
    return m
def lair_floor():
    """Flat slabs round the shaft; light stands in the cracks, the nearer to the middle the more."""
    r = np.random.default_rng(6); n = 60; a = np.arange(n) / n * 2 * pi; V, T, F = [], [], []
    for R, t in ((13, .62), (20, .42), (28, .2), (38, .06), (46.4, .02)): V += [(math.cos(x) * R, math.sin(x) * R, .035) for x in a]; T += [t] * n
    for j in range(4):
        for i in range(n): p, q, u, w = j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i; F += [(p, u, q), (p, w, u)]
    m = Mesh(V, F, np.array(T), 'glow'); out = [m]
    for ring, (r0, r1, k) in enumerate(((13.4, 17.6, 18), (18, 24, 22), (24.4, 31, 26), (31.4, 38.4, 30), (38.8, 46.6, 34))):
        cut = np.cumsum(r.uniform(.6, 1.4, k)); cut = cut / cut[-1] * 2 * pi + r.uniform(0, 1)
        for i in range(k):
            a0, a1 = cut[i - 1] - (2 * pi if i == 0 else 0), cut[i]; g = .11 / r0 + .004; q = pie(r0 + r.uniform(0, .3), r1 - r.uniform(0, .3), a0 + g, a1 - g, 4); rune = ring == 1 and i % 2 == 0
            if r.uniform() < .3 and not rune:  # cracked in two
                s = r.uniform(.3, .7); am = a0 + (a1 - a0) * s; out += [plates(pie(r0 + .1, r1 - .2, a0 + g, am - g * .6 + r.uniform(-.01, .01), 3), .12, 'dark', .3 + r.uniform(-.05, .05)), plates(pie(r0 + .2, r1 - .1, am + g * .6, a1 - g, 3), .11, 'dark', .27 + r.uniform(-.05, .05))]
            else: out.append(plates(q, .12, 'metal' if ring == 1 else 'dark', (.3 if ring != 1 else .26) + r.uniform(-.05, .05)))
            if rune:
                am = (a0 + a1) / 2; o = np.array((math.sin(am), math.cos(am))) * 21; e = np.array((math.cos(am), -math.sin(am))); u = o / 21
                for (x0, y0), (x1, y1) in [[((-1, -1.6), (.2, .1)), ((.2, .1), (-.5, .3)), ((-.5, .3), (.9, 1.8))], [((0, -1.8), (0, 1.8)), ((0, .4), (1, 1.4)), ((0, .4), (-1, 1.4))], [((-.9, -1.4), (-.9, 1.4)), ((-.9, 1.4), (.9, .4)), ((.9, .4), (.9, -1.4))]][i // 2 % 3]:
                    p, q_ = o + e * x0 + u * y0, o + e * x1 + u * y1; d = q_ - p; s = np.array((-d[1], d[0])) / np.linalg.norm(d) * .17; out.append(plates([p - s, q_ - s, q_ + s, p + s], .14, 'glow', .6, .03, .02))
    return total(out)
def lair_well():  # the rim of the shaft: broken teeth of rock, bent outwards
    out = []; r = np.random.default_rng(8)
    for i in range(22): a = i / 22 * 2 * pi; w = r.uniform(2.6, 3.8); out.append(stone((w, 2.6, r.uniform(.7, 1.9)), i, 'dark', .4).move(turn(0, 0, 90 - math.degrees(a)), (math.sin(a) * 13.2, math.cos(a) * 13.2, -.2)))
    return total(out)
def lair_swirl():  # what boils in the shaft: arms of light, flat
    out = [disc(12.6, .02, 'glow', .02, 40, 6, .16), disc(6, .02, 'glow', .16, 24, None, .6)]
    for k in range(5):
        t = np.linspace(0, 1, 13); a = k * 2 * pi / 5 + t * 2.3; R = 12.2 - 11.4 * t; c = np.column_stack([np.cos(a) * R, np.sin(a) * R]); d = np.gradient(c, axis=0); s = np.column_stack([-d[:, 1], d[:, 0]]) / np.linalg.norm(d, axis=1, keepdims=True) * (1.5 * np.sin(np.clip(t * 1.1, 0, 1) * pi) ** .8 + .05)[:, None]
        V = np.vstack([np.column_stack([c - s, np.full(13, .05)]), np.column_stack([c, np.full(13, .07)]), np.column_stack([c + s, np.full(13, .05)])]); F = []
        for i in range(12):
            for j in (0, 13): F += [(j + i, j + i + 1, j + i + 14), (j + i, j + i + 14, j + i + 13)]
        m = Mesh(V, F, np.r_[np.full(13, .2), .45 + .5 * t, np.full(13, .25)], 'glow' if k % 2 else 'violet'); a_, b_, c_ = m.v[m.f].transpose(1, 0, 2); bad = np.cross(b_ - a_, c_ - a_)[:, 2] < 0; m.f[bad] = m.f[bad][:, ::-1]; out.append(m)
    return total(out)
def lair_pillar():  # a storm stone: chains, runes, a claw that holds a crystal
    m = slab((7, 7, 1.2), row='dark', b=.34, bevel=.4) + slab((5.6, 5.6, 1), (0, 0, 1.2), 'metal', .36, .3) + lathe([(2.4, 2.2), (2.1, 5), (1.9, 11), (2.1, 16), (2.7, 17.4)], 6, 'dark', .36, star=.06)
    for z in (5.4, 14): m = m + lathe([(2.1, z - .5), (2.5, z - .3), (2.5, z + .3), (2.1, z + .5)], 6, 'trim', .42)
    for i in range(6): a = (i + 1) / 6 * 2 * pi; m = m + slab((.34, .3, 6), (math.cos(a) * 1.72, math.sin(a) * 1.72, 6.8), 'glow', .5, .08, turn(0, 0, math.degrees(a) + 90))
    for i in range(4): a = i / 4 * 2 * pi + pi / 4; c, s = math.cos(a), math.sin(a); m = m + horn((c * 1.8, s * 1.8, 16.6), (c * 5, s * 5, 18.4), (c * 1.9, s * 1.9, 23.4), .85, 'metal', 5, 9)
    return m + gem([(16.8, 0, 0, 6), (18.6, 1.5, 0, 6), (21.4, 1.3, .5, 6), (24.4, 0, 0, 6)], 5, 'glow', .1)
def coins(n, R, high, seed, foot=0.):
    g = np.random.default_rng(seed); coin = lathe([(.5, 0), (.5, .17)], 7, 'trim', .72); out = [lathe([(R, foot), (R * .82, high * .34), (R * .5, high * .7), (R * .2, high * .95), (0, high)], 11, 'trim', .46)]
    for i in range(n): q = g.uniform(0, 6.28); k = math.sqrt(g.uniform(0, 1.1)); out.append(coin.move(turn(g.uniform(-50, 50), g.uniform(-50, 50), 0), (math.cos(q) * R * k, math.sin(q) * R * k, max(high * (1 - k ** 1.15), 0) + .12)))
    return total(out)
def lair_hoard():  # what it has carried home
    m = coins(90, 6, 4.2, 1) + coins(24, 2.8, 1.6, 2).move(None, (6, 2.4, 0)); chest = slab((4.4, 3, 2), row='wood', b=.42, bevel=.2) + slab((4.7, 3.2, .5), (0, 0, 1.7), 'trim', .5) + total([slab((.5, 3.3, 2.2), (x, 0, 0), 'trim', .46) for x in (-1.6, 1.6)]) + coins(14, 1.6, 1., 3).move(None, (0, 0, 2.1)) + slab((4.6, .6, 2.8), (0, -1.6, 2), 'wood', .4, .2, turn(18, 0, 0))
    cup = lathe([(.8, 0), (.25, .4), (.25, 1.2), (1, 1.8), (1.15, 3), (.95, 2.9)], 8, 'trim', .55)
    m = m + chest.move(turn(0, 0, 24), (-6.4, 3.2, 0)) + cup.move(turn(30, 20, 0), (2, 3.4, 2)) + cup.move(turn(-60, 10, 30), (-3, 4, 1.4), .9)
    blade = slab((.8, .24, 6), (0, 0, 0), 'metal', .6, .1, taper=.7) + slab((2.6, .5, .5), (0, 0, 6), 'trim', .55) + slab((.4, .4, 1.6), (0, 0, 6.5), 'wood', .4) + lathe([(.4, 8), (.5, 8.4), (0, 8.8)], 6, 'glow', .5)
    m = m + blade.move(turn(10, 14, 20), (1.6, -.6, 2.4)) + blade.move(turn(-24, -20, 70), (-2.4, -1.4, 1.6), .85)
    for i, row in enumerate(('glow', 'violet', 'petal', 'glow', 'violet')): m = m + gem([(-.7, 0, 0, 6), (0, .8, 0, 6), (.4, .55, .5, 6), (.6, 0, 0, 6)], i, row, .1).move(turn(20 * i, 30, 0), (math.cos(i * 1.4 + 1) * 3.6, math.sin(i * 1.4 + 1) * 3.6, 2.1))
    return m
def lair_nest():  # its eggs, in broken trunks
    r = np.random.default_rng(7); m = lathe([(5.4, 0), (5.8, 1), (4.6, 2), (3.4, 1.1), (0, .8)], 12, 'wood', .22)
    for i in range(34):
        a = i * 2.4; R = 4.9 + r.uniform(-.7, .8); z = .5 + r.uniform(0, 2); d = np.array((-math.sin(a), math.cos(a), r.uniform(-.25, .3))); p = np.array((math.cos(a) * R, math.sin(a) * R, z)); L = r.uniform(2.6, 4.2); m = m + sweep([p - d * L, p + (0, 0, .2), p + d * L + np.array((math.cos(a), math.sin(a), .5)) * .5], (.3, .42, .06), 5, (.3, .45, .7), 'wood', flat=True)
    for i, (x, y, s, row) in enumerate(((0, 1.5, 1, 'glow'), (-1.6, -.9, .9, 'violet'), (1.7, -.8, .84, 'glow'))):
        e = sphere(9, 12, 1.); v = e.v * (1.35, 1.35, 1.9); v[:, :2] *= (1 - .16 * e.v[:, 2:3]); spots = waves(e.v * 3.2, 5 + i) > .45; egg = Mesh(v, e.f, .22 + .2 * (e.v[:, 2] + 1) / 2 + np.where(spots, .42, 0), row); m = m + egg.move(turn(12 * (i - 1), 8 * i, 0), (x, y, 2.6), s)
    return m
def lair_ribs():  # an older beast: its ribs stand out of the ground, 11 studs to both sides stay free
    m = rib([(0, y, 20.5 - .03 * y * y / 4) for y in np.linspace(-15, 15, 9)], 2.2, 2, 'bone', .4)
    for k, y in enumerate((-13, -6.5, 0, 6.5, 13)):
        h = 20.4 - .012 * y * y; w = 13.6 - .015 * y * y
        for s in (-1, 1):
            c = np.vstack([curve((s * .8, y, h), (s * w * .95, y, h + 1.4), (s * w, y + .6, h * .5), 7), curve((s * w, y + .6, h * .5), (s * w, y + 1, 2.4), (s * (w - 1.8), y + 1.2, -1), 6)[1:]]); m = m + rib(c, np.linspace(1.7, .8, len(c)), np.linspace(1.3, .8, len(c)), 'bone', .46 - .02 * k)
        m = m + horn((0, y, h + .6), (0, y - 1, h + 2.6), (0, y - 2.4, h + 4.4), .8, 'bone', 5, 6) + lathe([(1.5, h - .9), (1.9, h), (1.5, h + .9)], 7, 'bone', .5, (0, y, 0))
    return m
def lair_post():  # shows the way: a leaning stone, a crystal in a cage of iron on a chain
    m = stone((4.4, 4, 2), 5, 'dark', .4) + slab((1.9, 1.7, 9.6), (0, 0, .8), 'dark', .36, .3, turn(0, -5, 0), taper=.72) + horn((-.6, 0, 9.6), (-1, 0, 13), (3.4, 0, 12.4), .8, 'metal', 6, 9) + slab((2.1, 2, .6), (-.5, 0, 7.4), 'trim', .42) + slab((.24, 1.9, 2.6), (.6, 0, 3.6), 'glow', .45, .06)
    m = m + rib([(3, 0, 12.2), (3, 0, 10.4)], .18, .18, 'metal', .55) + gem([(7, 0, 0, 6), (8, .75, 0, 6), (9.2, .62, .5, 6), (10.2, 0, 0, 6)], 3, 'glow', .14).move(None, (3, 0, 0))
    for i in range(4): a = i * pi / 2; c, s = math.cos(a), math.sin(a); m = m + rib([(3 + c * .1, s * .1, 10.5), (3 + c * 1.05, s * 1.05, 9.3), (3 + c * .95, s * .95, 7.8), (3 + c * .1, s * .1, 6.7)], .16, .2, 'metal', .5, up=(-s, c, 0))
    return m
def lair_crystals(seed): return cluster(seed, 8, 1.5, 'mix') + stone((5, 4.4, 1.6), seed, 'dark', .38).move(None, (0, 0, -.4)) + stone((3, 2.6, 1.6), seed + 1, 'dark', .4).move(None, (2.6, 1, -.3))
def lair_road(seed):  # 50 long, of slabs that the storms have broken
    r = np.random.default_rng(seed); out = []
    for k in range(12):
        y0, y1 = -25 + k * 25 / 6, -25 + (k + 1) * 25 / 6; x = -7.4 + r.uniform(-.4, .4)
        while x < 6.6:
            w = r.uniform(2.6, 5); x1 = min(x + w, 7.4 + r.uniform(-.3, .3))
            if x1 - x > .8 and r.uniform() > .09: q = np.array([(x + .12, y0 + .12), (x1 - .12, y0 + .12), (x1 - .12, y1 - .12), (x + .12, y1 - .12)]) + r.uniform(-.14, .14, (4, 2)); out.append(plates(q, .12 + r.uniform(0, .03), 'dark', .46 + r.uniform(-.07, .07), .2))
            x = x1
    for s in (-1, 1):
        for k in range(9): out.append(stone((r.uniform(1, 2.2), r.uniform(1.6, 3.4), r.uniform(.5, 1.2)), seed * 50 + k + (s > 0) * 20, 'dark', .5).move(None, (s * (8.4 + r.uniform(0, 1)), -23 + k * 5.6 + r.uniform(-1, 1), -.2)))
    return total(out)


# The square --------------------------------------------------------------------------------------------------------------------
def square_floor():
    """Ten rays of a star, each points at the road to a base; round it rings of pale and blue stones with golden bands. All of it lies flat."""
    r = np.random.default_rng(3); out = [disc(39, .03, 'trim', .42, 80, 12.6, .5)]
    for r0, r1, k, row, b in ((12.9, 15.9, 20, 'wall', .56), (31.2, 34.2, 60, 'path', .5), (34.4, 38.2, 40, 'wall', .52)):
        for i in range(k): a0, a1 = (i - .5) / k * 2 * pi, (i + .5) / k * 2 * pi; g = .1 / r0; out.append(plates(pie(r0, r1, a0 + g, a1 - g), .1, 'metal' if row == 'wall' and k == 40 and i % 4 == 2 else row, b + r.uniform(-.05, .05) - (.1 if row == 'path' and i % 2 else 0), .14))
    for i in range(10):
        a = (i + .5) * pi / 5; P = lambda R, d: np.array((math.sin(a + d), math.cos(a + d))) * R; g = .012
        for s in (-1, 1):  # two halves of a ray, one light and one in shadow
            q = [P(16.3, s * .02), P(16.3, s * (pi / 10 - .02)), P(22, s * .165), P(30.6, s * .006)]; out.append(plates(q if s < 0 else q[::-1], .1, 'glow' if i % 2 else 'metal', (.36 if s < 0 else .22) if i % 2 else (.62 if s < 0 else .46), .16))
            b0, b1 = s * (pi / 10 - .012), None; w = [P(17, s * pi / 10 - s * .004), P(30.8, s * pi / 10 - s * .004), P(30.8, s * .04), P(22.6, s * .19)]; out.append(plates(w[::-1] if s > 0 else w, .1, 'wall', (.5 if s < 0 else .58) + r.uniform(-.03, .03), .16))
        c = P(36.3, 0); e = np.arange(6) / 6 * 2 * pi; out.append(plates(np.column_stack([np.cos(e), np.sin(e)]) * 1.15 + c, .13, 'trim', .62, .2, .03))
    m = total(out); a, b, c = m.v[m.f].transpose(1, 0, 2); bad = np.cross(b - a, c - a)[:, 2] < 0; m.f[bad] = m.f[bad][:, ::-1]; return m
def square_road():  # from the square to a base, 142 long: big slabs in a bond, a kerb, grass in the joints
    r = np.random.default_rng(12); out = []; y, k = -71., 0
    while y < 70.8:
        d = min(r.uniform(3.4, 4.6), 71 - y); cuts = [-5.9, *sorted([-2.2 + r.uniform(-.9, .9) - (k % 2) * 1.2, 1.9 + r.uniform(-.9, .9) + (k % 2) * 1.]), 5.9]
        for x0, x1 in zip(cuts, cuts[1:]): c = .42; q = [(x0 + .1 + c, y + .1), (x1 - .1 - c, y + .1), (x1 - .1, y + .1 + c), (x1 - .1, y + d - .1 - c), (x1 - .1 - c, y + d - .1), (x0 + .1 + c, y + d - .1), (x0 + .1, y + d - .1 - c), (x0 + .1, y + .1 + c)]; out.append(plates(q, .1 + r.uniform(0, .025), 'path', .5 + r.uniform(-.1, .1), .2))
        y += d; k += 1
    for s in (-1, 1):
        for i in range(36): out.append(slab((.9, 3.8, .3), (s * 6.55, -69 + i * 3.94, 0), 'wall', .5 + r.uniform(-.06, .06), .1))
        for i in range(26): out.append(leaves(np.column_stack([s * 7.1 + r.uniform(-.3, .4, 5), -70 + i * 5.5 + r.uniform(-1, 1, 5), np.full(5, .22)]), .75, i, b=.42))
    return total(out)
def square_pier():  # stands beside the end of a road; the game hangs a stone in the colour of an element over it
    m = slab((4.6, 4.6, .9), row='wall', b=.42, bevel=.3) + slab((3.7, 3.7, .6), (0, 0, .9), 'path', .46, .2) + lathe([(1.5, 1.5), (1.3, 2.1), (1.12, 2.6), (1.02, 6.4), (1.3, 7), (1.75, 7.4)], 10, 'wall', .52, star=.09) + lathe([(1.36, 2.3), (1.6, 2.5), (1.6, 2.8), (1.3, 3)], 10, 'trim', .5) + slab((3.8, 3.8, .7), (0, 0, 7.4), 'wall', .54, .22)
    for i in range(4): a = i * pi / 2 + pi / 4; c, s = math.cos(a), math.sin(a); m = m + horn((c * 1.9, s * 1.9, 8), (c * 3., s * 3., 9.4), (c * 1.5, s * 1.5, 11.6), .38, 'trim', 5, 7) + slab((.9, .3, 1.8), (math.cos(a + pi / 4) * 1.75, math.sin(a + pi / 4) * 1.75, 7.0), 'trim', .5, .1, turn(0, 0, i * 90))
    return m
def square_lamp():
    m = lathe([(1.2, 0), (1.2, .5), (.7, .9), (.5, 1.6), (.32, 2.2)], 8, 'wall', .5) + lathe([(.3, 2), (.24, 8.6)], 8, 'metal', .42) + lathe([(.3, 5), (.46, 5.2), (.3, 5.5)], 8, 'trim', .55)
    m = m + rib(curve((0, 0, 8.4), (0, 0, 11.6), (2, 0, 11.4), 8), .28, .28, 'metal', .46) + rib([(2, 0, 11.4), (2, 0, 10.4)], .12, .12, 'metal', .5)
    m = m + lathe([(.1, 7.3), (.62, 7.6), (.78, 8.9), (.5, 9.5)], 6, 'glow', .74, (2, 0, 0)) + lathe([(1.05, 9.4), (.7, 9.9), (.12, 10.6)], 6, 'metal', .46, (2, 0, 0)) + lathe([(.12, 6.9), (.5, 7.3), (.7, 7.6)], 6, 'trim', .5, (2, 0, 0))
    return m + total([rib([(2 + math.cos(a) * .66, math.sin(a) * .66, 7.5), (2 + math.cos(a) * .86, math.sin(a) * .86, 9.5)], .12, .12, 'trim', .5, up=(-math.sin(a), math.cos(a), 0)) for a in np.arange(6) / 6 * 2 * pi])
def fluted(h, r=1.3, broken=None, seed=1):  # a pillar of the ruins; broken: a jagged end
    m = slab((4, 4, .8), row='wall', b=.4, bevel=.2) + lathe([(1.7, .8), (1.85, 1.1), (1.5, 1.5)], 12, 'wall', .5); top = h if broken is None else h - .6; k = 14; m = m + lathe([(r * 1.06, 1.4), (r, 2.4), (r * .9, top - .4 if broken is None else top)], k * 2 // 2 * 2, 'wall', .5, star=.11)
    if broken is None: return m + lathe([(r * .95, h - .5), (r * 1.2, h - .2), (r * 1.7, h + .3)], 12, 'wall', .5) + slab((3.9, 3.9, .8), (0, 0, h + .3), 'wall', .5, .2)
    g = np.random.default_rng(seed)
    for i in range(6): a = i / 6 * 6.28; m = m + stone((r * 1.05, r * 1.05, g.uniform(.6, 2.2)), seed + i, 'wall', .46).move(None, (math.cos(a) * r * .5, math.sin(a) * r * .5, top - .4))
    return m
def ivy(path, seed, n=60, size=.8, wide=.7): r = np.random.default_rng(seed); p = np.asarray(path, float); t = r.uniform(0, len(p) - 1.001, n); i = t.astype(int); q = p[i] + (p[i + 1] - p[i]) * (t - i)[:, None]; return leaves(q + r.normal(0, wide * .5, (n, 3)), size, seed)
def ruin_arch():
    m = fluted(10.4).move(None, (-5.4, 0, 0)) + fluted(10.4).move(None, (5.4, 0, 0)); a = np.linspace(-.02, pi + .02, 10)
    for i in range(9):  # the stones of the bow; the one in the middle is of gold
        q = [(math.cos(t) * R, 11.5 + math.sin(t) * R * .82) for R, t in ((4.1, a[i] + .01), (6.9, a[i] + .01), (6.9, a[i + 1] - .01), (4.1, a[i + 1] - .01))]; out = i == 4; m = m + filled(np.array(q) * (1, 1), -1.7 if out else -1.35, 1.7 if out else 1.35, 'trim' if out else 'wall', .5 + .05 * (i % 2))
    m = m + stone((2.6, 2.2, 1.8), 4, 'wall', .44).move(None, (2, 3.6, -.1)) + stone((2, 1.8, 1.2), 5, 'wall', .46).move(None, (-2.6, -3.4, -.1))
    return m + ivy([(-5.4, .4, 1), (-6, 1.2, 7), (-5.6, .6, 12), (-3, 0, 16.6), (0, .4, 17.4)], 1, 110, 1.1, 1.3) + ivy([(5.4, 1, 0), (6.4, .8, 4), (6, 1.2, 6.5)], 2, 40, 1, 1.)
def ruin_wall():  # a corner with a window, a column beside it
    out = []; r = np.random.default_rng(9)
    for k, (row, top) in enumerate(((0, 6), (1, 6), (2, 5), (3, 4), (4, 3), (5, 1))):
        for i in range(top + 0): x = -6.4 + i * 2.5 + (k % 2) * .8; out.append(slab((2.42, 2.2, 1.42), (x, 5, k * 1.44), 'wall', .46 + r.uniform(-.09, .09), .16))
    for k in range(3):
        for i in range(4 - k): out.append(slab((2.2, 2.4, 1.42), (-6.2, 2.6 - i * 2.46 - (k % 2) * .5, k * 1.44), 'wall', .44 + r.uniform(-.09, .09), .16))
    return total(out) + fluted(6.4, 1.3, True, 3).move(None, (6, -3, 0)) + stone((2.8, 2.2, 1.7), 2, 'wall', .44).move(None, (1.6, 1.4, -.1)) + stone((1.8, 1.5, 1.1), 8, 'wall', .5).move(None, (3.4, 2.6, -.1)) + ivy([(-7, 6.2, 0), (-5.6, 5.6, 5), (-3.4, 5, 8.6), (0, 5.2, 7.4), (3, 6, 5)], 3, 130, 1.05, 1.2) + ivy([(-7.2, 1, 3.8), (-7.4, -2, 2.4)], 4, 34, .95, 1.)
def ruin_columns():  # three that stand, one that has fallen in pieces
    m = fluted(9.6, 1.35).move(None, (-6, 3, 0)) + fluted(4.8, 1.35, True, 5).move(None, (5, 4, 0)) + fluted(7, 1.35, True, 9).move(None, (-1, 8, 0)) + slab((4, 4, .8), (4, -5, 0), 'wall', .42, .2)
    for k, (x, y, a) in enumerate(((-6.2, -4.2, 0), (-2.8, -5, 6), (.8, -5.4, -10))): m = m + lathe([(1.2, -1.55), (1.26, -1.4), (1.26, 1.4), (1.2, 1.55)], 14, 'wall', .5, star=.1).move(turn(0, 0, a) @ turn(0, 90, 0), (x, y, 1.15))
    return m + ivy([(-6, 3.4, 0), (-5.2, 4, 5), (-6.4, 2.6, 9)], 5, 70, 1., 1.2) + ivy([(-6, -4, 2.2), (1, -5, 2.2)], 6, 46, .9, 1.2)
def pond():  # 34 across: natural stones, water that gets light at the edge, lilies; the waterfall comes down in the middle
    r = np.random.default_rng(5); m = disc(15.6, .42, 'pond', .62, 40, 11, .4) + disc(11, .42, 'pond', .4, 40, None, .22)
    for R, b in ((13.2, .7), (8.6, .55), (5.4, .75)): m = m + disc(R, .47, 'pond', b, 36, R - .34, b)
    n = 26
    for i in range(n): a = i / n * 2 * pi; w = 2 * pi * 16 / n; m = m + stone((w * r.uniform(.95, 1.25), r.uniform(2.2, 3.4), r.uniform(1., 2.2)), i, 'path' if i % 3 else 'wall', .42).move(turn(0, 0, 90 - math.degrees(a)), (math.sin(a) * 16, math.cos(a) * 16, -.35))
    for i, (a, R, s) in enumerate(((.5, 11.6, 1.4), (.72, 9.6, 1.1), (2.4, 12, 1.5), (2.62, 10.2, 1), (4.3, 11.4, 1.3), (5.4, 12.2, 1.2))):
        t = np.linspace(.35, 2 * pi - .35, 12) + a; q = np.column_stack([np.cos(t), np.sin(t)]) * s * 1.2; m = m + plates(np.vstack([q, [(0, 0)]]), .56, 'cloth', .42, .14, .06).move(None, (math.sin(a) * R, math.cos(a) * R, 0))
        if i % 2 == 0: m = m + total([leaves([(math.sin(a) * R + math.cos(k) * .3, math.cos(a) * R + math.sin(k) * .3, .85)], 1.1, i * 9 + int(k * 3), 'petal', .62) for k in np.arange(6) / 6 * 6.28])
    for i, a in enumerate((1.3, 3.4, 4.9)):  # reeds
        for k in range(8): x, y = math.sin(a) * 14.4 + r.normal(0, .8), math.cos(a) * 14.4 + r.normal(0, .8); h = r.uniform(3, 5.4); m = m + sweep([(x, y, .2), (x + .1, y, h * .6), (x + r.uniform(-.8, .8), y + r.uniform(-.6, .6), h)], (.12, .1, 0), 3, (.25, .45, .75), 'cloth') + (lathe([(.05, h * .66), (.2, h * .7), (.2, h * .9), (0, h * .96)], 5, 'wood', .4, (x + .1, y, 0)) if k % 3 == 0 else sweep([(x, y, h * .3), (x, y, h * .31), (x, y, h * .32)], (0, .01, 0), 3))
    return m
def flowers(row, seed):  # a small bed
    r = np.random.default_rng(seed); m = leaves(np.column_stack([np.clip(r.normal(0, 1.2, 34), -2.2, 2.2), np.clip(r.normal(0, 1.2, 34), -2.2, 2.2), np.full(34, .3)]), .95, seed, 'cloth', .42)
    for i in range(8):
        a, R = i * 2.4, .5 + .32 * i; x, y, h = math.cos(a) * R, math.sin(a) * R, r.uniform(1.1, 2.); c = np.array((x, y, h)); tilt = turn(r.uniform(-24, 24), r.uniform(-24, 24), 0); m = m + sweep([(x, y, 0), (x, y, h * .5), c], (.07, .06, .05), 3, .4, 'cloth'); V, F, T = [], [], []
        for k in range(6): b = k / 6 * 6.28; d, s = np.array((math.cos(b), math.sin(b), 0)), np.array((-math.sin(b), math.cos(b), 0)); j = len(V); V += [d * .1, d * .42 + s * .24 + (0, 0, .1), d * .78 + (0, 0, .04), d * .42 - s * .24 + (0, 0, .1)]; T += [.35, .6, .82, .55]; F += [(j, j + 2, j + 1), (j, j + 3, j + 2), (j, j + 1, j + 2), (j, j + 2, j + 3)]
        m = m + Mesh(V, F, np.array(T), row).move(tilt, c) + lathe([(.2, 0), (.16, .16), (0, .24)], 5, 'sun' if row != 'sun' else 'wood', .5).move(tilt, c)
    return m
def windpad():  # where the column of wind lifts a hero: a compass of pale stone
    m = disc(4.2, .1, 'pond', .5, 24, None, .75) + total([plates(pie(4.4, 5.9, i / 12 * 2 * pi + .02, (i + 1) / 12 * 2 * pi - .02), .16, 'wall', .52 + .06 * (i % 2)) for i in range(12)]) + disc(6.3, .08, 'trim', .5, 36, 5.9, .5)
    for k in range(4):
        t = np.linspace(0, 1, 9); a = k * pi / 2 + t * 1.5; c = np.column_stack([np.cos(a), np.sin(a)]) * (3.9 - 3.3 * t)[:, None]; d = np.gradient(c, axis=0); s = np.column_stack([-d[:, 1], d[:, 0]]) / np.linalg.norm(d, axis=1, keepdims=True) * (.5 * np.sin(t * pi) + .03)[:, None]
        for i in range(8): m = m + plates([c[i] - s[i], c[i + 1] - s[i + 1], c[i + 1] + s[i + 1], c[i] + s[i]], .17, 'pond', .85, .01, .01)
    a, b, c = m.v[m.f].transpose(1, 0, 2); bad = np.cross(b - a, c - a)[:, 2] < 0; m.f[bad] = m.f[bad][:, ::-1]; return m
def hill_stone():  # the ring somebody has to hold: flat, 22 across, a crown is cut into it
    m = disc(11, .03, 'metal', .3, 48, None, .3)
    for r0, r1, k, b in ((4, 7.4, 10, .4), (7.6, 10.6, 20, .46)): m = m + total([plates(pie(r0, r1, (i + .02) / k * 2 * pi, (i + .98) / k * 2 * pi), .06, 'metal', b + .06 * (i % 2), .16) for i in range(k)])
    crown = np.array([(-2.4, -1.5), (2.4, -1.5), (2.9, 1.5), (1.3, .2), (0, 2.3), (-1.3, .2), (-2.9, 1.5)]); m = m + disc(3.7, .06, 'dark', .3, 30)
    for t in ((0, 1, 3), (0, 3, 5), (1, 2, 3), (0, 5, 6), (3, 4, 5)): m = m + plates(crown[list(t)], .09, 'trim', .6, .1, .02)
    a, b, c = m.v[m.f].transpose(1, 0, 2); bad = np.cross(b - a, c - a)[:, 2] < 0; m.f[bad] = m.f[bad][:, ::-1]; return m
def hill_post():  # one of the four at the ring; the game puts its lights into the grooves and the cup
    m = slab((3.6, 3.6, .8), row='dark', b=.42, bevel=.25) + slab((2.8, 2.8, .5), (0, 0, .8), 'trim', .48, .14) + slab((1.9, 1.9, 4.2), (0, 0, 1.3), 'metal', .44, .24, taper=.86) + slab((2.6, 2.6, .5), (0, 0, 5.2), 'trim', .5, .16) + lathe([(.7, 5.7), (1.25, 6), (1.35, 6.5), (1, 6.4)], 8, 'trim', .52)
    for i in range(4): a = i * pi / 2 + pi / 4; c, s = math.cos(a), math.sin(a); m = m + horn((c * 1.6, s * 1.6, 5.5), (c * 2.7, s * 2.7, 6.4), (c * 1.7, s * 1.7, 8.2), .3, 'trim', 5, 6)
    return m
def crown():  # its middle at 0
    n = 10; a = np.arange(40) / 40 * 2 * pi; ring = lambda z, w, d, R=2.7: rib(np.column_stack([np.cos(a) * R, np.sin(a) * R, np.full(40, z)]), d, w, 'trim', .52, True, (0, 0, 1)); m = ring(-.7, .4, .75) + ring(.5, .3, .6) + lathe([(2.55, -.6), (2.62, .5)], 20, 'trim', .42) + lathe([(2.35, -.6), (2.35, .5), (0, 1.3)], 16, 'violet', .3)
    for i in range(n):
        b = i / n * 2 * pi; c, s = math.cos(b), math.sin(b); big = i % 2 == 0; h = 3.4 if big else 2.1; m = m + horn((c * 2.7, s * 2.7, .4), (c * 3.3, s * 3.3, 1.4), (c * 3., s * 3., h), .5 if big else .36, 'trim', 5, 6, 0, tone=(.45, .85)) + gem([(-.5, 0, 0, 6), (0, .42, 0, 6), (.5, 0, 0, 6)], i, 'petal' if big else 'glow', .06).move(turn(0, 0, math.degrees(b)), (c * 2.95, s * 2.95, -.1))
        if big: m = m + gem([(-.4, 0, 0, 6), (.1, .4, 0, 6), (.6, 0, 0, 6)], i, 'glow', .2).move(None, (c * 3., s * 3., h + .3))
    return m


PARTS = {'LairRock': lair_rock, 'LairGate': lair_gate, 'LairFloor': lair_floor, 'LairWell': lair_well, 'LairSwirl': lair_swirl, 'LairPillar': lair_pillar, 'LairHoard': lair_hoard, 'LairNest': lair_nest, 'LairRibs': lair_ribs, 'LairPost': lair_post,
         'LairCrystalsA': lambda: lair_crystals(3), 'LairCrystalsB': lambda: lair_crystals(14), 'LairRoadA': lambda: lair_road(1), 'LairRoadB': lambda: lair_road(2), 'SquareFloor': square_floor, 'SquareRoad': square_road, 'SquarePier': square_pier, 'SquareLamp': square_lamp,
         'RuinArch': ruin_arch, 'RuinWall': ruin_wall, 'RuinColumns': ruin_columns, 'SquarePond': pond, 'FlowersA': lambda: flowers('petal', 1), 'FlowersB': lambda: flowers('sun', 2), 'FlowersC': lambda: flowers('violet', 3), 'SquareWind': windpad, 'HillStone': hill_stone, 'HillPost': hill_post, 'HillCrown': crown}
if __name__ == '__main__':
    import bpy
    OUT, PALETTE = sys.argv[1:3]; only = sys.argv[3].split(',') if len(sys.argv) > 3 else None; bpy.ops.wm.read_factory_settings(use_empty=True); palette(PALETTE); lines = []
    for name, f in PARTS.items():
        if only and name not in only: continue
        m = f(); publish(name, m, PALETTE); mid, size = (m.v.min(0) + m.v.max(0)) / 2, np.ptp(m.v, axis=0)
        lines.append(f'\t{name} = {{ V({mid[0]:.2f}, {mid[2]:.2f}, {-mid[1]:.2f}), V({size[0]:.2f}, {size[2]:.2f}, {size[1]:.2f}) }},')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True); print('\n'.join(lines)); print(sum(len(o.data.polygons) for o in bpy.data.objects), 'triangles')
