"""Pictures of the new water hero, painted with numbers: running water, a splash of real drops (film of 4 x 4), light on the ground of the sea, the far sea, foam on the floor.
Usage: water_textures.py OUT_DIR"""
import sys
import numpy as np, cv2
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, map_coordinates
OUT = sys.argv[1]; r = np.random.default_rng(31); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda x: (x - x.mean()) / x.std()
noise = lambda shape, *s, mode='wrap': norm(gaussian_filter(r.normal(size=shape), s, mode=mode))
SEA = [(0, 5, 16, 30), (.25, 12, 46, 74), (.5, 32, 98, 134), (.72, 104, 170, 196), (.88, 206, 232, 240), (1, 255, 255, 255)]
def ramp(k, stops=SEA): s = np.array(stops, float); return np.dstack([np.interp(k, s[:, 0], s[:, i]) for i in (1, 2, 3)]) / 255
def save(name, rgb, a=None):
    im = rgb[..., ::-1] if a is None else np.dstack([rgb[..., ::-1], a]); cv2.imwrite(f'{OUT}/{name}.png', (np.clip(im, 0, 1) * 255).round().astype(np.uint8))
def ridges(shape, *s): return 1 - np.clip(np.abs(noise(shape, *s)) * 1.5, 0, 1)  # thin bright lines where the noise crosses nought

# running water, closes on itself along its length: dark body, long bent glints, torn foamy edges
H, W = 512, 256; y, x = np.mgrid[:H, :W]; v = (y + .5) / H; u = (x + .5) / W
bend = 9 * np.sin(TAU * v) + 5 * np.sin(TAU * 2 * v + 1.3)
def run(sy, sx, p): return map_coordinates(ridges((H, W), sy, sx) ** p, [y, x + bend * np.sin(np.pi * u)], order=1, mode='wrap')
round_ = np.sqrt(np.clip(1 - (2 * u - 1) ** 2, 0, 1)); fold = noise((H, W), 40, 9)
light = .16 + .22 * round_ + .07 * fold + .34 * run(46, 6, 5) + .3 * run(26, 3, 9) + .28 * np.exp(-((u - .33 - .03 * np.sin(TAU * v)) / .05) ** 2) * (.6 + .4 * ss(-.4, .8, noise((H, W), 30, 4)))
edge = .085 + .028 * noise((H, W), 34, 60) + .008 * noise((H, W), 9, 60); far = np.minimum(u, 1 - u); a = ss(0, .035, far - np.clip(edge, .015, .3))
rim = np.exp(-((far - np.clip(edge, .015, .3) - .025) / .03) ** 2); light += .4 * rim * ss(-.6, .8, noise((H, W), 9, 5))
save('water_flow', ramp(np.clip(light, 0, 1)), a * (.8 + .2 * np.clip(light + rim, 0, 1)))

# a splash: some thousand drops on their real ways, joined to ropes and skins while they are close together
N, S = 4, 256; film = np.zeros((N * S, N * S)); n = 9000
jet = r.integers(0, 70, n); ang = np.linspace(-1.1, 1.1, 70)[jet] + r.normal(0, .06, 70)[jet] + r.normal(0, .05, n); power = (r.uniform(.62, 1.06, 70) * (1 - .25 * np.abs(np.linspace(-1, 1, 70)) ** 2))[jet]; lag = r.beta(1.2, 2.2, n)
speed = power * (1 - .62 * lag) * r.uniform(.93, 1.07, n); fine = r.random(n) < .5; speed[fine] *= r.uniform(.6, 1.25, fine.sum()); ang[fine] += r.normal(0, .16, fine.sum())
size = np.where(fine, r.uniform(.4, .9, n), r.uniform(.9, 2.6, n) * (1 - .4 * lag)); depth = r.uniform(.55, 1, n)
q, p_ = np.mgrid[:S * 2, :S * 2]; turn = np.arctan2(p_ - S, S * 1.95 - q); far = np.hypot(p_ - S, S * 1.95 - q) / S; streaks = np.clip(.55 + .75 * map_coordinates(noise((256, 256), 3, 26), [(turn + 1.6) * 210, far * 60], order=1, mode='wrap'), .05, 1.3)  # torn along its way
for k in range(16):
    t = .07 + k / 15 * 1.12; g = 1.02; px = np.sin(ang) * speed * t * 1.75 * (1 - .3 * t) ; py = np.cos(ang) * speed * t * 1.5 - g * t * t * .75; vy = np.cos(ang) * speed * 1.5 - 1.5 * g * t; vx = np.sin(ang) * speed * .92
    big = np.zeros((S * 2, S * 2), np.float32); X = S + px * S * 1.05; Y = S * 1.93 - py * S * 1.95; on = (py > -.02)
    for i in np.where(on)[0]:
        l = np.hypot(vx[i], vy[i]) + 1e-6; e = size[i] * (1 + .1 * k / 15); L = e * (1 + 2.2 * l * (1 - k / 22) * min(.25 + k / 7, 1)); dx, dy = vx[i] / l * L, -vy[i] / l * L
        cv2.line(big, (int((X[i] - dx) * 8), int((Y[i] - dy) * 8)), (int((X[i] + dx) * 8), int((Y[i] + dy) * 8)), float(depth[i]), max(int(e), 1), cv2.LINE_AA, 3)
    rags = 1 + (streaks - 1) * min(.35 + k / 8, 1); mist = (gaussian_filter(big, 5) * .5 + gaussian_filter(big, 18) * .3) * rags; big = np.clip(gaussian_filter(big, .7) * .8 * (.55 + .45 * rags) + mist, 0, 1) * (1 - ss(12, 16.5, k)) * min(.62 + k / 9, 1)
    big *= ss(0, 14, np.minimum(p_, S * 2 - 1 - p_)) * ss(S * 1.96, S * 1.72, q) * ss(0, 10, q)
    film[k // N * S:(k // N + 1) * S, k % N * S:(k % N + 1) * S] = cv2.resize(big, (S, S), interpolation=cv2.INTER_AREA)
shade = np.clip(film - gaussian_filter(film, 3) * .45, 0, 1)
save('water_spray', ramp(np.clip(.5 + .75 * shade, 0, 1)), np.clip(film * 1.05, 0, 1))

# light that the waves draw on the ground: a net of bright lines; tiles
H = W = 512; y, x = np.mgrid[:H, :W]
def net(points, warp):
    p = r.uniform(0, 1, (points, 2)); q = np.concatenate([p + (i, j) for i in (-1, 0, 1) for j in (-1, 0, 1)]); from_ = np.dstack([(y + warp * noise((H, W), 34, 34)) / H, (x + warp * noise((H, W), 34, 34)) / W]).reshape(-1, 2)
    d = cKDTree(q).query(from_, 2)[0]; return ((d[:, 1] - d[:, 0]) * points ** .5).reshape(H, W)
a, b = net(34, 13), net(80, 9); c = np.exp(-(a / .085) ** 1.1) + .45 * np.exp(-(a / .3)) + .4 * np.exp(-(b / .09) ** 1.1); c = np.clip(c * (.7 + .25 * noise((H, W), 40, 40)), 0, 1.2)
save('sea_net', np.ones((H, W, 3)) * np.array([.92, 1, 1]), np.clip(c, 0, 1))

# the far sea round the place: light from above that is swallowed on the way down, soft shafts, haze; closes on itself sideways
H, W = 512, 1024; y, x = np.mgrid[:H, :W]; v = (y + .5) / H; u = (x + .5) / W
sky = [(0, 118, 196, 206), (.1, 62, 146, 168), (.28, 24, 88, 118), (.52, 9, 46, 72), (.78, 4, 24, 42), (1, 3, 15, 28)]; rgb = ramp(np.clip(v + .02 * noise((H, W), 26, 60), 0, 1), sky)
shafts = np.zeros((H, W))
for i in range(30):
    at, wide, lean, p = r.uniform(0, 1), r.uniform(.006, .03), r.uniform(-.1, .1), r.uniform(.3, 1); d = (u - at - lean * v + .5) % 1 - .5; shafts += p * np.exp(-(d / (wide * (1 + 1.6 * v))) ** 2) * np.exp(-v * r.uniform(2.4, 5)) * ss(0, .06, v)
rgb += np.dstack([shafts * k for k in (.16, .3, .31)]); rgb += (.018 * noise((H, W), 18, 40) * (1 - v))[..., None]; rgb += (r.random((H, W)) - .5)[..., None] / 200
save('sea_far', rgb)

# foam that stays on a wet floor: a torn lace, thick at the edge
H = W = 512; y, x = np.mgrid[:H, :W]; X, Y = (x + .5) / W * 2 - 1, (y + .5) / H * 2 - 1; R = np.hypot(X, Y); T = np.arctan2(Y, X)
edge = .8 + .06 * np.sin(3 * T + 1) + .045 * np.sin(5 * T + 2) + .03 * np.sin(9 * T) + .02 * np.sin(17 * T + 1); q = R / edge
def lace(n_, w): p = r.uniform(-1, 1, (n_, 2)); d = cKDTree(p).query(np.dstack([Y + .035 * noise((H, W), 20, 20), X + .035 * noise((H, W), 20, 20)]).reshape(-1, 2), 2)[0]; return np.exp(-(((d[:, 1] - d[:, 0]) * n_ ** .5).reshape(H, W) / w) ** 2)
foam = np.maximum(lace(260, .3), .8 * lace(900, .4)) * (.12 + .88 * ss(.45, 1, q)) * ss(-1.2, .8, noise((H, W), 16, 16)) + .75 * np.exp(-((q - .97) / .03) ** 2)
wet = ss(1.02, .95, q); save('water_wet', ramp(np.clip(.14 + .8 * foam, 0, 1)), np.clip(wet * (.62 + .1 * noise((H, W), 30, 30) * .3) + foam, 0, 1) * ss(1.06, 1, q))

# what is far away under water: nothing in the middle, all of it at the edge; lies under the waves and on the floor
H = W = 256; y, x = np.mgrid[:H, :W]; q = np.hypot(y - 127.5, x - 127.5) / 127.5 + .03 * noise((H, W), 24, 24)
save('sea_rim', np.ones((H, W, 3)), ss(.22, .82, q))
