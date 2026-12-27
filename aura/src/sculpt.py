"""Tools for the hero models: shapes that melt together (distance fields), spikes, tubes, and painting with one shared palette picture.
Axes as in Blender: x right, y forward, z up. In the game that is x right, forward = -Z, y up.
Every corner of a model carries a tone (0 dark .. 1 bright) and a row of the palette, so shading, gradients and glow are painted into the mesh for free."""
import math
import numpy as np
from skimage.measure import marching_cubes

ROWS = {  # palette: eight stops from dark to bright
    'ice': [(28, 66, 150), (52, 112, 205), (86, 156, 235), (126, 194, 250), (166, 220, 255), (205, 240, 255), (232, 250, 255), (255, 255, 255)],
    'demon': [(12, 3, 12), (38, 8, 38), (78, 18, 74), (128, 30, 96), (190, 42, 98), (238, 70, 110), (255, 130, 150), (255, 215, 220)],
    'stone': [(30, 26, 27), (58, 50, 48), (88, 76, 69), (120, 104, 91), (152, 134, 114), (184, 166, 140), (214, 199, 170), (244, 233, 208)],
    'gold': [(64, 34, 8), (120, 70, 14), (178, 114, 28), (224, 160, 48), (250, 202, 92), (255, 228, 145), (255, 244, 200), (255, 255, 245)],
    'water': [(6, 22, 78), (10, 46, 130), (18, 84, 180), (34, 130, 214), (70, 180, 236), (130, 218, 246), (200, 242, 252), (255, 255, 255)],
    'poison': [(8, 22, 12), (20, 50, 20), (38, 88, 26), (66, 132, 30), (110, 180, 38), (166, 222, 58), (212, 248, 120), (246, 255, 214)],
    'venom': [(26, 8, 36), (54, 18, 74), (90, 34, 116), (130, 56, 156), (172, 90, 194), (208, 140, 224), (234, 194, 244), (255, 240, 255)],
    'bone': [(70, 52, 44), (112, 88, 70), (156, 130, 102), (194, 170, 136), (222, 204, 170), (240, 228, 202), (250, 244, 228), (255, 255, 250)],
    'basalt': [(5, 3, 8), (12, 7, 18), (22, 13, 32), (36, 21, 48), (54, 32, 66), (78, 48, 88), (112, 74, 120), (160, 116, 164)],
    'magma': [(60, 0, 30), (120, 4, 60), (190, 10, 88), (240, 32, 112), (255, 76, 146), (255, 134, 186), (255, 196, 222), (255, 250, 252)],
    'bolt': [(70, 34, 0), (140, 78, 0), (210, 136, 8), (250, 190, 24), (255, 222, 70), (255, 240, 140), (255, 250, 206), (255, 255, 250)],
    'wind': [(8, 52, 54), (20, 90, 88), (42, 134, 124), (78, 178, 160), (126, 214, 192), (176, 238, 220), (220, 250, 240), (255, 255, 255)],
    'ember': [(30, 6, 4), (70, 12, 6), (130, 22, 8), (200, 48, 10), (246, 100, 20), (255, 160, 60), (255, 214, 130), (255, 248, 220)],
    'vine': [(14, 20, 10), (28, 40, 16), (48, 66, 22), (74, 96, 30), (104, 126, 42), (138, 156, 62), (176, 186, 96), (216, 216, 150)],
    'grey': [(10, 10, 12), (44, 44, 50), (80, 80, 90), (118, 118, 130), (156, 156, 168), (192, 192, 202), (226, 226, 234), (255, 255, 255)],
    'rose': [(120, 40, 90), (170, 70, 130), (214, 110, 170), (240, 150, 196), (252, 190, 218), (255, 218, 234), (255, 240, 247), (255, 255, 255)],
    'storm': [(6, 18, 24), (12, 38, 46), (24, 64, 72), (48, 98, 104), (92, 142, 144), (150, 190, 188), (208, 230, 226), (255, 255, 250)],
    'sea': [(6, 14, 24), (14, 30, 46), (28, 54, 76), (52, 88, 112), (96, 134, 154), (156, 186, 198), (212, 228, 233), (251, 254, 255)],
    'flesh': [(14, 3, 8), (40, 9, 17), (78, 20, 32), (120, 40, 52), (162, 72, 80), (198, 114, 116), (228, 166, 160), (250, 224, 216)],
    'viper': [(8, 6, 13), (20, 14, 32), (38, 26, 58), (62, 44, 88), (96, 74, 124), (140, 118, 164), (186, 172, 200), (232, 228, 238)],
    'toxic': [(20, 44, 10), (48, 96, 16), (86, 150, 24), (132, 204, 40), (172, 238, 74), (204, 252, 130), (230, 255, 186), (250, 255, 236)],
    'night': [(10, 5, 16), (28, 12, 42), (58, 24, 84), (98, 44, 134), (146, 80, 184), (192, 134, 222), (226, 190, 244), (250, 238, 255)],
    'cloud': [(112, 110, 160), (146, 144, 190), (184, 180, 214), (214, 208, 228), (238, 228, 232), (255, 242, 228), (255, 250, 242), (255, 255, 255)],
    'crag': [(7, 6, 7), (20, 17, 17), (38, 33, 31), (60, 52, 47), (86, 75, 66), (118, 103, 89), (156, 138, 118), (204, 186, 160)],
    'amber': [(52, 22, 4), (104, 48, 8), (164, 82, 14), (212, 122, 30), (240, 162, 60), (252, 198, 106), (255, 228, 164), (255, 248, 224)],
    'iron': [(5, 6, 9), (14, 16, 22), (28, 32, 42), (48, 54, 68), (76, 84, 100), (114, 122, 138), (166, 172, 184), (228, 232, 238)],
    'spark': [(120, 66, 8), (190, 118, 18), (240, 172, 44), (255, 208, 92), (255, 230, 148), (255, 244, 200), (255, 252, 234), (255, 255, 252)],
    'porcelain': [(58, 54, 74), (98, 92, 114), (140, 134, 152), (178, 172, 184), (206, 200, 204), (226, 220, 218), (240, 236, 230), (252, 250, 246)],
    'dawn': [(120, 16, 44), (196, 34, 50), (236, 82, 38), (248, 148, 42), (252, 200, 76), (255, 228, 140), (255, 244, 204), (255, 254, 246)],
    'dusk': [(34, 18, 96), (60, 44, 170), (54, 92, 220), (58, 150, 236), (104, 204, 242), (170, 230, 248), (222, 246, 252), (252, 255, 255)],
    'fiend': [(9, 4, 9), (20, 7, 15), (38, 10, 22), (66, 14, 28), (104, 22, 36), (152, 34, 44), (208, 62, 60), (255, 144, 122)],
    'gore': [(60, 0, 10), (120, 6, 20), (182, 14, 30), (230, 40, 44), (255, 84, 72), (255, 142, 118), (255, 202, 178), (255, 248, 240)],
    'stained': [(200, 40, 58), (242, 116, 40), (250, 204, 72), (74, 180, 108), (50, 168, 210), (56, 90, 210), (132, 68, 200), (218, 80, 156)],
    'lacquer': [(26, 4, 8), (62, 8, 14), (108, 14, 20), (156, 24, 26), (198, 42, 34), (230, 78, 52), (250, 138, 92), (255, 214, 176)],
    'steel': [(34, 38, 58), (62, 68, 96), (98, 106, 138), (138, 148, 178), (176, 186, 210), (208, 216, 234), (234, 240, 250), (255, 255, 255)],
    'royal': [(6, 10, 30), (12, 24, 62), (20, 44, 102), (32, 72, 148), (56, 110, 194), (104, 160, 228), (170, 212, 248), (236, 248, 255)],
}
ORDER = list(ROWS)


def smooth(a, b, x):
    t = np.clip((np.asarray(x, float) - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def turn(x=0., y=0., z=0.):  # degrees, first x, then y, then z
    a, b, c = np.radians((x, y, z))
    X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Z @ Y @ X


class Mesh:
    """points, triangles, one palette place per point. Several can be joined with +."""
    def __init__(self, v, f, tone=.5, row='grey', uv=None, flat=False):
        self.v, self.f = np.asarray(v, float).reshape(-1, 3), np.asarray(f, int).reshape(-1, 3)
        if uv is None:
            tone = np.broadcast_to(np.clip(np.asarray(tone, float), 0, 1), (len(self.v),))
            uv = np.column_stack([.012 + .976 * tone, np.full(len(self.v), 1 - (ORDER.index(row) + .5) / len(ORDER))])
        self.uv, self.flat = np.asarray(uv, float), np.full(len(self.f), flat)

    def __add__(self, other):
        out = Mesh(np.vstack([self.v, other.v]), np.vstack([self.f, other.f + len(self.v)]), uv=np.vstack([self.uv, other.uv]))
        out.flat = np.concatenate([self.flat, other.flat])
        return out

    def move(self, matrix=None, by=(0, 0, 0), size=1.):
        out = Mesh((self.v * size) @ (np.eye(3) if matrix is None else matrix).T + np.asarray(by, float), self.f, uv=self.uv)
        out.flat = self.flat.copy()
        if np.linalg.det(np.eye(3) if matrix is None else matrix) * np.prod(np.broadcast_to(size, 3)) < 0: out.f = out.f[:, ::-1]
        return out

    def split(self, shake=0., seed=1):  # own corners for every triangle: flat shading, and `shake` gives every face its own tone
        v, uv = self.v[self.f].reshape(-1, 3), self.uv[self.f].copy()
        if shake: uv[..., 0] = np.clip(uv[..., 0].mean(1, keepdims=True) * .65 + uv[..., 0] * .35 + np.random.default_rng(seed).uniform(-shake, shake, (len(uv), 1)), .012, .988)
        return Mesh(v, np.arange(len(v)).reshape(-1, 3), uv=uv.reshape(-1, 2), flat=True)

    @property
    def normals(self):
        a, b, c = self.v[self.f].transpose(1, 0, 2)
        n = np.cross(b - a, c - a)
        out = np.zeros_like(self.v)
        for i in range(3): np.add.at(out, self.f[:, i], n)
        return out / np.maximum(np.linalg.norm(out, axis=1, keepdims=True), 1e-12)


def total(parts):
    out = parts[0]
    for p in parts[1:]: out = out + p
    return out


class Clay:
    """A distance field on a grid. Everything that is added melts into the rest over the length k."""
    def __init__(self, low, high, step):
        self.low, self.step = np.asarray(low, float), step
        axes = [np.arange(l, h + step, step) for l, h in zip(low, high)]
        self.p = np.stack(np.meshgrid(*axes, indexing='ij'), -1).astype(np.float32)
        self.d = np.full(self.p.shape[:3], 9., np.float32)

    def _join(self, d, k, cut=False):
        if cut: d, old = -d, self.d; h = np.clip(.5 - .5 * (old - d) / k, 0, 1); self.d = old + (d - old) * h + k * h * (1 - h); return self
        h = np.clip(.5 + .5 * (self.d - d) / k, 0, 1)
        self.d = self.d + (d - self.d) * h - k * h * (1 - h)
        return self

    def rod(self, a, b, ra, rb=None, k=.03, cut=False):  # round cone from a to b
        a, b, rb = np.asarray(a, np.float32), np.asarray(b, np.float32), ra if rb is None else rb
        ab, pa = b - a, self.p - a
        t = np.clip(pa @ ab / max(ab @ ab, 1e-9), 0, 1)
        return self._join(np.linalg.norm(pa - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t), k, cut)

    def chain(self, points, radii, k=.03, cut=False):
        for (a, b), (ra, rb) in zip(zip(points, points[1:]), zip(radii, radii[1:])): self.rod(a, b, ra, rb, k, cut)
        return self

    def ball(self, at, radii, matrix=None, k=.03, cut=False):  # ellipsoid
        q, r = self.p - np.asarray(at, np.float32), np.broadcast_to(np.asarray(radii, np.float32), 3)
        if matrix is not None: q = q @ matrix.astype(np.float32)
        k0, k1 = np.linalg.norm(q / r, axis=-1), np.linalg.norm(q / (r * r), axis=-1)
        return self._join(np.where(k0 < 1e-4, -r.min(), k0 * (k0 - 1) / np.maximum(k1, 1e-9)), k, cut)

    def box(self, at, half, round_=.02, matrix=None, k=.03, cut=False):
        q = self.p - np.asarray(at, np.float32)
        if matrix is not None: q = q @ matrix.astype(np.float32)
        q = np.abs(q) - (np.asarray(half, np.float32) - round_)
        return self._join(np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - round_, k, cut)

    def value(self, points):  # distance at any place
        q = (np.asarray(points) - self.low) / self.step
        i = np.clip(np.floor(q).astype(int), 0, np.array(self.d.shape) - 2)
        t, out = np.clip(q - i, 0, 1), 0.
        for a in (0, 1):
            for b in (0, 1):
                for c in (0, 1):
                    w = (t[:, 0] if a else 1 - t[:, 0]) * (t[:, 1] if b else 1 - t[:, 1]) * (t[:, 2] if c else 1 - t[:, 2])
                    out = out + w * self.d[i[:, 0] + a, i[:, 1] + b, i[:, 2] + c]
        return out

    def mesh(self, triangles, row='grey', tone=.5, level=0.):
        d = np.pad(self.d, 1, constant_values=1.)
        v, f, _, _ = marching_cubes(d, level, spacing=(self.step,) * 3)
        m = Mesh(v + self.low - self.step, f[:, ::-1], .5, row)
        a, b, c = m.v[m.f].transpose(1, 0, 2)
        if (np.cross(b - a, c - a) * a).sum() < 0: m.f = m.f[:, ::-1]  # outwards
        m = reduce(m, triangles)
        out = Mesh(m.v, m.f, tone(m.v, self.hollow(m)) if callable(tone) else tone, row)
        return out

    def hollow(self, m, far=.09):  # 0 in deep folds, 1 on free surfaces
        n = m.normals
        return np.clip(sum(self.value(m.v + n * far * s) / (far * s) for s in (.4, 1.)) / 2, 0, 1)


def reduce(m, triangles):
    if len(m.f) <= triangles: return m
    import bpy
    data = bpy.data.meshes.new('tmp')
    data.from_pydata(m.v.tolist(), [], m.f.tolist())
    o = bpy.data.objects.new('tmp', data)
    bpy.context.collection.objects.link(o)
    mod = o.modifiers.new('d', 'DECIMATE')
    mod.ratio, mod.use_collapse_triangulate = triangles / len(m.f), True
    mesh = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    v = np.empty(len(mesh.vertices) * 3); mesh.vertices.foreach_get('co', v)
    mesh.calc_loop_triangles()
    f = np.empty(len(mesh.loop_triangles) * 3, int); mesh.loop_triangles.foreach_get('vertices', f)
    bpy.data.objects.remove(o); bpy.data.meshes.remove(data)
    return Mesh(v.reshape(-1, 3), f.reshape(-1, 3))


def sweep(points, radii, sides=8, tone=.5, row='grey', star=0., flat=False, squash=None, twist=0.):
    """A tube along points; radius 0 at an end makes a tip. `star` pulls every second corner in, `squash` (n x 2) scales across."""
    p, r = np.asarray(points, float), np.asarray(radii, float)
    n = len(p)
    ahead = np.gradient(p, axis=0)
    ahead /= np.maximum(np.linalg.norm(ahead, axis=1, keepdims=True), 1e-9)
    side = np.cross(ahead[0], (0, 0, 1) if abs(ahead[0][2]) < .9 else (0, 1, 0)); side /= np.linalg.norm(side)
    v, tones = [], np.broadcast_to(tone, (n,)) if np.ndim(tone) < 2 else tone
    for i in range(n):
        side = side - ahead[i] * (side @ ahead[i]); side /= np.linalg.norm(side)
        up = np.cross(side, ahead[i])
        for j in range(sides):
            a = 2 * math.pi * j / sides + twist * i / max(n - 1, 1)
            k = r[i] * (1 - star * (j % 2)) + 1e-5
            sx, sy = (1, 1) if squash is None else squash[i]
            v.append(p[i] + side * math.cos(a) * k * sx + up * math.sin(a) * k * sy)
    f = []
    for i in range(n - 1):
        for j in range(sides):
            a, b, c, d = i * sides + j, i * sides + (j + 1) % sides, (i + 1) * sides + (j + 1) % sides, (i + 1) * sides + j
            if r[i] > 1e-4: f.append((a, b, c) if r[i + 1] > 1e-4 else (a, b, d))
            if r[i + 1] > 1e-4: f.append((a, c, d))
    for i, flip in ((0, True), (n - 1, False)):  # lids
        if r[i] > 1e-4:
            v.append(p[i]); mid = len(v) - 1
            for j in range(sides):
                a, b = i * sides + j, i * sides + (j + 1) % sides
                f.append((b, a, mid) if flip else (a, b, mid))
    t = [tones[i] for i in range(n) for _ in range(sides)] + [tones[i] for i in (0, n - 1) if r[i] > 1e-4]
    m = Mesh(v, f, np.asarray(t, float), row, flat=flat)
    a, b, c = m.v[m.f].transpose(1, 0, 2)
    middle = p[np.minimum(m.f[:, 0] // sides, n - 1)]
    if (np.cross(b - a, c - a) * (a - middle)).sum() < 0: m.f = m.f[:, ::-1]
    return m


def sphere(rows=12, around=20, radius=1., tone=.5, row='grey', uv=False):
    v, f, t = [], [], []
    for i in range(rows + 1):
        for j in range(around + 1):
            a, b = math.pi * i / rows, 2 * math.pi * j / around
            v.append((math.sin(a) * math.sin(b) * radius, math.sin(a) * math.cos(b) * radius, math.cos(a) * radius))
            t.append((j / around, 1 - i / rows))
    for i in range(rows):
        for j in range(around):
            a, b, c, d = i * (around + 1) + j, i * (around + 1) + j + 1, (i + 1) * (around + 1) + j + 1, (i + 1) * (around + 1) + j
            if i > 0: f.append((a, c, b)) if False else f.append((a, b, c))
            if i < rows - 1: f.append((a, c, d))
    m = Mesh(v, f, tone, row, uv=np.array(t) if uv else None)
    a, b, c = m.v[m.f].transpose(1, 0, 2)
    if (np.cross(b - a, c - a) * a).sum() < 0: m.f = m.f[:, ::-1]
    return m


def around(n, seed=0, shake=0.):  # n directions evenly over the ball
    i = np.arange(n) + .5
    z, a = 1 - 2 * i / n, i * math.pi * (1 + 5 ** .5)
    d = np.column_stack([np.sqrt(1 - z * z) * np.cos(a), np.sqrt(1 - z * z) * np.sin(a), z])
    if shake: d = d + np.random.default_rng(seed).normal(0, shake, d.shape)
    return d / np.linalg.norm(d, axis=1, keepdims=True)


def waves(p, seed, scale=1., count=6):  # cheap smooth noise in space, about -1..1
    r = np.random.default_rng(seed)
    w, o = r.normal(0, 1.6 * scale, (count, 3)), r.uniform(0, 6.28, count)
    return np.sin(np.asarray(p) @ w.T + o).sum(-1) / count ** .5 / 1.2


def palette(file):
    from PIL import Image
    k = np.linspace(0, 7, 256)
    rows = [np.column_stack([np.interp(k, range(8), [s[c] for s in ROWS[r]]) for c in range(3)]) for r in ORDER]
    Image.fromarray(np.repeat(np.array(rows).round().astype(np.uint8), 256 // len(ORDER), 0)).save(file)


def publish(name, m, picture=None):
    """Makes a Blender object; `picture` is the image file its corners point into."""
    import bpy
    data = bpy.data.meshes.new(name)
    data.from_pydata(m.v.tolist(), [], m.f.tolist())
    layer = data.uv_layers.new(name='UVMap')
    layer.data.foreach_set('uv', m.uv[m.f].reshape(-1, 2).ravel())
    data.polygons.foreach_set('use_smooth', (~m.flat).tolist())
    data.validate(); data.update()
    o = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(o)
    key = str(picture)
    material = bpy.data.materials.get(key) or bpy.data.materials.new(key)
    if not material.use_nodes: material.use_nodes = True
    if picture and not any(n.type == 'TEX_IMAGE' for n in material.node_tree.nodes):
        image = material.node_tree.nodes.new('ShaderNodeTexImage')
        image.image = bpy.data.images.load(str(picture), check_existing=True)
        material.node_tree.links.new(image.outputs['Color'], material.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
    data.materials.append(material)
    size = m.v.max(0) - m.v.min(0)
    print(f'{name:12} {len(m.f):5} triangles, size {size.round(2).tolist()}', flush=True)
    return o
