"""Procedural textures for the electric aura. Usage: textures.py OUT_DIR"""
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

def energy(t, n=256, sup=3):
    m = n*sup
    y, x = np.mgrid[0:m, 0:m]; x = (x+.5)/m*2-1; y = 1-(y+.5)/m   # origin: bottom centre
    z = np.full_like(x, t*4)
    wx = noise(x*2.2+9, y*2.2+3, z, 4, 1); wy = noise(x*2.2+30, y*2.2+20, z, 4, 2)
    fx = noise(x*7+5, y*7+5, z, 4, 3); fy = noise(x*7+25, y*7+9, z, 4, 4)
    k = ss(.1, .8, y)
    X = x + (.30*wx + .10*fx)*k; Y = y + (.25*wy + .10*fy)*k + .05
    r = np.hypot(X, Y); th = np.arctan2(X, Y)
    n1 = noise(th*3.2+20, r*1.7+10, z, 4, 5)
    n2 = noise(th*6.5+40, r*3.0+30, z, 4, 6)
    patch = ss(-.12, .42, noise(x*2.6+12, y*2.6+40, z, 4, 7))
    core = np.exp(-np.abs(n1)/.013) + .65*np.exp(-np.abs(n2)/.012)*ss(-.1,.3,n1+.15)
    halo = np.exp(-np.abs(n1)/.085)
    wisps = np.exp(-np.abs(n2)/.06)*patch
    I = core*(.25+.95*patch) + .42*halo*patch + .22*wisps
    # soft fan-shaped fade so no hard card edge is ever visible
    mask = ss(1.0,.62,np.abs(x)) * ss(1.0,.68,y) * ss(0,.10,y) * ss(1.45,.8,np.abs(th)) 
    I = cv2.resize(I*mask, (n, n), interpolation=cv2.INTER_AREA)
    glow = cv2.GaussianBlur(I, (0,0), 5)*.55 + cv2.GaussianBlur(I, (0,0), 13)*.4
    edge = np.minimum.reduce([np.arange(n), np.arange(n)[::-1]]); e = ss(0, 14, edge)
    return (I + glow) * e[None, :] * e[:, None]

fr = [energy(i/16) for i in range(16)]
save("aura_energy_flipbook_4x4", colorize(np.vstack([np.hstack(fr[r*4:r*4+4]) for r in range(4)])))

def bolt(w=1024, h=256):
    """Horizontal lightning strip; both ends meet at mid height so it tiles along a Beam."""
    img = np.zeros((h*2, w*2), np.float32)
    def path(x0, y0, x1, y1, amp, d=8):
        p = np.array([[x0, y0], [x1, y1]], float)
        for _ in range(d):
            mid = (p[1:]+p[:-1])/2; mid[:, 1] += rng.normal(0, amp, len(mid)); amp *= .56
            q = np.empty((len(p)+len(mid), 2)); q[::2] = p; q[1::2] = mid; p = q
        return p
    def draw(p, v, t):
        l = np.zeros_like(img)
        cv2.polylines(l, [np.round(p*16).astype(np.int32)], False, float(v), t, cv2.LINE_AA if False else 8, 4)
        np.maximum(img, l, out=img)
    main = path(0, h, w*2, h, 62); draw(main, 1, 6)
    for i in rng.choice(np.arange(20, len(main)-60), 9, replace=False):
        L = rng.uniform(120, 330); s = main[i]
        draw(path(*s, min(s[0]+L, w*2-10), np.clip(s[1]+rng.choice([-1,1])*rng.uniform(50,130), 50, h*2-50), 22, 6), .6, 3)
    I = cv2.resize(img, (w, h), interpolation=cv2.INTER_AREA)
    pad = cv2.copyMakeBorder(I, 0, 0, 90, 90, cv2.BORDER_WRAP)
    g = cv2.GaussianBlur(pad,(0,0),3)*.8 + cv2.GaussianBlur(pad,(0,0),10)*.9
    e = ss(0, 26, np.minimum(np.arange(h), np.arange(h)[::-1]))
    return (I+g[:, 90:-90])*e[:, None]
save("aura_lightning_beam", colorize(bolt()))

n = 512; y, x = np.mgrid[0:n, 0:n]; x = (x+.5)/n*2-1; y = (y+.5)/n*2-1; r = np.hypot(x, y); z = x*0
f = sum(noise(x*2*2**o+20, y*2*2**o+20, z+.5, 2, 20+o)/2**o for o in range(4))
haze = np.clip(.55+.8*f, 0, 1)*ss(.97, .05, r)
save("aura_haze", np.dstack([np.full((n,n),.35), np.full((n,n),.68), np.ones((n,n)), haze*.8]))
n = 256; y, x = np.mgrid[0:n, 0:n]; x = (x+.5)/n*2-1; y = (y+.5)/n*2-1; r = np.hypot(x, y)
sp = np.exp(-(r/.10)**2) + .5*np.exp(-r/.16) + .7*np.exp(-np.abs(x)/.02-np.abs(y)/.25)+.4*np.exp(-np.abs(y)/.02-np.abs(x)/.15)
save("aura_spark", colorize(sp*ss(1,.5,r)))
n = 512; y, x = np.mgrid[0:n, 0:n]; x = (x+.5)/n*2-1; y = (y+.5)/n*2-1; r = np.hypot(x, y)
save("aura_ring", colorize((np.exp(-((r-.82)/.022)**2) + .45*np.exp(-((r-.80)/.07)**2)) * ss(1, .93, r)))
