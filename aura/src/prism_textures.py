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
