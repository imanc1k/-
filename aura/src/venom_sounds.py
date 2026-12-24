"""The poison hero's own sounds. Everything is noise: air pressed through a narrow throat, dry scales, thick wet stuff that tears and drips.
Usage: venom_sounds.py OUT_DIR (writes venom_*.wav; sounds/*.ogg are made of them with ffmpeg)"""
from noiselib import *

def hiss(long, level, pitch=5200): return norm(shaped(long, lambda o, t: hump(pitch, .75)(o, t) + .3 * hump(pitch * .45, .6)(o, t), .35, (3, .9))) * level(T(long)) * (1 + .22 * np.sin(2 * np.pi * 31 * T(long)))
def scales(long, start, end, count): # dry plates that slide over a stone floor
    n = int(sr * long); x = np.zeros(n)
    for a in r.uniform(start, end, count):
        i, m = int(a * sr), int(r.uniform(.004, .016) * sr); m = min(m, n - i); k = np.arange(m) / sr; x[i:i + m] += np.diff(r.normal(size=m + 1)) * np.exp(-k / r.uniform(.001, .004)) * r.uniform(.1, 1) ** 2
    return norm(x)
def wet(long, rate, low=90, high=700): return bubbles(long, rate, low, high, 1.2) # thick: the bubbles are big and slow
cut = lambda x, long: x[:int(sr * long)]

L = 1.1
save('venom_hiss', cut(place(add((0, 1, hiss(L, curve((0, 0), (.12, .8), (.5, 1), (1.05, 0)))), (.05, .35, scales(L - .05, 0, .8, 90))), L, .16), L), 1.2, .3)
# it shoots out, the jaws close
L = 1.
save('venom_bite', cut(place(add((0, .8, wind(L, curve((0, 500), (.2, 2100), (.5, 600)), curve((0, 0), (.18, 1), (.42, .1), (.9, 0)), .8, .1, .5, .2)), (0, .5, hiss(L, curve((0, .3), (.25, 1), (.34, 0), (1, 0)))), (.27, 1.2, thump(L - .27, 62, .1)), (.27, .9, crack(L - .27, .006, .05, 1900)), (.3, .5, wet(L - .3, curve((0, 260), (.4, 40))))), L, .14), L), 1.8, .25)
# what was under the skin comes out
L = 1.6
save('venom_burst', cut(place(add((0, 1.3, thump(L, 44, .22)), (0, .9, roar(L, curve((0, 300), (.05, 1200), (.6, 420)), curve((0, 1), (.2, .6), (1, 0)), 1.2, .9)), (.01, .8, crack(L - .01, .009, .07, 1100)), (.04, .7, wet(L - .04, curve((0, 420), (.5, 160), (1.4, 10)), 80, 900)), (.25, .3, hiss(L - .25, curve((0, 0), (.15, 1), (1.2, 0)), 4200))), L, .2), L), 1.8, .4)
# a hundred bodies come out of the floor
L = 2.5
save('venom_nest', cut(place(add((0, .8, roar(L, curve((0, 110), (.5, 240), (2.4, 150)), curve((0, 0), (.2, 1), (1.8, .7), (2.4, 0)), 1.)), (0, 1, scales(L, 0, 2.2, 620)), (.1, .6, hiss(L - .1, curve((0, 0), (.35, .8), (.7, .3), (1.2, .9), (1.7, .3), (2.3, 0)))), (0, .4, wet(L, curve((0, 60), (1.8, 50), (2.3, 0))))), L, .18), L), 1.4, .4)
# a skin is pulled off in one go
L = .95; t = T(L); tear = norm(shaped(L, hump(curve((0, 1500), (.35, 4200), (.9, 2500)), .9), 1.3, (.7, .35))) * np.interp(t, (0, .03, .34, .5), (0, 1, .9, 0))
save('venom_shed', cut(place(add((0, 1, tear), (.1, .7, wind(L - .1, curve((0, 600), (.2, 1700), (.8, 400)), curve((0, .2), (.18, 1), (.8, 0)), .9, .15, .5)), (0, .3, scales(L, 0, .6, 160))), L, .14), L), 1.4, .25)
# plates as thick as a door grind, the tail stands up
L = 1.
save('venom_tail', cut(place(add((0, 1, roar(L, curve((0, 90), (.6, 260), (.95, 120)), curve((0, .2), (.5, 1), (.95, 0)), .9, .9)), (0, .9, stones(L, 0, 70, 1.6)), (.1, .4, scales(L - .1, 0, .6, 220))), L, .18), L), 1.6, .25)
# the sting goes into the stone
L = 1.4
save('venom_sting', cut(place(add((0, .5, wind(L, curve((0, 900), (.12, 2600), (.3, 700)), curve((0, .2), (.11, 1), (.25, 0), (1.3, 0)), .7, .1, .3)), (.12, 1.5, thump(L - .12, 42, .24)), (.12, 1, crack(L - .12, .008, .07, 1700)), (.14, .5, stones(L - .14, .04, 44, 1.2)), (.16, .3, wet(L - .16, curve((0, 200), (.8, 20))))), L, .2), L), 2, .35)
# the plague: something swells in him, a swarm of tiny wings of noise
L = 1.9; t = T(L); beat = .5 + .5 * np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, 1.6), (38, 74))) / sr)
save('venom_plague', cut(place(add((0, .8, norm(shaped(L, hump(curve((0, 420), (1.7, 1500)), .7), .7)) * beat * np.interp(t, (0, .1, 1.5, 1.85), (0, .6, 1, 0))), (0, .8, wet(L, curve((0, 200), (.2, 40), (1.5, 160), (1.8, 0)))), (0, .5, slap(L)[:len(t)] * .7)), L, .16), L), 1.4, .3)
# X, he lifts his finger: the air goes out of the world
L = 1.9; t = T(L)
save('venom_hush', add((0, 1, norm(shaped(L, hump(curve((0, 2600), (1.1, 190), (1.8, 70)), 1.1), .4)) * np.interp(t, (0, .25, .95, 1.4), (.15, 1, .35, 0))), (0, .5, norm(shaped(L, hump(56, .5), .3)) * np.interp(t, (0, .4, 1.5, 1.9), (0, 1, .8, 0)))), 1.3, .4)
# one drop in an empty cathedral: it falls into deep oil, then a very long echo and the pressure of what comes
L = 3.4; t = T(L); m = int(.25 * sr); k = np.arange(m) / sr
drop = np.zeros(int(sr * L)); drop[:m] += np.sin(2 * np.pi * (330 * k + 900 * k * k)) * np.exp(-k / .035) * np.minimum(k / .002, 1); drop[:2200] += .5 * norm(shaped(.05, hump(2400, .8)))[:2200] * np.exp(-np.arange(2200) / 260)
save('venom_drop', place(add((0, 1, drop), (0, .9, thump(L, 36, .5)), (.02, .25, wet(L - .02, curve((0, 40), (.6, 8), (2, 0)))), (.1, .5, norm(shaped(L - .1, hump(curve((0, 60), (2.6, 140)), .7), .4)) * np.interp(T(L - .1), (0, .8, 2.4, 3.2), (0, .4, 1, 0)))), L, .5, 2., ((.23, .5), (.52, .4), (.95, .28), (1.5, .18)))[:int(sr * L)], 1.5, .7)
# stems break out of the stone and out of them
L = 1.9
save('venom_grow', cut(place(add((0, 1, stones(L, 0, 90, 1.3)), (0, .9, roar(L, curve((0, 90), (1.4, 420)), curve((0, .2), (1.2, 1), (1.8, 0)), 1., .9)), (0, .9, norm(shaped(L, hump(curve((0, 700), (1.4, 2200)), .8), 1.4, (.8, .4))) * np.interp(T(L), (0, .3, 1.3, 1.6), (.1, .5, 1, 0))), (0, .5, scales(L, 0, 1.6, 300))), L, .2), L), 1.6, .3)
# all of them open at the same moment: one breath as wide as the arena
L = 2.2
save('venom_bloom', cut(place(add((0, 1.3, thump(L, 40, .4)), (0, 1, wind(L, curve((0, 300), (.14, 1500), (.7, 900), (2.1, 500)), curve((0, .1), (.1, 1), (.6, .5), (2.1, 0)), 1.2, .1, .6)), (.0, .5, norm(shaped(L, hump(6200, .9), 1.1, (1, .5))) * np.interp(T(L), (0, .06, .5, 1.8), (0, 1, .3, 0)))), L, .34), L), 1.6, .5)
# they fall apart, thousands of dry petals fly
L = 3.; t = T(L); leaf = np.zeros(int(sr * L))
for a in 3 * r.beta(1.2, 2.6, 700):
    i, m = int(a * sr * .95), int(r.uniform(.01, .05) * sr); m = min(m, len(leaf) - i); k = np.arange(m) / m; leaf[i:i + m] += np.diff(r.normal(size=m + 1)) * np.sin(np.pi * k) * r.uniform(.05, 1) ** 2.5
save('venom_wither', cut(place(add((0, .8, norm(leaf)), (0, .7, wind(L, curve((0, 500), (.6, 900), (2.9, 420)), curve((0, .5), (.3, 1), (1.4, .5), (2.9, 0)), 1., .15, .4)), (0, .6, thump(L, 46, .3))), L, .3), L), 1.4, .8)
