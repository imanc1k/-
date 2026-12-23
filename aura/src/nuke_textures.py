"""Pictures of the reworked atom hero, painted with numbers: the disc of the black hole and the light bent round it, the tracks of the accelerator, its ray, and one billow of the nuclear cloud
(8 x 8 steps: from white hot to dark smoke). Usage: nuke_textures.py OUT_DIR"""
import sys
import numpy as np, cv2
from scipy.ndimage import gaussian_filter
OUT = sys.argv[1]; r = np.random.default_rng(7); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
def ramp(k, stops):  # stops: (place, r, g, b) in 0..255
    s = np.array(stops, float); return np.dstack([np.interp(k, s[:, 0], s[:, i]) for i in (1, 2, 3)]) / 255
def save(name, rgb, a): cv2.imwrite(f'{OUT}/{name}.png', (np.clip(np.dstack([rgb[..., ::-1], a]), 0, 1) * 255).round().astype(np.uint8))
def norm(x): return (x - x.mean()) / x.std()
def streaks(shape, *layers):  # noise drawn out along the second axis, which closes on itself
    return norm(sum(w * norm(gaussian_filter(r.normal(size=shape), (a, b), mode=('nearest', 'wrap'))) for a, b, w in layers))
def polar(img, size, power=1.):  # rows: radius 0..1, columns: angle
    y, x = np.mgrid[:size, :size]; x = (x + .5) / size * 2 - 1; y = (y + .5) / size * 2 - 1
    rad, ang = np.hypot(x, y), np.arctan2(y, x) % TAU
    return cv2.remap(np.pad(img, ((0, 0), (0, 2)), 'wrap').astype(np.float32), (ang / TAU * img.shape[1]).astype(np.float32), (rad * (img.shape[0] - 1)).astype(np.float32), cv2.INTER_LINEAR, borderValue=0)

R, T = 1024, 3072
k = np.linspace(0, 1, R)[:, None]
n = streaks((R, T), (1.1, 170, 1), (3.5, 120, .9), (12, 90, .8), (40, 200, .5))
n = np.stack([np.roll(n[i], int(900 * np.log(max(k[i, 0], .05)))) for i in range(R)])  # wound up
body = ss(.36, .40, k) * (1 - ss(.55, .99, k)) ** 1.5
light = body * np.clip(.62 + .3 * n, .03, 1.6) * (1.25 - .55 * ss(.38, .8, k))
light = polar(light, 1024); far = polar(np.repeat(k, T, 1), 1024)
save('hole_disc', ramp(np.clip(light * 1.1 - .25 * ss(.45, .95, far), 0, 1), [(0, 120, 30, 60), (.2, 205, 60, 50), (.45, 255, 140, 60), (.7, 255, 210, 140), (1, 255, 250, 235)]), np.clip(light * 1.5, 0, 1))
# the ring of light: thin and white close to the ball, a soft arch of the disc behind it above and below
y, x = np.mgrid[:512, :512]; x = (x + .5) / 256 - 1; y = (y + .5) / 256 - 1; rad = np.hypot(x, y); up = np.abs(y) / np.maximum(rad, 1e-6)
arch = np.exp(-((rad - .72) / .075) ** 2) * (.25 + .75 * up ** 1.5) * (.85 + .15 * np.sin(rad * 170)); thin = np.exp(-((rad - .605) / .012) ** 2); soft = np.exp(-np.abs(rad - .66) / .11) * .28 * (1 - ss(.85, 1, rad)) * ss(.5, .6, rad)
light = arch * .8 + thin * 1.1 + soft
save('hole_halo', ramp(np.clip(light, 0, 1), [(0, 220, 70, 50), (.35, 255, 140, 70), (.7, 255, 215, 150), (1, 255, 252, 240)]), np.clip(light, 0, 1) * (1 - ss(.93, 1, rad)))
# the accelerator: hair-thin tracks, packets of particles race along them
light = np.zeros((R, T))
for at, wide, power in ((.70, .0022, .9), (.745, .0045, 1.3), (.765, .0016, .8), (.80, .0028, 1), (.845, .0014, .6), (.875, .0035, .85), (.915, .001, .45), (.63, .001, .4)):
    pack = np.clip(.42 + .34 * streaks((1, T), (.1, 60, 1), (.1, 14, .5)), .04, 1.4)
    light += power * pack * (np.exp(-((k - at) / wide) ** 2) + .16 * np.exp(-((k - at) / (wide * 6)) ** 2))
light += .10 * np.exp(-((k - .78) / .085) ** 2) * np.clip(.8 + .4 * streaks((R, T), (4, 90, 1), (14, 60, .7)), 0, 2)
light = polar(light, 1024)
save('accel_ring', ramp(np.clip(light, 0, 1), [(0, 110, 40, 230), (.3, 170, 90, 255), (.6, 225, 170, 255), (1, 255, 250, 255)]), np.clip(light * 1.15, 0, 1))
# the ray: length runs down the picture and closes on itself
W, L = 256, 1024
x = np.abs((np.arange(W) + .5) / W * 2 - 1)[None]
n = streaks((W, L), (2.5, 90, 1), (6, 50, .8), (16, 120, .6)).T
light = .95 * np.exp(-(x / .11) ** 2) + np.exp(-(x / .42) ** 2) * np.clip(.34 + .3 * n, 0, 1.2) + .12 * np.exp(-(x / .6) ** 2)
t = np.arange(L) / L * TAU
for i in range(5):  # threads that wind round it
    c = sum(r.uniform(.04, .16) * np.sin(t * m + r.uniform(0, 6)) for m in (1, 2, 3, 5)); light += .5 * np.exp(-((((np.arange(W) + .5) / W * 2 - 1)[None] - c[:, None]) / .013) ** 2) * (.5 + .5 * np.sin(t * (2 + i) + i))[:, None]
light *= 1 - ss(.7, 1, x)
save('plasma_beam', ramp(np.clip(light, 0, 1), [(0, 90, 20, 220), (.3, 160, 60, 255), (.6, 230, 150, 255), (.85, 255, 235, 255), (1, 255, 255, 255)]), np.clip(light * 1.2, 0, 1))
# one billow of the cloud
N = 128
def cloud(s, seed): q = np.random.default_rng(seed).normal(size=(N,) * 3).astype(np.float32); return norm(gaussian_filter(q, s, mode='wrap'))
big, mid, fine = [cloud(s, i) for i, s in ((1, 11), (2, 5), (3, 2.2))]
g = (np.arange(N) + .5) / N * 2 - 1; Y, X, Z = np.meshgrid(g, g, g, indexing='ij'); rad = np.sqrt(X * X + Y * Y + Z * Z)
atlas_c, atlas_a = np.zeros((1024, 1024, 3)), np.zeros((1024, 1024))
for f in range(64):
    t = f / 63
    a = np.roll(big, (-f // 2, 0, f // 3), (0, 1, 2)); b = np.roll(mid, (-f, f // 2, 0), (0, 1, 2)); c = np.roll(fine, (-f, 0, -f), (0, 1, 2))
    bumps = .16 * (.9 - np.abs(a)) + .13 * (.9 - np.abs(b)) + .05 * (.8 - np.abs(c))  # round heads with sharp folds between them
    edge = .50 + .1 * ss(0, .4, t) + bumps - rad
    solid = np.clip(edge * 22, 0, 1) * np.clip(1.25 - 2.4 * ss(.62, 1, t) * (.75 + .3 * b), 0, 1)
    thick = solid * .34
    before = np.cumsum(thick, 2) - thick; see = np.exp(-before) * (1 - np.exp(-thick))  # towards the eye along z
    shade = np.exp(-.17 * (np.cumsum(thick, 0) - thick))  # light from above
    fold = np.clip(1 - edge * 5.5, 0, 1)
    lit = (.12 + .88 * shade) * (.55 + .45 * fold)
    heat = np.clip(1.5 * (1 - ss(-.12, .62, t)) + .55 * (1 - fold) * (1 - ss(.2, .75, t)) - .16 * a - .3 * ss(0, .5, t) * fold, 0, 1)
    A = see.sum(2); g_ = lambda q: (see * q).sum(2) / np.maximum(A, 1e-4)
    lit, heat = g_(lit), g_(heat)
    smoke = ramp(lit, [(0, 16, 9, 34), (.35, 52, 32, 92), (.7, 118, 84, 172), (1, 214, 184, 240)])
    fire = ramp(np.clip(heat * (.72 + .4 * lit), 0, 1), [(0, 60, 8, 70), (.25, 190, 30, 110), (.5, 255, 95, 90), (.75, 255, 185, 110), (1, 255, 248, 225)])
    m = ss(.04, .5, heat)[..., None]
    i, j = divmod(f, 8); atlas_c[i * N:i * N + N, j * N:j * N + N] = smoke * (1 - m) + fire * m
    atlas_a[i * N:i * N + N, j * N:j * N + N] = np.clip(A * 1.06, 0, 1) * (1 - ss(.86, .99, np.hypot(X[:, :, 0], Y[:, :, 0])))
save('nuke_puff_8x8', atlas_c, atlas_a)
