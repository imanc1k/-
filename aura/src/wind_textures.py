"""Pictures of the new wind hero, painted with numbers: the scarf, brush lines of rushing air, a leaf, and the towers of cloud on the horizon above the clouds
(closes on itself sideways). Usage: wind_textures.py OUT_DIR"""
import sys
import numpy as np, cv2
from scipy.ndimage import gaussian_filter, gaussian_filter1d
OUT = sys.argv[1]; r = np.random.default_rng(19); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
norm = lambda x: (x - x.mean()) / x.std()
noise = lambda shape, *s, mode='wrap': norm(gaussian_filter(r.normal(size=shape), s, mode=mode))
def ramp(k, stops): s = np.array(stops, float); return np.dstack([np.interp(k, s[:, 0], s[:, i]) for i in (1, 2, 3)]) / 255
def save(name, rgb, a): cv2.imwrite(f'{OUT}/{name}.png', (np.clip(np.dstack([rgb[..., ::-1], a]), 0, 1) * 255).round().astype(np.uint8))

H, W = 256, 128; y, x = np.mgrid[:H, :W]; v = (y + .5) / H; u = (x + .5) / W  # the scarf; closes on itself along its length
light = .62 + .2 * np.sin(TAU * (1.6 * u + .12 * np.sin(v * TAU)) + 1) + .12 * np.sin(TAU * (3.4 * u + v)) + .04 * noise((H, W), 1, 1)
rgb = ramp(np.clip(light, 0, 1), [(0, 60, 120, 118), (.4, 132, 196, 184), (.75, 214, 240, 226), (1, 255, 255, 246)])
band = np.abs(v - .5) < .035; rgb[band] = rgb[band] * .3 + np.array([226, 184, 98]) / 255 * .7
save('storm_scarf', rgb, ss(0, .03, u) * ss(0, .03, 1 - u))

H, W = 512, 256; y, x = np.mgrid[:H, :W]; v = (y + .5) / H; u = (x + .5) / W; light = np.zeros((H, W))  # a few soft strokes of rushing air, thin at both ends
for cx, a, b, thick, power in [(.5, .04, .98, .022, 1), (.38, .2, .8, .012, .7), (.62, .3, .95, .014, .75), (.24, .36, .74, .008, .5), (.77, .16, .62, .009, .5), (.45, .55, .97, .007, .55), (.56, .05, .5, .007, .5)]:
    k = np.clip((v - a) / (b - a), 0, 1); body = np.sin(np.pi * k ** 1.5) ** .9 * (v > a) * (v < b); at = cx + .018 * np.sin(v * 5 + cx * 9)
    light += power * body * (np.exp(-((u - at) / (thick * (.35 + .65 * body))) ** 2) + .2 * np.exp(-((u - at) / (thick * 5)) ** 2))
light = np.clip(light, 0, 1) * ss(0, .06, u) * ss(0, .06, 1 - u)
save('wind_lines', np.ones((H, W, 3)) * (.86 + .14 * light[..., None]), light)

H = W = 128; y, x = np.mgrid[:H, :W]; v = (y + .5) / H * 2 - 1; u = (x + .5) / W * 2 - 1  # a leaf
half = .5 * np.clip(1 - np.abs(v / .9) ** 1.7, 0, 1) * (1 - .3 * v); a = ss(0, .05, half - np.abs(u - .06 * np.sin(v * 2))); mid = np.exp(-((u - .06 * np.sin(v * 2)) / .035) ** 2); veins = np.clip(np.sin((v * 1.0 - np.abs(u) * .9) * 26), 0, 1) ** 6
save('wind_leaf', ramp(np.clip(.42 + .28 * (u > 0) + .16 * v + .35 * mid + .16 * veins, 0, 1), [(0, 14, 70, 56), (.4, 58, 150, 104), (.7, 150, 212, 138), (1, 236, 250, 190)]), a)

# towers of cloud on the horizon: many round heaps, lit from above, one row in front of the other, paler with distance
H, W = 512, 1024; rgb, a = np.zeros((H, W, 3)), np.zeros((H, W)); rough = (.10 * noise((H, W), 9, 9, mode=('nearest', 'wrap')) + .06 * noise((H, W), 3.5, 3.5, mode=('nearest', 'wrap'))).astype(np.float32); y, x = np.mgrid[:H, :W].astype(np.float32)
for row, (base, tall, low, count) in enumerate(((.62, .30, .028, 34), (.78, .40, .036, 32), (.99, .34, .044, 30))):
    hills = np.interp(np.arange(W), np.linspace(0, W, 15), (lambda q: np.append(q, q[0]))(r.uniform(.12, 1, 14) ** 1.5)); height, shade = np.full((H, W), -9., np.float32), np.zeros((H, W), np.float32)
    for i in range(count * 11):
        cx = r.uniform(0, W); top = hills[int(cx)]; k = r.uniform(0, 1); cy = (base - tall * top * k) * H; q = H * low * r.uniform(.55, 1.5) * (1.25 - .5 * k)
        dx = (x - cx + W / 2) % W - W / 2; d = np.hypot(dx, (y - cy) * 1.08) / q * (1 + rough); inside = d < 1; z = np.sqrt(np.clip(1 - d * d, 0, 1)) * q + r.uniform(0, 12) + (cy - base * H) * -.12
        new = inside & (z > height); height[new] = z[new]; lit = .5 - .55 * (y - cy) / q + .28 * dx / q; shade[new] = (np.clip(lit, 0, 1) * (.55 + .45 * np.clip(top * k + .35, 0, 1)))[new]
    cover = np.maximum((height > -9).astype(np.float32), ss(base - .015, base + .02, (y + .5) / H)); shade = np.where(height > -9, shade, .3); soft = gaussian_filter(cover, 1.1, mode=('nearest', 'wrap')); shade = gaussian_filter(shade, 1.6, mode=('nearest', 'wrap')) * .75 + gaussian_filter(shade, 9, mode=('nearest', 'wrap')) * .25
    far = (.5, .25, 0)[row]; col = ramp(np.clip(shade * 1.15, 0, 1), [(0, 142, 150, 200), (.35, 190, 190, 224), (.65, 244, 226, 224), (1, 255, 252, 242)]) * (1 - far) + np.array([182, 214, 240]) / 255 * far
    rgb = rgb * (1 - soft[..., None]) + col * soft[..., None]; a = a * (1 - soft) + soft
save('sky_clouds', rgb / np.maximum(a, .02)[..., None], a)
