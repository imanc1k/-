"""Thunder dragon, the cave boss: sculpts the high-detail parts as distance fields and saves them as .npz.
Forward = +Y, up = +Z, left/right = X, 1 unit = 1 stud. Usage: boss_sculpt.py head|jaw|body|wings OUTDIR"""
import sys, numpy as np
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
ss = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
unit = lambda v: v/np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)

def curve(pts, n):
    """smooth curve through the points, n samples"""
    pts = np.array(pts, float); t = np.linspace(0, len(pts)-1, n); i = np.minimum(t.astype(int), len(pts)-2); f = (t-i)[:, None]
    E = np.vstack([2*pts[0]-pts[1], pts, 2*pts[-1]-pts[-2]]); a, b, c, d = E[i], E[i+1], E[i+2], E[i+3]
    return .5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f**2+(3*b-a-3*c+d)*f**3), t

class Field:
    """Right half (x >= 0) of a symmetric body; mirrored when it becomes a mesh."""
    def __init__(s, lo, hi, h):
        s.h = h; s.ax = [np.arange(-3*h, hi[0], h, dtype=np.float32)]+[np.arange(a, b, h, dtype=np.float32) for a, b in zip(lo[1:], hi[1:])]
        s.P = np.stack(np.meshgrid(*s.ax, indexing='ij'), -1); s.d = np.full(s.P.shape[:3], 9., np.float32)
    def box(s, lo, hi): return tuple(slice(*np.clip(np.searchsorted(a, [l, h]), 0, len(a))) for a, l, h in zip(s.ax, lo, hi))
    def join(s, g, e, k): t = s.d[g]; q = np.clip(.5+.5*(t-e)/k, 0, 1); s.d[g] = t*(1-q)+e*q-k*q*(1-q)
    def cut(s, g, e, k): t = -s.d[g]; q = np.clip(.5+.5*(t-e)/k, 0, 1); s.d[g] = -(t*(1-q)+e*q-k*q*(1-q))
    def tube(s, pts, rad, k, n=16, sq=(1, 1, 1), minus=False):
        """tapered tube; `sq` > 1 flattens it along that axis"""
        C, t = curve(pts, n); r = np.interp(t, np.arange(len(rad)), rad); m = r.max()+3*k; g = s.box(C.min(0)-m, C.max(0)+m); P = s.P[g]
        if 0 in P.shape: return
        best = np.full(P.shape[:3], 9., np.float32); sq = np.array(sq, np.float32)
        for p, q, a, b in zip(C, C[1:], r, r[1:]):
            w = (P-p.astype(np.float32)); v = (q-p).astype(np.float32); h = np.clip((w@v)/(v@v), 0, 1); best = np.minimum(best, np.linalg.norm((w-h[..., None]*v)*sq, axis=-1)-(a+(b-a)*h))
        (s.cut if minus else s.join)(g, best, k)
    def ball(s, c, r, k, sq=(1, 1, 1), minus=False): s.tube([np.array(c)-[0, 1e-3, 0], np.array(c)+[0, 1e-3, 0]], [r, r], k, 2, sq, minus)
    def mesh(s):
        v, f, n, _ = marching_cubes(s.d, 0, spacing=(s.h,)*3); v = v+[a[0] for a in s.ax]
        return v, f

def halve_and_mirror(v, f):
    """keep x >= 0, snap the seam, mirror"""
    keep = (v[f][:, :, 0] > -1e-6).any(1); f = f[keep]; v = v.copy(); v[:, 0] = np.maximum(v[:, 0], 0)
    used = np.unique(f); m = np.full(len(v), -1); m[used] = np.arange(len(used)); v, f = v[used], m[f]
    seam = v[:, 0] < 1e-5; j = np.where(seam, np.arange(len(v)), -1); extra = np.where(~seam)[0]; j[extra] = len(v)+np.arange(len(extra))
    return np.vstack([v, v[extra]*[-1, 1, 1]]), np.vstack([f, j[f][:, ::-1]])

def normals(v, f):
    t = v[f]; c = np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]); n = np.zeros_like(v)
    for i in range(3): np.add.at(n, f[:, i], c)
    return unit(n)
def smooth(v, f, times):
    e = np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); e = np.vstack([e, e[:, ::-1]]); deg = np.bincount(e[:, 0], minlength=len(v))[:, None]
    for i in range(times*2):
        a = np.stack([np.bincount(e[:, 0], v[e[:, 1], k], len(v)) for k in range(3)], 1)/np.maximum(deg, 1); v = v+(a-v)*(.5 if i % 2 == 0 else -.52)
    return v
def subdivide(v, f):
    e = np.sort(np.vstack([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1); u, inv = np.unique(e[:, 0].astype(np.int64)*len(v)+e[:, 1], return_inverse=True); inv = inv.ravel()
    mid = (v[u//len(v)]+v[u % len(v)])/2; a, b, c = (inv[i*len(f):(i+1)*len(f)]+len(v) for i in range(3))
    return np.vstack([v, mid]), np.vstack([np.stack(x, 1) for x in ((f[:, 0], a, c), (f[:, 1], b, a), (f[:, 2], c, b), (a, b, c))])

def scales(v, n, size, flow, seed):
    """Overlapping scales on any surface: cells around random points, each raised towards its free (rear) edge.
    size: wanted width per vertex; flow: direction the scales point. Returns height 0..1 and edge 0..1 (0 = groove)."""
    r = np.random.default_rng(seed); half = np.where(v[:, 0] >= 0)[0]; order = r.permutation(half)[:60000]; pick = []; tree = cKDTree(v[order]); dead = np.zeros(len(order), bool)
    near = tree.query_ball_point(v[order], size[order]*.82)
    for i in range(len(order)):
        if dead[i]: continue
        pick.append(order[i]); dead[near[i]] = True
    C = v[pick]; C = np.vstack([C, C*[-1, 1, 1]]); d, j = cKDTree(C).query(v, k=2); edge = ss(0, .30, (d[:, 1]-d[:, 0])/size)
    lift = np.einsum('ij,ij->i', v-C[j[:, 0]], flow)/size
    keel = 1-ss(0, .28, np.abs(np.einsum('ij,ij->i', v-C[j[:, 0]], unit(np.cross(flow, n))))/size)
    return edge*(.55+.6*np.clip(lift+.4, 0, 1))+.16*keel*edge, edge, r.random(len(pick)*2)[j[:, 0]]
def fbm(p, freq, seed, octaves=4):
    r = np.random.default_rng(seed); out = 0
    for o in range(octaves):
        for _ in range(5): out = out+np.sin(p@(unit(r.normal(size=3))*freq*2**o*r.uniform(.7, 1.4))+r.uniform(0, 7))/5*.55**o
    return out
def save(out, name, **k): np.savez(f'{out}/{name}.npz', **{a: np.asarray(b, np.float32 if np.asarray(b).dtype.kind == 'f' else np.int32) for a, b in k.items()}); print(name, len(k['v']), len(k['f']), flush=True)

# colours, linear-ish sRGB 0..1
INK, NAVY, STEEL, VIOLET, BONE, HORN, BELLY = (np.array(c)/255 for c in ((13, 13, 26), (30, 36, 74), (92, 122, 190), (74, 44, 132), (214, 200, 176), (52, 46, 66), (112, 116, 158)))
mix = lambda a, b, t: a+(b-a)*np.asarray(t)[..., None]
def scale_paint(edge, h, rnd, n):
    c = mix(NAVY, VIOLET, .55*rnd); c = mix(c, STEEL, .55*ss(.55, 1.15, h)*(.4+.6*ss(-.3, .8, n[:, 2]))); return mix(INK*.6, c, ss(.1, .8, edge))

# head ---------------------------------------------------------------------------------------------------------
# built around the jaw joint at the origin; about 7 long, horns behind
HORNS = [([(.95, -1.2, 1.55), (1.45, -2.5, 2.35), (1.75, -4.4, 2.75), (1.95, -6.4, 2.35), (2.45, -8.0, 3.1)], [.62, .52, .38, .22, .03]),
         ([(1.45, -.9, .75), (2.25, -1.9, .95), (2.8, -3.2, .7), (3.5, -4.6, 1.15)], [.45, .36, .22, .03]),
         ([(1.5, -.6, -.05), (2.25, -1.4, -.35), (2.65, -2.4, -.75), (3.2, -3.3, -.7)], [.36, .28, .16, .02])]
EYE = np.array([1.13, 1.55, 1.12])
def head(out):
    F = Field((0, -9, -2.6), (4.2, 7.4, 4.2), .07)
    F.tube([(0, -2.6, -.2), (0, -1.2, .35), (0, .3, .7), (0, 1.6, .8)], [1.35, 1.6, 1.45, 1.1], .5, sq=(.92, 1, 1.05))                         # skull
    F.tube([(0, 1.0, .85), (0, 2.8, .62), (0, 4.6, .50), (0, 5.9, .50), (0, 6.35, .40)], [1.2, .92, .78, .80, .55], .4, sq=(.98, 1, 1.12))     # snout
    F.tube([(.0, 1.6, 1.55), (.0, 3.2, 1.32), (.0, 5.0, 1.10)], [.32, .25, .16], .3)                                                           # nose ridge
    F.tube([(.50, 6.0, .72), (.55, 5.6, 1.02), (.50, 5.0, 1.02)], [.34, .36, .12], .22)                                                        # nostril bulb
    F.tube([(.55, 6.2, .06), (.82, 5.2, .02), (.92, 3.6, .02), (1.25, 1.8, .0), (1.55, .3, -.05)], [.26, .24, .24, .30, .40], .22)             # lip
    F.tube([(.55, 3.6, 1.18), (.95, 2.6, 1.62), (1.38, 1.4, 1.86), (1.62, .1, 1.92), (1.85, -1.3, 2.25)], [.10, .30, .42, .34, .05], .22)      # brow
    F.tube([(.95, 3.0, .45), (1.45, 1.6, .38), (1.75, .2, .45), (1.75, -1.0, .5)], [.12, .36, .50, .35], .3)                                   # cheek
    F.ball((1.1, .1, -.1), .8, .4)
    for y, z, r in ((.2, 2.25, .30), (-1.0, 2.35, .36), (1.35, 1.95, .24), (2.4, 1.62, .19), (3.3, 1.42, .15)):                                # crest thorns
        F.tube([(0, y, z-.5), (0, y-.45, z+.1), (0, y-1.15, z+.42)], [r, r*.7, .02], .14, 8)
    for y in (.6, 1.6, 2.5): F.tube([(1.62-.22*y, y+.5, 1.9-.12*y), (1.95-.22*y, y+.1, 2.2-.14*y), (2.1-.22*y, y-.5, 2.35-.14*y)], [.17, .11, .015], .1, 7)
    for y, x in ((-.9, 1.55), (-.1, 1.62)): F.tube([(x, y, -.35), (x+.45, y-.4, -.7), (x+.65, y-1.1, -.85)], [.24, .16, .02], .14, 8)
    F.tube([(EYE[0]+.25, 2.25, EYE[2]-.05), (EYE[0]+.33, EYE[1], EYE[2]), (EYE[0]+.55, .85, EYE[2]+.20)], [.10, .36, .10], .10, sq=(.8, 1, 1.25), minus=True)   # socket
    F.tube([(.62, 6.45, .92), (.62, 5.85, 1.02), (.70, 5.5, 1.12)], [.15, .15, .05], .08, 7, minus=True)                                      # nostril
    F.tube([(.0, -.9, -.95), (0, 1.5, -.55), (0, 4.0, -.30), (0, 5.9, -.18)], [1.15, .98, .62, .36], .15, sq=(1, 1, 1.5), minus=True)          # palate
    g = F.box((-9, -.4, -9), (9, 9, 9)); lip = -.16-.12*np.sin(F.P[g][..., 1]*1.35+.4); F.cut(g, F.P[g][..., 2]-lip, .08)                       # flat, waving mouth line
    for pts, r in HORNS: F.tube(pts, r, .16, 26)
    v, f = halve_and_mirror(*F.mesh()); v = smooth(v, f, 3); v, f = subdivide(v, f); n = normals(v, f); a = np.abs(v*[1, 0, 0])+v*[0, 1, 1]
    horn = np.zeros(len(v)); along = np.zeros(len(v))
    for pts, r in HORNS:
        C, t = curve(pts, 80); R = np.interp(t, np.arange(len(r)), r); d, j = cKDTree(C).query(a); w = ss(1.45, 1.15, d/np.maximum(R[j], .12))*ss(.02, .10, j/80); horn = np.maximum(horn, w); along = np.where(w > .3, j/80, along)
    size = .20+.26*ss(3.5, -.5, a[:, 1])+.05*ss(1, 2, a[:, 2]); size *= np.where(a[:, 2] < .25, .8, 1)
    flow = unit(np.array([0., -1, .1])+n*0); flow = unit(flow-n*np.einsum('ij,ij->i', flow, n)[:, None])
    h, edge, rnd = scales(v, n, size, flow, 4); inside = ss(-.15, -.6, n[:, 2])*ss(.0, -.12, a[:, 2]+.1)*(a[:, 1] > -.6)*ss(1.35, 1.0, a[:, 0]); soft = (1-horn)*(1-inside)
    de = np.linalg.norm((a-EYE-[.2, 0, 0])*[.8, .7, 1.2], axis=1)
    ring = .5+.5*np.sin(along*78+1.5*fbm(v, 1.5, 3, 2)); v2 = v+n*(h*size*.24*soft+horn*.05*ring*ss(1, .5, along)-.03*soft)[:, None]
    c = scale_paint(edge, h, rnd, n); c = mix(c, BONE*.55, .5*ss(.32, .05, np.abs(a[:, 2]+.02))*(a[:, 1] > 0)); hc = mix(HORN*.55, BONE, ss(.25, .95, along)); hc = hc*(.72+.28*ring)[:, None]
    c = mix(c, hc, horn); c = mix(c, np.array([.20, .035, .10]), inside); c = c*(.25+.75*ss(.35, .75, de))[:, None]; c *= (.88+.12*fbm(v, 1.2, 9))[:, None]
    save(out, 'head', v=v2, f=f, c=np.clip(c, 0, 1), rough=mix(np.array([.42]), np.array([.30]), horn)[:, 0])

def jaw(out):
    F = Field((0, -2.2, -3.2), (2.6, 6.6, .6), .06)
    F.tube([(0, -.6, -.75), (0, 1.4, -.78), (0, 3.4, -.66), (0, 5.2, -.55), (0, 5.95, -.42)], [.95, .82, .62, .52, .34], .35, sq=(.82, 1, 1.35))
    F.tube([(1.45, -.5, -.35), (1.22, 1.4, -.38), (.88, 3.4, -.34), (.70, 5.0, -.30), (.32, 5.95, -.26)], [.38, .28, .22, .20, .18], .2)
    for y, r in ((5.3, .20), (4.1, .24), (2.8, .28), (1.5, .30)): F.tube([(0, y, -.9), (0, y-.35, -1.35), (0, y-1.0, -1.7-.1*r)], [r, r*.7, .02], .14, 8)
    for y, x in ((.1, 1.45), (1.3, 1.25)): F.tube([(x, y, -.45), (x+.42, y-.45, -.75), (x+.62, y-1.2, -.85)], [.24, .17, .02], .14, 8)
    F.tube([(0, -.6, -.15), (0, 2.5, -.2), (0, 5.4, -.14)], [.9, .72, .34], .12, sq=(1, 1, 1.6), minus=True)
    F.d = np.maximum(F.d, F.P[..., 2]-(-.24-.10*np.sin(F.P[..., 1]*1.35+.4)))
    F.tube([(0, -.4, -.62), (0, 1.6, -.40), (0, 3.4, -.34), (0, 4.6, -.12)], [.5, .48, .36, .10], .1, sq=(1, 1, 1.9))                            # tongue
    v, f = halve_and_mirror(*F.mesh()); v = smooth(v, f, 3); v, f = subdivide(v, f); n = normals(v, f); a = np.abs(v*[1, 0, 0])+v*[0, 1, 1]
    size = .20+.20*ss(4, 0, a[:, 1]); flow = unit(np.array([0., -1, 0])+n*0); flow = unit(flow-n*np.einsum('ij,ij->i', flow, n)[:, None]); h, edge, rnd = scales(v, n, size, flow, 6)
    inside = ss(.25, .6, n[:, 2])*ss(-.9, -.6, a[:, 2])*(a[:, 0] < 1.3); tongue = ss(.55, .3, a[:, 0]/np.interp(a[:, 1], [-.4, 3, 4.6], [1, .8, .3]))*inside; c = scale_paint(edge, h, rnd, n)
    c = mix(c, BELLY*.6, .6*ss(-.3, -.9, n[:, 2])); c = mix(c, np.array([.16, .03, .09]), inside); c = mix(c, np.array([.42, .10, .30]), tongue); c *= (.88+.12*fbm(v, 1.2, 9))[:, None]
    save(out, 'jaw', v=v+n*(h*size*.24*(1-inside))[:, None], f=f, c=np.clip(c, 0, 1), rough=.42-.18*inside)

# body ---------------------------------------------------------------------------------------------------------
SPINE = [(0, -5.5, -7), (0, -3.8, -2.5), (0, -1.4, 2.5), (0, .2, 7.2), (0, -.9, 11.2), (0, -3.0, 14.8), (0, -2.9, 18.4), (0, -.2, 20.8), (0, 2.4, 21.2)]
RAD = [4.6, 4.5, 4.4, 4.1, 2.9, 2.15, 1.85, 1.7, 1.5]
SHOULDER, ELBOW, WRIST = (3.3, 1.2, 7.4), (7.6, -1.6, 7.0), (8.6, 4.2, 2.0)
ARM = [([SHOULDER, (5.6, -.4, 7.8), ELBOW], [1.9, 1.75, 1.15]), ([ELBOW, (8.4, 1.2, 5.0), WRIST], [1.15, 1.25, .78]), ([WRIST, (8.7, 5.4, 1.1)], [.85, 1.0])]
FINGERS = [[(8.0, 5.6, 1.1), (6.6, 7.4, 1.65), (5.9, 8.7, .55)], [(8.6, 6.0, 1.1), (8.2, 8.2, 1.8), (8.0, 9.7, .55)], [(9.2, 5.8, 1.1), (10.1, 7.9, 1.75), (10.6, 9.2, .55)], [(9.0, 4.6, 1.1), (10.8, 4.2, 1.35), (12.0, 4.0, .5)]]
def claw(p): a, b = np.array(p[1]), np.array(p[2]); d = unit((b-a)*[1, 1, 0]); return [b-d*.15+[0, 0, .05], b+d*.7+[0, 0, .15], b+d*1.45+[0, 0, -.65]]
def body(out):
    F = Field((0, -10.5, -8), (13.6, 12, 25), .125)
    F.tube(SPINE, RAD, .8, 60, sq=(.98, 1, 1)); F.ball((0, 1.7, 7.0), 3.2, 1.6, sq=(.8, 1, .85))                                                 # chest
    F.tube([(1.5, 3.4, 9.6), (2.9, 3.4, 7.0), (2.2, 3.2, 4.0)], [.6, 1.7, .6], 1.0); F.tube([(1.2, -3.2, 11), (3.2, -2.6, 9.6), (3.8, -.4, 8.2)], [.6, 1.7, 1.2], .9)   # pectoral, shoulder blade
    for i, z in enumerate((14.0, 17.0, 19.6)): F.ball((1.0, -2.3+.9*i, z), 1.1, .9)
    for p, r in ARM: F.tube(p, r, .55, 16)
    F.ball(np.array(ELBOW)+[.2, -.4, .1], 1.05, .5); F.tube([(7.5, -2, 7.0), (7.9, -3.4, 7.4), (8.3, -4.9, 7.0)], [.7, .42, .03], .3)
    for p in FINGERS: F.tube(p, [.66, .62, .44], .28, 14); F.ball(p[1], .60, .2)
    v, f = halve_and_mirror(*F.mesh()); v = smooth(v, f, 4); cut = (v[f][:, :, 2] > -7.6).all(1); f = f[cut]; v, f = subdivide(v, f); n = normals(v, f); a = np.abs(v*[1, 0, 0])+v*[0, 1, 1]
    C, t = curve(SPINE, 4000); T = unit(np.gradient(C, axis=0)); d, j = cKDTree(C).query(a); R = np.interp(t, np.arange(len(RAD)), RAD)[j]; front = np.cross(T, [1, 0, 0]); front = -front if front[2000, 1] < 0 else front
    q = v-C[j]; ang = np.arctan2(np.abs(q[:, 0]), np.einsum('ij,ij->i', q, front[j])); arc = np.cumsum(np.r_[0, np.linalg.norm(np.diff(C, axis=0), axis=1)])[j]+np.einsum('ij,ij->i', q, T[j])
    limb = np.min([cKDTree(curve(p, 40)[0]).query(a)[0]-np.max(r) for p, r in ARM[1:]]+[cKDTree(curve(p, 30)[0]).query(a)[0]-.7 for p in FINGERS], axis=0); limb = np.maximum(ss(.5, 0, limb), ss(3.9, 4.8, a[:, 0]))
    belly = ss(.92, .72, ang*(1+.10*np.sin(arc*.4)))*(1-limb); flow = np.where(limb[:, None] > .5, unit(np.array([.5, .9, -.8])*np.stack([np.sign(v[:, 0]+1e-9), np.ones(len(v)), np.ones(len(v))], 1)), -T[j]); flow = unit(flow-n*np.einsum('ij,ij->i', flow, n)[:, None])
    size = np.clip(.30*R*(.72+.45*ss(1.4, 2.8, ang)), .45, 1.35); size = np.where(limb > .5, .55, size); h, edge, rnd = scales(v, n, size, flow, 2)
    w = .62*R; phase = np.zeros(len(C)); step = np.linalg.norm(np.diff(C, axis=0), axis=1); rr = np.interp(t, np.arange(len(RAD)), RAD); phase[1:] = np.cumsum(step/(.40*rr[1:])); ph = phase[j]+np.einsum('ij,ij->i', q, T[j])/(.40*R)-.22*ang**2
    saw = ph % 1; plate = ss(0, .12, saw)*(1-.75*saw)+.1; rim = ss(0, .10, saw)*ss(1, .93, saw)                                                  # belly plates like shingles
    hh = h*size*.24*(1-belly)+belly*plate*.17*R**.7*(1-.8*ss(16.5, 19.5, C[j][:, 2])); wr = .06*fbm(v, .9, 5)
    c = scale_paint(edge, h, rnd, n); bc = mix(INK, mix(mix(NAVY, VIOLET, .35)*1.15, STEEL*.85, .75*(1-saw)**1.5), rim); c = mix(c, bc, belly); c = mix(c, INK, .55*ss(1.9, 3.0, ang)*(1-limb)); c *= (.86+.14*fbm(v, .5, 9))[:, None]*(.55+.45*ss(-3, 4, v[:, 2]))[:, None]
    save(out, 'body', v=v+n*(hh+wr)[:, None], f=f, c=np.clip(c, 0, 1), rough=.46-.06*belly, glow=belly*ss(.055, .0, np.minimum(saw, 1-saw))*ss(.95, .25, ang)*(.35+.65*ss(18.5, 16, v[:, 2]))*ss(1.0, 5, v[:, 2]))

# wings --------------------------------------------------------------------------------------------------------
W0, W1, W2 = np.array([2.6, -2.8, 10.2]), np.array([8.8, -6.0, 16.4]), np.array([14.6, -4.6, 23.4])
TIPS = [[W2, (20.5, -5.2, 26.6), (27.5, -7.8, 25.4)], [W2, (21.0, -6.2, 21.4), (27.0, -8.6, 15.8)], [W2, (18.6, -6.8, 17.0), (21.6, -8.8, 8.6)], [W2, (14.6, -7.2, 15.8), (14.8, -8.6, 5.6)]]
def wings(out):
    F = Field((0, -10.5, 4), (29, -1.5, 30), .11)
    F.tube([W0-[.6, -.4, .6], W0, (5.6, -4.8, 13.0), W1], [1.0, 1.35, 1.05, .8], .4); F.tube([W1, (12.0, -5.8, 19.6), W2], [.85, .80, .62], .35)
    for p in TIPS: F.tube(p, [.52, .30, .04], .2, 26)
    F.tube([W2, W2+[.6, .8, 1.3], W2+[.3, 1.8, 3.0]], [.5, .36, .03], .2); F.tube([W1, W1+[.1, -1.0, .6], W1+[.5, -2.3, .3]], [.55, .35, .03], .2)
    v, f = halve_and_mirror(*F.mesh()); v = smooth(v, f, 2); v, f = subdivide(v, f); n = normals(v, f); a = np.abs(v*[1, 0, 0])+v*[0, 1, 1]
    flow = unit(np.stack([np.sign(v[:, 0])*.8, np.zeros(len(v)), np.full(len(v), -.4)], 1)); flow = unit(flow-n*np.einsum('ij,ij->i', flow, n)[:, None]); size = np.full(len(v), .5); h, edge, rnd = scales(v, n, size, flow, 8)
    tip = np.min([np.linalg.norm(a-np.array(p[2]), axis=1) for p in TIPS]+[np.linalg.norm(a-(W2+[.3, 1.8, 3.0]), axis=1)*1.2, np.linalg.norm(a-(W1+[.5, -2.3, .3]), axis=1)*1.2], axis=0); bone = ss(3.4, 1.2, tip)
    c = mix(scale_paint(edge, h, rnd, n), BONE*.9, bone); c *= (.88+.12*fbm(v, .7, 9))[:, None]; save(out, 'wingbone', v=v+n*(h*size*.2*(1-bone))[:, None], f=f, c=np.clip(c, 0, 1), rough=.45-.1*bone)
    # skin: sheets between neighbouring fingers, sagging and with a torn, scalloped edge
    V, G, K, U = [], [], [], []; back = curve([W0+[-.5, -.6, -1.0], (2.8, -5.2, 6.2), (3.4, -6.0, 2.8)], 60)[0]; inner = curve([W1, W1+[-.6, -1.2, -5.0], (8.2, -7.6, 4.4)], 60)[0]; arm = curve([W0, (5.6, -4.8, 13.0), W1], 60)[0]; fore = curve([W1, (12.0, -5.8, 19.6), W2], 60)[0]
    def sheet(A, B, top, seed, bite):
        nu, nw = 150, 150; r = np.random.default_rng(seed); s = np.linspace(0, 1, nu)[:, None, None]; w = np.linspace(0, 1, nw)[None, :, None]; i = np.linspace(0, 59, nu); A_ = np.stack([np.interp(i, np.arange(60), A[:, k]) for k in range(3)], 1); B_ = np.stack([np.interp(i, np.arange(60), B[:, k]) for k in range(3)], 1)
        ww = w[0, :, 0]; edge = 1-bite*(4*ww*(1-ww))**.8-.03*np.interp(ww, np.linspace(0, 1, 17), r.random(17))*np.sin(np.pi*ww)-.0; tear = sum(-d*np.exp(-((ww-p)/.018)**2) for p, d in zip(r.uniform(.2, .8, 2), r.uniform(.05, .13, 2))); k = (s[:, 0, 0][:, None]*np.clip(edge+tear, .1, 1)[None])       # how far down each column the skin reaches
        look = lambda C: np.stack([np.interp(k*(nu-1), np.arange(nu), C[:, m]) for m in range(3)], -1)
        P = look(A_)*(1-w)+look(B_)*w
        if top is not None: tp = np.stack([np.interp(ww*59, np.arange(60), top[:, m]) for m in range(3)], 1); P = P+(1-k[..., None])*(tp[None]-(A_[0]*(1-w)+B_[0]*w))
        P = P+np.array([0, -1., 0])*(1.5*np.sin(np.pi*w)*np.sin(np.pi*np.clip(k, 0, 1)[..., None]**.7))
        P = P+np.array([0, 1., 0])*(.10*np.sin(ww*26+k*5+seed)*np.sin(np.pi*ww)*k)[..., None]
        m = len(np.vstack(V)) if V else 0; I = np.arange(nu*nw).reshape(nu, nw)+m; V.append(P.reshape(-1, 3)); a, b, c, d = I[:-1, :-1], I[:-1, 1:], I[1:, 1:], I[1:, :-1]; G.append(np.vstack([np.stack([x.ravel() for x in t], 1) for t in ((a, b, c), (a, c, d))]))
        vein = np.max([ss(.022*(1.1-k), .0, np.abs(ww[None]-(p+(.07*np.sin(k*9+q)+.025*np.sin(k*31+q*2))*k)))*ss(-.05, .25, k) for p, q in ((.28, seed), (.52, seed+2), (.76, seed+4))], 0); K.append(k.ravel()); U.append((vein*(1-ss(.7, 1, k))).ravel())
    curves = [curve(p, 60)[0] for p in TIPS]
    sheet(curves[0], curves[1], None, 1, .20); sheet(curves[1], curves[2], None, 2, .20); sheet(curves[2], curves[3], None, 3, .20); sheet(curves[3], inner, fore[::-1], 4, .22); sheet(inner, back, arm[::-1], 5, .16)
    V, G, K, U = np.vstack(V), np.vstack(G), np.concatenate(K), np.concatenate(U); V = np.vstack([V, V*[-1, 1, 1]]); G = np.vstack([G, G[:, ::-1]+len(V)//2]); K, U = np.tile(K, 2), np.tile(U, 2)
    c = mix(np.array([.055, .035, .16]), np.array([.24, .13, .50]), ss(.1, 1, K)); c = mix(c, np.array([.10, .05, .22]), .5*U); c *= (.8+.2*fbm(V, .6, 3))[:, None]; save(out, 'wingskin', v=V, f=G, c=np.clip(c, 0, 1), rough=np.full(len(V), .55), glow=U*.8)

if __name__ == '__main__': globals()[sys.argv[1]](sys.argv[2])
