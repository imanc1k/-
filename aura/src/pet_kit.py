"""Modelling kit of the pets: soft shapes that melt into each other (signed distances), painted per pixel. Used by pet_shapes.py and pet_meshes.py.
Up is z, forward is -y, +x is the pet's LEFT in the game (the importer of Studio mirrors nothing, it turns). One unit = one stud."""
import math
import numpy as np

def rgb(h):
    h = h.lstrip('#'); return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])
def step(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)
def turn(rx=0, ry=0, rz=0):
    x, y, z = map(math.radians, (rx, ry, rz)); cx, sx, cy, sy, cz, sz = math.cos(x), math.sin(x), math.cos(y), math.sin(y), math.cos(z), math.sin(z)
    return np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]]) @ np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]]) @ np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]])
length = lambda v: np.sqrt((v * v).sum(-1))

# Shapes: functions point -> (distance, 0..1 along the shape for a gradient) ------------------------------------------------
def ell(at, r, rot=(0, 0, 0)):
    at, r, M = np.array(at, float), np.array(r, float), turn(*rot)
    def f(p):
        q = (p - at) @ M; k0 = length(q / r); k1 = length(q / (r * r))
        return k0 * (k0 - 1) / np.maximum(k1, 1e-6), np.clip(q[:, 2] / r[2] * .5 + .5, 0, 1)
    return f, at, r.max()
def box(at, half, soft, rot=(0, 0, 0)):
    at, half, M = np.array(at, float), np.array(half, float), turn(*rot)
    def f(p):
        q = (p - at) @ M; d = np.abs(q) - half + soft
        return length(np.maximum(d, 0)) + np.minimum(d.max(-1), 0) - soft, np.clip(q[:, 2] / half[2] * .5 + .5, 0, 1)
    return f, at, length(half)
def tube(points, radii, flat=1.0, up=(0, 0, 1)):
    """A bent tube, thick as the radii say; flat < 1 squeezes it across `up`."""
    P = np.array(points, float); R = np.interp(np.linspace(0, 1, len(P)), np.linspace(0, 1, len(radii)), radii)
    if len(P) > 2: # rounder bends
        t = np.linspace(0, len(P) - 1, (len(P) - 1) * 9 + 1); out = []
        for s in t:
            i = min(int(s), len(P) - 2); u = s - i; a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
            out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
        R = np.interp(t, np.arange(len(P)), R); P = np.array(out)
    n = np.array(up, float); n /= np.linalg.norm(n)
    def f(p):
        best = np.full(len(p), 1e9); along = np.zeros(len(p)); m = len(P) - 1
        for i in range(m):
            a, b = P[i], P[i + 1]; ba = b - a; pa = p - a; h = np.clip(pa @ ba / max(ba @ ba, 1e-9), 0, 1)
            q = pa - h[:, None] * ba; q = q + (q @ n)[:, None] * n * (1 / flat - 1)
            d = (length(q) - (R[i] + (R[i + 1] - R[i]) * h)); hit = d < best; best = np.where(hit, d, best); along = np.where(hit, (i + h) / m, along)
        return best * (flat if flat < 1 else 1), along
    c = (P.max(0) + P.min(0)) / 2; return f, c, np.linalg.norm(P.max(0) - P.min(0)) / 2 + R.max()
def cone(a, b, ra, rb=.02): return tube([a, b], [ra, rb])
def plate(points, thick, at=(0, 0, 0), rot=(0, 0, 0), soft=.03, bulge=0):
    """A flat piece cut out along a line (x, z), standing in the plane y = 0 before it is turned."""
    V, at, M = np.array(points, float), np.array(at, float), turn(*rot); lo, hi = V[:, 1].min(), V[:, 1].max()
    def f(p):
        q = (p - at) @ M; w = q[:, [0, 2]]; d = ((w - V[0]) ** 2).sum(-1); s = np.ones(len(p))
        for i in range(len(V)):
            a, b = V[i], V[i - 1]; e = b - a; v = w - a; k = v - e * np.clip(v @ e / (e @ e), 0, 1)[:, None]; d = np.minimum(d, (k * k).sum(-1))
            c = np.stack([w[:, 1] >= a[1], w[:, 1] < b[1], e[0] * v[:, 1] > e[1] * v[:, 0]]); s = np.where(c.all(0) | (~c).all(0), -s, s)
        d = s * np.sqrt(d) + soft; h = np.abs(q[:, 1]) - thick / 2 + soft - (np.clip(-d * bulge, 0, thick) if bulge else 0)
        return np.minimum(np.maximum(d, h), 0) + np.hypot(np.maximum(d, 0), np.maximum(h, 0)) - soft, np.clip((q[:, 2] - lo) / (hi - lo), 0, 1)
    return f, at + M @ np.array([V[:, 0].mean(), 0, V[:, 1].mean()]), np.linalg.norm(V.max(0) - V.min(0)) / 2 + .1
def mirror(shape):
    f, c, r = shape; k = np.array([-1, 1, 1]); return (lambda p: f(p * k)), c * k, r

class Piece:
    """What moves as one: `pivot` is the joint. add() melts one more shape in (k = how softly), paint() colours over everything."""
    def __init__(s, name, pivot=(0, 0, 0), faces=1200, fine=1.0): s.name, s.pivot, s.faces, s.fine, s.items, s.paints, s.under = name, pivot, faces, fine, [], [], {}
    def add(s, shape, col, col2=None, k=.06, glow=0, cut=False): s.items.append((shape, rgb(col), rgb(col2 or col), k, glow, cut)); return s
    def both(s, shape, *a, **b): s.add(shape, *a, **b); return s.add(mirror(shape), *a, **b)
    def paint(s, f): s.paints.append(f); s.under[f] = sum(not i[5] for i in s.items); return s # covers what is there already, not what is added later
    def dist(s, p):
        out = np.full(len(p), 1e3)
        for (f, _, _), _, _, k, _, cut in s.items:
            d = f(p)[0]
            if cut: out = np.maximum(out, -d); continue
            h = np.maximum(k - np.abs(out - d), 0) / k; out = np.minimum(out, d) - h * h * k * .25
        return out
    def colour(s, p, n):
        near, col, glow = [], [], []
        for (f, _, _), a, b, _, g, cut in s.items:
            if cut: continue
            d, t = f(p); near.append(d); col.append(a + (b - a) * t[:, None]); glow.append(g)
        near = np.array(near); w = np.exp(-(near - near.min(0)) / .006); w /= w.sum(0)
        c, g = (np.array(col) * w[..., None]).sum(0), (np.array(glow)[:, None] * w).sum(0)
        for f in s.paints:
            k = w[:s.under[f]].sum(0); c2, g2 = f(p, n, c, g); c, g = c + (c2 - c) * k[:, None], g + (g2 - g) * k
        return c, g
    def bounds(s):
        lo = np.min([c - r for (_, c, r), *_ , cut in s.items if not cut], 0) - .05; hi = np.max([c + r for (_, c, r), *_, cut in s.items if not cut], 0) + .05; return lo, hi

# Paint ------------------------------------------------------------------------------------------------------------------------
def over(c, g, col, a, glow=0):
    a = np.clip(a, 0, 1); return c + (col - c) * a[:, None], g + (glow - g) * a
AA = .007 # softness of a painted edge
def inside(d): return step(AA, -AA, d)
def oval(x, z, w, h, e=2.2): return ((np.abs(x / w) ** e + np.abs(z / h) ** e) ** (1 / e) - 1) * min(w, h)
def line(x, z, a, b, r):
    a, b = np.array(a), np.array(b); e = b - a; h = np.clip(((x - a[0]) * e[0] + (z - a[1]) * e[1]) / (e @ e), 0, 1)
    return np.hypot(x - a[0] - e[0] * h, z - a[1] - e[1] * h) - r
def spot(x, y, z, r, col, front=None, glow=0, a=1.0):
    """A round patch in space; everything of the surface inside gets the colour."""
    r = np.array(r if hasattr(r, '__len__') else (r, r, r), float); q = rgb(col)
    def f(p, n, c, g): d = (length((p - (x, y, z)) / r) - 1) * r.min(); return over(c, g, q, inside(d) * a, glow)
    return f
def eyes(x, z, w, h, iris, iris2, lash=True, y=0, brow=None, mood=0, rim='#1d1226'):
    """Big anime eyes, painted on what looks forward. iris: upper colour, iris2: the light below. mood > 0 looks cross."""
    dark, top, low, white = rgb(rim), rgb(iris), rgb(iris2), np.ones(3)
    def f(p, n, c, g):
        front = (n[:, 1] < -.12) & (p[:, 1] < y)
        for s in (-1, 1):
            u, v = (p[:, 0] * s - x), p[:, 2] - z; m = front * (p[:, 0] * s > 0)
            slant = mood * u; lid = v + slant * .5 - h * (.98 - .35 * abs(mood)) # a cross look: the lid cuts the top off
            ball = oval(u, v, w, h)
            c, g = over(c, g, dark, inside(np.maximum(ball - .012, lid)) * m, .15)
            k = np.clip((v + h) / (2 * h), 0, 1)[:, None]; inner = np.maximum(oval(u + .006, v + h * .1, w * .83, h * .84), lid + .035)
            c, g = over(c, g, top + (low - top) * (1 - k) ** 1.25, inside(inner) * m, .35)
            c, g = over(c, g, dark, inside(oval(u + .01, v - h * .02, w * .42, h * .46)) * m, .15)
            c, g = over(c, g, low * .35 + white * .65, inside(np.maximum(oval(u, v + h * .56, w * .5, h * .2), inner + .015)) * m * .75, .6)
            U = u * s # the light comes from one side for both eyes
            c, g = over(c, g, white, inside(oval(U + w * .3, v - h * .4, w * .36, h * .29)) * m, 1)
            c, g = over(c, g, white, inside(oval(U - w * .36, v + h * .3, w * .15, w * .15)) * m, 1)
            if lash: c, g = over(c, g, dark, inside(np.minimum(line(u, v, (w * .72, h * .62), (w * 1.32, h * .98), .017), line(u, v, (w * .9, h * .34), (w * 1.42, h * .56), .014))) * m, .1)
            if brow: c, g = over(c, g, rgb(brow), inside(line(u, v, (-w * .65, h * (1.38 - mood * .5)), (w * .6, h * (1.42 + mood * .42)), .032)) * m)
        return c, g
    f.eyes = (x, z, w, h, y); return f
def cheeks(x, z, col='#ff8f9f', w=.12, h=.07, y=0, a=.75):
    q = rgb(col)
    def f(p, n, c, g): return over(c, g, q, step(.02, -.035, oval(np.abs(p[:, 0]) - x, p[:, 2] - z, w, h)) * (n[:, 1] < 0) * (p[:, 1] < y) * a)
    return f
def smile(z, r=.06, col='#3a1f2c', thick=.014, cat=True, y=0, tongue=None):
    """A cat's mouth of two bows, or one bow."""
    q = rgb(col)
    def f(p, n, c, g):
        x, v, m = np.abs(p[:, 0]) if cat else p[:, 0], p[:, 2] - z, (n[:, 1] < 0) * (p[:, 1] < y); o = r if cat else 0
        if tongue: c, g = over(c, g, rgb(tongue), inside(np.maximum(oval(p[:, 0], v + r * .75, r * .75, r * .95), v + r * .55 )) * m)
        a = np.arctan2(v, x - o); d = np.where(v < 0, np.abs(np.hypot(x - o, v) - r), np.minimum(np.hypot(x - o - r, v), np.hypot(x - o + r, v))) - thick
        return over(c, g, q, inside(d) * m)
    return f
def mark(shape2d, col, glow=0, y=0, side=-1):
    """Any figure given as a distance in (x, z), painted on the front (side = -1) or on the back."""
    q = rgb(col)
    return lambda p, n, c, g: over(c, g, q, inside(shape2d(p[:, 0], p[:, 2])) * (n[:, 1] * side > .05) * (p[:, 1] * -side < y if side < 0 else p[:, 1] > y), glow)
