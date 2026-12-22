"""Cartoon textures for the light-rain ability. Usage: rain_textures.py OUT_DIR"""
from texlib import *
def blur(a, s): return cv2.GaussianBlur(a, (0, 0), s)
def grid(w, h): 
    y, x = np.mgrid[0:h, 0:w]; return (x+.5)/w, (y+.5)/h
def gold(core, glow):
    """white-hot core, yellow rim, amber glow"""
    c = np.clip(core, 0, 1)[..., None]; rim = np.clip(blur(core, 5)*1.8, 0, 1)[..., None]
    rgb = np.array([1., .62, .04])*(1-rim)+np.array([1., .86, .25])*rim; rgb = rgb*(1-c)+np.array([1., 1., .94])*c
    return np.dstack([rgb, np.clip(np.maximum(core, blur(core, 6)*.9+blur(core, glow)*.9), 0, 1)])
def jag(n, amp, seed):
    r = np.random.default_rng(seed); p = np.linspace(0, 1, n); return p, r.uniform(-amp, amp, n)

# Ray, sky end on the left, ground end on the right (length runs along the image width).
W, H = 1024, 256; u, v = grid(W, H); v = (v-.5)*2
def ray(broken):
    a = np.interp(u, *jag(26, .09, 5)); b = np.interp(u, *jag(26, .09, 6)); half = .05+.33*ss(0, .75, u)
    I = ss(.03, -.03, v-(half+a)) * ss(.03, -.03, -(half+b)-v)
    if broken:
        r = np.random.default_rng(9); I = 0*u; x = .02
        while x < .97:
            L = r.uniform(.03, .07)+.07*x; c = x+L/2; w = (.10+.28*x)*r.uniform(.7, 1.1); o = r.uniform(-.12, .12)
            I = np.maximum(I, ss(.04, -.04, np.abs(v-o)/w+np.abs(u-c)/(L/2)-1)); x += L+r.uniform(.015, .06)*(1.4-x)
    e = ss(0, .10, 1-np.abs(v))*ss(0, .012, u)*ss(0, .006, 1-u); return gold(I, 16)*np.dstack([u*0+1]*3+[e])
for name, b in (("rain_ray", False), ("rain_ray_broken", True)): save(name, np.rot90(ray(b), -1))   # sky end on top

n = 512; x, y = grid(n, n); x = x*2-1; y = 1-y*2
top = np.abs(x)/.26+np.abs(y-.30)/.40; tail = np.abs(x)/np.maximum(.20*np.clip((y+.92)/1.1, 0, 1)**2.2, 1e-3)
dia = np.maximum(ss(1.03, .97, top), ss(1.1, .9, tail)*(y < .2)*(y > -.92)); save("rain_star", gold(dia, 18)*np.dstack([x*0+1]*3+[ss(1, .9, np.maximum(abs(x), abs(y)))]))
r = np.hypot(x, y); th = np.degrees(np.arctan2(y, x)) % 360
save("rain_disc", gold(ss(.80, .77, r), 16)*np.dstack([x*0+1]*3+[ss(1, .92, r)]))
arc = lambda a0, a1: np.clip(np.minimum(((th-a0) % 360)/25, ((a1-th) % 360)/25), 0, 1)*(((th-a0) % 360) < ((a1-a0) % 360))
rg = ss(1, .6, np.abs(r-.80)/(.030+.03*arc(200, 340)))*np.maximum(arc(20, 5), .0)+ss(1, .6, np.abs(r-.52)/.026)*arc(190, 60)
save("rain_ring", gold(np.clip(rg, 0, 1), 10)*np.dstack([x*0+1]*3+[ss(1, .92, r)]))

def crown(seed, spikes, spread, width, light, dark, line, flat, hold, name):
    """4x4 flipbook: a cluster of jagged spikes shoots up from the bottom centre, then breaks apart."""
    r = np.random.default_rng(seed); Z = 1024; frames = []; sp = []
    for k in range(spikes):
        a = np.radians(-spread+2*spread*(k+.5)/spikes+r.uniform(-9, 9)); up = np.cos(a)
        sp.append((a, r.uniform(.45, 1.0)*(.55+.45*up), width*r.uniform(.7, 1.3), r.uniform(-.06, .06, (2, 5)), r.uniform(0, .16)))
    sp.sort(key=lambda s: -s[1])
    for f in range(16):
        t = f/15; im = np.zeros((Z, Z, 4), np.uint8); O = np.array([Z/2, Z*.90])
        for a, L, w, j, d in sp:
            g = np.clip((t-d*.6)/.16, 0, 1); g = 1-(1-g)**3; e = np.clip((t-hold-d)/(.97-hold-d), 0, 1)
            if g <= 0 or e >= 1: continue
            di = np.array([np.sin(a), -np.cos(a)]); si = np.array([-di[1], di[0]]); ln = L*.80*Z*g; hw = w*Z*(1-e)
            s0 = ln*.75*e**1.5; pts = lambda sd, q: O+di*(s0+(ln-s0)*q)+si*sd*hw*(1-q)**.8
            q = np.linspace(0, .9, 5)
            Lf = [pts(1+j[0][i]*6, q[i]) for i in range(5)]; Rt = [pts(-1+j[1][i]*6, q[i]) for i in range(5)]; tip = O+di*ln
            if e > 0: Lf = [O+di*s0]+Lf[1:]; Rt = [O+di*s0]+Rt[1:]
            P = np.array(Lf+[tip]+Rt[::-1]); mid = [pts(j[0][i]*4, q[i]) for i in range(5)]
            cv2.fillPoly(im, [np.int32(P)], light+(255,)); cv2.fillPoly(im, [np.int32(np.array(mid+[tip]+Rt[::-1]))], dark+(255,))
            cv2.polylines(im, [np.int32(P)], True, line+(255,), 5)
            if e > .05:                                  # loose fragments
                for i in range(2):
                    c = O+di*ln*(1+.25*e*(i+1))+si*hw*(i-.5)*3; s = w*Z*.55*(1-e)
                    cv2.fillPoly(im, [np.int32([c+di*s*1.8, c+si*s, c-di*s*1.3, c-si*s*.8])], light+(255,))
        a4 = im.astype(np.float32)/255; a4[..., :3] *= a4[..., 3:]; a4 = cv2.resize(a4, (256, 256), interpolation=cv2.INTER_AREA)
        yy, xx = np.mgrid[0:256, 0:256]; m = ss(0, 10, np.minimum.reduce([xx, yy, 255-xx, 255-yy])); al = a4[..., 3:]
        frames.append(np.dstack([np.where(al > 1e-3, a4[..., :3]/np.maximum(al, 1e-3), np.array(light)/255), al*m[..., None]]))
    save(name, np.vstack([np.hstack(frames[i*4:i*4+4]) for i in range(4)]))
crown(3, 11, 72, .085, (199, 160, 134), (150, 112, 104), (112, 80, 82), 0, .50, "rain_spikes")
crown(12, 17, 88, .040, (240, 252, 255), (165, 214, 240), (120, 180, 225), 1, .22, "rain_splash")
