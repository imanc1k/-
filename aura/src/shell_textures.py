"""Aura bodies (looping 4x4 flipbooks) and floor sigils. Usage: shell_textures.py OUT_DIR [fire|ice|atom|sigils]"""
import sys, numpy as np, cv2
OUT, WHAT = sys.argv[1], sys.argv[2]
N, F = 256, 16
SS = 2; n = N*SS
X, Y = np.meshgrid((np.arange(n)+.5)/n*2-1, 1-(np.arange(n)+.5)/n)          # x -1..1, y 0 floor .. 1 top
ss = lambda a, b, v: (lambda t: t*t*(3-2*t))(np.clip((v-a)/(b-a), 0, 1))
def pn(x, y, py, seed):
    """2D gradient noise, periodic in y with integer period py"""
    g = np.random.default_rng(seed).uniform(0, 2*np.pi, (64, py)); xi, yi = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-xi, y-yi
    u, v = (t**3*(t*(6*t-15)+10) for t in (fx, fy)); r = 0
    for a in (0, 1):
        for b in (0, 1):
            an = g[(xi+a) % 64, (yi+b) % py]; r = r+(np.cos(an)*(fx-a)+np.sin(an)*(fy-b))*(u if a else 1-u)*(v if b else 1-v)
    return r*1.5
def ramp(v, k, c): c = np.array(c, float); return np.dstack([np.interp(v, k, c[:, i]) for i in range(3)])
def width(y): return .60*ss(-.10, .16, y)**.8*(1-ss(.18, 1.02, y))**.72+.02
def turb(t, seed, fx=3.2):
    """upward-moving turbulence; everything travels a whole number of periods per loop"""
    w = pn(X*1.6+9, Y*2-t*2, 2, seed+7)*.16
    a = pn((X+w)*fx+20, Y*3-t*3, 3, seed)
    b = pn((X+w)*fx*2+30, Y*6-t*6*1, 6, seed+1); c = pn((X+w)*fx*4+40, Y*10-t*10, 10, seed+2)
    return a, b, c
def frame(kind, t):
    ay = np.abs(X)
    if kind == "ice":  # faceted: the density is constant inside polygons that drift upwards
        r = np.random.default_rng(5); P = r.uniform(0, 1, (150, 2)); P[:, 0] = P[:, 0]*2-1; best = np.full(X.shape, 9.); sec = best.copy(); cx, cy = best*0, best*0; tone = best*0; tn = r.uniform(0, 1, 150)
        for i, (px, py) in enumerate(P):
            for s in (-1, 0, 1):
                yy = (py+t) % 1+s; d = np.hypot((X-px)*1.9, (Y-yy)*.95); m = d < best; sec = np.where(m, best, np.minimum(sec, d)); cx, cy, tone = np.where(m, px, cx), np.where(m, yy, cy), np.where(m, tn[i], tone); best = np.where(m, d, best)
        w = width(np.clip(cy, 0, 1)); D = 1-np.abs(cx)/w+(tone-.5)*.9; edge = ss(.0, .012, sec-best); rim = 1-ss(.0, .05, sec-best)
        fade = ss(-.02, .07, Y)*ss(1.0, .86, Y)*ss(1, .88, ay); on = ss(.02, .10, D); hollow = ss(1.15, .35, D)
        a = on*fade*(.16+.50*hollow*(.35+.65*tone)+.45*rim*hollow); v = np.clip(.12+.50*tone*hollow+.45*rim*hollow+.25*ss(.45, 0, D), 0, 1)
        return np.dstack([ramp(v, [0, .4, .75, 1], [[.02, .22, .85], [.08, .52, 1], [.30, .84, 1], [.86, .99, 1]]), np.clip(a, 0, 1)])
    fx = 3.0 if kind == "fire" else 4.2
    a, b, c = turb(t, 11 if kind == "fire" else 40, fx); sway = pn(Y*0+3.3, Y*2-t*2, 2, 77)*.22*Y
    w = width(Y); s = np.abs(X+sway)/w
    if kind == "fire":
        D = 1-s+(a*.85+b*.42+c*.16)*(.35+.95*Y); D -= ss(.62, 1.0, Y)*.55
        D2 = 1-s+(a*.7-b*.5+c*.25)*(.5+.8*Y)-.28                                   # second, inner sheet of flame
        on = ss(0, .07, D); rim = np.exp(-((D-.20)/.15)**2); inner = np.exp(-((D2-.12)/.10)**2)*ss(.1, .3, D); hollow = ss(1.0, .30, D)
        v = np.clip(.10+.62*ss(0, .34, D)*(.45+.55*hollow)+.42*rim+.45*inner-.30*ss(.45, 1, Y), 0, 1); al = on*(.30+.55*hollow+.25*rim+.35*inner)
        rgb = ramp(v, [0, .3, .58, .82, 1], [[.42, .02, 0], [.86, .13, .01], [1, .42, .04], [1, .76, .22], [1, .95, .66]])
    else:
        D = 1-s+(a*.95+b*.30)*(.40+1.0*Y)-ss(.62, 1, Y)*.55
        fil = np.exp(-(np.abs(b*.8+a*.5+c*.12)/.028)**1.2)*ss(.15, .3, Y+.2*a)                          # thin bright filaments inside the plasma
        on = ss(0, .10, D); rim = np.exp(-((D-.12)/.10)**2); hollow = ss(1.0, .25, D)
        v = np.clip(.26+.40*hollow*ss(0, .3, D)*(.6+.8*np.clip(a+.3, 0, 1))+.60*rim+.75*fil*hollow, 0, 1); al = on*(.34+.42*hollow+.45*rim+.5*fil*hollow)
        rgb = ramp(v, [0, .35, .7, 1], [[.28, .03, .80], [.62, .15, 1], [.95, .55, 1], [1, .96, 1]])
    return np.dstack([rgb, np.clip(al, 0, 1)*ss(-.01, .09, Y)*ss(1, .93, Y)*ss(1, .9, ay)])
def shrink(im, k): p = im.copy(); p[..., :3] *= p[..., 3:]; p = cv2.resize(p, None, fx=1/k, fy=1/k, interpolation=cv2.INTER_AREA); p[..., :3] /= np.maximum(p[..., 3:], 1e-4); return p
def save(name, im): cv2.imwrite(f"{OUT}/{name}.png", (np.clip(im[..., [2, 1, 0, 3]], 0, 1)*255).round().astype(np.uint8))
if WHAT != "sigils":
    fr = [shrink(frame(WHAT, i/F), SS) for i in range(F)]; save(f"shell_{WHAT}_4x4", np.vstack([np.hstack(fr[i:i+4]) for i in range(0, 16, 4)]))
else:
    m = 1024; x, y = np.meshgrid((np.arange(m)+.5)/m*2-1, 1-(np.arange(m)+.5)/m*2); r = np.hypot(x, y); th = np.arctan2(y, x); line = lambda d, w: np.exp(-(d/w)**2)
    def glow(I, k, c, edge=.97): I = I+cv2.GaussianBlur(I, (0, 0), 14)*.55; v = np.clip(I, 0, 1); return np.dstack([ramp(v, k, c), np.clip(I*1.2, 0, 1)*ss(1, edge, r)])
    # fire: a burning ring whose tongues are swept round like a turbine
    sw = (th+2.6*r)/(2*np.pi); q = pn(r*5-0, sw*22, 22, 3)*.6+pn(r*11, sw*44, 44, 4)*.35+pn(r*2, sw*9, 9, 5)*.5
    D = q*.55+ss(.40, .52, r)*(1-ss(.50, .97, r)*1.25)-.10; body = ss(0, .10, D)*ss(.36, .50, r); hot = np.exp(-((D-.16)/.14)**2)*body
    st = ss(-.05, .45, q); I = body*(.10+.50*st)*ss(1.0, .55, r)**.6+hot*.38+line(r-.47, .010)*.9+line(r-.42, .004)*.6
    k = np.round(th/(np.pi/6))*(np.pi/6); u, w = r*np.cos(th-k), r*np.sin(th-k); I += ss(.012, .004, np.abs(np.abs(w)-(.36-u)*.35))*ss(.24, .25, u)*ss(.37, .36, u)*.8  # twelve small flames pointing out
    save("sigil_fire", glow(I, [0, .35, .7, 1], [[.55, .04, 0], [.95, .26, .02], [1, .66, .14], [1, .94, .62]]))
    # atom: three orbits inside a graduated ring
    I = line(r-.90, .007)+line(r-.80, .004)*.7+(np.cos(th*72) > .8)*ss(.815, .825, r)*ss(.875, .865, r)*.65
    for j in range(3):
        a = j*np.pi/3+np.pi/2; u, w = x*np.cos(a)+y*np.sin(a), -x*np.sin(a)+y*np.cos(a); R = np.hypot(u/.74, w/.25); g = np.hypot(u/.74**2, w/.25**2)/np.maximum(R, .01); I += line((R-1)/np.maximum(g, .01), .009)
        for sg in (-1, 1): I += np.exp(-(np.hypot(u-sg*.74, w)/.028)**4)
    I += np.exp(-(r/.10)**2)*.8+line(r-.14, .005)*.8; save("sigil_atom", glow(I, [0, .35, .7, 1], [[.25, .03, .75], [.60, .16, 1], [.92, .52, 1], [1, .95, 1]]))
