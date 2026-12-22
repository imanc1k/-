"""Violet textures for the atom character and the three character icons. Usage: atom_textures.py TEXTURE_DIR MODEL_DIR"""
import sys, cv2, numpy as np, trimesh
D, M = sys.argv[1:3]
rd = lambda n: cv2.imread(f"{D}/{n}.png", -1).astype(np.float32)/255
def wr(n, rgba): cv2.imwrite(f"{D}/{n}.png", (np.clip(rgba[..., [2, 1, 0, 3]], 0, 1)*255).round().astype(np.uint8))
K, C = [0, .35, .7, 1], np.array([[.22, .02, .75], [.55, .12, 1], [.92, .45, 1], [1, .94, 1]])
def violet(I): return np.dstack([np.interp(I, K, C[:, i]) for i in range(3)])
for s, d in (("aura_energy_flipbook_4x4", "atom_energy_flipbook_4x4"), ("aura_haze", "atom_haze"), ("aura_ring", "atom_ring"), ("aura_lightning_beam", "atom_beam"), ("aura_spark", "atom_spark"), ("fire_crack", "atom_crack")):
    a = rd(s); g = a[..., 1]*.65+a[..., 2]*.2+a[..., 0]*.15; wr(d, np.dstack([violet(np.clip(g*1.05, 0, 1)), a[..., 3]]))
# icons: 256 px, drawn at 2x
n = 512; y, x = np.mgrid[0:n, 0:n]; x = (x+.5)/n*2-1; y = 1-(y+.5)/n*2; r = np.hypot(x, y); ss = lambda a, b, v: (lambda t: t*t*(3-2*t))(np.clip((v-a)/(b-a), 0, 1))
def icon(name, inner, outer, draw):
    im = np.array(inner)*(1-ss(0, 1, r))[..., None]+np.array(outer)*ss(0, 1, r)[..., None]; im = draw(im.astype(np.float32)); b = cv2.GaussianBlur(np.where(im.max(2, keepdims=True) > .8, im, 0), (0, 0), 14)
    wr(name, cv2.resize(np.dstack([np.clip(im+b*.35, 0, 1), ss(1, .985, r)]), (256, 256), interpolation=cv2.INTER_AREA))
def mesh(im, f, R, s, off, col):
    T = []
    for k, g in trimesh.load(f"{M}/{f}").geometry.items():
        v = g.vertices@R.T*s+off
        for t in v[g.faces]: T.append((t[:, 2].mean(), t, np.array(col(k))))
    lo = [min(t[1][:, i].min() for t in T) for i in (0, 1)]; hi = [max(t[1][:, i].max() for t in T) for i in (0, 1)]; k = 1.42/max(hi[0]-lo[0], hi[1]-lo[1]); c = np.array([(lo[0]+hi[0])/2, (lo[1]+hi[1])/2])
    for z, t, c_ in sorted(T, key=lambda q: q[0]):
        m = np.cross(t[1]-t[0], t[2]-t[0]); m = abs(m[2])/(np.linalg.norm(m)+1e-9); p = (t[:, :2]-c)*k; cv2.fillConvexPoly(im, np.round(np.stack([(p[:, 0]+1)/2*n, (1-p[:, 1])/2*n], 1)*16).astype(np.int32), (c_*(.7+.4*m)).tolist(), cv2.LINE_AA, 4)
    return im
def ry(a): return np.array([[np.cos(a), 0, np.sin(a)], [0, 1, 0], [-np.sin(a), 0, np.cos(a)]])
def rx(a): return np.array([[1, 0, 0], [0, np.cos(a), -np.sin(a)], [0, np.sin(a), np.cos(a)]])
def rz(a): return np.array([[np.cos(a), -np.sin(a), 0], [np.sin(a), np.cos(a), 0], [0, 0, 1]])
H = np.array([[120, 8, 2], [190, 26, 3], [222, 62, 4], [240, 104, 8], [252, 158, 28], [255, 212, 105], [255, 246, 214]])/255
def fire(im): return mesh(im, "dragon_head.glb", rx(.25)@ry(float(sys.argv[3]) if len(sys.argv) > 3 else 1.0), 1, 0, lambda k: H[int(k[-1])] if k[-1].isdigit() else (1, .98, .92))
L = {'0': (.18, .51, .96), '1': (.43, .78, 1), '2': (.84, .96, 1)}
def ice(im):
    f = rd("ice_flake"); f = cv2.resize(f, (470, 470)); q = im[21:491, 21:491]; q[:] = q*(1-f[..., 3:]*.45)+f[..., 2::-1]*f[..., 3:]*.45
    return mesh(im, "ice_lance.glb", rz(np.pi-.35)@ry(.4), 1, 0, lambda k: L[k[-1]])
def atom(im):
    for k in range(3):
        a = k*np.pi/3+np.pi/6; u, w = x*np.cos(a)+y*np.sin(a), -x*np.sin(a)+y*np.cos(a); d = np.abs(np.hypot(u/.78, w/.27)-1)*.27/np.maximum(np.hypot(u/.78*.35, w/.27)/np.maximum(np.hypot(u/.78, w/.27), .01), .2)
        im += (np.exp(-(d/.022)**2)[..., None]*np.array([.85, .5, 1])+np.exp(-(d/.07)**2)[..., None]*np.array([.35, .08, .6])); e = np.array([np.cos(a), np.sin(a)])*.78*(1 if k != 1 else -1); im += np.exp(-(np.hypot(x-e[0], y-e[1])/.065)**4)[..., None]*np.array([1, .9, 1])
    for cx, cy, c in ((-.1, .08, (1, .35, .95)), (.1, .09, (.6, .2, 1)), (0, -.1, (1, .55, 1)), (.13, -.07, (1, .3, .9)), (-.13, -.07, (.55, .2, 1)), (0, .02, (.95, .8, 1))):
        d = np.hypot(x-cx, y-cy)/.115; sh = np.clip(1.15-np.hypot(x-cx+.04, y-cy-.04)/.2, .35, 1.1); m = ss(1, .93, d)[..., None]; im = im*(1-m)+np.array(c)*sh[..., None]*m
    return im
icon("icon_fire", (.42, .09, .02), (.10, .015, .01), fire); icon("icon_ice", (.05, .25, .5), (.01, .05, .14), ice); icon("icon_atom", (.25, .05, .45), (.05, .01, .12), atom)
