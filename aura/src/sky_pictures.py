"""The sky of the wind hero's ultimate, marched through real volumes of cloud: light goes through them, the rims shine against the sun. Needs numba.
Usage: sky_pictures.py OUT_DIR [small] -> cloud_a..d.png (single banks, the sun behind them), cloud_deck.png (the sea of clouds from above, closes on itself),
sky_1..3.png (the whole horizon, 120 degrees each, the sun in the middle of the first)"""
import numpy as np, sys, cv2
from numba import njit, prange
from scipy.ndimage import gaussian_filter
out, small = sys.argv[1], len(sys.argv) > 2
N = 128
@njit(parallel=True, fastmath=True)
def worley(n, cells, pts):  # 1 in the middle of a cell, 0 at its edge; closes on itself
    o = np.zeros((n, n, n), np.float32)
    for a in prange(n):
        for b in range(n):
            for c in range(n):
                p = (a / n * cells, b / n * cells, c / n * cells); m = 9.
                ia, ib, ic = int(p[0]), int(p[1]), int(p[2])
                for i in range(ia - 1, ia + 2):
                    for j in range(ib - 1, ib + 2):
                        for k in range(ic - 1, ic + 2):
                            q = pts[i % cells, j % cells, k % cells]; d = (i + q[0] - p[0]) ** 2 + (j + q[1] - p[1]) ** 2 + (k + q[2] - p[2]) ** 2
                            if d < m: m = d
                o[a, b, c] = 1 - min(m ** .5, 1.)
    return o
r = np.random.default_rng(7); W_ = lambda c: worley(N, c, r.random((c, c, c, 3)))
def soft(sig, seed): g = gaussian_filter(np.random.default_rng(seed).normal(size=(N, N, N)), sig, mode='wrap').astype(np.float32); g -= g.min(); return g / g.max()
shape = .52 * W_(4) + .3 * W_(8) + .18 * W_(16); per = .6 * soft(12, 1) + .4 * soft(6, 2); shape = (.72 * (shape - shape.min()) / np.ptp(shape) + .28 * (per - per.min()) / np.ptp(per)).astype(np.float32)
fine = .55 * W_(6) + .3 * W_(13) + .15 * W_(26); fine = ((fine - fine.min()) / np.ptp(fine)).astype(np.float32)
cover = gaussian_filter(np.random.default_rng(3).normal(size=(256, 256)), 13, mode='wrap') * 2 + gaussian_filter(np.random.default_rng(4).normal(size=(256, 256)), 6, mode='wrap') * .7
cover = ((cover - cover.min()) / np.ptp(cover)).astype(np.float32)
@njit(fastmath=True, inline='always')
def tri(t, x, y, z):
    n = t.shape[0]; x = x * n; y = y * n; z = z * n; i = int(np.floor(x)); j = int(np.floor(y)); k = int(np.floor(z)); u = x - i; v = y - j; w = z - k; s = 0.
    for a in range(2):
        for b in range(2):
            for c in range(2): s += t[(i + a) % n, (j + b) % n, (k + c) % n] * (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w)
    return s
@njit(fastmath=True, inline='always')
def bi(t, x, y):
    n = t.shape[0]; x = x * n; y = y * n; i = int(np.floor(x)); j = int(np.floor(y)); u = x - i; v = y - j
    return (t[i % n, j % n] * (1 - u) + t[(i + 1) % n, j % n] * u) * (1 - v) + (t[i % n, (j + 1) % n] * (1 - u) + t[(i + 1) % n, (j + 1) % n] * u) * v
@njit(fastmath=True, inline='always')
def dens(sh, fi, co, x, y, z, kind, detail):  # one unit of length is the thickness of the sea; y up, the tops are near 1
    if kind == 0:  # the sea
        if y > 2.4 or y < 0: return 0.
        c = bi(co, x / 16, z / 16); top = .62 + 1.35 * c * c; e = (top - y) / (.5 + .5 * c)
    else:  # one bank that ends on every side
        q = 1 - (x / 1.25) ** 2 - (z / .7) ** 2; hill = .62 + .4 * bi(co, x * .2 + kind * .23, z * .2 + kind * .37) + .1 * np.cos(x * 3.1 + kind * 1.7)
        if q < 0: return 0.
        e = min((hill * q ** .45 - .05 - y) / .62, (y + .62) / .34 * 1.0, q * 1.5)
    if e <= 0: return 0.
    if e > 1: e = 1.
    f = 2. if kind == 0 else 1.55; s = tri(sh, x / f + kind * .31, y / f, z / f + kind * .17); d = s - (1 - e) * (.86 if kind == 0 else 1.02) - (.06 if kind == 0 else .13)
    if d <= 0: return 0.
    if detail: d -= (1 - tri(fi, x / .62, y / .62, z / .62)) * .3 * (1 - min(d * 1.9, 1.))
    return max(min(d * 5., 1.), 0.)
@njit(fastmath=True, inline='always')
def hg(g, c): return (1 - g * g) / (1 + g * g - 2 * g * c) ** 1.5 * .25
@njit(fastmath=True)
def ray(sh, fi, co, ox, oy, oz, dx, dy, dz, t0, t1, step, grow, kind, sx, sy, sz, thick, haze, res):  # res: r g b clear distance
    T = 1.; cr = cg = cb = 0.; t = t0; mu = dx * sx + dy * sy + dz * sz; far = 0.; fw = 0.
    while t < t1 and T > .012:
        st = step * (1 + t * grow); x = ox + dx * t; y = oy + dy * t; z = oz + dz * t; d = dens(sh, fi, co, x, y, z, kind, t < 30)
        if d > .004:
            tau = 0.; l = .035
            for i in range(7):
                q = dens(sh, fi, co, x + sx * l, y + sy * l, z + sz * l, kind, i < 2); tau += q * l * .62; l *= 1.62
            tau *= thick; sun = 0.; a = 1.; b = 1.; g = 1.
            for i in range(4): sun += b * np.exp(-tau * a) * (.72 * hg(.62 * g, mu) + .28 * hg(-.22 * g, mu)); a *= .3; b *= .5; g *= .5
            powder = 1 - .55 * np.exp(-d * 5 - tau * .8); hi = min(max(y * .8 if kind == 0 else y + .45, 0.), 1.); amb = .16 + .84 * hi * hi; al = 1 - np.exp(-d * thick * st); w = T * al
            deep = np.exp(-tau * .05)  # what went a long way turns warm
            cr += w * (sun * powder * 7. + amb * .13); cg += w * (sun * powder * 7. * (.76 - .12 * deep) + amb * .19); cb += w * (sun * powder * 7. * (.78 - .34 * deep) + amb * .4)
            far += w * t; fw += w; T *= 1 - al
        t += st if d > .004 else st * 1.6
    res[0] = cr; res[1] = cg; res[2] = cb; res[3] = T; res[4] = far / max(fw, 1e-6)
def sun_at(el): e = np.radians(el); return 0., np.sin(e), np.cos(e)
@njit(parallel=True, fastmath=True)
def pano(sh, fi, co, W, H, s):
    img = np.zeros((H, W, 3), np.float32)
    for j in prange(H):
        res = np.zeros(5); el = np.radians((1 - (j + .5) / H) * 48 - 10)
        for i in range(W):
            az = np.radians((i + .5) / W * 360 - 60); dx = np.sin(az) * np.cos(el); dy = np.sin(el); dz = np.cos(az) * np.cos(el); mu = dx * s[0] + dy * s[1] + dz * s[2]
            e = max(np.sin(el), 0.); near = np.exp(-(1 - mu) * 2.2); k = np.exp(-e * 6.5); m = np.exp(-e * 2.2)
            lr = .34 + .8 * near; lg = .46 + .1 * near; lb = .68 - .44 * near
            R = lr * k + (1 - k) * (.13 * m + .02 * (1 - m)); G = lg * k + (1 - k) * (.3 * m + .07 * (1 - m)); B = lb * k + (1 - k) * (.72 * m + .27 * (1 - m))
            hr = R; hg_ = G; hb = B; ang = np.degrees(np.arccos(min(mu, 1.))); gl = 1.6 * np.exp(-ang / 4.5) + .55 * np.exp(-ang / 17); R += gl; G += gl * .6; B += gl * .22
            if ang < 1.5: R += 6.; G += 5.4; B += 4.4
            if el > .03: # thin veils of ice, very high
                q = 1 / (np.sin(el) + .12); u = dx * q; v = dz * q; n = .6 * bi(co, u * .07 + v * .02 + .2, v * .28) + .4 * bi(co, u * .2 + .5, v * .9 + u * .1); c = max(n - .5, 0.) * 1.5 * min(e * 5, 1.); c = min(c, .5); bright = .85 + .5 * near
                R += c * (bright - R * .8); G += c * (bright * .95 - G * .8); B += c * (bright * .93 - B * .8)
            oy = 2.1
            if dy < -.004 or True:
                t0 = .4; t1 = min(-oy / dy, 95.) if dy < -.0001 else min(.3 / max(dy, .0001), 95.)
                if t0 < t1:
                    ray(sh, fi, co, 0., oy, 0., dx, dy, dz, t0, t1, .035, .11, 0, s[0], s[1], s[2], 9., 0., res); a = 1 - res[3]; f = (1 - np.exp(-res[4] * .032)); gw = 1 + .5 * near
                    low = 1.05
                    R = R * res[3] + (res[0] * (1 - f) + a * f * hr * low * gw); G = G * res[3] + (res[1] * (1 - f) + a * f * hg_ * low * gw); B = B * res[3] + (res[2] * (1 - f) + a * f * hb * low)
            img[j, i, 0] = R; img[j, i, 1] = G; img[j, i, 2] = B
    return img
@njit(parallel=True, fastmath=True)
def bank(sh, fi, co, W, H, kind, s):
    img = np.zeros((H, W, 4), np.float32); c, n = np.cos(.16), np.sin(.16)
    for j in prange(H):
        res = np.zeros(5)
        for i in range(W):
            x = ((i + .5) / W - .5) * 2.6; y = (.5 - (j + .5) / H) * 1.95 + .1; ray(sh, fi, co, x, y * c + n * 1.4, y * n * 0 - 1.4 * c + 0., 0., -n, c, 0., 2.8, .018, 0., kind, s[0], s[1], s[2], 9., 0., res)
            img[j, i, 0] = res[0]; img[j, i, 1] = res[1]; img[j, i, 2] = res[2]; img[j, i, 3] = 1 - res[3]
    return img
@njit(parallel=True, fastmath=True)
def above(sh, fi, co, W, s):
    img = np.zeros((W, W, 3), np.float32)
    for j in prange(W):
        res = np.zeros(5)
        for i in range(W): ray(sh, fi, co, (i + .5) / W * 16., 2.3, (1 - (j + .5) / W) * 16., 0., -1., 0., 0., 2.3, .02, 0., 0, s[0], s[1], s[2], 9., 0., res); q = res[3]; img[j, i, 0] = res[0] + q * .12; img[j, i, 1] = res[1] + q * .17; img[j, i, 2] = res[2] + q * .3
    return img
def tone(c, k=.85):
    c = np.maximum(c, 0) * k; c = np.clip((c * (2.51 * c + .03)) / (c * (2.43 * c + .59) + .14), 0, 1) ** (1 / 1.75); g = c.mean(-1, keepdims=True); return np.clip(g + (c - g) * 1.22, 0, 1)
def save(name, rgb, a=None, size=None):
    p = (rgb * 255).astype(np.uint8)[..., ::-1]
    if a is not None: p = np.dstack([p, (np.clip(a, 0, 1) * 255).astype(np.uint8)])
    if size: p = cv2.resize(p, size, interpolation=cv2.INTER_AREA if p.shape[1] > size[0] else cv2.INTER_CUBIC)
    cv2.imwrite(f'{out}/{name}.png', p)
if __name__ == '__main__':
    z = 2 if small else 1; args = (shape, fine, cover)
    for i in range(4):
        b = bank(*args, 512 // z, 384 // z, i + 1, sun_at(24)); a = b[..., 3] * (1 - np.clip((np.linspace(0, 1, b.shape[0])[:, None] - .56) / .2, 0, 1) ** 1.5); save('cloud_' + 'abcd'[i], tone(b[..., :3] / np.maximum(a, 1e-3)[..., None]), a, (512, 384))
    save('cloud_deck', tone(above(*args, 1024 // z // z, sun_at(20)), .9), None, (1024, 1024))
    p = tone(pano(*args, 3072 // z, 512 // z, sun_at(8)))
    for i in range(3): save(f'sky_{i + 1}', p[:, i * 1024 // z:(i + 1) * 1024 // z], None, (1024, 512))
