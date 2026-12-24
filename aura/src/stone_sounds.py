"""The earth hero's own sounds. Everything is noise: stone that grinds, breaks and falls, sand that runs, the deep push of something very heavy.
Usage: stone_sounds.py OUT_DIR (writes stone_*.wav and canyon_*.wav; sounds/*.ogg are made of them with ffmpeg)"""
from noiselib import *

cut = lambda x, long: x[:int(sr * long)]
def grind(long, level, pitch=170, rate=26, size=1.): # two plates that slide over each other: they stick and slip
    n = int(sr * long); t = T(long); slip = np.zeros(n); at = 0.
    while at < long - .02:
        i = int(at * sr); m = min(int(r.uniform(.012, .06) * sr), n - i); slip[i:i + m] += np.exp(-np.arange(m) / m * 3.2) * r.uniform(.3, 1); at += r.exponential(1 / rate)
    body = norm(shaped(long, hump(pitch, 1.1), .7, (2, 1))) + .55 * norm(shaped(long, hump(pitch * 6, 1.), .9, (1, .7)))
    return norm(body * (.25 + slip)) * level(t)
def sand(long, level, pitch=4200): # runs down after everything
    return norm(shaped(long, hump(pitch, 1.1), 1., (.8, .6))) * level(T(long)) * wander(long, 9, .5)
def slam(long, low=40, fall=.3): return norm(thump(long, low, fall) + .45 * crack(long, .007, .06, 1500) + .3 * thump(long, low * 2.6, fall * .35))
done = lambda name, long, wet, drive, out, *parts: save(name, cut(place(add(*parts), long, wet), long), drive, out)
c = curve

L = .7; done('stone_lock', L, .12, 1.5, .2, (0, .8, grind(L, c((0, .2), (.28, 1), (.34, 0)), 240, 40)), *[(a, .8, slam(L - a, 95, .05)) for a in (.1, .19, .3)], (.31, .4, stones(L - .31, 0, 14, .8)))
# a plate as thick as a wall comes out of the floor
L = 1.1; done('stone_tear', L, .18, 1.7, .3, (0, 1, grind(L, c((0, .3), (.3, 1), (.5, 0)), 130, 34)), (0, .9, slam(L, 46, .2)), (.05, .6, stones(L - .05, 0, 50, 1.3)), (.2, .35, sand(L - .2, c((0, 0), (.1, 1), (.85, 0)))))
L = 1.7; done('stone_ram', L, .2, 2., .4, (0, 1.3, slam(L, 42, .26)), (0, .6, roar(L, c((0, 900), (.4, 300)), c((0, 1), (.35, .3), (1, 0)), 1.2, .9)), (.02, .9, stones(L - .02, 0, 95, 1.2)), (.15, .4, sand(L - .15, c((0, 0), (.12, 1), (1.4, 0)))))
# the halves of the floor rise, and shut
L = 1.5; done('stone_trap', L, .2, 1.9, .3, (0, .9, grind(L, c((0, .4), (.34, 1), (.37, 0)), 150, 40)), (.35, 1.5, slam(L - .35, 44, .2)), (.36, .6, stones(L - .36, 0, 44, 1.1)), (.45, .3, sand(L - .45, c((0, 0), (.1, 1), (1, 0)))))
L = 2.4; done('stone_dig', L, .1, 1.5, .4, (0, 1, roar(L, c((0, 60), (.4, 95), (2, 85)), c((0, 0), (.15, 1), (1.9, .9), (2.4, 0)), 1., .9)), (0, .7, grind(L, c((0, .5), (.3, 1), (2, .9), (2.4, 0)), 120, 22)), (0, .3, stones(L, 0, 80, 1.4)), (0, .5, slam(L, 60, .12)))
L = 1.7; done('stone_leap', L, .2, 2., .4, (0, 1.4, slam(L, 48, .24)), (0, .8, roar(L, c((0, 260), (.15, 900), (.8, 300)), c((0, .6), (.1, 1), (.8, 0)), 1.1, .9)), (.05, .8, stones(L - .05, .1, 80, 1.1)), (.2, .4, sand(L - .2, c((0, 0), (.2, 1), (1.4, 0)))))
# he stands up: a mountain that draws breath
L = 2.2; done('stone_golem', L, .24, 1.8, .5, (0, 1, grind(L, c((0, .2), (.5, 1), (1, .5), (1.4, 0)), 100, 24)), (0, .8, roar(L, c((0, 60), (.7, 130), (1.6, 70)), c((0, 0), (.6, 1), (1.7, .4), (2.2, 0)), .8, 1.1)), *[(a, .6, slam(L - a, 60, .12)) for a in (.18, .42, .66)], (0, .6, stones(L, 0, 80, 1.5)), (.6, .25, sand(L - .6, c((0, 0), (.3, 1), (1.5, 0)))))
L = 1.; done('stone_punch', L, .16, 2., .3, (0, .6, wind(L, c((0, 160), (.12, 420), (.4, 120)), c((0, .1), (.1, 1), (.16, 0), (1, 0)), .8, .05, .5)), (.1, 1.4, slam(L - .1, 44, .17)), (.12, .5, stones(L - .12, 0, 30, 1.2)))
# three pushes of a weight that nobody sees
L = 1.9; done('stone_press', L, .16, 1.8, .4, (0, .8, roar(L, c((0, 70), (1.4, 48)), c((0, 0), (.12, 1), (1.4, 1), (1.6, 0)), .7, .6)), *[(a, .9 + .2 * i, slam(L - a, 52 - 5 * i, .15)) for i, a in enumerate((.04, .5, 1.))], (0, .5, grind(L, c((0, .5), (1.4, 1), (1.6, 0)), 110, 18)), (0, .35, stones(L, 0, 40, 1.3)))
L = 1.9; done('stone_throw', L, .22, 1.9, .5, (0, 1.3, slam(L, 44, .25)), (0, .7, wind(L, c((0, 200), (.3, 900), (1.2, 400)), c((0, .4), (.15, 1), (.9, .1), (1.8, 0)), 1., .05, .8)), (.35, 1, stones(L - .35, 0, 110, 1.2)), (.3, .3, sand(L - .3, c((0, 0), (.3, 1), (1.5, 0)))))
# X, one stamp: the whole arena is a drum
L = 1.6; done('canyon_stamp', L, .34, 2.2, .4, (0, 1.6, thump(L, 34, .42)), (0, .8, slam(L, 58, .14)), (.02, .35, stones(L - .02, 0, 30, 1.2)))
# the crack runs: tearing from near to far
L = 1.1; done('canyon_crack', L, .22, 1.7, .25, *[(a, 1 - .5 * a / .8, crack(L - a, .006, .05, 2600 - 1500 * a)) for a in np.sort(r.uniform(0, .75, 26))], (0, .8, grind(L, c((0, .3), (.5, 1), (.9, 0)), 260, 60)), (0, .5, stones(L, 0, 50)))
# the land goes apart
L = 3.; done('canyon_open', L, .3, 2.1, .8, (0, 1.4, slam(L, 32, .5)), (0, 1.1, roar(L, c((0, 50), (.7, 110), (2.4, 55)), c((0, .5), (.35, 1), (1.6, .7), (2.9, 0)), 1., 1.)), (0, 1, grind(L, c((0, .6), (.5, 1), (1.4, .5), (2.2, 0)), 90, 26)), (.05, .9, stones(L - .05, 0, 190, 1.6)), (.4, .3, sand(L - .4, c((0, 0), (.5, 1), (2.5, 0)))))
# down there: only air
L = 2.; done('canyon_fall', L, .36, 1.4, .5, (0, 1, wind(L, c((0, 300), (1.2, 900), (1.9, 1200)), c((0, 0), (.5, .7), (1.5, 1), (1.95, 0)), .9, .12, .7)), (0, .5, roar(L, c((0, 60), (2, 45)), c((0, 0), (.6, 1), (2, 0)), .8)), (.2, .22, stones(L - .2, 0, 30, .9)))
# it shuts: one blow with the weight of a mountain, then silence with a tail
L = 3.8; done('canyon_shut', L, .36, 2.6, 1., (0, .7, grind(L, c((0, .3), (.55, 1), (.6, 0)), 80, 40)), (0, .5, wind(L, c((0, 120), (.55, 500), (1, 100)), c((0, 0), (.55, 1), (.62, 0), (3.8, 0)), 1., .05, 1.)), (.6, 2., slam(L - .6, 27, .75)), (.6, 1., roar(L - .6, c((0, 700), (.5, 120), (2.5, 50)), c((0, 1), (.5, .5), (2.8, 0)), 1.3, .9)), (.62, .8, stones(L - .62, 0, 160, 1.7)))
L = 2.6; done('canyon_rest', L, .26, 1.3, .9, (0, 1, stones(L, 0, 90, 1.)), (0, .6, sand(L, c((0, .5), (.4, 1), (2.5, 0)))), (.1, .4, grind(L - .1, c((0, .4), (.6, .2), (1.4, 0)), 140, 10)))
