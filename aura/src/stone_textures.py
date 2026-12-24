"""Pictures of the new earth hero, painted with numbers: a crack that runs through a floor, a floor that has been broken by a blow, layers of rock that go down into the dark.
Usage: stone_textures.py OUT_DIR"""
import sys
import numpy as np, cv2
from scipy.spatial import cKDTree
from scipy.ndimage import gaussian_filter, distance_transform_edt
OUT = sys.argv[1]; r = np.random.default_rng(91); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda x: (x - x.mean()) / x.std()
noise = lambda shape, *s, mode='wrap': norm(gaussian_filter(r.normal(size=shape), s, mode=mode))
def save(name, rgb, a): cv2.imwrite(f'{OUT}/{name}.png', (np.clip(np.dstack([np.broadcast_to(rgb, a.shape + (3,))[..., ::-1], a]), 0, 1) * 255).round().astype(np.uint8))

# the crack: one jagged main line from top to bottom that closes on itself, thinner ones run off to both sides. Black inside, a pale broken lip round it
H, W = 1024, 512; line = np.zeros((H, W), np.uint8)
def zig(p, a, long, wide, home=None):
    while (p[1] < H - 45) if home is not None else long > 0:
        step = r.uniform(14, 40); a += r.uniform(-.9, .9); a = np.clip(a, -1.05, 1.05) if home is not None else a
        if home is not None: a -= .008 * (p[0] - home)
        q = p + np.array([np.sin(a), np.cos(a)]) * step
        for dy in (-H, 0, H): cv2.line(line, tuple(int(v) for v in (p + (0, dy)) * 8), tuple(int(v) for v in (q + (0, dy)) * 8), 255, max(int(round(wide * r.uniform(.6, 1.3))), 1), cv2.LINE_AA, 3)
        if r.random() < (.5 if home is not None else .25) and wide > 2.5: zig(q.copy(), a + r.choice([-1, 1]) * r.uniform(.7, 1.3), r.uniform(50, 170), wide * .45)
        p, long, wide = q, long - step, wide if home is not None else wide * .86
    return p
end = zig(np.array([W / 2, 0.]), 0., H - 60, 13, W / 2); cv2.line(line, tuple(int(v * 8) for v in end), (W * 4, H * 8), 255, 11, cv2.LINE_AA, 3)
solid = line.astype(float) / 255; out = distance_transform_edt(solid < .5); lip = np.exp(-((out - 3) / 5.) ** 2) * ss(-.9, .5, noise((H, W), 5, 5)); dust = np.exp(-out / 26) * ss(-1, 1.4, noise((H, W), 18, 18)) * .4
a = np.clip(solid + .8 * lip + dust, 0, 1) * ss(0, 40, np.minimum(np.arange(W), W - 1 - np.arange(W)))[None]
tone = np.where(solid > .4, .02, .34 + .3 * lip)[..., None] * np.array([1., .88, .74]); save('stone_rift', tone, a)
save('stone_seam', np.ones((H, W, 3)), np.clip(gaussian_filter(solid, 2.) * 1.1 + .35 * gaussian_filter(solid, 12), 0, 1))  # the light in it: white, gets its colour in the game

# the floor after a blow: plates broken in rings, every one tilted a little, black gaps, crushed in the middle
N = 1024; y, x = (np.mgrid[:N, :N] + .5) / N * 2 - 1; rad = np.hypot(x, y); p = []
for k, (n, d) in enumerate(((5, .09), (9, .24), (12, .42), (15, .62), (17, .84))):
    a = (np.arange(n) + r.uniform(-.28, .28, n) + .5 * (k % 2)) / n * TAU; q = d * r.uniform(.88, 1.12, n); p += list(np.column_stack([np.cos(a) * q, np.sin(a) * q]))
p = np.array(p); warp = np.dstack([x + .012 * noise((N, N), 9, 9) + .02 * noise((N, N), 30, 30), y + .012 * noise((N, N), 9, 9) + .02 * noise((N, N), 30, 30)]).reshape(-1, 2)
d, i = cKDTree(p).query(warp, 2); gap = ((d[:, 1] - d[:, 0])).reshape(N, N); cell = i[:, 0].reshape(N, N)
tilt = r.uniform(-1, 1, (len(p), 2)) + p * 1.2; slope = ((x - p[cell, 0]) * tilt[cell, 0] + (y - p[cell, 1]) * tilt[cell, 1]) * 2.2
wide = .012 + .022 * ss(.9, .1, rad); shade = .3 + .1 * r.uniform(-1, 1, len(p))[cell] + slope * .35 + .035 * noise((N, N), 2, 2) + .03 * noise((N, N), 12, 12)
edge = ss(wide * 2.6, wide * 1.1, gap) * ss(0, -.35, slope * 3 - .1); shade = shade + .25 * edge; shade *= ss(0, .05, gap - wide * .5) * (.55 + .45 * ss(.0, .5, rad))
reach = 1 - ss(.55, .97, rad + .11 * r.uniform(-1, 1, len(p))[cell] + .05 * noise((N, N), 20, 20)); a = np.clip(reach + ss(wide * 1.7, wide * .5, gap) * (1 - ss(.7, .98, rad)), 0, 1)
save('stone_crater', np.clip(shade, .01, 1)[..., None] * np.array([1., .9, .79]), a)
