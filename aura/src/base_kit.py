"""Building stones for the bases of the tycoon: bevelled blocks, turned pillars, ribs along a line, horns, teeth, gears, cut gems.
Every edge is broken and painted lighter, the foot of everything is darker: that is what makes it look built and not stacked out of cubes.
Axes as in sculpt.py. Forward (+y) is the side that looks at the arena. Rows of the palette are roles, each element brings its own picture (TONES in base_meshes.py)."""
import math
import numpy as np
import sculpt
from sculpt import Mesh, Clay, sweep, sphere, smooth, turn, total, around, waves

ROLES = ['wall', 'dark', 'metal', 'trim', 'glow', 'bone', 'cloth', 'wood']
for role in ROLES: sculpt.ROWS.setdefault(role, sculpt.ROWS['grey'])
sculpt.ORDER[:] = ROLES + ['grey']


def slab(size, at=(0, 0, 0), row='wall', b=.42, bevel=.12, way=None, taper=1., seed=None):
    """A block with broken edges. `at`: the middle of its foot. taper: how wide it is at the top."""
    w, d, h = np.asarray(size, float) / 2; c = min(bevel, w * .45, d * .45, h * .45); V, F, T = [], [], []
    def corner(sx, sy, sz, axis):
        p = np.array((sx * w, sy * d, sz * h)); q = np.array((sx, sy, sz)) * c; q[axis] = 0; p = p - q
        k = 1 + (taper - 1) * (p[2] / h + 1) / 2; return p * (k, k, 1) + (0, 0, h)
    def face(points, tone):
        i = len(V); V.extend(points); T.extend(tone if np.ndim(tone) else [tone] * len(points)); F.extend([(i, i + j, i + j + 1) for j in range(1, len(points) - 1)])
    S = (-1, 1); shade = (0, 0) if seed is None else np.random.default_rng(seed).uniform(-.07, .07, 2)
    for axis in range(3):
        o = [k for k in range(3) if k != axis]
        for s in S:
            q = []
            for a_, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1)): t = [0, 0, 0]; t[axis], t[o[0]], t[o[1]] = s, a_, b_; q.append(corner(*t, axis))
            low = b - .13 + shade[0]; up = b + .05 + shade[0]
            face(q, [low if p[2] < h else up for p in q] if axis < 2 else (b + .16 if s > 0 else b - .22))
    for axis in range(3):  # edges
        o = [k for k in range(3) if k != axis]
        for s1 in S:
            for s2 in S:
                q = []
                for s0, k in ((-1, 0), (1, 0), (1, 1), (-1, 1)): t = [0, 0, 0]; t[axis], t[o[0]], t[o[1]] = s0, s1, s2; q.append(corner(*t, o[k]))
                face(q, b + (.34 if (axis < 2 and s2 > 0) else .2 if axis == 2 else -.1))
    for sx in S:
        for sy in S:
            for sz in S: face([corner(sx, sy, sz, k) for k in range(3)], b + (.42 if sz > 0 else -.05))
    m = Mesh(V, F, np.array(T), row); a, e, g = m.v[m.f].transpose(1, 0, 2); mid = np.array((0, 0, h)); bad = (np.cross(e - a, g - a) * ((a + e + g) / 3 - mid)).sum(1) < 0
    m.f[bad] = m.f[bad][:, ::-1]; m.flat[:] = True
    return m.move(way, at)


def lathe(profile, n=8, row='wall', b=.4, at=(0, 0, 0), flat=True, start=None, star=0., tones=None):
    """A turned body: profile of (radius, height) from the foot to the top."""
    p = np.array(profile, float); z = p[:, 1]; k = len(p); a = (np.arange(n) + (.5 if start is None else start)) / n * 2 * math.pi; V, F, T = [], [], []
    slope = np.gradient(p[:, 0]); t = b - .12 + .2 * (z - z.min()) / max(np.ptp(z), .01) if tones is None else np.array(tones)
    for i in range(k):
        s = 1 - star * (np.arange(n) % 2); V += list(np.column_stack([np.cos(a) * p[i, 0] * s, np.sin(a) * p[i, 0] * s, np.full(n, z[i])])); T += [t[i]] * n
    for i in range(k - 1):
        for j in range(n): q, r, u, v = i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j; F += [(q, r, u), (q, u, v)]
    for i, s in ((0, -1), (k - 1, 1)):
        if p[i, 0] > .01: V.append((0, 0, z[i])); T.append(t[i] + .12 * s); F += [(i * n + j, i * n + (j + 1) % n, len(V) - 1)[::s] for j in range(n)]
    m = Mesh(V, F, np.array(T), row)
    if flat:
        m = m.split(); f = m.v[m.f]; nrm = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]); L = np.linalg.norm(nrm, axis=1); keep = L > 1e-7; nz = nrm[:, 2] / np.maximum(L, 1e-9)
        m.uv[:, 0] = np.clip(m.uv[:, 0] + np.repeat(np.where((nz > .3) & (nz < .97), .2, 0) - np.where(nz < -.3, .14, 0), 3), .012, .988); m.f = m.f[keep]; m.flat = m.flat[keep]
    return m.move(by=at)


def rib(points, wide, deep, row='trim', b=.5, closed=False, up=(0, 1, 0), bevel=.3):
    """A moulded bar along a line: `wide` in the plane of the line, `deep` along `up`. Both may change along it."""
    p = np.asarray(points, float); n = len(p); up = np.asarray(up, float); w, d = np.broadcast_to(wide, n) / 2, np.broadcast_to(deep, n) / 2
    ahead = (np.roll(p, -1, 0) - np.roll(p, 1, 0)) if closed else np.gradient(p, axis=0); ahead /= np.linalg.norm(ahead, axis=1, keepdims=True); side = np.cross(ahead, up); side /= np.linalg.norm(side, axis=1, keepdims=True)
    k = 1 - bevel; shape = [(1, k), (k, 1), (-k, 1), (-1, k), (-1, -k), (-k, -1), (k, -1), (1, -k)]; tone = [.0, .22, -.03, .22, -.14, .22, -.03, .22]; V, F, T = [], [], []
    def quad(q, t):
        i = len(V); V.extend(q); T.extend([t] * 4); F.extend([(i, i + 1, i + 2), (i, i + 2, i + 3)])
    ring = lambda i: [p[i] + side[i] * s * w[i] + up * u * d[i] for s, u in shape]
    for i in range(n if closed else n - 1):
        a, c = ring(i), ring((i + 1) % n)
        for j in range(8): quad([a[j], a[(j + 1) % 8], c[(j + 1) % 8], c[j]], b + tone[j])
    if not closed:
        for i in (0, n - 1): a = ring(i); quad([a[0], a[1], a[4], a[5]], b); quad([a[1], a[2], a[3], a[4]], b); quad([a[5], a[6], a[7], a[0]], b)
    m = Mesh(V, F, np.array(T), row); m.flat[:] = True; f = m.v[m.f]; nrm = np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]); mid = f.mean(1); near = p[np.argmin(np.linalg.norm(mid[:, None] - p[None], axis=2), 1)]
    bad = (nrm * (mid - near)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; return m


def curve(a, b, c, n=9):  # bent from a over b to c
    t = np.linspace(0, 1, n)[:, None]; a, b, c = (np.asarray(q, float) for q in (a, b, c)); return a * (1 - t) ** 2 + 2 * b * t * (1 - t) + c * t * t


def horn(a, b, c, r, row='bone', sides=7, n=11, rings=.1, tip=.02, tone=(.18, .85)):
    """A horn with growth rings, dark at the root and light at the tip."""
    k = np.linspace(0, 1, n); radii = (r * (1 - k) ** .8 + tip) * (1 + rings * (np.arange(n) % 2)); radii[-1] = 0
    return sweep(curve(a, b, c, n), radii, sides, tone[0] + (tone[1] - tone[0]) * k + .06 * (np.arange(n) % 2), row, flat=True)


def arch(w, foot, top, n=8, y=0.):  # a pointed arch as a line, from the left foot over the tip to the right one
    left = curve((-w, y, foot), (-w, y, foot + (top - foot) * .72), (0, y, top), n); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])


def filled(outline, y0, y1, row='wall', b=.4, hole=None):
    """A flat stone cut along an outline (x, z); with `hole`, a second line of as many points, only the frame between the two."""
    o = np.asarray(outline, float); n = len(o); V, F, T = [], [], []; z0, z1 = o[:, 1].min(), o[:, 1].max(); shade = lambda q: b - .1 + .2 * (q[:, 1] - z0) / max(z1 - z0, .01)
    def strip(a, c, ya, yc, ta, tc, close=True):
        i = len(V); V.extend([(x, ya, z) for x, z in a]); V.extend([(x, yc, z) for x, z in c]); T.extend(np.broadcast_to(ta, n)); T.extend(np.broadcast_to(tc, n))
        for j in range(n if close else n - 1): k = (j + 1) % n; F.extend([(i + j, i + k, i + n + k), (i + j, i + n + k, i + n + j)])
    if hole is None: h = np.repeat(o.mean(0)[None], n, 0)
    else: h = np.asarray(hole, float)
    strip(o, h, y1, y1, shade(o), shade(h)); strip(h, o, y0, y0, shade(h), shade(o)); strip(o, o, y0, y1, b + .15, b + .15)
    if hole is not None: strip(h, h, y1, y0, b - .1, b - .1)
    m = Mesh(V, F, np.array(T), row).split(); f = m.v[m.f]; ok = np.linalg.norm(np.cross(f[:, 1] - f[:, 0], f[:, 2] - f[:, 0]), axis=1) > 1e-7; m.f, m.flat = m.f[ok], m.flat[ok]
    area = (o[:, 0] * np.roll(o[:, 1], -1) - np.roll(o[:, 0], -1) * o[:, 1]).sum()
    if area > 0: m.f = m.f[:, ::-1]
    return m


def gear(R, thick, teeth, row='metal', b=.45, hub=.3):
    a = np.linspace(0, 2 * math.pi, teeth * 4, endpoint=False); r = np.where(np.arange(teeth * 4) % 4 < 2, R, R * .82); o = np.column_stack([np.cos(a) * r, np.sin(a) * r]); h = np.column_stack([np.cos(a), np.sin(a)]) * R * .58
    m = filled(o, -thick / 2, thick / 2, row, b, h)
    for i in range(5): w = i * 2 * math.pi / 5; m = m + rib([(math.cos(w) * R * hub * .6, 0, math.sin(w) * R * hub * .6), (math.cos(w) * R * .62, 0, math.sin(w) * R * .62)], R * .15, thick * .7, row, b - .05)
    n = np.linspace(0, 2 * math.pi, 9)[:-1]; return m + filled(np.column_stack([np.cos(n), np.sin(n)]) * R * hub, -thick * .8, thick * .8, 'trim', .55)


def fang(at, long, r, row='bone', lean=(0, 0)): x, y, z = at; return sweep([(x, y, z), (x + lean[0] * .4, y + lean[1] * .4, z - long * .5), (x + lean[0], y + lean[1], z - long)], (r, r * .72, 0), 5, (.45, .7, .95), row, flat=True)


def gem(rings, seed=1, row='glow', lift=0.):
    """A cut stone: rings (height, radius, turn, corners); the frame of every facet is bright."""
    r = np.random.default_rng(seed); P = [[np.array((math.cos(a) * R, math.sin(a) * R, z)) for a in (np.arange(n) + t) / n * 2 * math.pi] if R > 0 else [np.array((0., 0., z))] for z, R, t, n in rings]; out = []
    for lo, hi in zip(P, P[1:]):
        n = max(len(lo), len(hi))
        for j in range(n):
            q = [lo[j % len(lo)], lo[(j + 1) % len(lo)], hi[(j + 1) % len(hi)], hi[j % len(hi)]]; q = [q[0]] + [b for a, b in zip(q, q[1:]) if not np.allclose(a, b)]; q = q[:-1] if np.allclose(q[0], q[-1]) else q
            q = np.array(q); mid = q.mean(0); nrm = np.cross(q[1] - q[0], q[2] - q[0])
            if nrm @ (mid * (1, 1, .2)) < 0: q, nrm = q[::-1], -nrm
            nrm = nrm / np.linalg.norm(nrm); t = .42 + lift + .2 * max(nrm @ (.45, .4, .8), 0) + r.uniform(-.09, .09); k = len(q); s = q + (mid - q) * .13
            m = Mesh(np.vstack([q, s, mid]), [t_ for i in range(k) for t_ in ((i, (i + 1) % k, k + (i + 1) % k), (i, k + (i + 1) % k, k + i), (k + i, k + (i + 1) % k, 2 * k))], [t + .3] * k + [t + (.1 if v[2] > mid[2] else -.1) for v in s] + [t], row); out.append(m)
    return total(out).split()


def leaves(points, size, seed, row='cloth', b=.5):  # small cards that stand out from a place
    r = np.random.default_rng(seed); V, F, T = [], [], []
    for p in points:
        n = r.normal(size=3); n[2] = abs(n[2]) * .6; n /= np.linalg.norm(n); s = np.cross(n, (0, 0, 1.)); s /= max(np.linalg.norm(s), .01); d = np.cross(n, s); d = d if d[2] < 0 else -d; k = size * r.uniform(.7, 1.3); i = len(V); t = b + r.uniform(-.18, .2)
        V += [np.array(p) - d * k * .5, p + s * k * .42 + n * k * .15, p + d * k * .6 + n * k * .3, p - s * k * .42 + n * k * .15]; T += [t - .08, t, t + .16, t]; F += [(i, i + 1, i + 2), (i, i + 2, i + 3), (i + 2, i + 1, i), (i + 3, i + 2, i)]
    return Mesh(V, F, np.array(T), row)


def dragon_head(count=6500, skin='dark', horns='wall', eyes='glow'):
    """The head of an old dragon out of grey-blue stone, snout forward, the palate at 0: one walks in under its teeth."""
    c = Clay((-17, -13, -4), (17, 25, 20), .46)
    c.ball((0, -3, 8.5), (12.4, 9.4, 8.6), k=1).box((0, 7, 3), (6.6, 9, 2.4), 2.2, k=2.6).ball((0, 14.4, 2.6), (6, 3.8, 2.9), k=2).rod((0, 15, 4.4), (0, 4, 13), 1., 2.2, k=1.8)
    for s in (-1, 1):
        c.rod((s * 1.6, 8, 11.8), (s * 11.6, 3.4, 18), 1.7, 2.4, k=.9).rod((s * 6, 10, 4), (s * 12, 0, 6.4), 1.5, 3., k=1.6).ball((s * 12.2, -3, 4.6), (3.8, 6, 4.2), k=2).rod((s * 7, 18, 1.8), (s * 12.4, -4, 1.6), 1.3, 2.4, k=1.6).ball((s * 2.8, 16.4, 4.4), (1.3, 1.4, .9), k=.8)
        c.ball((s * 3, 17.6, 4.2), (.5, .8, .4), k=.4, cut=True).ball((s * 6.4, 8.2, 11), (4.3, 3.8, 2.7), turn(0, s * -26, 0), k=.6, cut=True)
    c.box((0, 9, -3.4), (6.2, 17, 3.6), 1.6, k=1.2, cut=True)
    def tone(v, hollow): return np.clip(.2 + .4 * hollow + .012 * (v[:, 2] + 2) + .05 * waves(v * .5, 4), .03, .95)
    m = c.mesh(count, skin, tone).split(.035)
    for s in (-1, 1):
        m = m + gem([(-1.6, 0, 0, 6), (-.4, 2.2, 0, 6), (.7, 1.6, .5, 6), (1.3, 0, 0, 6)], 4, eyes, .24).move(turn(0, s * -26, 0) @ turn(-80, 0, 0) @ np.diag((1.7, .95, 1.)), (s * 6.4, 6.6, 11))
        m = m + horn((s * 8, -3, 14.6), (s * 17, -7, 22), (s * 13.5, -15, 40), 3.1, horns, 8, 15) + horn((s * 11, -3, 10.5), (s * 24, -5, 13), (s * 25, -13, 28), 2.3, horns, 7, 13) + horn((s * 12.6, 0, 5), (s * 21, -2, 4.6), (s * 24, -8, 12), 1.5, horns, 6, 10)
        for k in range(8): y = 16.6 - k * 2.6; x = 5 + 4.2 * smooth(17, 4, y); m = m + fang((s * x, y, 1.4), (6.6, 3.2, 5, 3, 3.8, 2.8, 3.2, 2.4)[k], (1.1, .75, .95, .75, .85, .7, .75, .6)[k], horns)
    for k in range(6): y = 13.6 - k * 2.9; z = 5.6 + 2. * k; m = m + horn((0, y, z - .6), (0, y - .6, z + 2), (0, y - 2.6, z + 3 + .35 * k), .75 + .07 * k, horns, 5, 6)
    return m + total([fang((x, 17.6 - abs(x) * .2, 1.4), 3, .7, horns) for x in (-2.4, 0, 2.4)])
