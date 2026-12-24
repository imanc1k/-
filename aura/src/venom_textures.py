"""Pictures of the new poison hero, painted with numbers: thick black venom, veins under a skin, the hide of a viper, a black mirror on the floor, a petal, an empty snake skin, the night of the ultimate.
Usage: venom_textures.py OUT_DIR"""
import sys
import numpy as np, cv2
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, map_coordinates
OUT = sys.argv[1]; r = np.random.default_rng(66); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda x: (x - x.mean()) / x.std()
noise = lambda shape, *s, mode='wrap': norm(gaussian_filter(r.normal(size=shape), s, mode=mode))
VENOM = [(0, 5, 3, 9), (.3, 20, 11, 32), (.52, 50, 26, 78), (.72, 112, 66, 158), (.87, 194, 160, 224), (1, 250, 244, 255)]
def ramp(k, stops=VENOM): s = np.array(stops, float); return np.dstack([np.interp(k, s[:, 0], s[:, i]) for i in (1, 2, 3)]) / 255
def save(name, rgb, a=None):
    im = rgb[..., ::-1] if a is None else np.dstack([rgb[..., ::-1], a]); cv2.imwrite(f'{OUT}/{name}.png', (np.clip(im, 0, 1) * 255).round().astype(np.uint8))
def ridges(shape, *s): return 1 - np.clip(np.abs(noise(shape, *s)) * 1.5, 0, 1)

# venom: a thick black oil, closes on itself along its length. Smooth swellings, few hard glints, a violet edge where light goes through it, drops that want to leave
H, W = 512, 256; y, x = np.mgrid[:H, :W]; v = (y + .5) / H; u = (x + .5) / W
edge = .1 + .045 * noise((H, W), 44, 70) + .012 * noise((H, W), 13, 70); edge = np.clip(edge, .02, .3); far = np.minimum(u, 1 - u); a = ss(0, .02, far - edge)
q = np.clip((u - edge) / np.maximum(1 - 2 * edge, .1), 0, 1); round_ = np.sqrt(np.clip(1 - (2 * q - 1) ** 2, 0, 1)); fold = noise((H, W), 30, 12)
glint = np.exp(-((q - .3 - .05 * np.sin(TAU * v + 1) - .02 * fold) / .035) ** 2) * ss(-.5, .7, noise((H, W), 26, 6)) + .5 * np.exp(-((q - .7 - .05 * np.sin(TAU * 2 * v)) / .025) ** 2) * ss(.1, 1, noise((H, W), 20, 6))
rim = np.exp(-((far - edge - .02) / .03) ** 2)
light = .1 + .16 * round_ + .08 * fold * round_ + .75 * glint + .38 * rim * (.55 + .45 * ss(-1, 1, noise((H, W), 20, 8))) + .2 * ridges((H, W), 40, 7) ** 6
save('venom_flow', ramp(np.clip(light, 0, 1)), a)

# veins: the bright ways between cells, thick ones and hair-thin ones; closes on itself along its length
def net(points, warp, H=512, W=256):
    y, x = np.mgrid[:H, :W]; p = r.uniform(0, 1, (points, 2)) * (H / W, 1); q = np.concatenate([p + (i * H / W, j) for i in (-1, 0, 1) for j in (-1, 0, 1)])
    at = np.dstack([(y + warp * noise((H, W), 22, 22)) / W, (x + warp * noise((H, W), 22, 22)) / W]).reshape(-1, 2); d = cKDTree(q).query(at, 2)[0]
    return ((d[:, 1] - d[:, 0]) * (points * W / H) ** .5).reshape(H, W)
A, B = net(13, 16), net(46, 10); keep = ss(-.4, .5, noise((512, 256), 26, 26))
veins = np.exp(-(A / .07) ** 1.3) + .5 * np.exp(-(A / .24)) * .6 + keep * (.55 * np.exp(-(B / .07) ** 1.3)); fade = ss(0, .2, np.minimum(u, 1 - u))
save('venom_veins', np.ones((H, W, 3)), np.clip(veins * fade, 0, 1))

# the hide of a viper as a strip: overlapping scales, a dark zigzag on the back, a sheen along the light
rows, cols = 26, 11; S = np.zeros((H, W)); T = np.zeros((H, W)); best = np.full((H, W), 9.)
for i in range(-1, rows + 2):
    for j in range(-1, cols + 1):
        cy, cx = (i + .5) / rows * H, (j + .5 + .5 * (i % 2)) / cols * W; dy = (y - cy) / (H / rows); dx = (x - cx) / (W / cols); d = np.hypot(dx * 1.05, dy * .62 + .12) * 1.55; mask = (d < 1) & (dy > -1.1)
        t = 1 - d; new = mask & (dy - 1.2 * 0 > -9); S = np.where(new, np.clip(.25 + .75 * t + .35 * np.exp(-(dx / .12) ** 2) * (t > .15) - .5 * (d > .86), 0, 1.4), S)
back = 2 * u - 1; zig = np.abs(((v * 6) % 1) * 2 - 1) * .5 - .25; dark = ss(.3, .2, np.abs(back - zig)); body = np.sqrt(np.clip(1 - (back * .98) ** 2, 0, 1))
light = (.12 + .3 * S) * (.35 + .75 * body) * (1 - .55 * dark) + .3 * S * np.exp(-((u - .32) / .07) ** 2) + .14 * dark * S * np.exp(-((np.abs(back - zig) - .24) / .05) ** 2) * 3
save('viper_skin', ramp(np.clip(light, 0, 1)), ss(0, .02, np.minimum(u, 1 - u)))

# a black mirror that lies on the floor: hard broken lights of a night sky in it, a thin violet rim, arms that creep outwards
H = W = 512; y, x = np.mgrid[:H, :W]; X, Y = (x + .5) / W * 2 - 1, (y + .5) / H * 2 - 1; R = np.hypot(X, Y); T = np.arctan2(Y, X)
arms = sum(k * np.sin(n * T + o) for n, k, o in ((3, .035, 1), (5, .04, 2.2), (9, .035, .4), (14, .03, 3), (23, .02, 5))); far = R - (.8 + arms)
for _ in range(26): t, d, s = r.uniform(0, TAU), r.uniform(.86, .97), r.uniform(.008, .026); far = np.minimum(far, np.hypot(X - np.cos(t) * d, Y - np.sin(t) * d) - s)
bend = .08 * noise((H, W), 30, 30); sheen = np.exp(-((Y * .8 + X * .35 + bend - .12) / .05) ** 2) * ss(-.2, 1, noise((H, W), 9, 40)) + .6 * np.exp(-((Y * .8 + X * .35 + bend + .28) / .025) ** 2) * ss(0, 1, noise((H, W), 9, 30))
light = .1 + .05 * noise((H, W), 40, 40) + .42 * sheen + .75 * np.exp(-((far + .022) / .016) ** 2) * (.4 + .6 * ss(-.6, .8, noise((H, W), 20, 20)))
save('venom_pool', ramp(np.clip(light, 0, 1)), ss(.004, -.008, far))

# one petal that flies: black in the heart, violet edge
H = W = 256; y, x = np.mgrid[:H, :W]; X, Y = (x + .5) / W * 2 - 1, 1 - (y + .5) / H * 2; k = (Y + .92) / 1.84; half = .5 * np.clip(np.sin(np.pi * np.clip(k, 0, 1) ** .8), 0, 1) ** .7; side = (X - .1 * np.sin(k * 3)) / np.maximum(half, 1e-3)
vein = np.exp(-((np.abs(side) - .32) / .03) ** 2) * .1 + np.exp(-(side / .05) ** 2) * .16; tone = .22 + .3 * k + .34 * np.abs(side) ** 2.5 + vein + .05 * noise((H, W), 20, 3); save('night_petal', ramp(np.clip(tone, 0, .93)), ss(1, .93, np.abs(side)) * (k > 0) * (k < 1))

# an empty snake skin: thin parchment, every scale leaves a rim; tiles
H = W = 256; y, x = np.mgrid[:H, :W]; n = 10; a, b = (x + y) / W * n, (x - y) / W * n; cell = np.maximum(np.abs(a % 1 - .5), np.abs(b % 1 - .5)) * 2; rim = ss(.72, .95, cell); own = r.uniform(.8, 1.05, (2 * n + 1, 2 * n + 1))[(a % n).astype(int) % n, (b % n).astype(int) % n]
save('shed_skin', np.dstack([np.full((H, W), k) for k in (.86, .8, .9)]) * ((.62 + .36 * rim) * own + .03 * noise((H, W), 6, 6))[..., None])

# the night round the arena: black above, a cold violet haze over the horizon, dark hills of mist; closes on itself sideways
H, W = 512, 1024; y, x = np.mgrid[:H, :W]; v = (y + .5) / H; sky = [(0, 4, 3, 10), (.3, 11, 7, 24), (.55, 34, 20, 62), (.7, 88, 56, 130), (.785, 150, 112, 184), (.83, 58, 36, 88), (.9, 14, 8, 24), (1, 5, 3, 9)]
rgb = ramp(np.clip(v + .012 * noise((H, W), 16, 70), 0, 1), sky)
for depth, tone in ((.8, .5), (.83, .3), (.865, .14)):
    top = depth - .03 * np.abs(noise((1, W), 0, 40))[0] - .012 * np.abs(noise((1, W), 0, 9))[0]; hill = ss(-.004, .004, v - top[None, :]); rgb = rgb * (1 - hill[..., None]) + hill[..., None] * (np.array([.3, .2, .42]) * tone * (1 + 1.6 * np.exp(-(v - depth) * 16))[..., None])
stars = np.zeros((H, W)); at = r.integers(0, (int(H * .55), W), (420, 2)); stars[at[:, 0], at[:, 1]] = r.uniform(.2, 1, 420) ** 2.4; rgb += (gaussian_filter(stars, .75) * 3.2)[..., None] * np.array([.9, .85, 1]); rgb += (r.random((H, W)) - .5)[..., None] / 200
save('night_far', rgb)
