"""Textures for the combat effects. Usage: fx_textures.py OUT_DIR"""
from texlib import *
def grid(n):
    y, x = np.mgrid[0:n, 0:n]; return (x+.5)/n*2-1, 1-(y+.5)/n*2
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)

# Slash: crescent from 0 deg (tail) to 160 deg (head), counter-clockwise.
x, y = grid(1024); r = np.hypot(x, y); a = np.degrees(np.arctan2(y, x)); a = np.where(a < -90, a+360, a)
u = np.clip(a/160, 0, 1); z = x*0+.5
body = ss(0, .75, u)*ss(162, 150, a)*ss(-2, 6, a)
w = .015+.20*np.sin(np.pi*np.clip(u, 0, 1)**1.5)**.8
d = (.90-r)/w                                   # 0 at the outer edge, 1 at the inner edge
streak = .5+.9*noise(r*46+20, a*.035+10, z, 2, 41)+.5*noise(r*110+20, a*.05+30, z, 2, 42)
fill = ss(1, 0, d)*(d > 0)*np.clip(streak, 0, 1.5)
I = (np.exp(-((r-.89)/.010)**2)*1.5 + fill**1.3*.95)*body
I = I + blur(I, 7)*.5 + blur(I, 22)*.45
I *= ss(1, .95, r)
save("fx_slash", colorize(I)); save("fx_slash_mirror", colorize(I[:, ::-1]))

# Impact star: uneven sharp spikes around a hot core.
x, y = grid(512); r = np.hypot(x, y); th = np.arctan2(y, x); I = np.exp(-(r/.13)**2)*1.6
for k in range(22):
    c = 2*np.pi*k/22+rng.normal(0, .09); L = rng.uniform(.45, .97)*(1 if k % 3 else .97); dw = np.abs((th-c+np.pi) % (2*np.pi)-np.pi)*r
    I = np.maximum(I, ss(1, .55, dw/(.034*(1-np.clip(r/L, 0, 1))+1e-4))*(r < L)*1.1)
I = (I+blur(I, 6)*.5+blur(I, 20)*.4)*ss(1, .85, r); save("fx_impact", colorize(I))

# Ground cracks: branching glowing fractures.
n = 1024; img = np.zeros((n, n), np.float32); scorch = np.zeros_like(img)
def crack(p, ang, L, wd, depth):
    steps = int(L/16)
    for i in range(steps):
        ang += rng.normal(0, .33); q = p+16*np.array([np.cos(ang), np.sin(ang)]); t = wd*(1-i/steps)+1
        cv2.line(img, tuple(int(v) for v in p), tuple(int(v) for v in q), 1.0, max(1, int(t)), cv2.LINE_8)
        if depth and rng.random() < .20: crack(q, ang+rng.choice([-1, 1])*rng.uniform(.5, 1.0), L*(1-i/steps)*.55, t*.65, depth-1)
        p = q
for k in range(11): crack(np.array([512., 512.]), 2*np.pi*k/11+rng.normal(0, .15), rng.uniform(300, 440), 11, 2)
x, y = grid(n); r = np.hypot(x, y); img = blur(img, 1)*ss(.98, .55, r); I = img*1.1+blur(img, 7)*.7+blur(img, 25)*.8+np.exp(-(r/.12)**2)
c = colorize(I); dark = ss(.8, .0, r)*.5; al = np.maximum(c[..., 3], dark); mix = (c[..., 3]/np.maximum(al, 1e-4))[..., None]
save("fx_crack", np.dstack([c[..., :3]*mix, al*ss(1, .9, r)]))

# Neutral dust puff (tinted in game).
x, y = grid(512); r = np.hypot(x, y); z = x*0+.5
f = sum(noise(x*2.4*2**o+20, y*2.4*2**o+20, z, 2, 60+o)/2**o for o in range(5))
al = np.clip(ss(.95, .2, r+.38*f)*(.72+.5*f), 0, 1)*ss(1, .85, r)
sh = np.clip(.80+.30*noise(x*2.4+20, y*2.4+20.5, z, 2, 60)+.12*y, 0, 1); save("fx_dust", np.dstack([sh, sh, sh, al]))

# White versions, so the game can tint them any colour.
x, y = grid(512); r = np.hypot(x, y)
def white(name, I): save(name, np.dstack([np.ones(I.shape+(3,)), np.clip(I, 0, 1)]))
white("fx_ring_white", (np.exp(-((r-.86)/.018)**2)*1.3+.45*np.exp(-((r-.85)/.055)**2))*ss(1, .95, r))
white("fx_glow_white", np.exp(-(r/.12)**2)+.55*np.exp(-r/.17)*ss(1, .5, r))
for n in ("fx_impact",):
    a = cv2.imread(f"{out}/{n}.png", -1)[..., 3].astype(float)/255; white(n+"_white", a)
