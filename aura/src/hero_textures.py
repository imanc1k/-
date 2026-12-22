"""Pictures for the abilities of the ten heroes and the lord of the eclipse. python hero_textures.py OUT_DIR [name ...]
White ones are tinted in the game. A Beam lays the height of its picture along its length, so ropes, scales and chains repeat from top to bottom."""
import sys, os
from multiprocessing import Pool
from pathlib import Path
import cv2
import numpy as np

OUT, HERE, TAU = sys.argv[1], Path(__file__).resolve().parent.parent / 'textures', 2 * np.pi
cv2.setNumThreads(1)
MADE = {}
def picture(f): MADE[f.__name__] = f; return f

ss = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))
line = lambda d, w: np.exp(-(d / w) ** 2)
def ramp(v, k, c): c = np.array(c, float); return np.dstack([np.interp(v, k, c[:, i]) for i in range(3)])
def noise(x, y, seed, px=256, py=256):  # smooth, repeats after px and py
    g = np.random.default_rng(seed).uniform(0, TAU, (px, py)); xi, yi = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x - xi, y - yi
    u, v = (t ** 3 * (t * (6 * t - 15) + 10) for t in (fx, fy)); r = 0
    for a in (0, 1):
        for b in (0, 1): an = g[(xi + a) % px, (yi + b) % py]; r = r + (np.cos(an) * (fx - a) + np.sin(an) * (fy - b)) * (u if a else 1 - u) * (v if b else 1 - v)
    return r * 1.5
fbm = lambda x, y, s, o=4: sum(noise(x * 2 ** i + 9 * i, y * 2 ** i, s + i) * .5 ** i for i in range(o))
tiled = lambda x, y, s, n, o=3: sum(noise(x * 2 ** i + 9 * i, y * n * 2 ** i, s + i, 256, n * 2 ** i) * .5 ** i for i in range(o))  # y from 0 to 1 repeats
def grid(m): x, y = np.meshgrid((np.arange(m) + .5) / m * 2 - 1, 1 - (np.arange(m) + .5) / m * 2); return x, y, np.hypot(x, y), np.arctan2(y, x)
def soft(im, s):  # a wide blur, done small
    k = max(int(s // 3), 1); small = cv2.resize(im.astype(np.float32), None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA)
    return cv2.resize(cv2.GaussianBlur(small, (0, 0), s / k), (im.shape[1], im.shape[0]), interpolation=cv2.INTER_CUBIC)
def save(name, rgb, a): cv2.imwrite(f'{OUT}/{name}.png', (np.clip(np.dstack([rgb[..., ::-1], a]), 0, 1) * 255).round().astype(np.uint8))
def white(name, a, tone=None): save(name, np.dstack([np.ones_like(a) if tone is None else tone] * 3), a)
def shrink(rgb, a, k=2):
    p = cv2.resize(np.dstack([rgb * a[..., None], a]).astype(np.float32), None, fx=1 / k, fy=1 / k, interpolation=cv2.INTER_AREA); return p[..., :3] / np.maximum(p[..., 3:], 1e-4), p[..., 3]
def book(name, frames): save(name, *(np.vstack([np.hstack([f[k] for f in frames[i:i + 4]]) for i in range(0, 16, 4)]) for k in (0, 1)))
def old(name): im = cv2.imread(str(HERE / f'{name}.png'), -1).astype(np.float32) / 255; return im[..., 2::-1], im[..., 3]
def crooked(dice, a, b, rough):
    p = [np.array(a, float), np.array(b, float)]
    while rough > .004:
        q = []
        for u, v in zip(p, p[1:]): d = v - u; q += [u, (u + v) / 2 + np.array([-d[1], d[0]]) / (np.hypot(*d) + 1e-9) * dice.normal(0, rough)]
        p, rough = q + [p[-1]], rough * .56
    return np.array(p)
def stroke(im, p, w0, w1):  # p in -1..1, width in the same units, thinner towards the end
    n = im.shape[0]; q = np.column_stack([(p[:, 0] + 1) / 2, (1 - p[:, 1]) / 2]) * n
    for i in range(len(q) - 1): w = w0 + (w1 - w0) * i / max(len(q) - 2, 1); cv2.line(im, *[tuple(np.round(t * 16).astype(int).tolist()) for t in q[i:i + 2]], 1., max(int(round(w * n / 2)), 1), cv2.LINE_AA, 4)
    return im


# Skins of the models ------------------------------------------------------------------------------------
@picture
def ice_facet():  # a facet of an ice tower: frost at the foot, bright borders, veins inside
    x, v = np.meshgrid((np.arange(256) + .5) / 256, 1 - (np.arange(512) + .5) / 512); dice = np.random.default_rng(2)
    f = fbm(x * 4, v * 7, 3); rgb = ramp(v + .16 * f, [0, .1, .3, .62, 1], [[.95, .99, 1], [.70, .89, 1], [.24, .56, .90], [.36, .71, .96], [.84, .96, 1]])
    lit = .5 * line(fbm(x * 3 + 9, v * 5, 12), .035)
    for i in range(16): a, b, t = dice.uniform(0, 1), dice.uniform(.1, 1), dice.uniform(-.9, .9); d = (x - a) * np.cos(t) - (v - b) * 2 * np.sin(t); e = (x - a) * np.sin(t) + (v - b) * 2 * np.cos(t); lit += line(d, .008) * ss(.34, .0, abs(e)) * dice.uniform(.3, .9)
    lit += line(np.minimum(x, 1 - x), .05) * .95 + ss(.12, .02, v + .1 * f) * .7; k = np.clip(lit, 0, 1)[..., None] * .92
    save('ice_facet', (rgb * (1.1 - .28 * x[..., None])) * (1 - k) + np.array([.94, .995, 1]) * k, x * 0 + 1)
@picture
def abyss_eye():  # wraps round a ball, the pupil sits on the seam
    n = 512; lon, lat = np.meshgrid(((np.arange(2 * n) + .5) / n - 1) * np.pi, (.5 - (np.arange(n) + .5) / n) * np.pi)
    r = np.arccos(np.clip(np.cos(lat) * np.cos(lon), -1, 1)); th = np.arctan2(np.sin(lat), np.cos(lat) * np.sin(lon)); px, py = r * np.cos(th), r * np.sin(th)
    fib = noise(th * 40 / TAU, r * 3, 5, 40) * .6 + noise(th * 90 / TAU, r * 5, 6, 90) * .4; iris = ss(.86, .80, r)
    rgb = ramp(np.clip(r / .84 + fib * .30, 0, 1), [0, .28, .55, .85, 1], [[1, .95, .75], [1, .62, .30], [.98, .16, .22], [.55, .02, .20], [.10, 0, .05]])
    vein = sum(line(noise(th * k / TAU, r * 4, 20 + k, k), .03) for k in (22, 46)) * ss(.8, 1.1, r); ball = ramp(np.clip(.25 + fbm(px * 3, py * 3, 9) * .5, 0, 1), [0, 1], [[.10, .0, .04], [.36, .03, .10]]) + vein[..., None] * np.array([.85, .06, .16]) * .6
    rgb = rgb * iris[..., None] + ball * (1 - iris[..., None]); slit = ss(.02, -.02, abs(px) - .15 * np.sqrt(np.clip(1 - (py / .66) ** 2, 0, 1))) * (abs(py) < .66); rgb = rgb * (1 - slit[..., None]) + np.array([.02, 0, .02]) * slit[..., None]
    rgb += (line(np.hypot(px + .27, py - .3), .09) * .9)[..., None] + (line(r - .85, .03) * .5)[..., None] * np.array([1, .3, .4]); save('abyss_eye', np.roll(rgb, n, 1), lon * 0 + 1)
@picture
def hexes():  # a shield: cells round a ball
    n = 1024; x, y = np.meshgrid((np.arange(n) + .5) / n * 24, (np.arange(n // 2) + .5) / n * 24); h = np.sqrt(3) / 2 * 1.; best = np.full(x.shape, 9.); second = best.copy(); idx = np.zeros(x.shape, int)
    rows = 14; pitch = 12 / rows
    for j in range(-1, rows + 1):
        cx = np.round(x - .5 * (j % 2)) + .5 * (j % 2); d = np.hypot(x - cx, (y - (j + .5) * pitch) / (pitch / h)); m = d < best; second = np.where(m, best, np.minimum(second, d)); idx = np.where(m, (cx * 2).astype(int) % 48 + 100 * (j + 1), idx); best = np.minimum(best, d)
        for s in (-1, 1): d = np.hypot(x - cx - s, (y - (j + .5) * pitch) / (pitch / h)); second = np.minimum(second, np.maximum(d, best))
    gap = second - best; tone = np.random.default_rng(4).uniform(0, 1, 3000)[idx]; white('hexes', np.clip(ss(.13, .03, gap) + .30 * np.exp(-gap / .16) + .08 + .22 * tone ** 5, 0, 1))


# Ropes for beams ----------------------------------------------------------------------------------------
def rope(w, h): return np.meshgrid((np.arange(w) + .5) / w * 2 - 1, (np.arange(h) + .5) / h)
@picture
def demon_arm():
    u, v = rope(256, 1024); n = np.sqrt(np.clip(1 - (u / .94) ** 2, 0, 1)); f = tiled(u * 3.2, v, 4, 5); fine = tiled(u * 9, v, 14, 6)
    light = np.clip(.16 + .62 * n * (1 - .55 * ss(-.2, 1, u)) + .34 * f + .16 * fine, 0, 1); rgb = ramp(light, [0, .3, .62, 1], [[.09, .01, .13], [.30, .06, .40], [.60, .16, .62], [.96, .50, .82]])
    rim = ss(.50, .93, u) * .95 + ss(-.72, -.95, u) * .5; vein = line(f - .05, .035) * .6; k = np.clip(rim + vein * n, 0, 1)[..., None]; save('demon_arm', rgb * (1 - k) + np.array([1, .27, .46]) * k, ss(.98, .90, abs(u)))
@picture
def scales():  # snakes: grey, bright where the light falls
    u, v = rope(256, 512); a = np.arcsin(np.clip(u / .96, -1, 1)) / (np.pi / 2); best = u * 0; x, y = a * 3.5, v * 8
    for j in range(-1, 10):  # each row lies over the next one
        cx = np.round(x - .5 * (j % 2)) + .5 * (j % 2); dx, dy = (x - cx) / .56, (y - j) / 1.55; inside = (dy > 0) & (dx * dx + np.maximum(dy - .35, 0) ** 2 * 2.3 < 1)
        r = np.sqrt(dx * dx + np.maximum(dy - .35, 0) ** 2 * 2.3); best = np.where(inside & (best == 0), .34 + .62 * ss(.1, .85, r) * (1 - ss(.86, 1, r)) + .1 * (1 - abs(dx)), best) if j % 1 == 0 else best
    n = np.sqrt(np.clip(1 - u * u, 0, 1)); white('scales', ss(.99, .93, abs(u)), np.clip((best * .95 + .05) * (.30 + .78 * n) + .30 * line(u + .35, .22) * best, 0, 1))
@picture
def hell_chain():
    u, v = rope(256, 512); hot = u * 0; rgb = np.zeros((*u.shape, 3)); a = u * 0
    def metal(d, w):  # d: distance to the middle line of the bar
        nonlocal rgb, a; z = np.sqrt(np.clip(1 - (d / w) ** 2, 0, 1)); m = ss(w, w * .9, d); tone = np.clip(.12 + .5 * z + .22 * fbm(u * 6, v * 24, 7), 0, 1) - .25 * (u > .1)
        c = ramp(np.clip(tone, 0, 1), [0, .5, 1], [[.10, .03, .05], [.36, .20, .24], [.95, .72, .70]]); c = c * (1 - .75 * line(d - w * .85, w * .22)[..., None]) + np.array([1, .16, .10]) * .75 * line(d - w * .85, w * .22)[..., None]; rgb = rgb * (1 - m[..., None]) + c * m[..., None]; a = np.maximum(a, m)
    for c in (0, 1): y = (v - c) * 2; q = np.hypot(np.maximum(abs(u) - .24, 0), np.maximum(abs(y) - .34, 0) * 1.); s = np.maximum(abs(u) - .24, 0) + 0; ring = abs(np.hypot(np.maximum(abs(u) - .02, 0), np.maximum(abs(y) - .30, 0)) - .42); metal(ring, .15)
    y = (v - .5) * 2; metal(np.hypot(u, np.maximum(abs(y) - .56, 0)), .19); glow = soft(np.vstack([a] * 3), 14)[512:1024]
    save('hell_chain', np.where(a[..., None] > .02, rgb, np.array([1, .12, .06])), np.clip(np.maximum(a, glow * .5), 0, 1) * ss(1, .9, abs(u)))
@picture
def thorn_vine():
    u, v = rope(256, 512); rgb = np.zeros((*u.shape, 3)); a = u * 0
    for s in (1, -1):
        c = .26 * s * np.sin(v * TAU * 2); front = np.cos(v * TAU * 2) * s > 0; d = abs(u - c) / .27; z = np.sqrt(np.clip(1 - d * d, 0, 1)); tone = np.clip(.15 + .6 * z + .25 * tiled(u * 5, v, 8, 8) - .2 * ss(-.2, 1, (u - c) / .27), 0, 1)
        m = ss(1, .9, d) * np.where(front | (a < .5), 1, 0); col = ramp(tone, [0, .5, 1], [[.05, .09, .03], [.24, .36, .10], [.68, .80, .32]]); rgb = rgb * (1 - m[..., None]) + col * m[..., None]; a = np.maximum(a, ss(1, .9, d))
    for i in range(8):
        s, y0 = (1 if i % 2 else -1), (i + .5) / 8; y = ((v - y0 + .5) % 1 - .5) * 8; base = .30; q = (s * u - base) / .6; m = ss(.02, -.02, abs(y + q * .5) - .42 * np.clip(1 - q, 0, 1) ** 1.3) * (q > -.2) * (q < 1); rgb = rgb * (1 - m[..., None]) + ramp(np.clip(q, 0, 1), [0, 1], [[.3, .42, .1], [.93, 1, .55]]) * m[..., None]; a = np.maximum(a, m)
    save('thorn_vine', rgb, a)


# Moving pictures, 4 x 4 ---------------------------------------------------------------------------------
@picture
def smoke_4x4():
    X, Y, R, _ = grid(384); r = np.random.default_rng(3); P = [(r.uniform(0, TAU), r.uniform(.1, 1) ** .6, r.uniform(-1, 1), r.uniform(.24, .44), r.uniform(0, 1)) for _ in range(40)]; frames = []
    for f in range(16):
        t = f / 15; S = .30 + .34 * (1 - (1 - t) ** 2); wx, wy = X + noise(X * 4 + 3, Y * 4 - t * 2, 30) * .07, Y + noise(X * 4 + 40, Y * 4 - t * 2, 31) * .07; depth, nx, ny = np.full(X.shape, -9.), X * 0, X * 0
        for a, d, z0, s, tn in P:
            cx, cy = np.cos(a + t * .7) * d * S, np.sin(a + t * .7) * d * S + t * t * .06; rr = s * (.45 + .7 * S / .64); q = rr * rr - (wx - cx) ** 2 - (wy - cy) ** 2; z = z0 * S + np.sqrt(np.maximum(q, 0)); m = (q > 0) & (z > depth); depth = np.where(m, z, depth); nx = np.where(m, (wx - cx) / rr, nx); ny = np.where(m, (wy - cy) / rr, ny)
        tone = np.clip(.60 + .34 * ny - .16 * nx + fbm(X * 4 + 7, Y * 4 - t * 1.5, 50) * .26, .1, 1); erode = fbm(X * 3 + 60, Y * 3 - t, 70) * .5 + .5; a = (depth > -5) * ss(t * 1.05 - .3, t * 1.05 + .16, erode)
        a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 6) * ss(.99, .72, R) * (1 - .5 * t); tone = cv2.GaussianBlur(tone.astype(np.float32), (0, 0), 2.2); im = cv2.resize(np.dstack([tone, a]).astype(np.float32), (256, 256), interpolation=cv2.INTER_AREA); frames.append((np.dstack([im[..., 0]] * 3), im[..., 1]))
    book('smoke_4x4', frames)
@picture
def splash_4x4():  # water thrown up, hanging in the air, falling as drops
    n = 256; X, Y, R, _ = grid(n); r = np.random.default_rng(6); D = []
    for i in range(110): a = r.normal(0, .62); v = r.uniform(.6, 1.9) * (1.15 - .35 * abs(a)); D.append((np.sin(a) * v * .75, np.cos(a) * v * 1.12, r.uniform(.035, .11) * (1.25 - .3 * v), r.uniform(0, .12), r.uniform(-.12, .12)))
    frames = []
    for f in range(16):
        t = .06 + f / 15 * 1.02; field, gx, gy = X * 0, X * 0, X * 0
        for vx, vy, s, wait, x0 in D:
            q = max(t - wait, 0.) * 1.05; cx, cy, dx, dy = x0 + vx * q, -.78 + vy * q - 1.55 * q * q, vx, vy - 3.1 * q
            if cy < -1.1: continue
            sp = np.hypot(dx, dy) + 1e-6; ax, ay = dx / sp, dy / sp; long = 1 + .9 * min(sp, 1.6) * (1 - .45 * t); u, w = (X - cx) * ax + (Y - cy) * ay, -(X - cx) * ay + (Y - cy) * ax; rr = s * (1 - .52 * t); e = np.exp(-((u / long) ** 2 + w * w) / (rr * rr) * 1.4); field += e; gx += e * (X - cx) / rr; gy += e * (Y - cy) / rr
        base = np.exp(-((X / (.42 + .3 * t)) ** 2 + ((Y + .86) / .13) ** 2)) * ss(1., .25, t) * 1.3; field += base; gx, gy = gx / np.maximum(field, .05), gy / np.maximum(field, .05)
        a = ss(.40, .56, field); rim = ss(.95, .42, field); tone = np.clip(.60 + .30 * gy - .22 * gx + .42 * rim, .25, 1) + .5 * line(np.hypot(gx + .45, gy - .5), .28); frames.append((np.dstack([np.clip(tone, 0, 1)] * 3), a * (.62 + .38 * rim) * ss(1, .94, np.maximum(abs(X), abs(Y))) * ss(1.0, .86, f / 15 * 1.0)))
    book('splash_4x4', frames)
@picture
def arc_4x4():  # lightning jumping about
    dice = np.random.default_rng(12); frames = []
    for f in range(16):
        im = np.zeros((512, 512), np.float32)
        for k in range(dice.integers(3, 6)):
            a = dice.uniform(0, TAU); b = a + dice.uniform(1.4, 3.6); r1, r2 = dice.uniform(.35, .86, 2); p = crooked(dice, (np.cos(a) * r1, np.sin(a) * r1), (np.cos(b) * r2, np.sin(b) * r2), .17); stroke(im, np.clip(p, -.93, .93), .016, .007)
            for _ in range(2): q = p[dice.integers(2, len(p) - 2)]; e = q + dice.normal(0, .22, 2); stroke(im, np.clip(crooked(dice, q, e, .07), -.95, .95), .009, .003)
        I = np.clip(im * 1.1 + soft(im, 6) * 1.5 + soft(im, 22) * 1.3, 0, 1); frames.append(shrink(np.ones((*I.shape, 3), np.float32), I))
    book('arc_4x4', frames)
def grey(name, source, low=.25, power=.75):  # an older coloured film as grey tones for any colour
    rgb, a = old(source); tone = rgb.max(-1) * .55 + rgb.mean(-1) * .45; tone = tone / np.quantile(tone[a > .3], .99); white(name, a, low + (1 - low) * np.clip(tone, 0, 1) ** power)
def light(name, source, k=1.25):  # the same for things made only of light
    rgb, a = old(source); white(name, np.clip(a * rgb.max(-1) * k, 0, 1))
@picture
def blast_4x4(): grey('blast_4x4', 'boom_fire_4x4', .12)
@picture
def flame_4x4(): grey('flame_4x4', 'dragon_fire_4x4', .2)
@picture
def wisp_4x4(): light('wisp_4x4', 'aura_energy_flipbook_4x4')
@picture
def twister_4x4(): rgb, a = old('ult_vortex_4x4'); white('twister_4x4', np.clip(a * (.16 + 1.15 * np.clip((rgb[..., 1] - .22) / .62, 0, 1) ** 1.2), 0, 1))
@picture
def swirl(): light('swirl', 'ult_galaxy', 1.3)
@picture
def slash(): light('slash', 'fx_slash')
@picture
def rune_4x4():
    dice = np.random.default_rng(9); frames = []
    P = [(-.4, .75), (.4, .75), (-.4, 0), (.4, 0), (-.4, -.75), (.4, -.75), (0, .75), (0, 0), (0, -.75)]
    for f in range(16):
        im = np.zeros((256, 256), np.float32); s = dice.choice([0, 1, 6]); stroke(im, np.array([P[s], P[{0: 4, 1: 5, 6: 8}[s]]]) * .85, .10, .10)
        for _ in range(dice.integers(2, 5)): a, b = dice.choice(9, 2, replace=False); stroke(im, np.array([P[a], P[b]]) * .85, .10, .10)
        if f % 3 == 0: cv2.circle(im, (128, 128), 52, 1., 11, cv2.LINE_AA)
        I = np.clip(im + soft(im, 9) * .8 + soft(im, 24) * .5, 0, 1); frames.append(shrink(np.ones((*I.shape, 3), np.float32), I))
    book('rune_4x4', frames)


# On the ground ------------------------------------------------------------------------------------------
@picture
def blood_pool():
    x, y, r, th = grid(1024); dice = np.random.default_rng(5); edge = .74 + .09 * noise(th * 9 / TAU, r * 0, 3, 9) + .05 * noise(th * 23 / TAU, r * 0, 4, 23); tw = th + 2.6 * np.log(np.maximum(r, .03)); f = sum(noise(tw * k / TAU, r * 3.2 - k, 10 + k, k) * w for k, w in ((5, .6), (11, .4), (23, .28)))
    d = edge - r; a = ss(-.012, .012, d); heat = np.clip(.30 + .55 * f + .5 * line(d, .06) + .16 * line(d, .16) - .42 * ss(.42, .05, r), 0, 1); rgb = ramp(heat, [0, .3, .55, .8, 1], [[.02, 0, .01], [.22, 0, .03], [.62, .02, .07], [1, .20, .20], [1, .78, .60]])
    thread = line(f, .03) * ss(0, .1, d) * ss(.08, .3, r); rgb += thread[..., None] * np.array([.9, .12, .22]) * .8; glow = np.exp(-np.maximum(-d, 0) / .055) * .75
    for i in range(46):
        t, q, s = dice.uniform(0, TAU), dice.uniform(.80, .95), dice.uniform(.004, .02); m = ss(s, s * .7, np.hypot(x - np.cos(t) * q, y - np.sin(t) * q)); a = np.maximum(a, m); rgb = rgb * (1 - m[..., None]) + np.array([.75, .05, .09]) * m[..., None]
    rgb = np.where((a < .02)[..., None], np.array([1, .10, .14]), rgb); save('blood_pool', rgb, np.maximum(a, glow) * ss(1, .93, r))
@picture
def crack_white():
    dice = np.random.default_rng(14); im = np.zeros((2048, 2048), np.float32)
    for i in range(13):
        a = i * TAU / 13 + dice.uniform(-.18, .18); R = dice.uniform(.6, .95); p = crooked(dice, (0, 0), (np.cos(a) * R, np.sin(a) * R), .07); stroke(im, p, .034, .002)
        for _ in range(4): k = dice.integers(len(p) // 5, len(p) - 3); b = a + dice.choice([-1, 1]) * dice.uniform(.4, 1.0); L = dice.uniform(.10, .26); stroke(im, crooked(dice, p[k], p[k] + np.array([np.cos(b), np.sin(b)]) * L, .02), .014 * (1 - .6 * k / len(p)), .001)
    im = cv2.resize(im, (1024, 1024), interpolation=cv2.INTER_AREA); r = grid(1024)[2]; white('crack_white', np.clip(im * 1.15 + soft(im, 8) * .8 + soft(im, 40) * .8, 0, 1) * ss(1, .9, r))
@picture
def puddle():
    x, y, r, th = grid(1024); dice = np.random.default_rng(8); e = .72 + .12 * noise(th * 7 / TAU, r * 0, 3, 7) + .05 * noise(th * 19 / TAU, r * 0, 6, 19); d = e - r; h = ss(0, .10, d); a = ss(-.008, .008, d)
    for i in range(14): t, q, s = dice.uniform(0, TAU), dice.uniform(.80, .95), dice.uniform(.012, .034); m = s - np.hypot(x - np.cos(t) * q, y - np.sin(t) * q); a = np.maximum(a, ss(-.004, .004, m)); h = np.maximum(h, ss(0, s, m))
    tone = .34 + .10 * fbm(x * 3, y * 3, 4) + .22 * line(h - .4, .25) * (h > .02) + .20 * ss(.3, 0, d)
    for i in range(38):
        t, q, s = dice.uniform(0, TAU), dice.uniform(0, .62), dice.uniform(.015, .06); cx, cy = np.cos(t) * q, np.sin(t) * q; k = np.hypot(x - cx, y - cy); tone = np.where(k < s, .40 + .3 * (k / s) ** 3, tone) + .5 * line(k - s, .005) + .9 * line(np.hypot(x - cx + s * .4, y - cy - s * .4), s * .18)
    tone += .6 * line(fbm(x * 2.2 + 5, y * 2.2, 31) - .12, .03) * h; white('puddle', a * .93, np.clip(tone, 0, 1))


# Single pictures ----------------------------------------------------------------------------------------
@picture
def claw():
    x, y, r, th = grid(512); I = x * 0
    for i, (c, L) in enumerate(((-.45, .72), (-.15, .88), (.16, .84), (.45, .66))): u = (y + .08 * i - .1) / L; q = x + .17 - c - .20 * (u * u) + .16 * u; w = .062 * np.clip(1 - u * u, 0, 1) ** .8 * (1 - .35 * u); I = np.maximum(I, ss(w, w * .55, abs(q)) * (abs(u) < 1))
    white('claw', np.clip(I + soft(I, 9) * .7 + soft(I, 26) * .5, 0, 1))
@picture
def bubble():
    x, y, r, th = grid(512); R = r / .92; rim = ss(.62, 1, R) ** 2 * (R < 1); a = .10 + .62 * rim + .3 * line(R - .97, .03); hi = line(np.hypot(x + .38, (y - .42) * 1.2), .13) + .8 * line(np.hypot(x + .20, y - .62), .05) + .6 * line(R - .82, .05) * ss(.3, .9, np.cos(th + 2.3)) + .5 * line(R - .86, .03) * ss(.8, 1, np.cos(th + .7))
    a = np.clip(a + hi, 0, 1) * ss(1, .975, R); c = np.dstack([.80 + .2 * hi + .08 * np.sin(th * 3 + R * 9), .92 + .08 * hi, np.ones_like(hi)]); save('bubble', c, a)
@picture
def feather():
    x, y, _, _ = grid(256); u = (y + .92) / 1.84; c = .16 * np.sin(u * 2.4) - .06; w = .30 * np.clip(np.sin(np.pi * np.clip((u - .16) / .84, 0, 1) ** .72), 0, 1) ** .8 + .001; d = (x - c) / w; barb = .5 + .5 * np.sin((u * 46 - abs(d) * 7)); split = ss(.0, .06, abs(((u * 5 + .3 * np.sign(d)) % 1) - .5) - .02 * abs(d))
    vane = ss(1, .82, abs(d)) * (u > .16) * (u < 1) * np.where(abs(d) > .55, split, 1); quill = line(x - c, .018) * (u > 0) * (u < .96); white('feather', np.clip(vane * (.78 + .22 * barb) + quill, 0, 1), np.clip(.72 + .2 * barb * vane + .3 * quill - .12 * (d > 0), 0, 1))
@picture
def star():
    x, y, r, th = grid(256); I = .06 / (abs(x) * 9 + abs(y) * .35 + .03) * ss(.97, .0, abs(y)) + .06 / (abs(y) * 9 + abs(x) * .35 + .03) * ss(.97, .0, abs(x)); q, w = (x + y) * .707, (x - y) * .707; I += .5 * (.03 / (abs(q) * 14 + abs(w) * 3 + .03) * ss(.5, .05, abs(w)) + .03 / (abs(w) * 14 + abs(q) * 3 + .03) * ss(.5, .05, abs(q))); white('star', np.clip(I + .5 * np.exp(-(r / .2) ** 2), 0, 1) * ss(1, .8, np.maximum(abs(x), abs(y))))
@picture
def halo():  # behind the hero of light
    x, y, r, th = grid(512); I = line(r - .50, .012) + .7 * line(r - .56, .005) + .5 * line(r - .40, .005); k = np.round(th / (TAU / 24)); q = th - k * TAU / 24; long = np.where(k % 2 == 0, .95, .76); w = .030 * np.clip((long - r) / (long - .56), 0, 1) + 1e-4; I += ss(w, w * .4, abs(r * np.sin(q))) * (r > .575) * (r < long); I += line(np.hypot(r * np.cos(q) - .45, r * np.sin(q)), .014); I = I + soft(I, 8) * .8 + soft(I, 28) * .7; white('halo', np.clip(I, 0, 1) * ss(1, .94, r))
@picture
def wasp():  # two beats of the wings, twice
    n = 256; X, Y, _, _ = grid(n); frames = []
    for f in range(4):
        up = f % 2; rgb = np.zeros((n, n, 3)); a = X * 0
        for s in (-1, 1): t = s * (.95 if up else .45); q, w = X * np.sin(t) + (Y - .15) * np.cos(t), X * np.cos(t) - (Y - .15) * np.sin(t); m = ss(1, .9, np.hypot((q - .42) / .42, w / .15)); rgb += m[..., None] * np.array([.80, 1, .75]) * .8; a = np.maximum(a, m * .6)
        for cy, rx, ry, c in ((-.30, .17, .42, 0), (.18, .16, .17, 1), (.44, .13, .12, 1)):
            m = ss(1, .92, np.hypot(X / rx, (Y - cy) / ry)); stripe = (np.sin((Y - cy) * 26) > .1) if c == 0 else X * 0 > 1; col = np.where(stripe[..., None], np.array([.80, 1, .15]), np.array([.24, .06, .34])) + .35 * line(X + rx * .4, rx * .3)[..., None]; rgb = rgb * (1 - m[..., None]) + col * m[..., None]; a = np.maximum(a, m)
        m = ss(.012, 0, abs(X) - .035 * np.clip((Y + .95) / .25, 0, 1)) * (Y < -.68) * (Y > -.95); rgb = rgb * (1 - m[..., None]) + np.array([.95, 1, .7]) * m[..., None]; a = np.maximum(a, m); frames.append((rgb, a))
    save('wasp', *(np.vstack([np.hstack([frames[0][k], frames[1][k]]), np.hstack([frames[2][k], frames[3][k]])]) for k in (0, 1)))


# The eclipse --------------------------------------------------------------------------------------------
@picture
def eclipse():
    x, y, r, th = grid(1024); f = sum(noise(th * k / TAU, r * 2.2 - k, 10 + k, k) * w for k, w in ((9, .5), (21, .4), (47, .3))); R = .46; d = r - R
    ring = line(d - .035, .040) * 1.5 + np.exp(-np.maximum(d - .03, 0) / .055) * (d > 0) * .9; cor = np.exp(-np.maximum(d, 0) / (.13 + .10 * f)) * (d > -.02) * .85; inner = np.exp(-np.maximum(-d, 0) / .05) * (d < 0) * .75; I = np.clip(ring + cor + inner, 0, 1)
    rgb = ramp(I, [0, .25, .55, .8, 1], [[.10, 0, .01], [.70, .02, .03], [1, .28, .06], [1, .78, .30], [1, 1, .88]]); disc = ss(.0, -.06, d); save('eclipse', rgb * (1 - .55 * (disc * (1 - inner))[..., None]), np.clip(np.maximum(I * 1.1, disc), 0, 1) * ss(1, .84, r))
@picture
def rift():  # the sky is torn open round the eclipse
    n = 1024; L = [(-.10, 1.05), (-.30, .74), (-.12, .68), (-.86, .44), (-.34, .40), (-.24, .22), (-.98, -.10), (-.44, -.05), (-.70, -.34), (-.24, -.22), (-.08, -.58), (-.05, -1.05)]; Rr = [(.05, -1.05), (.05, -.60), (.20, -.24), (.80, -.40), (.36, -.10), (.96, .06), (.28, .20), (.38, .36), (.92, .50), (.22, .52), (.40, .78), (.14, 1.05)]
    x, y, r, th = grid(n); pts = np.array(L + Rr); m = np.zeros((n, n), np.uint8); q = np.column_stack([(pts[:, 0] + 1) / 2, (1 - pts[:, 1]) / 2]) * n; cv2.fillPoly(m, [q.round().astype(np.int32)], 1)
    wx, wy = fbm(x * 5, y * 5, 60) * 26 + fbm(x * 17, y * 17, 66) * 9, fbm(x * 5 + 30, y * 5, 61) * 26; gx, gy = np.meshgrid(np.arange(n, dtype=np.float32), np.arange(n, dtype=np.float32)); m = (cv2.remap(m * 1., gx + wx.astype(np.float32), gy + wy.astype(np.float32), cv2.INTER_LINEAR) > .5).astype(np.uint8)
    di, do = cv2.distanceTransform(m, cv2.DIST_L2, 5) / n * 2, cv2.distanceTransform(1 - m, cv2.DIST_L2, 5) / n * 2; heat = np.clip(np.where(m > 0, np.exp(-di / .030) * 1.1 + .35 * np.exp(-di / .10), np.exp(-do / .012)) + .15 * fbm(x * 9, y * 9, 70), 0, 1) * np.where(m > 0, 1, ss(.10, 0, do))
    neb = np.clip(.4 + fbm(x * 3, y * 3, 80) * .9, 0, 1); inside = ramp(neb, [0, .5, 1], [[.02, 0, .05], [.16, .02, .16], [.46, .06, .20]]) + ((np.random.default_rng(3).random((n, n)) > .9988) * 1.)[..., None] * .9
    rgb = ramp(heat, [0, .3, .6, .85, 1], [[.35, 0, .03], [.95, .08, .06], [1, .42, .16], [1, .82, .50], [1, 1, .92]]); k = np.where(m > 0, ss(.05, .5, heat), 1)[..., None]; far = ss(1, .82, np.maximum(abs(x), abs(y) * .98)); save('rift', inside * (1 - k) + rgb * k, np.clip(np.where(m > 0, .94, heat * 1.1), 0, 1) * far)
@picture
def black_hole():
    x, y, r, th = grid(1024); tw = th + 2.1 * np.log(np.maximum(r, .05)); f = sum(noise(tw * k / TAU, r * 2.6 - k, 30 + k, k) * w for k, w in ((3, .7), (7, .5), (15, .35), (33, .22))); d = r - .36
    heat = np.clip((.62 + .62 * f) * ss(1.05, .4, r) + 1.1 * np.exp(-np.maximum(d, 0) / .035) * (d > 0) + .35 * np.exp(-np.maximum(d, 0) / .14), 0, 1) * (d > -.03); rgb = ramp(heat, [0, .3, .6, .85, 1], [[.08, 0, .01], [.45, .01, .03], [.92, .07, .07], [1, .30, .26], [1, .85, .72]]); hole = ss(.0, -.035, d); save('black_hole', rgb * (1 - hole[..., None]), np.clip(np.maximum(hole, np.clip(heat * 1.6, 0, 1) * ss(1, .66, r)), 0, 1))
@picture
def which_way():  # only for finding out how Studio turns a picture
    im = np.full((256, 256, 3), 70, np.uint8); im[:128, :128] = (40, 40, 220); im[:128, 128:] = (40, 200, 40); im[128:, :128] = (220, 80, 40); cv2.putText(im, 'F', (72, 200), cv2.FONT_HERSHEY_SIMPLEX, 6, (255, 255, 255), 18); cv2.imwrite(f'{OUT}/which_way.png', im)


# Magic circles ------------------------------------------------------------------------------------------
def seal(kind, seed, colours, draw):
    x, y, r, th = grid(1024); dice = np.random.default_rng(seed); ring = lambda R, w, b=1: line(r - R, w) * b
    def poly(n, R, w, rot=0, b=1): k = TAU / n; a = (th - rot + k / 2) % k - k / 2; return line(r * np.cos(a) - R * np.cos(k / 2), w) * b * (r < R * 1.02)
    def star(n, step, R, w, rot=0, b=1):  # n points, joined over `step`
        out = r * 0
        for i in range(n):
            p, q = (np.array((np.cos(rot + TAU * j / n), np.sin(rot + TAU * j / n))) * R for j in (i, i + step)); d = q - p; t = np.clip(((x - p[0]) * d[0] + (y - p[1]) * d[1]) / (d @ d), 0, 1); out = np.maximum(out, line(np.hypot(x - p[0] - t * d[0], y - p[1] - t * d[1]), w))
        return out * b
    def glyphs(n, R, h, b=.9):
        k = TAU / n; i = np.floor(th / k).astype(int) % n; u = ((th / k) % 1 - .5) * k * R / h * 2; v = (r - R) / h * 2; out = r * 0; G = dice.random((n, 7)) > .42; G[:, 0] |= ~G.any(1); D = .13
        for j, (x0, y0, x1, y1) in enumerate([(-.5, -.9, -.5, .9), (.5, -.9, .5, .9), (-.5, .9, .5, .2), (-.5, -.1, .5, .9), (-.5, -.9, .5, -.2), (0, -.9, 0, .9), (-.5, .1, .5, .1)]): t = np.clip(((u - x0) * (x1 - x0) + (v - y0) * (y1 - y0)) / ((x1 - x0) ** 2 + (y1 - y0) ** 2), 0, 1); out = np.maximum(out, G[i, j] * ss(D * 1.4, D * .6, np.hypot(u - x0 - (x1 - x0) * t, v - y0 - (y1 - y0) * t)))
        return out * b
    def every(n, rot=0): k = np.round((th - rot) / (TAU / n)) * (TAU / n) + rot; return r * np.cos(th - k), r * np.sin(th - k)  # along and across the nearest of n spokes
    I = np.clip(draw(x, y, r, th, ring, poly, star, glyphs, every), 0, 1.2); G = I * .9 + soft(I, 7) * .55 + soft(I, 30) * .7; v = np.clip(G, 0, 1); save('circle_' + kind, ramp(v, [0, .35, .7, 1], colours), np.clip(G * 1.15, 0, 1) * ss(1, .955, r))
@picture
def circle_demon():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):
        I = ring(.95, .006) + ring(.765, .006) + ring(.74, .003, .7) + glyphs(26, .855, .09) + star(5, 2, .74, .008, -np.pi / 2) + ring(.30, .006) + ring(.275, .003, .6)
        u, w = every(5, -np.pi / 2); I += line(np.hypot(u - .74, w) - .055, .005) + ss(.03, .02, np.hypot(u - .74, w)); u, w = every(10, np.pi / 10); I += ss(.004, -.004, abs(w) - .045 * np.clip(1 - (u - .95) / .05, 0, 1) * (u > .765) * np.clip((.90 - u) / .13, 0, 1) * 0)
        e = np.hypot(x / .22, y / (.105 * np.sqrt(np.clip(1 - (x / .23) ** 2, .0, 1)) + 1e-3)); lid = abs(abs(y) - .115 * np.clip(1 - (x / .23) ** 2, 0, 1)); return I + line(lid, .007) * (abs(x) < .23) + ss(.012, .0, np.hypot(x * 2.6, y) - .085) * (r < .12) + line(r - .115, .005) * (abs(y) < .1)
    seal('demon', 31, [[.30, 0, .04], [.86, .03, .12], [1, .30, .34], [1, .88, .82]], draw)
@picture
def circle_bolt():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):
        I = ring(.95, .007) + ring(.79, .004, .8) + glyphs(20, .87, .085) + poly(6, .79, .006, np.pi / 6) + poly(6, .52, .006) + ring(.25, .006)
        u, w = every(6, np.pi / 6); z = np.interp(u, [.25, .42, .40, .60, .58, .79], [0, .055, .055, -.04, -.04, 0]); I += line(w - np.interp(u, [.25, .40, .46, .60, .66, .79], [0, .06, -.045, .045, -.05, 0]), .010) * (u > .25) * (u < .79)
        u, w = every(6); I += ss(.005, -.005, abs(w) - .032 * np.clip(1 - abs(u - .64) / .12, 0, 1)); b = np.array([(.03, .19), (-.09, -.02), (-.015, -.02), (-.04, -.19), (.09, .035), (.012, .035)]); m = np.zeros(x.shape, np.uint8); cv2.fillPoly(m, [(np.column_stack([(b[:, 0] + 1) / 2, (1 - b[:, 1]) / 2]) * 1024).round().astype(np.int32)], 1); return I + m
    seal('bolt', 32, [[.40, .20, 0], [1, .66, .03], [1, .90, .30], [1, 1, .86]], draw)
@picture
def circle_water():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):
        I = ring(.95, .006) + glyphs(24, .865, .07, .75); 
        for R, n, h, b in ((.77, 12, .022, 1), (.70, 12, .022, .7), (.46, 8, .03, 1), (.40, 8, .03, .6)): I += line(r - R - h * np.sin(th * n + (R < .6)), .006) * b
        u, w = every(6, np.pi / 2); I += line(np.hypot(w, np.where(u < .57, u - .57, (u - .57) * .62)) - .045 * np.clip(1 - (u - .57) / .12, .0, 1) ** .6, .006) * (u < .69) * (u > .5)
        sp = (th * 3 / TAU - 1.1 * np.log(np.maximum(r, .02))) % 1; I += line(sp - .5, .07) * ss(.36, .30, r) * ss(.04, .10, r) * .9; return I + ring(.345, .005)
    seal('water', 33, [[0, .10, .50], [.03, .42, .95], [.30, .84, 1], [.90, 1, 1]], draw)
@picture
def circle_earth():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):
        I = poly(8, .97, .009, np.pi / 8) + poly(8, .80, .006, np.pi / 8) + glyphs(16, .845, .095) + poly(4, .74, .008) + poly(4, .74, .008, np.pi / 4) + poly(4, .36, .007, np.pi / 4)
        u, w = every(4, np.pi / 4); I += line(np.maximum(abs(u - .57), abs(w)) - .055, .006) + ss(.03, .022, np.maximum(abs(u - .57), abs(w))); u, w = every(4); I += line(np.maximum(abs(w) * .87 + (u - .60) * .5, -(u - .60)) - .035, .006)
        m = np.minimum(abs(y - .16 + abs(x + .0) * 1.35), 9); I += line((y + .13) + 0 * x, .008) * (abs(x) < .205) + line((y - .15 + abs(x) * 1.36) * .6, .008) * (y > -.13) * (y < .16) + line((y - .045 + abs(x - .0) * 0 - abs(((x * 14) % 2) - 1) * .04), .006) * (abs(x) < .07); return I
    seal('earth', 34, [[.26, .12, .02], [.80, .44, .08], [1, .74, .30], [1, .97, .80]], draw)
@picture
def circle_wind():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):
        I = ring(.95, .005) + ring(.925, .003, .6) + glyphs(30, .86, .055, .7) + ring(.79, .004, .8)
        for k in range(3):
            a = np.pi / 2 + k * TAU / 3; cx, cy = np.cos(a) * .36, np.sin(a) * .36; q, t = np.hypot(x - cx, y - cy), np.arctan2(y - cy, x - cx); s = ((t - a) / TAU + 2.2 * np.sqrt(q / .36)) % 1; I += line((np.minimum(s, 1 - s)) * q ** .5 * .5, .011) * ss(.36, .33, q) * ss(.02, .05, q)
        for k in range(12): a = k * TAU / 12; d = (th - a) % TAU; R = .62 + .16 * ss(0, .9, d); I += line(r - R, .006) * (d < .9) * ss(0, .3, d) * ss(.9, .7, d) * .9
        return I
    seal('wind', 35, [[0, .30, .30], [.16, .80, .68], [.62, 1, .88], [1, 1, 1]], draw)
@picture
def circle_light():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):
        I = ring(.95, .008) + ring(.915, .003, .7) + glyphs(24, .855, .07, .8) + ring(.79, .005) + star(12, 5, .79, .0045, 0, .8) + ring(.42, .007) + ring(.385, .003, .7); u, w = every(12); I += ss(.004, -.004, abs(w) - .028 * np.clip((.60 - u) / .18, 0, 1)) * (u > .42)
        u, w = every(8, np.pi / 8); I += ss(.004, -.004, abs(w) - .05 * np.clip(1 - abs(u - .16) / .15, 0, 1) ** 1.3) * .95 + ss(.055, .045, r); return I + line(np.hypot(*(lambda q: (q[0] - .69, q[1]))(every(12, np.pi / 12))) - .028, .005)
    seal('light', 36, [[.45, .25, .02], [1, .72, .18], [1, .93, .55], [1, 1, .95]], draw)
@picture
def circle_poison():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):  # the snake that bites its tail
        a = (th - np.pi / 2) % TAU / TAU; body = .055 * ss(0, .25, a) * ss(1.02, .96, a) + .022 * ss(.93, .965, a) * ss(1, .985, a); d = abs(r - .80); I = line(d - body, .006) * (a > .03) + (d < body) * (abs(((a * 74 + d * 9) % 1) - .5) < .11) * .75 + (d < body * .98) * .16; I += ring(.95, .004, .8) + glyphs(28, .905, .05, .6) + ring(.68, .004, .7) + star(3, 1, .68, .007, np.pi / 2) + star(3, 1, .68, .007, -np.pi / 2) + ring(.34, .006)
        u, w = every(6); I += line(np.hypot(u - .50, w) - .04, .005) + ss(.018, .01, np.hypot(u - .50, w)); skull = line(np.hypot(x / 1.0, (y - .05)) - .15, .008) * (y > -.045) + ss(.01, 0, np.hypot(abs(x) - .06, (y - .04) * .9) - .042) + line(abs(x) - .085, .008) * (y < -.04) * (y > -.15) + line(y + .15, .007) * (abs(x) < .09) + line(abs(x) - .03, .006) * (y < -.09) * (y > -.15); return I + skull
    seal('poison', 37, [[.05, .16, .02], [.32, .78, .06], [.74, 1, .24], [.98, 1, .86]], draw)
@picture
def circle_titan():
    def draw(x, y, r, th, ring, poly, star, glyphs, every):
        I = ring(.96, .010) + ring(.92, .004, .7) + glyphs(36, .86, .08) + ring(.79, .007) + star(9, 4, .79, .006, np.pi / 2) + ring(.33, .016, 1) + .5 * ring(.36, .05); u, w = every(9, np.pi / 2); I += ss(.004, -.004, abs(w) - .055 * np.clip((.74 - u) / .30, 0, 1) ** 1.6) * (u > .44) * .9; saw = .33 + .07 * abs(((th * 27 / TAU) % 1) - .5) * 2; return I + line(r - saw - .02, .004) * .8
    seal('titan', 38, [[.35, 0, .06], [.95, .04, .22], [1, .38, .44], [1, .95, .85]], draw)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); names = sys.argv[2:] or list(MADE)
    def make(n): MADE[n](); return n
    with Pool(4) as pool:
        jobs = [(n, pool.apply_async(MADE[n])) for n in names]
        for n, j in jobs:
            try: j.get(); print(n, end=' ', flush=True)
            except Exception as e: print(f'\n{n} FAILED: {type(e).__name__}: {e}')
    print()
