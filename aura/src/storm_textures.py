"""Pictures of the new lightning hero, painted with numbers: thin branched bolts, scars that lightning leaves on a skin, the mark it burns into a floor, the shadow of somebody who is no longer there,
plus and minus made of sparks, a sky full of thunderclouds. Usage: storm_textures.py OUT_DIR"""
import sys
import numpy as np, cv2
from scipy.ndimage import gaussian_filter
OUT = sys.argv[1]; r = np.random.default_rng(1752); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda x: (x - x.mean()) / x.std()
noise = lambda shape, *s, mode='wrap': norm(gaussian_filter(r.normal(size=shape), s, mode=mode))
def save(name, rgb, a=None):
    rgb = np.broadcast_to(rgb, (a if a is not None else rgb[..., 0]).shape + (3,)); im = rgb[..., ::-1] if a is None else np.dstack([rgb[..., ::-1], a])
    cv2.imwrite(f'{OUT}/{name}.png', (np.clip(im, 0, 1) * 255).round().astype(np.uint8))
def line(im, p, q, wide, light=1.): cv2.line(im, tuple(int(round(v * 16)) for v in p), tuple(int(round(v * 16)) for v in q), float(light), max(int(round(wide)), 1), cv2.LINE_AA, 4)
def crooked(p, q, rough, least=5.):  # halves again and again: how lightning looks for its way
    pts = [np.array(p, float), np.array(q, float)]
    while np.linalg.norm(pts[1] - pts[0]) > least:
        out = [pts[0]]
        for a, b in zip(pts, pts[1:]):
            way = b - a; out += [(a + b) / 2 + np.array([-way[1], way[0]]) * r.normal(0, rough), b]
        pts = out
    return pts
GOLD, WHITE = np.array([1., .74, .24]), np.array([1., .985, .94])
def shine(cores, sizes=((1.1, 1.), (5, .5), (17, .28))):  # a white core, a gold edge, a little haze. cores: 0..1
    glow = [gaussian_filter(cores, s) for s, _ in sizes]; a = np.clip(glow[0] * 1.25 + glow[1] * 1.5 + glow[2] * 1.3, 0, 1)
    k = np.clip(glow[0] * 1.5, 0, 1)[..., None] ** .8; return GOLD * (1 - k) + WHITE * k, a

# a bolt from the top to the bottom of the picture: it starts and ends in the middle, thin branches leave it downwards. Three of them, they take turns
S = 2; H, W = 1024 * S, 512 * S
for name, seed in (('storm_line_a', 5), ('storm_line_b', 23), ('storm_line_c', 41)):
    r = np.random.default_rng(seed); im = np.zeros((H, W), np.float32); main = crooked((W / 2, 0), (W / 2, H), .13, 12 * S)
    main = [np.array([W / 2 + np.clip(p[0] - W / 2, -W * .3, W * .3) * ss(0, .09, min(p[1], H - p[1]) / H), p[1]]) for p in main]
    def twig(p, way, long, wide, light):
        q = p + way * long; q[0] = np.clip(q[0], W * .05, W * .95); pts = crooked(p, q, .17, 11 * S); n = len(pts) - 1
        for i in range(n):
            k = 1 - i / n; line(im, pts[i], pts[i + 1], wide * (.35 + .65 * k), light * (.25 + .75 * k))
            if wide > 1.6 * S and r.random() < .16 * k: a = r.choice([-1, 1]) * r.uniform(.4, .8); c, s = np.cos(a), np.sin(a); twig(pts[i], np.array([way[0] * c - way[1] * s, way[0] * s + way[1] * c]), long * r.uniform(.25, .5), wide * .55, light * .75)
    at = r.uniform(.05, .85, 11)
    for k in at:
        i = int(k * (len(main) - 1)); a = r.choice([-1, 1]) * r.uniform(.35, 1.05); twig(main[i], np.array([np.sin(a), np.cos(a)]), H * r.uniform(.07, .24), S * r.uniform(1.4, 3.1), r.uniform(.45, .85))
    for a, b in zip(main, main[1:]): line(im, a, b, 5.2 * S * r.uniform(.75, 1.2))
    im = cv2.resize(im, (512, 1024), interpolation=cv2.INTER_AREA); rgb, a = shine(im); u = (np.arange(512) + .5) / 512; save(name, rgb, a * ss(0, .06, np.minimum(u, 1 - u))[None])

# scars on a skin: ferns of light that run down the limb; closes on itself along its length
r = np.random.default_rng(8); H, W = 512 * S, 256 * S; im = np.zeros((H, W), np.float32)
def fern(p, a, long, wide, light, deep=0):
    p = np.array(p, float); step = 9 * S; bend = r.normal(0, .02)
    while long > 0:
        a += bend + r.normal(0, .24); q = p + np.array([np.sin(a), np.cos(a)]) * step * r.uniform(.6, 1.2)
        for dy in (-H, 0, H): line(im, p + (0, dy), q + (0, dy), wide, light)
        if deep < 3 and r.random() < (.5, .42, .25)[deep]: fern(q, a + r.choice([-1, 1]) * r.uniform(.45, .95), long * r.uniform(.25, .55), wide * .62, light * .85, deep + 1)
        p = q; long -= step; wide *= .985
for x, a, y in ((.3, .1, 0), (.62, -.06, .3), (.5, .25, .66)): fern((W * x, H * y), a, H * .6, 2.7 * S, 1.)
im = cv2.resize(im, (256, 512), interpolation=cv2.INTER_AREA); rgb, a = shine(im, ((.8, 1), (3, .4), (9, .2))); u = (np.arange(256) + .5) / 256; save('storm_scar', rgb, a * ss(0, .16, np.minimum(u, 1 - u))[None])

# what a bolt burns into the floor: a fern to all sides, no ring. White: gets its colour in the game; the soot round it is a picture of its own
r = np.random.default_rng(77); N = 1024 * S; im = np.zeros((N, N), np.float32); H = 10 ** 7
def root(p, a, long, wide, light, deep=0):
    step = 13 * S; home = a
    while long > 0:
        a += r.normal(0, .3) - .12 * (a - home); q = p + np.array([np.cos(a), np.sin(a)]) * step * r.uniform(.6, 1.3); line(im, p, q, wide, light)
        if deep < 3 and r.random() < (.46, .4, .3)[deep]: root(q, a + r.choice([-1, 1]) * r.uniform(.35, .9), long * r.uniform(.3, .62), wide * .6, light * .85, deep + 1)
        p = q; long -= step; wide *= .955
for i in range(9): root(np.array([N / 2, N / 2]) + r.normal(0, 8 * S, 2), TAU * (i + r.uniform(-.32, .32)) / 9, N * r.uniform(.34, .52), 8 * S, 1.)
y, x = (np.mgrid[:1024, :1024] + .5) / 512 - 1; rad = np.hypot(x, y); im = cv2.resize(im, (1024, 1024), interpolation=cv2.INTER_AREA)
fade = ss(1, .8, rad); a = np.clip(gaussian_filter(im, 1.) * 1.3 + .6 * gaussian_filter(im, 6), 0, 1) * fade; save('storm_burn', np.ones(3), a)
soot = np.clip(1.5 * gaussian_filter(im, 16) + .9 * gaussian_filter(im, 44) + .6 * np.exp(-(rad / .24) ** 2) , 0, 1) * (1 + .12 * noise((1024, 1024), 6, 6)) * fade; save('storm_soot', np.array([.035, .03, .035]), np.clip(soot * 1.15, 0, .94))

# plus and minus: strokes of sparks
for name, strokes in (('storm_plus', (0, 90)), ('storm_minus', (0,))):
    r = np.random.default_rng(12); n = 256 * S; im = np.zeros((n, n), np.float32)
    for a in strokes:
        w = np.array([np.cos(np.radians(a)), np.sin(np.radians(a))])
        for j in range(3):
            pts = crooked(np.array([n / 2, n / 2]) - w * n * .3, np.array([n / 2, n / 2]) + w * n * .3, .09 + .06 * j, 8 * S)
            for p, q in zip(pts, pts[1:]): line(im, p, q, S * (15, 5, 3)[j], (1, .8, .6)[j])
    im = cv2.resize(im, (256, 256), interpolation=cv2.INTER_AREA); a = np.clip(gaussian_filter(im, 1.2) * 1.2 + gaussian_filter(im, 8) * .9 + .4 * gaussian_filter(im, 22), 0, 1); k = np.clip(gaussian_filter(im, 2) * 1.2, 0, 1)[..., None]; save(name, .72 + .28 * k * np.ones(3), a)

# the shadow of somebody burnt into the floor: head away from the light, long legs, edges that fray, a pale burnt rim
r = np.random.default_rng(3); H, W = 512, 256; im = np.zeros((H, W), np.float32); P = lambda x, y: (W / 2 + x, y)
cv2.ellipse(im, (W // 2 + 3, 78), (21, 27), 0, 0, 360, 1., -1, cv2.LINE_AA)
for a, b, w in ((P(3, 100), P(2, 122), 20), (P(0, 140), P(-1, 214), 62), (P(-34, 134), P(36, 134), 24), (P(-38, 138), P(-70, 196), 19), (P(-70, 196), P(-58, 254), 16), (P(39, 138), P(76, 178), 19), (P(76, 178), P(92, 128), 15), (P(-15, 224), P(-25, 340), 28), (P(-25, 340), P(-20, 470), 21), (P(14, 224), P(27, 340), 28), (P(27, 340), P(24, 470), 21)): line(im, a, b, w)
im = gaussian_filter(im, 4) ; im = im * (1 + .1 * noise((H, W), 5, 5)) + .05 * noise((H, W), 14, 14) * ss(.02, .3, im); y = np.arange(H)[:, None] / H; solid = ss(.38, .62, im); rim = np.exp(-((im - .32) / .1) ** 2); veil = gaussian_filter(solid, 16)
save('storm_shade', (np.array([.02, .018, .022]) + rim[..., None] * np.array([.3, .25, .2]) * (1 - solid[..., None])), np.clip(solid * .97 + .5 * rim + .35 * veil, 0, 1) * ss(0, .06, np.minimum(y, 1 - y)))

# the sky all round: towers of black cloud, their edges lit from within, a pale gap over the horizon; closes on itself from left to right
r = np.random.default_rng(30); H, W = 512, 1024; y = (np.arange(H)[:, None] + .5) / H; base = np.zeros((H, W))
for k, s in enumerate((70, 34, 17, 8, 4)): base += noise((H, W), s * .72, s) * (1, .62, .4, .25, .14)[k]
bulge = 1 - np.abs(norm(base)) * .55; h = gaussian_filter(base, 2, mode='wrap') + .6 * bulge; gy = np.gradient(h, axis=0); lit = ss(.0, .09, -gy + .02) * ss(-.6, 1.2, base)
tone = .035 + .055 * ss(-1.2, 1.6, base) + .1 * lit * ss(.05, .75, y); inner = np.zeros((H, W))
for cx, cy, sx, sy, a in ((.13, .4, .07, .13, .8), (.46, .3, .05, .1, .55), (.71, .52, .09, .12, .9), (.9, .25, .05, .09, .5)):
    dx = (np.arange(W)[None] / W - cx + .5) % 1 - .5; inner += a * np.exp(-(dx / sx) ** 2 - ((y - cy) / sy) ** 2)
glow = inner * ss(-1, 1.3, base) * (.4 + .9 * lit); low = np.exp(-((y - .86) / .055) ** 2) * ss(-1.4, .6, noise((H, W), 6, 60)) * .16
rgb = tone[..., None] * np.array([.82, .92, 1.15]) + glow[..., None] * np.array([.52, .43, .3]) + low[..., None] * np.array([.9, .85, .8]); save('storm_far', rgb * ss(1.02, .9, y)[..., None])
