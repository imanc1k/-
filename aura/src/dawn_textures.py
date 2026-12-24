"""Pictures of the new hero of light, painted with numbers: a shaft of light, a burning seam, golden cracks, the light a coloured window throws on a floor, a splinter, a rising sun, dark hills round the horizon,
the long shadow of a person in two pieces. Usage: dawn_textures.py OUT_DIR"""
import sys, math
import numpy as np, cv2
from scipy.ndimage import gaussian_filter, gaussian_filter1d
OUT = sys.argv[1]; r = np.random.default_rng(1224); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda x: (x - x.mean()) / x.std()
def save(name, rgb, a=None):
    rgb = np.broadcast_to(rgb, (a if a is not None else rgb[..., 0]).shape + (3,)); im = rgb[..., ::-1] if a is None else np.dstack([rgb[..., ::-1], a])
    cv2.imwrite(f'{OUT}/{name}.png', (np.clip(im, 0, 1) * 255).round().astype(np.uint8))
def poly(im, p, light): cv2.fillPoly(im, [np.round(np.array(p) * 16).astype(np.int32)], light, cv2.LINE_AA, 4)

# a shaft of light from top to bottom, white: gets its colour in the game. A hard core, fine threads beside it, dust that shines in it; closes on itself along its length
H, W = 1024, 256; u = (np.arange(W) + .5) / W * 2 - 1; threads = norm(gaussian_filter1d(r.normal(size=W), 1.6)); streak = norm(gaussian_filter(r.normal(size=(H, W)), (60, 1.4), mode='wrap'))
core = np.exp(-(np.abs(u) / .16) ** 4); body = np.exp(-(np.abs(u) / .42) ** 3) * (.42 + .1 * threads); a = np.clip(core + body * (1 + .22 * streak) + .16 * np.exp(-(np.abs(u) / .7) ** 4), 0, 1) * ss(0, .16, 1 - np.abs(u))
save('dawn_ray', np.ones(3), np.broadcast_to(a, (H, W)))

# a line that burns in the floor: a white crack, splinters of light that stand off to both sides; closes along its length
S = 2; H, W = 1024 * S, 256 * S; im = np.zeros((H, W), np.float32); y = np.linspace(0, H, 41); x = W / 2 + np.r_[0, np.clip(np.cumsum(r.normal(0, 5 * S, 39)), -14 * S, 14 * S) * np.sin(np.linspace(0, np.pi, 39)) ** .3, 0]
for i in range(40): cv2.line(im, (int(x[i]), int(y[i])), (int(x[i + 1]), int(y[i + 1])), 1., int(7 * S * r.uniform(.7, 1.2)), cv2.LINE_AA)
for i in range(74):
    k = r.uniform(.02, .98); p = np.array([np.interp(k * H, y, x), k * H]); side = r.choice([-1, 1]); long = W * r.uniform(.06, .36) * r.uniform(.5, 1); way = np.array([side, r.uniform(-.75, .75)]); way /= np.linalg.norm(way); off = np.array([-way[1], way[0]]) * S * r.uniform(2, 6)
    layer = np.zeros_like(im); poly(layer, [p - off, p + way * long, p + off], float(r.uniform(.45, .95))); im = np.maximum(im, layer)
im = cv2.resize(im, (256, 1024), interpolation=cv2.INTER_AREA); g = gaussian_filter(im, (7, 7), mode=('wrap', 'constant')); k = np.clip(im * 1.1, 0, 1)[..., None]; a = np.clip(im + g * .75, 0, 1); u = (np.arange(256) + .5) / 256
save('dawn_seam', np.array([1., .74, .3]) * (1 - k) + np.array([1., .985, .93]) * k, a * ss(0, .08, np.minimum(u, 1 - u))[None])

# cracks that run from the middle of a pane to its edges, gold
N = 1024; im = np.zeros((N, N), np.float32)
def run(p, a, long, wide, deep=0):
    while long > 0:
        step = r.uniform(26, 70); a += r.normal(0, .22); q = p + np.array([math.cos(a), math.sin(a)]) * step; cv2.line(im, tuple(int(v * 16) for v in p), tuple(int(v * 16) for v in q), 1., max(int(round(wide)), 1), cv2.LINE_AA, 4)
        if deep < 2 and r.random() < .5: run(q, a + r.choice([-1, 1]) * r.uniform(.5, 1.2), long * r.uniform(.3, .6), wide * .6, deep + 1)
        p = q; long -= step; wide = max(wide * .9, 1.2)
for i in range(9): run(np.array([N / 2, N / 2]) + r.normal(0, 8, 2), TAU * (i + r.uniform(-.3, .3)) / 9, N * r.uniform(.34, .52), 7)
g = gaussian_filter(im, 5); k = np.clip(im, 0, 1)[..., None]; e = np.abs(np.linspace(-1, 1, N)); save('dawn_crack', np.array([1., .7, .24]) * (1 - k) + np.array([1., .95, .8]) * k, np.clip(im + g * .7, 0, 1) * ss(0, .1, 1 - e)[None] * ss(0, .1, 1 - e)[:, None])

# what a window throws on a floor: panes of coloured light with soft edges, no ring round it
HUES = np.array([(1, .3, .3), (1, .6, .24), (1, .86, .4), (.4, .9, .55), (.34, .8, 1), (.4, .5, 1), (.72, .42, 1), (1, .5, .78)]); N = 1024; rgb = np.zeros((N, N, 3), np.float32); al = np.zeros((N, N), np.float32); spokes = 13
turn = np.sort(np.linspace(0, TAU, spokes, endpoint=False) + r.uniform(-.1, .1, spokes)); far = r.uniform(.62, .97, spokes)
for i in range(spokes):
    a0, a1 = turn[i], turn[(i + 1) % spokes] + (TAU if i == spokes - 1 else 0); rows = np.r_[.05, np.sort(r.uniform(.2, .8, 2)), 1.] * far[i]
    for j in range(3):
        lo, hi = rows[j] + .012, rows[j + 1]; c = [(lo, a0 + .02 / max(lo, .1)), (hi, a0 + .02 / hi), (hi * r.uniform(.86, 1), a1 - .02 / hi), (lo, a1 - .02 / max(lo, .1))]; q = [(N / 2 * (1 + d * math.cos(t)), N / 2 * (1 + d * math.sin(t))) for d, t in c]
        m = np.zeros((N, N), np.float32); poly(m, q, 1.); m = np.clip(gaussian_filter(cv2.resize(m, (512, 512), interpolation=cv2.INTER_AREA), 1.6), 0, 1); m = cv2.resize(m, (N, N)); hue = HUES[(i * 3 + j * 5) % 8]; rgb += m[..., None] * hue; al = np.maximum(al, m * (1 - .24 * j) * r.uniform(.75, 1))
q = gaussian_filter(rgb, (22, 22, 0)); w = gaussian_filter(al, 22); base = np.where(al[..., None] > .02, rgb / np.maximum(rgb.max(-1, keepdims=True), .05), q / np.maximum(q.max(-1, keepdims=True), .05)); save('dawn_panes', base, np.clip(al * .86 + w * .3, 0, 1))

# a splinter of glass, white: hard edges, one side brighter
N = 256; im = np.zeros((N * 2, N * 2), np.float32); c = np.array([(120, 40), (400, 150), (330, 470), (90, 330)], float); mid = np.array([250, 230.])
for i, l in enumerate((.95, .55, .75, .4)): poly(im, [c[i], c[(i + 1) % 4], mid], l)
edge = np.zeros_like(im); cv2.polylines(edge, [np.int32(c)], True, 1., 6, cv2.LINE_AA); a = cv2.resize(np.maximum(im, edge), (N, N), interpolation=cv2.INTER_AREA); save('dawn_chip', np.ones(3) * np.clip(.75 + .25 * a[..., None], 0, 1), a)

# a sun just over the horizon: a heavy disc, hot at the top, layers of haze lie across its lower half; no rays, no rings
N = 1024; yy, xx = np.mgrid[0:N, 0:N] / N * 2 - 1; d = np.hypot(xx, yy); disc = ss(.625, .612, d); high = np.clip((yy / .62 + 1) / 2, 0, 1)[..., None]
col = np.array([1., .97, .86]) * (1 - high) ** 1.2 + np.array([1., .5, .16]) * (1 - (1 - high) ** 1.2); bands = norm(gaussian_filter(r.normal(size=(N, N)), (5, 120))); haze = ss(.3, 1.5, bands) * ss(-.1, .5, yy) * .55; col = col * (1 - haze[..., None]) + np.array([.62, .2, .16]) * haze[..., None]
glow = np.exp(-np.maximum(d - .6, 0) / .1) * .75 + .25 * np.exp(-np.maximum(d - .6, 0) / .22); a = np.maximum(disc, glow * ss(1, .72, d)); save('dawn_sun', col * disc[..., None] + np.array([1., .5, .18]) * (1 - disc[..., None]), a)

# the horizon all round: dark hills in four rows, over them a sky that is only bright near the ground. Closes on itself from side to side
H, W = 512, 2048; z = np.linspace(1, 0, H)[:, None]; t = np.linspace(0, TAU, W, endpoint=False); sky = np.array([.05, .045, .12]) * (1 - np.exp(-z / .16))[..., None] + np.array([.62, .25, .2]) * np.exp(-z / .16)[..., None] ; im = np.broadcast_to(sky, (H, W, 3)).copy()
cl = norm(gaussian_filter(r.normal(size=(H, W)), (3.5, 70), mode=('nearest', 'wrap'))); im += np.array([.34, .13, .13]) * (ss(.6, 2.4, cl) * np.exp(-((z - .36) / .17) ** 2))[..., None]
n = 340; sx, sy = r.integers(0, W, n), r.integers(0, int(H * .6), n); im[sy, sx] += r.uniform(.15, .8, n)[:, None]
for i, (base, tall, c) in enumerate(((.21, .05, (.26, .11, .14)), (.17, .06, (.15, .065, .1)), (.13, .06, (.08, .036, .066)), (.08, .05, (.035, .018, .035)))):
    h = sum(np.sin(t * k + r.uniform(0, 6)) / k ** .8 for k in r.integers(2, 40, 14)); h = base + tall * h / np.abs(h).max(); im = np.where((z < h[None])[..., None], np.array(c), im)
save('dawn_far', im)

# the long shadow of somebody, white (black in the game). It lies on the floor: feet at the bottom, head at the top; two pieces, cut at the shoulders
H, W = 2048, 512; im = np.zeros((H, W), np.float32); P = lambda *q: [(W / 2 + x * W, H * (1 - y)) for x, y in q]
poly(im, P((-.17, 0), (-.05, 0), (-.012, .4), (.012, .4), (.05, 0), (.17, 0), (.15, .42), (.165, .68), (.2, .76), (.08, .815), (.06, .835), (-.06, .835), (-.08, .815), (-.2, .76), (-.165, .68), (-.15, .42)), 1.)
for s in (-1, 1): poly(im, P((s * .2, .765), (s * .3, .66), (s * .33, .47), (s * .27, .465), (s * .235, .63), (s * .15, .72)), 1.)
cv2.ellipse(im, (W // 2, int(H * (1 - .905))), (int(W * .105), int(H * .078)), 0, 0, 360, 1., -1, cv2.LINE_AA)
soft = gaussian_filter(im, (9, 5)); a = np.clip(soft * (1 - .14 * np.linspace(1, 0, H)[:, None]), 0, 1); cut = int(H * .25); save('dawn_shade_a', np.ones(3), a[cut:]); save('dawn_shade_b', np.ones(3), a[:cut])
