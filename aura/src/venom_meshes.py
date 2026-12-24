"""The new poison hero: a viper's head, the tail of a scorpion, the black flowers of the ultimate. python (with bpy) venom_meshes.py OUT.glb PALETTE.png
Up is z, forward is y. Palette rows of sculpt.py: 'viper' (black with a violet sheen), 'toxic' (only eyes, sacs, stamens), 'night' (petals), 'bone'."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy
from scipy.ndimage import gaussian_filter

OUT, PALETTE = sys.argv[1:3]


def plates(v, free, seed=1, size=15.):  # small scales: every cell has a bright rim towards the light and a dark seam
    a, b = v[:, 0] * size + .5 * np.floor(v[:, 1] * size), v[:, 1] * size
    cell = np.hypot((a % 1) - .5, (b % 1) - .5)
    top = smooth(-.12, .2, v[:, 2])
    return np.clip((.16 + .3 * top * smooth(.55, .15, cell) + .1 * waves(v * 5, seed)) * (.35 + .65 * free) + .02, .02, .95)


def fang(at, way, long, wide, bend=(0, 0, 0)):
    at, way, bend = (np.asarray(x, float) for x in (at, way, bend))
    return sweep([at - way * long * .15, at + way * long * .35 + bend * .4, at + way * long * .7 + bend * .8, at + way * long + bend], (wide, wide * .8, wide * .45, 0), 7, (.5, .75, .9, 1), 'bone')


def viper():  # origin: the hinge of the jaws; the snout is at y = .82
    c = Clay((-.55, -.5, -.3), (.55, .95, .5), .016)
    c.chain([(0, -.42, .02), (0, -.2, .05), (0, .1, .09), (0, .42, .08), (0, .7, .05)], (.19, .22, .23, .18, .11), .08)
    for s in (-1, 1):
        c.ball((s * .24, -.03, .02), (.17, .27, .14), k=.09)  # the sacs that make a viper's head a triangle
        c.rod((s * .19, .12, .22), (s * .13, .52, .17), .06, .035, k=.05)  # brows
    c.d = gaussian_filter(c.d, 2)
    c.ball((0, .32, -.17), (.24, .52, .16), k=.03, cut=True)
    for s in (-1, 1):
        c.ball((s * .205, .31, .125), (.05, .085, .05), k=.02, cut=True); c.rod((s * .06, .8, .09), (s * .075, .74, .1), .014, k=.008, cut=True)
        c.ball((s * .13, .58, .1), (.022, .035, .02), k=.015, cut=True)  # the pit that feels warmth
    parts = [c.mesh(3600, 'viper', lambda v, free: plates(v, free))]
    for s in (-1, 1):
        parts.append(sphere(8, 12, 1., .72, 'toxic').move(np.diag([.034, .066, .04]), (s * .186, .31, .125)))
        parts.append(sphere(5, 8, 1., .02, 'viper').move(np.diag([.012, .012, .036]), (s * .214, .325, .125)))
        for i in range(4): parts.append(sweep([(s * (.17 - .012 * i), .02 - .14 * i, .24 - .02 * i), (s * (.2 - .01 * i), -.08 - .14 * i, .33 - .035 * i), (s * (.21 - .01 * i), -.17 - .14 * i, .37 - .045 * i)], (.032 - .004 * i, .018, 0), 6, (.2, .4, .75), 'viper'))
        parts.append(fang((s * .095, .56, -.01), (0, .12, -1), .34, .03, (0, -.09, 0)))
        parts.append(fang((s * .145, .42, -.01), (s * .1, 0, -1), .1, .014)); parts.append(fang((s * .165, .28, -.01), (s * .1, 0, -1), .085, .013)); parts.append(fang((s * .04, .69, .0), (0, 0, -1), .07, .012))
    roof = sphere(7, 12, 1., .3, 'night').move(np.diag([.2, .47, .1]), (0, .3, -.03)); roof.f = roof.f[:, ::-1]; keep = roof.v[roof.f].mean(1)[:, 2] > -.03; roof.f, roof.flat = roof.f[keep], roof.flat[keep]; parts.append(roof)
    return total(parts)

def viper_jaw():
    c = Clay((-.4, -.3, -.3), (.4, .85, .15), .016)
    c.chain([(0, -.16, -.05), (0, .2, -.07), (0, .5, -.06), (0, .68, -.04)], (.15, .17, .13, .075), .06)
    for s in (-1, 1): c.ball((s * .17, -.02, -.05), (.09, .18, .07), k=.06)
    c.box((0, .3, .1), (.4, .8, .12), .01, k=.02, cut=True); c.ball((0, .3, 0), (.13, .4, .06), k=.02, cut=True)
    parts = [c.mesh(1100, 'viper', lambda v, free: np.clip(.34 + .12 * waves(v * 8, 3) + .16 * (np.sin(v[:, 1] * 60) > 0) * (v[:, 2] < -.1), 0, 1) * (.5 + .5 * free))]
    parts.append(sphere(6, 10, 1., .36, 'night').move(np.diag([.11, .34, .035]), (0, .28, -.05)))
    tongue = [(0, .3, 0), (0, .62, .03), (0, .86, .0), (0, .95, -.02)]; parts.append(sweep(tongue, (.022, .02, .016, .01), 5, .55, 'night'))
    for s in (-1, 1): parts.append(sweep([(0, .94, -.02), (s * .05, 1.05, -.01), (s * .1, 1.13, .03)], (.011, .009, 0), 5, .6, 'night'))
    for s in (-1, 1):
        for i, y in enumerate((.6, .45, .3, .15)): parts.append(fang((s * (.055 + .028 * i), y, -.02), (s * .1, -.1, 1), .1 - .012 * i, .013))
    return total(parts)


def armour(v, free, seed): return np.clip(.72 * (.2 + .28 * smooth(-.1, .3, v[:, 2]) + .1 * waves(v * 7, seed) + .3 * smooth(.75, 1., free) * smooth(0, .3, v[:, 2])) * (.35 + .65 * free), .02, .95)

def segment():  # one link of the tail, 1 long, origin: its hinge behind; between the plates a dull violet joint
    c = Clay((-.55, -.2, -.5), (.55, 1.15, .6), .024)
    c.chain([(0, .12, 0), (0, .45, .03), (0, .82, .02)], (.26, .37, .3), .1)
    for s in (-1, 0, 1): c.rod((s * .2, .12, .24 - .05 * abs(s)), (s * .24, .9, .33 - .08 * abs(s)), .05, .075, k=.05)  # keels
    c.ball((0, -.02, 0), (.24, .2, .24), k=.03, cut=True); c.ball((0, 1.06, 0), (.24, .17, .24), k=.03, cut=True)
    parts = [c.mesh(520, 'viper', lambda v, free: armour(v, free, 4))]
    parts.append(sphere(6, 10, .15, .42, 'night').move(by=(0, .98, 0)))
    for s in (-1, 1):
        parts.append(sweep([(s * .22, .74, .24), (s * .29, .92, .42), (s * .3, 1.08, .5)], (.07, .04, 0), 6, (.25, .5, .95), 'viper'))
        parts.append(sweep([(s * .3, .5, -.05), (s * .46, .62, -.1), (s * .52, .76, -.1)], (.06, .035, 0), 6, (.2, .4, .8), 'viper'))
    return total(parts)

def sting():  # the last link: a sac full of poison and a hook as long as a sword that turns down
    c = Clay((-.55, -.25, -.65), (.55, 1.25, .65), .022)
    c.ball((0, .42, .06), (.4, .52, .4), k=.05).ball((0, .02, 0), (.2, .22, .2), k=.1); c.rod((0, .75, .2), (0, 1.0, .2), .22, .15, k=.12)
    for s in (-1, 1): c.ball((s * .36, .42, -.02), (.12, .3, .1), k=.05, cut=True)
    parts = [c.mesh(1300, 'viper', lambda v, free: armour(v, free, 9))]
    for s in (-1, 1): parts.append(sphere(8, 12, 1., .22, 'toxic').move(np.diag([.08, .26, .08]), (s * .265, .42, -.02)))
    hook = [(0, .85, .2), (0, 1.12, .24), (0, 1.42, .2), (0, 1.7, .04), (0, 1.9, -.2), (0, 1.99, -.5)]
    parts.append(sweep(hook, (.17, .14, .11, .08, .045, 0), 9, (.14, .2, .3, .45, .7, 1), 'viper', squash=[(.8, 1.15)] * 6))
    parts.append(sweep([np.add(p, (0, -.01, -.075 + .02 * i)) for i, p in enumerate(hook[1:5])], (.03, .035, .03, .01), 5, .75, 'toxic'))
    for i in range(3): parts.append(sweep([(0, .15 + .22 * i, .36 + .05 * i), (0, .1 + .22 * i, .55 + .04 * i), (0, .02 + .22 * i, .66 + .04 * i)], (.07, .04, 0), 6, (.2, .45, .9), 'viper'))
    return total(parts)


def petal(long=1., wide=.4, bend=.5, curl=.15, high=6, across=2, shade=0., row='night'):
    """Grows from the origin up and leans over to +y; hollow like a boat, both sides are painted: black in the heart, violet towards a pale edge."""
    v, t, f = [], [], []
    for i in range(high + 1):
        k = i / high; a = bend * k + curl * k ** 4; w = wide * .5 * (math.sin(math.pi * min(k * .86 + .1, 1)) ** .8) * (1 - .35 * k ** 6)
        if i == high: w = .004
        y, z = (math.sin(a) * long * k, math.cos(a * .8) * long * k)
        for j in range(across + 1):
            s = j / across * 2 - 1; cup = .32 * wide * (s * s) * math.sin(math.pi * min(k * .9 + .08, 1))
            v.append((s * w, y - cup, z)); t.append(np.clip(.05 + .2 * k + .5 * k ** 2 * abs(s) ** 1.5 + .28 * k ** 4 + shade, .02, .92))
    n = across + 1
    for i in range(high):
        for j in range(across): a, b = i * n + j, (i + 1) * n + j; f += [(a, a + 1, b + 1), (a, b + 1, b)]
    one = Mesh(v, f, t, row); back = Mesh(np.array(v) + (0, .004, 0), [q[::-1] for q in f], np.clip(np.array(t) * .8 + .03, .02, 1), row)
    return one + back

def crown(rings, at, size):  # rings: how many, how long, how wide, how far open, turned by
    parts = []
    for k, (n, long, wide, tilt, off) in enumerate(rings):
        for i in range(n): parts.append(petal(long * size, wide * size, .55, .5 - .1 * k, 4, 2, .03 * k).move(turn(x=-tilt), (0, .04 * size, 0)).move(turn(z=360 * (i + off) / n), at))
    return parts

def stem(top, thick=.016): return sweep([(0, 0, 0), (.03, .02, top * .35), (-.02, .01, top * .7), (0, 0, top)], (thick * 1.3, thick, thick, thick * 1.5), 5, (.05, .15, .25, .35), 'viper')

def bloom():  # an open flower on its stem, 1 high
    at = (0, 0, .66); parts = [stem(.66)] + crown(((6, .5, .3, 52, 0), (6, .42, .26, 30, .5), (4, .3, .2, 8, .2)), at, 1)
    parts.append(sphere(5, 8, .05, .7, 'toxic').move(np.diag([1, 1, 1.4]), (0, 0, .72)))
    for i in range(3): a = i * 2.1; parts.append(petal(.3, .12, .9, .3, 3, 2, -.02).move(turn(x=-38), (0, 0, 0)).move(turn(z=math.degrees(a)), (0, 0, .1 + .11 * i)))
    return total(parts)

def bud():  # the same before it opens
    parts = [stem(.62)]
    for i in range(5): parts.append(petal(.36, .24, .35, -.5, 4, 2, .02).move(turn(x=-13), (0, .045, 0)).move(turn(z=72 * i), (0, 0, .6)))
    return total(parts)


PARTS = {'ViperTop': viper, 'ViperJaw': viper_jaw, 'StingLink': segment, 'StingTip': sting, 'NightPetal': lambda: petal(1., .46, .55, .4, 8, 4), 'NightBloom': bloom, 'NightBud': bud}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 5
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
