"""Textures for the ice mode. Usage: ice_textures.py OUT_DIR"""
from texlib import *
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)
def grid(n):
    y, x = np.mgrid[0:n, 0:n]; return (x+.5)/n*2-1, 1-(y+.5)/n*2
def ice(I):
    """deep blue -> cyan -> white by intensity"""
    I = np.clip(I, 0, 1.6); c = np.array([[.05, .22, .95], [.18, .62, 1.], [.62, .93, 1.], [1, 1, 1]]); k = np.array([0, .35, .75, 1.15])
    return np.dstack([np.interp(I, k, c[:, i]) for i in range(3)]+[np.clip(I*1.25, 0, 1)])
z = lambda x: x*0+.5
x, y = grid(512); r = np.hypot(x, y); th = np.arctan2(y, x); edge = ss(1, .93, r)
star = lambda a, b, L: np.clip(np.exp(-np.abs(a)/.012/(1-np.minimum(np.abs(b)/L, .999)))*(np.abs(b) < L), 0, 1)
shell = np.exp(-((r-.78)/.022)**2)*1.35+np.exp(-((r-.78)/.075)**2)*.6
inside = (r < .78)*(.10+.42*ss(.15, .78, r)**3+.75*np.exp(-(((x-.05)/.42)**2+((y+.36)/.27)**2))+.18*noise(x*5+20, y*5+20, z(x), 4, 31)*ss(.9, .2, r))
save("ice_orb", ice((shell+np.clip(inside, 0, 1.2)+np.exp(-(np.maximum(r-.78, 0)/.09)**2)*.35*(r > .78))*edge))
spark = star(x, y, .75)+star(y, x, .75)+np.exp(-(r/.07)**2)*1.3+np.exp(-(r/.22)**2)*.35; save("ice_spark", ice(spark*edge))
x, y = grid(1024); r = np.hypot(x, y); th = np.arctan2(y, x)
flare = np.exp(-np.abs(x)/(.004+.09*np.clip(1-np.abs(y)/.97, 0, 1)**3.2))*(np.abs(y) < .97)+np.exp(-np.abs(y)/(.003+.06*np.clip(1-np.abs(x)/.97, 0, 1)**3.2))*(np.abs(x) < .97)+np.exp(-(r/.10)**2)*1.4+np.exp(-(r/.25)**2)*.35
save("ice_flare", ice(flare*ss(1, .9, np.maximum(abs(x), abs(y)))))
# floor: soft spiral arms with a thin bright rim that is stronger on one side
a = th+3.4*np.log(r+.08); sw = .5+.5*np.sin(a*3+2.2*noise(x*3+20, y*3+20, z(x), 4, 32)); f = noise(r*14+20, (np.sin(a)+1)*1.5+10, (np.cos(a)+1)*1.5+10, 4, 33)
I = (.16+.40*sw**3+.25*np.clip(f, 0, 1))*ss(.93, .55, r)*ss(.02, .2, r)+(np.exp(-((r-.90)/.010)**2)*1.1+np.exp(-((r-.90)/.035)**2)*.45)*(.25+.75*ss(-.6, .9, np.sin(th)))
save("ice_floor", ice(I*ss(1, .97, r)))
# frost thrown over the floor by the landing: broken plates that thin out towards the rim
v = np.random.default_rng(8).uniform(-1, 1, (900, 2)); d1 = np.full(x.shape, 9., np.float32); d2 = d1.copy(); ci = np.zeros(x.shape, int)
for i, (cx, cy) in enumerate(v):
    d = np.hypot(x-cx, y-cy).astype(np.float32); m = d < d1; d2 = np.where(m, d1, np.minimum(d2, d)); ci = np.where(m, i, ci); d1 = np.where(m, d, d1)
cr = np.hypot(*v.T); keep = np.random.default_rng(9).random(900) > np.clip((cr-.25)/.65, 0, 1)**.7; tone = np.random.default_rng(10).uniform(.12, .8, 900)
plate = keep[ci]*ss(.004, .014, d2-d1); I = plate*(tone[ci]+.35*np.exp(-(r/.35)**2))+blur(plate.astype(np.float32), 12)*.12; save("ice_frost", ice(I*ss(1, .9, r)))
# snowflake
x, y = grid(256); r = np.hypot(x, y); I = x*0
for k in range(6):
    c, s = np.cos(np.pi*k/3+np.pi/6), np.sin(np.pi*k/3+np.pi/6); u, w = x*c+y*s, -x*s+y*c
    seg = lambda px, py, qx, qy: np.hypot(u-px-(t := np.clip(((u-px)*(qx-px)+(np.abs(w)-py)*(qy-py))/((qx-px)**2+(qy-py)**2), 0, 1))*(qx-px), np.abs(w)-py-t*(qy-py))
    d = np.minimum.reduce([seg(0, 0, .84, 0), seg(.42, 0, .64, .22), seg(.62, 0, .78, .16), seg(.2, 0, .32, .13)]); I = np.maximum(I, ss(.055, .02, d))
save("ice_flake", ice((I*1.15+blur(I, 6)*.5)*ss(1, .92, r)))
# clouds: 2x2 different puffs, white, tinted in game
n = 512; X, Y = grid(n); R = np.hypot(X, Y*1.35); fr = []
for k in range(4):
    N = lambda f, s: noise(X*f+20, Y*f+20, z(X)+k, 8, s+k)
    q = N(2.2, 40)+.55*N(4.6, 50)+.3*N(9.5, 60)+.15*N(20, 70); al = ss(.0, .75, 1.05-R*1.25+.85*q*.8)*ss(.98, .70, np.hypot(X, Y)); sh = np.clip(.80+.28*Y+.22*q, .45, 1)
    fr.append(np.dstack([sh*.93, sh*.97, sh*0+np.clip(sh+.1, 0, 1), al*.85]))
save("ice_cloud", np.vstack([np.hstack(fr[:2]), np.hstack(fr[2:])]))
