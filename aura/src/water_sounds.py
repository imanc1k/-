"""The water hero's own sounds. Water is noise too, but it bubbles: thousands of little bubbles that ring for some milliseconds and rise in pitch, as they do in a real splash.
Usage: water_sounds.py OUT_DIR (writes water_*.wav; sounds/*.ogg are made of them with ffmpeg)"""
from noiselib import *

def bubbles(long, rate, low=350, high=2600, size=1.): # rate: curve, how many a second at every moment
    n = int(sr * long); x = np.zeros(n); t = np.arange(0, long, .001); at = t[r.random(len(t)) < rate(t) * .001]
    for a in at:
        p = np.exp(r.uniform(np.log(low), np.log(high))) / size; m = min(int(sr * min(26 / p, .12)), n - int(a * sr)); k = np.arange(m) / sr
        if m > 20: x[int(a * sr):int(a * sr) + m] += np.sin(2 * np.pi * (p * k + p * r.uniform(.5, 4) * k * k) + r.uniform(0, 6)) * np.exp(-k * p / 5) * np.minimum(k / .0012, 1) * r.uniform(.1, 1) ** 2 * (500 / p) ** .3
    return norm(x)
def roar(long, pitch, level, wide=1.3, rough=.6): return norm(shaped(long, hump(pitch, wide), rough, (2, 1.5))) * level(T(long))
def slap(long, tail=.12): return norm(crack(long, .004, tail, 2400)) + .8 * thump(long, 70, .12)

# a jet as thin as a needle that cuts stone
L = .75; t = T(L)
save('water_jet', place(add((0, 1, norm(shaped(L, hump(curve((0, 5200), (.08, 7800), (.4, 6200), (.75, 3500)), .5), .4, (3, 1))) * np.interp(t, (0, .02, .36, .5), (0, 1, .8, 0))), (0, .5, roar(L, curve((0, 900), (.4, 1600)), curve((0, 0), (.05, 1), (.42, .7), (.6, 0)))), (.05, .25, stones(L - .05, .04, 26, .7))), .75, .15), 1.5, .1)
# water breaks out of the floor and comes down again
L = 2.3
save('water_burst', place(add((0, 1.3, thump(L, 46, .3)), (0, 1, roar(L, curve((0, 420), (.12, 1700), (.6, 1100), (2.3, 2600)), curve((0, .4), (.06, 1), (.5, .55), (.95, .4), (2.2, 0)))), (.1, .55, bubbles(L - .1, curve((0, 260), (.7, 420), (2, 30)))), (.75, .35, roar(1.5, curve((0, 3800), (1.5, 5200)), curve((0, 0), (.25, 1), (1.4, 0)), 1., .9))), 2.4, .2)[:int(sr * L)], 1.7, .5)
# a downpour that stops from one moment to the next: only a last drop, and nothing
L = 1.75; t = T(L); on = np.interp(t, (0, .12, .72, .76), (0, 1, 1, 0))
save('water_rain', add((0, 1, norm(shaped(L, lambda o, s: hump(5200, 1.1)(o, s) + .5 * hump(900, .9)(o, s), .9, (1, .7))) * on), (0, .6, bubbles(L, curve((0, 500), (.7, 700), (.74, 0)), 900, 5200) * on), (.95, .16, place(bubbles(.8, curve((0, 9), (.5, 3)), 700, 1500), .8, .6))), 1.4, .2)
# all the drops at once: a swarm of tiny shots, then they hit
L = .95; hail = np.zeros(int(sr * L))
for a in np.sort(.02 + .42 * r.beta(1.6, 1.3, 60)):
    i, m = int(a * sr), int(r.uniform(.02, .05) * sr); k = np.arange(m) / sr; hail[i:i + m] += np.diff(r.normal(size=m + 1)) * np.exp(-k / r.uniform(.004, .012)) * r.uniform(.2, 1)
save('water_shot', place(add((0, .8, norm(shaped(L, hump(curve((0, 1200), (.18, 6000), (.5, 3000)), .7), .6)) * np.interp(T(L), (0, .16, .5), (0, 1, 0))), (0, 1, norm(hail)), (.16, .9, .8 * thump(L - .16, 62, .13)), (.12, .35, bubbles(L - .12, curve((0, 200), (.4, 300), (.7, 0))))), 1, .2)[:int(sr * L)], 1.7, .2)
# a heavy rope of water flies round
L = .9
save('water_whip', place(add((0, 1, wind(L, curve((0, 260), (.24, 1300), (.5, 480), (.9, 240)), curve((0, 0), (.22, 1), (.5, .3), (.85, 0)), .9, .15, .7, .3)), (.06, .5, bubbles(L - .06, curve((0, 120), (.2, 420), (.7, 20)), 260, 1500))), .95, .14)[:int(sr * L)], 1.4, .2)
# it strikes somebody against the floor
L = 1.4
save('water_slam', place(add((0, 1.2, slap(L)), (.01, .8, roar(L - .01, curve((0, 2600), (.2, 1300), (1.3, 3000)), curve((0, 1), (.16, .5), (1.2, 0)))), (.05, .5, bubbles(L - .05, curve((0, 500), (.5, 160), (1.2, 0)))), (.05, .16, stones(L - .05, .06, 24))), 1.5, .2)[:int(sr * L)], 1.9, .4)
# a skin of water that turns and turns
L = 2.6
save('water_run', place(add((0, .8, roar(L, lambda s: 800 + 260 * np.sin(5 * s), curve((0, 0), (.3, .8), (2, .7), (2.6, 0)), 1.1)), (0, 1, bubbles(L, curve((0, 200), (.4, 480), (2, 380), (2.5, 0)), 240, 1600))), 2.6, .2)[:int(sr * L)], 1.2, .4)
# jaws come together under water
L = .9
save('water_bite', place(add((0, 1, crack(L, .009, .05, 1700)), (.0, 1.1, thump(L, 70, .1)), (.03, .6, roar(L - .03, curve((0, 2400), (.8, 1400)), curve((0, 1), (.3, .4), (.8, 0)))), (.04, .5, bubbles(L - .04, curve((0, 480), (.5, 60))))), 1, .16)[:int(sr * L)], 1.9, .25)
# the ocean falls over the arena, and one hears it from below: the highs are gone, only pressure and single bubbles (times of Moves.OCEAN)
L = 5.2; t = T(L)
over = roar(L, curve((0, 130), (.6, 420), (1.05, 1500), (1.2, 1500)), curve((0, .1), (.5, .4), (1.05, 1.1), (1.2, .5), (1.32, 0)), 1.5) + .8 * norm(shaped(L, hump(52, .7), .3)) * np.interp(t, (0, .9, 1.2, 1.7), (.2, 1, 1, 0))
under = .34 * norm(shaped(L, hump(68, .6), .3)) * wander(L, 1.2, .4) * np.interp(t, (1.05, 1.5, 4.6, 5.1), (0, 1, 1, 0)) + .2 * roar(L, curve((1.1, 900), (1.9, 220), (5, 160)), curve((1.05, 0), (1.15, 1), (2.1, .15), (5, 0)), .7)
save('ocean_fall', add((0, 1, over), (0, 1, under), (1.1, .4, bubbles(3.9, curve((0, 260), (.7, 60), (1.6, 7), (3.6, 9)), 160, 700))), 1.5, .4)
# an old whale calls out of the dark: breath in a throat as long as a ship, and the whole sea answers
L = 3.4; t = T(L); jit = gaussian_filter1d(r.normal(size=len(t)), sr / 60); jit /= jit.std()
p = np.interp(t, (0, .4, 1.1, 1.7, 2.3), (62, 78, 118, 92, 48)) * (1 + .02 * jit); ph = 2 * np.pi * np.cumsum(p) / sr; growl = np.clip(.6 + .5 * np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, 2.3), (23, 13)) * (1 + .15 * jit)) / sr), 0, 1.2)
at = lambda q: np.interp(q, (0, .4, 1.1, 1.7, 2.3), (62, 78, 118, 92, 48)); voice = np.tanh(3 * (np.sin(ph) + .6 * np.sin(2 * ph + jit) + .5 * np.sin(3 * ph + .8 * jit) + .3 * np.sin(5 * ph + 1.4 * jit))) * growl
breath = norm(shaped(L, lambda o, s: hump(lambda q: at(q) * 2, .4)(o, s) + .6 * hump(lambda q: at(q) * 5, .5)(o, s), .5)); env = np.interp(t, (0, .3, 1.1, 1.9, 2.4), (0, .7, 1, .6, 0))
save('ocean_whale', place((.7 * norm(voice) + .6 * breath) * env, 3.3, .55, 2.6, ((.35, .5), (.8, .35), (1.3, .25)))[:len(t)], 1.5, .9)
# the mouth closes
L = 1.6
save('ocean_bite', place(add((0, 1.5, thump(L, 34, .42)), (0, .6, crack(L, .014, .08, 700)), (.02, .8, roar(L - .02, curve((0, 700), (1.5, 160)), curve((0, 1), (.5, .5), (1.5, 0)), 1.1)), (.06, .4, bubbles(L - .06, curve((0, 420), (1.2, 40)), 140, 800))), 1.6, .3)[:int(sr * L)], 1.9, .5)
# and the ocean falls apart: tons of water on stone, rain after it
L = 3.6
save('ocean_drop', place(add((0, 1.5, thump(L, 40, .6)), (0, .7, crack(L, .012, .12, 1500)), (0, 1.1, roar(L, curve((0, 500), (.2, 1300), (1.2, 900), (3.5, 3600)), curve((0, .5), (.12, 1), (.9, .6), (2, .25), (3.4, 0)), 1.7)), (.1, .5, bubbles(L - .1, curve((0, 500), (1.4, 400), (3.2, 20)))), (1., .25, roar(2.5, curve((0, 5000), (2.5, 6000)), curve((0, 0), (.5, 1), (2.4, 0)), .9, 1.))), 3.5, .24)[:int(sr * L)], 1.9, .9)
