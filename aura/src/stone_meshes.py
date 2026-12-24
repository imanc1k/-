"""The new earth hero: the plates of his gauntlet, the golem, a slab torn out of the floor, the walls of the canyon. python (with bpy) stone_meshes.py OUT.glb PALETTE.png
Up is z, forward is y. Palette rows of sculpt.py: 'crag' (dark heavy stone with pale edges) and 'amber' (only what shines in the cracks)."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]


def rough(c, seed, deep=.02, size=5.):  # hewn, not cast: the surface is broken in big and small
    p = c.p.reshape(-1, 3)
    c.d = c.d + (deep * (np.abs(waves(p * size, seed)) - .5) + deep * .45 * waves(p * size * 2.7, seed + 1)).reshape(c.d.shape).astype(np.float32)
    return c


def split(c, seed, count, wide=.008, deep=.03):  # cracks: thin flat cuts that go a little way in from outside
    r = np.random.default_rng(seed); solid = c.d.copy()
    for n in around(count, seed, .3):
        at = r.uniform(-.25, .25); warp = .035 * waves(c.p.reshape(-1, 3) * 4, seed + count).reshape(c.d.shape)
        gap = np.abs(c.p @ n.astype(np.float32) - at + warp) - wide
        c.d = np.maximum(c.d, -np.maximum(gap, -(solid + deep)))
    return c


def hewn(seed, size=6., lift=0.):  # tones: pale worn edges, dark folds, layers of colour
    def tone(v, free):
        top = smooth(-.5, .6, v[:, 2] / max(np.abs(v[:, 2]).max(), .01))
        return np.clip(lift + .1 + .2 * top + .1 * waves(v * size, seed) + .06 * waves(v * size * 4, seed + 3) + .5 * smooth(.72, 1.02, free) ** 2 - .34 * smooth(.62, .3, free), .02, .96)
    return tone


def stone(c, triangles, seed, size=6., lift=0.): return c.mesh(triangles, 'crag', hewn(seed, size, lift)).split(.035, seed)  # hard facets: smooth ones look like clay


# The gauntlet: a fist and plates round a forearm. The arm runs up (z), the fist is below; -y is the back of the hand ---------------------------------
def fist():  # origin: the middle of the hand, fingers point down and forward
    c = Clay((-.75, -.75, -.8), (.75, .75, .65), .022)
    c.box((0, 0, .06), (.46, .4, .34), .07, k=.04)
    c.box((0, -.3, .1), (.42, .16, .32), .05, turn(x=6), k=.02)
    for i in range(4):
        x = -.345 + .23 * i
        c.box((x, -.12 + .02 * abs(i - 1.5), -.36), (.105, .27, .16), .04, turn(x=-8, z=(i - 1.5) * 3), k=.012)
        c.box((x, .24, -.3), (.1, .14, .2), .035, turn(x=10), k=.012)
        c.box((x, -.36, -.2), (.092, .08, .12), .03, turn(x=-20), k=.012)  # knuckles
    c.box((.44, .22, -.04), (.13, .26, .14), .045, turn(z=22, y=-14), k=.02)
    c.box((0, 0, .46), (.36, .34, .12), .04, k=.02)
    return stone(split(rough(c, 3, .018, 6), 5, 5, .007, .035), 2100, 4)


def plate(seed, high, wide, thick=.12, lip=.05):  # a curved plate that lies on the arm (radius 1 round z), its middle looks along +y
    c = Clay((-1.05, -.1, -high / 2 - .2), (1.05, 1.4, high / 2 + .2), .034)
    p = c.p; a = np.arctan2(p[..., 0], p[..., 1]); rad = np.hypot(p[..., 0], p[..., 1])
    edge = wide * (1 - .16 * p[..., 2] / high) + .05 * waves(np.stack([p[..., 2] * 3, p[..., 2] * 2, a * 0], -1).reshape(-1, 3), seed).reshape(a.shape)
    side = (np.abs(a) - edge) * rad; tall = np.abs(p[..., 2] + .1 * np.cos(a * 2.4) + .03 * np.sin(a * 9 + seed)) - high / 2
    shell = np.abs(rad - 1 - .16 * p[..., 2] / high - .07 * np.cos(a * 3)) - thick
    ridge = np.abs(rad - 1.12) - thick * 1.15; ridge = np.maximum(ridge, np.abs(a) - .16)
    q = np.maximum(np.minimum(shell, ridge), np.maximum(side, tall))
    c.d = q.astype(np.float32)
    return stone(split(rough(c, seed, .035, 4), seed + 7, 3, .012, .06), 620, seed)


# What was the floor ------------------------------------------------------------------------------------------------------------------------------
def slab():  # stands upright: 1 wide, 1 high, its smooth face (the old floor) looks forward, the other side is torn
    c = Clay((-.62, -.4, -.6), (.62, .22, .62), .02)
    r = np.random.default_rng(5); d = np.full(c.d.shape, -9., np.float32)
    for i in range(9):
        a = 2 * math.pi * (i + r.uniform(-.25, .25)) / 9; n = np.array([math.cos(a), r.uniform(-.25, .25), math.sin(a)], np.float32); d = np.maximum(d, c.p @ n - r.uniform(.43, .53))
    back = .12 + .05 * waves(c.p.reshape(-1, 3) * 4, 8).reshape(d.shape) + .07 * np.floor(2.5 * (1 - np.hypot(c.p[..., 0], c.p[..., 2]) * 1.5).clip(0, 1)) / 2.5
    d = np.maximum(d, np.maximum(c.p[..., 1] - .07, -c.p[..., 1] - back)); c.d = d.astype(np.float32)
    f = c.p[..., 1] > -.02; e = rough(c, 9, .016, 7); e.d = np.where(f, d, e.d)
    return stone(split(e, 12, 4, .006, .06), 900, 6, 7, .06)


def rubble():  # one honest stone with broken corners
    c = Clay((-.65,) * 3, (.65,) * 3, .03); d = np.full(c.d.shape, -9., np.float32)
    for n, k in zip(around(13, 4, .25), np.random.default_rng(8).uniform(.36, .5, 13)): d = np.maximum(d, c.p @ n.astype(np.float32) - k)
    c.d = d; return stone(rough(c, 21, .03, 5), 260, 9)


def ridge():  # the scar the canyon leaves: broken plates pressed against each other, 1 long (x), about .5 high
    c = Clay((-.62, -.45, -.15), (.62, .45, .62), .022); r = np.random.default_rng(14)
    for i in range(9):
        x = -.5 + i / 8 + r.uniform(-.03, .03); s = 1 if i % 2 else -1; h = r.uniform(.2, .5) * (1 - .35 * abs(x) * 2)
        c.box((x, s * .07, h * .35), (r.uniform(.07, .12), r.uniform(.05, .08), h * .65), .012, turn(x=s * r.uniform(12, 34), y=r.uniform(-22, 22), z=r.uniform(-24, 24)), k=.012)
    c.box((0, 0, -.06), (.56, .24, .09), .04, k=.05)
    return stone(rough(c, 15, .02, 6), 1100, 15)


def wall(seed):
    """A side of the canyon: 1 wide (x), 1 high, top at z = 0, looks forward (y). Layers of rock stand out over each other; the light ends on the way down."""
    n, m = 30, 40; r = np.random.default_rng(seed)
    x = np.linspace(-.5, .5, n + 1); z = -np.linspace(0, 1, m + 1) ** 1.15
    X, Z = np.meshgrid(x, z, indexing='ij'); q = np.stack([X * 1.2, Z * 2.6, X * 0], -1).reshape(-1, 3)
    bend = Z + .03 * waves(np.stack([X * 2, X * 0, X * 0], -1).reshape(-1, 3), seed).reshape(X.shape) + .1 * X * (1 if seed % 2 else -1)
    cuts = np.sort(r.uniform(-1.1, .02, 17)); layer = np.searchsorted(cuts, bend); out = r.uniform(-.05, .06, 19)[layer]
    pillars = np.abs(waves(np.stack([X * 7, Z * .9, X * 0], -1).reshape(-1, 3), seed + 4)).reshape(X.shape)
    Y = out + .11 * waves(q * 2.2, seed + 1).reshape(X.shape) + .07 * pillars + .02 * waves(q * 9, seed + 2).reshape(X.shape) - .06 * smooth(-.06, 0, Z) + .1 * Z
    X = X + .012 * waves(q * 8, seed + 6).reshape(X.shape) * (np.abs(X) < .49); Z = Z + .006 * waves(q * 9, seed + 7).reshape(X.shape) * (Z < 0)
    shade = r.uniform(-.1, .14, 19)[layer]; light = (1 - smooth(-.12, -.9, Z)) ** 1.2
    dY = np.gradient(Y, axis=1); tone = np.clip((.5 + shade + 1.6 * dY + .5 * (Y - Y.mean())) * (.1 + .9 * light), .01, .9)
    v = np.stack([X, Y, Z], -1).reshape(-1, 3); t = tone.ravel(); f = []; w = m + 1
    for i in range(n):
        for j in range(m): a, b, c_, d = i * w + j, (i + 1) * w + j, (i + 1) * w + j + 1, i * w + j + 1; f += [(a, c_, b), (a, d, c_)]
    k = len(v); lid = [(a, -.42, 0) for a in x]; v = np.vstack([v, lid]); t = np.append(t, np.full(n + 1, .4))
    for i in range(n): f += [(i * w, (i + 1) * w, k + i + 1), (i * w, k + i + 1, k + i)]
    mesh = Mesh(v, f, t, 'crag'); a, b, c_ = mesh.v[mesh.f].transpose(1, 0, 2)
    if np.cross(b - a, c_ - a)[:2 * n * m, 1].sum() < 0: mesh.f = mesh.f[:, ::-1]
    return mesh.split(.035, seed)


# The golem. Everything hangs on shoulders 2 wide; the parts are put together in StoneFX -----------------------------------------------------------------
def torso():  # origin: between the shoulders; about 2 wide, 1.5 high
    c = Clay((-1.35, -.85, -1.5), (1.35, .95, .65), .04)
    for s in (-1, 1):
        c.box((s * .42, .2, -.18), (.42, .42, .4), .07, turn(x=-10, y=s * 9, z=-s * 12), k=.03)  # chest
        c.box((s * .82, -.06, .12), (.34, .46, .34), .08, turn(y=s * 24, x=6), k=.03)  # shoulders
        c.box((s * .34, .14, -.78), (.3, .32, .26), .06, turn(x=6, y=-s * 8), k=.025)
        c.box((s * .52, -.38, .1), (.36, .28, .42), .07, turn(x=18, y=s * 14), k=.03)
        for i in range(2): c.box((s * (.62 + .3 * i), -.36, .42 - .12 * i), (.11, .13, .26 - .06 * i), .02, turn(x=26, y=s * (12 + 16 * i), z=20 * s), k=.015)
    c.box((0, .02, -.45), (.4, .4, .7), .1, k=.06); c.box((0, .06, -1.2), (.46, .36, .28), .06, k=.04)
    return stone(split(rough(c, 31, .04, 2.6), 33, 7, .014, .08), 3000, 31, 3)


def head():  # origin: the neck; the face looks forward, the jaw stands out
    c = Clay((-.55, -.5, -.3), (.55, .7, .8), .02)
    c.box((0, .02, .26), (.32, .34, .32), .07, k=.03); c.box((0, .2, .02), (.29, .3, .15), .05, turn(x=8), k=.02)
    c.box((0, .33, .43), (.36, .11, .09), .03, turn(x=-16), k=.015)  # brow
    for s in (-1, 1):
        c.box((s * .29, .16, .14), (.1, .22, .17), .035, turn(z=-s * 12), k=.015); c.box((s * .2, -.08, .62), (.09, .2, .11), .025, turn(x=-20, y=s * 16), k=.015)
        c.box((s * .155, .36, .29), (.1, .12, .038), .012, turn(y=-s * 14), k=.012, cut=True)
    c.box((0, .4, .23), (.055, .08, .12), .02, turn(x=-10), k=.012); c.box((0, .52, .06), (.2, .1, .012), .006, k=.008, cut=True)
    return stone(split(rough(c, 41, .016, 6), 44, 4, .006, .035), 1700, 41)


def eyes(): return total([sphere(5, 8, 1., .72, 'amber').move(np.diag([.085, .03, .024]) @ turn(y=-s * 14), (s * .155, .3, .29)) for s in (-1, 1)])


def limb(seed, a, b):  # from the origin down to z = -1; a, b: how thick above and below
    c = Clay((-.62, -.62, -1.15), (.62, .62, .15), .03)
    c.box((0, 0, -.26), (a, a * .92, .3), .06, turn(z=14), k=.03); c.box((0, .02, -.7), (b, b * .95, .32), .06, turn(z=-10, x=4), k=.03); c.rod((0, 0, 0), (0, 0, -1), .17, .2, k=.05)
    for i in range(3): t = i * 2.1 + seed; c.box((math.cos(t) * b * .9, math.sin(t) * b * .9, -.62 + .1 * i), (.12, .1, .28), .025, turn(x=8, z=math.degrees(t)), k=.015)
    return stone(split(rough(c, seed, .028, 4), seed + 2, 4, .01, .05), 1000, seed)


def veins(points, wide):  # a crooked shining line for a wall or a floor: flat ribbons
    return total([sweep(p, [wide * (.3 + .7 * math.sin(math.pi * (i + .6) / (len(p) + .2))) for i in range(len(p))], 4, .6, 'amber', squash=[(1, .5)] * len(p)) for p in points])


def seam():  # a branched crack that lies in the xz plane, 1 high, top at 0: light far down in the canyon
    r = np.random.default_rng(3); lines = []
    def grow(x, z, a, left, wide):
        p = [(x, 0, z)]
        while left > 0:
            step = r.uniform(.06, .12); a += r.uniform(-.8, .8); a = np.clip(a, -.9, .9); x += math.sin(a) * step; z -= math.cos(a) * step; left -= step; p.append((x, 0, z))
            if wide > .008 and r.random() < .35 and left > .12: grow(x, z, a + r.choice([-1, 1]) * .9, left * .5, wide * .6)
        if len(p) > 2: lines.append((p, wide))
    grow(-.12, 0, .1, 1., .016); grow(.24, -.3, -.2, .6, .012)
    return total([veins([p], w) for p, w in lines])


PARTS = {'RockFist': fist, 'RockPlateA': lambda: plate(3, .8, .95), 'RockPlateB': lambda: plate(8, .62, .7, .11), 'RockSlab': slab, 'RockLump': rubble, 'RockRidge': ridge, 'CanyonA': lambda: wall(3), 'CanyonB': lambda: wall(8), 'CanyonVein': seam,
         'GolemTorso': torso, 'GolemHead': head, 'GolemEyes': eyes, 'GolemArm': lambda: limb(5, .3, .27), 'GolemFore': lambda: limb(9, .27, .4)}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 3
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
    if len(sys.argv) > 3:  # a look at all of them
        s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 24; s.cycles.use_denoising = False; s.render.resolution_x, s.render.resolution_y = 1700, 560
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera = cam; cam.data.type = 'ORTHO'
        sun = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sun.data.energy = 4; sun.rotation_euler = (math.radians(-50), math.radians(25), 0); s.collection.objects.link(sun)
        s.world = bpy.data.worlds.new('w'); s.world.color = (.25, .27, .32); s.view_settings.view_transform = 'Standard'
        for k in range(2):
            cam.location = (9 + 21 * k, 30, 8); cam.rotation_euler = (math.radians(-75 + 0), math.radians(180), 0); cam.data.ortho_scale = 22
            from mathutils import Vector
            cam.rotation_euler = (Vector((9 + 21 * k, 0, 0)) - cam.location).to_track_quat('-Z', 'Y').to_euler(); s.render.filepath = f'{sys.argv[3]}_{k}.png'; bpy.ops.render.render(write_still=True)
