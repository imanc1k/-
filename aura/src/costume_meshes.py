"""The costumes of the heroes: pieces that are welded to the limbs and go with what the aura already wears. python (with bpy) costume_meshes.py OUT.glb PALETTE.png
Up is z, forward is y, right is x. Every piece is made round a limb of a plain body: chest 2 x 1 x 1.7 high, waist 2 x 1 x 0.4, thigh, shin and arm 1 x 1 x 1.2,
foot 1 x 1 x 0.3, head 1. The game stretches them to the limbs a player really has. Pieces for one side look to +x and are the same in front and behind,
so the left one is the right one turned round."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]
L, PI = np.linspace, math.pi
rad = math.radians


def outline(a, rx, ry, n=6.):  # how far a rounded box reaches in the direction a (0: ahead, 90 degrees: right)
    return (np.abs(np.sin(a) / rx) ** n + np.abs(np.cos(a) / ry) ** n) ** (-1 / n)
class Form:
    """A surface round a limb: size(z) gives half its width and depth, swell(a, z) is added on top."""
    def __init__(s, size, swell=None, n=10.): s.size, s.swell, s.n = size, swell, n
    def at(s, a, z, off=0.):
        a, z = np.broadcast_arrays(np.asarray(a, float), np.asarray(z, float)); rx, ry = s.size(z)
        r = outline(a, rx + off, ry + off, s.n) + (s.swell(a, z) if s.swell else 0)
        return np.stack([np.sin(a) * r, np.cos(a) * r, z], -1)
    def even(s, a0, a1, n, z, off=0.):  # n + 1 angles with the same way between them
        a = L(a0, a1, 400); p = s.at(a, z, off); way = np.r_[0, np.cumsum(np.linalg.norm(np.diff(p, axis=0), axis=1))]; return np.interp(L(0, way[-1], n + 1), way, a)
def val(f, *x): return f(*x) if callable(f) else f
def wrap(form, a0, a1, low, high, thick, tone, row, off=0., nu=28, nv=5):
    """A shell with a thickness from the angle a0 to a1 and from low(a) to high(a). tone(a, k): k 0 at the lower edge, 1 at the upper one."""
    ring = abs(a1 - a0 - 2 * PI) < 1e-6; a = form.even(a0, a1, nu, 0, off); v, f, t = [], [], []; w = nv + 1
    for side in (0, 1):
        for x in a:
            z = L(val(low, x), val(high, x), w); v.append(form.at(x, z, off + (thick if side == 0 else 0))); t.append(np.broadcast_to(val(tone, x, L(0, 1, w)), (w,)) * (1 if side == 0 else .6))
    m = m0 = (nu + 1) * w; quad = lambda p, q, r, s: f.extend([(p, q, r), (p, r, s)])
    for i in range(nu):
        for j in range(nv): p = i * w + j; quad(p, p + 1, p + w + 1, p + w); p += m; quad(p, p + w, p + w + 1, p + 1)
        p, q = i * w, (i + 1) * w; quad(p, q, q + m, p + m); p += nv; q += nv; quad(p, p + m, q + m, q)
    if not ring:
        for i, flip in ((0, False), (nu, True)):
            for j in range(nv): p = i * w + j; quad(*((p, p + m, p + m + 1, p + 1) if not flip else (p, p + 1, p + m + 1, p + m)))
    if ring: f = [q for q in f if not all(k >= m0 for k in q)]  # nobody sees the inside of a sleeve
    out = Mesh(np.concatenate(v), f, np.concatenate(t), row)
    x, y, z = out.v[out.f].transpose(1, 0, 2)[:, :nv * 2]  # the first ones lie outside: they must look away from the limb
    if (np.cross(y - x, z - x) * (x * (1, 1, 0))).sum() < 0: out.f = out.f[:, ::-1]
    return out
def cord(points, thick=.03, tone=.62, row='gold', sides=4, squash=None):
    p = np.asarray(points, float); r = np.broadcast_to(thick, len(p)).astype(float); return sweep(p, r, sides, tone, row, squash=squash)
def trim(form, a0, a1, z, off, thick=.03, n=26, **more): n = max(int(n * .7), 8); a = form.even(a0, a1, n, 0, off); return cord([form.at(x, val(z, x), off) for x in a], thick, **more)
def gem(at, size, row='ember', tone=.75, way=(0, 1, 0)):  # a cut stone: point, belt, flat back
    sx, sz, d = size; k = [(math.cos(a) * sx, math.sin(a) * sz) for a in L(0, 2 * PI, 9)[:-1]]
    v = [(x, 0, z) for x, z in k] + [(x * .55, d, z * .55) for x, z in k] + [(0, d * 1.1, 0)]; f = []; t = []
    for i in range(8): j = (i + 1) % 8; f += [(i, 8 + i, 8 + j), (i, 8 + j, j), (8 + i, 16, 8 + j)]
    m = Mesh(v, f, [tone - .2] * 8 + [tone] * 8 + [min(tone + .2, .98)], row); a, b, c = m.v[m.f[0]]
    if np.cross(b - a, c - a) @ (a * (1, 0, 1) + (0, .1, 0)) < 0: m.f = m.f[:, ::-1]
    y = np.array(way, float) / np.linalg.norm(way); x = np.cross(y, (0, 0, 1)); x /= np.linalg.norm(x); z = np.cross(x, y)
    return m.split(.06, 3).move(np.column_stack([x, y, z]), at)
def spike(points, thick, sides=6, tone=(.35, .9), row='gold', squash=None, flat=False): n = len(points); t = L(0, 1, n); r = thick * (1 - t) ** .7; r[-1] = 0; return sweep(points, r, sides, L(*tone, n), row, squash=squash, flat=flat)
def bent(p, q, r, n=8): t = L(0, 1, n)[:, None]; p, q, r = (np.array(k, float) for k in (p, q, r)); return p * (1 - t) ** 2 + 2 * q * t * (1 - t) + r * t * t
def scales(form, a0, a1, z0, z1, rows, wide, off, row, tone=.4, edge=None, seed=1):
    """Rows of pointed scales that hang over each other like tiles."""
    r = np.random.default_rng(seed); step = (z1 - z0) / rows; m = []
    for i in range(rows):
        z = z0 + step * (i + .5); p = form.at(L(a0, a1, 300), z, off); way = np.linalg.norm(np.diff(p, axis=0), axis=1).sum(); n = max(int(round(way / wide)), 1); a = form.even(a0, a1, n * 2, z, off); centers = a[1::2] if i % 2 else a[0::2]
        for x in centers:
            if x < a0 - 1e-6 or x > a1 + 1e-6: continue
            c = form.at(x, z, off); s = form.at(x + .01, z, off) - form.at(x - .01, z, off); s /= np.linalg.norm(s); out = np.cross((0, 0, 1), s); out = out if out @ (c * (1, 1, 0)) > 0 else -out
            h, w = step * .95, wide * .52; k = r.uniform(-.05, .05)
            q = [(-w, h * .62, 0), (w, h * .62, 0), (w, -h * .18, .035), (0, -h * .72, .07), (-w, -h * .18, .035), (0, -h * .05, .075)]
            v = [c + s * u + np.array((0, 0, 1.)) * b + out * o for u, b, o in q]; t = [tone * .45 + k, tone * .45 + k, tone + .12 + k, tone + .34 + k, tone + .02 + k, tone + .06 + k]
            f = [(0, 1, 5), (1, 2, 5), (2, 3, 5), (3, 4, 5), (4, 0, 5)]; g = Mesh(v, f, t, row); a_, b_, c_ = g.v[g.f[0]]
            if np.cross(b_ - a_, c_ - a_) @ out < 0: g.f = g.f[:, ::-1]
            m.append(g.split(0))
            if edge:  # a thin rim of metal along the point
                e = [np.asarray(v[j]) + out * .004 for j in (2, 3, 4)]; i2 = [x * .8 + (c + out * .06) * .2 + out * .004 for x in e]; rim = Mesh(e + i2, [(0, 1, 4), (0, 4, 3), (1, 2, 5), (1, 5, 4)], .66, edge); a_, b_, c_ = rim.v[rim.f[0]]
                if np.cross(b_ - a_, c_ - a_) @ out < 0: rim.f = rim.f[:, ::-1]
                m.append(rim)
    return total(m)
def fur(line, long, thick, seed, row='porcelain', tone=(.66, .99), count=90, spread=.7, down=.25):  # tufts that stand out of a roll along `line` (points, ways out)
    r = np.random.default_rng(seed); p, o = (np.asarray(k, float) for k in line); n = len(p); m = [sweep(p, np.full(n, thick), 7, .72, row)]
    for _ in range(count):
        x = r.uniform(0, n - 1.001); i = int(x); k = x - i; at = p[i] * (1 - k) + p[i + 1] * k; out = o[i] * (1 - k) + o[i + 1] * k; way = out + r.normal(0, spread, 3) * (1, 1, 1) - (0, 0, down); way /= np.linalg.norm(way)
        if way @ out < -.1: way = -way
        h = long * r.uniform(.6, 1.15); a = at + way * thick * .35; m.append(sweep([a, a + way * h * .55 + (0, 0, -.12 * h), a + way * h + (0, 0, -.42 * h)], (thick * .62, thick * .42, 0), 4, (tone[0] - .12, L(*tone, 2).mean(), tone[1]), row, twist=r.uniform(0, 1)))
    return total(m)
def cloth(seed, base=.4, deep=.14, folds=7.):  # light and dark folds that run down
    return lambda a, k: np.clip(base + deep * np.sin(folds * a + seed) * (1.1 - k * .6) + .08 * np.sin(folds * 2.3 * a + seed * 2) - .1 * (1 - k), .03, .97)

CHEST = lambda z: (1.05 - .015 * smooth(.2, -.6, z), .6 - .02 * smooth(.2, -.6, z))  # corners included: many bodies are plain blocks
FULL = (-PI, PI)
def neck(a, deep=.3): return .84 - deep * np.exp(-(a / .42) ** 2) - .06 * np.exp(-((np.abs(a) - PI) / .8) ** 2)


# ---------------------------------------------------------------- the dragon warrior
def fire_plate():
    body = Form(CHEST); m = [wrap(body, *FULL, -.87, lambda a: neck(a) - .02, .03, lambda a, k: .2 + .1 * k, 'iron', nu=40, nv=6)]
    m.append(scales(body, *FULL, -.86, .22, 5, .235, .045, 'lacquer', .36, 'gold'))
    pec = Form(CHEST, lambda a, z: .085 * np.exp(-((np.abs(a) - .62) / .5) ** 2 - ((z - .3) / .3) ** 2))
    for s in (-1, 1):  # breast: two plates that overlap like wings, blades of the shoulder behind
        lo = lambda a, s=s: .02 + .2 * smooth(.3, 1.4, np.abs(a)) - .05 * np.sin(np.abs(a) * 3); hi = lambda a: np.minimum(neck(a) - .05, .76)
        a = sorted((s * .07, s * 1.5)); m.append(wrap(pec, *a, lo, hi, .05, lambda a, k: .4 + .22 * k + .07 * np.sin(a * 5), 'lacquer', off=.05, nu=16, nv=6))
        m.append(trim(pec, *a, lo, .115, .03, 18)); m.append(trim(pec, *a, hi, .1, .024, 18)); m.append(cord([pec.at(s * .07, z, .11) for z in L(lo(.07), hi(.07), 7)], .026))
        for k in range(3):  # a flame in gold on each side
            q = [pec.at(s * (.36 + .22 * k + .3 * t + .1 * math.sin(t * 5)), .16 + .06 * k + (.4 - .07 * k) * t, .108) for t in L(0, 1, 8)]; m.append(cord(q, np.r_[L(.012, .026, 4), L(.022, .004, 4)], .72, sides=4))
        b = sorted((PI - s * .1, PI - s * 1.45)); lo2 = lambda a: .1 + .16 * smooth(.2, 1.4, np.abs(a - PI)); hi2 = lambda a: np.full_like(np.asarray(a, float), .74); back = Form(CHEST); m.append(wrap(back, *b, lo2, hi2, .04, lambda a, k: .38 + .16 * k, 'lacquer', off=.05, nu=12, nv=4)); m.append(trim(back, *b, lo2, .1, .026, 14))
    collar = Form(lambda z: (.66 + .22 * (z - .7), .6 + .3 * (z - .7)), n=2.6); top = lambda a: 1.2 - .36 * smooth(2.1, 1.0, np.abs(a - PI) * 0 + np.abs(((a + PI) % (2 * PI)) - PI)) + .05 * np.cos(4 * a)
    span = (rad(62), rad(298)); m.append(wrap(collar, *span, .66, top, .05, lambda a, k: .22 + .3 * k, 'lacquer', nu=26, nv=4)); m.append(trim(collar, *span, top, .025, .034, 26))
    for s in (-1, 1): e = rad(62) * s; m.append(cord([collar.at(e, z, .025) for z in L(.68, float(top(e)), 5)], .032))
    # the seal on the breast: a ring of flames round an ember
    c = np.array([0, .7, .22]); m.append(cord([c + (.155 * math.sin(t), 0, .155 * math.cos(t)) for t in L(0, 2 * PI, 17)], .03, .66)); m.append(gem(c, (.12, .12, .09), 'ember', .72))
    for i in range(8): t = 2 * PI * i / 8; o = np.array([math.sin(t), 0, math.cos(t)]); w = np.array([o[2], 0, -o[0]]); m.append(spike([c + o * .15, c + o * .22 + w * .04, c + o * (.34 if i % 2 == 0 else .27) + w * .02], .04, 4, (.55, .95), squash=[(1, .6)] * 3))
    return total(m)


def fire_belt():
    waist = Form(lambda z: (1.07, .62)); m = [wrap(waist, *FULL, -.24, .34, .05, lambda a, k: .24 + .1 * np.sin(k * 9), 'iron', nu=32, nv=6)]
    for z, t in ((.33, .034), (-.22, .034)): m.append(trim(waist, *FULL, z, .06, t, 32))
    for off, base in ((.03, .06), (-.03, -.04)): m.append(trim(waist, *FULL, lambda a, b=base: .05 + b + .05 * np.sin(a * 9 + b * 60), .085, .042, 60, tone=.5, row='lacquer'))
    # the buckle: the face of a dragon
    c = np.array([0, .72, .05]); m.append(sphere(7, 12, 1., .5, 'gold').move(np.diag([.3, .1, .26]), c)); m.append(sphere(6, 10, 1., .66, 'gold').move(np.diag([.15, .15, .1]), c + (0, .05, -.1)))
    for s in (-1, 1):
        m.append(gem(c + (s * .12, .09, .05), (.06, .035, .04), 'ember', .85, (s * .25, 1, 0))); m.append(spike(bent(c + (s * .1, .05, .16), c + (s * .34, .1, .22), c + (s * .36, .06, .46), 7), .055)); m.append(spike(bent(c + (s * .24, 0, .0), c + (s * .44, .04, .0), c + (s * .52, .02, .16), 6), .05)); m.append(spike(bent(c + (s * .2, .02, -.12), c + (s * .4, .04, -.16), c + (s * .46, .02, -.02), 6), .042))
        m.append(spike([c + (s * .07, .16, -.13), c + (s * .075, .18, -.2), c + (s * .06, .17, -.27)], .025, 4, (.8, 1.), 'bone')); m.append(cord([c + (s * .03, .1, .1), c + (s * .12, .1, .115), c + (s * .22, .06, .15)], (.02, .03, .008), .75))
    # the cloth in front, narrow enough for the legs
    t = L(0, 1, 9); z = lambda k: -.2 - 1.02 * k
    def strip(w, y, tone, row, tip):
        v, f, q = [], [], []
        for i, k in enumerate(t):
            for j, x in enumerate(L(-1, 1, 7)): v.append((x * w * (1 + .12 * k), y + .05 * k + .025 * math.cos(x * 7 + k * 2), z(k) - tip * (1 - abs(x)) * k)); q.append(np.clip(tone + .1 * math.cos(x * 7 + k * 2) - .12 * k, .03, .97))
        for i in range(8):
            for j in range(6): p = i * 7 + j; f += [(p, p + 1, p + 8), (p, p + 8, p + 7)]
        a = Mesh(v, f, q, row); a.f = a.f[:, ::-1] if np.cross(a.v[1] - a.v[0], a.v[8] - a.v[0])[1] < 0 else a.f; b = Mesh(a.v - (0, .03, 0), a.f[:, ::-1], a.uv[:, 0] * .5, row); return a + b, a.v.reshape(9, 7, 3)
    s1, p1 = strip(.36, .7, .5, 'lacquer', .24); m.append(s1); edge = np.concatenate([p1[:, 0], p1[-1, 1:], p1[::-1, 6][1:]]); m.append(cord(edge + (0, .006, 0), .024, sides=4))
    for s in (-1, 1): m.append(cord([(s * (.05 + .13 * math.sin(k * 5.2)), .735 + .05 * k, -.3 - .8 * k) for k in L(0, 1, 13)], np.r_[L(.01, .026, 7), L(.024, .004, 6)], .7, sides=4))
    return total(m)


LEG = lambda z: (.545, .545)
def fire_thigh():  # trousers, and three plates that hang over the outside
    leg = Form(LEG); m = [wrap(leg, *FULL, -.6, .5, .03, cloth(1, .3, .1), 'iron', nu=24, nv=3)]
    for i in range(3):
        f = Form(lambda z, i=i: (.6 + .05 * i - .16 * (z - .3), .57 + .03 * i - .1 * (z - .3))); hi = .56 - .3 * i; lo = lambda a, h=hi: h - .34 - .1 * np.cos((a - PI / 2) * 1.6); a = (rad(12 + 3 * i), rad(168 - 3 * i))
        m.append(wrap(f, *a, lo, hi, .045, lambda a, k, i=i: .32 + .05 * i + .2 * (1 - k), 'lacquer', nu=12, nv=3)); m.append(trim(f, *a, lo, .03, .026, 14)); 
        for x in (60, 90, 120): m.append(sphere(4, 6, .035, .75, 'gold').move(by=f.at(rad(x), hi - .1, .05)))
    return total(m)


SHIN = lambda z: (.55, .56)
def fire_shin():  # greave with a knee guard; looks ahead, the same on both legs
    f = Form(SHIN); m = [wrap(f, *FULL, -.62, .42, .03, cloth(2, .27, .05), 'iron', nu=24, nv=3)]
    g = Form(SHIN, lambda a, z: .07 * np.exp(-(a / .25) ** 2)); lo, hi = lambda a: -.6 + .05 * np.abs(a), lambda a: .38 - .1 * np.abs(a); a = (rad(-58), rad(58))
    m.append(wrap(g, *a, lo, hi, .045, lambda a, k: .36 + .2 * k + .16 * np.exp(-(a / .14) ** 2), 'lacquer', off=.03, nu=18, nv=4)); m.append(trim(g, *a, lo, .07, .028, 18)); m.append(trim(g, *a, hi, .07, .028, 18))
    for z in (-.3, -.02): m.append(trim(f, rad(58), rad(302), z, .04, .035, 18))
    knee = sphere(8, 12, 1., .6, 'gold').move(np.diag([.33, .16, .27]), (0, .6, .42)); knee.uv[:, 0] = np.clip(.35 + .5 * smooth(-.3, .3, knee.v[:, 2] - .42), 0, 1); m.append(knee); m.append(spike(bent((0, .68, .5), (0, .9, .62), (0, .82, .92), 7), .1, 6)); m.append(gem((0, .755, .42), (.09, .09, .06), 'ember', .7))
    for s in (-1, 1): m.append(spike(bent((s * .2, .64, .46), (s * .42, .74, .56), (s * .44, .66, .8), 6), .06, 5))
    return total(m)


def shoe(row, tone, edge, toe):  # sole, upper and a guard over the toes
    f = Form(lambda z: (.555 - .01 * smooth(-.05, .2, z), .57 - .02 * smooth(-.05, .2, z))); m = [wrap(f, *FULL, -.17, .17, .04, lambda a, k: tone + .1 * k, row, nu=24, nv=3), wrap(f, *FULL, -.2, -.1, .075, .12, 'iron', nu=24, nv=1)]
    top = Mesh([(x * .5, .02 + y * .56, .17) for x, y in ((-1, -1), (1, -1), (1, 1), (-1, 1))], [(0, 1, 2), (0, 2, 3)], tone + .1, row); m.append(top)
    a = (rad(-62), rad(62)); m.append(wrap(f, *a, -.1, lambda a: .16 - .06 * np.abs(a), .06, .55, toe, off=.03, nu=12, nv=2)); m.append(trim(f, *a, lambda a: .17 - .06 * np.abs(a), .08, .024, 12, row=edge)); return total(m)


ARM = lambda z: (.545, .545)
def fire_sleeve(): f = Form(ARM); return wrap(f, *FULL, -.58, .5, .025, cloth(3, .3, .09, 6), 'iron', nu=20, nv=3) + trim(f, *FULL, -.52, .03, .03, 20)
def fire_cuff():
    f = Form(lambda z: (.555 + .05 * smooth(-.2, .5, z), .545 + .05 * smooth(-.2, .5, z))); m = [wrap(f, *FULL, -.56, .5, .03, .24, 'iron', nu=24, nv=3), scales(f, rad(20), rad(160), -.46, .46, 4, .24, .04, 'lacquer', .34)]
    for z in (-.53, .47): m.append(trim(f, *FULL, z, .045, .036, 24))
    return total(m)


def fire_shoulder():  # three plates over each other, their ends curl up like flames; the outside is +x, z = 0 is the top of the arm
    m = []
    for i, (r, z0, drop) in enumerate(((.66, .2, .34), (.71, .0, .34), (.75, -.2, .36))):
        f = Form(lambda z, r=r, z0=z0: (r * np.sqrt(np.clip(1 - ((z - z0 + drop) / .9 * .8) ** 2, .15, 1)), (r - .03) * np.sqrt(np.clip(1 - ((z - z0 + drop) / .9 * .8) ** 2, .15, 1))), n=6.)
        a = (rad(-6), rad(186)); lo = lambda a, z=z0, d=drop: z - d - .1 * np.sin(np.clip(a, 0, PI)) ** 2; m.append(wrap(f, *a, lo, z0 + (.24 if i == 0 else .06), .045, lambda a, k, i=i: .6 - .26 * k - .03 * i, 'lacquer', nu=18, nv=5)); m.append(trim(f, *a, lo, .025, .034, 20))
    cap = sphere(6, 20, 1., .5, 'lacquer'); cap.v[:, :2] *= (np.maximum(outline(np.arctan2(cap.v[:, 0], cap.v[:, 1]), 1, 1, 5.), 1) ** 1.)[:, None]; cap = cap.move(np.diag([.64, .62, .24]), (0, 0, .38)); m.append(cap)
    for y, h, w in ((-.36, .5, .085), (0, .82, .12), (.36, .5, .085)): m.append(spike(bent((.42, y, .22), (.86, y * 1.15, .3), (.74 + .1 * h, y * 1.3, .3 + h), 9), w, 6, (.4, .95), squash=[(.75, 1)] * 9))
    m.append(gem((.66, 0, .08), (.1, .12, .08), 'ember', .7, (1, 0, .15))); return total(m)


def fire_head():  # a golden band and the antlers of a dragon; face and hair stay free
    f = Form(lambda z: (.53, .53), n=2.4); band = lambda a: .2 + .1 * np.exp(-(a / .3) ** 2); m = [wrap(f, *FULL, lambda a: band(a) - .05, lambda a: band(a) + .055, .035, .55, 'gold', nu=32, nv=2)]
    m.append(gem(f.at(0, .31, .03), (.075, .1, .06), 'ember', .75))
    for s in (-1, 1):
        m.append(spike(bent(f.at(s * .16, .32, .03), (s * .2, .66, .5), (s * .34, .56, .72), 7), .045, 5))
        p = bent((s * .4, .2, .34), (s * .62, .02, .74), (s * .92, -.62, 1.02), 12); m.append(spike(p, .1, 7, (.25, .95)))
        for k, d in ((4, (.2, .12, .3)), (7, (.26, .06, .26))): q = p[k]; m.append(spike(bent(q, q + np.array((s * d[0] * .7, d[1], d[2] * .4)), q + np.array((s * d[0], d[1], d[2])), 6), .055, 6, (.45, .95)))
        for k in (1, 2, 3): m.append(sphere(4, 8, 1., .8, 'gold').move(np.diag([.115, .115, .05]) * (1 - .06 * k), p[k]))
        m.append(spike(bent((s * .5, -.02, .16), (s * .72, -.1, .14), (s * .86, -.4, .34), 7), .07, 4, (.3, .7), 'lacquer', [(1, .4)] * 7))
    return total(m)


def tail(i, row, line, edge, wide, drop=.86, hem=None, seed=0):
    """One of three pieces of the coat behind the legs, 0 at its upper edge, split in the middle. The next one starts under it."""
    m = []; w0, w1 = wide[i], wide[i + 1]
    for s in (-1, 1):
        nu, nv = 8, 5; v, q = [], []
        for side in (0, 1):
            for j, k in enumerate(L(0, 1, nv + 1)):
                for x in L(0, 1, nu + 1):
                    w = w0 + (w1 - w0) * k; gap = .012 + .05 * (i + k); low = 0.
                    if hem and i == 2: low = hem(x) * k
                    fold = .045 * math.sin(x * 9 + seed + s) * (.4 + .2 * (i + k)); v.append((s * (gap + (w - gap) * x), -.03 * side * -1 + fold - .1 * x ** 3 * -1, -(drop + .1) * k + .05 - low)); q.append(np.clip(line + .13 * math.sin(x * 9 + seed + s) - .05 * (i + k) - (.12 if side else 0), .03, .97))
        n = nu + 1; f = []; h = n * (nv + 1)
        for j in range(nv):
            for x in range(nu): p = j * n + x; f += [(p, p + 1, p + n + 1), (p, p + n + 1, p + n)]; p += h; f += [(p, p + n + 1, p + 1), (p, p + n, p + n + 1)]
        a = Mesh(v, f, q, row); g = np.cross(a.v[1] - a.v[0], a.v[n + 1] - a.v[0])[1]
        if g > 0: a.f = a.f[:, ::-1]  # the first side looks back
        m.append(a); p = a.v[:h].reshape(nv + 1, n, 3); path = np.concatenate([p[:, 0], p[-1, 1:], p[::-1, n - 1][1:]]) if i == 2 else None
        if i == 2: m.append(cord(path, .03, .62, edge, 4))
        else: m += [cord(p[:, 0], .03, .62, edge, 4), cord(p[:, n - 1], .03, .62, edge, 4)]
    return total(m)
FLAMES = lambda x: .34 * abs(math.sin(x * PI * 1.5)) ** .8 + .12 * x
def fire_tail(i):
    m = tail(i, 'lacquer', .4, 'gold', (.92, 1.0, 1.08, 1.12), hem=FLAMES); out = [m]
    if i == 2:  # tongues of gold climb from the hem
        for s in (-1, 1):
            for x, h in ((.24, .46), (.52, .62), (.82, .5)): out.append(cord([(s * (x + .06 * math.sin(t * 6)), -.075, -.78 + h * t) for t in L(0, 1, 9)], np.r_[L(.012, .034, 4), L(.03, .004, 5)], .7, sides=4))
    if i == 0: out.append(trim(Form(lambda z: (1., .1)), rad(100), rad(260), 0., 0., .02, 6))
    return total(out)


# ---------------------------------------------------------------- the lord of frost
def star(at, r, thick, way=(0, 1, 0), row='porcelain', tone=.97):  # a flake of snow
    y = np.array(way, float) / np.linalg.norm(way); x = np.cross(y, (0, 0, 1)); x /= np.linalg.norm(x); z = np.cross(x, y); m = []
    for i in range(6):
        t = PI * i / 3; o = x * math.sin(t) + z * math.cos(t); w = x * math.cos(t) - z * math.sin(t); at = np.asarray(at, float); m.append(sweep([at, at + o * r * .6, at + o * r], (thick, thick * .9, 0), 4, tone, row))
        for s in (-1, 1): m.append(sweep([at + o * r * .5, at + o * r * .76 + w * s * r * .24], (thick * .8, .002), 3, tone, row))
    return total(m)
def shards(at, way, n, long, thick, seed, spread=.35):  # a bush of ice crystals
    r = np.random.default_rng(seed); m = []; way = np.array(way, float)
    for i in range(n): d = way + r.normal(0, spread, 3) * (1 if i else 0); d /= np.linalg.norm(d); h = long * (1 if i == 0 else r.uniform(.4, .75)); k = thick * (1 if i == 0 else .7); m.append(sweep([np.asarray(at) - d * .05, np.asarray(at) + d * h * .7, np.asarray(at) + d * h], (k * .8, k, 0), 5, (.35, .7, .98), 'ice', flat=True).split(.08, seed + i))
    return total(m)


def ice_plate():
    body = Form(CHEST); m = [wrap(body, *FULL, -.87, lambda a: neck(a, .34) - .02, .035, lambda a, k: cloth(4, .25, .05, 8)(a, k) + .05 * k, 'royal', nu=44, nv=6)]
    # the coat is closed on the right, silver along the edge, clasps of ice
    for s in (-1, 1):
        q = [body.at(s * (.62 - .5 * t ** .7), .72 - 1.56 * t, .065) for t in L(0, 1, 14)]; m.append(cord(q, .034, .82, 'porcelain', 5)); q = [body.at(s * (.76 - .5 * t ** .7), .7 - 1.54 * t, .05) for t in L(0, 1, 14)]; m.append(cord(q, .016, .82, 'porcelain', 4))
        for k in range(4): a0 = PI / 2 + s * 0; m.append(cord([body.at(s * (1.05 + .16 * t), .32 - .27 * k - .1 * math.sin(t * PI), .055) for t in L(0, 1, 7)], .017, .82, 'porcelain', 4))
    panel = Form(CHEST); m.append(wrap(panel, rad(-13), rad(13), -.86, lambda a: .5 - .02 * np.cos(a), .03, lambda a, k: .7 + .16 * k, 'porcelain', off=.04, nu=6, nv=4))
    for k in range(3): m.append(gem(body.at(0, .06 - .3 * k, .07), (.09, .075, .07), 'ice', .7)); [m.append(cord([body.at(s * x, .06 - .3 * k + .02 * math.cos(x * 9), .085) for x in L(.08, .36, 6)], (.024, .02, .024, .02, .03, .01), .82, 'porcelain', 4)) for s in (-1, 1)]
    m.append(star(body.at(PI, .16, .06), .44, .034, (0, -1, 0))); m.append(gem(body.at(PI, .16, .07), (.1, .1, .07), 'ice', .75, (0, -1, 0)))
    for s in (-1, 1): m.append(cord([body.at(PI - s * (1.0 - .72 * t), .62 - 1.4 * t, .05) for t in L(0, 1, 10)], .022, .82, 'porcelain', 4))
    # a thick collar of fur over both shoulders; its ends meet on the breast
    t = L(-1, 1, 27); a = PI + t * rad(163); rx, ry = .86, .6; line = np.column_stack([np.sin(a) * rx, np.cos(a) * ry * 1.06, np.full(27, .97) + .06 * np.cos(t * PI * .5) - .5 * smooth(.6, 1, np.abs(t))]); out = np.column_stack([np.sin(a), np.cos(a), np.full(27, .45)])
    m.append(fur((line, out), .4, .2, 3, count=150)); m.append(gem((0, .8, .36), (.13, .16, .12), 'ice', .75))
    return total(m)


def ice_belt():
    waist = Form(lambda z: (1.08, .63)); m = [wrap(waist, *FULL, -.24, .3, .045, lambda a, k: .2 + .08 * k, 'royal', nu=32, nv=3)]
    for z in (.29, -.22): m.append(trim(waist, *FULL, z, .055, .03, 32, row='porcelain', tone=.8))
    for x in (38, 90, 142, 180, 218, 270, 322): p = waist.at(rad(x), .03, .05); m.append(gem(p, (.075, .1, .05), 'ice', .62, (math.sin(rad(x)), math.cos(rad(x)), 0)))
    m.append(wrap(waist, rad(-22), rad(22), -.2, .26, .05, .8, 'porcelain', off=.05, nu=6, nv=2)); m.append(star((0, .76, .03), .22, .026, row='royal', tone=.3)); m.append(gem((0, .75, .03), (.1, .1, .08), 'ice', .78))
    for s in (-1, 1): m.append(cord([(s * (.3 + .55 * t), .7 - .12 * t * t, -.16 - .3 * math.sin(t * PI)) for t in L(0, 1, 11)], .022, .82, 'porcelain', 4))  # chains
    for s, long in ((-1, .8), (1, .62)): m.append(shards((s * .56, .72, -.2), (0, .02, -1), 1, long * .62, .055, 5)); 
    return total(m)


def ice_thigh():  # skirts of the coat with a hem of silver, white trousers under them
    leg = Form(LEG); m = [wrap(leg, *FULL, -.6, .5, .025, cloth(1, .5, .07), 'porcelain', nu=24, nv=3)]
    f = Form(lambda z: (.6 - .14 * (z - .4), .585 - .1 * (z - .4))); a = (rad(-2), rad(182)); lo = lambda a: -.42 - .1 * np.sin(np.clip(a, 0, PI)); m.append(wrap(f, *a, lo, .56, .04, cloth(2, .26, .07, 6), 'royal', nu=18, nv=4)); m.append(trim(f, *a, lo, .03, .034, 20, row='porcelain', tone=.8)); m.append(trim(f, *a, lambda a: lo(a) + .12, .045, .014, 20, row='royal', tone=.74))
    for x in (45, 90, 135): m.append(star(f.at(rad(x), -.16, .05), .13, .018, (math.sin(rad(x)), math.cos(rad(x)), 0)))
    return total(m)


def ice_shin():  # high boots with fur at the top, ice grows on the front
    f = Form(SHIN); m = [wrap(f, *FULL, -.62, .34, .04, lambda a, k: .26 + .12 * k + .05 * np.cos(a * 3), 'royal', nu=24, nv=4)]
    a = L(-PI, PI, 21); p = np.column_stack([np.sin(a) * .57, np.cos(a) * .58, np.full(21, .36)]); m.append(fur((p, np.column_stack([np.sin(a), np.cos(a), np.zeros(21) + .1])), .22, .12, 6, count=50))
    g = Form(SHIN, lambda a, z: .06 * np.exp(-(a / .2) ** 2)); lo, hi = lambda a: -.6 + .1 * np.abs(a), lambda a: .22 - .16 * np.abs(a); b = (rad(-40), rad(40)); m.append(wrap(g, *b, lo, hi, .04, lambda a, k: .62 + .2 * k + .1 * np.exp(-(a / .12) ** 2), 'royal', off=.04, nu=12, nv=3)); m.append(trim(g, *b, lo, .07, .024, 12, row='porcelain', tone=.8))
    m.append(gem(g.at(0, -.04, .08), (.08, .15, .07), 'ice', .72)); return total(m)


def ice_sleeve(): f = Form(ARM); return wrap(f, *FULL, -.58, .5, .025, cloth(3, .26, .06, 6), 'royal', nu=20, nv=3) + trim(f, *FULL, -.5, .03, .026, 20, row='porcelain', tone=.8)
def ice_cuff():
    f = Form(lambda z: (.55 + .06 * smooth(-.4, .5, z), .55 + .06 * smooth(-.4, .5, z))); m = [wrap(f, *FULL, -.56, .42, .035, lambda a, k: .28 + .1 * k, 'royal', nu=24, nv=3)]
    a = L(-PI, PI, 21); p = np.column_stack([np.sin(a) * .6, np.cos(a) * .6, np.full(21, .4)]); m.append(fur((p, np.column_stack([np.sin(a), np.cos(a), np.zeros(21) + .1])), .2, .11, 8, count=44))
    for z in (-.5, -.36): m.append(trim(f, *FULL, z, .05, .026, 24, row='porcelain', tone=.8))
    m.append(star(f.at(PI / 2, -.02, .05), .2, .022, (1, 0, 0))); m.append(gem(f.at(PI / 2, -.02, .05), (.07, .07, .06), 'ice', .75, (1, 0, 0))); return total(m)
SPIRES = lambda x: .2 * x + .06 * math.sin(x * 12)
def ice_tail(i):
    out = [tail(i, 'royal', .27, 'porcelain', (.92, 1.02, 1.12, 1.2), hem=SPIRES, seed=2)]
    if i == 2:
        for s in (-1, 1):  # the hem is frozen
            for n, x in enumerate(L(.12, 1.08, 6)): out.append(shards((s * x, .02, -.9 - .2 * x / 1.2), (s * .1, -.06, -1), 1, .3 + .16 * ((n * 7) % 3) / 2, .07, 20 + n))
            for x, z, r in ((.34, -.62, .17), (.8, -.6, .21), (.58, -.26, .11)): out.append(star((s * x, -.075, z), r, .02, (0, -1, 0)))
    if i == 1:
        for s in (-1, 1): out.append(star((s * .74, -.075, -.5), .1, .014, (0, -1, 0))); out.append(star((s * .36, -.075, -.3), .08, .012, (0, -1, 0)))
    return total(out)


PARTS = {
    'SuitFirePlate': fire_plate, 'SuitFireBelt': fire_belt, 'SuitFireThigh': fire_thigh, 'SuitFireShin': fire_shin, 'SuitFireShoe': lambda: shoe('iron', .24, 'gold', 'lacquer'), 'SuitFireSleeve': fire_sleeve, 'SuitFireCuff': fire_cuff,
    'SuitFireShoulder': fire_shoulder, 'SuitFireHead': fire_head, 'SuitFireTail1': lambda: fire_tail(0), 'SuitFireTail2': lambda: fire_tail(1), 'SuitFireTail3': lambda: fire_tail(2),
    'SuitIcePlate': ice_plate, 'SuitIceBelt': ice_belt, 'SuitIceThigh': ice_thigh, 'SuitIceShin': ice_shin, 'SuitIceShoe': lambda: shoe('royal', .22, 'royal', 'royal'), 'SuitIceSleeve': ice_sleeve, 'SuitIceCuff': ice_cuff,
    'SuitIceTail1': lambda: ice_tail(0), 'SuitIceTail2': lambda: ice_tail(1), 'SuitIceTail3': lambda: ice_tail(2),
}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count, places, sizes = 0., 0, [], []
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 3
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2; size = high - low
        places.append(f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),'); sizes.append(f'{name} {size[0]:.4f} {size[2]:.4f} {size[1]:.4f}')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
    if len(sys.argv) > 3:  # what HeroKit.OFFSET and the test place need
        open(sys.argv[3], 'w').write('\n'.join(places)); open(sys.argv[3] + '.sizes', 'w').write('\n'.join(sizes) + '\n')
