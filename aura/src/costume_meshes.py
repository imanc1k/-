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


# ---------------------------------------------------------------- what the other eight are put together from
def ahead(form, x, z, off=0.): return form.at(np.arctan2(x, .6), z, off)  # a place on the front, x to the right of the middle
def behind(form, x, z, off=0.): return form.at(PI - np.arctan2(x, .6), z, off)
def shirt(row, tone, folds=8, deep=.05, dip=.3, off=.03): return wrap(Form(CHEST), *FULL, -.87, lambda a: neck(a, dip) - .02, off, lambda a, k: cloth(4, tone, deep, folds)(a, k) + .05 * k, row, nu=40, nv=5)
def seams(rows, tone=.7, thick=.022, back=False, off=.05):  # lines over the breast, both sides alike: rows of (x, z)
    f = Form(CHEST); m = []
    for line in rows:
        for s in (-1, 1): m.append(cord([(behind if back else ahead)(f, s * x, z, off) for x, z in line], thick, tone, seams.row))
    return total(m)
def band(row, tone, edge, high=(-.24, .3)):
    f = Form(lambda z: (1.08, .63)); m = [wrap(f, *FULL, *high, .045, lambda a, k: tone + .08 * k, row, nu=32, nv=3)]
    for z in high: m.append(trim(f, *FULL, z, .055, .03, 32, row=edge))
    return total(m)
def breech(row, tone, folds=7): return wrap(Form(LEG), *FULL, -.6, .5, .025, cloth(1, tone, .08, folds), row, nu=24, nv=3)
def flap(row, tone, edge, low, side=(-2, 182), wide=.14, thick=.04, folds=6):  # one skirt over the outside of the thigh; low(a): its hem
    f = Form(lambda z: (.6 - wide * (z - .4), .585 - .7 * wide * (z - .4))); a = (rad(side[0]), rad(side[1])); return wrap(f, *a, low, .56, thick, cloth(2, tone, .07, folds), row, nu=22, nv=4) + trim(f, *a, low, thick * .7, .03, 30, row=edge), f
def boots(row, tone, edge, top=.34, guard=None, high=.2):
    f = Form(SHIN); m = [wrap(f, *FULL, -.62, top, .04, lambda a, k: tone + .12 * k + .04 * np.cos(a * 3), row, nu=24, nv=4), trim(f, *FULL, top, .035, .035, 24, row=edge)]
    if guard:
        g = Form(SHIN, lambda a, z: .07 * np.exp(-(a / .2) ** 2)); lo, hi = lambda a: -.6 + .1 * np.abs(a), lambda a: high - .22 * np.abs(a); b = (rad(-42), rad(42)); m += [wrap(g, *b, lo, hi, .045, lambda a, k: .4 + .2 * k + .14 * np.exp(-(a / .12) ** 2), guard, off=.035, nu=12, nv=3), trim(g, *b, lo, .075, .024, 12, row=edge), trim(g, *b, hi, .075, .024, 12, row=edge)]
    return total(m)
def sleeve(row, tone, edge): f = Form(ARM); return wrap(f, *FULL, -.58, .5, .025, cloth(3, tone, .08, 6), row, nu=20, nv=3) + trim(f, *FULL, -.52, .03, .028, 20, row=edge)
def cuff(row, tone, edge, rings=(-.53, .42)):
    f = Form(lambda z: (.56 + .05 * smooth(-.4, .5, z), .56 + .05 * smooth(-.4, .5, z))); return total([wrap(f, *FULL, -.56, .45, .03, lambda a, k: tone + .1 * k, row, nu=24, nv=3)] + [trim(f, *FULL, z, .045, .032, 24, row=edge) for z in rings])
def wound(form, n, z0, z1, row, tone, off=.02, thick=.05):  # bandages, one turn over the other
    m = []
    for i in range(n): z = z0 + (z1 - z0) * i / (n - 1); m.append(trim(form, *FULL, lambda a, z=z, i=i: z + .035 * np.sin(a + i * 1.9), off, thick, 24, row=row, tone=tone + .1 * (i % 2), squash=None))
    return total(m)
def leaf(root, way, up_, long, wide, row, tone=(.3, .9), bend=.3, thick=.35, n=9):  # a petal, a fin or a feather: flat, broad in the middle, its tip bends to `up_`
    root, way, up_ = (np.array(k, float) for k in (root, way, up_)); t = L(0, 1, n)[:, None]; p = root + way * long * t + up_ * bend * long * t ** 2; r = wide * np.sin(np.clip(t[:, 0] * .94 + .06, 0, 1) * PI) ** .8; r[-1] = 0; r[0] = max(r[0], wide * .25)
    side = np.cross(way, up_); side /= np.linalg.norm(side); v, f, q = [], [], []
    for i in range(n):
        ahead_ = p[min(i + 1, n - 1)] - p[max(i - 1, 0)]; ahead_ /= np.linalg.norm(ahead_); o = np.cross(side, ahead_); c = np.interp(t[i, 0], (0, 1), tone)
        v += [p[i] - side * r[i], p[i] + o * r[i] * thick, p[i] + side * r[i], p[i] - o * r[i] * thick * .4]; q += [c + .08, c - .1, c + .08, c - .2]
    for i in range(n - 1):
        for j in range(4): a, b = i * 4 + j, i * 4 + (j + 1) % 4; f += [(a, b, b + 4), (a, b + 4, a + 4)]
    m = Mesh(v, f, np.clip(q, .02, .98), row); a, b, c = m.v[m.f].transpose(1, 0, 2); mid = p[np.minimum(m.f[:, 0] // 4, n - 1)]
    if (np.cross(b - a, c - a) * (a - mid)).sum() < 0: m.f = m.f[:, ::-1]
    return m
def ball(at, r, row, tone=.8, squash=(1, 1, 1)): m = sphere(6, 9, 1., .5, row); m.uv[:, 0] = np.clip(tone + .18 * m.v[:, 2], .02, .98); return m.move(np.diag(np.array(squash) * r), at)
def bolt(at, x, z, size, row='bolt', tone=.8, thick=.05):  # a zigzag that lies on a surface; x, z: its axes
    at, x, z = (np.asarray(k, float) for k in (at, x, z)); y = np.cross(z, x); k = [(.1, 1), (-.42, -.08), (-.02, 0), (-.2, -1), (.42, .16), (.04, .08), (.42, 1)]; c = [(0, .4), (0, -.3)]
    v = [at + (x * a + z * b) * size for a, b in k] + [at + (x * a + z * b) * size + y * thick for a, b in k] + [at + (x * .02 + z * .04) * size + y * thick * 1.5]; n = 7; f = []
    for i in range(n): j = (i + 1) % n; f += [(i, j, n + j), (i, n + j, n + i), (n + i, n + j, 2 * n)]
    m = Mesh(v, f, [tone - .25] * n + [tone] * n + [tone + .1], row); a, b, d = m.v[m.f[2]]
    if np.cross(b - a, d - a) @ y < 0: m.f = m.f[:, ::-1]
    return m.split(0)
def apron(w, long, row, tone, edge, tip=.2, y=.71, sides=(1,)):  # hangs from the belt before the legs (or behind them with -1)
    m = []; t = L(0, 1, 7)
    for s in sides:
        v, f, q = [], [], []
        for k in t:
            for x in L(-1, 1, 5): v.append((x * w * (1 + .1 * k), s * (y + .04 * k + .02 * math.cos(x * 6 + k * 2)), -.2 - long * k - tip * (1 - abs(x)) * k)); q.append(np.clip(tone + .1 * math.cos(x * 6 + k * 2) - .1 * k, .03, .97))
        for i in range(6):
            for j in range(4): p = i * 5 + j; f += [(p, p + 1, p + 6), (p, p + 6, p + 5)]
        a = Mesh(v, f, q, row); g = np.cross(a.v[1] - a.v[0], a.v[6] - a.v[0])[1] * s
        if g < 0: a.f = a.f[:, ::-1]
        b = Mesh(a.v - (0, s * .03, 0), a.f[:, ::-1], a.uv[:, 0] * .6, row); p = a.v.reshape(7, 5, 3); m += [a, b, cord(np.concatenate([p[:, 0], p[-1, 1:], p[::-1, 4][1:]]), .024, .66, edge)]
    return total(m)


# ---------------------------------------------------------------- atom: the keeper of the core, a white coat over a dark suit, open where the reactor burns
def atom_plate():
    seams.row = 'night'; f = Form(CHEST); m = [shirt('iron', .26, 4, .03)]
    for s in (-1, 1):  # the white coat, open in the middle
        a = sorted((s * rad(47), s * PI)); lo, hi = -.88, lambda a: np.minimum(neck(a, 0), .8); m.append(wrap(f, *a, lo, hi, .04, lambda a, k: cloth(2, .74, .04, 5)(a, k), 'porcelain', off=.035, nu=18, nv=4)); m.append(cord([f.at(s * rad(47), z, .085) for z in L(-.86, .78, 8)], .036, .5, 'night'))
        q = [ahead(f, s * x, z, .1) for x, z in ((.18, .5), (.4, .06), (.62, .2), (.56, .74))]; m.append(cord(q, .03, .62, 'night')); m.append(ball(ahead(f, s * .82, .46, .09), .06, 'magma', .7)); 
    for r, z, t in ((1.0, -.32, .5), (.8, -.52, .62), (.6, -.7, .75)): m.append(cord([ahead(f, x * .42 * r, z - .09 * (1 - abs(x)), .045) for x in L(-1, 1, 7)], .026, t, 'night'))
    ring = lambda s, r, z, y, th, tone, row: cord([(r * math.sin(t), s * y, z + r * math.cos(t)) for t in L(0, 2 * PI, 7)], th, tone, row); m += [ring(1, .47, .2, .66, .05, .6, 'iron'), ring(-1, .62, .17, .69, .055, .5, 'night'), ring(-1, .72, .17, .67, .03, .7, 'iron')]
    c = Form(lambda z: (.66 + .1 * (z - .7), .6 + .18 * (z - .7)), n=3.); span = (rad(48), rad(312)); top = lambda a: 1.12 - .16 * np.abs(np.abs(a - PI) / PI) ** 2; m += [wrap(c, *span, .66, top, .05, lambda a, k: .7 + .1 * k, 'porcelain', nu=20, nv=2), trim(c, *span, top, .025, .03, 24, row='night', tone=.6)]
    return total(m)
def atom_belt():
    m = [band('iron', .25, 'night')]; f = Form(lambda z: (1.08, .63))
    for x in (-60, 60, 180): p = f.at(rad(x), .03, .09); m.append(ball(p, .1, 'magma', .65, (1, 1, 1.3)))
    for x in (-90, 90, -140, 140): p = f.at(rad(x), .03, .05); m.append(Mesh(*box(p, (.12, .12, .13)), .6, 'porcelain'))
    m.append(cord([(.2 * math.sin(t), .74, .03 + .2 * math.cos(t)) for t in L(0, 2 * PI, 7)], .05, .8, 'porcelain')); m.append(gem((0, .72, .03), (.15, .15, .1), 'magma', .7)); return total(m)
def box(at, half):
    v = [np.asarray(at) + np.array((x, y, z)) * half for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)]; f = [(0, 1, 3), (0, 3, 2), (4, 6, 7), (4, 7, 5), (0, 4, 5), (0, 5, 1), (2, 3, 7), (2, 7, 6), (0, 2, 6), (0, 6, 4), (1, 5, 7), (1, 7, 3)]; return v, f
def atom_thigh():
    c, f = flap('porcelain', .72, 'night', lambda a: -.44 + .0 * a, (25, 155)); m = [breech('iron', .24, 4), c]; g = Form(LEG)
    for x in (-60, 0, 180, 240): m.append(cord([g.at(rad(x), z, .035) for z in (.3, .05, -.1, -.5)], .022, .62, 'night'))
    return total(m)
def atom_shin():
    m = [boots('iron', .26, 'night', .36, 'porcelain')]; f = Form(SHIN)
    for x in (100, 180, 260): m.append(cord([f.at(rad(x), z, .045) for z in (.25, .05, -.1, -.5)], .024, .62, 'night'))
    m.append(gem((0, .67, .06), (.09, .12, .06), 'magma', .7)); return total(m)
def atom_shoulder():  # two smooth white shells with light between them
    m = []
    for i, (r, hi, lo) in enumerate(((.64, .46, .12), (.68, .06, -.26))):
        f = Form(lambda z, r=r: (r, r - .02), n=5.); a = (rad(-4), rad(184)); m += [wrap(f, *a, lambda a, l=lo: l - .06 * np.sin(np.clip(a, 0, PI)), hi, .045, lambda a, k: .8 - .12 * k, 'porcelain', nu=16, nv=2), trim(f, *a, lo - .0, .02, .03, 20, row='night', tone=.62)]
    cap = sphere(6, 20, 1., .72, 'porcelain'); cap.v[:, :2] *= np.maximum(outline(np.arctan2(cap.v[:, 0], cap.v[:, 1]), 1, 1, 5.), 1)[:, None]; m.append(cap.move(np.diag([.65, .63, .18]), (0, 0, .42))); m.append(gem((.68, 0, .26), (.12, .12, .09), 'magma', .7, (1, 0, 0))); return total(m)
STRAIGHT = lambda x: .1 * x
def atom_tail(i):
    out = [tail(i, 'porcelain', .7, 'night', (.96, 1.02, 1.1, 1.18), hem=STRAIGHT, seed=1)]
    if i == 2:  # paths of light like on a circuit board
        for s in (-1, 1):
            for x, h in ((.3, .5), (.55, .3), (.82, .58)): out += [cord([(s * x, -.08, -.82), (s * x, -.08, -.82 + h * .5), (s * (x + .1), -.08, -.82 + h * .7), (s * (x + .1), -.08, -.82 + h)], .02, .5, 'night'), ball((s * (x + .1), -.08, -.82 + h), .045, 'magma', .65)]
    return total(out)


# ---------------------------------------------------------------- wind: the wanderer of storms, wound cloth; mantle, cloak and scarf come from the aura
def wind_plate():
    seams.row = 'gold'; f = Form(CHEST); m = [shirt('storm', .3, 6, .05)]
    for s, off in ((1, .035), (-1, .06)):  # two halves of a jacket that cross
        lo = -.87; edge = lambda a, s=s: np.clip(.78 - 1.9 * np.clip(.62 - s * np.arctan2(np.sin(a), np.cos(a)), 0, 9), -.84, .78); a = (rad(-24), PI) if s > 0 else (-PI, rad(24)); m.append(wrap(f, *a, lo, lambda a, e=edge: np.minimum(e(a), neck(a, 0)), .03, lambda a, k: cloth(3, .82, .05, 6)(a, k), 'porcelain', off=off, nu=26, nv=4))
        q = L(s * rad(-22), s * rad(36), 12); m.append(cord([f.at(x, float(edge(x)), off + .035) for x in q], .04, .5, 'wind'))
    m.append(leaf(ahead(f, .5, .42, .08), (.55, .1, .35), (0, 0, .5), .42, .09, 'gold', (.5, .9))); m.append(leaf(ahead(f, .5, .42, .08), (.3, .1, .5), (.2, 0, .4), .34, .08, 'wind', (.4, .9))); m.append(gem(ahead(f, .48, .4, .08), (.07, .07, .06), 'wind', .7)); return total(m)
def wind_belt():
    w = Form(lambda z: (1.08, .63)); m = [band('wind', .22, 'gold')]
    for z in (-.1, .03, .16): m.append(trim(w, *FULL, lambda a, z=z: z + .03 * np.sin(a * 2 + z * 20), .05, .055, 30, row='wind', tone=.34))
    m.append(ball((.5, .74, .03), .13, 'wind', .45, (1, .6, 1)))
    for x, l in ((.42, .75), (.62, .58)): m.append(leaf((x, .73, -.04), (.08, .06, -1), (.3, .1, 0), l, .13, 'wind', (.4, .75), .12))
    for k, x in enumerate((-.62, -.46, -.3)): m += [cord([(x, .72, -.2), (x, .74, -.34)], .014, .7), leaf((x, .74, -.32), (0, .02, -1), (.2, 0, 0), .38 - .04 * k, .07, ('gold', 'porcelain', 'wind')[k], (.5, .95), .1)]
    return total(m)
def wind_thigh():
    c, f = flap('wind', .26, 'gold', lambda a: -.5 - .07 * np.cos(a * 6), (-30, 210), .3); return breech('porcelain', .66) + c
def wind_shin(): f = Form(SHIN); return total([boots('storm', .34, 'gold', .4), wound(f, 7, -.5, .3, 'porcelain', .7, .045), leaf((.56, 0, .3), (.5, -.3, .8), (0, -1, .2), .5, .11, 'wind', (.4, .9)), leaf((-.56, 0, .3), (-.5, -.3, .8), (0, -1, .2), .5, .11, 'wind', (.4, .9))])
def wind_cuff(): f = Form(lambda z: (.56, .56)); return cuff('storm', .34, 'gold') + wound(f, 6, -.4, .3, 'porcelain', .7, .03) + gem((.63, 0, 0), (.1, .14, .06), 'wind', .65, (1, 0, 0))


# ---------------------------------------------------------------- water: the king of the seas, scales of a fish, fins and foam
def water_plate():
    seams.row = 'gold'; f = Form(CHEST); g = Form(CHEST, lambda a, z: .06 * np.exp(-((np.abs(a) - .62) / .5) ** 2 - ((z - .3) / .3) ** 2)); m = [shirt('sea', .24, 6, .04), scales(f, *FULL, -.86, .4, 6, .24, .045, 'water', .4, None)]
    for s in (-1, 1): lo = lambda a: .22 - .16 * np.cos(np.clip(np.abs(a), 0, 1.5) * 2.2); a = sorted((s * .02, s * 1.5)); m += [wrap(g, *a, lo, lambda a: np.minimum(neck(a), .77), .05, lambda a, k: .3 + .2 * k, 'water', off=.05, nu=14, nv=4), trim(g, *a, lo, .11, .034, 18), trim(g, *a, lambda a: np.minimum(neck(a), .77), .1, .028, 18)]
    m.append(ball((0, .76, .28), .15, 'porcelain', .85)); m.append(cord([(.2 * math.sin(t), .73, .28 + .2 * math.cos(t)) for t in L(0, 2 * PI, 13)], .035))
    for i, x in enumerate(L(-1, 1, 9)): a = PI + x * rad(118); p = np.array([math.sin(a) * .74, math.cos(a) * .58, .72]); m.append(leaf(p, (math.sin(a) * .55, math.cos(a) * .55, 1), (math.sin(a), math.cos(a), 0), .62 - .22 * abs(x), .15, 'water', (.35, .92), .25, .2))
    return total(m)
def water_belt():
    m = [band('sea', .22, 'gold'), apron(.34, .85, 'water', .42, 'gold', .2)]; f = Form(lambda z: (1.08, .63))
    for x in (-115, -80, -45, 45, 80, 115, 150, 210): m.append(ball(f.at(rad(x), .03, .06), .085, 'porcelain', .82))
    for k in range(7): a = rad(-66 + 22 * k); m.append(leaf((0, .71, -.1), (math.sin(a), .12, math.cos(a)), (0, 1, 0), .36, .07, 'gold', (.4, .9), .1, .5, 6))  # a shell
    m.append(ball((0, .79, -.07), .09, 'porcelain', .85)); return total(m)
def water_thigh(): c, f = flap('water', .4, 'gold', lambda a: -.4 - .1 * np.abs(np.sin(a * 3)), (0, 180), .22); return total([breech('sea', .26), c, scales(f, rad(20), rad(160), -.32, .42, 3, .26, .045, 'water', .36)])
def water_fin(at, s, long, row='water'): return total([leaf(at, (s * (.7 - .12 * k), -.45, .7 - .5 * k), (0, -1, .2), long * (1 - .18 * k), .13, row, (.4, .93), .2, .2) for k in range(3)])
def water_shin(): return total([boots('sea', .3, 'gold', .36, 'water'), water_fin((.52, -.05, .1), 1, .5), water_fin((-.52, -.05, .1), -1, .5), ball((0, .7, .08), .09, 'porcelain', .85)])
def water_cuff(): return cuff('sea', .3, 'gold') + scales(Form(lambda z: (.58, .58)), rad(10), rad(170), -.44, .36, 3, .28, .03, 'water', .4) 
def water_shoulder():
    m = []; f = Form(lambda z: (.66, .64), n=5.); a = (rad(-4), rad(184)); m += [wrap(f, *a, lambda a: -.1 - .12 * np.sin(np.clip(a, 0, PI)), .44, .045, lambda a, k: .36 + .14 * k, 'water', nu=16, nv=3), trim(f, *a, lambda a: -.1 - .12 * np.sin(np.clip(a, 0, PI)), .025, .036, 20)]
    cap = sphere(6, 20, 1., .5, 'water'); cap.v[:, :2] *= np.maximum(outline(np.arctan2(cap.v[:, 0], cap.v[:, 1]), 1, 1, 5.), 1)[:, None]; m.append(cap.move(np.diag([.65, .63, .22]), (0, 0, .4)))
    for k, y in enumerate((-.42, -.14, .14, .42)): m.append(leaf((.45, y, .42), (.75, y * .8, .75), (.2, 0, 1), .72 - .5 * abs(y), .16, 'water', (.4, .95), .25, .2))
    for x in (50, 90, 130): m.append(ball(f.at(rad(x), .12, .05), .075, 'porcelain', .82))
    return total(m)
def water_head():  # a small crown of coral and shells
    f = Form(lambda z: (.54, .54), n=2.4); m = [trim(f, *FULL, .26, .03, .05, 32)]
    for x in (-75, -45, -20, 20, 45, 75): p = f.at(rad(x), .26, .03); m.append(leaf(p, (p[0] * .5, p[1] * .4, 1), (p[0], p[1], 0), .42 - .1 * abs(x) / 75, .07, 'water', (.45, .95), .12, .4, 6))
    m += [leaf(f.at(0, .26, .03), (0, .2, 1), (0, 1, 0), .56, .1, 'gold', (.4, .95), .12, .4, 7), ball(f.at(0, .3, .08), .085, 'porcelain', .88)]
    for s in (-1, 1): m.append(water_fin((s * .53, 0, .05), s, .48))
    return total(m)
WAVES = lambda x: .22 * abs(math.sin(x * PI * 1.5))
def water_tail(i):
    out = [tail(i, 'water', .4, 'porcelain' if i == 2 else 'gold', (.94, 1.04, 1.14, 1.22), hem=WAVES, seed=3)]
    for s in (-1, 1):
        if i == 2:  # crests of waves roll along the hem
            for x, z, r in ((.3, -.62, .2), (.72, -.6, .24), (1.02, -.5, .15)): out.append(cord([(s * (x + r * (1 - .75 * t) * math.cos(3.6 - t * 5.5)), -.085, z + r * (1 - .75 * t) * math.sin(3.6 - t * 5.5)) for t in L(0, 1, 11)], np.r_[L(.01, .032, 5), L(.03, .012, 6)], .88, 'porcelain'))
        if i == 1: out += [cord([(s * (.2 + .7 * t), -.085, z + .05 * math.sin(t * 12)) for t in L(0, 1, 12)], .018, .75, 'water') for z in (-.3, -.62)]
    return total(out)


# ---------------------------------------------------------------- poison: the flower that opens at night, petals of violet velvet, thorns, green venom
def poison_plate():
    seams.row = 'toxic'; f = Form(CHEST); m = [shirt('viper', .3, 8, .06), seams([[(.1, .5), (.34, .2), (.2, -.1), (.42, -.45), (.3, -.8)]], .55, .026), seams([[(.1, .6), (.5, .3), (.28, -.1), (.5, -.5), (.4, -.84)]], .55, .026, True)]
    for s in (-1, 1): a = sorted((s * rad(16), s * PI)); m.append(wrap(f, *a, -.88, lambda a: np.minimum(neck(a, 0), .1 + 1.5 * np.abs(np.abs(a) - rad(16))), .035, lambda a, k: cloth(5, .42, .07, 7)(a, k), 'venom', off=.035, nu=18, nv=4)); q = L(s * rad(16), s * rad(43), 7); m.append(cord([f.at(x, min(.1 + 1.5 * abs(abs(x) - rad(16)), .78), .08) for x in q], .034, .5, 'toxic')); m.append(cord([f.at(s * rad(16), z, .08) for z in (-.86, -.4, .1)], .034, .5, 'toxic'))
    for ring, (n, r, long, tone) in enumerate(((7, .8, .62, (.3, .75)), (6, .7, .5, (.45, .92)))):  # a collar of petals; open in front
        for i in range(n): a = PI + rad(130) * (2 * i / (n - 1) - 1); m.append(leaf((math.sin(a) * r, math.cos(a) * r * .72, .7), (math.sin(a) * (.8 - .3 * ring), math.cos(a) * (.8 - .3 * ring), .8), (math.sin(a), math.cos(a), -.5), long, .24, 'venom', tone, .3, .16))
    m.append(gem((0, .73, .12), (.12, .17, .1), 'toxic', .62)); return total(m)
def poison_belt():
    m = [band('viper', .22, 'toxic')]; f = Form(lambda z: (1.08, .63)); m.append(trim(f, *FULL, lambda a: .03 + .09 * np.sin(a * 5), .06, .04, 50, row='vine', tone=.5))
    for i in range(6): a = 2 * PI * i / 6; m.append(leaf((0, .71, .03), (math.sin(a), .35, math.cos(a)), (0, 1, 0), .32, .12, 'venom', (.5, .9), .15, .3, 6))
    m.append(ball((0, .82, .03), .09, 'toxic', .65))
    for x, r in ((-.66, .13), (.66, .11), (.86, .08)): m += [ball((x, .72, -.3), r, 'toxic', .5, (1, 1, 1.25)), cord([(x, .7, -.12), (x, .72, -.2)], .05, .5, 'bone')]  # flasks
    return total(m)
def poison_thigh():
    m = [breech('viper', .28)]
    for k, (x, l) in enumerate(((20, .95), (90, 1.1), (160, .95), (55, 1.05), (125, 1.05))): a = rad(x); o = .57 + (.05 if k > 2 else 0); m.append(leaf((math.sin(a) * o, math.cos(a) * o, .55), (math.sin(a) * .22, math.cos(a) * .22, -1), (math.sin(a), math.cos(a), 0), l, .3, 'venom', (.34 + .1 * (k > 2), .72), .12, .14))
    return total(m)
def poison_shin(): f = Form(SHIN); return total([boots('viper', .28, 'toxic', .36, 'venom'), cord([f.at(rad(40 + 640 * t), -.5 + .75 * t, .07) for t in L(0, 1, 26)], .035, .5, 'vine')] + [spike([f.at(rad(40 + 640 * t), -.5 + .75 * t, .07), f.at(rad(46 + 640 * t), -.46 + .75 * t, .24)], .04, 5, (.4, .95), 'toxic') for t in L(.05, .95, 8)])
def poison_cuff(): f = Form(lambda z: (.58, .58)); return total([cuff('viper', .28, 'toxic')] + [leaf((math.sin(rad(x)) * .58, math.cos(rad(x)) * .58, -.1), (math.sin(rad(x)) * .75, math.cos(rad(x)) * .75, .7), (math.sin(rad(x)), math.cos(rad(x)), 0), .6, .2, 'venom', (.4, .85), .25, .16) for x in (0, 60, 120, 180)])
def poison_shoulder():
    m = []
    for ring, (z, long, tone) in enumerate(((.42, .9, (.3, .7)), (.5, .66, (.45, .9)))):
        for x in (0, 45, 90, 135, 180) if ring == 0 else (22, 67, 112, 157): a = rad(x); m.append(leaf((math.sin(a) * .3, math.cos(a) * .3, z), (math.sin(a), math.cos(a), .1), (0, 0, -1), long, .3, 'venom', tone, .55, .16))
    cap = ball((0, 0, .46), .5, 'venom', .4, (1.2, 1.15, .3)); m.append(cap); m += [spike(bent((.42, y, .5), (.6, y * 1.4, .8), (.86, y * 1.7, .92), 6), .07, 5, (.35, .95), 'toxic') for y in (-.24, 0, .24)]; return total(m)
PETALS = lambda x: .55 * math.sin(PI * min(x * 1.02, 1.)) ** .7
def poison_tail(i):
    out = [tail(i, 'venom', .4, 'toxic', (.92, 1.02, 1.1, 1.06), hem=PETALS, seed=4)]
    for s in (-1, 1):
        if i == 2: out += [cord([(s * (.55 + dx * t), -.085, -1.25 + 1.2 * t) for t in L(0, 1, 8)], np.r_[L(.008, .024, 4), L(.022, .012, 4)], .66, 'venom') for dx in (-.35, -.12, .12, .36)]
        if i == 1: out += [cord([(s * (.52 + .1 * math.sin(t * 7)), -.085, -.86 * t) for t in L(0, 1, 9)], .022, .5, 'toxic')]
    return total(out)


# ---------------------------------------------------------------- earth: the guard of the mountains, hides, bronze and runes; the stones come from the aura
def runes(f, a0, a1, z, n, off, row='amber', tone=.66, size=.1):
    r = np.random.default_rng(4); m = []
    for x in L(a0, a1, n):
        way = 1 if r.random() > .5 else -1; e = .11
        for q in (((0, -1), (0, 1)), ((0, way), (e / size * .7, way * .3)), ((0, 0), (-e / size * .7, -way * .5))): m.append(cord([f.at(x + u * size * .9, z + v * size, off) for u, v in q], .02, tone, row))
    return total(m)
def earth_plate():
    seams.row = 'amber'; f = Form(CHEST); m = [shirt('crag', .42, 6, .06), wrap(f, *FULL, -.88, lambda a: .3 - .12 * np.cos(2 * a), .045, lambda a, k: cloth(7, .3, .06, 5)(a, k), 'amber', off=.03, nu=36, nv=4), trim(f, *FULL, lambda a: .3 - .12 * np.cos(2 * a), .08, .036, 40, row='amber', tone=.7), runes(f, *FULL, -.3, 13, .085)]
    m.append(cord([ahead(f, -.92 + 1.75 * t, .72 - 1.35 * t, .15) for t in L(0, 1, 17)], .08, .3, 'bone', squash=[(1, .5)] * 17)); m.append(cord([behind(f, .92 - 1.75 * t, .72 - 1.35 * t, .15) for t in L(0, 1, 17)], .08, .3, 'bone', squash=[(1, .5)] * 17))
    t = L(-1, 1, 27); a = PI + t * rad(158); line = np.column_stack([np.sin(a) * .92, np.cos(a) * .64, .92 - .42 * smooth(.6, 1, np.abs(t))]); m.append(fur((line, np.column_stack([np.sin(a), np.cos(a), np.full(27, .3)])), .46, .22, 9, 'bone', (.2, .62), 160, .6, .45))
    for i, x in enumerate(L(-.5, .5, 7)): m.append(spike([(x, .66 + .1 * (1 - 4 * x * x), .3 - .2 * (1 - 4 * x * x)), (x * 1.1, .74 + .1 * (1 - 4 * x * x), .06 - .22 * (1 - 4 * x * x))], .055, 5, (.6, .98), 'bone'))
    return total(m)
def earth_belt():
    f = Form(lambda z: (1.08, .63)); m = [band('bone', .16, 'amber', (-.26, .34)), runes(f, rad(50), rad(310), .04, 9, .06, size=.11), apron(.42, .8, 'bone', .24, 'amber', .15), apron(.6, .85, 'bone', .24, 'amber', .15, .69, (-1,))]
    m.append(gem((0, .7, .04), (.3, .27, .14), 'crag', .55)); m.append(cord([(.32 * math.sin(t), .73, .04 + .29 * math.cos(t)) for t in L(0, 2 * PI, 9)], .05, .55, 'amber')); m.append(gem((0, .82, .04), (.12, .12, .07), 'dawn', .5)); return total(m)
def earth_thigh():
    m = [breech('crag', .4)]; f = Form(lambda z: (.62 - .1 * z, .6 - .08 * z)); a = L(rad(-5), rad(185), 15); m.append(wrap(f, rad(-5), rad(185), -.12, .5, .03, cloth(2, .24, .07, 9), 'bone', nu=20, nv=2))
    for z, n, seed in ((-.02, 44, 3), (.4, 44, 5)): m.append(fur((f.at(a, z), np.column_stack([np.sin(a), np.cos(a), np.full(15, -.9)])), .42, .13, seed, 'bone', (.16, .55), n, .3, .8))
    return total(m)
def earth_shin():
    f = Form(SHIN); a = L(-PI, PI, 21); m = [boots('bone', .2, 'amber', .3), fur((f.at(a, .34, .03), np.column_stack([np.sin(a), np.cos(a), np.full(21, -.3)])), .3, .13, 6, 'bone', (.2, .62), 60)]
    for k in range(3): z = -.45 + .24 * k; m += [cord([f.at(rad(x), z + .24 * t * w, .06) for t, x in zip(L(0, 1, 7), L(-60, 60, 7) * w)], .03, .6, 'amber') for w in (1,)] + [cord([f.at(rad(-x), z + .24 * t, .065) for t, x in zip(L(0, 1, 7), L(-60, 60, 7))], .03, .6, 'amber')]
    return total(m)
def earth_cuff(): f = Form(lambda z: (.58, .58)); return cuff('bone', .2, 'amber') + runes(f, rad(30), rad(330), -.05, 6, .05, size=.14)


# ---------------------------------------------------------------- lightning: the thunderer; drum, bracers and one shoulder come from the aura
ZIG = lambda n: (lambda a: .1 * (np.abs(((np.asarray(a) * n / PI) % 2) - 1) * 2 - 1))
def bolt_plate():
    seams.row = 'bolt'; f = Form(CHEST); m = [shirt('iron', .26, 6, .04)]
    for s in (-1, 1):
        a = sorted((s * rad(26), s * PI)); edge = lambda a: np.minimum(neck(a, 0), -.3 + 2.4 * np.abs(np.abs(a) - rad(26))); m.append(wrap(f, *a, lambda a: -.72 + ZIG(9)(a) * .9, edge, .04, lambda a, k: cloth(3, .36, .06, 5)(a, k), 'night', off=.035, nu=36, nv=3)); m.append(trim(f, *a, lambda a: -.72 + ZIG(9)(a) * .9, .08, .036, 54, row='bolt', tone=.6)); q = L(s * rad(26), s * rad(51), 7); m.append(cord([f.at(x, float(edge(x)), .08) for x in q], .042, .6, 'bolt')); m.append(cord([f.at(s * rad(26), z, .08) for z in (-.74, -.5, -.3)], .042, .6, 'bolt'))
        m.append(bolt(ahead(f, s * .72, .2, .09), (1, 0, 0), (0, 0, 1), .26))
    m.append(bolt(ahead(f, 0, .02, .05), (1, 0, 0), (0, 0, 1), .4)); m.append(bolt(behind(f, 0, .1, .08), (-1, 0, 0), (0, 0, 1), .55))
    c = Form(lambda z: (.68 + .3 * (z - .7), .6 + .35 * (z - .7)), n=3.); span = (rad(58), rad(302)); top = lambda a: 1.08 + ZIG(8)(a) * 1.1; m += [wrap(c, *span, .66, top, .045, lambda a, k: .32 + .15 * k, 'night', nu=30, nv=2), trim(c, *span, top, .022, .032, 44, row='bolt', tone=.62)]; return total(m)
def bolt_belt():
    f = Form(lambda z: (1.1, .66)); m = [band('iron', .2, 'bolt')]
    for w in (0, PI / 2, PI, 3 * PI / 2): m.append(cord([f.at(a, .03 + .1 * math.sin(a * 9 + w), .05 + .06 * math.cos(a * 9 + w)) for a in L(-PI, PI, 64)], .06, .5 + .1 * (w % PI > 0), 'bone', 4))  # a thick rope
    for x in (-56, -26, 26, 56, 100, 140, 220, 260):  # folded paper streamers
        p = f.at(rad(x), -.12, .13); s = np.array([math.cos(rad(x)), -math.sin(rad(x)), 0]); m.append(bolt(p + (0, 0, -.3), s, (0, 0, 1), .3, 'porcelain', .85, .02))
    for s in (-1, 1): m.append(cord([(s * .1, .84, .03), (s * .2, .9, .16), (s * .32, .88, .05), (s * .14, .84, -.02), (s * .2, .82, -.3), (s * .22, .82, -.62)], (.06, .07, .07, .06, .055, .075), .55, 'bone', 5))
    return total(m)
def bolt_thigh():
    c, f = flap('night', .32, 'bolt', lambda a: -.42 + ZIG(6)(a), (-20, 200), .3); return total([breech('iron', .28), c, bolt(f.at(PI / 2, .02, .05), (0, -1, 0), (0, 0, 1), .26)])
def bolt_shin(): f = Form(SHIN); return total([boots('iron', .3, 'bolt', .36, 'night', .3), bolt((0, .7, -.12), (1, 0, 0), (0, 0, 1), .24, thick=.06)] + [spike(bent(f.at(rad(x), .1, .03), f.at(rad(x), .3, .3), f.at(rad(x), .62, .22), 6), .08, 4, (.4, .95), 'bolt') for x in (90, 270)])
def bolt_tail(i):
    out = [tail(i, 'night', .34, 'bolt', (.9, 1.0, 1.08, 1.16), hem=lambda x: .22 * abs(((x * 5) % 2) - 1), seed=5)]
    for s in (-1, 1):
        if i == 2: out += [bolt((s * .34, -.09, -.42), (-1, 0, 0), (0, 0, 1), .26, thick=.03), bolt((s * .82, -.09, -.5), (-1, 0, 0), (0, 0, 1), .32, thick=.03)]
        if i == 1: out.append(bolt((s * .56, -.09, -.45), (-1, 0, 0), (0, 0, 1), .2, thick=.03))
    return total(out)


# ---------------------------------------------------------------- light: the keeper of the dawn; breastplate, shoulders, bracers, halo and feathers come from the aura
def sun(at, r, way=1, rays=12, row='gold'):
    at = np.asarray(at, float); m = [ball(at, r * .5, row, .7, (1, .4, 1)), cord([at + (r * .62 * math.sin(t), 0, r * .62 * math.cos(t)) for t in L(0, 2 * PI, 17)], r * .08, .6, row)]
    for i in range(rays): a = 2 * PI * i / rays; m.append(leaf(at + (r * .6 * math.sin(a), 0, r * .6 * math.cos(a)), (math.sin(a), 0, math.cos(a)), (0, way, 0), r * (.62 if i % 2 == 0 else .4), r * .11, row, (.5, .95), .02, .5, 5))
    return total(m)
def light_plate():
    f = Form(CHEST); m = [shirt('porcelain', .72, 7, .05, .3, .03)]; c = Form(lambda z: (.62, .56), n=3.); m += [wrap(c, rad(30), rad(330), .7, .98, .04, lambda a, k: .74 + .1 * k, 'porcelain', nu=24, nv=2), trim(c, rad(30), rad(330), .98, .02, .036, 26), sun((0, .75, .16), .26)]; return total(m)
def light_belt():
    m = [band('gold', .34, 'gold'), apron(.4, 1.0, 'porcelain', .76, 'gold', .22, .8), sun((0, .78, .03), .27)]
    m += [sun((0, .9, -.92), .15, 1, 8, 'dawn'), cord([(0, .845, -.3), (0, .87, -.7)], .02, .6)]
    f = Form(lambda z: (1.08, .63)); hue = ('dawn', 'dusk'); m += [gem(f.at(rad(x), .03, .05), (.09, .12, .06), hue[k % 2], .55, (math.sin(rad(x)), math.cos(rad(x)), 0)) for k, x in enumerate((45, 75, 105, 140, 180, 220, 255, 285, 315))]; return total(m)
def light_thigh():
    c, f = flap('porcelain', .74, 'gold', lambda a: -.56 - .05 * np.sin(np.clip(a, 0, PI)), (-28, 208), .3); m = [breech('porcelain', .56), c]
    for x in (30, 60, 90, 120, 150): a = rad(x); m.append(leaf(f.at(a, -.48, .05), (0, 0, 1), (math.sin(a), math.cos(a), 0), .42 - .12 * abs(x - 90) / 60, .07, 'gold', (.5, .9), .02, .4, 6))
    return total(m)
def light_shin(): return total([boots('porcelain', .64, 'gold', .34, 'gold', .3), gem((0, .7, .05), (.09, .16, .06), 'dawn', .55)] + [leaf((s * .57, -.05, .15), (s * .4, -.45, .8), (0, -1, 0), .62 - .14 * k, .12, 'porcelain', (.6, .98), .1 + .2 * k, .25).move(by=(0, 0, -.13 * k)) for s in (-1, 1) for k in range(3)])


# ---------------------------------------------------------------- demon: the lord of the abyss; horns, ribs, claws and tendrils come from the aura
def rag(at, out, long, wide, seed): r = np.random.default_rng(seed); o = np.array((*out, 0), float); return leaf(at, o * .2 + (r.normal(0, .06), r.normal(0, .06), -1), o, long, wide, 'fiend', (.42, .16), .1, .2, 7)
def demon_plate():
    seams.row = 'gore'; f = Form(CHEST); m = [shirt('fiend', .34, 7, .06), seams([[(.86, .5), (.6, .3), (.66, .1), (.42, -.1)], [(.9, -.2), (.7, -.4), (.72, -.6), (.5, -.8)], [(.3, -.45), (.2, -.62), (.26, -.84)]], .5, .02, False, .035), seams([[(.8, .5), (.5, .2), (.56, -.1), (.3, -.4), (.36, -.8)]], .5, .022, True, .035)]
    for i, x in enumerate(L(-1, 1, 9)): a = PI + x * rad(112); m.append(spike(bent((math.sin(a) * .74, math.cos(a) * .56, .68), (math.sin(a) * .98, math.cos(a) * .8, .95), (math.sin(a) * .9, math.cos(a) * .78, 1.36 - .3 * abs(x)), 7), .13, 5, (.25, .85), 'fiend'))
    return total(m)
def demon_belt():
    m = [band('fiend', .24, 'gore')]; c = np.array([0, .72, .06])  # the buckle: a skull with burning eyes
    m += [ball(c, .25, 'bone', .62, (1, .5, .95)), ball(c + (0, .04, -.2), .15, 'bone', .55, (1, .6, .8))]
    for s in (-1, 1): m += [ball(c + (s * .1, .11, .0), .065, 'gore', .55, (1, .5, 1)), spike(bent(c + (s * .16, 0, .14), c + (s * .42, .06, .2), c + (s * .42, .1, .5), 7), .07, 6, (.2, .8), 'fiend')] + [spike([c + (s * x, .1, -.24), c + (s * x, .1, -.38)], .03, 4, (.8, 1.), 'bone') for x in (.03, .1)]
    for x, l in ((-.2, .8), (0, 1.02), (.2, .74)): m.append(rag((x, .7, -.18), (0, 1), l, .15, int(x * 10) + 7))
    for x, l in ((-.7, .9), (-.42, 1.15), (-.14, 1.3), (.14, 1.22), (.42, 1.05), (.7, .95)): m.append(rag((x, -.66, -.15), (0, -1), l, .2, int(x * 100) + 90))
    f = Form(lambda z: (1.08, .63)); m += [cord([f.at(rad(s * (25 + 80 * t)), -.1 - .22 * math.sin(t * PI), .1) for t in L(0, 1, 12)], .04, .45, 'iron') for s in (-1, 1)]; return total(m)
def demon_thigh(): return total([breech('fiend', .3)] + [rag((math.sin(rad(x)) * .58, math.cos(rad(x)) * .58, .52), (math.sin(rad(x)), math.cos(rad(x))), l, .24, x) for x, l in ((8, .9), (40, 1.1), (75, .95), (110, 1.15), (145, .95), (176, 1.05))])
def demon_shin():
    f = Form(SHIN); g = Form(SHIN); m = [boots('fiend', .3, 'gore', .36, 'fiend', .3)]; m += [spike(bent((0, .66, z), (0, .92, z + .06), (0, .9, z + l), 6), .09, 5, (.3, .9), 'fiend') for z, l in ((-.34, .3), (-.04, .36), (.26, .5))]
    for s in (-1, 1): m += [spike(bent((s * .54, 0, z), (s * .8, -.06, z + .06), (s * .78, -.12, z + .36), 6), .07, 5, (.3, .9), 'fiend') for z in (-.2, .16)]; m.append(cord([f.at(s * rad(x), z, .045) for x, z in ((60, .3), (85, .08), (70, -.12), (100, -.5))], .022, .5, 'gore'))
    return total(m)
def demon_shoe():
    m = [shoe('fiend', .3, 'gore', 'fiend')]; m += [spike(bent((x, .56, -.02), (x * 1.1, .78, .08), (x * 1.15, .88, -.17), 6), .085, 5, (.3, .92), 'bone') for x in (-.32, 0, .32)]; return total(m)


def three(name, f): return {f'{name}Tail{i + 1}': (lambda i=i: f(i)) for i in range(3)}
PARTS = {
    'SuitFirePlate': fire_plate, 'SuitFireBelt': fire_belt, 'SuitFireThigh': fire_thigh, 'SuitFireShin': fire_shin, 'SuitFireShoe': lambda: shoe('iron', .24, 'gold', 'lacquer'), 'SuitFireSleeve': fire_sleeve, 'SuitFireCuff': fire_cuff,
    'SuitFireShoulder': fire_shoulder, 'SuitFireHead': fire_head, 'SuitFireTail1': lambda: fire_tail(0), 'SuitFireTail2': lambda: fire_tail(1), 'SuitFireTail3': lambda: fire_tail(2),
    'SuitIcePlate': ice_plate, 'SuitIceBelt': ice_belt, 'SuitIceThigh': ice_thigh, 'SuitIceShin': ice_shin, 'SuitIceShoe': lambda: shoe('royal', .22, 'royal', 'royal'), 'SuitIceSleeve': ice_sleeve, 'SuitIceCuff': ice_cuff,
    'SuitIceTail1': lambda: ice_tail(0), 'SuitIceTail2': lambda: ice_tail(1), 'SuitIceTail3': lambda: ice_tail(2),
    'SuitAtomPlate': atom_plate, 'SuitAtomBelt': atom_belt, 'SuitAtomThigh': atom_thigh, 'SuitAtomShin': atom_shin, 'SuitAtomShoe': lambda: shoe('iron', .24, 'night', 'porcelain'), 'SuitAtomSleeve': lambda: sleeve('iron', .26, 'night'),
    'SuitAtomCuff': lambda: cuff('iron', .26, 'night'), 'SuitAtomShoulder': atom_shoulder, **three('SuitAtom', atom_tail),
    'SuitWindPlate': wind_plate, 'SuitWindBelt': wind_belt, 'SuitWindThigh': wind_thigh, 'SuitWindShin': wind_shin, 'SuitWindShoe': lambda: shoe('storm', .32, 'gold', 'porcelain'), 'SuitWindSleeve': lambda: sleeve('porcelain', .76, 'wind'), 'SuitWindCuff': wind_cuff,
    'SuitWaterPlate': water_plate, 'SuitWaterBelt': water_belt, 'SuitWaterThigh': water_thigh, 'SuitWaterShin': water_shin, 'SuitWaterShoe': lambda: shoe('sea', .28, 'gold', 'water'), 'SuitWaterSleeve': lambda: sleeve('sea', .3, 'gold'),
    'SuitWaterCuff': water_cuff, 'SuitWaterShoulder': water_shoulder, 'SuitWaterHead': water_head, **three('SuitWater', water_tail),
    'SuitPoisonPlate': poison_plate, 'SuitPoisonBelt': poison_belt, 'SuitPoisonThigh': poison_thigh, 'SuitPoisonShin': poison_shin, 'SuitPoisonShoe': lambda: shoe('viper', .26, 'toxic', 'venom'), 'SuitPoisonSleeve': lambda: sleeve('viper', .3, 'toxic'),
    'SuitPoisonCuff': poison_cuff, 'SuitPoisonShoulder': poison_shoulder, **three('SuitPoison', poison_tail),
    'SuitEarthPlate': earth_plate, 'SuitEarthBelt': earth_belt, 'SuitEarthThigh': earth_thigh, 'SuitEarthShin': earth_shin, 'SuitEarthShoe': lambda: shoe('bone', .16, 'amber', 'crag'), 'SuitEarthSleeve': lambda: sleeve('crag', .42, 'amber'), 'SuitEarthCuff': earth_cuff,
    'SuitBoltPlate': bolt_plate, 'SuitBoltBelt': bolt_belt, 'SuitBoltThigh': bolt_thigh, 'SuitBoltShin': bolt_shin, 'SuitBoltShoe': lambda: shoe('iron', .28, 'bolt', 'night'), 'SuitBoltSleeve': lambda: sleeve('night', .36, 'bolt'), **three('SuitBolt', bolt_tail),
    'SuitLightPlate': light_plate, 'SuitLightBelt': light_belt, 'SuitLightThigh': light_thigh, 'SuitLightShin': light_shin, 'SuitLightShoe': lambda: shoe('porcelain', .6, 'gold', 'gold'), 'SuitLightSleeve': lambda: sleeve('porcelain', .72, 'gold'), 'SuitLightCuff': lambda: wrap(Form(lambda z: (.55, .55)), *FULL, -.56, .12, .02, lambda a, k: .7 + .1 * k, 'porcelain', nu=24, nv=2),
    'SuitDemonPlate': demon_plate, 'SuitDemonBelt': demon_belt, 'SuitDemonThigh': demon_thigh, 'SuitDemonShin': demon_shin, 'SuitDemonShoe': demon_shoe, 'SuitDemonSleeve': lambda: sleeve('fiend', .3, 'gore'),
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
