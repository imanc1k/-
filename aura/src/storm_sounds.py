"""The lightning hero's own sounds. Everything is noise: torn air, static that crackles, drums as big as a cloud, thunder that rolls away. No pure tones.
Usage: storm_sounds.py OUT_DIR (writes storm_*.wav and thunder_*.wav; sounds/*.ogg are made of them with ffmpeg)"""
from noiselib import *

cut = lambda x, long: x[:int(sr * long)]
done = lambda name, long, wet, drive, out, *parts: save(name, cut(place(add(*parts), long, wet), long), drive, out)
c = curve
def static(long, rate, top=4200, hard=.0016): # single dry snaps, `rate`: how many a second at every moment
    n = int(sr * long); x = np.zeros(n); t = np.arange(0, long, .0005)
    for a in t[r.random(len(t)) < rate(t) * .0005]:
        i = int(a * sr); m = min(int(.012 * sr), n - i); x[i:i + m] += r.normal(size=m) * np.exp(-np.arange(m) / sr / (hard * r.uniform(.5, 2.4))) * r.uniform(.1, 1) ** 2
    return norm(norm(x) + .35 * norm(shaped(long, hump(top, .9), 1.1, (1, .5))) * np.interp(np.arange(n) / sr, t, rate(t) / max(rate(t).max(), 1e-6)))
def hum(long, level, low=95): # a wire under far too much current: it flutters a hundred times a second
    t = T(long); flutter = .35 + .65 * np.abs(np.sin(np.pi * 50 * t + 3 * gaussian_filter1d(r.normal(size=len(t)), 900) * 30)) ** 3
    return norm(norm(shaped(long, hump(low, .5), .4)) + .7 * norm(shaped(long, hump(low * 9, .9), .8, (1, .7)))) * flutter * level(t)
def bang(long, size=1.): # a bolt right beside you: the air tears, then the push
    return norm(1.1 * crack(long, .006 * size, .07 * size, 3600) + .7 * crack(long, .017 * size, .16 * size, 1700) + 1.1 * thump(long, 44 / size, .2 * size))
def rolling(long, level, low=62): # thunder that runs away between the clouds
    t = T(long); return norm(shaped(long, hump(low, 1.15), 1.5, (2, 6))) * level(t) * wander(long, 7, .55)

L = .8; done('storm_spark', L, .08, 1.5, .25, (0, 1, static(L, c((0, 60), (.35, 170), (.6, 20), (.8, 0)))), (0, .5, hum(L, c((0, 0), (.3, 1), (.6, 0)))))
L = 1.; done('storm_rod', L, .12, 1.8, .3, (0, .5, wind(L, c((0, 900), (.2, 2200), (.3, 600)), c((0, .4), (.2, 1), (.27, 0), (1, 0)), .7, .1, .1)), (.24, 1.2, norm(crack(L - .24, .003, .03, 2600) + .6 * thump(L - .24, 90, .07))), (.27, .6, static(L - .27, c((0, 200), (.2, 60), (.6, 0)))))
# the bolt out of the sky into the iron
L = 2.3; done('storm_call', L, .22, 2.4, .8, (0, .4, static(L, c((0, 200), (.08, 300), (.1, 0), (2.3, 0)))), (.07, 1.7, bang(L - .07, 1.15)), (.13, .8, bang(L - .13, .8)), (.2, .9, rolling(L - .2, c((0, .9), (.4, .8), (1.9, 0)))))
# the skin of a drum as wide as a cloud
L = 1.6; done('storm_drum', L, .28, 2.2, .5, (0, 1.6, thump(L, 47, .3)), (0, .5, norm(shaped(L, hump(170, .45), .15)) * np.exp(-T(L) / .11)), (0, .45, crack(L, .003, .02, 1400)), (.05, .45, rolling(L - .05, c((0, .7), (1.3, 0)))))
L = 1.; done('storm_dash', L, .12, 2., .3, (0, 1, norm(sum(np.pad(crack(L - a, .003, .035, 3800), (int(sr * L) - len(crack(L - a, .003, .035, 3800)), 0)) for a in (0., .1, .2, .3)))), (0, .6, wind(L, c((0, 700), (.35, 2400), (.6, 500)), c((0, .5), (.3, 1), (.55, 0), (1, 0)), .8, .1, .2)), (0, .5, static(L, c((0, 120), (.4, 160), (.8, 0)))))
L = 1.1; done('storm_pull', L, .1, 1.6, .2, (0, 1, hum(L, c((0, 0), (.45, .6), (.75, 1), (.8, 0)), 120)), (0, .7, static(L, c((0, 20), (.7, 240), (.8, 0)))), (.4, .6, wind(L - .4, c((0, 200), (.35, 1200)), c((0, 0), (.33, 1), (.4, 0)), .9, .1, .3)))
L = 1.7; done('storm_clash', L, .2, 2.4, .5, (0, 1.6, bang(L, 1.)), (0, .7, slap(L)), (.05, .7, static(L - .05, c((0, 300), (.4, 80), (.9, 0)))), (.1, .6, rolling(L - .1, c((0, .8), (1.4, 0)))))
# seven irons into the floor, then the current is on
L = 2.2; done('storm_cage', L, .16, 1.9, .6, *[(.05 * i + .1, .8, norm(crack(L - .05 * i - .1, .003, .025, 2300) + .8 * thump(L - .05 * i - .1, 84, .07))) for i in range(7)], (.5, .9, hum(L - .5, c((0, 0), (.1, 1), (1.3, .6), (1.7, 0)))), (.5, .5, static(L - .5, c((0, 200), (.4, 70), (1.6, 0)))))
L = .7; done('storm_zap', L, .1, 2., .2, (0, 1.2, crack(L, .005, .05, 3400)), (0, .8, static(L, c((0, 320), (.25, 60), (.5, 0)))), (0, .5, thump(L, 80, .06)))
L = .6; done('storm_hit', L, .1, 1.9, .2, (0, 1, thump(L, 74, .07)), (0, .8, crack(L, .003, .03, 3000)), (0, .5, static(L, c((0, 220), (.3, 0)))))
# X: the air is charged until it can hold no more
L = 1.7; done('thunder_rise', L, .16, 1.7, .15, (0, 1, hum(L, c((0, 0), (1.2, .9), (1.6, 1), (1.68, 0)), 80)), (0, .8, static(L, c((0, 10), (1.5, 260), (1.68, 0)))), (0, .5, rolling(L, c((0, .2), (1.4, 1), (1.65, 0)))))
# it strikes, and in the middle of it time stands still: the sound is cut off
L = .95; x = add((0, 1.6, bang(L, 1.4)), (0, .7, rolling(L, c((0, 1), (.9, .9)))), (0, .6, static(L, c((0, 300), (.9, 120))))); x = cut(x, L); t = T(L); save('thunder_freeze', norm(x) * np.where(t < .36, 1, np.exp(-(t - .36) / .035)) + .03 * norm(shaped(L, hump(5200, .5), .3)) * smooth(.3, .45, t) * (1 - smooth(.6, .95, t)), 2.3, .1)
# steps on glass, faster and faster
L = 1.3; steps = np.cumsum(np.linspace(.12, .065, 13)); done('thunder_run', L, .2, 1.6, .15, *[(a, .5 + .5 * a, norm(crack(L - a, .002, .02, 5200) + .3 * thump(L - a, 130, .03))) for a in steps], (0, .5, wind(L, c((0, 500), (1.1, 2600)), c((0, .1), (1.1, 1), (1.25, 0)), .8, .15, .2)))
L = 1.1; done('thunder_touch', L, .14, 1.8, .2, *[(a, 1, norm(crack(L - a, .002, .022, 4200))) for a in np.linspace(.0, .85, 8)], (0, .5, static(L, c((0, 100), (.9, 220), (1., 0)))))
# late, and it does not end
L = 5.2; done('thunder_boom', L, .3, 2.8, 1.6, (0, 2., bang(L, 2.)), (.06, 1.3, bang(L - .06, 1.3)), (.19, .9, bang(L - .19, 1.7)), (0, 1.5, thump(L, 29, .8)), (.1, 1.5, rolling(L - .1, c((0, 1), (.7, .8), (1.3, 1), (2.4, .55), (4.9, 0)), 54)))
