"""The new atom hero: the reactor in his chest, the glowing cracks along his arms, the accelerator, a nucleus, a cell. python (with bpy) atom_meshes.py OUT.glb PALETTE.png
Up is z, forward is y. Colours are the palette rows 'basalt' (dark violet metal), 'venom' (violet light) and 'magma' (pink light) of sculpt.py."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]
unit = lambda v: np.asarray(v, float) / np.linalg.norm(v)


def box(size, at=(0, 0, 0), spin=None, tones=(.25, .6), row='basalt', taper=1.):
    """A block with a bevelled look: dark at the foot, light at the top (z). `taper`: how wide the top is."""
    x, y, z = np.asarray(size, float) / 2
    v = [(sx * x * (taper if sz > 0 else 1), sy * y * (taper if sz > 0 else 1), sz * z) for sz in (-1, 1) for sx, sy in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    f = [(0, 2, 1), (0, 3, 2), (4, 5, 6), (4, 6, 7)] + [t for i in range(4) for t in ((i, (i + 1) % 4, 4 + (i + 1) % 4), (i, 4 + (i + 1) % 4, 4 + i))]
    return Mesh(v, f, [tones[0]] * 4 + [tones[1]] * 4, row, flat=True).split(.08, 3).move(spin, at)

def ring(radius, wide, deep, n, tones, row, bump=0.):
    """A band round the y axis: `wide` outwards, `deep` along y, with an edge that catches the light. `bump`: every second piece stands out."""
    v, f, t = [], [], []
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        r = radius + (bump if i % 2 else 0)
        loop = [(r - wide / 2, -deep * .3), (r - wide / 2, deep * .3), (r - wide * .2, deep / 2), (r + wide * .3, deep / 2), (r + wide / 2, deep * .2), (r + wide / 2, -deep * .2), (r + wide * .3, -deep / 2), (r - wide * .2, -deep / 2)]
        tone = [tones[1], tones[1], tones[1], tones[0], tones[0], tones[0], tones[0], tones[1]]
        s = len(v)
        for c in (a, b): v += [(math.cos(c) * p, q, math.sin(c) * p) for p, q in loop]; t += tone
        for k in range(8): m = (k + 1) % 8; f += [(s + k, s + m, s + 8 + m), (s + k, s + 8 + m, s + 8 + k)]
        if bump:
            for e in (0, 8): f += [(s + e, s + e + k, s + e + k + 1) if e == 0 else (s + e, s + e + k + 1, s + e + k) for k in range(1, 7)]
    m = Mesh(v, f, np.clip(t, 0, 1), row, flat=True)
    a, b, c = m.v[m.f].transpose(1, 0, 2); mid = (a + b + c) / 3; core = mid * (1, 0, 1); core = core / np.maximum(np.linalg.norm(core, axis=1, keepdims=True), 1e-9) * radius
    bad = (np.cross(b - a, c - a) * (mid - core)).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]
    return m

def spoke(angle, far, m):  # puts a block that stands on the origin out on the ring, its top points outwards
    return m.move(turn(y=90 - math.degrees(angle)), (math.cos(angle) * far, 0, math.sin(angle) * far))

def reactor():  # 1 wide, worn on the chest and on the back; the light in its middle is made by the game
    parts = [ring(.36, .12, .16, 12, (.35, .8), 'basalt', .025), ring(.27, .05, .2, 24, (.7, .95), 'venom')]
    for i in range(6): a = i * math.pi / 3 + math.pi / 6; parts += [spoke(a, .43, box((.13, .13, .16), tones=(.4, .75), taper=.55)), spoke(a, .37, box((.05, .19, .12), tones=(.8, 1), row='magma'))]
    for i in range(3): a = i * 2 * math.pi / 3 + math.pi / 2; parts.append(spoke(a, .19, box((.035, .06, .15), tones=(.95, .5), row='venom')))
    return total(parts)

def veins():  # cracks full of light round an arm that is 1 high and .5 wide
    dice, parts = np.random.default_rng(41), []
    def skin(a, z, out=.262):  # a rounded square
        x, y = math.cos(a), math.sin(a); k = out / (abs(x) ** 5 + abs(y) ** 5) ** .2
        return np.array((x * k, y * k, z))
    def crack(a, z, way, steps, wide):
        path = [skin(a, z)]
        for i in range(steps):
            a += way * dice.uniform(.05, .42) * (1 if i % 2 else -.55); z += dice.uniform(.05, .1); path.append(skin(a, z))
            if i % 3 == 1 and wide > .012 and z < .4: crack(a, z, -way if i % 2 else way, 3, wide * .6)
            if z > .47: break
        n = len(path); parts.append(sweep(path, [wide * (1 - .75 * i / max(n - 1, 1)) for i in range(n)], 4, [.95 - .4 * i / n for i in range(n)], 'venom', flat=True))
    for i in range(5): crack(i * 2 * math.pi / 5 + .3, -.5, 1 if i % 2 else -1, 11, .021)
    return total(parts)

def cluster():  # protons and neutrons, 1 wide
    parts, spots = [], [np.zeros(3)] + [unit(p) * .3 for p in around(13, 5)]
    for i, p in enumerate(spots):
        m = sphere(7, 12, .185, 0, 'venom'); light = np.clip(.42 + .4 * m.v[:, 2] / .185 + .25 * (np.linalg.norm(m.v + p, axis=1) - .3) / .185, .05, 1)
        parts.append(Mesh(m.v + p, m.f, light, 'magma' if i % 2 else 'venom'))
    return total(parts)

def cell():  # a plate out of the living wall, 1 wide, six corners
    v, f, t = [(0, .05, 0), (0, -.05, 0)], [], [.3, .3]
    for r, y, tone in ((.36, .02, .35), (.42, .12, .75), (.49, .06, .95), (.49, -.06, .6), (.42, -.12, .75), (.36, -.02, .35)):
        for i in range(6): a = i * math.pi / 3; v.append((math.cos(a) * r, y, math.sin(a) * r)); t.append(tone)
    for i in range(6):
        m = (i + 1) % 6; f += [(0, 2 + m, 2 + i), (1, 32 + i, 32 + m)]
        for k in range(5): a, b = 2 + k * 6, 8 + k * 6; f += [(a + i, a + m, b + m), (a + i, b + m, b + i)]
    return Mesh(v, f, t, 'venom', flat=True)

def palm():  # a great right hand, open, its hollow looks forward; 1.2 high, the wrist ends at -.42
    c = Clay((-.44, -.2, -.46), (.36, .34, .92), .0105)
    c.chain([(0, -.01, -.44), (0, -.005, -.3), (0, 0, -.12)], (.105, .092, .1), .06)
    c.ball((0, 0, .08), (.175, .07, .2), k=.07).ball((-.1, .035, .0), (.08, .06, .14), turn(0, -22), k=.05).ball((.105, .03, .0), (.055, .05, .15), k=.05)  # the ball of the thumb, the edge of the hand
    c.ball((0, .115, .1), (.075, .06, .1), k=.05, cut=True)  # its hollow
    for x, z, lean, long, thick in ((-.125, .235, -9, .43, .042), (-.043, .265, -2, .49, .044), (.043, .255, 5, .455, .042), (.122, .215, 13, .36, .036)):
        a, bend, p, pts = math.radians(lean), 0., np.array((x, 0., z)), []
        pts.append(p)
        for part, curl in ((.46, 9), (.31, 15), (.23, 12)):
            bend += math.radians(curl); p = p + np.array((math.sin(a) * math.cos(bend), math.sin(bend), math.cos(a) * math.cos(bend))) * long * part; pts.append(p)
        c.chain(pts, (thick * 1.18, thick * 1.02, thick * .93, thick * .74), .02)
        for q, w in ((pts[1], 1.1), (pts[2], 1.0)): c.ball(q + (0, -.008, 0), thick * w, k=.02)  # knuckles
    t = [np.array(q) for q in ((-.12, .02, .0), (-.225, .06, .12), (-.29, .1, .25), (-.31, .135, .36))]
    c.chain(t, (.066, .054, .047, .035), .035)
    for x, z in ((-.12, .23), (-.043, .26), (.043, .25), (.118, .21)): c.rod((x * .4, -.062, -.05), (x, -.04, z), .012, .018, .025)  # sinews on the back
    return c.mesh(2600, 'venom', lambda v, free: np.clip(1. - .5 * smooth(.25, .85, free) + .12 * smooth(.5, .9, v[:, 2]) + .06 * waves(v * 8, 3), .04, 1))  # light sits in the folds
def palm_left(): return palm().move(np.diag([-1., 1, 1]))

PARTS = {'AtomReactor': reactor, 'AtomVeins': veins, 'AtomCluster': cluster, 'AtomCell': cell, 'AtomPalm': palm, 'AtomPalmL': palm_left}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 3
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({mid[0]:.3f}, {mid[2]:.3f}, {-mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
