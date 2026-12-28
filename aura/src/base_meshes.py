"""The bases of the tycoon, made of modelled pieces instead of blocks: pillars, arcades, towers, gate, machines, altars and more.
python (with bpy, scikit-image) base_meshes.py OUT.glb PICTURES_DIR [name,name]      prints the lines for BaseModels.SHAPES; one palette picture for each element of TONES
Drawn on the small plan of BaseShapes (it grows there), one unit is one stud, everything stands at 0, forward (+y here, -z in the game) is the front."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt
from base_kit import *
from sculpt import palette, publish
pi = math.pi

TONES = {  # what the roles look like for an element, dark to bright
    'demon': {
        'wall': [(20, 15, 26), (34, 27, 42), (50, 41, 60), (68, 57, 79), (88, 75, 98), (112, 97, 121), (142, 126, 150), (184, 168, 190)],
        'dark': [(8, 6, 13), (16, 12, 23), (26, 20, 35), (38, 30, 49), (53, 43, 66), (73, 61, 88), (101, 87, 117), (142, 126, 158)],
        'metal': [(10, 10, 16), (24, 24, 35), (42, 43, 58), (64, 66, 85), (92, 95, 117), (128, 132, 154), (174, 178, 198), (230, 233, 244)],
        'trim': [(44, 18, 14), (84, 36, 20), (132, 64, 30), (178, 98, 44), (214, 138, 64), (240, 180, 96), (253, 216, 146), (255, 244, 210)],
        'glow': [(92, 0, 18), (160, 6, 26), (222, 20, 34), (255, 52, 40), (255, 98, 50), (255, 154, 72), (255, 212, 126), (255, 248, 214)],
        'bone': [(40, 24, 28), (72, 48, 46), (106, 80, 70), (140, 113, 95), (172, 146, 120), (200, 176, 146), (224, 206, 176), (244, 232, 208)],
        'cloth': [(30, 2, 12), (62, 6, 20), (98, 10, 28), (136, 18, 36), (170, 30, 44), (202, 52, 56), (230, 92, 82), (250, 150, 124)],
        'wood': [(20, 10, 14), (38, 20, 22), (58, 32, 30), (80, 46, 40), (104, 64, 52), (132, 86, 68), (166, 116, 92), (206, 160, 130)]},
}


def spikes(points, high, r, row='metal'): return total([lathe([(r, 0), (r * 1.25, high * .16), (r * .55, high * .26), (r * .8, high * .4), (0, high)], 4, row, .5, p) for p in points])
def eye(at, w, h, y=.12, tilt=0.):  # a slit that burns, framed in metal
    a = np.linspace(0, 2 * pi, 12, endpoint=False); o = np.column_stack([np.cos(a) * w, np.sin(a) * h * (1 - .55 * np.abs(np.cos(a)))]); m = filled(o * 1.3, 0, y, 'dark', .4) + filled(o, y * .5, y * 1.5, 'glow', .6) + filled(o * (.16, .95), y, y * 2, 'dark', .1)
    return m.move(turn(0, tilt, 0), at)


def column(h=14.):
    m = slab((2.7, 2.7, .7), row='dark', b=.42) + slab((2.2, 2.2, .7), (0, 0, .7), 'wall', .4) + lathe([(1.05, 1.4), (1.2, 1.65), (.95, 1.95), (.8, 2.2)], 8, 'trim', .5)
    m = m + lathe([(.86, 2.1), (.74, 3), (.7, h - 3.4), (.82, h - 2.9)], 12, 'wall', .44, star=.12) + lathe([(.8, h * .5 - .35), (1, h * .5 - .2), (1, h * .5 + .2), (.8, h * .5 + .35)], 8, 'trim', .48)
    m = m + lathe([(.85, h - 3.1), (1.08, h - 2.95), (1.08, h - 2.65), (.85, h - 2.5)], 8, 'trim', .5) + lathe([(.8, h - 2.6), (1.0, h - 1.9), (1.5, h - .8)], 8, 'dark', .44) + slab((3., 3., .8), (0, 0, h - .8), 'dark', .46)
    return m + total([horn((math.cos(a) * .8, math.sin(a) * .8, h - 2.9), (math.cos(a) * 2., math.sin(a) * 2., h - 3), (math.cos(a) * 1.9, math.sin(a) * 1.9, h - 1.0), .3, n=6, sides=5) for a in (.785, 2.356, 3.927, 5.498)])


def arcade(w=14., h=14.):
    """The side of a storey between two pillars: a parapet with niches, over it a pointed arch with tracery and coloured glass."""
    m = slab((w, 1.1, .7), row='dark', b=.42) + slab((w, .8, 2.2), (0, 0, .7), 'wall', .4) + slab((w, 1.3, .45), (0, 0, 2.9), 'dark', .5, .14)
    for i in range(4):
        x = (i - 1.5) * w / 4
        for s in (-1, 1): m = m + rib(arch(1.2, .95, 2.75, 4) + (x, s * .42, 0), .22, .16, 'trim', .42)
        m = m + slab((.5, 1.25, 2.9), (x + w / 8, 0, 0), 'wall', .5) if i < 3 else m
    inner = arch(w / 2 - 1.2, 6.2, h - 1.6, 9)[:, [0, 2]]; t = np.linspace(0, 1, len(inner)); outer = np.column_stack([-w / 2 + w * t, np.full(len(t), h - 1)]); outer[0] = (-w / 2, 6.2); outer[-1] = (w / 2, 6.2); outer[1] = (-w / 2, h - 1); outer[-2] = (w / 2, h - 1)
    m = m + _frame(outer, inner, -.4, .4) + rib(np.column_stack([inner[:, 0], 0 * t, inner[:, 1]]), .5, 1.25, 'dark', .5) + slab((w, 1.3, 1.), (0, 0, h - 1), 'dark', .44)
    for s in (-1, 1):
        a = np.linspace(0, 2 * pi, 13)[:-1]; c = np.column_stack([np.cos(a), np.sin(a)]) * 1.05 + (s * (w / 2 - 1.7), h - 2.7)
        m = m + rib(np.column_stack([c[:, 0], 0 * a, c[:, 1]]), .3, 1.1, 'trim', .5, True) + filled((c - c.mean(0)) * .9 + c.mean(0), -.46, .46, 'glow', .3)
    drop = h - 1.8; return m + rib([(0, 0, drop), (0, 0, drop - 1.1)], .16, .16, 'metal', .5) + lathe([(.1, drop - 2.9), (.45, drop - 2.6), (.5, drop - 1.6), (.12, drop - 1.1)], 6, 'glow', .55) + lathe([(.62, drop - 1.62), (.12, drop - .8)], 6, 'metal', .5)


def _frame(outer, inner, y0, y1, row='wall', b=.42):  # the stone between two open lines
    V, F, T = [], [], []; n = len(outer); z = np.concatenate([outer[:, 1], inner[:, 1]]); lo, hi = z.min(), z.max()
    for y, s in ((y1, 1), (y0, -1)):
        i = len(V); V += [(x, y, q) for x, q in outer] + [(x, y, q) for x, q in inner]; T += list(b - .08 + .16 * (z - lo) / (hi - lo))
        for j in range(n - 1): F += [t[::s] for t in ((i + j, i + j + 1, i + n + j + 1), (i + j, i + n + j + 1, i + n + j))]
    m = Mesh(V, F, np.array(T), row).split(.03); return m


def wall(w=10., h=5.2):
    m = slab((w, 1.7, .9), row='dark', b=.42) + slab((w, 1.1, h - 1.5), (0, 0, .9), 'wall', .4) + slab((w, 1.9, .6), (0, 0, h - .6), 'dark', .5, .16)
    for i in (-1, 1):  # two niches with an iron grille
        for s in (-1, 1):
            c = arch(1.55, 1.2, 4.2, 5) + (i * w / 4, s * .56, 0); m = m + rib(c, .34, .3, 'trim', .42)
            for k in (-.8, 0, .8): m = m + rib([(i * w / 4 + k, s * .58, 1.1), (i * w / 4 + k, s * .58, 3.9 - abs(k) * 1.1)], .16, .14, 'metal', .4)
    for x in (-w / 2, 0, w / 2): m = m + slab((1.1, 2.1, h + .5), (x * .945, 0, 0), 'wall', .5, .18, taper=.86) + spikes([(x * .945, 0, h + .45)], 1.9, .36)
    return m + spikes([((i - 1.5) * w / 4 + (0.0), 0, h - .05) for i in range(4)], 1.2, .2)


def rail(w=9.):
    m = slab((w, .6, .35), row='dark', b=.45, bevel=.1) + slab((w, .55, .35), (0, 0, 2.75), 'metal', .5, .1)
    for i in range(5):
        x = (i - 2) * w / 5.6; m = m + lathe([(.12, .3), (.27, 1.6), (.12, 2.8)], 4, 'metal', .42, (x, 0, 0)) + lathe([(.16, 3.05), (.24, 3.25), (0, 3.9)], 4, 'trim', .5, (x, 0, 0))
    for s in (-1, 1): m = m + slab((.45, .85, 3.3), (s * (w / 2 - .22), 0, 0), 'dark', .48, .12) + spikes([(s * (w / 2 - .22), 0, 3.25)], 1.1, .2, 'trim')
    return m


def eave(w=9.4):  # the front edge of a storey; its top at 0
    m = slab((w, 2., .5), (0, 0, -.55), 'dark', .5, .14) + slab((w, 1.4, .8), (0, -.2, -1.3), 'wall', .42) + rib([(-w / 2, .62, -.95), (w / 2, .62, -.95)], .28, .28, 'trim', .5, up=(0, 1, 0))
    for i in range(5): x = (i - 2) * w / 5; m = m + slab((.8, 1.3, .7), (x, 0, -1.75), 'dark', .45, .12) + fang((x, .1, -1.7), 1.7 + .7 * (i % 2 == 0), .34)
    return m


def tower_body(h=15.):
    m = slab((5.6, 5.6, h), row='wall', b=.36, bevel=.5) + slab((6.9, 6.9, .9), row='dark', b=.42) + slab((6.4, 6.4, .7), (0, 0, h - .7), 'dark', .48, .2) + slab((6.1, 6.1, .35), (0, 0, h - 1.15), 'trim', .45)
    for q in range(4):
        R = turn(0, 0, 90 * q); c = arch(.95, 4.2, 10.6, 7)
        s = slab((1.7, 1.7, h - 2.4), (2.75, 2.75, .9), 'dark', .4, .3, turn(0, 0, 0), .84) + slab((1.95, 1.95, .5), (2.75, 2.75, 6.4), 'trim', .42)
        s = s + rib(c + (0, 2.85, 0), .5, .5, 'dark', .52) + filled(c[:, [0, 2]], 2.7, 2.86, 'glow', .42) + rib([(0, 2.95, 4.2), (0, 2.95, 10.4)], .2, .16, 'metal', .4) + slab((2.7, .8, .4), (0, 3, 3.9), 'dark', .52)
        for z in (5.8, 7.4, 9): s = s + rib([(-.9, 2.95, z), (.9, 2.95, z)], .18, .14, 'metal', .4)
        for k, z in enumerate((2, 3.1, 11.8, 12.7)): s = s + slab((1.5, .3, .75), ((k % 2 - .5) * 1.7, 2.82, z), 'wall', .5, .12, seed=k + q)
        m = m + s.move(R)
    return m


def tower_top():
    m = lathe([(3.9, 0), (5, 1.3), (5.2, 1.4), (5.2, 2), (4.9, 2)], 4, 'dark', .44) + slab((5.6, 5.6, 4), (0, 0, 2), 'wall', .4, .4) + slab((6.7, 6.7, .5), (0, 0, 5.8), 'trim', .46, .14)
    spire = lathe([(5.1, 6.2), (4.0, 7.2), (2.9, 9.6), (1.9, 12.6), (.9, 16), (0, 19.5)], 4, 'cloth', .36, start=.5); m = m + spire + lathe([(.3, 18), (.75, 18.7), (.3, 19.4), (.16, 20.3), (0, 23)], 6, 'trim', .55)
    for q in range(4):
        R = turn(0, 0, 90 * q); s = eye((0, 2.8, 4), 1.35, .95, .3)
        for i in range(4): s = s + slab((1.1, .9, 1.1), ((i - 1.5) * 1.8, 3.25, 1.9), 'dark', .5, .16) + fang(((i - 1.5) * 1.8, 3.1, .9), 1.7, .32)
        s = s + horn((2.6, 2.6, 2.2), (6.4, 6.4, 4.6), (4.7, 4.7, 12.4), .85, n=11) + rib([(3.6, 3.6, 6.2), (2.83, 2.83, 7.2), (2.05, 2.05, 9.6), (1.34, 1.34, 12.6), (.64, .64, 16), (.1, .1, 19)], .34, .34, 'metal', .5, up=(1, -1, 0)); m = m + s.move(R)
    return m


def skull(count=3300, fine=1.):
    """The head over the gate: brow, cheeks, burning eyes. 1 unit is 1 stud, its upper teeth hang at 0."""
    c = Clay((-7.4, -3.6, -1.6), (7.4, 5.4, 9.6), .2)
    c.ball((0, -.2, 5.4), (5.6, 3.2, 4), k=.1).ball((0, 1.2, 2.2), (4.2, 2.9, 2.1), k=1.2).box((0, 1.9, 1.), (3.7, 1.9, .9), .6, k=.9)
    for s in (-1, 1):
        c.ball((s * 4.6, .9, 2.7), (1.7, 2, 1.2), k=.7); c.rod((s * 5.6, 1.6, 6.6), (s * .7, 3.5, 4.9), .95, .75, k=.45); c.rod((s * 6, .4, 3), (s * 5.4, .2, -.6), 1., .55, k=.6); c.rod((s * 2.2, 2.6, 2.4), (s * 1.5, 3.4, .6), .8, .5, k=.6)
        c.ball((s * 2.55, 3.3, 4.05), (1.5, 1.5, .82), turn(0, s * 20, 0), k=.25, cut=True); c.ball((s * .55, 4.2, 2.5), (.36, 1.2, .8), turn(0, s * -14, 0), k=.15, cut=True); c.ball((s * 4.4, 3, 1.5), (.9, 1., .6), k=.3, cut=True)
    c.rod((0, 3.2, 7.6), (0, 4.1, 4.4), .5, .5, k=.6); c.box((0, 1, -1.9), (9, 7, 1.7), .1, k=.3, cut=True)
    m = c.mesh(count, 'bone', lambda v, h: np.clip(.02 + .62 * h + .22 * smooth(0, 8, v[:, 2]) + .1 * smooth(0, 4, v[:, 1]), .04, .95))
    for s in (-1, 1):
        m = m + sphere(6, 10, 1., .7, 'glow').move(None, (s * 2.5, 2.35, 4.05), (1.35, .8, .72)) + sphere(4, 8, 1., .97, 'glow').move(None, (s * 2.4, 3., 4.05), (.42, .35, .42))
        m = m + horn((s * 4.4, -.2, 7.2), (s * 13.5, .4, 7.4), (s * 11, 2.2, 17.4), 1.7, n=17, sides=9) + horn((s * 2.4, .2, 8.8), (s * 5.4, .2, 12), (s * 3, 1.8, 14.6), .8, n=11) + lathe([(1.9, -.4), (2.1, 0), (1.8, .5)], 9, 'trim', .5).move(turn(0, s * 74, 0), (s * 5.2, -.2, 7.25))
        for i in range(4): m = m + fang((s * (.62 + i * 1.12), 3.5 - i * .42, .5), (1.9, 1.5, 2.9, 1.5)[i], .5)
    return m


def gate():  # pylons and the head over the way: 7 studs to both sides and 9 upwards stay free
    m = skull().move(None, (0, 0, 11.4))
    for s in (-1, 1):
        x = s * 10.2; m = m + slab((5.6, 5.6, 1.3), (x, 0, 0), 'dark', .42, .25) + slab((4.6, 4.6, 10.2), (x, 0, 1.2), 'wall', .38, .3, taper=.92) + slab((5.6, 5.4, 1.1), (x, 0, 11.3), 'dark', .48, .25) + slab((4.9, 4.9, .4), (x, 0, 10.8), 'trim', .45)
        for z in (3.2, 7.4): m = m + slab((5.1, 5.1, .5), (x, 0, z), 'metal', .42, .15)
        m = m + slab((3.4, 3, 1.6), (s * 7.3, -.6, 11.9), 'dark', .45, .3)
        for y in (-1, 1):
            c = arch(1.05, 4.2, 7.2, 5); m = m + rib(c + (x, y * 2.25, 0), .36, .5, 'trim', .45) + filled(c[:, [0, 2]] + (x, 0), y * 2.2 - .1, y * 2.2 + .1, 'glow', .4)
            m = m + horn((x + s * 1.6, y * 1.6, 12), (x + s * 4.4, y * 2.2, 13), (x + s * 3.4, y * 2, 17.6), .7, n=9) + horn((x + s * 2.2, y * 2.2, .6), (x + s * 3.6, y * 4.4, 1.2), (x + s * 2.8, y * 3.6, 4.6), .6, n=8)
    return m


def crystal(): return gem([(-2.6, 0, 0, 6), (-1.2, .85, 0, 6), (.7, 1.0, .5, 6), (1.5, .72, 0, 6), (2.7, 0, 0, 6)], 4, lift=.06) + total([gem([(-.9, 0, 0, 5), (0, .42, 0, 5), (1.5, 0, 0, 5)], 6 + i, lift=.0).move(turn(0, 0, i * 72) @ turn(0, 42, 0), (math.cos(i * 1.2566) * .7, math.sin(i * 1.2566) * .7, -.8 + .3 * (i % 2))) for i in range(5)])


def machine(tier):
    """A furnace that presses power out of a crystal: riveted base, boilers with pipes, claws round the glass, a mouth that pours on the belt."""
    m = lathe([(4.6, 0), (4.6, .7), (4.2, 1.0)], 8, 'dark', .42) + lathe([(3.9, 1.), (3.9, 1.15)], 8, 'glow', .5) + lathe([(3.6, 1.), (3.6, 1.9), (3.1, 2.3), (2.1, 2.3)], 8, 'metal', .42) + lathe([(2.2, 2.3), (2.4, 2.6), (2.0, 3), (1.7, 3)], 12, 'trim', .5)
    for i in range(8): a = (i + .5) * pi / 4; m = m + slab((.7, .7, 1.25), (math.cos(a) * 4.35, math.sin(a) * 4.35, 0), 'metal', .45, .14, turn(0, 0, math.degrees(a))) + lathe([(.2, 0), (.2, .16), (0, .24)], 5, 'trim', .6, (math.cos(a) * 4.35, math.sin(a) * 4.35, 1.2))
    top = 8.2 if tier < 3 else 9.2
    for a in (.7, 2.44, 3.84, 5.58):  # claws
        d = np.array((math.cos(a), math.sin(a), 0)); m = m + rib(np.vstack([curve(d * 3.1 + (0, 0, 1.6), d * 4.1 + (0, 0, 5.4), d * 1.9 + (0, 0, top - .6), 8)]), np.linspace(1., .5, 8), np.linspace(.8, .45, 8), 'dark', .46, up=np.cross(d, (0, 0, 1)))
        m = m + horn(d * 1.9 + (0, 0, top - .7), d * 2.9 + (0, 0, top + .4), d * 1.5 + (0, 0, top + 1.8), .36, n=7, sides=5) + lathe([(.42, -.2), (.5, 0), (.42, .2)], 6, 'trim', .52).move(None, d * 3.62 + (0, 0, 4.2))
    m = m + lathe([(1.5, top - .75), (2.35, top - .6), (2.35, top - .1), (1.5, top + .1)], 8, 'metal', .46) + lathe([(1.5, top), (.9, top + .7), (.45, top + 1), (.45, top + 1.7), (.7, top + 1.8), (.7, top + 2.1), (.4, top + 2.1)], 8, 'trim', .5) + lathe([(.38, top + 1.9), (.38, top + 2.14)], 8, 'glow', .8)
    for s in (-1, 1):  # boilers
        if tier == 1 and s < 0: continue
        x, y, h = s * 3.1, -1.9, 5.4 + tier * .7; m = m + lathe([(1.05, 1.6), (1.15, 1.9), (1.15, h - .8), (.8, h - .2), (.3, h)], 10, 'metal', .44, (x, y, 0)) + lathe([(1.22, 2.6), (1.28, 2.75), (1.22, 2.95)], 10, 'trim', .5, (x, y, 0)) + lathe([(1.22, h - 1.4), (1.28, h - 1.25), (1.22, h - 1.05)], 10, 'trim', .5, (x, y, 0))
        m = m + rib(curve((x, y, h - .2), (x, y, h + 1.7), (s * 1.2, -.6, top - .3), 8), .5, .5, 'trim', .42, up=(.3, 1, 0)) + eye((x + s * .2, y - 1.1, 4.1), .5, .42, -.12) + lathe([(.42, h - .2), (.42, h + 1.6), (.62, h + 1.7), (.62, h + 2.1), (.35, h + 2.1)], 8, 'dark', .46, (x + s * .5, y - .5, 0))
    m = m + gear(1.25, .4, 9, 'trim').move(turn(0, 0, 90), (3.95, .55, 3.0)) + gear(.8, .4, 7, 'metal').move(turn(0, 14, 90), (3.95, 2.0, 3.9))
    # the mouth: a snarling face, the power runs out over its tongue
    m = m + slab((3.2, 1.6, 2.7), (0, 3.4, .9), 'dark', .44, .35) + filled(np.array([(-1.05, 1.4), (1.05, 1.4), (1.2, 2.1), (.7, 2.6), (-.7, 2.6), (-1.2, 2.1)]), 4.1, 4.3, 'glow', .62) + slab((1.7, 2.9, .3), (0, 5.4, 1.05), 'metal', .46, .1, turn(-13)) + slab((1.2, 2.8, .1), (0, 5.4, 1.34), 'glow', .55, .04, turn(-13))
    for s in (-1, 1): m = m + eye((s * .85, 4.2, 3.05), .5, .32, .14, s * 22) + horn((s * 1.3, 3.5, 3.4), (s * 2.6, 3.9, 3.8), (s * 2.2, 4.4, 5.3), .34, n=7, sides=5) + total([fang((s * (.25 + k * .5), 4.34, 2.62), .75 - k * .15, .2) for k in range(2)]) + rib([(s * .95, 4.2, 1.5), (s * .95, 6.7, .95)], .24, .5, 'dark', .5, up=(0, 0, 1))
    if tier > 1:
        for s in (-1, 1): m = m + horn((s * 2, .4, top + .1), (s * 5.2, .8, top + .6), (s * 4, 1.4, top + 4.6), .62, n=12)
    if tier > 2: m = m + total([spikes([(math.cos(a) * 4.3, math.sin(a) * 4.3, 1.4)], 2.4, .3, 'trim') for a in np.arange(8) * pi / 4 if abs(a - pi / 2) > .3])
    return m


def rotor():  # turns round the crystal
    a = np.linspace(0, 2 * pi, 21)[:-1]; m = rib(np.column_stack([np.cos(a) * 1.75, np.sin(a) * 1.75, 0 * a]), .22, .5, 'trim', .52, True, up=(0, 0, 1))
    return m + total([slab((.24, 1., .8), (0, 0, -.4), 'metal', .5, .08, turn(0, 24, 0)).move(turn(0, 0, i * 60), (math.cos(i * pi / 3 + pi / 2) * 1.75, math.sin(i * pi / 3 + pi / 2) * 1.75, 0)) for i in range(6)])


def altar():
    m = lathe([(6, 0), (6, .45), (5.6, .6)], 8, 'dark', .42) + lathe([(5.2, .6), (5.2, .72)], 8, 'glow', .45) + lathe([(5, .6), (5, .95), (4.7, 1.05)], 8, 'wall', .46) + lathe([(2.1, 1.), (1.7, 1.5), (.8, 2.), (.75, 2.6), (1.9, 3.1), (2.1, 3.5), (1.7, 3.5)], 8, 'dark', .46) + lathe([(1.65, 3.3), (1.65, 3.44)], 8, 'glow', .72) + lathe([(.9, 2.15), (1.05, 2.3), (.9, 2.45)], 8, 'trim', .55)
    for i in range(4):
        a = i * pi / 2 + pi / 4; d = np.array((math.cos(a), math.sin(a), 0)); m = m + slab((1.7, 1.7, 1.5), d * 4.6 + (0, 0, .5), 'dark', .46, .2, turn(0, 0, 45)) + lathe([(.75, 0), (.85, .2), (.75, .4)], 6, 'trim', .5, d * 4.6 + (0, 0, 2)) + horn(d * 4.6 + (0, 0, 1.8), d * 7 + (0, 0, 5.6), d * 2.9 + (0, 0, 9.4), .72, n=13)
        m = m + rib([d * 1.9 + (0, 0, 1.06), d * 3.9 + (0, 0, 1.06)], .24, .1, 'glow', .55, up=(0, 0, 1))
    return m


def lantern():
    m = slab((2.4, 2.4, .5), row='dark', b=.42) + slab((1.7, 1.7, .6), (0, 0, .5), 'wall', .45, .2, taper=.8) + lathe([(.42, 1.1), (.34, 1.6), (.3, 4.2), (.5, 4.5), (.5, 4.7), (.3, 4.9)], 6, 'metal', .45) + lathe([(.95, 4.9), (1.1, 5.1), (.95, 5.3)], 6, 'trim', .5) + lathe([(1.0, 7.4), (1.35, 7.5), (.9, 8.1), (.3, 8.9), (.14, 9.3), (0, 10.2)], 6, 'dark', .5)
    for i in range(6): a = i * pi / 3 + pi / 6; d = np.array((math.cos(a), math.sin(a), 0)); m = m + rib(curve(d * .85 + (0, 0, 5.2), d * 1.35 + (0, 0, 6.3), d * 1.0 + (0, 0, 7.5), 5), .16, .16, 'metal', .5, up=np.cross(d, (0, 0, 1)))
    for s in (-1, 1): m = m + horn((s * .9, 0, 7.7), (s * 2.3, 0, 7.6), (s * 1.9, 0, 9.6), .28, n=7, sides=5)
    return m


def hand():  # out of a cracked bowl of rock, it holds the fire
    c = Clay((-3.4, -3.4, -.4), (3.4, 3.4, 9.2), .16); c.rod((0, -.3, -.6), (0, -.2, 2.6), 1.25, .95, k=.1); c.ball((0, -.1, 3.7), (1.7, 1.25, 1.35), k=.7)
    for i, a in enumerate((.35, 1.15, 1.95, 2.75, 4.7)):
        d = np.array((math.cos(a), math.sin(a), 0)); r = .46 if i < 4 else .56; c.chain([d * 1.1 + (0, -.1, 4.), d * 2.5 + (0, -.1, 5.2), d * 2.5 + (0, -.1, 6.8 - .5 * (i == 4)), d * 1.75 + (0, -.1, 8. - .8 * (i == 4))], (r * 1.15, r, r * .86, r * .55), k=.3); c.ball(d * 2.55 + (0, -.1, 5.2), .56, k=.25); c.ball(d * 2.5 + (0, -.1, 6.8 - .5 * (i == 4)), .47, k=.2)
    m = c.mesh(2100, 'wall', lambda v, h: np.clip(.04 + .5 * h + .2 * smooth(1, 8, v[:, 2]), .04, .9))
    for i, a in enumerate((.35, 1.15, 1.95, 2.75, 4.7)): d = np.array((math.cos(a), math.sin(a), 0)); z = 7.9 - .8 * (i == 4); m = m + horn(d * 1.85 + (0, -.1, z - .3), d * 1.7 + (0, -.1, z + .7), d * .9 + (0, -.1, z + 1.3), .32, n=6, sides=5, tone=(.1, .5), row='dark')
    m = m + lathe([(1.32, 2.0), (1.5, 2.2), (1.5, 2.7), (1.3, 2.9)], 8, 'trim', .48, (0, -.25, 0)) + lathe([(3.4, 0), (3.3, .1)], 9, 'glow', .4)
    for i in range(9): a = i * pi * 2 / 9; m = m + slab((2.2, 1.6, 1. + .7 * (i % 3)), (math.cos(a) * 3.1, math.sin(a) * 3.1, -.1), 'dark', .42, .3, turn(8, 0, math.degrees(a) + 90 + 12 * (i % 2)), .7, seed=i)
    return m


def tree():
    r = np.random.default_rng(5); m = None
    def limb(p, d, R, L, depth):
        nonlocal m; side = np.cross(d, r.normal(size=3)); side /= np.linalg.norm(side); q = p + d * L; b = p + d * L * .5 + side * L * .24; pts = curve(p, b, q, 4 if depth else 7); k = np.linspace(0, 1, len(pts))
        piece = sweep(pts, R * (1 - .5 * k) if depth < 3 else R * (1 - k), (7, 5, 4, 3)[depth], .5 - .22 * (1 - k) + .05 * depth, 'dark', star=.16, flat=True); m = piece if m is None else m + piece
        if depth == 3: tips.append(q); return
        for i in range(3 if depth == 0 else 2):
            a = i * 2.1 + r.uniform(0, 1.2); w = np.cross(d, (0, 0, 1.)) if abs(d[2]) < .95 else np.array((1., 0, 0)); w /= np.linalg.norm(w); u = np.cross(d, w); n = d * .72 + (w * math.cos(a) + u * math.sin(a)) * .72 + (0, 0, .24); limb(q - d * L * .06, n / np.linalg.norm(n), R * .52, L * (.62 if depth else .7), depth + 1)
    tips = []; limb(np.array((0., 0, -.3)), np.array((.08, 0, .99)), 1.05, 6., 0)
    for i in range(6): a = i * 1.047; d = np.array((math.cos(a), math.sin(a), 0)); m = m + sweep(curve(d * .6 + (0, 0, 1.6), d * 1.5 + (0, 0, .5), d * 3.4 + (0, 0, -.2), 5), (.46, .38, .28, .18, 0), 5, (.4, .36, .3, .26, .2), 'dark', flat=True)
    for t in tips: m = m + total([sweep([(0, 0, -.42), (0, 0, 0), (0, 0, .55)], (0, .2, 0), 4, (.45, .7, .95), 'glow', flat=True).move(turn(r.uniform(-70, 70), r.uniform(-70, 70), 0), t + r.normal(0, .5, 3), r.uniform(.8, 1.5)) for _ in range(2)])
    return m + lathe([(3.9, 0), (4, .3), (3.6, .7), (3.4, .7)], 9, 'wall', .44) + lathe([(3.35, .5), (3.35, .56)], 9, 'dark', .3)


def bones():  # an arch of ribs over the road, 9 studs to both sides stay free
    m = None
    for s in (-1, 1):
        p = curve((s * 9.8, 0, -.4), (s * 11.6, 0, 13.6), (s * .5, 0, 15.6), 13); piece = rib(p, np.linspace(1.9, 1., 13), np.linspace(1.7, .9, 13), 'bone', .48, bevel=.45); m = piece if m is None else m + piece
        for i in range(2, 12, 2): d = p[i] - (0, 0, 7); d /= np.linalg.norm(d); m = m + horn(p[i], p[i] + d * 1.2, p[i] + d * 1.9 + (0, 0, 1.1), .45, n=6, sides=5) + lathe([(.62, -.35), (1.35, -.2), (1.35, .2), (.62, .35)], 8, 'trim' if i % 4 else 'metal', .46).move(_to(p[i + 1] - p[i - 1]), p[i], 1.15 - .05 * i)
        m = m + slab((3.6, 3.6, 1), (s * 9.8, 0, 0), 'dark', .42, .25) + total([slab((1.6, 1.3, 1.4), (s * 9.8 + math.cos(a) * 1.9, math.sin(a) * 1.9, 0), 'wall', .42, .25, turn(0, 0, math.degrees(a)), .7) for a in (0.3, 1.6, 2.9, 4.5)])
    head = skull(1100); return m + head.move(None, (0, -.3, 13.4), .42)


def _to(d):  # turns the upright into the direction d
    d = np.asarray(d, float) / np.linalg.norm(d); x = np.cross((0, 1, 0), d); x /= np.linalg.norm(x); return np.column_stack([x, np.cross(d, x), d])


def guard():
    """A stone knight with horns who leans on his sword."""
    c = Clay((-4.4, -2.6, -.2), (4.4, 3.2, 13.2), .19)
    for s in (-1, 1): c.chain([(s * 1.3, .3, .3), (s * 1.35, .2, 2.8), (s * .95, 0, 5.2)], (.72, .72, .85), k=.3); c.ball((s * 1.35, .8, .35), (.75, 1.15, .5), k=.3); c.chain([(s * 2.6, 0, 9.3), (s * 3.2, .5, 7.4), (s * .5, 1.9, 6.9)], (.72, .6, .5), k=.3); c.ball((s * 2.75, 0, 9.7), (1.25, 1.2, .95), turn(0, s * 24, 0), k=.12)
    c.ball((0, 0, 5.4), (1.5, 1., 1.0), k=.4); c.ball((0, .1, 8.4), (2.1, 1.3, 1.9), k=.6); c.ball((0, .3, 10.9), (1.0, 1.15, 1.25), k=.25); c.box((0, 1.15, 10.7), (.8, .3, .16), .05, k=.1, cut=True)
    m = c.mesh(2600, 'wall', lambda v, h: np.clip(.04 + .52 * h + .16 * smooth(0, 11, v[:, 2]), .04, .92))
    for s in (-1, 1): m = m + horn((s * .75, .1, 11.5), (s * 2.6, .1, 11.7), (s * 2.1, .5, 14.4), .42, n=10) + spikes([(s * 2.9, 0, 10.4)], 1.5, .3) + eye((s * .42, 1.28, 10.7), .3, .16, .1)
    cape = [[(x * (1.9 + .9 * t) + .12 * math.sin(x * 9), -.95 - 1.0 * t - .25 * math.cos(x * 9.4) * t, 9.9 - 9.5 * t + (.8 * (i % 2) if t == 1 else 0)) for i, x in enumerate(np.linspace(-1, 1, 11))] for t in np.linspace(0, 1, 6)]; V = np.array(cape).reshape(-1, 3); F = []
    for i in range(5):
        for j in range(10): a = i * 11 + j; F += [(a, a + 1, a + 12), (a, a + 12, a + 11)]
    tone = np.clip(.42 + .16 * np.cos(np.tile(np.linspace(-1, 1, 11) * 9.4, 6)), 0, 1); m = m + Mesh(V, F, tone, 'cloth') + Mesh(V + (0, .06, 0), [f[::-1] for f in F], tone * .6, 'cloth')
    sword = filled(np.array([(-.42, 6.2), (.42, 6.2), (.42, 1.2), (0, .2), (-.42, 1.2)]), 2.1, 2.36, 'metal', .55) + rib([(0, 2.42, 5.8), (0, 2.42, 1.4)], .18, .1, 'glow', .6) + slab((2.6, .5, .45), (0, 2.23, 6.1), 'trim', .5, .12) + lathe([(.2, 6.4), (.2, 7.9), (.36, 8), (0, 8.5)], 6, 'dark', .5, (0, 2.23, 0))
    return m + sword + slab((7, 6.4, .9), (0, .3, -2.4), 'dark', .42, .25) + slab((5.9, 5.4, .3), (0, .3, -1.6), 'trim', .42) + slab((5.6, 5.2, 1.4), (0, .3, -1.4), 'wall', .42, .3)


def throne():
    m = slab((10, 7.5, .5), row='dark', b=.42) + slab((8.4, 6.2, .5), (0, -.3, .5), 'wall', .44) + slab((6.8, 5, .5), (0, -.6, 1), 'dark', .46) + slab((4.4, 3.4, 1.4), (0, -.8, 1.5), 'wall', .44, .25) + slab((3.5, 2.8, .4), (0, -.6, 2.8), 'cloth', .5, .18)
    b = np.array([(-1.7, 2.6), (-2.3, 7), (-1.5, 9.4), (0, 11.2), (1.5, 9.4), (2.3, 7), (1.7, 2.6)]); m = m + filled(b, -2.9, -2.1, 'dark', .44) + filled(b * (.72, .8) + (0, 1.1), -2.1, -1.95, 'cloth', .46) + rib(np.column_stack([b[:, 0], b[:, 0] * 0 - 2.05, b[:, 1]]), .36, .5, 'trim', .5) + eye((0, -1.95, 9.3), .75, .55, .2)
    for s in (-1, 1):
        m = m + slab((.9, 3.2, 1.7), (s * 2.35, -.7, 2.6), 'dark', .48, .2) + skull(700).move(None, (s * 2.35, .75, 4.1), .17) + horn((s * 2, -2.6, 7.6), (s * 6, -2.6, 8), (s * 4.6, -2, 13.4), .6, n=13) + horn((s * 1.2, -2.6, 9.6), (s * 2.8, -2.6, 11), (s * 1.8, -2.2, 13.8), .4, n=9)
        m = m + spikes([(s * 4.3, 3, .5)], 2.2, .35, 'trim')
    return m


def vault():
    """The chest of the base: iron and bronze, a round door with a skull, gold on top."""
    m = slab((5.6, 5.6, .8), row='dark', b=.42, bevel=.2) + slab((4.8, 4.8, 3.9), (0, 0, .8), 'metal', .4, .35) + slab((5.4, 5.4, .6), (0, 0, 4.4), 'trim', .46, .18)
    for sx in (-1, 1):
        for sy in (-1, 1): m = m + slab((1., 1., 4.9), (sx * 2.25, sy * 2.25, 0), 'dark', .46, .22) + spikes([(sx * 2.25, sy * 2.25, 4.9)], 1.4, .34, 'trim')
    a = np.linspace(0, 2 * pi, 17)[:-1]; ring = lambda R, y, w, row, b: rib(np.column_stack([np.cos(a) * R, 0 * a + y, 2.7 + np.sin(a) * R]), w, .5, row, b, True)
    m = m + ring(1.62, 2.5, .5, 'trim', .52) + filled(np.column_stack([np.cos(a) * 1.4, 2.7 + np.sin(a) * 1.4]), 2.3, 2.6, 'dark', .46) + skull(700).move(None, (0, 2.45, 1.75), .19)
    g = np.random.default_rng(3); coin = lathe([(.36, 0), (.36, .13)], 8, 'trim', .72)
    m = m + lathe([(2.2, 5), (1.7, 5.7), (.9, 6.4), (0, 6.8)], 9, 'trim', .52)
    for i in range(46): q = g.uniform(0, 6.28); R = 2.1 * math.sqrt(g.uniform(0, 1)); m = m + coin.move(turn(g.uniform(-40, 40), g.uniform(-40, 40), 0), (math.cos(q) * R, math.sin(q) * R, 5.0 + (1 - (R / 2.2) ** 1.3) * 1.75))
    return m


def chandelier():
    a = np.linspace(0, 2 * pi, 17)[:-1]; m = rib(np.column_stack([np.cos(a) * 2.7, np.sin(a) * 2.7, 0 * a]), .3, .5, 'metal', .48, True, up=(0, 0, 1)) + lathe([(.0, -1.6), (.5, -1), (.7, -.3), (.4, .3), (.16, .8), (.12, 3.8)], 6, 'dark', .5) + lathe([(.62, -.42), (.8, -.25), (.62, -.08)], 6, 'trim', .55)
    for i in range(8): w = i * pi / 4; d = np.array((math.cos(w), math.sin(w), 0)); m = m + (rib([d * .5, d * 2.6], .22, .22, 'metal', .45, up=(0, 0, 1)) if i % 2 else rib([d * 2.6 + (0, 0, .2), (0, 0, 3.4)], .1, .1, 'metal', .5, up=np.cross(d, (0, 0, 1)))) + lathe([(.36, .2), (.45, .45), (.2, .45), (.2, .95)], 6, 'bone', .6, d * 2.7) + lathe([(.12, .95), (.2, 1.25), (0, 1.85)], 5, 'glow', .85, d * 2.7) + horn(d * 2.8, d * 3.7 + (0, 0, -.3), d * 3.4 + (0, 0, -1.4), .2, n=6, sides=4)
    return m


def plinth():  # under the stones of the hall
    return slab((3.2, 3.2, .8), row='dark', b=.42) + slab((2.5, 2.5, .4), (0, 0, .8), 'trim', .42) + slab((2.2, 2.2, 2.9), (0, 0, 1.2), 'wall', .4, .25, taper=.82) + slab((2.7, 2.7, .6), (0, 0, 4.1), 'dark', .5, .18) + total([horn((sx * 1.1, sy * 1.1, 4.5), (sx * 2., sy * 2., 5), (sx * 1.2, sy * 1.2, 6.6), .24, n=6, sides=5) for sx in (-1, 1) for sy in (-1, 1)])


def banner():  # hangs from its bar at 0, torn at the end
    n, k = 9, 8; V, T, F = [], [], []
    for i in range(k):
        for j in range(n): x = (j / (n - 1) - .5) * 4.2; t = i / (k - 1); z = -9.6 * t - (1.5 * (1 - abs(x) / 2.1) + (.7 if j % 2 else 0) if i == k - 1 else 0); V.append((x, .22 * math.sin(x * 2.4 + t * 2) * (t + .2), z)); T.append(.42 + .12 * math.sin(x * 2.4 + t * 2 + .6) - .1 * t)
    for i in range(k - 1):
        for j in range(n - 1): a = i * n + j; F += [(a, a + n, a + n + 1), (a, a + n + 1, a + 1)]
    V = np.array(V); m = Mesh(V, F, np.array(T), 'cloth') + Mesh(V - (0, .05, 0), [f[::-1] for f in F], np.array(T) * .7, 'cloth') + rib([(-2.6, 0, .1), (2.6, 0, .1)], .42, .42, 'metal', .5)
    for s in (-1, 1): m = m + spikes([(0, 0, 0)], 1.3, .3, 'trim').move(turn(0, 90 * s, 0), (s * 2.5, 0, .1)) + rib([(s * 1.75, .3, -.2), (s * 1.75, .38, -8.6)], .2, .1, 'trim', .5)
    return m + (skull(700).move(None, (0, .1, -4.6), .2))


def keep():
    """The castle on the roof, at most 26 x 21 at the ground; BaseModels puts four towers at its corners."""
    m = slab((26, 21, .8), row='dark', b=.4, bevel=.25) + slab((24, 19, .4), (0, 0, .8), 'trim', .4) + slab((17, 13, 9), (0, 0, 1), 'wall', .38, .7) + slab((18.6, 14.6, .9), (0, 0, 9.6), 'dark', .48, .3)
    for q in range(4):
        w, d = ((17, 6.5), (13, 8.5))[q % 2]; s = None
        for i in range(3):
            c = arch(1.25, 3, 8, 6) + ((i - 1) * w / 3.3, d, 0); piece = rib(c, .5, .7, 'dark', .52) + filled(c[:, [0, 2]], d - .1, d + .12, 'glow', .42) + rib([((i - 1) * w / 3.3, d + .15, 3), ((i - 1) * w / 3.3, d + .15, 7.8)], .2, .2, 'metal', .4); s = piece if s is None else s + piece
        for i in range(6): s = s + slab((1.4, 1, 1.4), ((i - 2.5) * w / 6, d + .6, 10.3), 'dark', .5, .2) + fang(((i - 2.5) * w / 6, d + .7, 9.7), 1.8, .36)
        m = m + s.move(turn(0, 0, 90 * q))
    m = m + lathe([(6, 10.4), (5.6, 14), (4.6, 16.6), (4.9, 17.2), (4.9, 18)], 8, 'wall', .4) + lathe([(5.2, 17.2), (5.2, 17.9), (4, 18.4), (2.4, 21.4), (1.2, 25), (0, 28.6)], 8, 'cloth', .38)
    return m + skull().move(None, (0, 4.1, 11.4), .62)


def booster():  # an arch over the belt (it runs along x), two claws hold a spark
    m = None
    for s in (-1, 1): p = slab((1.9, 1.5, .7), (0, s * 2.9, 0), 'dark', .44) + slab((1.3, 1., 3.6), (0, s * 2.9, .6), 'metal', .42, .2) + slab((1.6, 1.3, .4), (0, s * 2.9, 2.6), 'trim', .5) + horn((0, s * 2.9, 4), (0, s * 3.5, 6.4), (0, s * .9, 7.4), .5, n=10) + filled(np.array([(-.3, 1.2), (.3, 1.2), (.3, 2.3), (0, 2.5), (-.3, 2.3)]), s * 2.9 - .56, s * 2.9 + .56, 'glow', .6); m = p if m is None else m + p
    return m + slab((1.4, 6.4, .7), (0, 0, 4.0), 'dark', .46, .2) + slab((1.6, 1.6, .5), (0, 0, 4.6), 'trim', .5)


def ring():  # 10 studs from the middle, made larger or smaller
    a = np.linspace(0, 2 * pi, 49)[:-1]; m = rib(np.column_stack([np.cos(a) * 10, np.sin(a) * 10, 0 * a]), .7, .5, 'metal', .46, True, up=(0, 0, 1)) + rib(np.column_stack([np.cos(a) * 10.2, np.sin(a) * 10.2, 0 * a]), .5, .22, 'glow', .55, True, up=(0, 0, 1))
    for i in range(12): w = i * pi / 6; d = np.array((math.cos(w), math.sin(w), 0)); m = m + slab((.9, 1.1, .9), d * 10 - (0, 0, .45), 'trim', .5, .2, turn(0, 0, math.degrees(w))) + horn(d * 10.3, d * 11.3, d * 11.9 + (-d[1] * 1.1, d[0] * 1.1, 0), .32, n=6, sides=4)
    return m


NAMES = {'Booster': booster, 'Ring': ring, 'Column': column, 'Arcade': arcade, 'Wall': wall, 'Rail': rail, 'Eave': eave, 'TowerBody': tower_body, 'TowerTop': tower_top, 'Gate': gate, 'Crystal': crystal, 'MachineA': lambda: machine(1), 'MachineB': lambda: machine(2), 'MachineC': lambda: machine(3), 'Rotor': rotor,
         'Altar': altar, 'Lantern': lantern, 'Hand': hand, 'Tree': tree, 'Bones': bones, 'Guard': guard, 'Throne': throne, 'Vault': vault, 'Chandelier': chandelier, 'Plinth': plinth, 'Banner': banner, 'Keep': keep}

if __name__ == '__main__':
    import bpy
    OUT, DIR = sys.argv[1:3]; only = sys.argv[3].split(',') if len(sys.argv) > 3 else None; bpy.ops.wm.read_factory_settings(use_empty=True); lines = []
    for kind, tones in TONES.items(): sculpt.ROWS.update(tones); palette(f'{DIR}/base_{kind}.png')
    for name, f in NAMES.items():
        if only and name not in only: continue
        m = f(); publish('Demon' + name, m, f'{DIR}/base_demon.png'); mid, size = (m.v.min(0) + m.v.max(0)) / 2, np.ptp(m.v, axis=0)
        lines.append(f'\tDemon{name} = {{ V({mid[0]:.2f}, {mid[2]:.2f}, {-mid[1]:.2f}), V({size[0]:.2f}, {size[2]:.2f}, {size[1]:.2f}) }},')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True); print('\n'.join(lines))
