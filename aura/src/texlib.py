"""Shared helpers for the procedural textures (argv[1] = output folder)."""
import sys, numpy as np, cv2
out = sys.argv[1]
rng = np.random.default_rng(11)

def noise(x, y, z, pz, seed):
    """3D gradient noise, periodic in z with integer period pz."""
    r = np.random.default_rng(seed)
    P = 64
    g = r.normal(size=(P, P, pz, 3)); g /= np.linalg.norm(g, axis=-1, keepdims=True)
    xi, yi, zi = (np.floor(v).astype(int) for v in (x, y, z))
    f = [x - xi, y - yi, z - zi]
    u, v, w = (t**3 * (t * (6*t - 15) + 10) for t in f)
    res = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                G = g[(xi+a) % P, (yi+b) % P, (zi+c) % pz]
                d = G[..., 0]*(f[0]-a) + G[..., 1]*(f[1]-b) + G[..., 2]*(f[2]-c)
                res = res + d*(u if a else 1-u)*(v if b else 1-v)*(w if c else 1-w)
    return res * 1.6

def ss(a, b, x):
    t = np.clip((x-a)/(b-a), 0, 1); return t*t*(3-2*t)

def colorize(I):
    """intensity -> RGBA float: deep blue -> cyan-blue -> white, alpha = brightness."""
    stops = [0, .25, .6, 1.0]
    cols = np.array([[.05,.25,.75],[.16,.50,1.],[.55,.85,1.],[1.,1.,1.]])
    c = np.clip(I, 0, 1)
    rgb = np.stack([np.interp(c, stops, cols[:, k]) for k in range(3)], -1)
    return np.dstack([rgb, np.clip(I*1.15, 0, 1)])

def save(name, rgba):
    a = (np.clip(rgba, 0, 1)*255+.5).astype(np.uint8)
    cv2.imwrite(f"{out}/{name}.png", a[..., [2, 1, 0, 3]])

