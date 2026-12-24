"""Pictures of the demon, painted with numbers: the tails on his back (red flesh, burning veins, scales towards a dark point), an arm of the abyss, a burning print of a hand, a burning thread, what is behind the gates,
black water, a wood of arms, a flake of ash, the horizon of the abyss. Usage: fiend_textures.py OUT_DIR"""
import sys, math
import numpy as np, cv2
from scipy.ndimage import gaussian_filter, gaussian_filter1d
OUT = sys.argv[1]; r = np.random.default_rng(666); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda x: (x - x.mean()) / x.std()
C = lambda *c: np.array(c, float)
def mix(a, b, k): k = np.asarray(k)[..., None]; return a * (1 - k) + b * k
def save(name, rgb, a=None):
    rgb = np.broadcast_to(rgb, (a if a is not None else rgb[..., 0]).shape + (3,)); im = rgb[..., ::-1] if a is None else np.dstack([rgb[..., ::-1], a])
    cv2.imwrite(f'{OUT}/{name}.png', (np.clip(im, 0, 1) * 255).round().astype(np.uint8))
def line(im, p, wide, light=1.): cv2.polylines(im, [np.round(np.array(p) * 16).astype(np.int32)], False, light, max(int(round(wide)), 1), cv2.LINE_AA, 4)
def roots(im, p, a, long, wide, bend=.3, fork=.4, step=26, deep=0):  # veins that branch
    while long > 0:
        a += r.normal(0, bend); q = p + C(math.cos(a), math.sin(a)) * step * r.uniform(.6, 1.3); line(im, [p, q], wide)
        if deep < 2 and r.random() < fork: roots(im, q, a + r.choice([-1, 1]) * r.uniform(.4, .9), long * r.uniform(.25, .5), wide * .65, bend, fork, step, deep + 1)
        p = q; long -= step; wide = max(wide * .96, 1.)

DARK, SHADE, FLESH, LIGHT, HOT = C(.13, .01, .06), C(.33, .035, .06), C(.62, .1, .11), C(.86, .22, .19), C(1, .42, .34)
def limb(name, half, tip):  # flesh along y; half(v): half its width at 0 (root) .. 1 (point)
    H, W = 1024, 256; v = np.linspace(0, 1, H)[:, None]; x = (np.arange(W) + .5) / W * 2 - 1; w = half(v); u = x[None] / np.maximum(w, 1e-3); a = ss(1.02, .9, np.abs(u)) * (w > .012)
    n = norm(gaussian_filter(r.normal(size=(H, W)), (30, 7))); fine = norm(gaussian_filter(r.normal(size=(H, W)), 2.2)); fold = np.sin(u * 2.2 + 1.3 * np.sin(v * 7) + .5 * n)
    c = mix(FLESH, LIGHT, ss(.1, .75, fold) * .5); c = mix(c, SHADE, ss(-.05, -.6, fold) * .8); c = mix(c, DARK, ss(.35, .98, u + .25 * np.sin(v * 9)) * .75); c *= (1 + .07 * fine + .08 * n)[..., None]  # light from one side, painted shadows with soft edges
    veins = np.zeros((H, W), np.float32)
    for k in range(4): roots(veins, C(W * r.uniform(.38, .62), H * (.02 + .16 * k)), math.pi / 2, H * r.uniform(.4, .62), 3.4, .24, .2)
    veins *= 1 - ss(tip - .16, tip + .04, v)
    s = 26.; row = (v * H / (s * .62)).astype(float); px = u * 3.4; best = np.full((H, W), 9.); near = np.zeros((H, W))  # scales: every point belongs to the nearest one of a shifted grid, seen round a body
    for dy in (0, 1):
        ry = np.floor(row) + dy; cx = np.round(px - (ry % 2) * .5) + (ry % 2) * .5; d = np.hypot((px - cx) * 1.1, (row - ry) * .62); near = np.where(d < best, (row - ry), near); best = np.minimum(best, d)
    scale = ss(tip - .1, tip + .08, v + .05 * n) * ss(1, .8, v) * .95; edge = ss(.4, .58, best); c = mix(c, c * .34, scale * edge); c = mix(c, LIGHT, scale * (1 - edge) * ss(.0, -.5, near) * .4)
    if tip < 1: c = mix(c, DARK, ss(tip + .02, .97, v) * .62 * np.ones_like(u))
    glow = gaussian_filter(veins, 6); c = mix(c, HOT, np.clip(veins * .9 + glow * .5, 0, 1)); rim = ss(.8, .97, np.abs(u)); c = mix(c, C(.1, .005, .04), rim * .72); save(name, c, a)
limb('fiend_tail', lambda v: (.2 + .62 * ss(0, .42, v)) * ss(1.0, .62, v) ** .8 * (1 - .06 * np.sin(v * 21)) + .0, .6)
limb('fiend_arm', lambda v: .56 + .22 * ss(.35, 0, v) + .06 * np.sin(v * 14) - .1 * ss(.5, 1, v), 1.4)

# a print of a hand that burns
S = 2; N = 512 * S; im = np.zeros((N, N), np.float32); P = lambda x, y: C(N * (.5 + x), N * (.5 - y))
pad = np.array([P(x, y) for x, y in ((-.15, -.3), (-.19, -.12), (-.18, .03), (-.05, .07), (.1, .05), (.17, -.02), (.14, -.2), (.05, -.32))]); cv2.fillPoly(im, [pad.astype(np.int32)], .8, cv2.LINE_AA)
for a, l, b in ((-.42, .33, (-.15, .03)), (-.14, .4, (-.06, .07)), (.08, .39, (.04, .07)), (.34, .3, (.13, .03)), (-1.15, .25, (-.17, -.15))):
    d = C(math.sin(a), math.cos(a)); q = C(*b)
    for s0, s1, w in ((.06, .4, .062), (.47, .7, .055), (.76, .98, .05)): line(im, [P(*(q + d * l * s0)), P(*(q + d * l * s1))], w * N, .95)
im = cv2.resize(im, (512, 512), interpolation=cv2.INTER_AREA); im = gaussian_filter(im, 2.5); n = norm(gaussian_filter(r.normal(size=(512, 512)), 7)); fine = norm(gaussian_filter(r.normal(size=(512, 512)), 2)); burnt = np.clip(im - .3 * ss(.3, 1.8, n) - .16 * ss(.4, 2, fine), 0, 1); g = gaussian_filter(burnt, 13)
drip = np.zeros((512, 512), np.float32)
for i in range(9): x = r.uniform(140, 350); y = r.uniform(300, 400); line(drip, [(x, y), (x + r.normal(0, 3), y + r.uniform(30, 100))], r.uniform(2, 6), .8)
k = np.clip(burnt + gaussian_filter(drip, 1.5) * .8, 0, 1); save('fiend_print', mix(C(.85, .06, .07), C(1, .62, .42), ss(.45, 1, k)), np.clip(k * 1.05 + g * .5, 0, 1))

# a burning thread, twisted, closes along its length
H, W = 1024, 128; y = np.arange(H) / H; im = np.zeros((H, W)); x = np.arange(W)
for ph, amp, wid in ((0, 13, 3.), (2.1, 13, 3.), (4.2, 13, 2.4), (1, 24, 1.3), (3.6, 30, 1.)):
    c = W / 2 + amp * np.sin(TAU * y * 6 + ph) + 3 * np.sin(TAU * y * 17 + ph); im = np.maximum(im, np.exp(-((x[None] - c[:, None]) / wid) ** 2) * (1 if amp < 20 else .7 * ss(.1, .6, np.sin(TAU * y * 5 + ph))[:, None]))
g = gaussian_filter(im, (8, 8), mode=('wrap', 'constant')); u = np.abs(x / W * 2 - 1); save('fiend_thread', mix(C(1, .1, .1), C(1, .8, .62), ss(.4, 1, im)), np.clip(im + g * 1.1, 0, 1) * ss(1, .75, u)[None])

# behind the gates: smoke that is drawn into a black slit, red only where it tears; the edge fades
N = 1024; yy, xx = np.mgrid[0:N, 0:N] / N * 2 - 1; d = np.hypot(xx * 1.5, yy); an = np.arctan2(yy, xx * 1.5); warp = norm(gaussian_filter(r.normal(size=(N, N)), 34)); q = np.zeros((N, N))
for k, w in ((3, 1.), (5, .7), (9, .45), (17, .28)): q += w * np.sin(an * k + 7 * np.log(d + .12) * (1 + k * .13) + warp * (1.1 + .1 * k) + k)
q = norm(q); c = mix(C(.02, .0, .025), C(.28, .015, .06), ss(-.3, 1.2, q)); c = mix(c, C(.78, .08, .08), ss(1.0, 2.0, q) * ss(.1, .6, d)); c = mix(c, C(1, .5, .32), ss(1.75, 2.5, q) * ss(.2, .7, d)); c *= ss(.02, .55, d)[..., None]
save('fiend_rift', c, ss(.95, .76, np.hypot(xx, yy) + .035 * warp) * ss(1, .93, np.maximum(abs(xx), abs(yy))))

# black water: long soft light on slow waves, a torn red edge where it eats the floor
f = norm(gaussian_filter(r.normal(size=(N, N)), (5, 26)) + .8 * gaussian_filter(r.normal(size=(N, N)), (13, 60)) * 2.6); e = np.hypot(xx, yy) + .05 * norm(gaussian_filter(r.normal(size=(N, N)), 22)) + .018 * norm(gaussian_filter(r.normal(size=(N, N)), 6)); a = ss(.93, .9, e)
fing = norm(gaussian_filter(r.normal(size=(N, N)), 9)); c = mix(C(.018, .008, .02), C(.17, .03, .06), ss(.3, 2.2, f)); c = mix(c, C(.62, .1, .11), ss(1.9, 3.2, f)); rim = np.exp(-((e - .885) / .022) ** 2); c = mix(c, C(.95, .16, .12), np.clip(rim * (.75 + .3 * fing), 0, 1)); save('fiend_water', c, a)
f2 = norm(gaussian_filter(r.normal(size=(N, N)), (5, 26), mode='wrap') + 2.1 * gaussian_filter(r.normal(size=(N, N)), (13, 60), mode='wrap')); save('fiend_deep', mix(mix(C(.022, .01, .024), C(.15, .028, .05), ss(.2, 2.2, f2)), C(.45, .08, .09), ss(1.9, 3.2, f2)))  # the same without an end

# a wood of arms, far away: black with a red edge; closes from side to side
H, W = 512, 2048; rgb = np.zeros((H, W, 3), np.float32); al = np.zeros((H, W), np.float32)
def arm(x, tall, lean, wide, col, light):
    q = [C(x + lean * (t ** 1.8) * tall, H + 8 - tall * t) for t in np.linspace(0, 1, 14)]; layer = np.zeros((H, W + 600), np.float32); rimm = np.zeros_like(layer); off = C(300, 0)
    for i in range(13): line(layer, [q[i] + off, q[i + 1] + off], wide * (1.35 - .7 * i / 13)); line(rimm, [q[i] + off + (wide * .42, 0), q[i + 1] + off + (wide * .34, 0)], max(wide * .16, 1))
    tip, way = q[-1], q[-1] - q[-2]; a0 = math.atan2(way[1], way[0]); cv2.ellipse(layer, tuple(int(v) for v in tip + off + way * .35), (int(wide * .75), int(wide * .52)), math.degrees(a0), 0, 360, 1., -1, cv2.LINE_AA)
    for j, s in enumerate((-.75, -.32, .02, .38, 1.15)):
        p = tip + way * .5; a = a0 + s
        for k in range(3): z = p + C(math.cos(a), math.sin(a)) * wide * (.66 - .1 * k) * (1 if j < 4 else .75); line(layer, [p + off, z + off], wide * (.3 - .07 * k)); line(rimm, [p + off + 1, z + off + 1], 1); p = z; a += (.32 if lean > 0 else -.32) * r.uniform(.3, 1.2)
    for m in (layer, rimm): m[:, W:W + 300] = np.maximum(m[:, W:W + 300], 0)
    out = [np.maximum(m[:, 300:300 + W], 0) for m in (layer, rimm)]
    for m, o in zip((layer, rimm), out): o[:, -300:] = np.maximum(o[:, -300:], m[:, :300]); o[:, :300] = np.maximum(o[:, :300], m[:, 300 + W:])
    l, rr = out; global rgb, al; rgb = rgb * (1 - l[..., None]) + col * l[..., None]; rgb = rgb * (1 - rr[..., None] * light) + C(.85, .13, .13) * rr[..., None] * light; al = np.maximum(al, l)
for row, (n, lo, hi, wid, col, light) in enumerate(((46, .5, .92, 11, C(.13, .012, .03), .35), (40, .36, .72, 14, C(.07, .008, .02), .6), (32, .2, .5, 18, C(.025, .004, .012), .9))):
    for x in (np.arange(n) + r.uniform(-.4, .4, n)) / n * W: arm(x, H * r.uniform(lo, hi), r.normal(0, .28), wid * r.uniform(.75, 1.2), col, light)
save('fiend_wood', rgb, al)

# a flake of ash that still burns at its edge
N = 256; yy, xx = np.mgrid[0:N, 0:N] / N * 2 - 1; an = np.arctan2(yy, xx); R = .5 + .2 * np.sin(an * 2 + .6) + .09 * np.sin(an * 5 + 2) + .06 * np.sin(an * 11); d = np.hypot(xx, yy) / R; a = ss(1.1, 1., d); save('fiend_ash', mix(C(.07, .02, .04), C(1, .34, .16), ss(.72, .98, d)), a)

# the horizon of the abyss: no sky, only a red breath near the ground and slow smoke
H, W = 512, 2048; z = np.linspace(1, 0, H)[:, None]; cl = norm(gaussian_filter(r.normal(size=(H, W)), (22, 90), mode=('nearest', 'wrap'))) + .5 * norm(gaussian_filter(r.normal(size=(H, W)), (8, 34), mode=('nearest', 'wrap')))
c = C(.012, .004, .016) + C(.42, .035, .05) * (np.exp(-z / .15) * (1 + .3 * cl))[..., None] + C(.12, .008, .03) * (ss(.1, 2, cl) * np.exp(-((z - .4) / .25) ** 2))[..., None]; save('fiend_far', c)
