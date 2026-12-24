"""The own sounds of the hero of light. Everything is noise: glass that slides, cracks and falls, air that is cut, heavy old iron. No pure tones, no bells, no choir.
Usage: dawn_sounds.py OUT_DIR (writes dawn_*.wav and shade_*.wav; sounds/*.ogg are made of them with ffmpeg)"""
from noiselib import *

cut = lambda x, long: x[:int(sr * long)]
done = lambda name, long, wet, drive, out, *parts: save(name, cut(place(add(*parts), long, wet), long), drive, out)
c = curve
def panes(long, start, end, count, high=5200, dull=.006):  # splinters of glass: each a tiny hiss at a height of its own, bright and dry
    n = int(sr * long); x = np.zeros(n)
    for a in np.sort(start + (end - start) * r.beta(1.1, 2.2, count)):
        i, m = int(a * sr), int(.05 * sr); m = min(m, n - i)
        if m < 40: continue
        p = high * r.uniform(.55, 1.9); k = np.arange(m) / sr; v = r.normal(size=m); lo = gaussian_filter1d(v, sr / p / 4); x[i:i + m] += (v - gaussian_filter1d(v, sr / p / 1.6) + .8 * lo) * np.exp(-k / (dull * r.uniform(.4, 2.2))) * r.uniform(.12, 1) ** 2
    return norm(x)
def sheen(long, level, pitch=6400): return norm(shaped(long, hump(pitch, .5), .7, (2, 1))) * level(T(long))  # light itself: a breath, very high
def snap(long, size=1.): return norm(crack(long, .003 * size, .03 * size, 4600) + .5 * thump(long, 120 / size, .05 * size))
def iron(long, level, low=210): return norm(norm(shaped(long, hump(low, .3), 1.1, (1.2, 3))) + .6 * norm(shaped(long, hump(low * 3.4, .35), 1.2, (1.2, 2)))) * level(T(long))  # an old hinge under load

L = .8; done('dawn_glint', L, .12, 1.4, .3, (0, 1, sheen(L, c((0, 0), (.3, 1), (.7, 0)))), (.08, .5, panes(L - .08, 0, .4, 14, 6400)))
L = 1.4; done('dawn_ray', L, .16, 2., .4, (0, .5, sheen(L, c((0, 0), (.2, 1), (.24, .2), (1.2, 0)), 5000)), (.2, 1.5, snap(L - .2, 1.6)), (.2, .9, wind(L - .2, c((0, 3000), (.5, 900)), c((0, 1), (.25, .6), (.9, 0)), .8, .1, .5)), *[(.24 + .035 * i, .45, snap(L - .24 - .035 * i, .8)) for i in range(7)])
L = 1.1; done('dawn_wing', L, .12, 1.5, .3, (0, 1, wind(L, c((0, 400), (.2, 1700), (.8, 500)), c((0, 0), (.16, 1), (.6, .2), (1, 0)), .9, .1, .5)), (.05, .9, panes(L - .05, 0, .7, 60, 5600)))
L = 1.; done('dawn_recall', L, .12, 1.7, .3, (0, 1, wind(L, c((0, 600), (.34, 3200), (.6, 700)), c((0, .2), (.32, 1), (.42, .1), (.9, 0)), .7, .1, .2)), (0, .8, panes(L, .05, .42, 46, 6000)), (.34, .9, snap(L - .34, 1.2)))
L = .7; done('dawn_dash', L, .1, 1.8, .25, (0, 1.2, snap(L, .9)), (0, .9, wind(L, c((0, 3400), (.3, 900)), c((0, 1), (.2, .5), (.55, 0)), .7, .1, .3)), (.02, .4, panes(L - .02, 0, .4, 16)))
L = 1.7; done('dawn_flare', L, .2, 2.3, .5, (0, .5, sheen(L, c((0, 0), (.26, 1), (.3, 0)), 4600)), (.28, 1.6, thump(L - .28, 50, .22)), (.28, 1, crack(L - .28, .008, .1, 3000)), (.3, .8, wind(L - .3, c((0, 1900), (.8, 500)), c((0, 1), (.4, .5), (1.2, 0)), 1., .1, .4)), (.3, .6, panes(L - .3, 0, 1., 60)))
L = 1.5; done('dawn_scale', L, .2, 1.7, .4, (0, .8, iron(L, c((0, 0), (.2, 1), (.7, .4), (1.3, 0)))), (0, .8, thump(L, 58, .2)), (.02, .6, stones(L - .02, 0, 60, .5)), (0, .4, wind(L, c((0, 300), (.5, 900)), c((0, .6), (.4, 1), (1.2, 0)), .9, .1, .4)))
L = 2.; done('dawn_drop', L, .22, 2.5, .6, (0, .7, iron(L, c((0, 1), (.2, .5), (.3, 0)), 320)), (0, .5, wind(L, c((0, 500), (.2, 1800)), c((0, 0), (.19, 1), (.22, 0), (2, 0)), .8, .1, .3)), (.2, 1.9, thump(L - .2, 40, .32)), (.2, 1.1, crack(L - .2, .009, .1, 1900)), (.22, .7, stones(L - .22, .05, 70, .7)))
L = 1.; done('dawn_glass', L, .14, 1.5, .3, (0, .8, wind(L, c((0, 300), (.3, 1300)), c((0, 0), (.2, 1), (.7, 0)), .9, .1, .4)), (.05, 1, panes(L - .05, 0, .5, 80, 4300)), (.24, .7, snap(L - .24, 1.3)))
L = .7; done('dawn_crack', L, .12, 1.9, .25, (0, 1.2, crack(L, .006, .05, 5200)), (0, .5, thump(L, 100, .05)), (.02, .6, panes(L - .02, 0, .4, 26, 5600)))
L = 1.8; done('dawn_shatter', L, .18, 2.2, .5, (0, 1.4, crack(L, .008, .09, 4200)), (0, 1.1, thump(L, 62, .14)), (0, 1.3, panes(L, 0, 1.4, 260, 5200, .008)), (.02, .5, wind(L - .02, c((0, 2600), (.5, 900)), c((0, 1), (.6, 0)), .8, .1, .3)))
L = .55; done('dawn_hit', L, .1, 1.8, .2, (0, 1, thump(L, 84, .06)), (0, .8, crack(L, .003, .03, 4200)), (0, .5, panes(L, 0, .25, 12)))
# X: all light is drawn out of the place
L = 1.9; done('shade_dark', L, .24, 1.8, .4, (0, 1, wind(L, c((0, 1800), (.9, 160), (1.8, 80)), c((0, 0), (.25, 1), (1.1, .5), (1.8, 0)), 1., .1, .8)), (.5, 1.2, thump(L - .5, 34, .5)))
# a sun as big as a town comes up behind the hills
L = 3.; done('shade_rise', L, .3, 2., .5, (0, 1.2, norm(shaped(L, hump(c((0, 42), (2.6, 74)), .8), .8, (2, 6))) * c((0, 0), (1.6, 1), (2.6, .9), (2.95, 0))(T(L))), (.2, .6, wind(L - .2, c((0, 200), (2.4, 700)), c((0, 0), (1.6, 1), (2.7, 0)), 1.1, .1, .7)), (.8, .25, sheen(L - .8, c((0, 0), (1.4, 1), (2.1, 0)), 4200)))
# one cut, very thin, and nothing after it
L = 1.1; done('shade_cut', L, .16, 1.7, .5, (0, .6, wind(L, c((0, 1400), (.16, 5200), (.3, 6000)), c((0, 0), (.1, 1), (.2, 0), (1, 0)), .5, .1, 0)), (.08, 1, norm(shaped(L - .08, hump(c((0, 7000), (.8, 3800)), .3), .5, (1, .6))) * c((0, 1), (.08, .5), (.8, 0))(T(L - .08))), (.08, .4, crack(L - .08, .002, .012, 6500)))
# now they come apart
L = 4.2; done('shade_fall', L, .3, 2.5, 1.4, (0, 1.8, thump(L, 34, .55)), (0, 1.1, crack(L, .012, .12, 3400)), (0, 1.1, panes(L, 0, 2.6, 420, 5600, .008)), (.05, .9, wind(L - .05, c((0, 900), (.6, 1800), (3.4, 500)), c((0, 1), (.8, .7), (3.8, 0)), 1.1, .1, .6)))
