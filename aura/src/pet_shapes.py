"""The ten pets, one for each element, and their two eggs: round little anime animals. Every function gives back its pieces.
Pieces: Body, Head, LegFL/FR/BL/BR (L = +x), WingL, WingR, Tail, Float. pet_meshes.py makes the shapes for the game out of them."""
import math
import numpy as np
from pet_kit import *

def legs(col, col2, toe, x=.27, front=-.2, back=.34, top=.46, r=.17, foot=.2, four=True, claws=None, faces=260):
    out = []
    for name, sx, y in (('LegFL', 1, front), ('LegFR', -1, front), ('LegBL', 1, back), ('LegBR', -1, back)) if four else (('LegFL', 1, front), ('LegFR', -1, front)):
        p = Piece(name, (sx * x, y, top), faces); p.add(tube([(sx * x, y, top), (sx * x * 1.04, y, .16)], [r * 1.05, r]), col2, col).add(ell((sx * x * 1.05, y - .05, .12), (foot, foot * 1.2, .135)), toe, k=.05)
        if claws:
            for i in (-1, 0, 1): p.add(ell((sx * x * 1.05 + i * foot * .55, y - .05 - foot * (1.16 - .14 * abs(i)), .07), (.05, .06, .05)), claws, k=.015)
        out.append(p)
    return out
def belly(at, r, col): return spot(*at, r, col)
def bolt2d(cx, cz, k):
    P = np.array([(-.02, .5), (.26, .5), (.1, .12), (.3, .12), (-.14, -.5), (-.02, -.06), (-.24, -.06)]) * k + (cx, cz)
    f = plate(P, 9, soft=0)[0]; return lambda x, z: f(np.stack([x, x * 0, z], -1))[0]

def penguin():
    B, B2, W, O, S = '#1f5fd0', '#3f9bf5', '#ffffff', '#ffa01f', '#35e0e8'
    b = Piece('Body', faces=1300).add(ell((0, .02, .66), (.56, .5, .6)), B, B2)
    b.paint(belly((0, -.62, .56), (.43, .5, .52), W))
    b.add(tube([(.36 * math.cos(a), .02 + .34 * math.sin(a), 1.09 + .02 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 13)], [.115]), S, '#8ffcff', k=.02)
    b.add(tube([(.2, -.4, 1.08), (.3, -.58, .9), (.34, -.63, .68)], [.09, .11, .13], flat=.55, up=(0, 1, 0)), '#19b8d8', S, k=.03)
    b.add(ell((0, .5, .3), (.18, .2, .1), (30, 0, 0)), B, k=.1)
    h = Piece('Head', (0, 0, 1.1), 2000).add(ell((0, -.04, 1.72), (.8, .7, .68)), B, B2)
    h.paint(spot(.3, -.68, 1.68, (.44, .5, .47), W)).paint(spot(-.3, -.68, 1.68, (.44, .5, .47), W)).paint(spot(0, -.68, 1.42, (.5, .5, .3), W))
    h.add(ell((0, -.74, 1.56), (.17, .17, .085)), '#ff7a1a', O, k=.02)
    for x, l, a in ((0, .5, 0), (-.2, .34, -24), (.2, .34, 24)): h.add(cone((x, 0, 2.3), (x + l * math.sin(math.radians(a)), .06, 2.34 + l), .13, .015), '#5fd0ff', '#f2ffff', k=.03, glow=.45)
    h.paint(eyes(.35, 1.72, .165, .235, '#1a63d8', '#7df0ff', y=-.2)).paint(cheeks(.55, 1.47, y=-.2))
    w = [Piece('Wing' + n, (s * .47, 0, 1.0), 320).add(tube([(s * .47, 0, .98), (s * .68, -.02, .72), (s * .8, -.06, .46)], [.12, .17, .08], flat=.5, up=(1, 0, .5 * s)), B2, B) for n, s in (('L', 1), ('R', -1))]
    return [b, h, *w, *legs(O, O, O, x=.24, front=-.1, top=.22, r=.09, foot=.19, four=False)]

def owl():
    M, D, C, G = '#2fc4a4', '#12806f', '#f6fff2', '#ffb52e'
    b = Piece('Body', faces=1300).add(ell((0, .03, .68), (.58, .52, .6)), '#1f9f8b', M); b.paint(belly((0, -.6, .6), (.44, .5, .5), C))
    def scallops(x, z):
        r = np.round((z - .3) / .17); X = x + .1 * (r % 2); c = np.round(X / .2) * .2; v = z - (.3 + r * .17)
        return np.maximum(np.abs(np.hypot(X - c, v) - .075) - .013, np.maximum(v, np.hypot(x / .34, (z - .6) / .36) * .3 - .3))
    b.paint(mark(scallops, '#7fdcc4'))
    for i in (-1, 0, 1): b.add(ell((i * .15, .58, .36), (.1, .3, .05), (-28, 0, -i * 14)), D, M, k=.03)
    h = Piece('Head', (0, 0, 1.12), 2200).add(ell((0, -.03, 1.72), (.84, .68, .64)), '#25ae97', '#4fe3bf')
    for s in (1, -1):
        h.add(ell((s * .34, -.46, 1.72), (.41, .26, .43), (0, 0, s * 18)), C, k=.03)
        h.add(tube([(s * .5, -.06, 2.16), (s * .7, .0, 2.46), (s * .92, .06, 2.62)], [.2, .14, .02]), D, '#9dffe2', k=.1)
    h.add(cone((0, -.7, 1.62), (0, -.84, 1.47), .1, .035), '#ff8c1a', G, k=.02)
    h.add(tube([(0, -.18, 2.28), (.03, -.24, 2.52), (.2, -.26, 2.6), (.24, -.27, 2.48)], [.13, .1, .07, .03]), M, '#d5fff2', k=.08)
    h.paint(eyes(.34, 1.73, .2, .26, '#0c8f6e', '#6dffb8', lash=False, y=-.2)).paint(cheeks(.6, 1.45, y=-.2))
    w = []
    for n, s in (('L', 1), ('R', -1)):
        p = Piece('Wing' + n, (s * .5, .02, 1.02), 700)
        for i, (dx, dz, l, c) in enumerate(((.62, -.02, .19, M), (.56, -.2, .18, '#28b295'), (.42, -.36, .16, D))): p.add(tube([(s * .5, .02 + .04 * i, 1.0 - .07 * i), (s * (.5 + dx * .55), .05 + .04 * i, 1.03 + dz * .6), (s * (.5 + dx), .1 + .04 * i, 1.0 + dz)], [.1, l, .07], flat=.38, up=(0, 1, 0)), c, '#a8ffe6', k=.02)
        w.append(p)
    f = Piece('Float', (0, 0, .9), 600)
    for a0 in (0, 180): f.add(tube([(1.0 * math.cos(t), 1.0 * math.sin(t), .45 + .16 * (t - math.radians(a0))) for t in np.radians(np.linspace(a0, a0 + 120, 9))], [.005, .05, .06, .05, .005], flat=.5), '#8affdc', '#e8fff8', glow=.6)
    return [b, h, *w, f, *legs(G, G, G, x=.24, front=-.12, top=.2, r=.08, foot=.17, four=False)]

def axolotl():
    P, P2, W, K = '#3fa4ff', '#86d8ff', '#e9fbff', '#ff5fa8'
    b = Piece('Body', faces=1100).add(ell((0, .2, .56), (.46, .62, .4)), P, P2); b.paint(belly((0, 0, .1), (.36, .8, .4), W))
    h = Piece('Head', (0, -.16, .84), 2700).add(ell((0, -.3, 1.26), (.86, .64, .56)), P, P2)
    h.paint(spot(0, -.8, .92, (.62, .5, .3), W))
    for s in (1, -1):
        for z, a, l in ((1.6, 40, .62), (1.36, 8, .7), (1.1, -24, .56)):
            c, q = math.cos(math.radians(a)), math.sin(math.radians(a)); at = lambda t, up=0: (s * (.7 + l * t * c - up * q), -.12 + .12 * t, z + l * t * q + up * c)
            h.add(tube([at(0), at(.5, .04), at(1, .12)], [.09, .075, .05]), '#ff4f9c', '#ff9ccb', k=.05)
            for t in (.4, .66, .92):
                for e in (-1, 1): h.add(ell(at(t, e * .1 + .05), (.062, .05, .075), (0, -s * a, 0)), '#ff86bd', '#ffd3e8', k=.045)
    h.add(cone((0, -.3, 1.72), (0, -.2, 2.02), .15, .03), P2, W, k=.14)
    h.paint(eyes(.45, 1.3, .15, .21, '#2a52d8', '#ffa3e4', y=-.3)).paint(cheeks(.63, 1.04, y=-.3)).paint(smile(1.1, .07, y=-.3, tongue='#ff6f91'))
    for x, z, r in ((-.2, 1.66, .06), (.12, 1.7, .045), (.27, 1.6, .035)): h.paint(spot(x, -.7, z, (r, .5, r), '#d6f6ff'))
    t = Piece('Tail', (0, .7, .56), 700).add(tube([(0, .66, .54), (0, 1.0, .52), (0, 1.36, .72)], [.24, .17, .05]), P, P2)
    t.add(tube([(0, .8, .78), (0, 1.16, .84), (0, 1.54, 1.04)], [.05, .17, .03], flat=.3, up=(1, 0, 0)), K, '#ffc1de', k=.05).add(tube([(0, .95, .4), (0, 1.25, .46), (0, 1.5, .72)], [.04, .12, .03], flat=.3, up=(1, 0, 0)), K, '#ffc1de', k=.05)
    f = Piece('Float', (0, 0, .9), 500)
    for x, y, z, r in ((-1.05, -.5, 1.75, .11), (1.1, -.2, 1.95, .14), (-1.15, .3, .75, .08), (1.0, -.6, .6, .075)): f.add(ell((x, y, z), (r, r, r)), '#59c8ff', '#eaffff', glow=.55); f.paint(spot(x - r * .4, y - r * .9, z + r * .45, r * .42, '#ffffff', glow=1))
    return [b, h, t, f, *legs(P, P2, '#ff9ccb', x=.32, front=-.16, back=.5, top=.4, r=.13, foot=.16)]

def frog():
    G, G2, Y, V = '#37b52f', '#8be04a', '#f4ffd0', '#a04be8'
    b = Piece('Body', faces=1100).add(ell((0, .1, .55), (.55, .52, .46)), G, '#5cca3c'); b.paint(belly((0, -.5, .45), (.42, .5, .42), Y))
    for x, y, z, r in ((.3, .55, .75, .12), (-.25, .56, .6, .15), (0, .6, .88, .09)): b.paint(spot(x, y, z, r, V))
    h = Piece('Head', (0, -.02, .82), 2700).add(ell((0, -.12, 1.28), (.88, .7, .52)), G, G2).both(ell((.42, -.26, 1.72), (.33, .3, .32)), '#5cca3c', G2, k=.12)
    h.paint(spot(0, -.72, .92, (.75, .6, .27), Y))
    h.paint(eyes(.43, 1.72, .185, .225, '#6a1fc0', '#f29bff', y=-.3, lash=False)).paint(cheeks(.66, 1.2, y=-.2))
    wide = lambda x, z: np.maximum(np.abs(np.hypot(x, (z - 1.62) * 1.0) - .43) - .016, np.abs(x) - .3)
    h.paint(mark(lambda x, z: np.where(z < 1.4, wide(x, z), 1), '#1d4a1c')).paint(mark(lambda x, z: np.hypot(np.abs(x) - .07, z - 1.4) - .018, '#1d4a1c'))
    h.add(tube([(0, .02, 1.72), (.02, .02, 2.0)], [.1, .085]), '#fff3dc', '#ffe3c0', k=.05).add(ell((.02, .02, 2.05), (.34, .34, .22)), '#7b2bd0', '#c06bff', k=.02)
    for x, y, z, r in ((.12, -.3, 2.12, .08), (-.17, -.22, 2.17, .06), (.03, -.05, 2.3, .08), (.28, .02, 2.12, .07), (-.2, .15, 2.18, .07), (.1, .28, 2.14, .07)): h.paint(spot(x, y, z, r, '#f6ff9a', glow=.5))
    for x, y, z, r in ((-.62, .3, 1.5, .14), (.6, .35, 1.4, .12), (.1, .6, 1.4, .16)): h.paint(spot(x, y, z, r, V))
    f = Piece('Float', (0, 0, .9), 400)
    for x, y, z, r in ((-1.1, -.3, 1.7, .1), (1.08, -.4, 1.4, .13), (-1.0, .4, .8, .08), (1.0, .3, 2.0, .07)): f.add(ell((x, y, z), (r, r, r)), '#6ee01a', '#eeff9a', glow=.6); f.paint(spot(x - r * .4, y - r * .9, z + r * .45, r * .4, '#ffffff', glow=1))
    out = legs(G, '#5cca3c', G2, x=.36, front=-.26, back=.3, top=.42, r=.13, foot=.17, claws='#c4f07a')
    for p, s in ((out[2], 1), (out[3], -1)): p.add(ell((s * .5, .22, .34), (.2, .34, .26)), G, '#5cca3c', k=.1); p.faces = 340
    return [b, h, f, *out]

def turtle():
    S, S2, W, R = '#eeb873', '#ffdca2', '#fff0cf', '#8a5328'
    b = Piece('Body', faces=2600).add(ell((0, .3, .52), (.56, .68, .3)), S, S2)
    dome = ell((0, .36, .72), (.76, .82, .62)); b.add(dome, '#6d3d1c', '#c07a3c', k=.02)
    b.add(tube([(.74 * math.cos(a), .36 + .8 * math.sin(a), .66) for a in np.linspace(0, 2 * math.pi, 17)], [.095]), '#ffa62b', '#ffd45e', k=.02)
    C = [(0, 0, 1)] + [(math.cos(a) * .8, math.sin(a) * .8, .6) for a in np.radians(np.arange(6) * 60 + 30)] + [(math.cos(a), math.sin(a), .02) for a in np.radians(np.arange(9) * 40)]
    C = np.array([np.array(c) / np.linalg.norm(c) for c in C])
    def plates(p, n, c, g): # the shell: soft shields with dark lines between
        q = (p - (0, .36, .72)) / (.76, .82, .62); l = length(q)[:, None]; k = np.sort((q / np.maximum(l, .01)) @ C.T, 1); gap = k[:, -1] - k[:, -2]; on = (np.abs(dome[0](p)[0]) < .01) * (p[:, 2] > .74)
        c, g = over(c, g, rgb('#e09a50'), step(.05, .32, gap) * on * .8, 0); return over(c, g, rgb('#54290f'), step(.045, .02, gap) * on, 0)
    b.paint(plates)
    b.add(ell((0, .38, 1.27), (.44, .46, .15)), '#4fb53a', '#9bea58', k=.03) # a meadow with a tree
    b.add(tube([(.02, .44, 1.3), (.06, .46, 1.62), (.0, .46, 1.8)], [.1, .075, .08]), '#7a4522', '#a8683a', k=.05)
    for x, y, z, r in ((0, .46, 1.98, .32), (-.24, .42, 1.88, .22), (.25, .5, 1.9, .23), (.04, .32, 2.2, .2), (.08, .65, 2.0, .2)): b.add(ell((x, y, z), (r, r, r * .9)), '#2f9e3c', '#a4f05e', k=.07)
    for x, y, z in ((-.2, .2, 1.9), (.22, .28, 2.05), (.02, .2, 2.28), (.3, .4, 1.8)): b.add(ell((x, y, z), (.055, .055, .055)), '#ff5a5a', '#ff9d7a', k=.01)
    b.add(ell((-.28, .2, 1.36), (.12, .11, .1)), '#8f9bb5', '#d5deee', k=.02).add(ell((-.16, .12, 1.36), (.075, .07, .07)), '#8f9bb5', '#d5deee', k=.02)
    h = Piece('Head', (0, -.36, .74), 1900).add(ell((0, -.78, 1.12), (.66, .56, .56)), S, S2).add(tube([(0, -.2, .66), (0, -.6, .85)], [.24, .28]), S, k=.14)
    h.paint(spot(0, -1.3, .82, (.5, .45, .24), W))
    for x, y, z, r in ((.0, -.75, 1.68, .14), (.24, -.66, 1.62, .09), (-.26, -.68, 1.6, .1)): h.paint(spot(x, y, z, (r, r * 1.2, r), '#c98645'))
    h.paint(eyes(.31, 1.17, .15, .215, '#b0560e', '#ffd24a', y=-.8, lash=False, brow='#8a5328')).paint(cheeks(.47, .93, y=-.8)).paint(smile(.97, .055, y=-.8))
    t = Piece('Tail', (0, 1.0, .5), 160).add(cone((0, .95, .5), (0, 1.36, .44), .14, .03), S, S2)
    return [b, h, t, *legs(S, S2, S, x=.44, front=-.18, back=.82, top=.5, r=.19, foot=.21, claws='#fff6e2')]

def fox():
    Y, Y2, W, N, C = '#ff9a12', '#ffd23a', '#fff8e6', '#33206b', '#58f0ff'
    b = Piece('Body', faces=1000).add(ell((0, .14, .62), (.44, .58, .42)), Y, Y2)
    for x, y, z, r in ((0, -.4, .84, .2), (-.16, -.36, .74, .16), (.16, -.36, .74, .16), (0, -.42, .62, .15)): b.add(ell((x, y, z), (r, r * .8, r)), W, k=.06)
    h = Piece('Head', (0, -.16, .98), 2500).add(ell((0, -.26, 1.46), (.76, .62, .58)), Y, Y2).both(cone((.52, -.36, 1.3), (.92, -.3, 1.2), .24, .03), '#ffe9b8', W, k=.12)
    h.add(ell((0, -.78, 1.28), (.25, .22, .17)), W, k=.1).add(ell((0, -.99, 1.35), (.075, .055, .05)), N, k=.01)
    h.paint(spot(.36, -.85, 1.14, (.4, .5, .25), W)).paint(spot(-.36, -.85, 1.14, (.4, .5, .25), W))
    for s in (1, -1):
        h.add(tube([(s * .42, -.2, 1.84), (s * .58, -.17, 2.2), (s * .7, -.12, 2.62)], [.26, .19, .03], flat=.55, up=(0, 1, 0)), Y, Y2, k=.08)
        h.paint(lambda p, n, c, g, s=s: over(c, g, rgb(N), step(2.3, 2.32, p[:, 2] + .03 * np.sin(p[:, 0] * 60)), 0))
        h.paint(lambda p, n, c, g, s=s: over(c, g, rgb('#ff7f9a'), inside(oval(p[:, 0] - s * (.5 + (p[:, 2] - 1.95) * .32), p[:, 2] - 2.04, .1, .2)) * (n[:, 1] < -.2), 0))
    h.add(tube([(0, -.3, 2.0), (.05, -.36, 2.18), (.16, -.38, 2.26)], [.12, .09, .02]), Y2, '#fff3a0', k=.08)
    h.paint(eyes(.35, 1.49, .155, .225, '#1a6fd0', '#6ffcff', y=-.4, mood=.22, brow=N)).paint(cheeks(.56, 1.24, y=-.4)).paint(smile(1.24, .05, y=-.6)).paint(mark(bolt2d(0, 1.86, .3), '#fff7a8', glow=.7, y=-.3))
    t = Piece('Tail', (0, .62, .62), 900).add(tube([(0, .6, .6), (.05, .98, .62), (.12, 1.2, 1.02), (.1, 1.06, 1.5), (0, .84, 1.76)], [.13, .29, .37, .28, .03]), Y, Y2)
    t.paint(lambda p, n, c, g: over(c, g, rgb(C), step(1.36, 1.38, p[:, 2] + .06 * np.sin(np.arctan2(p[:, 1] - 1.05, p[:, 0] - .1) * 7)), .5)).paint(lambda p, n, c, g: over(c, g, rgb('#ffffff'), step(1.45, 1.75, p[:, 2]) * .7, .6))
    f = Piece('Float', (0, 0, .9), 300)
    P = np.array([(-.02, .5), (.26, .5), (.1, .12), (.3, .12), (-.14, -.5), (-.02, -.06), (-.24, -.06)])
    for x, y, z, k, a in ((-1.05, -.1, 1.9, .44, 18), (1.1, .1, 1.5, .5, -16), (-1.0, .3, .8, .36, -10)): f.add(plate(P * k, .07, (x, y, z), (0, a, 0), soft=.015), C, '#ffffff', glow=.8)
    return [b, h, t, f, *legs(Y, Y, N, x=.25, front=-.18, back=.46, top=.5, r=.14, foot=.165)]

def dragon():
    R, R2, Y, H = '#e8322c', '#ff7a3a', '#ffe08a', '#fff3d6'
    b = Piece('Body', faces=1400).add(ell((0, .04, .68), (.56, .54, .58)), R, R2); b.paint(belly((0, -.6, .58), (.42, .5, .5), Y))
    b.paint(mark(lambda x, z: np.maximum(np.abs((z + .22 * x * x) % .19 - .095) - .012, np.maximum(np.hypot(x / .36, (z - .58) / .42) - 1, -9)) , '#f0a24a'))
    for y, z, k in ((.5, 1.05, .16), (.6, .8, .15)): b.add(cone((0, y - .06, z - .02), (0, y + k, z + k * .9), .11, .02), '#ff9a1f', '#ffe15a', k=.03)
    for s in (1, -1): b.add(tube([(s * .4, -.26, .92), (s * .5, -.48, .8), (s * .42, -.58, .74)], [.12, .1, .1]), R, R2, k=.06)
    h = Piece('Head', (0, 0, 1.12), 2700).add(ell((0, -.08, 1.72), (.8, .68, .62)), R, R2).add(ell((0, -.62, 1.48), (.42, .26, .24)), R2, '#ff9a5a', k=.16)
    h.paint(spot(0, -.8, 1.28, (.5, .5, .16), Y)).paint(mark(lambda x, z: oval(np.abs(x) - .11, z - 1.6, .032, .024), '#7a1420', y=-.6))
    for s in (1, -1):
        h.add(tube([(s * .36, .02, 2.2), (s * .52, .1, 2.46), (s * .5, .06, 2.74)], [.15, .1, .02]), '#e8b26a', H, k=.04)
        h.add(tube([(s * .72, .04, 1.78), (s * .96, .12, 1.94), (s * 1.14, .2, 2.12)], [.14, .15, .02], flat=.45, up=(0, 1, 0)), R, '#ffb14a', k=.07)
    for y, z, k in ((-.22, 2.3, .22), (.1, 2.32, .24), (.4, 2.16, .2)): h.add(cone((0, y, z - .05), (0, y + k * .6, z + k), .13, .02), '#ff9a1f', '#fff07a', k=.04, glow=.2)
    h.paint(eyes(.4, 1.78, .165, .235, '#b8361a', '#ffe14a', y=-.25, mood=.16, brow='#8a1420')).paint(cheeks(.62, 1.52, '#ffb08a', y=-.25)).paint(smile(1.44, .07, y=-.5, tongue='#ff5f6f'))
    h.add(cone((.19, -.82, 1.4), (.19, -.84, 1.3), .035, .008), '#ffffff', k=.005)
    w = []
    for n, s in (('L', 1), ('R', -1)):
        p = Piece('Wing' + n, (s * .36, .42, 1.02), 700); V = [(0, 0), (.3, .5), (.62, .68), (1.0, .56), (.92, .3), (.76, .24), (.68, .0), (.5, .02), (.38, -.2), (.2, -.1)]
        p.add(plate([(s * x, z) for x, z in V], .07, (s * .36, .42, 1.02), (0, 0, s * 16), soft=.03), '#ff9a2a', '#ffe070')
        A = lambda x, z: tuple(np.array((s * .36, .42, 1.02)) + turn(0, 0, s * 16) @ np.array((s * x, 0, z)))
        for e in ((1.0, .56), (.7, .05), (.38, -.18)): p.add(tube([A(0, 0), A(.3, .5) if e[0] == 1 else A(e[0] * .55, e[1] * .5 + .16), A(.62, .68) if e[0] == 1 else A(*e), A(*e)], [.085, .06, .03]), R, R2, k=.02)
        w.append(p)
    t = Piece('Tail', (0, .46, .42), 800).add(tube([(0, .4, .44), (0, .84, .32), (0, 1.2, .5), (0, 1.32, .84)], [.28, .2, .13, .08]), R, R2)
    t.add(tube([(0, 1.28, .84), (0, 1.38, 1.1), (0, 1.26, 1.42)], [.06, .19, .01]), '#ff8a1a', '#fff27a', k=.03, glow=.8).add(tube([(0, 1.4, .92), (.02, 1.58, 1.1), (0, 1.58, 1.26)], [.06, .09, .01]), '#ff8a1a', '#ffe45a', k=.04, glow=.8)
    return [b, h, *w, t, *legs(R, R, R2, x=.29, front=-.06, top=.34, r=.17, foot=.21, four=False, claws=H)]

def robocat():
    W, W2, G, C = '#c9d4ea', '#ffffff', '#3a4468', '#35f5d0'
    b = Piece('Body', faces=1200).add(ell((0, .14, .62), (.46, .56, .42)), W, W2)
    b.add(tube([(.4 * math.cos(a), -.12 + .06 * math.sin(a), .72 + .42 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 13)], [.03]), G, k=.01)
    b.add(ell((0, -.42, .66), (.2, .12, .2)), G, k=.02).add(ell((0, -.5, .66), (.12, .08, .12)), C, '#e8fffa', k=.01, glow=.9)
    h = Piece('Head', (0, -.14, 1.0), 2400).add(box((0, -.24, 1.5), (.78, .6, .56), .46), W, W2).add(box((0, -.6, 1.48), (.64, .28, .42), .26), '#101631', '#26305c', k=.02)
    for s in (1, -1):
        h.add(tube([(s * .46, -.2, 1.92), (s * .58, -.18, 2.16), (s * .66, -.16, 2.42)], [.24, .17, .06], flat=.55, up=(0, 1, 0)), W, W2, k=.05)
        h.paint(lambda p, n, c, g, s=s: over(c, g, rgb(C), inside(oval(p[:, 0] - s * (.52 + (p[:, 2] - 2.05) * .3), p[:, 2] - 2.12, .09, .15)) * (n[:, 1] < -.2), .8))
        h.add(ell((s * .8, -.2, 1.5), (.1, .24, .24)), G, k=.02).add(ell((s * .88, -.2, 1.5), (.05, .14, .14)), C, k=.01, glow=.8)
    def face(x, z): X = np.abs(x) - .3; return oval(X, z - 1.52, .125, .19, 2.6)
    h.paint(mark(face, C, glow=1, y=-.7)).paint(mark(lambda x, z: oval(x + .3 * np.where(x < 0, 1, -1) + .04, z - 1.6, .045, .06), '#ffffff', glow=1, y=-.7))
    h.paint(mark(lambda x, z: np.where(z < 1.34, np.abs(np.hypot(np.abs(x) - .05, z - 1.34) - .05) - .014, 1), C, glow=1, y=-.7)).paint(cheeks(.48, 1.3, '#ff6fc0', .08, .045, y=-.7, a=.95))
    h.add(tube([(0, -.2, 2.0), (0, -.18, 2.28)], [.045, .03]), G, k=.03).add(ell((0, -.18, 2.34), (.095, .095, .095)), C, '#f0fffb', k=.01, glow=.9)
    t = Piece('Tail', (0, .66, .66), 700).add(tube([(0, .62, .64), (0, .96, .62), (.06, 1.16, .94), (.02, 1.06, 1.34)], [.1, .1, .09, .08]), W, W2)
    t.paint(lambda p, n, c, g: over(c, g, rgb(G), step(.0, .1, np.sin((p[:, 1] * .7 + p[:, 2]) * 22) - .45), 0)).add(ell((.02, 1.05, 1.44), (.15, .15, .15)), C, '#f0fffb', k=.02, glow=.9)
    f = Piece('Float', (0, 0, .9), 1000)
    for a, b2, c, k in ((16, 10, C, 300), (-15, -12, '#a18bff', 70)):
        M = turn(a, b2, 0); at = lambda t, r=1.18: tuple(M @ np.array((r * math.cos(t), r * math.sin(t), 0)) + (0, .1, .72))
        f.add(tube([at(t) for t in np.linspace(0, 2 * math.pi, 25)], [.034]), c, glow=.9); e = at(math.radians(k)); f.add(ell(e, (.1, .1, .1)), '#ffffff', glow=1)
    return [b, h, t, f, *legs(W, W2, G, x=.26, front=-.18, back=.46, top=.5, r=.13, foot=.17)]

def unicorn():
    W, W2, P, V, S, G = '#f3dcf5', '#ffffff', '#ff8fc8', '#b48bff', '#7fd8ff', '#ffc22e'
    b = Piece('Body', faces=1000).add(ell((0, .16, .68), (.45, .58, .43)), W, W2)
    h = Piece('Head', (0, -.14, 1.04), 3000).add(ell((0, -.24, 1.56), (.74, .6, .6)), W, W2).add(ell((0, -.7, 1.34), (.36, .24, .24)), '#ffd3e2', '#ffe9f0', k=.14)
    for s in (1, -1):
        h.add(tube([(s * .46, -.12, 2.02), (s * .6, -.1, 2.2), (s * .66, -.1, 2.42)], [.15, .13, .02], flat=.55, up=(0, 1, 0)), W, W2, k=.06)
        h.paint(lambda p, n, c, g, s=s: over(c, g, rgb('#ff9fc4'), inside(oval(p[:, 0] - s * (.57 + (p[:, 2] - 2.18) * .25), p[:, 2] - 2.2, .055, .11)) * (n[:, 1] < -.2), 0))
    H = lambda t: (0, -.36 - .1 * t, 2.08 + .66 * t)
    h.add(cone(H(0), H(1), .135, .015), '#ffb01f', '#fff2a0', k=.03, glow=.45).paint(lambda p, n, c, g: over(c, g, rgb('#ff9a1a'), step(.72, .9, np.sin(p[:, 2] * 38 + np.arctan2(p[:, 0], -p[:, 1] - .4) )) * (p[:, 2] > 2.14) * (np.abs(p[:, 0]) < .16) * (p[:, 1] < -.2) * .7, .2))
    for x, y, z, r, c in ((.22, -.52, 2.08, .17, P), (.4, -.5, 1.96, .16, V), (.56, -.4, 1.82, .15, S), (-.2, -.5, 2.1, .16, V), (-.36, -.44, 2.02, .13, P), (0, -.08, 2.16, .24, P), (.04, .2, 2.02, .27, V), (.05, .4, 1.76, .27, S), (.06, .46, 1.46, .25, P), (.08, .44, 1.2, .2, V)): h.add(ell((x, y, z), (r, r, r * 1.1)), c, '#fff0fb', k=.05)
    h.paint(eyes(.36, 1.6, .16, .23, '#8a3fd0', '#ffd76a', y=-.35)).paint(cheeks(.57, 1.36, y=-.3)).paint(smile(1.27, .055, y=-.6)).paint(mark(lambda x, z: oval(np.abs(x) - .11, z - 1.42, .03, .024), '#d070a0', y=-.6))
    w = []
    for n, s in (('L', 1), ('R', -1)):
        p = Piece('Wing' + n, (s * .36, .24, .92), 800)
        for i, (dx, dz, r) in enumerate(((.78, .62, .15), (.86, .36, .15), (.76, .12, .14), (.54, -.06, .12))): p.add(tube([(s * .36, .24 + .03 * i, .92), (s * (.36 + dx * .5), .3 + .03 * i, .98 + dz * .75), (s * (.36 + dx), .4 + .03 * i, .92 + dz)], [.09, r, .05], flat=.4, up=(0, 1, 0)), '#ffffff', '#ffe9a8', k=.02, glow=.12)
        w.append(p)
    t = Piece('Tail', (0, .66, .78), 900)
    for i, c in enumerate((P, V, S)): t.add(tube([(0, .64, .8), ((i - 1) * .14, .98, .9 + .05 * i), ((i - 1) * .2, 1.2, .62), ((i - 1) * .12, 1.3 + .05 * i, .24)], [.08, .17, .18, .02]), c, '#fff0fb', k=.03)
    return [b, h, *w, t, *legs(W, W2, G, x=.25, front=-.18, back=.48, top=.54, r=.135, foot=.16)]

def bat():
    D, D2, L, K = '#46209c', '#8a4df0', '#d9b8ff', '#ff4f9a'
    b = Piece('Body', faces=1000).add(ell((0, .02, .6), (.46, .42, .48)), D, '#6d38d0')
    for x, z, r in ((0, .92, .19), (-.17, .86, .15), (.17, .86, .15), (0, .78, .15)): b.add(ell((x, -.32, z), (r, .13, r)), L, '#ffffff', k=.05)
    b.paint(mark(lambda x, z: np.minimum(np.hypot(np.abs(x) - .052, z - .53) - .065, line(np.abs(x), z, (0, .42), (.075, .5), .035)), K, glow=.7))
    h = Piece('Head', (0, 0, 1.0), 2600).add(ell((0, -.06, 1.54), (.8, .66, .62)), D, D2)
    h.paint(spot(.26, -.72, 1.46, (.4, .5, .37), L)).paint(spot(-.26, -.72, 1.46, (.4, .5, .37), L))
    for s in (1, -1):
        h.add(tube([(s * .5, .0, 1.94), (s * .72, .02, 2.26), (s * .84, .02, 2.66)], [.3, .25, .03], flat=.5, up=(0, 1, 0)), D, D2, k=.08)
        h.paint(lambda p, n, c, g, s=s: over(c, g, rgb('#ff7fb8'), inside(oval(p[:, 0] - s * (.67 + (p[:, 2] - 2.16) * .28), p[:, 2] - 2.16, .13, .25)) * (n[:, 1] < -.2), 0))
        h.add(tube([(s * .2, -.2, 2.08), (s * .26, -.24, 2.24), (s * .22, -.28, 2.38)], [.085, .06, .012]), '#ff2f6a', '#ffc2d8', k=.03, glow=.45)
        h.add(cone((s * .1, -.71, 1.29), (s * .1, -.73, 1.17), .036, .008), '#ffffff', k=.005)
    h.add(ell((0, -.73, 1.45), (.06, .045, .042)), '#ff5f9a', k=.01)
    h.paint(eyes(.33, 1.56, .165, .235, '#a01050', '#ff8ad0', y=-.25, mood=.2)).paint(cheeks(.55, 1.32, '#ff7fb0', y=-.25)).paint(smile(1.36, .055, y=-.4))
    w = []
    for n, s in (('L', 1), ('R', -1)):
        p = Piece('Wing' + n, (s * .38, .2, .84), 800); base, M = np.array((s * .38, .2, .84)), turn(0, 0, s * 10); A = lambda x, z: tuple(base + M @ np.array((s * x, 0, z)))
        arc = lambda a, c, dip: [tuple((1 - t) ** 2 * np.array(a) + 2 * t * (1 - t) * np.array(dip) + t * t * np.array(c)) for t in (.25, .5, .75)]
        q = [(1.22, .3), (.92, -.16), (.5, -.26), (.06, -.18)]; V = [(0, .1), (.3, .5), (.62, .72), (.98, .6), q[0], *arc(q[0], q[1], (.9, .22)), q[1], *arc(q[1], q[2], (.66, .1)), q[2], *arc(q[2], q[3], (.3, .02)), q[3]]
        p.add(plate([(s * x, z) for x, z in V], .06, base, (0, 0, s * 10), soft=.025), '#ff4fa0', '#7a3ae0')
        p.add(tube([A(0, 0), A(.3, .46), A(.62, .7), A(.98, .58), A(1.22, .3)], [.085, .065, .055, .045, .02]), D, D2, k=.02)
        for e in q[1:3]: p.add(tube([A(.62, .7), A((.62 + e[0]) / 2 + .04, .3), A(*e)], [.045, .035, .018]), D, D2, k=.02)
        p.add(cone(A(.62, .7), A(.66, .9), .05, .01), L, '#ffffff', k=.02); w.append(p)
    t = Piece('Tail', (0, .38, .42), 400).add(tube([(0, .36, .44), (0, .72, .3), (.04, .98, .5), (.04, 1.02, .8)], [.08, .06, .05, .04]), D, D2)
    t.add(plate([(0, -.17), (.2, .05), (.2, .15), (.1, .2), (0, .12), (-.1, .2), (-.2, .15), (-.2, .05)], .1, (.04, 1.02, .96), soft=.04), '#ff2f7a', '#ff9ac8', glow=.5)
    f = Piece('Float', (0, 0, .9), 300)
    for x, y, z, r in ((-1.2, -.3, 1.95, .08), (1.3, -.2, 1.7, .1), (1.1, .2, .5, .07)): f.add(plate(np.array([(0, -1), (.7, 0), (0, 1), (-.7, 0)]) * r * 1.5, r * 1.2, (x, y, z), (0, 12, 30), soft=.02), '#ff3f90', '#ffd0ea', glow=.8)
    return [b, h, *w, t, f, *legs(D, D, L, x=.2, front=-.08, top=.24, r=.1, foot=.15, four=False)]

def egg(rare=False):
    """Two halves of a shell that break along a zigzag."""
    C, r = np.array((0, 0, 1.08)), .86
    def shell(p):
        q = p - C; k = r * (1 - .13 * np.clip(q[:, 2] / 1.1, -1, 1)); s = np.stack([q[:, 0] / k, q[:, 1] / k, q[:, 2] / 1.08], -1); return (length(s) - 1) * .8
    zig = lambda p: 1.12 + .13 * (np.abs((np.arctan2(p[:, 1], p[:, 0]) / math.pi * 5.5 + 11) % 1 * 2 - 1) * 2 - 1)
    def half(sign):
        def f(p): d = shell(p); return np.maximum(np.maximum(d, -(d + .075)), sign * (p[:, 2] - zig(p)) - .012) , np.clip(p[:, 2] / 2.2, 0, 1)
        return f, C, 1.25
    A, B = ('#4a1f9a', '#a05cff') if rare else ('#ffe2a8', '#fffdf4')
    out = [Piece('Low', (0, 0, 0), 2000), Piece('Top', (0, 0, 1.0), 2000)]
    N = [('#ff5a2a', 0), ('#38b6ff', 0), ('#8be04a', 0), ('#ffc21f', 0), ('#b56bff', 0), ('#35e6c4', 0)]
    rng = np.random.default_rng(8); spots = []
    for i in range(400): # round patches that keep away from each other
        a, z, q = rng.uniform(0, 2 * math.pi), rng.uniform(.25, 2.0), rng.uniform(.13, .24); d = np.array((math.cos(a), math.sin(a), 0)); k = math.sqrt(max(1 - ((z - 1.08) / 1.08) ** 2, 0)) * r * (1 - .13 * (z - 1.08) / 1.1); c = d * k + (0, 0, z)
        if all(np.linalg.norm(c - o) > q + s + .09 for o, s, _ in spots): spots.append((c, q, N[len(spots) % 6][0]))
    def pattern(p, n, c, g):
        inner = shell(p) < -.04
        if rare:
            a = np.arctan2(p[:, 1], p[:, 0]); v = p[:, 2]; wave = np.abs(np.sin(a * 2.5 + 2.2 * np.sin(v * 3.1) + v * 2)) - .1
            c, g = over(c, g, rgb('#2a0f66'), step(.32, .22, wave) * .8, 0); c, g = over(c, g, rgb('#ff6fd8'), step(.05, -.02, wave), .8)
            for o, s, _ in spots[::2]: q = p - o; c, g = over(c, g, rgb('#ffe9ff'), inside(np.abs(q).sum(-1) - s * .42), .9)
        else:
            for o, s, col in spots:
                d = length(p - o) - s; c, g = over(c, g, rgb(col), inside(d), .1); c, g = over(c, g, np.ones(3), step(0, -s, d) * .3, .1)
        return over(c, g, rgb('#ff9ff0' if rare else '#ffd76a'), inner * 1., .7)
    for p, s in zip(out, (1, -1)): p.add(half(s), A, B, k=.001); p.paint(pattern); p.whole = Piece('Whole').add((lambda q: (shell(q), 0 * q[:, 0]), C, 1.25), A)
    if rare: # horns of a crystal crown
        for x, l, t in ((0, .42, 0), (-.26, .28, -26), (.26, .28, 26)): out[1].add(cone((x, 0, 2.06 - abs(x) * .4), (x + l * math.sin(math.radians(t)), 0, 2.1 - abs(x) * .4 + l), .12, .012), '#8a3cff', '#ffd6ff', k=.03, glow=.5)
    return out

PETS = dict(dragon=dragon, ice=penguin, atom=robocat, wind=owl, water=axolotl, poison=frog, earth=turtle, bolt=fox, light=unicorn, demon=bat)
