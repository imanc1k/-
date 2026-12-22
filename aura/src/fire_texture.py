"""Looping cartoon flame flipbook (4x4). Usage: fire_texture.py OUT_DIR"""
from texlib import *
def flame(t, n=256, sup=2):
    m = n*sup; y, x = np.mgrid[0:m, 0:m]; x = (x+.5)/m*2-1; y = 1-(y+.5)/m; z = np.full_like(x, 0.)
    P = 4                                            # vertical noise period, so the scroll loops
    def ns(fx, fy, sp, s): return noise(x*fx+20, z+t*4 % 4, y*fy-t*sp*0, 4, s)
    def sc(fx, k, s): return noise(x*fx+20, z+.37, (y*1.0-t)*k, k, s)
    warp = .30*sc(1.6, 2, 71)*ss(0, .7, y)
    X = x+warp; w = .62*(1-y)**.75*(.55+.45*ss(0, .22, y))+1e-3
    body = 1-np.abs(X)/w; f = body+.95*sc(3.2, 3, 72)*ss(.02, .5, y)+.55*sc(6.5, 6, 73)*ss(.05, .5, y)-.55*ss(.35, 1, y)
    f = np.where(y < .04, f*y/.04, f)
    a = ss(.0, .07, f)*ss(1, .9, np.abs(x))*ss(.985, .93, y)
    lv = [.0, .16, .34, .62]; cols = np.array([[.86, .13, .02], [1., .40, .03], [1., .74, .12], [1., .97, .72]])
    rgb = np.tile(cols[0], x.shape+(1,))
    for l, c in zip(lv[1:], cols[1:]): k = ss(l-.03, l+.03, f)[..., None]; rgb = rgb*(1-k)+c*k
    pm = np.dstack([rgb*a[..., None], a]).astype(np.float32); pm = cv2.resize(pm, (n, n), interpolation=cv2.INTER_AREA); al = pm[..., 3:]
    glow = cv2.GaussianBlur(pm[..., 3], (0, 0), 7)[..., None]*.45; e = ss(0, 10, np.minimum(np.arange(n), np.arange(n)[::-1])); al2 = np.maximum(al, glow)*e[None, :, None]*e[:, None, None]
    return np.dstack([np.where(al > .02, pm[..., :3]/np.maximum(al, 1e-3), np.array([1., .35, .03])), al2])
fr = [flame(i/16) for i in range(16)]
save("dragon_fire_4x4", np.vstack([np.hstack(fr[r*4:r*4+4]) for r in range(4)]))
