"""Textures of the ultimates. Usage: ult_textures.py OUT_DIR boom_fire|boom_ice|boom_atom|circle_fire|circle_ice|circle_atom|ground_fire|ground_ice|ground_atom|flow|aim"""
import sys, numpy as np, cv2
OUT, WHAT = sys.argv[1], sys.argv[2]
kind = WHAT.split("_")[-1]
ss = lambda a, b, v: (lambda t: t*t*(3-2*t))(np.clip((v-a)/(b-a), 0, 1))
line = lambda d, w: np.exp(-(d/w)**2)
def ramp(v, k, c): c = np.array(c, float); return np.dstack([np.interp(v, k, c[:, i]) for i in range(3)])
def noise(x, y, seed, py=256):
    g = np.random.default_rng(seed).uniform(0, 2*np.pi, (256, py)); xi, yi = np.floor(x).astype(int), np.floor(y).astype(int); fx, fy = x-xi, y-yi
    u, v = (t**3*(t*(6*t-15)+10) for t in (fx, fy)); r = 0
    for a in (0, 1):
        for b in (0, 1):
            an = g[(xi+a) % 256, (yi+b) % py]; r = r+(np.cos(an)*(fx-a)+np.sin(an)*(fy-b))*(u if a else 1-u)*(v if b else 1-v)
    return r*1.5
fbm = lambda x, y, s, o=4: sum(noise(x*2**i+9*i, y*2**i, s+i)*.5**i for i in range(o))
def save(name, im): cv2.imwrite(f"{OUT}/{name}.png", (np.clip(im[..., [2, 1, 0, 3]], 0, 1)*255).round().astype(np.uint8))
def shrink(im, k): p = im.copy(); p[..., :3] *= p[..., 3:]; p = cv2.resize(p, None, fx=1/k, fy=1/k, interpolation=cv2.INTER_AREA); p[..., :3] /= np.maximum(p[..., 3:], 1e-4); return p
def grid(m, s=1): x, y = np.meshgrid((np.arange(m)+.5)/m*2-1, 1-(np.arange(m)+.5)/m*2); return x, y, np.hypot(x, y), np.arctan2(y, x)

HOT = {"fire": [[.10, .03, .04], [.33, .05, .03], [.80, .14, .02], [1, .42, .04], [1, .76, .20], [1, .97, .75]],
       "ice": [[.10, .24, .52], [.16, .42, .78], [.30, .64, .95], [.55, .84, 1], [.80, .95, 1], [1, 1, 1]],
       "atom": [[.09, .02, .20], [.24, .05, .50], [.52, .12, .88], [.86, .30, 1], [1, .66, 1], [1, .96, 1]]}
STOP = [0, .2, .42, .62, .82, 1]

if WHAT.startswith("boom"):  # a ball of rolling puffs: flash, swell, cool down, break up
    n = 512; X, Y, _, _ = grid(n); r = np.random.default_rng(8); P = []
    for i in range(46):
        a, z, d = r.uniform(0, 2*np.pi), r.uniform(-.9, .9), r.uniform(.25, 1)**.6; P.append((np.cos(a)*np.sqrt(1-z*z)*d, np.sin(a)*np.sqrt(1-z*z)*d, z*d, r.uniform(.24, .42), r.uniform(0, 1)))
    frames = []
    for f in range(16):
        t = f/15; R = .60*(1-(1-t)**3.2)+.06; depth = np.full(X.shape, -9.); nx, ny, tone = X*0, X*0, X*0
        wx = X+noise(X*5+3, Y*5-t*2, 30)*.045; wy = Y+noise(X*5+40, Y*5-t*2, 31)*.045
        for px, py, pz, s, tn in P:
            cx, cy = px*R, py*R+t*t*.10; rr = s*(.35+.75*R/.66)*(1-.35*ss(.55, 1, t)*tn); d = rr*rr-(wx-cx)**2-(wy-cy)**2
            z = pz*R+np.sqrt(np.maximum(d, 0)); m = (d > 0) & (z > depth); depth = np.where(m, z, depth); nx = np.where(m, (wx-cx)/rr, nx); ny = np.where(m, (wy-cy)/rr, ny); tone = np.where(m, tn, tone)
        on = depth > -5; detail = fbm(X*4+7, Y*4-t*1.5, 50); light = np.clip(.5+.5*ny-.22*nx, 0, 1)
        cool = ss(.05, .95, t); heat = 1.18-1.02*cool+(light-.5)*.42+detail*.30+(tone-.5)*.22*cool-.18*ss(.2, .75, np.hypot(X, Y))*cool
        if kind == "ice": heat = .92-.42*cool+(light-.45)*.62+detail*.22
        heat = np.clip(heat, 0, 1); q = np.floor(heat*7)/7*.55+heat*.45                               # half cel, half smooth
        erode = fbm(X*3.2+60, Y*3.2-t*.8, 70)*.5+.5+(tone-.5)*.25; cut = ss(.42, 1.16, t)*1.18; a = on*ss(cut-.10, cut+.06, erode+.06)
        a = cv2.GaussianBlur(a.astype(np.float32), (0, 0), 1.6)*(1-.25*cool)*ss(1.0, .90, np.maximum(abs(X), abs(Y)))
        frames.append(shrink(np.dstack([ramp(q, STOP, HOT[kind]), a]), 2))
    save(WHAT+"_4x4", np.vstack([np.hstack(frames[i:i+4]) for i in range(0, 16, 4)]))
elif WHAT == "flow":  # rushing streaks for beams: length runs along x and tiles, brightness only
    m = 512; u, v = np.meshgrid(np.arange(m)/m, (np.arange(m)+.5)/m*2-1); per = lambda k, s, fy: noise(v*fy+50, u*k, s, k)
    f = per(4, 1, 5)*.6+per(8, 2, 11)*.45+per(12, 3, 22)*.3; edge = .72+.24*per(6, 5, 1.2)
    a = ss(edge, edge-.45, abs(v))*(.42+.9*np.clip(f+.25, 0, 1))+line(np.abs(f), .035)*.5*ss(.9, .5, abs(v)); a = np.clip(a+line(v, .20)*.55, 0, 1); g = np.clip(.72+.5*f+line(v, .25)*.4, 0, 1)
    save("ult_flow", np.dstack([g, g, g, a*ss(1, .9, abs(v))]))
elif WHAT == "aim":  # target marker, white
    x, y, r, th = grid(1024); I = line(r-.93, .010)+line(r-.86, .004)*.7+line(r-.30, .004)*.6
    k = np.round(th/(np.pi/2))*(np.pi/2); w, p = r*np.cos(th-k), r*np.sin(th-k); I += ss(.012, .005, np.abs(np.abs(p)-(w-.62)*.75))*ss(.62, .63, w)*ss(.80, .79, w)+ss(.012, .005, np.abs(np.abs(p)-(w-.50)*.75))*ss(.50, .51, w)*ss(.64, .63, w)*.55
    I += (np.abs((th*12/np.pi+.5) % 1-.5) < .06)*ss(.875, .885, r)*ss(.925, .915, r)*.8+line(np.minimum(abs(x), abs(y)), .005)*ss(.16, .14, r)*ss(.04, .05, r)
    I = I+cv2.GaussianBlur(I, (0, 0), 9)*.6; fill = .10*ss(.93, .92, r)*(.35+.65*r**2); a = np.clip(I+fill, 0, 1)*ss(1, .97, r); save("ult_aim", np.dstack([a*0+1]*3+[a]))
elif WHAT.startswith("circle"):  # summoning circles
    x, y, r, th = grid(1024); I = r*0; rg = np.random.default_rng({"fire": 3, "ice": 12, "atom": 21}[kind])
    ring = lambda R, w, b=1: line(r-R, w)*b
    def poly(n, R, w, rot=0, b=1):  # regular polygon outline
        k = np.pi*2/n; a = (th-rot+k/2) % k-k/2; return line(r*np.cos(a)-R*np.cos(k/2), w)*b*(r < R*1.02)
    def glyphs(n, R, h, b=.9):  # little made-up letters standing on a circle
        k = 2*np.pi/n; i = np.floor(th/k).astype(int) % n; u = ((th/k) % 1-.5)*k*R/h*2; v = (r-R)/h*2; out = r*0; G = rg.random((n, 7)) > .42; G[:, 0] |= ~G.any(1); d = .13
        seg = lambda x0, y0, x1, y1: np.hypot(u-(x0+(x1-x0)*(t := np.clip(((u-x0)*(x1-x0)+(v-y0)*(y1-y0))/((x1-x0)**2+(y1-y0)**2), 0, 1))), v-(y0+(y1-y0)*t))
        S = [(-.5, -.9, -.5, .9), (.5, -.9, .5, .9), (-.5, .9, .5, .2), (-.5, -.1, .5, .9), (-.5, -.9, .5, -.2), (0, -.9, 0, .9), (-.5, .1, .5, .1)]
        for j, s in enumerate(S): out = np.maximum(out, G[i, j]*ss(d*1.4, d*.6, seg(*s)))
        return out*b
    if kind == "fire":
        I = ring(.94, .008)+ring(.90, .003, .7)+glyphs(28, .835, .085)+ring(.77, .006)+ring(.50, .006)+ring(.47, .003, .6)
        for a in (0, np.pi/8): I += poly(4, .77, .006, a)+poly(4, .77, .006, a+np.pi/4, .8)
        sw = th*8/(2*np.pi)-np.log(np.maximum(r, .02))*1.6; I += ss(.12, .0, np.abs(sw % 1-.5)-.10*ss(.12, .4, r))*ss(.10, .16, r)*ss(.46, .40, r)*.8+line(r-.10, .012)
        k = np.round(th/(np.pi/4))*(np.pi/4); u, w = r*np.cos(th-k), np.abs(r*np.sin(th-k)); fl = .055*np.clip(1-(u-.50)/.24, 0, 1)**.6*np.clip((u-.50)/.05, 0, 1); I += ss(.004, -.004, w-fl)*(u > .50)*.85
        c = [[.45, .03, 0], [.95, .22, .02], [1, .62, .10], [1, .95, .65]]
    elif kind == "ice":
        I = ring(.94, .007)+ring(.905, .003, .7)+glyphs(24, .85, .07, .7)+ring(.795, .005)+poly(6, .795, .005)+poly(6, .795, .005, np.pi/6)+ring(.40, .004, .7)+poly(6, .40, .005, 0, .8)
        k = np.round(th/(np.pi/3))*(np.pi/3); u, w = r*np.cos(th-k), np.abs(r*np.sin(th-k)); I += line(w, .009)*ss(.76, .74, u)*(u > 0)
        for q, l in ((.22, .13), (.38, .19), (.54, .15), (.66, .08)): I += line(w-(u-q)*.95, .008)*(w < l)*(u > q)
        k2 = np.round((th-np.pi/6)/(np.pi/3))*(np.pi/3)+np.pi/6; u, w = r*np.cos(th-k2), np.abs(r*np.sin(th-k2)); I += line(np.abs(u-.60)/.11+w/.05-1, .10)*.8+line(w, .005)*ss(.40, .41, u)*ss(.49, .48, u)
        c = [[.02, .16, .62], [.08, .48, .95], [.35, .82, 1], [.88, .99, 1]]
    else:
        I = ring(.94, .008)+ring(.80, .005)+ring(.30, .006)+ring(.27, .003, .6)+glyphs(32, .87, .07, .8)
        for j in range(3):
            a = j*np.pi/3+np.pi/2; u, w = x*np.cos(a)+y*np.sin(a), -x*np.sin(a)+y*np.cos(a); R = np.hypot(u/.74, w/.25); g = np.hypot(u/.74**2, w/.25**2)/np.maximum(R, .01); I += line((R-1)/np.maximum(g, .01), .008)
            for sg in (-1, 1): I += np.exp(-(np.hypot(u-sg*.74, w)/.034)**4)+line(np.hypot(u-sg*.74, w)-.055, .004)*.7
        a = (th-np.pi/2) % (2*np.pi/3); I += ((a > np.pi/6) & (a < np.pi/2))*ss(.075, .085, r)*ss(.235, .225, r)*.9+ss(.055, .045, r)          # radiation sign
        c = [[.22, .02, .70], [.58, .14, 1], [.92, .48, 1], [1, .94, 1]]
    I = np.clip(I, 0, 1.2); G = I*.9+cv2.GaussianBlur(I, (0, 0), 7)*.55+cv2.GaussianBlur(I, (0, 0), 30)*.7+.10*ss(.94, .2, r)*0; v = np.clip(G, 0, 1); save("ult_"+WHAT, np.dstack([ramp(v, [0, .35, .7, 1], c), np.clip(G*1.15, 0, 1)*ss(1, .955, r)]))
else:  # broken ground
    m = 1024; x, y, r, th = grid(m); rg = np.random.default_rng({"fire": 5, "ice": 6, "atom": 7}[kind]); n = 230; rad = rg.uniform(.02, 1, n)**.75; an = rg.uniform(0, 2*np.pi, n); P = np.c_[rad*np.cos(an), rad*np.sin(an)].astype(np.float32)
    wx, wy = x+fbm(x*5, y*5, 90, 3)*.035, y+fbm(x*5+30, y*5, 95, 3)*.035; b = np.full(x.shape, 9.); s = b.copy(); idx = np.zeros(x.shape, int)
    for i, (px, py) in enumerate(P): d = np.hypot(wx-px, wy-py); c1 = d < b; s = np.where(c1, b, np.minimum(s, d)); idx = np.where(c1, i, idx); b = np.where(c1, d, b)
    gap = s-b; tone = rg.uniform(0, 1, n)[idx]; pr = rad[idx]; out = ss(1.0, .62, r+fbm(x*3, y*3, 99, 4)*.16+(tone-.5)*.10)
    near = ss(.95, .05, r); w = .010+.050*near; crack = ss(w, w*.25, gap)*(tone*.35+.65); glow = np.exp(-gap/(.035+.05*near))*near**.7
    if kind == "ice":
        shade = .30+.45*tone+.18*fbm(x*9, y*9, 40, 3)+.35*ss(.05, .0, gap)*(1-near*.4); rgb = ramp(np.clip(shade, 0, 1), [0, .35, .7, 1], [[.05, .22, .52], [.16, .48, .80], [.48, .80, .97], [.94, 1, 1]]); a = out*(.62+.25*tone+.3*ss(.03, 0, gap))
    else:
        rock = ramp(np.clip(.3+.5*tone+.35*fbm(x*12, y*12, 41, 4), 0, 1), [0, 1], [[.035, .025, .03], [.17, .12, .12]] if kind == "fire" else [[.03, .02, .06], [.15, .09, .22]]); heat = np.clip(crack*(.35+.60*near)+glow*.48, 0, 1)
        hot = ramp(heat, [0, .3, .65, 1], [[.35, .02, 0], [.95, .20, .01], [1, .60, .08], [1, .95, .62]] if kind == "fire" else [[.25, .02, .55], [.60, .10, 1], [.95, .45, 1], [1, .92, 1]]); k = ss(.02, .45, heat)[..., None]; rgb = rock*(1-k)+hot*k; a = out*np.maximum(.80, heat)
    save("ult_"+WHAT, np.dstack([rgb, np.clip(a, 0, 1)*ss(1, .93, r)]))
