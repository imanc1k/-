"""The own sounds of the demon. Everything is noise: wet flesh, bone, a deep throat, a slow heart, black water. No pure tones, no organ, no screams.
Usage: fiend_sounds.py OUT_DIR (writes fiend_*.wav and drown_*.wav; sounds/*.ogg are made of them with ffmpeg)"""
from noiselib import *

cut = lambda x, long: x[:int(sr * long)]
done = lambda name, long, wet, drive, out, *parts: save(name, cut(place(add(*parts), long, wet), long), drive, out)
c = curve
def flesh(long, rate, size=1.): return norm(bubbles(long, rate, 160, 900, size) + .7 * norm(shaped(long, hump(420, .8), 1.5, (1, .7))) * np.clip(rate(T(long)) / 60, 0, 1))  # wet and heavy
def whip(long, at, top=2600): return wind(long, c((0, 300), (at, top), (at + .12, 700)), c((0, 0), (at * .6, .4), (at, 1), (at + .1, .12), (long, 0)), .7, .15, .3)
def bone(long, size=1.): return norm(crack(long, .02, .05, 2300 / size) + .8 * stones(long, 0, 9, .5 * size))
def throat(long, pitch, level): return norm(norm(shaped(long, hump(pitch, .4), 1.5, (1, .5))) + .6 * norm(shaped(long, hump(lambda t: pitch(t) * 3.1, .35), 1.6, (1, .5)))) * level(T(long))  # growls
def beat(long, size=1.): return norm(add((0, 1, thump(long, 46 / size, .11 * size)), (.19, .7, thump(max(long - .19, .1), 58 / size, .09 * size))))[:int(sr * long)]

L = .9; done('fiend_reach', L, .12, 1.7, .25, (0, 1, whip(L, .2)), (0, .8, flesh(L, c((0, 90), (.3, 40), (.8, 0)))), (.2, .5, bone(L - .2, .8)))
L = .9; done('fiend_grab', L, .14, 2.1, .25, (0, 1.4, thump(L, 62, .1)), (0, .9, slap(L, .07)), (.02, .8, flesh(L - .02, c((0, 120), (.4, 30), (.8, 0)), 1.3)), (.03, .6, bone(L - .03, 1.2)))
L = 1.5; done('fiend_throw', L, .18, 2.3, .4, (0, .8, whip(L, .22, 2000)), (.38, 1.8, thump(L - .38, 44, .25)), (.38, 1, crack(L - .38, .01, .1, 2000)), (.42, .7, stones(L - .42, 0, 50, .9)))
L = 1.1; done('fiend_tear', L, .16, 2., .3, (0, .9, flesh(L, c((0, 20), (.22, 160), (.3, 30), (1, 0)), 1.1)), (.2, 1.2, bone(L - .2, 1)), (.2, 1, thump(L - .2, 70, .1)), (.3, .5, wind(L - .3, c((0, 700), (.5, 300)), c((0, 1), (.7, 0)), .9, .2, .4)))
L = .7; done('fiend_beat', L, .1, 1.6, .2, (0, 1, beat(L, 1.)))
L = 1.; done('fiend_squeeze', L, .16, 2.2, .3, (0, 1.5, beat(L, 1.3)), (.02, .8, flesh(L - .02, c((0, 130), (.3, 60), (.8, 0)), 1.2)), (.05, .5, throat(L - .05, c((0, 120), (.7, 70)), c((0, 1), (.7, 0)))))
L = 1.5; done('fiend_burst', L, .2, 2.4, .4, (0, 1.7, thump(L, 46, .22)), (0, 1.1, crack(L, .008, .08, 3600)), (0, .9, flesh(L, c((0, 160), (.4, 40), (1.2, 0)), 1.4)), (.02, .5, stones(L - .02, 0, 50, .5)))
L = 1.5; done('fiend_gate', L, .22, 1.9, .4, (0, 1, throat(L, c((0, 60), (.4, 130), (1.3, 50)), c((0, 0), (.25, 1), (.6, .5), (1.4, 0)))), (0, .7, wind(L, c((0, 200), (.3, 1100), (1.2, 200)), c((0, 0), (.25, 1), (1.4, 0)), 1., .25, .6)), (.12, .7, bone(L - .12, 1.4)))
L = 1.4; done('fiend_bind', L, .18, 1.8, .4, (0, .8, whip(L, .16, 3000)), (.18, 1, slap(L - .18, .05)), (.2, .8, norm(shaped(L - .2, hump(3400, .9), 1.7, (1, .5))) * c((0, 1), (.3, .5), (1.1, 0))(T(L - .2))), (.2, .6, throat(L - .2, c((0, 90), (1, 60)), c((0, 1), (1.1, 0)))))
L = .7; done('fiend_burn', L, .12, 1.8, .2, (0, 1, norm(shaped(L, hump(2800, .9), 1.8, (1, .4))) * c((0, 1), (.15, .6), (.6, 0))(T(L))), (0, .9, thump(L, 74, .07)))
L = 2.4; done('fiend_rise', L, .24, 2.4, .6, (0, 1.4, throat(L, c((0, 70), (.5, 170), (1.2, 120), (2.2, 48)), c((0, .1), (.4, 1), (1.3, .8), (2.3, 0)))), (.1, .8, flesh(L - .1, c((0, 60), (.5, 120), (1.6, 0)), 1.5)), (.35, 1.5, thump(L - .35, 38, .3)), (.3, .8, bone(L - .3, 1.8)))
L = .8; done('fiend_rake', L, .12, 2., .25, (0, 1, whip(L, .12, 2300)), (.12, 1, crack(L - .12, .006, .06, 2600)), (.12, .9, thump(L - .12, 60, .1)), (.03, .4, throat(L - .03, c((0, 150), (.5, 80)), c((0, 1), (.6, 0)))))
L = .5; done('fiend_hit', L, .1, 1.8, .2, (0, 1, thump(L, 78, .06)), (0, .7, crack(L, .003, .03, 3000)), (0, .5, flesh(L, c((0, 120), (.3, 0)))))
# X: the light is swallowed, black water runs over the floor
L = 2.6; done('drown_hush', L, .26, 1.8, .6, (0, 1, wind(L, c((0, 1400), (.8, 130), (2.4, 70)), c((0, 0), (.25, 1), (1.3, .5), (2.5, 0)), 1., .1, .9)), (.2, .5, bubbles(L - .2, c((0, 10), (.7, 50), (2.2, 4)), 120, 700, 1.6)), (.6, 1.2, thump(L - .6, 32, .5)))
# one hand
L = 1.2; done('drown_touch', L, .24, 1.6, .4, (0, .7, bubbles(L, c((0, 40), (.3, 14), (1, 0)), 240, 1200, 1.1)), (.42, 1.4, slap(L - .42, .06)), (.44, .6, flesh(L - .44, c((0, 60), (.6, 0)), 1.2)))
# hundreds
L = 3.2; done('drown_swarm', L, .26, 2.3, .6, (0, 1.2, thump(L, 38, .4)), (0, .9, roar(L, c((0, 90), (1, 260), (3, 110)), c((0, .3), (.4, 1), (1.8, .8), (3.1, 0)))), (0, 1, flesh(L, c((0, 160), (1.2, 110), (3, 0)), 1.3)), *[(.08 + .13 * i, .5, whip(1.2, .15, 1500 + 160 * (i * 5 % 7))) for i in range(12)])
# the great one closes and goes down
L = 3.4; done('drown_pull', L, .28, 2.5, .8, (0, .9, roar(L, c((0, 60), (.6, 170), (3, 42)), c((0, 0), (.5, 1), (1.4, .8), (3.2, 0)))), (.62, 1.9, thump(L - .62, 36, .4)), (.62, 1, bone(L - .62, 2.2)), (1.3, 1, bubbles(L - 1.3, c((0, 150), (.6, 60), (1.9, 0)), 110, 900, 1.5)), (1.35, 1.5, thump(L - 1.35, 30, .5)))
L = 2.4; done('drown_still', L, .34, 1.4, .7, (0, .9, beat(L, 1.8)), (.5, .5, bubbles(L - .5, c((0, 7), (1.6, 2)), 260, 900, 1.2)))
