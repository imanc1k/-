"""The bases of the other elements. Every base has the pieces of base_meshes.py on the same ground plan, but its own towers, roofs, ornaments, machines, trees and gate: a Look says how they are made.
python (with bpy, scikit-image) base_looks.py OUT.glb PICTURES_DIR [look,look] [piece,piece]      prints the lines for BaseModels.SHAPES
One unit is one stud, everything stands at 0, forward (+y here, -z in the game) is the front."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import sculpt
from base_kit import *
from sculpt import palette, publish, waves
pi = math.pi
up = np.array((0., 0., 1.))
def ring_dirs(n, start=0.): return [np.array((math.cos(a), math.sin(a), 0.)) for a in (np.arange(n) + start) / n * 2 * pi]
def deg(d): return math.degrees(math.atan2(d[1], d[0]))
def ramp(*stops):  # hex colours from dark to bright, spread over the eight steps of a palette row
    c = np.array([[int(s[i:i + 2], 16) for i in (0, 2, 4)] for s in stops], float); k = np.linspace(0, len(c) - 1, 8); return [tuple(int(round(np.interp(q, range(len(c)), c[:, j]))) for j in range(3)) for q in k]
def loop(R, z=0., n=16, at=(0, 0, 0)): a = np.arange(n) / n * 2 * pi; return np.column_stack([np.cos(a) * R, np.sin(a) * R, 0 * a + z]) + np.asarray(at, float)
def upright(R, y=0., z=0., n=16, x=0.): a = np.arange(n) / n * 2 * pi; return np.column_stack([np.cos(a) * R + x, 0 * a + y, np.sin(a) * R + z])
def ball(at, r, row='glow', b=.6, rows=6, n=10): m = sphere(rows, n, 1.); m.uv = Mesh(m.v, m.f, np.clip(b + .2 * m.v[:, 2] + .08 * m.v[:, 1], 0, 1), row).uv; return m.move(None, at, r)
def bolt_line(a, b, wild, n, seed): r = np.random.default_rng(seed); a, b = np.asarray(a, float), np.asarray(b, float); t = np.linspace(0, 1, n)[:, None]; p = a + (b - a) * t; p[1:-1] += r.uniform(-wild, wild, (n - 2, 3)); return p
def star(points, R, r, z=0): a = np.arange(points * 2) / (points * 2) * 2 * pi + pi / 2; q = np.where(np.arange(points * 2) % 2 == 0, R, r); return np.column_stack([np.cos(a) * q, np.sin(a) * q + z])


class Look:
    n, square, round_top = 8, False, False  # corners of the towers
    def arch(self, w, foot, top, n=6): return arch(w, foot, top, n)
    def orn(self, p, d, s): return horn(p, np.asarray(p) + np.asarray(d) * s * .6 + up * s * .25, np.asarray(p) + np.asarray(d) * s * .3 + up * s, s * .09, 'trim', 5, 7)  # an ornament that grows from p outwards (d) and s upwards
    def drop(self, p, s): return fang(p, s, s * .18, 'trim')  # hangs from p
    def fin(self, p, s): return lathe([(s * .12, 0), (s * .2, s * .2), (s * .08, s * .35), (s * .13, s * .55), (0, s)], 5, 'trim', .5, p)  # stands on p
    def roof(self, R): return lathe([(R, 0), (R * .55, 4), (0, 14)], self.n, 'cloth', .4)
    def small(self): return self.emblem()  # the same sign for what stands there dozens of times: few triangles
    plain = False
    def low_roof(self, R, k, fin=0.):  # for small things: flat, without what stands on the tip of a tower
        self.plain = True; m = self.roof(R).move(None, size=(1, 1, k)); self.plain = False; return m + self.fin(up * (m.v[:, 2].max() - .2), fin) if fin else m
    def emblem(self): return gem([(-.5, 0, 0, 6), (0, 1, 0, 6), (.5, 0, 0, 6)]).move(turn(90))  # looks forward, 1 from the middle to the edge
    def jewel(self): return gem([(-2.6, 0, 0, 6), (-.6, 1.05, 0, 6), (1.1, .9, .5, 6), (2.7, 0, 0, 6)], 4)
    def body(self, r, h, row='wall', b=.38):  # a turret: r from the middle to a side
        if self.square: return slab((2 * r, 2 * r, h), row=row, b=b, bevel=.4)
        return lathe([(r * 1.08, 0), (r, .4), (r, h - .4), (r * 1.06, h)], self.n * (2 if self.round_top else 1), row, b, start=.5)
    def band(self, r, z, h, row='trim', b=.46):
        if self.square: return slab((2 * r, 2 * r, h), (0, 0, z), row, b, min(h, .3) * .5)
        return lathe([(r * .97, z), (r * 1.06, z + h * .3), (r * 1.06, z + h * .75), (r * .97, z + h)], self.n * (2 if self.round_top else 1), row, b, start=.5)
    def window(self, w, foot, top, y, pane='glow', b=.45, frame='trim'):  # a lit window that looks forward
        c = self.arch(w, foot, top, 5); return rib(np.column_stack([c[:, 0], c[:, 0] * 0 + y, c[:, 2]]), w * .28 + .08, .4, frame, .5) + filled(c[:, [0, 2]], y - .2, y, pane, b) + slab((w * 2.5, .6, .3), (0, y, foot - .25), frame, .5, .08)
    def tank(self, h): return lathe([(1.05, 0), (1.15, .3), (1.15, h - 1), (.7, h - .3), (0, h)], 10, 'metal', .44)  # the workings beside a machine
    def fire(self): return lathe([(3, 0), (3.2, 1), (2, 2), (1.6, 4), (2.6, 5.2), (2.9, 6), (2.3, 6)], self.n, 'wall', .42)
    def tree(self): return trunk_tree(1)
    def weapon(self): return slab((.8, .3, 6), (0, 2.2, .3), 'metal', .55, .1) + slab((2.6, .5, .45), (0, 2.2, 6.2), 'trim', .5, .1)
    def helm(self): return total([self.orn(np.array((s * .7, .1, 11.6)), np.array((s, 0, 0)), 2.6) for s in (-1, 1)])
    def gate_head(self): return self.emblem().move(None, (0, 0, 17), 6)

    # The pieces -------------------------------------------------------------------------------------------------------------------
    def Column(self, h=14.):
        m = slab((2.8, 2.8, .8), row='dark', b=.42, bevel=.2) + self.body(1.0, 1.1, 'wall', .46).move(None, (0, 0, .8)) + lathe([(.82, 1.8), (.7, 3), (.66, h - 3.2), (.8, h - 2.4)], 12, 'wall', .46, star=.12) + lathe([(.74, h * .5 - .3), (.95, h * .5 - .15), (.95, h * .5 + .15), (.74, h * .5 + .3)], 8, 'trim', .5)
        m = m + lathe([(.8, h - 2.6), (1.0, h - 2.3), (.86, h - 2.1), (1.35, h - .8)], 8, 'trim', .48) + slab((3, 3, .8), (0, 0, h - .8), 'dark', .48, .2)
        return m + total([self.orn(d * .75 + up * (h - 3.1), d, 1.9) for d in ring_dirs(4, .5)])
    def Arcade(self, w=14., h=14.):
        m = slab((w, 1.1, .7), row='dark', b=.42) + slab((w, .8, 2.2), (0, 0, .7), 'wall', .42) + slab((w, 1.3, .45), (0, 0, 2.9), 'trim', .46, .14)
        for i in range(3):
            for s in (-1, 1): m = m + self.small().move(turn(0, 0, 0 if s > 0 else 180), ((i - 1) * w / 3, s * .42, 1.8), .72) if i == 1 else m + slab((w / 3 - 1.4, .3, 1.3), ((i - 1) * w / 3, s * .4, 1.15), 'dark', .5, .1)
        c = self.arch(w / 2 - 1.1, 6.4, h - 1.5, 9); inner = c[:, [0, 2]]; k = len(inner); t = np.linspace(0, 1, k); outer = np.column_stack([np.clip(-w / 2 + w * (t * 1.24 - .12), -w / 2, w / 2), np.full(k, h - 1.)]); outer[0, 1] = outer[-1, 1] = 6.4
        V = []; F = []; n = k
        for y in (.4, -.4):
            i = len(V); V += [(x, y, z) for x, z in outer] + [(x, y, z) for x, z in inner]
            for j in range(n - 1): F += [q[::1 if y > 0 else -1] for q in ((i + j, i + j + 1, i + n + j + 1), (i + j, i + n + j + 1, i + n + j))]
        V = np.array(V); web = Mesh(V, F, .36 + .16 * (V[:, 2] - 6) / 8, 'wall').split(.02); a, b, c_ = web.v[web.f].transpose(1, 0, 2); bad = np.cross(b - a, c_ - a)[:, 1] * a[:, 1] < 0; web.f[bad] = web.f[bad][:, ::-1]; m = m + web
        m = m + rib(np.column_stack([inner[:, 0], 0 * t, inner[:, 1]]), .5, 1.2, 'trim', .5) + slab((w, 1.3, 1.), (0, 0, h - 1), 'dark', .46)
        return m + total([self.small().move(turn(0, 0, 0 if s > 0 else 180), (0, s * .68, h - .55), .55) for s in (-1, 1)]) + self.drop(np.array((0, 0, h - 1.7)), 1.8)
    def Wall(self, w=10., h=5.2):
        m = slab((w, 1.7, .9), row='dark', b=.42) + slab((w, 1.1, h - 1.5), (0, 0, .9), 'wall', .42) + slab((w, 1.8, .6), (0, 0, h - .6), 'trim', .46, .16)
        for i in (-1, 1):
            for s in (-1, 1): m = m + slab((w / 2 - 1.7, .3, 2.5), (i * w / 4, s * .52, 1.5), 'dark', .5, .1) + self.small().move(turn(0, 0, 0 if s > 0 else 180), (i * w / 4, s * .66, 2.75), .95)
        for x in (-w / 2, 0, w / 2): m = m + self.body(.72, h + .5, 'wall', .5).move(None, (x * .93, 0, 0)) + self.fin(np.array((x * .93, 0, h + .45)), 1.9)
        return m + total([self.fin(np.array(((i - 1.5) * w / 4, 0, h - .05)), 1.) for i in range(4)])
    def Rail(self, w=9.):
        m = slab((w, .6, .35), row='dark', b=.45, bevel=.1) + slab((w, .55, .35), (0, 0, 2.75), 'trim', .48, .1) + total([lathe([(.12, .3), (.28, 1.3), (.12, 2.8)], 5, 'wall', .5, ((i - 2) * w / 5.6, 0, 0)) for i in range(5)])
        return m + total([slab((.5, .85, 3.3), (s * (w / 2 - .25), 0, 0), 'wall', .5, .12) + self.fin(np.array((s * (w / 2 - .25), 0, 3.25)), 1.05) for s in (-1, 1)])
    def Eave(self, w=9.4):
        m = slab((w, 2., .5), (0, 0, -.55), 'trim', .48, .14) + slab((w, 1.4, .8), (0, -.2, -1.3), 'wall', .46)
        return m + total([slab((.7, 1.2, .6), ((i - 2) * w / 5, 0, -1.75), 'dark', .48, .12) + self.drop(np.array(((i - 2) * w / 5, .15, -1.7)), 1.5 + .7 * (i % 2 == 0)) for i in range(5)])
    def TowerBody(self, h=15.):
        m = self.body(2.8, h) + self.band(3.35, 0, .9, 'dark', .42) + self.band(3.1, 1.0, .35) + self.band(3.2, h - .9, .9, 'dark', .5) + self.band(3.05, h - 1.3, .35); k = 2.5 if self.square else 1.8
        for q in range(4):
            s = self.window(.95, 4.4, 10.6, 2.95) + self.orn(np.array((k, k, 1.4)), np.array((.7, .7, 0)), 3.4) if q % 2 == 0 else self.window(.8, 5.2, 9.6, 2.95) + self.orn(np.array((k, k, 9.6)), np.array((.7, .7, 0)), 2.6)
            m = m + s.move(turn(0, 0, 90 * q))
        return m
    def TowerTop(self):
        m = lathe([(2.9, 0), (3.6, 1.2), (3.9, 1.3), (3.9, 2)], 4 if self.square else self.n * (2 if self.round_top else 1), 'dark', .46, start=.5).move(None, size=(1.3, 1.3, 1) if self.square else (1, 1, 1)) + self.body(2.8, 4, 'wall', .44).move(None, (0, 0, 2)) + self.band(3.4, 5.8, .5) + self.roof(4.6 if self.square else 4.1).move(None, (0, 0, 6.2))
        for q in range(4): m = m + (self.window(.85, 2.7, 5.4, 2.9) + self.orn(np.array((2.6, 2.6, 2.)), np.array((.7, .7, 0)), 5.4)).move(turn(0, 0, 90 * q))
        return m
    def Gate(self):  # 7 studs to both sides and 9 upwards stay free
        m = self.gate_head()
        for s in (-1, 1):
            p = self.body(2.5, 10.2, 'wall', .42).move(None, (0, 0, 1.2)) + self.band(2.95, 0, 1.3, 'dark', .42) + self.band(2.75, 3.2, .45) + self.band(2.75, 8.2, .45) + self.band(3., 11.2, 1.1, 'dark', .5) + self.window(.95, 4.2, 7.5, 2.62) + self.window(.95, 4.2, 7.5, 2.62).move(turn(0, 0, 180))
            p = p + total([self.orn(d * 2.4 + up * 12.1, d, 4.) for d in ring_dirs(4, .5)]) + self.jewel().move(None, (0, 0, 14.6), .75) + lathe([(1.2, 12.2), (.7, 12.8), (1.1, 13.4), (.8, 13.4)], 8, 'trim', .52); m = m + p.move(None, (s * 10.2, 0, 0))
        c = self.arch(8., 9.6, 13.4, 9); c = np.column_stack([c[:, 0], c[:, 0] * 0, c[:, 2]]); return m + rib(c, 1.3, 2.2, 'dark', .48) + rib(c + (0, 0, .55), .5, 2.5, 'trim', .5)
    def Crystal(self): return self.jewel()
    def machine(self, tier):
        top = 8.4 if tier < 3 else 9.2
        m = self.band(4.3, 0, 1., 'dark', .42) + lathe([(3.9, 1.), (3.9, 1.12)], 12, 'glow', .5) + self.band(3.3, .95, 1., 'wall', .46) + lathe([(2.6, 1.9), (2.2, 2.4), (2.4, 2.7), (1.9, 3)], 12, 'trim', .5)
        for d in ring_dirs(4, .5): c = curve(d * 2.9 + up * 1.6, d * 4. + up * 5.2, d * 1.7 + up * (top - .5), 7); m = m + rib(c, np.linspace(.85, .45, 7), np.linspace(.7, .4, 7), 'trim', .46, up=np.cross(d, up)) + self.orn(d * 3.4 + up * 4.4, d, 1.8)
        m = m + self.band(1.9, top - .7, .6, 'dark', .5) + self.low_roof(2.5, .36 if tier < 3 else .44, 1.6 + .5 * tier).move(None, (0, 0, top - .15))
        for s in (-1, 1):
            if tier == 1 and s < 0: continue
            h = 5.2 + tier * .7; m = m + self.tank(h).move(None, (s * 3.1, -1.9, .9)) + rib(curve((s * 3.1, -1.9, h + .5), (s * 3.1, -1.7, h + 2.2), (s * 1.2, -.6, top - .3), 7), .36, .36, 'trim', .46, up=(.3, 1, 0))
        m = m + slab((3.2, 1.6, 2.7), (0, 3.4, .9), 'dark', .46, .3) + filled(np.array([(-1, 1.3), (1, 1.3), (1.15, 2.1), (.7, 2.6), (-.7, 2.6), (-1.15, 2.1)]), 4.1, 4.3, 'glow', .6) + slab((1.7, 2.9, .3), (0, 5.4, 1.05), 'metal', .48, .1, turn(-13)) + slab((1.2, 2.8, .1), (0, 5.4, 1.34), 'glow', .55, .04, turn(-13)) + self.emblem().move(None, (0, 4.1, 4.2), 1.15)
        for s in (-1, 1): m = m + rib([(s * .95, 4.2, 1.5), (s * .95, 6.7, .95)], .24, .5, 'trim', .5, up=(0, 0, 1))
        if tier > 1: m = m + total([self.orn(np.array((s * 1.7, .3, top - .2)), np.array((s, 0, 0)), 3.6) for s in (-1, 1)])
        if tier > 2: m = m + total([self.fin(d * 4. + up * 1., 2.4) for d in ring_dirs(8) if d[1] < .9])
        return m
    def MachineA(self): return self.machine(1)
    def MachineB(self): return self.machine(2)
    def MachineC(self): return self.machine(3)
    def Rotor(self): return rib(loop(1.75, n=20), .22, .4, 'trim', .52, True, up=(0, 0, 1)) + total([ball(d * 1.75, .3, 'glow' if i % 2 else 'metal', .6, 4, 6) for i, d in enumerate(ring_dirs(6))])
    def Altar(self):
        m = self.band(5.5, 0, .6, 'dark', .42) + lathe([(5.2, .6), (5.2, .72)], 12, 'glow', .45) + self.band(4.7, .55, .5, 'wall', .48) + lathe([(2.1, 1.), (1.5, 1.5), (.8, 2.), (.75, 2.6), (1.9, 3.1), (2.1, 3.5), (1.7, 3.5)], 10, 'wall', .5) + lathe([(1.55, 3.4), (1.55, 3.58)], 10, 'glow', .72) + lathe([(.9, 2.15), (1.05, 2.3), (.9, 2.45)], 8, 'trim', .55)
        for d in ring_dirs(4, .5): m = m + self.body(.8, 1.7, 'wall', .5).move(None, d * 4.5 + up * .8) + self.band(.98, 2.4, .35).move(None, d * 4.5) + self.orn(d * 4.4 + up * 2.6, d, 6.2) + rib([d * 1.9 + up * 1.06, d * 3.7 + up * 1.06], .24, .1, 'glow', .55, up=(0, 0, 1))
        return m
    def Lantern(self):
        m = slab((2.4, 2.4, .5), row='dark', b=.42) + self.body(.75, .7, 'wall', .48).move(None, (0, 0, .5)) + lathe([(.42, 1.1), (.32, 1.7), (.28, 4.2), (.5, 4.5), (.5, 4.7), (.3, 4.9)], 6, 'metal', .48) + lathe([(.9, 4.9), (1.1, 5.1), (.9, 5.3)], 8, 'trim', .5) + self.low_roof(1.4, .2, .9).move(None, (0, 0, 7.5))
        return m + total([rib(curve(d * .85 + up * 5.2, d * 1.35 + up * 6.3, d * 1. + up * 7.6, 5), .14, .14, 'trim', .5, up=np.cross(d, up)) for d in ring_dirs(5)]) + total([self.orn(np.array((s * .3, 0, 3.4)), np.array((s, 0, 0)), 1.4) for s in (-1, 1)])
    def Hand(self): return self.fire()
    def Tree(self): return self.tree()
    def Bones(self):  # an arch over the road, 9 studs to both sides stay free
        c = self.arch(9.9, 7., 16., 9); c = np.column_stack([c[:, 0], 0 * c[:, 0], c[:, 2]]); c = np.vstack([[(-9.9, 0, .6)], c, [(9.9, 0, .6)]]); k = len(c)
        m = rib(c, 1.5, 1.5, 'wall', .48) + rib(c + (0, 0, .0), .7, 1.9, 'trim', .5)
        for i in range(2, k - 2, 2): d = c[i] - (0, 0, 7); d /= np.linalg.norm(d); m = m + self.orn(c[i] + d * .5, d * (1, 0, 0) if abs(d[0]) > .2 else np.array((.01, 0, 0)), 2.6)
        for s in (-1, 1): m = m + slab((3.6, 3.6, 1), (s * 9.9, 0, 0), 'dark', .42, .25) + self.band(1.5, .9, .7).move(None, (s * 9.9, 0, 0)) + self.jewel().move(None, (s * 9.9, 1.1, 5), .5)
        return m + self.emblem().move(None, (0, .9, 15.2), 2.2) + self.emblem().move(turn(0, 0, 180), (0, -.9, 15.2), 2.2)
    def armour(self):
        m = ball((0, .1, 8.5), (2.2, 1.46, 1.55), 'dark', .4, 8, 14) + ball((0, .27, 11.25), (1.12, 1.24, 1.05), 'dark', .46, 8, 12) + rib(loop(1.13, 10.98, 14) * (1, 1.1, 1) + (0, .27, 0), .16, .2, 'trim', .55, True, up=(0, 0, 1)) + rib(loop(1.62, 6.1, 14) * (1, .74, 1), .4, .3, 'trim', .5, True, up=(0, 0, 1)) + slab((1.5, .16, 2.3), (0, 1.08, 3.9), 'cloth', .5, .05, turn(4)) + slab((1.7, .2, .16), (0, 1.0, 3.75), 'trim', .5, .04, turn(4))
        for s in (-1, 1): m = m + ball((s * 2.8, 0, 9.95), (1.42, 1.36, .98), 'dark', .46, 7, 12) + rib(loop(1.4, 0, 14), .18, .22, 'trim', .55, True, up=(0, 0, 1)).move(turn(0, s * 20, 0), (s * 2.86, 0, 9.7)) + lathe([(.98, .5), (.88, 1.2), (.94, 2.5), (1.02, 2.9)], 10, 'dark', .46, (s * 1.34, .24, 0)) + lathe([(1., 2.75), (1.1, 2.9), (1., 3.05)], 10, 'trim', .55, (s * 1.34, .24, 0)) + rib([(s * 2.7, .95, 7.2), (s * 1.6, 1.5, 7.05)], 1.35, 1.3, 'dark', .5)
        return m
    def Guard(self):
        c = Clay((-4.4, -2.6, -.2), (4.4, 3.2, 13.2), .19)
        for s in (-1, 1): c.chain([(s * 1.3, .3, .3), (s * 1.35, .2, 2.8), (s * .95, 0, 5.2)], (.72, .72, .85), k=.3); c.ball((s * 1.35, .8, .35), (.75, 1.15, .5), k=.3); c.chain([(s * 2.6, 0, 9.3), (s * 3.2, .5, 7.4), (s * .5, 1.9, 6.9)], (.72, .6, .5), k=.3); c.ball((s * 2.75, 0, 9.7), (1.25, 1.2, .95), turn(0, s * 24, 0), k=.12)
        c.ball((0, 0, 5.4), (1.5, 1., 1.0), k=.4).ball((0, .1, 8.4), (2.1, 1.3, 1.9), k=.6).ball((0, .3, 10.9), (1.0, 1.15, 1.25), k=.25).box((0, 1.2, 10.8), (.75, .3, .15), .05, k=.1, cut=True)
        m = c.mesh(1700, 'wall', lambda v, h: np.clip(.1 + .52 * h + .16 * smooth(0, 11, v[:, 2]), .04, .92)) + slab((1.3, .12, .26), (0, 1.34, 10.66), 'glow', .8, .02) + self.armour() + self.helm() + self.weapon() + self.emblem().move(None, (0, 1.4, 8.6), .8)
        for s in (-1, 1): m = m + self.orn(np.array((s * 2.7, 0, 10.2)), np.array((s, 0, 0)), 1.7)
        n = 9; X = np.linspace(-1, 1, n); V = np.array([[(x * (1.8 + .8 * t) + .1 * math.sin(x * 9), -.95 - 1. * t - .22 * math.cos(x * 9.4) * t, 9.9 - 9.3 * t) for x in X] for t in np.linspace(0, 1, 5)]).reshape(-1, 3); F = [q for i in range(4) for j in range(n - 1) for q in ((i * n + j, i * n + j + 1, (i + 1) * n + j + 1), (i * n + j, (i + 1) * n + j + 1, (i + 1) * n + j))]; T = np.clip(.46 + .16 * np.cos(np.tile(X * 9.4, 5)), 0, 1)
        return m + Mesh(V, F, T, 'cloth') + Mesh(V + (0, .06, 0), [f[::-1] for f in F], T * .6, 'cloth') + slab((7, 6.4, .9), (0, .3, -2.4), 'dark', .42, .25) + slab((5.9, 5.4, .3), (0, .3, -1.6), 'trim', .42) + slab((5.6, 5.2, 1.4), (0, .3, -1.4), 'wall', .46, .3)
    def Throne(self):
        m = slab((10, 7.5, .5), row='dark', b=.42) + slab((8.4, 6.2, .5), (0, -.3, .5), 'wall', .46) + slab((6.8, 5, .5), (0, -.6, 1), 'trim', .46) + slab((4.4, 3.4, 1.4), (0, -.8, 1.5), 'wall', .46, .25) + slab((3.5, 2.8, .4), (0, -.6, 2.8), 'cloth', .5, .18)
        c = self.arch(2., 6.6, 10.4, 6)[:, [0, 2]]; b = np.vstack([[(-1.7, 2.6)], c, [(1.7, 2.6)]]); m = m + filled(b, -2.9, -2.1, 'wall', .46) + filled(b * (.74, .8) + (0, 1.1), -2.1, -1.95, 'cloth', .46) + rib(np.column_stack([b[:, 0], b[:, 0] * 0 - 2.05, b[:, 1]]), .36, .5, 'trim', .5) + self.emblem().move(None, (0, -2.1, 10.9), 1.7)
        for s in (-1, 1): m = m + slab((.9, 3.2, 1.7), (s * 2.35, -.7, 2.6), 'wall', .5, .2) + self.jewel().move(None, (s * 2.35, .5, 5.1), .3) + self.orn(np.array((s * 2.2, -2.7, 6.2)), np.array((s, 0, 0)), 6.4) + self.orn(np.array((s * 2.3, -2.7, 3.8)), np.array((s, 0, 0)), 4.6) + self.fin(np.array((s * 4.3, 3, .5)), 2.2)
        return m
    def Vault(self):
        m = slab((5.6, 5.6, .8), row='dark', b=.42, bevel=.2) + slab((4.8, 4.8, 3.9), (0, 0, .8), 'metal', .42, .35) + slab((5.4, 5.4, .6), (0, 0, 4.4), 'trim', .48, .18)
        for x in (-1, 1):
            for y in (-1, 1): m = m + slab((1., 1., 4.9), (x * 2.25, y * 2.25, 0), 'wall', .46, .22) + self.fin(np.array((x * 2.25, y * 2.25, 4.9)), 1.4)
        m = m + rib(upright(1.62, 2.5, 2.7), .5, .5, 'trim', .52, True) + filled(upright(1.4, 0, 2.7)[:, [0, 2]], 2.3, 2.6, 'dark', .46) + self.emblem().move(None, (0, 2.6, 2.7), 1.15)
        g = np.random.default_rng(3); coin = lathe([(.36, 0), (.36, .13)], 7, 'sun', .72); m = m + lathe([(2.2, 5), (1.7, 5.7), (.9, 6.4), (0, 6.8)], 9, 'sun', .5)
        for i in range(36): q = g.uniform(0, 6.28); R = 2.1 * math.sqrt(g.uniform(0, 1)); m = m + coin.move(turn(g.uniform(-40, 40), g.uniform(-40, 40), 0), (math.cos(q) * R, math.sin(q) * R, 5.0 + (1 - (R / 2.2) ** 1.3) * 1.75))
        return m
    def Chandelier(self):
        m = rib(loop(2.7), .3, .5, 'trim', .5, True, up=(0, 0, 1)) + self.jewel().move(None, (0, 0, -.6), .55) + lathe([(.4, .5), (.16, 1.), (.12, 3.8)], 6, 'metal', .5)
        for i, d in enumerate(ring_dirs(8)): m = m + (rib([d * .3, d * 2.6], .2, .2, 'trim', .46, up=(0, 0, 1)) if i % 2 else rib([d * 2.6 + up * .2, up * 3.4], .1, .1, 'metal', .5, up=np.cross(d, up))) + ball(d * 2.7 + up * .75, .42, 'glow', .75, 4, 7) + self.drop(d * 2.7 - up * .2, 1.)
        return m
    def Plinth(self): return slab((3.2, 3.2, .8), row='dark', b=.42) + slab((2.5, 2.5, .4), (0, 0, .8), 'trim', .44) + self.body(1.05, 2.9, 'wall', .46).move(None, (0, 0, 1.2)) + slab((2.7, 2.7, .6), (0, 0, 4.1), 'trim', .5, .18) + total([self.orn(d * 1.4 + up * 4.4, d, 2.) for d in ring_dirs(4, .5)])
    def Banner(self):
        n, k = 7, 6; V = []; T = []; F = []
        for i in range(k):
            for j in range(n): x = (j / (n - 1) - .5) * 4.2; t = i / (k - 1); V.append((x, .22 * math.sin(x * 2.4 + t * 2) * (t + .2), -8.6 * t - (2.2 * (1 - abs(x) / 2.1) if i == k - 1 else 0))); T.append(.46 + .12 * math.sin(x * 2.4 + t * 2 + .6) - .1 * t)
        for i in range(k - 1):
            for j in range(n - 1): a = i * n + j; F += [(a, a + n, a + n + 1), (a, a + n + 1, a + 1)]
        V = np.array(V); m = Mesh(V, F, np.array(T), 'cloth') + Mesh(V - (0, .05, 0), [f[::-1] for f in F], np.array(T) * .7, 'cloth') + rib([(-2.6, 0, .1), (2.6, 0, .1)], .42, .42, 'trim', .5)
        for s in (-1, 1): m = m + ball((s * 2.8, 0, .1), .42, 'trim', .6, 4, 6) + rib([(s * 1.8, .3, -.2), (s * 1.8, .38, -8.)], .2, .1, 'trim', .5)
        return m + self.emblem().move(None, (0, .3, -3.9), 1.45)
    def Keep(self):  # at most 26 x 21 at the ground; BaseModels puts four towers at its corners
        m = slab((26, 21, .8), row='dark', b=.4, bevel=.25) + slab((24, 19, .4), (0, 0, .8), 'wall', .36); hall = slab((17, 13, 9), (0, 0, 1), 'wall', .42, .7) if self.square else self.body(7.4, 9, 'wall', .42).move(None, (0, 0, 1), (1.16, .92, 1)); m = m + hall + slab((18.4, 14.4, .9), (0, 0, 9.6), 'trim', .48, .3)
        for q in range(4):
            w, d = ((17, 6.6), (13, 8.6))[q % 2]; d += 0 if self.square else .35; m = m + total([(self.window(1.25, 3, 7.8, d) if self.square or i == 0 else self.body(.9, 8.6, 'wall', .5).move(None, (0, d - .6, 1))).move(None, (i * w / 3.3, 0, 0)) for i in (-1, 0, 1)] + [self.fin(np.array(((i - 2) * w / 5, d + .2, 10.4)), 2.2) for i in range(5)]).move(turn(0, 0, 90 * q))
        return m + self.body(5., 5.6, 'wall', .44).move(None, (0, 0, 10.4)) + self.band(5.5, 15.6, .7) + self.roof(6.2).move(None, (0, 0, 16.2), (1, 1, .82)) + self.emblem().move(None, (0, 5.4, 13.2), 2.5) + total([self.orn(np.array((x * 5.6, y * 4.6, 10.4)), np.array((x * .8, y * .6, 0)), 7) for x in (-1, 1) for y in (-1, 1)])
    def Booster(self):
        m = total([slab((1.9, 1.5, .7), (0, s * 2.9, 0), 'dark', .44) + slab((1.3, 1., 3.6), (0, s * 2.9, .6), 'wall', .46, .2) + slab((1.6, 1.3, .4), (0, s * 2.9, 2.6), 'trim', .5) + self.orn(np.array((0, s * 3.1, 4)), np.array((0, s, 0)), 3.2) for s in (-1, 1)])
        return m + slab((1.4, 6.4, .7), (0, 0, 4.0), 'dark', .48, .2) + slab((1.6, 1.6, .5), (0, 0, 4.6), 'trim', .5) + total([self.small().move(turn(0, 0, 90 * s), (s * .75, 0, 4.3), .8) for s in (-1, 1)])
    def Ring(self):
        m = rib(loop(10, n=40), .7, .5, 'trim', .48, True, up=(0, 0, 1)) + rib(loop(10.2, n=40), .5, .22, 'glow', .55, True, up=(0, 0, 1))
        return m + total([ball(d * 10, .55, 'glow', .65, 4, 6) if i % 2 else self.orn(d * 10.2, d, 2.2) for i, d in enumerate(ring_dirs(12))])


def limbs(seed, row, H=6., R=1., lean=(.08, 0, .99), deep=2, spread=.75, rise=.24, sides=(7, 5, 4)):  # a trunk that branches; also gives the tips
    r = np.random.default_rng(seed); out, tips = [], []
    def limb(p, d, R, L, depth):
        side = np.cross(d, r.normal(size=3)); side /= np.linalg.norm(side); q = p + d * L; pts = curve(p, p + d * L * .5 + side * L * .22, q, 6 if depth == 0 else 4); k = np.linspace(0, 1, len(pts)); last = depth == deep; out.append(sweep(pts, R * (1 - .5 * k) if not last else R * (1 - .85 * k), sides[depth], .36 + .14 * k + .06 * depth, row, star=.12, flat=True))
        if last: tips.append(q); return
        for i in range(3 if depth == 0 else 2):
            a = i * 2.1 + r.uniform(0, 1.2); w = np.cross(d, up) if abs(d[2]) < .95 else np.array((1., 0, 0)); w /= np.linalg.norm(w); u = np.cross(d, w); n = d * .72 + (w * math.cos(a) + u * math.sin(a)) * spread + (0, 0, rise); limb(q - d * L * .06, n / np.linalg.norm(n), R * .54, L * .62, depth + 1)
    d = np.array(lean, float); limb(np.array((0., 0, -.3)), d / np.linalg.norm(d), R, H, 0)
    out += [sweep(curve(d * R * .5 + up * 1.5, d * R * 1.4 + up * .5, d * R * 3 - up * .2, 4), (R * .42, R * .34, R * .2, 0), 4, (.42, .36, .3, .24), row, flat=True) for d in ring_dirs(5)]
    return total(out), tips
def clump(at, r, row, seed, n=26, squash=.8, size=1.25):  # a ball of leaves
    core = ball(at, np.array((r, r, r * squash)) * .82, row, .3, 5, 8); q = np.random.default_rng(seed); out = []
    for d in around(n, seed, .1):
        if d[2] < -.75: continue
        p = np.asarray(at) + d * (r, r, r * squash) * .88; s = np.cross(d, up); s /= max(np.linalg.norm(s), .1); w = np.cross(d, s); w = w if w[2] < 0 else -w; k = size * q.uniform(.8, 1.2) * r / 2.4; t = .4 + .26 * d[2] + .1 * d[1] + q.uniform(-.07, .07)
        out.append(Mesh([p - w * k * .6, p + s * k * .6 + d * k * .15, p + w * k * .8 + d * k * .4, p - s * k * .6 + d * k * .15, p + d * k * .34], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], (t - .1, t, t + .18, t, t + .06), row))
    m = total(out); a, b, c = m.v[m.f].transpose(1, 0, 2); bad = (np.cross(b - a, c - a) * (a - np.asarray(at))).sum(1) < 0; m.f[bad] = m.f[bad][:, ::-1]; return core + m
def bed(row='wall', soil='dark'): return lathe([(3.9, 0), (4, .3), (3.6, .7), (3.4, .7)], 9, row, .46) + lathe([(3.35, .5), (3.35, .56)], 9, soil, .3)


# ---------------------------------------------------------------------------------------------------------------------------------
class Fire(Look):
    """A fortress of the fire dragons: warm basalt, roofs with bent corners like flames, everywhere tongues of fire in gold."""
    square = True
    tones = {'wall': ramp('3a221c', '7a4a38', 'b07c5c', 'e6bf96'), 'dark': ramp('140a0c', '3c2320', '6e4437', 'b98767'), 'metal': ramp('1c1210', '4c3228', '8c664c', 'e4c49c'), 'trim': ramp('5c2206', 'b8620e', 'f7ae2e', 'fff0b0'), 'glow': ramp('a81800', 'f04a06', 'ffa01e', 'fff6c4'), 'bone': ramp('5a2c14', 'a8683a', 'dcae74', 'fff0cc'), 'cloth': ramp('4a0a08', 'a8200e', 'e2481a', 'ffb060'), 'wood': ramp('240f0c', '4c281c', '7c4a32', 'be8c62')}
    def arch(self, w, foot, top, n=6): h = top - foot; left = np.vstack([curve((-w, 0, foot), (-w * 1.02, 0, foot + h * .5), (-w * .5, 0, foot + h * .66), n), curve((-w * .5, 0, foot + h * .66), (-w * .12, 0, foot + h * .74), (0, 0, top), 4)[1:]]); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])
    def orn(self, p, d, s):  # a tongue of flame, a smaller one beside it
        p, d = np.asarray(p, float), np.asarray(d, float); q = lambda a, b: p + d * s * a + up * s * b; k = np.linspace(0, 1, 7); R = s * .13 * np.sin(np.clip(k * .82 + .2, 0, 1) * pi) ** .8; R[-1] = 0; m = sweep(np.vstack([curve(q(0, 0), q(.42, .2), q(.22, .55), 4), curve(q(.22, .55), q(.08, .74), q(.34, 1), 4)[1:]]), R, 5, .4 + .5 * k, 'trim', flat=True)
        return m + sweep(curve(q(.08, .1), q(.5, .2), q(.46, .56), 5), np.array((.07, .08, .06, .035, 0)) * s, 4, (.4, .5, .62, .75, .9), 'glow', flat=True)
    def drop(self, p, s): return fang(p, s, s * .2, 'trim')
    def fin(self, p, s): k = np.linspace(0, 1, 6); return sweep(np.asarray(p) + np.column_stack([.12 * s * np.sin(k * 5), 0 * k, k * s]), s * np.array((.14, .24, .22, .14, .07, 0)), 5, .4 + .5 * k, 'trim', flat=True)
    def roof(self, R):  # two storeys of a roof with corners that turn up
        m = None
        for z, r, h in ((0, R * 1.2, 3.6), (4.4, R * .84, 7.2)):
            p = lathe([(r * 1.02, z - .1), (r * 1.06, z + .15), (r * .7, z + h * .28), (r * .42, z + h * .62), (r * .16, z + h * .98)], 4, 'cloth', .38, start=.5) 
            if z == 0: p = p + slab((r * .9, r * .9, 1.4), (0, 0, z + h * .72), 'wall', .46, .2)
            elif not self.plain: p = p + self.fin((0, 0, z + h * .9), 4.6)
            for d in ring_dirs(4, .5): p = p + rib([d * r * 1.04 + up * (z + .3), d * r * .7 + up * (z + h * .28 + .1), d * r * .42 + up * (z + h * .62 + .1), d * r * .17 + up * (z + h)], .32, .3, 'trim', .5, up=np.cross(d, up)) + self.orn(d * r * .98 + up * (z + .1), d, r * .62)
            m = p if m is None else m + p
        return m
    def emblem(self): return dragon_head(420, 'cloth', 'trim', 'glow').move(turn(-8, 0, 0), (0, -.1, -.35), .052)
    def small(self): o = np.array([(0, -.95), (.5, -.75), (.72, -.3), (.6, .1), (.78, .5), (.36, .28), (.3, .62), (.04, 1.), (-.08, .5), (-.4, .62), (-.38, .2), (-.7, .3), (-.72, -.3), (-.5, -.75)]); return filled(o, -.1, .12, 'trim', .5) + filled(o * .56 + (0, -.3), .1, .2, 'glow', .55)  # a flame
    def gate_head(self): return dragon_head(3600, 'cloth', 'trim', 'glow').move(turn(-10, 0, 0), (0, -1.5, 13.4), .5)
    def jewel(self): return gem([(-2.6, 0, 0, 6), (-1.6, .9, 0, 6), (-.5, 1.12, .5, 6), (.9, .66, 0, 6), (2.7, 0, 0, 6)], 4, lift=.1) + total([sweep(curve(d * .7 - up * 1.6, d * 1.9 - up * .6, d * 1.1 + up * (1. + .3 * (i % 2)), 5), (.3, .34, .24, .12, 0), 4, (.35, .45, .6, .75, .9), 'trim', flat=True) for i, d in enumerate(ring_dirs(5))])
    def tank(self, h): return lathe([(1.1, 0), (1.25, .4), (1.2, 2.6), (.75, 3.6), (.7, h)], 6, 'wall', .42) + lathe([(.7, h - .2), (.95, h), (.95, h + .4), (.6, h + .4)], 6, 'trim', .5) + lathe([(.55, h + .3), (.55, h + .46)], 6, 'glow', .8) + total([filled(self.arch(.32, .7, 1.8, 4)[:, [0, 2]], 1.1, 1.24, 'glow', .6).move(turn(0, 0, 60 * i)) for i in (0, 2, 4)]) + lathe([(.8, 3.9), (.95, 4.1), (.8, 4.3)], 6, 'trim', .5)
    def fire(self):  # a bowl on three dragon necks
        m = slab((5.6, 5.6, .8), row='dark', b=.42, bevel=.3) + slab((4.4, 4.4, .5), (0, 0, .8), 'trim', .44) + lathe([(1.4, 1.2), (.8, 2), (.8, 3), (2.4, 4.2), (3, 5.4), (3.1, 6), (2.5, 6)], 8, 'metal', .46) + lathe([(2.3, 5.95), (2.3, 6.08)], 8, 'glow', .6)
        return m + total([rib(curve(d * 1.6 + up * 1.2, d * 4. + up * 1.6, d * 2.9 + up * 4.8, 6), np.linspace(.9, .5, 6), np.linspace(.8, .5, 6), 'cloth', .44, up=np.cross(d, up)) + dragon_head(300, 'cloth', 'trim', 'glow').move(turn(0, 0, deg(d) - 90), d * 2.6 + up * 4.7, .075) for d in ring_dirs(3, .25)])
    def tree(self): m, tips = limbs(5, 'wood', 6., .95); return m + total([clump(t + up * .3, 2.1 + .3 * (i % 2), 'cloth', i, 20) for i, t in enumerate(tips)]) + bed()
    def weapon(self): k = np.linspace(-1, 1, 7); b = np.vstack([np.column_stack([.45 + .16 * np.sin(k * 7), 3.3 + k * 2.9]), np.column_stack([-.45 + .16 * np.sin(k * 7), 3.3 + k * 2.9])[::-1]]); return filled(b[::-1], 2.1, 2.36, 'metal', .6) + rib([(0, 2.42, 5.9), (0, 2.42, 1)], .2, .1, 'glow', .6) + slab((2.6, .5, .45), (0, 2.23, 6.2), 'trim', .55, .12) + slab((.34, .34, 1.7), (0, 2.23, 6.6), 'dark', .5)


class Ice(Look):
    """A palace grown out of ice: walls like frozen snow, spires of clear crystal, icicles under every edge."""
    n = 6
    tones = {'wall': ramp('2c5a9c', '5c92cc', '98c4e6', 'dceefa'), 'dark': ramp('16305c', '34609c', '6c9cce', 'cfe8fa'), 'metal': ramp('2c5a98', '5e96cc', 'a6d2ee', 'ffffff'), 'trim': ramp('4a78b4', '88b4dc', 'c4e0f4', 'f6fcff'), 'glow': ramp('0a4cc4', '1e8cf0', '6cd0ff', 'f0fdff'), 'bone': ramp('6c98c4', 'a8cce8', 'd8ecf8', 'ffffff'), 'cloth': ramp('123c9c', '2874d8', '62b6f6', 'd4f4ff'), 'wood': ramp('28406c', '54789c', '94b8d0', 'e0f0f8')}
    def shard(self, a, b, r, row='cloth', seed=1):  # a crystal from a to b
        a, b = np.asarray(a, float), np.asarray(b, float); L = np.linalg.norm(b - a); d = (b - a) / L; x = np.cross((.13, .97, .2), d); x /= np.linalg.norm(x); return gem([(0, r * .7, 0, 5), (L * .62, r, 0, 5), (L, 0, 0, 5)], seed, row, -.02).move(np.column_stack([x, np.cross(d, x), d]), a)
    def orn(self, p, d, s): p, d = np.asarray(p, float), np.asarray(d, float); return self.shard(p, p + d * s * .42 + up * s * .92, s * .12, 'glow', 2) + self.shard(p, p + d * s * .52 + up * s * .42, s * .09, 'trim', 3)
    def drop(self, p, s): return sweep([np.asarray(p), np.asarray(p) - up * s * .5, np.asarray(p) - up * s], (s * .17, s * .1, 0), 5, (.95, .75, .5), 'trim', flat=True)
    def fin(self, p, s): p = np.asarray(p, float); return self.shard(p, p + up * s, s * .17, 'glow', 4)
    def roof(self, R): m = gem([(0, R, 0, 6), (1.6, R * .9, 0, 6), (6.5, R * .62, 0, 6), (17, 0, 0, 6)], 3, 'cloth', .02); return m + total([self.shard(d * R * .72, d * R * 1.05 + up * (7.6 + 2.4 * (i % 2)), R * .27, 'glow' if i % 2 else 'cloth', i) for i, d in enumerate(ring_dirs(6, .5))]) + lathe([(R * 1.02, -.1), (R * 1.12, .25), (R * .98, .7)], 6, 'bone', .8)
    def emblem(self):  # a snowflake
        m = filled(star(6, .36, .3), -.1, .16, 'glow', .6)
        for i in range(6): m = m + (rib([(0, 0, .1), (0, 0, .98)], .13, .2, 'trim', .62) + total([rib([(0, 0, z), (s * k, 0, z + k * .8)], .09, .16, 'trim', .62) for s in (-1, 1) for z, k in ((.42, .3), (.68, .2))])).move(turn(0, 60 * i, 0))
        return m
    def small(self):
        m = filled(star(6, .36, .3), -.1, .14, 'glow', .6)
        for i in range(3): m = m + slab((.15, .16, 1.96), (0, 0, -.98), 'trim', .6, .02).move(turn(0, 60 * i, 0))
        return m + total([slab((.1, .12, .36), (0, 0, 0), 'trim', .62, .02).move(turn(0, s * 48, 0), (0, 0, .5)).move(turn(0, 60 * i, 0)) for i in range(6) for s in (-1, 1)])
    def gate_head(self): return self.emblem().move(None, (0, 0, 17.2), 6.2) + total([self.shard((x, -.6, 13.6), (x * 1.5, -1., h), r, 'glow' if abs(x) > 3 else 'cloth', i) for i, (x, h, r) in enumerate(((-6, 20, 1.1), (6, 20, 1.1), (-3.4, 24, 1.3), (3.4, 24, 1.3), (0, 27, 1.5)))])
    def jewel(self): return gem([(-2.6, 0, 0, 6), (-1.3, .95, 0, 6), (1.2, .95, 0, 6), (2.7, 0, 0, 6)], 4, lift=.08) + total([self.shard(d * .5 - up * 1.4, d * 1.5 + up * (.1 + .5 * (i % 2)), .3, 'cloth', i) for i, d in enumerate(ring_dirs(5))])
    def tank(self, h): return lathe([(1.2, 0), (1.3, .5), (.9, .8)], 6, 'trim', .5) + self.shard((0, 0, .4), (0, 0, h + .6), 1., 'glow', 1) + self.shard((.4, .3, .4), (1., .9, h * .62), .5, 'cloth', 2) + self.shard((-.4, .2, .4), (-.9, .9, h * .5), .45, 'trim', 3)
    def fire(self): return stone_ring(3.1, 9, 'trim') + total([self.shard(d * 1.6, d * (3. + .3 * (i % 2)) + up * (5.4 + 1.6 * (i % 2)), .75, 'cloth' if i % 2 else 'glow', i) for i, d in enumerate(ring_dirs(7))]) + lathe([(2.2, 0), (2, 3), (2.6, 4.8), (2.3, 4.8)], 6, 'trim', .52) + lathe([(2.1, 4.7), (2.1, 4.88)], 6, 'glow', .7)
    def tree(self):  # a fir of ice under snow
        m = sweep([(0, 0, -.2), (.1, 0, 5), (0, 0, 11)], (.8, .5, .2), 6, (.3, .4, .5), 'wood', flat=True) + bed('trim', 'bone')
        for i, (z, r) in enumerate(((2., 4.6), (4.2, 3.9), (6.4, 3.1), (8.4, 2.3), (10.2, 1.4))): p = lathe([(r, 0), (r * .5, 1.2), (.1, 3.2)], 12, 'cloth', .5, star=.3) + lathe([(r * .82, .5), (r * .48, 1.36), (.1, 3.4)], 12, 'bone', .82, star=.42); m = m + p.move(turn(0, 0, i * 17), (0, 0, z))
        return m + self.shard((0, 0, 12.6), (0, 0, 15), .4, 'glow')
    def weapon(self): return rib([(0, 2.2, .2), (0, 2.2, 10.4)], .28, .28, 'metal', .5) + self.shard((0, 2.2, 10), (0, 2.2, 13.6), .55, 'glow') + total([self.shard((0, 2.2, 10.2), (s * 1.5, 2.2, 11.4), .28, 'cloth') for s in (-1, 1)])


def stone_ring(R, n, row='dark', b=.44): return total([slab((R * 5.6 / n, 1.5, .9 + .6 * (i % 3)), d * R - up * .1, row, b, .3, turn(8, 0, deg(d) + 90 + 12 * (i % 2)), .72, seed=i) for i, d in enumerate(ring_dirs(n))])


class Atom(Look):
    """A laboratory of the future: pale plates, domes of violet glass, electrons on their orbits."""
    n, round_top = 8, True
    tones = {'wall': ramp('56507c', '908cb8', 'c0c0dc', 'f0f0fc'), 'dark': ramp('16122c', '342e58', '605888', 'b4acd4'), 'metal': ramp('2c2c44', '666886', 'aeb2cc', 'ffffff'), 'trim': ramp('3a1a74', '7440c4', 'b084f4', 'f0e2ff'), 'glow': ramp('4a0ab4', '9032f4', 'd488ff', 'fff2ff'), 'bone': ramp('0c5c7c', '1aa8c8', '6ce8f4', 'f0ffff'), 'cloth': ramp('2a1068', '5a30b0', '9668e8', 'e0ccff'), 'wood': ramp('28243c', '504a70', '8a84ac', 'd4d0e8')}
    def arch(self, w, foot, top, n=6): h = top - foot; left = np.array([(-w, 0, foot), (-w, 0, foot + h * .3), (-w, 0, foot + h * .55), (-w * .8, 0, foot + h * .78), (-w * .55, 0, top), (-w * .25, 0, top), (0, 0, top)], float); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])
    def orn(self, p, d, s): p, d = np.asarray(p, float), np.asarray(d, float); q = p + d * s * .42 + up * s * .9; return sweep(curve(p, p + d * s * .46 + up * s * .3, q, 5), (s * .075, s * .06, s * .05, s * .04, s * .035), 5, .5, 'metal') + ball(q, s * .14, 'glow', .7, 5, 8) + lathe([(s * .05, -s * .02), (s * .19, 0), (s * .05, s * .02)], 8, 'trim', .6).move(None, p * .35 + q * .65)
    def drop(self, p, s): p = np.asarray(p, float); return lathe([(0, -s), (s * .1, -s * .9), (s * .17, -s * .5), (s * .17, 0)], 6, 'glow', .6, p)
    def fin(self, p, s): return lathe([(s * .16, 0), (s * .05, s * .2), (s * .05, s * .6)], 6, 'metal', .5, p) + ball(np.asarray(p) + up * s * .8, s * .2, 'glow', .7, 4, 7)
    def roof(self, R):
        k = np.linspace(0, 1, 7); m = lathe(np.column_stack([np.cos(k * pi / 2) * R * .96 + .001, np.sin(k * pi / 2) * R * 1.05 + .3]), 14, 'cloth', .44, flat=False, tones=.3 + .4 * k) + lathe([(R, -.1), (R * 1.1, .15), (R * 1.1, .6), (R * .96, .8)], 14, 'trim', .5) 
        for i in range(6): a = i / 6 * 2 * pi; t = np.linspace(0, pi / 2, 6); m = m + rib(np.column_stack([np.cos(t) * math.cos(a), np.cos(t) * math.sin(a), 0 * t]) * R + np.column_stack([0 * t, 0 * t, np.sin(t) * R * 1.07 + .32]), .24, .24, 'metal', .55, up=(-math.sin(a), math.cos(a), 0))
        if self.plain: return m
        m = m + lathe([(.5, R), (.3, R + 1), (.22, R + 5)], 8, 'metal', .5) + ball((0, 0, R + 5.6), .9, 'glow', .75, 7, 12)
        for i in range(2): m = m + rib(loop(R * .95, n=24), .22, .22, 'glow' if i else 'trim', .6, True, up=(0, 0, 1)).move(turn(58, 0, 90 * i), (0, 0, R + 5.6)) + ball(turn(58, 0, 90 * i) @ (R * .95 * np.array((.6, .8, 0))) + up * (R + 5.6), .42, 'bone', .6, 4, 7)
        return m
    def emblem(self):
        m = ball((0, .1, 0), .3, 'glow', .7, 6, 10) + total([ball((math.cos(a) * .16, .28, math.sin(a) * .16), .17, 'bone' if i % 2 else 'trim', .6, 4, 6) for i, a in enumerate((.5, 2.6, 4.7))])
        for i in range(3): a = np.arange(20) / 20 * 2 * pi; p = np.column_stack([np.cos(a) * .98, .16 * np.sin(a) + .1, np.sin(a) * .36]); R = turn(0, 60 * i + 30, 0); m = m + rib(p, .08, .1, 'trim', .62, True).move(R) + ball(R @ p[3 + 5 * i], .11, 'bone', .7, 4, 6)
        return m
    def small(self):
        m = ball((0, .1, 0), .32, 'glow', .7, 4, 7)
        for i in range(3): a = np.arange(12) / 12 * 2 * pi; R = turn(0, 60 * i + 30, 0); q = np.column_stack([np.cos(a) * .98, np.sin(a) * .36]); m = m + filled(q, -.06 + .03 * i, .06 + .03 * i, 'trim', .6, hole=q * (.88, .7)).move(R) + ball(R @ np.array((.88 - 1.76 * (i % 2), .1, .12)), .12, 'bone', .7, 3, 5)
        return m
    def jewel(self): return ball((0, 0, 0), 1.25, 'glow', .55, 9, 14) + total([ball(d * 1.02, .42, 'trim' if i % 2 else 'bone', .6, 4, 7) for i, d in enumerate(around(7, 2))]) + rib(loop(2.2, n=16), .14, .14, 'bone', .7, True, up=(0, 0, 1)).move(turn(24, 0, 0)) + rib(loop(2.2, n=16), .14, .14, 'trim', .7, True, up=(0, 0, 1)).move(turn(78, 0, 40))
    def tank(self, h): return lathe([(1.2, 0), (1.3, .3), (1., .7)], 10, 'metal', .46) + lathe([(.8, .6), (.8, h - .7)], 12, 'glow', .5, flat=False) + lathe([(1., h - .8), (1.3, h - .4), (.6, h), (.3, h + .5)], 10, 'metal', .5) + total([lathe([(.84, z), (1.02, z + .12), (.84, z + .24)], 12, 'trim', .55) for z in np.linspace(1.4, h - 1.6, 4)])
    def fire(self): return lathe([(3.2, 0), (3.3, .4), (2.6, 1), (1.2, 1.4), (1, 3.2), (2.2, 4.4), (2.9, 5), (2.9, 5.4), (2.4, 5.4)], 14, 'wall', .5) + lathe([(2.2, 5.3), (2.2, 5.48)], 14, 'glow', .7) + rib(loop(2.95, 5.2, 24), .3, .3, 'trim', .6, True, up=(0, 0, 1)) + total([self.orn(d * 2.6 + up * .8, d, 6.4) for d in ring_dirs(3)]) + rib(loop(3.6, 0, 28), .2, .2, 'bone', .6, True, up=(0, 0, 1)).move(turn(20, 0, 0), (0, 0, 6.4))
    def tree(self): m, tips = limbs(7, 'metal', 6., .8, (0, 0, 1), 2, .8, .3, (8, 6, 5)); return m + total([ball(t, 1.15 + .3 * (i % 3), 'glow' if i % 2 else 'cloth', .5, 6, 10) + rib(loop(1.9 + .3 * (i % 3), n=16), .1, .1, 'bone', .6, True, up=(0, 0, 1)).move(turn(30 * (i % 3) - 20, 25, 0), t) for i, t in enumerate(tips)]) + bed('wall', 'metal')
    def weapon(self): return rib([(0, 2.2, .2), (0, 2.2, 9.6)], .3, .3, 'metal', .5) + ball((0, 2.2, 10.8), .75, 'glow', .7, 7, 10) + rib(loop(1.35, n=18), .16, .16, 'trim', .6, True, up=(0, 0, 1)).move(turn(30, 0, 0), (0, 2.2, 10.8)) + rib(loop(1.35, n=18), .16, .16, 'bone', .6, True, up=(0, 0, 1)).move(turn(-50, 30, 0), (0, 2.2, 10.8))
    def helm(self): return self.fin((0, .2, 11.9), 2.2) + total([lathe([(.5, -.1), (.55, 0), (.5, .1)], 10, 'trim', .55).move(turn(0, 90, 0), (s * 1.02, .2, 10.9)) for s in (-1, 1)])


class Wind(Look):
    """A temple of the wind: white stone, onion domes of jade, wings and curls, windmills that catch every breeze."""
    n, round_top = 8, True
    tones = {'wall': ramp('5c6c78', '98a8a8', 'ccd4c8', 'fafcf4'), 'dark': ramp('1c3c44', '3c6c70', '74a6a0', 'cce6da'), 'metal': ramp('5c4a30', '9c8054', 'd2b684', 'fff2d0'), 'trim': ramp('7a5416', 'c49236', 'f0cc72', 'fff6cc'), 'glow': ramp('06785c', '18bc8c', '7cf0c4', 'f4fff8'), 'bone': ramp('86a0a4', 'c4d8d4', 'eef6f0', 'ffffff'), 'cloth': ramp('0a4c4c', '168478', '4cc0a4', 'c4f6de'), 'wood': ramp('3c2c24', '6c5240', 'a4846a', 'dec8a8')}
    def arch(self, w, foot, top, n=6): h = top - foot; a = np.linspace(-.5, pi / 2, n + 2); r = min(w * 1.08, h * .62); left = np.vstack([[(-w * .92, 0, foot)], np.column_stack([-np.cos(a) * w * 1.04, 0 * a, foot + h * .52 + np.sin(a) * h * .42])]); left[-1] = (0, 0, top); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])
    def feather(self, a, b, w, row='bone', t=.7): a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; s = np.cross(d, (0, 1, 0)); s = s / max(np.linalg.norm(s), 1e-6) * w; y = np.array((0, .1 * w + .02, 0)); V = [a, a + d * .45 + s, b, a + d * .55 - s, a + d * .5 + y, a + d * .5 - y]; return Mesh(V, [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)], (t - .25, t, t + .2, t, t - .05, t - .1), row, flat=True)
    def wing(self, s, k=1.):  # spread to one side, from the shoulder at 0
        m = rib(curve((0, 0, 0), (s * .5 * k, 0, .62 * k), (s * 1.1 * k, 0, .5 * k), 6), np.linspace(.2, .08, 6) * k, np.linspace(.16, .08, 6) * k, 'trim', .55)
        for i in range(7): t = i / 6; p = np.array((s * (.12 + .98 * t), .0, .12 + .5 * math.sin(t * 2.2 + .3))) * k; m = m + self.feather(p, p + np.array((s * (.12 + .75 * t), .05, -.75 + .62 * t)) * k * (.86 + .3 * t), .17 * k, 'bone', .66 + .04 * (i % 2)) + self.feather(p + (0, .03 * k, 0), p + np.array((s * (.06 + .4 * t), .1, -.42 + .34 * t)) * k * .85, .15 * k, 'cloth' if i % 2 else 'glow', .6)
        return m
    def orn(self, p, d, s):  # a curl of wind
        p, d = np.asarray(p, float), np.asarray(d, float); t = np.linspace(0, 1, 11); a = -1.2 + t * 6.2; r = s * (.34 - .27 * t); c = p + d * s * .22 + up * s * .62; q = c + np.outer(np.cos(a) * r, d) + np.outer(np.sin(a) * r, up); q = np.vstack([p, q]); return sweep(q, s * np.r_[.09, np.linspace(.1, .025, 11)], 5, np.r_[.35, np.linspace(.45, .85, 11)], 'trim', flat=True)
    def drop(self, p, s): p = np.asarray(p, float); return self.feather(p, p - up * s, s * .2, 'bone') + ball(p, s * .12, 'trim', .6, 3, 5)
    def fin(self, p, s): return lathe([(s * .1, 0), (s * .22, s * .2), (s * .2, s * .42), (s * .05, s * .68), (0, s)], 8, 'cloth', .5, p, False)
    def roof(self, R):
        k = np.array([(1, 0), (1.12, .16), (1.1, .34), (.92, .54), (.6, .72), (.3, .86), (.12, 1.04), (.04, 1.3)]) * (R, 7.6); m = lathe(k, 16, 'cloth', .44, star=.07, tones=np.linspace(.28, .74, 8)) + lathe([(R, -.2), (R * 1.14, .05), (R * 1.14, .4), (R, .6)], 16, 'trim', .52)
        if self.plain: return m
        m = m + ball((0, 0, 10.2), .5, 'trim', .6, 5, 8) + lathe([(.12, 10), (.1, 14)], 6, 'trim', .5)
        for i in range(4): d = turn(0, 90 * i + 20, 0); m = m + (self.feather((0, .3, .3), (0, .3, 3.6), .6, 'bone', .7) + rib([(0, .24, 0), (0, .24, 3.4)], .14, .12, 'metal', .5)).move(d, (0, 0, 12.6))
        return m + ball((0, .3, 12.6), .42, 'glow', .7, 5, 8)
    def emblem(self): t = np.linspace(0, 1, 14); a = t * 9; r = .42 - .36 * t; return self.wing(1, .62).move(None, (.18, 0, -.06)) + self.wing(-1, .62).move(None, (-.18, 0, -.06)) + sweep(np.column_stack([np.cos(a) * r, 0 * t + .16, np.sin(a) * r]), .075 - .045 * t, 5, .5 + .3 * t, 'glow', flat=True)
    def gate_head(self): return self.emblem().move(None, (0, 0, 16.4), (8.6, 7, 8.6)) + lathe([(1.6, 0), (1.2, .8), (.5, 1.4), (.4, 5)], 8, 'trim', .5, (0, 0, 19.4)) + ball((0, 0, 24.6), .9, 'glow', .7, 6, 10)
    def jewel(self):
        m = ball((0, 0, 0), .95, 'glow', .65, 8, 12)
        for i in range(3): t = np.linspace(0, 1, 14); a = i * 2.094 + t * 5; r = 1.9 * np.sin(t * pi * .92 + .12); m = m + sweep(np.column_stack([np.cos(a) * r, np.sin(a) * r, -2.4 + 4.9 * t]), .24 * np.sin(t * pi * .9 + .1) + .01, 5, .45 + .4 * t, 'cloth' if i % 2 else 'bone', flat=True)
        return m
    def tank(self, h):  # a small windmill
        m = lathe([(1.1, 0), (1.2, .3), (.8, h - 1.6), (.9, h - 1.4)], 8, 'wall', .5) + lathe([(1.05, h - 1.5), (.8, h - .6), (0, h + .2)], 8, 'cloth', .5) + ball((0, .95, h - 1.2), .26, 'trim', .6, 4, 6)
        for i in range(4): m = m + (rib([(0, 0, 0), (0, 0, 2.4)], .1, .1, 'metal', .5) + self.feather((.2, 0, .4), (.2, 0, 2.6), .36, 'bone', .7)).move(turn(0, 90 * i + 45, 0), (0, 1.05, h - 1.2))
        return m
    def fire(self): return lathe([(3.1, 0), (3.2, .5), (2.2, 1), (1, 1.6), (.9, 3.4), (2, 4.4), (2.8, 5.4), (2.4, 5.4)], 12, 'wall', .52) + lathe([(2.2, 5.3), (2.2, 5.48)], 12, 'glow', .7) + total([self.orn(d * 2. + up * 1.2, d, 5.) for d in ring_dirs(4)]) + rib(loop(2.85, 5.3, 20), .3, .3, 'trim', .55, True, up=(0, 0, 1))
    def tree(self): m, tips = limbs(11, 'wood', 6.6, .85, (-.32, 0, .95), 2, .7, .12); return m + total([clump(t + (.9, 0, .3), 2., 'cloth' if i % 3 else 'glow', i, 20, .55, 1.5) for i, t in enumerate(tips)]) + bed()
    def weapon(self): c = np.vstack([curve((0, 2.2, .4), (2., 2.2, 3.2), (.5, 2.2, 6), 7), curve((.5, 2.2, 6), (2., 2.2, 8.8), (0, 2.2, 11.6), 7)[1:]]); return rib(c, .3, .34, 'trim', .55) + rib([(0, 2.2, .5), (0, 2.2, 11.5)], .07, .07, 'glow', .8) + self.wing(-1, .9).move(None, (.4, 2.3, 6))
    def helm(self): return total([self.wing(s, 1.3).move(turn(0, -s * 50, 0), (s * .8, .1, 11)) for s in (-1, 1)])


class Water(Look):
    """A palace from the bottom of the sea: shells for roofs, corals, pearls, waves that stand still."""
    n, round_top = 8, True
    tones = {'wall': ramp('28587c', '6c9cb4', 'b4d6dc', 'ffffff'), 'dark': ramp('08203c', '144674', '3c7ca8', 'a8dcec'), 'metal': ramp('1c4460', '4a7c98', '92c0d0', 'f0ffff'), 'trim': ramp('84503c', 'd08c6c', 'f8c8a4', 'fff6e4'), 'glow': ramp('0650b8', '0c98ec', '5ce0ff', 'f0ffff'), 'bone': ramp('a86c84', 'e4a8b4', 'fcdcdc', 'ffffff'), 'cloth': ramp('062c74', '0c62b8', '2ea6e4', 'b4f0ff'), 'wood': ramp('8c2c44', 'dc5464', 'fc9488', 'ffe0d0')}
    def arch(self, w, foot, top, n=6): h = top - foot; a = np.linspace(0, pi / 2, n + 1); left = np.vstack([[(-w, 0, foot)], np.column_stack([-np.cos(a) * w, 0 * a, foot + h * .35 + np.sin(a) * h * .65])]); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])
    def orn(self, p, d, s):  # a wave that breaks
        p, d = np.asarray(p, float), np.asarray(d, float); q = lambda a, b: p + d * s * a + up * s * b; m = sweep(np.array([q(-.05, 0), q(.02, .3), q(.1, .58), q(.26, .82), q(.48, .9), q(.62, .76), q(.58, .62)]), s * np.array((.15, .15, .13, .11, .085, .05, 0)), 5, (.3, .4, .5, .6, .72, .85, .95), 'cloth', flat=True)
        return m + ball(q(.45, .62), s * .08, 'bone', .75, 4, 6) + sweep(np.array([q(.1, .0), q(.2, .24), q(.36, .4), q(.46, .3)]), s * np.array((.09, .08, .05, 0)), 4, (.5, .6, .75, .9), 'glow', flat=True)
    def drop(self, p, s): p = np.asarray(p, float); return lathe([(0, -s), (s * .2, -s * .78), (s * .22, -s * .62), (s * .1, -s * .3), (s * .03, 0)], 7, 'glow', .6, p, False)
    def fin(self, p, s): p = np.asarray(p, float); return lathe([(s * .2, 0), (s * .1, s * .2), (s * .22, s * .4)], 7, 'trim', .52, p) + ball(p + up * s * .62, s * .27, 'bone', .75, 5, 8)
    def shell(self, R, H, n=9, row='trim', b=.5):  # a scallop that stands and looks forward, its hinge at 0
        m = None; A = np.linspace(-1.12, 1.12, n)
        for i, a in enumerate(A):
            tip = np.array((math.sin(a) * R, 0, math.cos(a) * H)); w = R * 2.3 / n; s = np.array((math.cos(a), 0, -math.sin(a) * H / R)) * w * .5; y = np.array((0, w * .5, 0)); V = [(0, 0, 0), tip * .62 - s * .72, tip * .62 + y * 1.3, tip * .62 + s * .72, tip * .94 - s, tip * .94 + y, tip * .94 + s, tip * 1.03, tip * .62 - y * .5, tip * .94 - y * .5]; F = [(0, 2, 1), (0, 3, 2), (1, 2, 5), (1, 5, 4), (2, 3, 6), (2, 6, 5), (4, 5, 7), (5, 6, 7), (0, 1, 8), (0, 8, 3), (1, 4, 9), (1, 9, 8), (8, 9, 6), (8, 6, 3), (4, 7, 9), (7, 6, 9)]
            t = b + .05 * (i % 2); p = Mesh(V, F, (t - .3, t - .06, t + .1, t - .06, t + .1, t + .3, t + .1, t + .4, t - .2, t), row, flat=True); m = p if m is None else m + p
        a_, b_, c_ = m.v[m.f].transpose(1, 0, 2); return m
    def roof(self, R):  # a ribbed shell that winds up to a point
        m = lathe([(R, -.1), (R * 1.12, .15), (R * 1.12, .5), (R, .8)], 16, 'trim', .52)
        k = np.linspace(0, 1, 8); m = m + lathe(np.column_stack([R * np.cos(k * 1.42) ** .8 * 1.02, k * 9 + .5]), 18, 'cloth', .44, star=.12, tones=.26 + .5 * k); t = np.linspace(0, 1, 26); a = t * 15; r = R * np.cos(t * 1.42) ** .8 * 1.05
        m = m + sweep(np.column_stack([np.cos(a) * r, np.sin(a) * r, t * 9 + .6]), .34 - .2 * t, 5, .5 + .3 * t, 'trim', flat=True); return m if self.plain else m + lathe([(.9, 9), (.5, 9.8), (.3, 11)], 8, 'trim', .5) + ball((0, 0, 12), 1.05, 'bone', .75, 7, 12)
    def emblem(self): return self.shell(1., 1.05, 7).move(None, (0, 0, -.55)) + ball((0, .3, -.3), .27, 'bone', .8, 5, 8) + lathe([(.3, -.62), (.4, -.5), (.25, -.42)], 6, 'trim', .5)
    def gate_head(self): return self.shell(7., 9.4, 13).move(None, (0, -.4, 13.6)) + ball((0, 1.6, 15.8), 1.7, 'bone', .8, 9, 14) + total([self.orn(np.array((s * 5.4, 0, 13.4)), np.array((s, 0, 0)), 5.6) for s in (-1, 1)])
    def jewel(self): return lathe([(0, -2.2), (.8, -1.9), (1.25, -1.2), (1.3, -.5), (.9, .6), (.35, 1.8), (0, 2.7)], 14, 'glow', .5, flat=False, tones=(.3, .4, .5, .55, .66, .8, .95)) + rib(loop(1.62, -.8, 18), .16, .16, 'trim', .55, True, up=(0, 0, 1)) + total([ball(d * 1.62 - up * .8, .28, 'bone', .8, 4, 7) for d in ring_dirs(6)])
    def tank(self, h): return lathe([(1.2, 0), (1.3, .4), (.8, .8), (.8, 1.1)], 10, 'trim', .5) + lathe([(.7, 1), (1.15, 1.8), (1.25, h * .5), (1., h - 1.4), (.5, h - .7)], 12, 'glow', .5, flat=False) + lathe([(.6, h - .9), (.75, h - .6), (.4, h - .2), (.4, h + .3)], 8, 'trim', .52) + total([ball((.5 * math.cos(i * 2), 1.0 + .1 * i, 2 + i * .8), .2, 'bone', .85, 3, 5) for i in range(3)])
    def fire(self): return stone_ring(3, 8, 'trim', .5) + total([self.shell(2.6, 5., 7, 'bone', .55).move(turn(-14, 0, deg(d) - 90), d * 1.7 + up * .4) for d in ring_dirs(4, .5)]) + lathe([(1.4, 0), (1.2, 3), (2.2, 4.8), (1.9, 4.8)], 10, 'wall', .5) + lathe([(1.75, 4.7), (1.75, 4.88)], 10, 'glow', .7)
    def tree(self):  # a coral
        m, tips = limbs(3, 'wood', 4.6, 1., (0, 0, 1), 2, .62, .55, (7, 6, 5)); r = np.random.default_rng(2)
        for t in tips:
            for _ in range(2): q = t + np.array((r.uniform(-1.3, 1.3), r.uniform(-1.3, 1.3), r.uniform(1., 2.4))); m = m + sweep([t - up * .3, (t + q) / 2 + r.normal(0, .15, 3), q], (.26, .3, .22), 5, (.5, .62, .8), 'wood', flat=True) + ball(q, .34, 'wood', .8, 4, 6)
        return m + bed('trim', 'bone') + self.shell(1.5, 1.6, 7, 'bone', .55).move(turn(-30, 0, 20), (1.6, 2.2, .6)) + total([ball((math.cos(a) * 2.4, math.sin(a) * 2.4, .9), .4, 'glow', .7, 4, 6) for a in (2.4, 3.6, 5.4)])
    def weapon(self): return rib([(0, 2.2, .2), (0, 2.2, 9.6)], .3, .3, 'metal', .5) + slab((3, .4, .4), (0, 2.2, 9.4), 'trim', .55, .1) + total([rib([(x, 2.2, 9.5), (x, 2.2, 12)], .28, .28, 'trim', .55) + lathe([(.5, 11.7), (.16, 12.4), (0, 13.6)], 4, 'trim', .7, (x, 2.2, 0)) for x in (-1.35, 0, 1.35)])
    def helm(self): return self.shell(1.4, 1.9, 7).move(None, (0, .2, 11.6)) + total([self.shell(.9, 1.2, 5, 'cloth').move(turn(0, s * 70, 0), (s * .9, .1, 10.9)) for s in (-1, 1)])


class Poison(Look):
    """A witches' swamp: crooked houses under mushroom caps, thorns, flasks that bubble, snakes round the gate."""
    n, round_top = 8, True
    tones = {'wall': ramp('403844', '7c7468', 'b4ac8c', 'f0ecc8'), 'dark': ramp('1c1426', '40304c', '705c78', 'b8a4bc'), 'metal': ramp('24301c', '4c6034', '88a058', 'd8ecA0'), 'trim': ramp('2c4c14', '5c9420', 'a4dc3c', 'f0ffb4'), 'glow': ramp('3c7c04', '7cd00c', 'c4fc4c', 'faffdc'), 'bone': ramp('8c7c6c', 'c8bc9c', 'f0e8cc', 'ffffff'), 'cloth': ramp('32104c', '6c2c94', 'a85cd0', 'ecc4ff'), 'wood': ramp('241a1c', '4c3a34', '7c6452', 'b8a080')}
    def arch(self, w, foot, top, n=6): h = top - foot; left = np.vstack([curve((-w * (.86 if w < 4 else 1), 0, foot), (-w * (1.3 if w < 4 else 1.08), 0, foot + h * .4), (-w * .74, 0, foot + h * .72), n), curve((-w * .74, 0, foot + h * .72), (-w * .3, 0, foot + h * .98), (0, 0, top), 4)[1:]]); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])
    def body(self, r, h, row='wall', b=.38): return lathe([(r * 1.12, 0), (r * .98, h * .12), (r * .92, h * .45), (r * .98, h * .8), (r * 1.08, h)], 12, row, b, start=.5)
    def orn(self, p, d, s): p, d = np.asarray(p, float), np.asarray(d, float); q = lambda a, b: p + d * s * a + up * s * b; k = np.linspace(0, 1, 9); return sweep(np.vstack([curve(q(0, 0), q(.5, .1), q(.4, .5), 5), curve(q(.4, .5), q(.3, .86), q(.62, 1.), 5)[1:]]), s * .1 * (1 - k) ** .7 + .004, 5, .25 + .6 * k, 'trim', flat=True) + total([fang(q(a, b), s * .16, s * .035, 'bone', (d[0] * s * .16, d[1] * s * .16)).move(None, up * s * .1) for a, b in ((.3, .2), (.42, .46))])
    def drop(self, p, s): p = np.asarray(p, float); return lathe([(0, -s), (s * .17, -s * .84), (s * .19, -s * .7), (s * .07, -s * .4), (s * .16, 0)], 6, 'glow', .55, p, False)
    def cap(self, R, H, at=(0, 0, 0), seed=1, row='cloth'):  # of a mushroom, its edge at 0
        k = np.linspace(0, 1, 6); m = lathe(np.column_stack([R * np.cos(k * pi / 2) ** .7 + .001, H * np.sin(k * pi / 2) ** 1.1]), 14, row, .44, flat=False, tones=.3 + .34 * k) + lathe([(R * .4, .1), (R * .96, -.05 * H), (R, 0)], 14, 'bone', .4, star=.05); r = np.random.default_rng(seed)
        for i in range(8): a, t = i * 2.4, .16 + .72 * ((i * .37) % 1); q = np.array((R * math.cos(t * pi / 2) ** .7 * math.cos(a), R * math.cos(t * pi / 2) ** .7 * math.sin(a), H * math.sin(t * pi / 2) ** 1.1)); m = m + ball(q, np.array((1, 1, .7)) * R * r.uniform(.1, .17), 'bone' if i % 3 else 'glow', .75, 4, 7)
        return m.move(None, at)
    def fin(self, p, s): p = np.asarray(p, float); return lathe([(s * .12, 0), (s * .08, s * .6)], 6, 'bone', .5, p) + lathe([(s * .3, s * .5), (s * .3, s * .58), (s * .2, s * .82), (0, s)], 8, 'cloth', .55, p, False)
    def roof(self, R): return self.cap(R * 1.42, 5., (0, 0, -.3), 1) + lathe([(1.4, 4.2), (1, 6), (.9, 7.4)], 8, 'bone', .5, (.5, 0, 0)) + self.cap(R * .66, 3., (.6, 0, 7.2), 2) if self.plain else self.cap(R * 1.42, 5., (0, 0, -.3), 1) + lathe([(1.4, 4.2), (1, 6), (.9, 7.4)], 8, 'bone', .5, (.5, 0, 0)) + self.cap(R * .66, 3., (.6, 0, 7.2), 2) + self.orn(np.array((.6, 0, 9.6)), np.array((-.4, 0, 0)), 4.6)
    def viper(self, count=420): return dragon_head(count, 'metal', 'bone', 'glow')
    def emblem(self): return self.cap(.86, .74, (0, 0, .02), 3) .move(turn(-24, 0, 0)) + lathe([(.4, -.7), (.32, -.3), (.36, .1)], 9, 'bone', .55) + total([ball((s * .2, .32, -.18), .1, 'dark', .2, 4, 6) for s in (-1, 1)])
    def small(self): a = np.linspace(0, pi, 9); return filled(np.vstack([np.column_stack([np.cos(a) * .88, np.sin(a) * .8 + .02]), [(-.6, -.12), (.6, -.12)]]), -.14, .16, 'cloth', .5) + filled(np.array([(-.3, -.75), (.3, -.75), (.24, -.1), (-.24, -.1)]), -.1, .1, 'bone', .6) + total([filled(np.column_stack([np.cos(a * 2)[:-1] * r + x, np.sin(a * 2)[:-1] * r + z]), .14, .22, 'bone', .75) for x, z, r in ((0, .5, .16), (-.46, .22, .12), (.44, .24, .14))])
    def gate_head(self):  # two snakes over the way, between them a drop of their poison
        m = self.jewel().move(None, (0, 1.2, 16.6), 1.3)
        for s in (-1, 1):
            t = np.linspace(0, 1, 30); a = t * 11; k = smooth(.62, 1, t); x = s * (10.9 + np.cos(a) * 2.8 * (1 - k)) * (1 - k * .6); y = np.sin(a) * 3. * (1 - k) + k * .8; z = 1. + t * 14.5 + k * 3.6; m = m + sweep(np.column_stack([x, y, z]), np.r_[np.linspace(.25, .95, 8), np.full(18, .95), np.linspace(.95, 1.1, 4)], 8, .42 + .14 * (np.arange(30) % 2), 'metal', flat=True) + self.viper(900).move(turn(-12, 0, -s * 14), (s * 4.0, 1.6, 18.2), .2)
        return m
    def jewel(self): return ball((0, 0, -.3), (1.5, 1.5, 1.7), 'glow', .5, 9, 14) + total([ball(np.array((math.cos(i * 2.4), math.sin(i * 2.4), 0)) * (1. - .12 * i) + up * (.7 + .24 * i), .52 - .05 * i, 'trim', .65, 5, 8) for i in range(6)])
    def tank(self, h): return lathe([(1.2, 0), (1.3, .3), (.7, .7)], 8, 'wood', .46) + lathe([(.5, .6), (1.2, 1.4), (1.3, 2.4), (.7, 3.6), (.4, 4.2), (.4, h)], 12, 'glow', .45, flat=False) + lathe([(.42, h - .3), (.62, h - .15), (.62, h + .1), (.4, h + .2)], 8, 'wood', .5) + total([ball((.55 * math.cos(i * 2.1), .95, 1.7 + i * .5), .2, 'bone', .85, 3, 5) for i in range(3)])
    def fire(self): return lathe([(1.6, .9), (2.8, 1.8), (3.2, 3.2), (2.8, 4.6), (2.5, 5), (2.9, 5.4), (2.9, 5.7), (2.4, 5.7)], 14, 'dark', .44) + lathe([(2.25, 5.6), (2.25, 5.78)], 14, 'glow', .6) + total([ball(d * (1. + .4 * (i % 2)) + up * 5.75, .4 + .14 * (i % 3), 'glow', .7, 4, 7) for i, d in enumerate(ring_dirs(6))]) + total([horn(d * 2.4 + up * 2.2, d * 3.8 + up * 1.4, d * 3. - up * .1, .42, 'metal', 5, 6) for d in ring_dirs(3)]) + rib(loop(2.95, 5.5, 18), .3, .3, 'trim', .5, True, up=(0, 0, 1)) + total([self.cap(.7, .6, d * 3.3 + up * .8, i) + lathe([(.24, 0), (.2, .9)], 6, 'bone', .5, d * 3.3) for i, d in enumerate(ring_dirs(3, .5))])
    def tree(self):
        m = bed('dark', 'metal')
        for i, (x, y, h, r, l) in enumerate(((.2, -.3, 10.4, 4.6, .6), (2.4, 1.2, 5.6, 2.5, .9), (-2.2, .9, 4., 2., -.8))): c = curve((x, y, 0), (x - l, y, h * .5), (x + l * .6, y, h), 7); m = m + sweep(c, np.linspace(r * .24, r * .15, 7), 9, np.linspace(.36, .6, 7), 'bone') + self.cap(r, r * .74, c[-1] - up * .3, i + 1) + lathe([(r * .16, -.2), (r * .34, .0), (r * .16, .12)], 9, 'bone', .7, c[4])
        return m
    def weapon(self): k = curve((0, 2.2, .2), (.7, 2.2, 5), (0, 2.2, 10), 7); return sweep(k, np.linspace(.2, .28, 7), 6, .45, 'wood', flat=True) + self.orn(k[-1], np.array((.5, 0, 0)), 2.2) + self.orn(k[-1], np.array((-.5, 0, 0)), 2.2) + ball((0, 2.2, 11.2), .72, 'glow', .65, 6, 9)
    def helm(self): return self.cap(2., 1.6, (0, .1, 11.5), 4)


class Earth(Look):
    """A temple in the canyon: great cut blocks in steps, tusks of stone, faces of the old ones, green on every ledge."""
    square = True
    tones = {'wall': ramp('5c3420', 'a86c40', 'dca468', 'ffe8bc'), 'dark': ramp('2c1812', '5c3824', '926240', 'd4a478'), 'metal': ramp('3c2c20', '745a40', 'b09470', 'ecdcb8'), 'trim': ramp('0c5450', '189484', '58d0b0', 'd8ffec'), 'glow': ramp('a84c04', 'f0900c', 'ffcc4c', 'fffadc'), 'bone': ramp('846444', 'c4a078', 'ecd4ac', 'fffcec'), 'cloth': ramp('284c14', '4c8424', '88bc3c', 'd8f090'), 'wood': ramp('2c1a12', '5c3a26', '946442', 'd0a274')}
    def arch(self, w, foot, top, n=6): h = top - foot; left = np.array([(-w, 0, foot), (-w, 0, foot + h * .3), (-w, 0, foot + h * .6), (-w * .72, 0, foot + h * .62), (-w * .7, 0, foot + h * .82), (-w * .42, 0, foot + h * .84), (-w * .4, 0, top), (0, 0, top)], float); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])
    def body(self, r, h, row='wall', b=.38):  # courses of blocks, each a little out of line
        n = max(int(round(h / 2.4)), 1); out = [slab((2 * r * k, 2 * r * k, h / n + .02), (0, 0, i * h / n), row, b + .05 * (i % 2), min(.24, h / n * .2), turn(0, 0, (i * 37 % 7 - 3) * .5)) for i in range(n) for k in [1.05 - .05 * (i % 2)]]; return total(out)
    def orn(self, p, d, s): p, d = np.asarray(p, float), np.asarray(d, float); return horn(p, p + d * s * .62 + up * s * .2, p + d * s * .34 + up * s, s * .13, 'bone', 5, 7, .05) + lathe([(s * .15, -s * .04), (s * .19, 0), (s * .15, s * .05)], 6, 'trim', .55, p + d * s * .2 + up * s * .2)
    def drop(self, p, s): p = np.asarray(p, float); r = np.random.default_rng(int(abs(p[0]) * 10) + 1); return leaves(p - up * np.linspace(0, s, 7)[:, None] + r.normal(0, .1, (7, 3)), .5, 3, 'cloth', .52)
    def fin(self, p, s): return slab((s * .42, s * .42, s * .5), p, 'wall', .5, s * .06) + slab((s * .54, s * .54, s * .16), np.asarray(p) + up * s * .5, 'trim', .5, s * .04) + slab((s * .3, s * .3, s * .3), np.asarray(p) + up * s * .66, 'bone', .55, s * .06)
    def roof(self, R):
        m = None; z = 0
        for i, k in enumerate((1.12, .9, .68, .46)): w = 2 * R * k * .76; p = slab((w, w, 2.1), (0, 0, z), 'wall', .42 + .03 * i, .3, taper=.92) + slab((w * 1.05, w * 1.05, .45), (0, 0, z + 2.), 'trim' if i % 2 else 'dark', .48, .14); r = np.random.default_rng(i); p = p if self.plain else p + total([leaves(d * w * .66 + up * (z + 2.4) + r.normal(0, .3, (6, 3)) * (1, 1, .5), .9, i * 5 + j, 'cloth', .5) for j, d in enumerate(ring_dirs(4, .5))]); m = p if m is None else m + p; z += 2.45
        if self.plain: return m
        return m + self.jewel().move(None, (0, 0, z + 1.9), .7) + total([self.orn(d * R * .32 + up * z, d, 4.4) for d in ring_dirs(4, .5)])
    def emblem(self):  # a face cut into a block
        m = slab((1.7, .3, 1.7), (0, 0, -.85), 'wall', .46, .1) + slab((1.8, .36, .2), (0, .06, .7), 'trim', .5, .05) + slab((.26, .36, .56), (0, .2, -.18), 'bone', .5, .08) + slab((1., .2, .3), (0, .14, -.66), 'dark', .3, .05) + slab((1.3, .3, .2), (0, .22, .32), 'bone', .46, .06)
        return m + total([slab((.4, .16, .24), (s * .42, .16, .04), 'glow', .65, .03) + slab((.18, .2, .24), (s * .2, .22, -.62), 'bone', .7, .04) for s in (-1, 1)])
    def gate_head(self):  # the head of a stone giant
        c = Clay((-6.4, -3.4, -.4), (6.4, 5.2, 10.6), .22); c.box((0, 0, 5.4), (5, 3, 4.6), .8, k=.3).box((0, 2.6, 7.2), (5, 1.6, .9), .5, k=.5).box((0, 3., 4.6), (1.1, 1.5, 1.7), .4, k=.4).box((0, 2.2, 1.6), (4.2, 1.8, 1.5), .6, k=.5)
        for s in (-1, 1): c.box((s * 4.9, .4, 4.4), (1.1, 1.6, 2.2), .4, k=.4).box((s * 2.7, 3.4, 5.4), (1.3, 1.3, .7), .2, k=.2, cut=True).box((s * 3.9, 2.4, 3.2), (1., 1.4, 1.), .4, k=.5)
        c.box((0, 4.1, 2.), (2.9, .9, .4), .1, k=.15, cut=True); m = c.mesh(2400, 'wall', lambda v, h: np.clip(.12 + .5 * h + .02 * v[:, 2] + .04 * waves(v, 3), .04, .95)).split(.04)
        for s in (-1, 1): m = m + slab((2, .6, 1.), (s * 2.7, 2.5, 4.9), 'glow', .66, .1) + horn((s * 2.4, 3.4, 1.6), (s * 3.2, 5, 1.4), (s * 2.9, 5, 4.2), .55, 'bone', 6, 7) + horn((s * 4.4, 0, 8.6), (s * 10, .6, 8.8), (s * 9, 1.6, 15), 1.3, 'bone', 7, 11) + rib([(s * 5.4, 1.4, 6.6), (s * 3, 4.3, 6.2)], .3, .2, 'trim', .6)
        return (m + leaves(np.random.default_rng(1).uniform((-4.6, -2.6, 9.9), (4.6, 2.6, 10.6), (60, 3)), 1.3, 2, 'cloth', .5)).move(None, (0, 0, 12.6))
    def jewel(self): return gem([(-1.9, 0, 0, 5), (-1.3, 1.1, 0, 5), (.5, 1.35, .5, 5), (1.6, .8, 0, 5), (2.1, 0, 0, 5)], 6, lift=.06) + total([gem([(-.6, .3, 0, 4), (.5, .42, 0, 4), (1.2, 0, 0, 4)], i, 'trim' if i % 2 else 'glow', .06).move(turn(0, 0, deg(d)) @ turn(0, 64, 0), d * 1.) for i, d in enumerate(ring_dirs(5))])
    def tank(self, h): return total([slab((2.3 - .16 * i, 2.3 - .16 * i, h / 4), (0, 0, i * h / 4), 'wall' if i % 2 else 'dark', .48, .2, turn(0, 0, 9 * (i % 2))) for i in range(4)]) + self.jewel().move(None, (0, 0, h + .6), .42) + slab((.9, .2, .9), (0, 1.12, h * .55), 'glow', .55, .06) + leaves(np.random.default_rng(4).uniform((-1, .8, h * .3), (1, 1.2, h), (10, 3)), .6, 5)
    def fire(self): return stone_ring(3.1, 9, 'dark') + total([slab((k, k, 1.3), (0, 0, z), 'wall', .44 + .04 * i, .25, turn(0, 0, 10 * (i % 2))) for i, (k, z) in enumerate(((4.4, 0), (3.6, 1.3), (3., 2.6)))]) + slab((5.2, 5.2, 1.), (0, 0, 3.9), 'dark', .5, .3) + slab((4.2, 4.2, .2), (0, 0, 4.85), 'glow', .6, .05) + total([self.orn(d * 2.8 + up * 4.4, d, 3.6) for d in ring_dirs(4, .5)]) + total([self.emblem().move(turn(0, 0, 90 * i), turn(0, 0, 90 * i) @ (0, 1.85, 2.2), 1.1) for i in range(4)])
    def tree(self): m, tips = limbs(8, 'wood', 6.4, .95, (.18, 0, .98), 2, .95, .2); return m + total([clump(t + up * .3, 2.6, 'cloth', i, 24, .42, 1.3) for i, t in enumerate(tips)]) + bed('wall', 'cloth')
    def weapon(self): return rib([(0, 2.2, .2), (0, 2.2, 9)], .34, .34, 'wood', .5) + slab((3.8, 1.7, 2.1), (0, 2.2, 8.6), 'dark', .5, .3) + slab((.7, 1.9, 2.3), (0, 2.2, 8.5), 'trim', .55, .15) + total([slab((.3, 1.2, 1.4), (s * 1.95, 2.2, 8.95), 'glow', .6, .1) for s in (-1, 1)])


class Bolt(Look):
    """The forge of the storm: dark violet steel, coils, and only the lightning is yellow."""
    square = True
    tones = {'wall': ramp('28244c', '5c589c', '9c9cd4', 'ececff'), 'dark': ramp('0c0a20', '26224a', '4c4880', '9c98cc'), 'metal': ramp('1c1c34', '4c4c74', '8c90b4', 'f0f4ff'), 'trim': ramp('7c4804', 'dc9c0c', 'ffdc3c', 'fffcd0'), 'glow': ramp('b87404', 'fcc40c', 'fff064', 'ffffff'), 'bone': ramp('5c3cb4', '9c78f4', 'd4bcff', 'ffffff'), 'cloth': ramp('24146c', '4c34b4', '8468ec', 'd8ccff'), 'wood': ramp('1c1a2c', '3c3a54', '6c6a88', 'b4b2cc')}
    def arch(self, w, foot, top, n=6): h = top - foot; left = np.array([(-w, 0, foot), (-w, 0, foot + h * .35), (-w * .9, 0, foot + h * .6), (-w * .62, 0, foot + h * .7), (-w * .66, 0, foot + h * .84), (-w * .3, 0, foot + h * .9), (0, 0, top)], float); return np.vstack([left, (left * (-1, 1, 1))[::-1][1:]])
    def zig(self, a, b, w, flat=.4, row='trim', n=3):  # a flash as a solid piece
        a, b = np.asarray(a, float), np.asarray(b, float); d = b - a; L = np.linalg.norm(d); d /= L; s = np.cross(d, (0, 1, 0)) if abs(d[1]) < .9 else np.array((1., 0, 0)); s /= np.linalg.norm(s); y = np.cross(s, d) * w * flat; pts = []
        L_, R_ = [a + s * w * .7], [a - s * w * .7]
        for i in range(1, n): t = i / n; k = w * (1 - .5 * t); c = a + d * L * t; g = L / n * .22; L_ += [c + s * k * .1 + d * g * 0, c + s * k * 1.5 + d * g * .3]; R_ += [c - s * k * 1.5 - d * g * .3, c - s * k * .1]
        q = L_ + [b] + R_[::-1]; k = len(q); V = [p + y for p in q] + [p - y for p in q]; m = len(L_); T = np.linspace(.4, .9, m); F = []; P = lambda i, s_: i + (k if s_ else 0); T = np.r_[T, .95, T[::-1]]
        for s_ in (0, 1):
            for i in range(m - 1): F += [(P(i, s_), P(i + 1, s_), P(k - 2 - i, s_)), (P(i, s_), P(k - 2 - i, s_), P(k - 1 - i, s_))]
            F += [(P(m - 1, s_), P(m, s_), P(m + 1, s_))]
        for i in range(k): j = (i + 1) % k; F += [(i, j, j + k), (i, j + k, i + k)]
        M = Mesh(np.array(V), F, np.r_[T, T - .1], row, flat=True).split(); e1, e2, e3 = M.v[M.f].transpose(1, 0, 2); nn = np.cross(e2 - e1, e3 - e1); mid = (e1 + e2 + e3) / 3; t = np.clip((mid - a) @ d / L, 0, 1)[:, None]; bad = (nn * (mid - (a + d * L * t))).sum(1) < 0; M.f[bad] = M.f[bad][:, ::-1]; return M
    def orn(self, p, d, s): p, d = np.asarray(p, float), np.asarray(d, float); return self.zig(p, p + d * s * .5 + up * s * .95, s * .13)
    def drop(self, p, s): p = np.asarray(p, float); return self.zig(p, p - up * s, s * .16)
    def fin(self, p, s): return lathe([(s * .16, 0), (s * .1, s * .3), (s * .2, s * .34), (s * .1, s * .44), (s * .16, s * .5), (s * .06, s * .6)], 6, 'metal', .5, p) + ball(np.asarray(p) + up * s * .8, s * .2, 'glow', .75, 4, 7)
    def window(self, w, foot, top, y, pane='bone', b=.36, frame='metal'): return Look.window(self, w, foot, top, y, pane, b, frame)
    def band(self, r, z, h, row='metal', b=.5): return Look.band(self, r, z, h, row, b)
    def coil(self, r, h, n): return lathe([(r * .55, 0), (r * .4, h)], 8, 'dark', .4) + total([lathe([(r * .5, z - h / n * .22), (r * (1.05 - .4 * z / h), z), (r * .5, z + h / n * .22)], 12, 'bone' if i % 2 else 'metal', .5) for i, z in enumerate(np.linspace(h / n * .5, h - h / n * .5, n))])
    def roof(self, R):
        m = lathe([(R * 1.02, -.1), (R * .92, 1.6), (R * .62, 3.2), (R * .56, 3.8)], 4, 'cloth', .42, start=.5) + self.coil(R * .5, 7.4, 5).move(None, (0, 0, 3.4))
        if self.plain: return m
        m = m + ball((0, 0, 12.4), 1.5, 'metal', .55, 7, 12) + rib(loop(1.62, 12.4, 14), .3, .3, 'glow', .7, True, up=(0, 0, 1))
        return m + total([self.zig(d * R * .9 + up * .9, d * R * 1.0 + up * 6.4, .5) for d in ring_dirs(4, .5)]) + self.zig((0, 0, 13.4), (0, 0, 17.6), .5)
    def emblem(self): return gear(.95, .26, 10, 'metal', .5, .12) + self.zig((.3, .24, .86), (-.24, .24, -.95), .3, .5, 'glow')
    def gate_head(self): return gear(5.4, 1.5, 14, 'metal', .46, .2).move(None, (0, 0, 17.4)) + rib(upright(4.6, .8, 17.4, 24), .5, .5, 'trim', .55, True) + self.zig((1.7, 1.2, 25.4), (-1.6, 1.2, 10.4), 1.7, .5, 'glow') + total([self.coil(1., 5., 4).move(turn(0, s * 32, 0), (s * 4.6, 0, 20)) + ball((s * 7.4, 0, 24.6), .9, 'glow', .7, 5, 9) for s in (-1, 1)])
    def jewel(self): return self.zig((.6, 0, 2.7), (-.5, 0, -2.6), .85, .36, 'glow') + self.zig((0, .6, 2.), (0, -.5, -2.), .5, .6, 'trim').move(turn(0, 0, 30)) + rib(loop(1.6, n=18), .2, .2, 'bone', .6, True, up=(0, 0, 1)).move(turn(18, 0, 0))
    def tank(self, h): return slab((2.2, 2.2, .7), row='metal', b=.46, bevel=.2) + self.coil(1.15, h - 1.4, 5).move(None, (0, 0, .7)) + ball((0, 0, h - .3), .8, 'metal', .6, 6, 10) + rib(loop(.9, h - .3, 12), .2, .2, 'glow', .75, True, up=(0, 0, 1))
    def fire(self): return slab((5.6, 5.6, .9), row='dark', b=.42, bevel=.3) + slab((4.4, 4.4, .6), (0, 0, .9), 'metal', .46, .2) + self.coil(1.8, 3.2, 4).move(None, (0, 0, 1.4)) + lathe([(1, 4.4), (2.6, 5.2), (2.8, 5.7), (2.3, 5.7)], 8, 'metal', .5) + lathe([(2.1, 5.6), (2.1, 5.78)], 8, 'glow', .8) + total([self.zig(d * 2.7 + up * .9, d * 3.4 + up * 7.4, .55) for d in ring_dirs(4, .5)])
    def tree(self):  # split by a flash, sparks sit on its twigs
        m, tips = limbs(13, 'wood', 6., 1., (-.1, 0, .99), 2, .8, .2); return m + self.zig((.5, .5, 7.4), (.2, .75, .4), .4, .5, 'glow') + total([gem([(-.7, 0, 0, 4), (0, .45, 0, 4), (.9, 0, 0, 4)], i, 'glow' if i % 2 else 'bone', .15).move(turn(20 * i, 30, 0), t + np.array((.3 * k, .2, -.5 * k)), 1.15 - .2 * k) for i, t in enumerate(tips) for k in range(3)]) + bed('wall', 'dark')
    def weapon(self): return self.zig((0, 2.2, 12.4), (0, 2.2, .2), .7, .4, 'glow', 5) + slab((.9, .8, 1.4), (0, 2.2, 6.2), 'dark', .5, .15)


class Light(Look):
    """A cathedral of the dawn: ivory stone, slender golden spires, sun after sun, wings over the gate."""
    n = 8
    tones = {'wall': ramp('74604c', 'b09c80', 'dcccb0', 'fffaec'), 'dark': ramp('5c4630', 'a08460', 'd4bc94', 'fff4dc'), 'metal': ramp('8c7050', 'c4a878', 'ecdcb4', 'ffffff'), 'trim': ramp('8c4c04', 'dc9414', 'ffcc4c', 'fff8d0'), 'glow': ramp('e07c08', 'ffb82c', 'ffe48c', 'ffffff'), 'bone': ramp('b4a894', 'e4dccc', 'fcf8f0', 'ffffff'), 'cloth': ramp('9c5c10', 'e0a02c', 'ffd468', 'fff8d8'), 'wood': ramp('6c584c', 'a89484', 'dccec0', 'ffffff')}
    feather, wing = Wind.feather, None
    def orn(self, p, d, s):  # three golden feathers
        p, d = np.asarray(p, float), np.asarray(d, float); out = []
        for i, (a, b, k) in enumerate(((.2, 1., .1), (.44, .8, .09), (.6, .52, .075))): c = curve(p, p + d * s * a * 1.5 + up * s * b * .3, p + d * s * a + up * s * b, 6); out.append(sweep(c, s * k * np.array((.5, .9, 1, .8, .45, 0)), 4, .4 + .08 * i + np.linspace(0, .4, 6), 'trim' if i % 2 == 0 else 'bone', flat=True))
        return total(out)
    def drop(self, p, s): p = np.asarray(p, float); return gem([(-s, 0, 0, 5), (-s * .4, s * .16, 0, 5), (0, s * .05, 0, 5)], 2, 'trim', .1).move(None, p)
    def fin(self, p, s): return lathe([(s * .13, 0), (s * .2, s * .15), (s * .07, s * .3), (s * .07, s * .5)], 6, 'trim', .52, p) + gem([(-.22 * s, 0, 0, 6), (0, .16 * s, 0, 6), (.36 * s, 0, 0, 6)], 1, 'glow', .15).move(None, np.asarray(p) + up * s * .66)
    def roof(self, R):
        m = lathe([(R * 1.05, -.1), (R * 1.08, .5), (R * .7, 2.2), (R * .42, 6.4), (R * .2, 11), (.12, 16)], 8, 'bone', .5, tones=(.4, .55, .5, .6, .7, .8), start=.5) + total([rib([d * R * 1.06 + up * .5, d * R * .71 + up * 2.3, d * R * .43 + up * 6.4, d * R * .21 + up * 11, d * .16 + up * 16], .26, .26, 'trim', .55, up=np.cross(d, up)) for d in ring_dirs(8, .5)]) + ball((0, 0, 16.4), .55, 'trim', .65, 5, 8)
        m = m if self.plain else m + self.sun(1.5).move(None, (0, 0, 18.6)); return m + total([self.window(.55, 1.3, 3.6, R * .84, 'glow', .6).move(turn(0, 0, 90 * i)) for i in range(4)])
    def sun(self, k=1.): m = filled(star(12, .98, .56), -.09, .09, 'trim', .6) + rib(upright(.52, 0, 0, 16), .12, .3, 'trim', .66, True); return (m + ball((0, 0, 0), (.4, .24, .4), 'glow', .75, 6, 10)).move(None, size=k)
    def emblem(self): return self.sun()
    def gate_head(self): return self.sun(4.2).move(None, (0, 0, 18.6)) + rib(upright(5., 0, 18.6, 28), .34, .5, 'trim', .6, True) + total([Wind.wing(self, s, 7.4).move(None, (s * 2.4, -.5, 15.2)) for s in (-1, 1)])
    def jewel(self): return gem([(-2.6, 0, 0, 8), (0, 1.2, 0, 8), (2.7, 0, 0, 8)], 4, lift=.18) + rib(loop(1.9, n=20), .2, .2, 'trim', .62, True, up=(0, 0, 1)) + total([gem([(0, .22, 0, 4), (1., 0, 0, 4)], i, 'trim', .15).move(turn(0, 0, deg(d)) @ turn(0, 90, 0), d * 1.9) for i, d in enumerate(ring_dirs(8))])
    def tank(self, h): return slab((2.6, 1.8, .7), row='wall', b=.5, bevel=.2) + total([lathe([(.34, .6), (.34, k - .6), (.2, k - .4), (.34, k)], 8, 'trim', .55, (x, 0, 0)) + slab((.36, .1, .3), (x, .33, 1.6), 'dark', .2, .03) for x, k in ((-.95, h - 1.6), (-.32, h), (.32, h + .4), (.95, h - 1.))]) + slab((2.7, 1., .4), (0, 0, h * .5), 'wall', .54, .1)
    def fire(self): return lathe([(3.1, 0), (3.2, .5), (2.3, .9), (1.1, 1.5), (.9, 3.2), (1.3, 3.5), (2.4, 4.6), (2.8, 5.4), (2.4, 5.4)], 8, 'wall', .52) + lathe([(2.2, 5.3), (2.2, 5.48)], 8, 'glow', .8) + lathe([(2.7, 4.9), (3., 5.1), (3., 5.5), (2.7, 5.6)], 8, 'trim', .56) + total([self.orn(d * 2.2 + up * .8, d, 5.4) for d in ring_dirs(4)]) + total([self.sun(.9).move(turn(0, 0, 90 * i + 45), turn(0, 0, 90 * i + 45) @ (0, 1.2, 2.5)) for i in range(4)])
    def tree(self): m, tips = limbs(4, 'wood', 6., .85, (.05, 0, 1), 2, .8, .3); return m + total([clump(t + up * .3, 2.2, 'cloth', i, 22, .85, 1.1) for i, t in enumerate(tips)]) + bed('wall', 'metal')
    def weapon(self): return rib([(0, 2.2, .2), (0, 2.2, 10)], .28, .28, 'trim', .55) + self.sun(1.5).move(None, (0, 2.2, 11.4))
    def helm(self): return rib(loop(1.5, 13.2, 18, (0, 0, 0)), .2, .2, 'glow', .8, True, up=(0, 0, 1)) + self.orn((.9, .1, 11.2), (1, 0, 0), 2) + self.orn((-.9, .1, 11.2), (-1, 0, 0), 2)


class Void(Light):
    """The thief of powers took the cathedral of the light and put its sun out: blue stone, blue fire."""
    tones = {'wall': ramp('1c2648', '44588c', '8098c4', 'e0ecff'), 'dark': ramp('0a1024', '1e2c54', '445c90', '98b4dc'), 'metal': ramp('141c38', '3c5080', '7c98c4', 'e4f0ff'), 'trim': ramp('1c2c8c', '3868d8', '7cb4ff', 'ecf8ff'), 'glow': ramp('0c34d0', '2c88ff', '8cd8ff', 'ffffff'), 'bone': ramp('44588c', '88a0cc', 'c4d8f4', 'ffffff'), 'cloth': ramp('101c6c', '2448b4', '5c94f0', 'd0ecff'), 'wood': ramp('1c2444', '40507c', '7c90b8', 'd0def4')}


LOOKS = {'Fire': Fire, 'Ice': Ice, 'Atom': Atom, 'Wind': Wind, 'Water': Water, 'Poison': Poison, 'Earth': Earth, 'Bolt': Bolt, 'Light': Light, 'Void': Void}
PIECES = ['Booster', 'Ring', 'Column', 'Arcade', 'Wall', 'Rail', 'Eave', 'TowerBody', 'TowerTop', 'Gate', 'Crystal', 'MachineA', 'MachineB', 'MachineC', 'Rotor', 'Altar', 'Lantern', 'Hand', 'Tree', 'Bones', 'Guard', 'Throne', 'Vault', 'Chandelier', 'Plinth', 'Banner', 'Keep']
if __name__ == '__main__':
    import bpy
    OUT, DIR = sys.argv[1:3]; looks = sys.argv[3].split(',') if len(sys.argv) > 3 and sys.argv[3] else list(LOOKS); only = sys.argv[4].split(',') if len(sys.argv) > 4 else PIECES; bpy.ops.wm.read_factory_settings(use_empty=True); lines = []
    sculpt.ROWS['sun'] = ramp('7c4404', 'd8920c', 'ffd44c', 'fffce0'); sculpt.ORDER[:] = ROLES + ['sun', 'grey']
    for name in looks:
        look = LOOKS[name](); sculpt.ROWS.update(look.tones); picture = f'{DIR}/base_{name.lower()}.png'; palette(picture)
        for piece in only:
            m = getattr(look, piece)(); publish(name + piece, m, picture); mid, size = (m.v.min(0) + m.v.max(0)) / 2, np.ptp(m.v, axis=0)
            lines.append(f'\t{name}{piece} = {{ V({mid[0]:.2f}, {mid[2]:.2f}, {-mid[1]:.2f}), V({size[0]:.2f}, {size[2]:.2f}, {size[1]:.2f}) }},')
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True); print('\n'.join(lines))
