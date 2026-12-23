"""The wind hero's own sounds, made only of noise: no pure tones, no bells, no chords (they sounded like a cartoon). Wind is noise whose colour and strength wander the way real gusts do,
blows are short cracks with a deep push under them, and everything stands in an open place with echoes that lose their highs.
Usage: wind_sounds.py OUT_DIR (writes wind_*.wav; sounds/*.ogg are made of them with ffmpeg)"""
from noiselib import *

# a gust rushes by
save('wind_gust', place(wind(1.7, curve((0, 260), (.5, 900), (.9, 520), (1.7, 220)), curve((0, 0), (.16, .25), (.48, 1), (.85, .5), (1.7, 0))), 1.4, .2))
# the scream of a huge bird of prey: hoarse, breath and torn voice, the valley answers
L = 1.9; t = T(L); jit = gaussian_filter1d(r.normal(size=len(t)), sr / 420); jit /= jit.std(); slow = gaussian_filter1d(r.normal(size=len(t)), sr / 40); slow /= slow.std()
pitch = np.interp(t, (0, .06, .16, .5, .95, 1.2), (1250, 2050, 2250, 1900, 1420, 1150)) * (1 + .035 * jit + .02 * slow); phase = 2 * np.pi * np.cumsum(pitch) / sr
voice = np.tanh(2.2 * (np.sin(phase) + .7 * np.sin(phase * .5 + 1.1 * jit) + .45 * np.sin(2 * phase + .6 * jit)))
torn = np.clip(.55 + .45 * gaussian_filter1d(r.normal(size=len(t)), sr / 700) * 26, 0, 1.4)
env = np.interp(t, (0, .035, .2, .6, .95, 1.2), (0, 1, .9, .62, .2, 0)); at = curve((0, 1250), (.16, 2250), (.5, 1900), (1.2, 1150))
breath = norm(shaped(L, lambda o, s: hump(at, .3)(o, s) + .7 * hump(lambda q: at(q) * 2, .35)(o, s) + .3 * hump(5200, .7)(o, s), .5))
save('wind_hawk', place((.45 * norm(voice * torn) + .75 * breath) * env + .22 * wind(L, curve((0, 300), (.6, 700), (1.9, 250)), curve((0, 0), (.4, 1), (1.6, 0))), 1.8, .42, 2.4), 1.1, .5)
# one beat of heavy wings: the push, the cloth that shakes behind it
L = .75; t = T(L); flutter = 1 + .55 * np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, .2, .75), (19, 34, 24)) * (1 + .3 * wander(L, 14, .4))) / sr) * smooth(.14, .24, t)
save('wind_flap', place(1.1 * thump(L, 62, .12) + wind(L, curve((0, 280), (.12, 950), (.3, 420), (.75, 220)), curve((0, 0), (.1, 1), (.24, .42), (.6, 0)), .8, .1, .4, .15) * flutter + .16 * norm(shaped(L, hump(4200, .8), .9)) * np.interp(t, (0, .1, .16, .45), (0, .2, 1, 0)) * flutter, .7, .14))
# the air is drawn away: the wide hiss gets narrow, dull and deep, then nothing at all
L = 1.5; t = T(L)
save('wind_void', (wind(L, curve((0, 2400), (.7, 700), (1.28, 150)), curve((0, 0), (.25, .5), (1.05, 1), (1.27, .9)), .8, .25, .3, .25) + .5 * norm(shaped(L, hump(58, .5), .3)) * np.interp(t, (0, 1.2), (0, 1))) * np.interp(t, (0, 1.28, 1.3, 1.5), (1, 1, .0, 0)), 1.1, .1)
# and it falls back in
save('wind_clap', place(add((0, 1, crack(2, .006, .07)), (0, 1.25, thump(2, 46, .3)), (.03, .55, wind(1.9, curve((0, 2000), (.3, 700), (1.9, 200)), curve((0, 1), (.4, .45), (1.7, 0))))), 1.9, .34), 1.7, .5)
# the stroke that cuts the sky: thin, very fast, dry; after it only a breath that is being drawn in
L = .72; t = T(L)
save('wind_cut', add((0, 1, crack(L, .0016, .012, 6500) * np.exp(-t / .02)), (0, 1, norm(shaped(L, hump(curve((0, 700), (.05, 7600), (.12, 3600), (.3, 1500)), .55), .35, (3, 1))) * np.interp(t, (0, .045, .1, .3), (.1, 1, .5, 0))),
    (0, .16, wind(L, curve((0, 200), (.72, 900)), curve((0, 0), (.25, .1), (.6, 1), (.7, .1)), .8, .2, .8, .2))), 1.2, .03)
# the edge arrives at one body
L = .4; t = T(L)
save('wind_slash', place(norm(shaped(L, hump(curve((0, 1200), (.03, 6200), (.12, 2400)), .6), .5, (3, 1))) * np.interp(t, (0, .03, .07, .28), (0, 1, .4, 0)) + .5 * thump(L, 90, .05), .5, .16, echoes=()), 1.3)
# above the clouds, the whole way there in one piece (times of Moves.SKY): the storm gathers, roars upwards, is torn off, and there is only high thin air
L = 4.2; t = T(L)
storm = wind(L, curve((0, 150), (.45, 300), (1.25, 1500), (1.4, 1700)), curve((0, .05), (.42, .35), (.5, .8), (1.26, 1.15), (1.36, .1), (1.6, 0)), 1., .45, .9, .4)
high = norm(shaped(L, lambda o, s: hump(lambda q: 620 + 120 * np.sin(1.9 * q), .55)(o, s) + .3 * hump(lambda q: 2300 + 500 * np.sin(1.3 * q + 2), .5)(o, s) + .8 * hump(110, .7)(o, s), .35)) * wander(L, 1.6, .3) * np.interp(t, (1.3, 1.9, 3., 3.4, 3.48), (0, .2, .16, .05, 0))
save('wind_sky', place(storm, 1.8, .26) + high * .8, 1.3, .3)
# the sea of clouds is torn open: a crack that runs away to the horizon, the deep push, an ocean of air that rushes apart
L = 4.4; t = T(L)
rolls = add(*[(.03 + .19 * i ** 1.18, .85 * .74 ** i, np.convolve(crack(.9, .008 + .004 * i, .1 + .05 * i, 3000 / (1 + .55 * i)), np.ones(1 + 5 * i) / (1 + 5 * i), 'same')) for i in range(8)])
save('wind_rift', place(add((0, 1.5, thump(L, 38, .9)), (0, 1, rolls), (.04, .9, wind(L - .1, curve((0, 1700), (.5, 900), (1.6, 420), (4.3, 180)), curve((0, .3), (.12, 1), (.7, .75), (2.2, .3), (4.2, 0)), 1.15, .22, .9, .35)))[:len(t)], 3, .33, 2.6, ((.31, .5), (.62, .35), (1.05, .25))), 1.9, 1)
# bodies and air hit the floor: stone breaks, pieces rain down
L = 3.; t = T(L)
save('wind_boom', place(add((0, 1.5, thump(L, 42, .5)), (0, .95, crack(L, .01, .12, 1500)), (.02, .6, norm(shaped(L - .1, hump(curve((0, 900), (.4, 300), (2.8, 130)), 1.2), .5)) * np.exp(-T(L - .1) / .45)), (0, .2, stones(L, .22, 60)), (.05, .3, wind(L - .1, curve((0, 1800), (.5, 600), (2.8, 200)), curve((0, .6), (.15, 1), (1.2, .3), (2.8, 0)))))[:len(t)], 2.2, .27), 2., .7)
