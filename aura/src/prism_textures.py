"""Pictures of the devourer: the wheel of ten lights under him, the eye that turns over his head, a hollow square, a plume of light behind a wing, a cut that breaks into colours, a window that bursts.
python3 prism_textures.py OUT_DIR"""
import sys, math, colorsys
import numpy as np, cv2
from scipy.ndimage import gaussian_filter, gaussian_filter1d
OUT = sys.argv[1]; r = np.random.default_rng(77); TAU = 2 * np.pi
ss = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
KEYS = np.array([(255, 58, 72), (255, 126, 30), (255, 214, 46), (96, 236, 76), (36, 232, 190), (44, 190, 255), (70, 104, 255), (168, 74, 255), (255, 66, 200)]) / 255  # the same nine as VoidFX.HUES
def hue(t):
    t = np.mod(t, 1) * len(KEYS); i = np.floor(t).astype(int); k = (t - i)[..., None]; return KEYS[i % len(KEYS)] * (1 - k) + KEYS[(i + 1) % len(KEYS)] * k
def save(name, rgb, a): cv2.imwrite(f'{OUT}/{name}.png', (np.clip(np.dstack([np.broadcast_to(rgb, a.shape + (3,))[..., ::-1], a]), 0, 1) * 255).round().astype(np.uint8))
def polar(n): y, x = (np.mgrid[0:n, 0:n] + .5) / n * 2 - 1; return np.hypot(x, y), np.arctan2(y, x)
def line(d, w): return np.exp(-(d / w) ** 2)

N = 1024; R, T = polar(N); turn = T / TAU % 1
# the wheel: a thin white rim, panes of colour like on a disc, two rings of marks
wob = gaussian_filter1d(r.normal(size=720), 5, mode='wrap'); wob /= wob.std(); fan = np.interp(turn, np.arange(720) / 720, wob, period=1)
rgb = hue(turn + .06 * R); rim = line(R - .9, .013) + .75 * line(R - .845, .006) + .55 * line(R - .5, .006) + .5 * line(R - .22, .008); halo = .5 * line(R - .9, .055)
marks = ((np.mod(turn * 90, 1) < .3) & (R > .785) & (R < .82)) * .75 + ((np.mod(turn * 9 + .02, 1) < .04) & (R > .24) & (R < .78)) * .7
seg = np.mod(turn * 9, 1) - .5; rad = R - .66; gem = np.clip(1 - np.abs(seg) / .1 - np.abs(rad) / .075, 0, 1); marks = marks + ss(0, .1, gem) * .9
pane = (.2 + .075 * fan) * ss(.2, .5, R) * ss(.9, .82, R) * (1 - .35 * ss(.5, .52, R)); w = np.clip(rim + marks * .6, 0, 1)[..., None]
save('prism_wheel', rgb * (1 - w) + (.4 * rgb + .6) * w, np.clip(rim + halo + marks + pane, 0, 1) * ss(1, .97, R))

# the eye: arms of coloured light wind into a black middle
spin = turn + .62 * np.log(np.maximum(R, .02)) / np.log(2.2) * .5; arms = .5 + .5 * np.cos(TAU * 3 * spin); grain = gaussian_filter(r.normal(size=(256, 1024)), (2.4, 14), mode='wrap'); grain /= grain.std()
g = cv2.remap(grain.astype(np.float32), (np.mod(spin, 1) * 1023).astype(np.float32), (R * 255).clip(0, 255).astype(np.float32), cv2.INTER_LINEAR)
body = ss(.2, .3, R) * ss(1, .42, R) * np.clip(.24 + .7 * arms ** 1.6 + .2 * g, 0, 1.2); hot = line(R - .27, .035); a = np.clip(body + hot * 1.1, 0, 1); rgb = hue(spin * 1. + .5 * R); w = np.clip(hot + .3 * ss(.8, 1.1, body), 0, 1)[..., None]
hole = ss(.27, .2, R); save('prism_eye', (rgb * (1 - w) + w) * (1 - hole[..., None]) + np.array([.02, .01, .05]) * hole[..., None], np.maximum(a, hole * .96))

# a hollow square, white
n = 128; y, x = np.abs((np.mgrid[0:n, 0:n] + .5) / n * 2 - 1); d = np.maximum(x, y); save('prism_frame', np.ones(3), np.clip(ss(.62, .57, d) * ss(.36, .41, d) + .5 * np.exp(-(np.abs(d - .5) / .15) ** 1.6), 0, 1) * ss(1, .8, d))

# a plume of light: threads that leave a common root (top of the picture) and fade towards the points; white
H, W = 1024, 512; v, u = np.mgrid[0:H, 0:W]; v = v / H; u = (u + .5) / W * 2 - 1; a = np.zeros((H, W))
for i in range(38):
    c = r.uniform(-1, 1); long = r.uniform(.55, 1) * (1 - .3 * abs(c)); x = c * .84 * v ** .75; w = .035 * r.uniform(.5, 1.5) * (.5 + v * 1.4); a += r.uniform(.14, .4) * np.exp(-((u - x) / w) ** 2) * ss(long, long * .3, v)
a = a + .4 * np.exp(-(u / (.1 + .75 * v ** .8)) ** 2) * ss(1, .15, v); save('prism_plume', np.ones(3), np.clip(a, 0, 1) * ss(0, .05, v) * ss(1, .86, np.abs(u)))

# a cut: the same place in the picture as slash.png; the edge is white, behind it streaks that fade
old = cv2.imread(str(__import__('pathlib').Path(__file__).parent.parent / 'textures/slash.png'), cv2.IMREAD_UNCHANGED); print('slash.png', old.shape)
sweep = np.mod(T + np.pi / 2 + np.pi, TAU) - np.pi; q = np.clip(1 - np.abs(sweep) / 1.75, 0, 1); wide = .5 * q ** .6 + 1e-3; k = (.95 - R) / wide  # 0 at the rim, 1 at the inner end
streak = np.interp(R, np.linspace(0, 1, 400), gaussian_filter1d(r.normal(size=400), 1.2)); streak /= streak.std(); a = ss(-.02, .03, k) * ss(1, .05, k) ** 1.5 * (1 + .45 * streak * ss(.08, .3, k)) * ss(0, .12, q); w = line(k, .13)[..., None]
save('prism_cut', (1 - .3 * np.clip(k, 0, 1))[..., None] * np.ones(3) * (1 - w) + w, np.clip(a, 0, 1))  # the game gives it its colour

# The black hole of his ultimate, painted here from formulas: hot light bent round a black shadow, its flat disk from above, and the clouds behind it.
def noise(ny, nx, cy, cx, seed):  # smooth noise that closes in x
    from scipy.ndimage import spline_filter1d, map_coordinates
    g = spline_filter1d(spline_filter1d(np.random.default_rng(seed).random((cy + 3, cx)), axis=1, mode='grid-wrap'), axis=0, mode='mirror')
    rows = map_coordinates(g, np.mgrid[0:cy + 3, 0:nx] * np.array([1, cx / nx])[:, None, None], prefilter=False, mode='grid-wrap')
    at = np.arange(ny) * cy / ny + 1; i = at.astype(int); t = (at - i)[:, None]; k = [(1 - t) ** 3 / 6, (3 * t ** 3 - 6 * t ** 2 + 4) / 6, (-3 * t ** 3 + 3 * t ** 2 + 3 * t + 1) / 6, t ** 3 / 6]
    return sum(k[n] * rows[np.clip(i - 1 + n, 0, cy + 2)] for n in range(4))
def fbm(ny, nx, cy, cx, seed, n=5): return sum(noise(ny, nx, cy * 2 ** i, cx * 2 ** i, seed + i) * 0.5 ** i for i in range(n)) / sum(0.5 ** i for i in range(n))
def hot(v):  # how bright -> colour of glowing gas
    at = [0, 0.18, 0.4, 0.65, 0.9, 1.3]
    return np.stack([np.interp(v, at, c) for c in ([0.35, 0.8, 1, 1, 1, 1], [0.02, 0.16, 0.42, 0.72, 0.93, 1], [0.06, 0.05, 0.1, 0.34, 0.76, 1])], -1)

def hole(n=1024, R=150):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32); x = (x - n / 2 + 0.5) / R; y = -(y - n / 2 + 0.5) / R
    r, a = np.hypot(x, y), np.arctan2(y, x)
    streak = fbm(256, 1024, 40, 6, 5)  # fine threads along the ring
    thread = streak[np.clip(((r - 1) * 170).astype(int), 0, 255), ((a / TAU % 1) * 1023).astype(int)]
    bell = 1.42 * np.exp(-(np.abs(x) / 1.3) ** 2.2) + 0.1 * np.exp(-(np.abs(x) / 2.2) ** 2)  # the far side of the disk, lifted over the shadow
    over = ss(1.03, 1.1, r) * (y > 0) * (1 - ss(-0.12, 0.05, y - bell)) * (0.75 + 0.7 * thread) * (1 - 0.35 * ss(0, 1, (y - r * 0.2) / np.maximum(bell, 0.05)))
    ring = np.exp(-((r - 1.1) / 0.075) ** 2) * (1.15 - 0.15 * (y < 0)) * (0.8 + 0.4 * thread)
    glow = 0.5 * np.exp(-np.maximum(r - 1.08, 0) / 0.5) * (r > 1.0) + 0.3 * np.exp(-np.abs(y) / 0.16) * np.exp(-np.abs(x) / 1.5) * (r > 0.98)
    long = np.exp(-(np.abs(x) / 2.1) ** 3)
    dark = ss(-0.36, -0.28, y) * (1 - ss(-0.1, -0.04, y)) * long * 0.85  # the near side of the disk, in its own shadow
    fine = fbm(n, n, 90, 5, 21)
    line = np.exp(-((y + 0.035) / 0.05) ** 2) * long * 1.25 + dark * (0.12 + 0.35 * np.clip(fine - 0.45, 0, 1) * 2)
    light = np.maximum(np.maximum(over, ring), glow) * (1 - dark * 0.92)
    light = np.maximum(light, line)
    fade = 1 - ss(2.6, 3.35, r)
    shadow = 1 - ss(1.0, 1.06, r)
    alpha = np.maximum(np.maximum(np.clip(light * 1.5, 0, 1), shadow), dark * 0.9) * fade
    save('prism_hole', hot(light * 1.12) * np.clip(light * 3.2, 0, 1)[..., None], alpha)

def disk(n=1024):
    y, x = np.mgrid[0:n, 0:n].astype(np.float32); x = (x + 0.5) / n * 2 - 1; y = (y + 0.5) / n * 2 - 1
    r, a = np.hypot(x, y), np.arctan2(y, x)
    turn = (a / TAU + 0.35 * np.log(np.maximum(r, 0.05))) % 1  # threads wound up like a spiral
    threads = fbm(512, 1024, 64, 5, 40)[np.clip((r * 511).astype(int), 0, 511), (turn * 1023).astype(int)]
    clouds = fbm(512, 1024, 7, 6, 60)[np.clip((r * 511).astype(int), 0, 511), (turn * 1023).astype(int)]
    v = np.clip((threads - 0.34) * 2.6, 0, 1.3) * (0.35 + 1.1 * np.clip(clouds - 0.25, 0, 1))
    heat = np.exp(-np.maximum(r - 0.2, 0) / 0.16)
    blue = ss(0.5, 0.62, clouds) * ss(0.4, 0.62, r)
    cool = np.stack([1 - 0.8 * blue, 0.24 + 0.24 * blue, 0.14 + 0.86 * blue], -1)  # far out red and blue
    w = heat[..., None]
    alpha = np.clip(v * (0.55 + 1.6 * heat), 0, 1) * ss(0.17, 0.215, r) * (1 - ss(0.6, 1, r))
    save('prism_disk', hot(np.clip(v, 0, 1) * 0.5 + heat * 0.85) * w + cool * (1 - w), alpha)

def cloud(w=1024, h=1024):
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); x = (x + 0.5) / w * 2 - 1; y = 1 - (y + 0.5) / h * 2
    r, a = np.hypot(x, y), np.arctan2(y, x)
    big, small = fbm(h, w, 4, 4, 80, 6), fbm(h, w, 5, 5, 95, 6)
    rays = fbm(256, 1024, 2, 70, 110, 3)[np.clip((r * 180).astype(int), 0, 255), ((a / TAU % 1) * 1023).astype(int)]  # light that falls down from it
    down = ss(0, 0.25, -y)
    v = np.clip(big - 0.36, 0, 1) * 2.0 * (0.55 + 0.9 * down * np.clip(rays * 1.7 - 0.35, 0, 1.4)) * (1 - 0.45 * ss(0, 0.5, y))
    flat = np.exp(-(np.abs(y) / 0.05) ** 1.3) * np.clip(fbm(h, w, 60, 3, 130) * 2 - 0.55, 0, 1) * 1.1  # long threads on both sides
    m = ss(0.42, 0.58, small)[..., None]
    rgb = np.array([0.95, 0.2, 0.16]) * (1 - m) + np.array([0.2, 0.42, 1]) * m
    near = np.exp(-(r / 0.3) ** 2)[..., None]
    rgb = rgb * (1 - 0.8 * near) + np.array([1, 0.5, 0.2]) * 0.8 * near
    alpha = np.clip(v * 0.75 + 0.4 * near[..., 0] * big + flat * 0.8, 0, 0.95) * (1 - ss(0.5, 0.98, r))
    s = np.random.default_rng(3)
    for _ in range(420):  # stars
        i, j = s.integers(8, h - 8), s.integers(8, w - 8); k = s.random() ** 3
        if r[i, j] > 0.95: continue
        q = 1 + int(k > 0.6); alpha[i:i + q, j:j + q] = np.maximum(alpha[i:i + q, j:j + q], 0.35 + 0.65 * k); rgb[i:i + q, j:j + q] = (1, 0.93, 0.85)
    save('prism_cloud', rgb, alpha)

def swirl(n=1024):  # the stars behind the hole, drawn out into arcs: gold near it, blue and violet far out
    r, a = polar(n); s = np.random.default_rng(31); rgb, al = np.zeros((n, n, 3), np.float32), np.zeros((n, n), np.float32)
    for _ in range(190):
        q = 0.2 + 0.76 * s.random() ** 0.8; long = s.uniform(0.35, 1.5) * (1.15 - 0.5 * q); at = s.uniform(0, TAU); w = s.uniform(0.0012, 0.0042) * (1 if s.random() < .85 else 2)
        d = (at - a) % TAU; v = np.exp(-((r - q) / w) ** 2) * np.clip(1 - d / long, 0, 1) ** 1.6 * s.uniform(0.35, 1)  # bright at the head, thin at the tail
        k = np.clip((q - 0.24) / 0.5, 0, 1); c = np.array([1, 0.72, 0.36]) * (1 - k) + (np.array([0.35, 0.6, 1]) if s.random() < .6 else np.array([0.78, 0.4, 1])) * k
        rgb = rgb * (al / np.maximum(al + v, 1e-5))[..., None] + c * (v / np.maximum(al + v, 1e-5))[..., None]; al = np.minimum(al + v, 1)
    save('prism_swirl', np.clip(rgb + 0.45 * np.clip(al - 0.6, 0, 1)[..., None], 0, 1), al * (1 - ss(0.86, 0.99, r)) * ss(0.17, 0.24, r))

def rift(w=512, h=1024):  # a tear in the air: black inside with a few stars, a white edge; the game gives the edge its colour
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); x = (x + 0.5) / w * 2 - 1; y = 1 - (y + 0.5) / h * 2
    n = np.random.default_rng(12); bend = gaussian_filter1d(n.normal(size=h), 60); bend *= 0.07 / np.abs(bend).max()
    side = []
    for _ in range(2):
        points = np.interp(np.arange(h), np.sort(np.r_[0, n.integers(20, h - 20, 26), h]), n.uniform(0.55, 1.15, 28))  # splinters instead of a smooth lens
        side.append(points * 0.42 * np.clip(1 - np.abs(y[:, 0] / 0.84) ** 1.5, 0, 1))
    off = x - bend[:, None]; d = np.where(off > 0, off - side[0][:, None], -off - side[1][:, None])  # below 0 inside
    from scipy.ndimage import distance_transform_edt as far
    inner = (d < 0) & (np.abs(y) < 0.84); d = gaussian_filter(np.where(inner, -far(inner), far(~inner)) / (w / 2), 1)
    rim = np.exp(-(np.abs(d) / 0.028) ** 1.5); glow = 0.62 * np.exp(-np.clip(d, 0, 9) / 0.13) * (d > 0) + 0.5 * np.exp(-np.clip(-d, 0, 9) / 0.07) * (d <= 0)
    cloud = np.clip(fbm(h, w, 7, 4, 200) - 0.45, 0, 1) * 0.9
    light = np.maximum(rim, glow); inside = ss(0.015, -0.015, d)
    for _ in range(90):
        i, j = n.integers(20, h - 20), n.integers(20, w - 20)
        if d[i, j] < -0.05: light[i:i + 2, j:j + 2] = 0.9
    value = np.maximum(light, cloud * inside)
    end = ss(1, 0.86, np.abs(x)) * ss(1, 0.86, np.abs(y))
    save('prism_rift', np.clip(value, 0, 1)[..., None] * np.ones(3) * inside[..., None] + (1 - inside[..., None]), np.maximum(light, inside * 0.97) * end)
hole(); disk(); cloud(); rift(); swirl()
