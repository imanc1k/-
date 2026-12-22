"""Dragon made of flame: smooth sculpted head, jaw and an arm sleeve, cut into colour bands (heat).
Every band becomes its own mesh, so plain glowing materials give a painted fire gradient.
Forward = +Y, up = +Z. Usage: fire_dragon.py OUT.glb"""
import sys, numpy as np, trimesh, fast_simplification
from skimage.measure import marching_cubes
from texlib import noise
COLORS = [(120, 8, 2), (190, 26, 3), (222, 62, 4), (240, 104, 8), (252, 158, 28), (255, 212, 105), (255, 246, 214)]
CUTS = [.16, .32, .48, .63, .77, .89]                      # heat limits between the bands

class Field:
    def __init__(s, lo, hi, h):
        s.lo, s.h = np.array(lo, float), h; ax = [np.arange(a, b, h, dtype=np.float32) for a, b in zip(lo, hi)]
        s.P = np.stack(np.meshgrid(*ax, indexing='ij'), -1); s.d = np.full(s.P.shape[:3], 9., np.float32)
    def add(s, e, k, box=None):
        t = s.d if box is None else s.d[box]; q = np.clip(.5+.5*(t-e)/k, 0, 1); v = t*(1-q)+e*q-k*q*(1-q)
        if box is None: s.d = v
        else: s.d[box] = v
    def chain(s, pts, rad, k=.08, n=14, sx=1.):
        """tapered tube along a smooth curve through pts"""
        pts = np.array(pts, float); t = np.linspace(0, len(pts)-1, n); i = np.minimum(t.astype(int), len(pts)-2); f = (t-i)[:, None]
        E = np.vstack([2*pts[0]-pts[1], pts, 2*pts[-1]-pts[-2]]); a, b, c, d = E[i], E[i+1], E[i+2], E[i+3]
        C = .5*(2*b+(c-a)*f+(2*a-5*b+4*c-d)*f**2+(3*b-a-3*c+d)*f**3); r = np.interp(t, np.arange(len(rad)), rad)
        m = r.max()+3*k; g = [slice(max(int((C[:, j].min()-m-s.lo[j])/s.h), 0), max(int((C[:, j].max()+m-s.lo[j])/s.h)+1, 1)) for j in range(3)]; g = tuple(g); P = s.P[g]; best = np.full(P.shape[:3], 9., np.float32)
        for p, q, r0, r1 in zip(C, C[1:], r, r[1:]):
            w = P-p; v = q-p; w = w*np.array([1/sx, 1, 1]); h = np.clip((w@v)/(v@v), 0, 1); best = np.minimum(best, np.linalg.norm(w-h[..., None]*v, axis=-1)-(r0+(r1-r0)*h))
        s.add(best, k, g)
    def mesh(s, faces):
        v, f, _, _ = marching_cubes(s.d, 0, spacing=(s.h,)*3); v = v+s.lo
        m = trimesh.Trimesh(v, f); trimesh.smoothing.filter_taubin(m, iterations=6)
        v, f = fast_simplification.simplify(m.vertices.astype(np.float32), m.faces.astype(np.int32), max(0., 1-faces/len(f))); m = trimesh.Trimesh(v, f); trimesh.repair.fix_normals(m); return m
two = lambda f: [f(-1), f(1)]
ss = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))
def streak(v, seed): return noise(v[:, 0]*3.2+20, v[:, 2]*3.2+20, v[:, 1]*.9+20, 64, seed)
out = {}
def bands(name, m, heat):
    """cut the triangles along the heat limits"""
    lim = [-9]+CUTS+[9]; T = m.vertices[m.faces]; H = heat[m.faces]
    for b in range(len(COLORS)):
        lo, hi = lim[b], lim[b+1]; tri = []
        inside = (H.min(1) >= lo) & (H.max(1) <= hi); tri += list(T[inside])
        for t, h in zip(T[~inside & (H.max(1) > lo) & (H.min(1) < hi)], H[~inside & (H.max(1) > lo) & (H.min(1) < hi)]):
            poly = [(p, x) for p, x in zip(t, h)]
            for lv, sg in ((lo, 1), (hi, -1)):
                new = []
                for (p, x), (q, y) in zip(poly, poly[1:]+poly[:1]):
                    ip, iq = (x-lv)*sg >= 0, (y-lv)*sg >= 0
                    if ip: new.append((p, x))
                    if ip != iq: k = (lv-x)/(y-x); new.append((p+(q-p)*k, lv))
                poly = new
                if len(poly) < 3: break
            for i in range(1, len(poly)-1): tri.append(np.array([poly[0][0], poly[i][0], poly[i+1][0]]))
        if len(tri) > 20: out[f'{name}_{b}'] = np.array(tri)

# --- upper head ---------------------------------------------------------------------------------
F = Field((-1.5, -3.0, -.9), (1.5, 1.75, 2.0), .034)
F.chain([(0, -1.9, .02), (0, -1.1, .12), (0, -.45, .28), (0, -.1, .30)], [.16, .36, .46, .40], .1, sx=1.12)
F.chain([(0, -.2, .32), (0, .35, .24), (0, .85, .17), (0, 1.22, .22), (0, 1.38, .30)], [.42, .32, .24, .235, .15], .1, sx=1.2)
for s in (-1, 1):
    F.chain([(s*.12, 1.28, .36), (s*.17, 1.26, .58), (s*.22, 1.08, .78)], [.12, .08, .012], .07)              # nose flames
    F.chain([(s*.20, 1.28, .06), (s*.29, .8, .07), (s*.38, .3, .08), (s*.50, -.3, .06)], [.07, .085, .10, .10], .06)   # lip
    F.chain([(s*.17, .52, .44), (s*.34, .16, .60), (s*.52, -.35, .74), (s*.74, -.95, .80), (s*.86, -1.5, 1.05)], [.05, .13, .14, .09, .01], .06)  # brow
    F.chain([(s*.24, -.35, .60), (s*.40, -.85, 1.02), (s*.42, -1.45, 1.14), (s*.55, -2.1, 1.62)], [.20, .20, .13, .01], .10, 18)    # horns
    F.chain([(s*.48, -.35, .34), (s*.80, -.80, .46), (s*.92, -1.35, .40), (s*1.14, -1.95, .66)], [.17, .17, .11, .01], .10)
    F.chain([(s*.46, -.30, .10), (s*.76, -.70, .02), (s*.86, -1.2, -.12), (s*1.06, -1.7, -.04)], [.15, .15, .10, .01], .10)
    F.chain([(s*.36, -.9, .30), (s*.60, -1.4, .24), (s*.62, -1.95, .10), (s*.80, -2.5, .22)], [.18, .15, .10, .01], .10)
    F.chain([(s*.28, -.9, .55), (s*.48, -1.4, .70), (s*.46, -2.0, .72), (s*.62, -2.55, .98)], [.18, .15, .10, .01], .10)
    F.chain([(s*.26, -1.0, -.10), (s*.42, -1.5, -.26), (s*.40, -2.0, -.36), (s*.52, -2.5, -.32)], [.17, .14, .09, .01], .10)
F.chain([(0, .1, .58), (0, -.35, .92), (0, -.85, 1.04), (0, -1.3, 1.36)], [.08, .15, .11, .01], .09)
F.chain([(0, -.5, .72), (0, -1.05, 1.02), (0, -1.65, 1.06), (0, -2.3, 1.36)], [.18, .17, .11, .01], .10)
F.chain([(0, -1.2, .30), (.05, -1.8, .40), (-.05, -2.3, .34), (0, -2.85, .5)], [.28, .20, .12, .01], .10)
P = F.P; roof = np.where(P[..., 1] > -.55, .04-P[..., 2]-.10*ss(1.0, 1.4, P[..., 1]), -9); F.d = np.maximum(F.d, roof.astype(np.float32))
m = F.mesh(5200); v, n = m.vertices, m.vertex_normals; ay = v[:, 1]
rad = np.hypot(v[:, 0]*.9, v[:, 2]-.25)
eye = np.array([.40, .16, .38]); de = np.linalg.norm((np.abs(v*[1, 1, 1])*[1, 0, 0]+v*[0, 1, 1]-eye)*[.5, .62, 1.25], axis=1)
heat = .60+.34*ss(-.2, 1.3, ay)-.20*ss(-.4, -2.4, ay)-.42*ss(.38, 1.15, rad)+.30*streak(v, 3)+.07*n[:, 2]
heat -= .55*ss(.20, .10, de)                                # dark socket around the eye
heat = np.where((n[:, 2] < -.75) & (v[:, 2] < .12) & (ay > -.6), .20+.0*heat, heat)   # palate
bands('Upper', m, heat)
# --- jaw ----------------------------------------------------------------------------------------
J = Field((-1.2, -1.9, -1.1), (1.2, 1.5, .3), .032)
J.chain([(0, -.75, -.06), (0, -.2, -.14), (0, .4, -.17), (0, .9, -.17), (0, 1.14, -.10)], [.30, .30, .22, .17, .10], .08, sx=1.35)
for s in (-1, 1):
    J.chain([(s*.36, -.4, -.16), (s*.60, -.8, -.34), (s*.64, -1.25, -.40), (s*.80, -1.7, -.36)], [.16, .13, .08, .01], .08)
    J.chain([(s*.26, .0, -.30), (s*.36, -.3, -.52), (s*.36, -.65, -.62), (s*.44, -1.0, -.62)], [.12, .10, .06, .01], .07)
J.chain([(0, .95, -.26), (0, .86, -.46), (0, .62, -.66)], [.10, .08, .01], .06); J.chain([(0, .5, -.32), (0, .3, -.55), (0, 0, -.72)], [.11, .08, .01], .06)
J.d = np.maximum(J.d, (J.P[..., 2]+.07).astype(np.float32)*np.where(J.P[..., 1] > -.6, 1, .0)-np.where(J.P[..., 1] > -.6, 0, 9).astype(np.float32))
m = J.mesh(2200); v, n = m.vertices, m.vertex_normals; ay = v[:, 1]
heat = .56+.34*ss(-.2, 1.1, ay)-.45*ss(.22, .62, -v[:, 2])-.3*ss(-.5, -1.6, ay)-.25*ss(.45, .8, np.abs(v[:, 0]))+.28*streak(v, 8)
heat = np.where((n[:, 2] > .75) & (v[:, 2] > -.13), .20, heat); bands('Lower', m, heat)
# --- teeth and eyes -----------------------------------------------------------------------------
def cone(p, d, L, r, back):
    c = np.array([np.array(p)+np.array(d)*L*t+np.array([0, -back*L*t*t, 0]) for t in np.linspace(0, 1, 5)]); R = [r*(1-t)**.8 for t in np.linspace(0, 1, 5)]; T = []
    ring = [[c[i]+np.array([np.cos(a)*R[i], np.sin(a)*R[i], 0]) for a in np.linspace(0, 2*np.pi, 7)[:-1]] for i in range(5)]
    for A_, B_ in zip(ring, ring[1:]):
        for i in range(6): j = (i+1) % 6; T += [[A_[i], A_[j], B_[j]], [A_[i], B_[j], B_[i]]]
    return T
tu, tl, ey = [], [], []
for s in (-1, 1):
    for y, L in ((1.22, .36), (1.02, .20), (.84, .27), (.65, .17), (.47, .23), (.30, .15), (.14, .12)): tu += cone((s*np.interp(y, [.1, 1.0, 1.25], [.37, .24, .17]), y, .07), (0, .05, -1), L, .055, .25)
    for y, L in ((1.03, .30), (.86, .17), (.68, .22), (.50, .14), (.33, .18)): tl += cone((s*np.interp(y, [.3, .9, 1.1], [.27, .20, .11]), y, -.10), (0, .05, 1), L, .05, .25)
    a = [np.array([s*(.47 if i in (1, 3) else .44), .16+dy, .38+dz]) for i, (dy, dz) in enumerate(((.17, -.09), (.03, .035), (-.19, .10), (-.02, -.065)))]; o = np.array([s*.05, 0, 0])
    for q in ([0, 1, 2], [0, 2, 3]): ey += [[a[i]+o for i in q], [a[i]+o for i in q[::-1]]]
out['TeethUpper'], out['TeethLower'], out['Eyes'] = map(np.array, (tu, tl, ey))
# --- sleeve: flame tongues spiralling around the arm; also the segments of the flying body --------
K = Field((-1.1, -2.2, -1.1), (1.1, .8, 1.1), .034); r = np.random.default_rng(5)
for i in range(7):
    a0 = 2*np.pi*i/7; L = r.uniform(1.5, 2.3); tw = r.uniform(.9, 1.4); q = np.linspace(0, 1, 5)
    K.chain([((.40+.10*np.sin(3*t)+.22*t*t)*np.cos(a0+tw*t), .55-L*t, (.40+.10*np.sin(3*t)+.22*t*t)*np.sin(a0+tw*t)) for t in q], [.10, .19, .16, .09, .008], .07, 18)
m = K.mesh(2600); v = m.vertices; bands('Sleeve', m, .92-.62*ss(.5, -1.7, v[:, 1])-.22*ss(.45, .75, np.hypot(v[:, 0], v[:, 2]))+.26*streak(v, 11))

sc = trimesh.Scene()
for k, t in out.items():
    t = np.asarray(t, float); t = t[np.linalg.norm(np.cross(t[:, 1]-t[:, 0], t[:, 2]-t[:, 0]), axis=1) > 1e-9]; q = t.reshape(-1, 3)[:, [0, 2, 1]]*[1, 1, -1]     # glTF axes: Y up
    c = COLORS[int(k[-1])] if k[-1].isdigit() else (255, 250, 235); g = trimesh.Trimesh(q, np.arange(len(q)).reshape(-1, 3), process=False); g.merge_vertices()
    g.visual = trimesh.visual.TextureVisuals(material=trimesh.visual.material.PBRMaterial(baseColorFactor=[*c, 255], name=k)); sc.add_geometry(g, geom_name=k, node_name=k); print(k, len(t), end='; ')
sc.export(sys.argv[1]); print()
