"""The wind hero's own sounds. Usage: wind_sounds.py OUT_DIR (writes wind_gust, wind_hawk, wind_flap, wind_void, wind_clap, wind_cut, wind_sky, wind_boom as .wav; sounds/*.ogg are made of them with ffmpeg)"""
import numpy as np, wave, sys
sr = 44100; r = np.random.default_rng(31); TAU = 2 * np.pi
def band(x, lo, hi):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / sr); return np.fft.irfft(F * np.exp(-((np.log(f + 1) - np.log((lo * hi) ** .5)) / np.log((hi / lo) ** .5)) ** 2), len(x))
norm = lambda x: x / np.abs(x).max()
time = lambda s: np.arange(int(sr * s)) / sr
tone = lambda f: np.sin(TAU * np.cumsum(np.broadcast_to(f, len(t))) / sr)
hiss = lambda lo, hi: norm(band(r.normal(size=len(t)), lo, hi))
bell = lambda at, wide: np.exp(-((t - at) / wide) ** 2)
def air(path, q=.22, parts=26):  # wind whose pitch moves: narrow bands of noise that fade into each other. path: pitch at every moment
    grid = np.geomspace(90, 9000, parts); p = np.log(np.broadcast_to(path, len(t)))
    return norm(sum(band(r.normal(size=len(t)), g / 1.12, g * 1.12) / g ** -.5 * np.exp(-((p - np.log(g)) / q) ** 2) for g in grid))
def room(x, long, wet, lo=200, hi=4500):
    n = int(sr * long); tail = band(r.normal(size=n), lo, hi) * np.exp(-np.arange(n) / sr / (long / 5)); size = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)[:len(x)]; return norm(x) * (1 - wet) + norm(y) * wet
def save(name, x, drive=1.4):
    x = np.tanh(norm(x) * drive); x = norm(x) * .9; n = min(len(x) // 4, 9000); x[-n:] *= np.linspace(1, 0, n) ** 1.5; x[:60] *= np.linspace(0, 1, 60)
    w = wave.open(f'{sys.argv[1]}/{name}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()

t = time(1.7)  # a gust that rushes by, howling a little
save('wind_gust', room(air(300 + 1500 * bell(.55, .4)) * (bell(.55, .38) + .12) + .45 * air(520 + 700 * bell(.5, .35), .07) * bell(.6, .4) + .8 * hiss(40, 170) * bell(.6, .3), .8, .22))
t = time(1.5)  # the cry of a great bird: a falling scream with a rough edge
f = np.interp(t, (0, .07, .22, .7, .95), (1500, 2850, 2600, 1750, 1450)) * (1 + .012 * np.sin(TAU * 38 * t) * (t > .12)); env = np.interp(t, (0, .03, .12, .55, .95, 1.1), (0, 1, .85, .7, .12, 0))
x = (tone(f) + .5 * tone(f * 2.01) + .28 * tone(f * 3.02)) * (.75 + .25 * np.sign(tone(74))) + .55 * hiss(2200, 6500)
save('wind_hawk', room(x * env, 1.6, .42, 500, 5000), 1.2)
t = time(.6)  # one beat of heavy wings
save('wind_flap', air(np.interp(t, (0, .16, .5), (240, 700, 170))) * bell(.16, .09) + 1.1 * hiss(45, 210) * bell(.17, .07) + .25 * hiss(1800, 6000) * bell(.2, .05))
t = time(1.5); k = t / 1.5  # the air is drawn out: everything climbs, gets thinner and is cut off
x = air(180 * 2 ** (k * 5), .16) * k ** 1.6 + .5 * tone(110 * 2 ** (k ** 1.5 * 3)) * k ** 2 * .6 + .5 * hiss(50, 200) * (1 - k) * np.minimum(t / .1, 1)
save('wind_void', x * np.interp(t, (0, 1.28, 1.31, 1.5), (1, 1, .02, 0)))
t = time(1.9)  # the air falls back in: a hard clap and what rolls after it
x = 1.4 * hiss(300, 6500) * np.exp(-t / .018) + 1.5 * tone(36 + 120 * np.exp(-t / .045)) * np.exp(-t / .35) + .9 * hiss(50, 320) * np.exp(-t / .3) + .4 * air(900 * np.exp(-t / .5) + 160) * np.minimum(t / .08, 1) * np.exp(-t / .5)
save('wind_clap', room(x, 1.8, .3), 1.9)
t = time(1.6)  # a blade through the sky: a drawn note of steel, a slice, a long ringing silence
x = air(np.interp(t, (0, .12, .3, 1.6), (900, 6500, 2600, 1200)), .2) * bell(.13, .07) * 1.3 + sum(a * tone(f) * np.exp(-np.clip(t - .1, 0, None) / d) for f, a, d in ((1318, .3, .55), (2637, .2, .4), (3960, .13, .3), (5274, .07, .2))) * (t > .09) + .5 * hiss(60, 260) * bell(.16, .06)
save('wind_cut', room(x, 1.7, .4, 700, 7000))
t = time(5.)  # above the clouds: thin air, a wide soft chord, far bells
x = .16 * air(700 + 200 * np.sin(TAU * .3 * t), .3) * np.minimum(t, 1)
for i, f in enumerate((146.8, 220, 293.7, 370, 440, 554.4, 659.3)): x += (.3 / (1 + i * .25)) * (tone(f * 1.0015) + tone(f * .9985)) * np.clip((t - i * .13) / 1.1, 0, 1) * (.8 + .2 * np.sin(TAU * (.2 + .06 * i) * t + i))
for at, f in ((.5, 1174.7), (1.15, 1480), (1.8, 1760), (2.6, 2217.5)): g = np.clip(t - at, 0, None); x += .22 * np.sin(TAU * f * g) * np.exp(-g / .7) * (t > at) + .07 * np.sin(TAU * f * 2.76 * g) * np.exp(-g / .25) * (t > at)
save('wind_sky', room(x * np.minimum((5 - t) / .8, 1), 2.6, .45, 300, 5000), .9)
t = time(2.6)  # the great blow: one breath of nothing, then a sea of air
h = np.clip(t - .05, 0, None); on = t > .05
x = 1.6 * tone(28 + 110 * np.exp(-h / .09)) * np.exp(-h / .75) + 1. * hiss(40, 240) * np.exp(-h / .7) + 1.1 * hiss(500, 7000) * np.exp(-h / .03) + .6 * air(np.interp(h, (0, .5, 2.4), (2600, 700, 180))) * np.exp(-h / .6)
save('wind_boom', room(x * on, 2.3, .33), 2.)
