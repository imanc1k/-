"""The atom hero's own sounds. Usage: atom_sounds.py OUT_DIR (writes atom_charge, atom_boom, atom_zap, atom_drone, atom_blink as .wav; sounds/*.ogg are made of them with ffmpeg)"""
import numpy as np, wave, sys
sr = 44100; r = np.random.default_rng(23); TAU = 2 * np.pi
def band(x, lo, hi):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / sr); return np.fft.irfft(F * np.exp(-((np.log(f + 1) - np.log((lo * hi) ** .5)) / np.log((hi / lo) ** .5)) ** 2), len(x))
norm = lambda x: x / np.abs(x).max()
time = lambda s: np.arange(int(sr * s)) / sr
tone = lambda f: np.sin(TAU * np.cumsum(f) / sr)
def room(x, long, wet):  # an echo that dies away
    n = int(sr * long); tail = band(r.normal(size=n), 200, 3500) * np.exp(-np.arange(n) / sr / (long / 5)); size = len(x) + n
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(tail, size), size)[:len(x)]; return norm(x) * (1 - wet) + norm(y) * wet
def save(name, x):
    x = np.tanh(norm(x) * 1.5); x = norm(x) * .9; n = min(len(x) // 4, 6000); x[-n:] *= np.linspace(1, 0, n)
    w = wave.open(f'{sys.argv[1]}/{name}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()

t = time(1.5); k = t / 1.5; f = 70 * 2 ** (k ** 1.6 * 3.6)  # spins up: a hum that climbs, beating faster and faster
save('atom_charge', (tone(f) + .6 * tone(f * 1.503) + .35 * tone(f * 3.01) + .5 * norm(band(r.normal(size=len(t)), 900, 5000)) * k ** 2) * (.55 + .45 * tone(6 + 34 * k ** 2)) * k ** .6)
t = time(2.6)  # everything is drawn in for a moment, then the deep blow
hit = np.clip(t - .1, 0, None); on = t >= .1; q = r.normal(size=len(t))
x = 1.5 * tone(30 + 130 * np.exp(-hit / .07)) * np.exp(-hit / .6) + .9 * norm(band(q, 45, 260)) * np.exp(-hit / .55) + .7 * norm(band(q, 1200, 8000)) * np.exp(-hit / .035) + .25 * tone(420 * np.exp(-hit / .5) + 60) * np.exp(-hit / .3)
save('atom_boom', room(x * on + .25 * norm(band(q, 800, 4000)) * (~on) * (t / .1) ** 3, 2.2, .35))
t = time(.45); q = r.normal(size=len(t)); gate = np.repeat(r.random(len(t) // 380 + 1) > .4, 380)[:len(t)]  # a discharge
save('atom_zap', (norm(np.sign(tone(110 + 900 * np.exp(-t / .05)))) * .5 + norm(band(q, 1500, 9000)) * gate) * np.exp(-t / .13))
t = time(3.4); slow = np.minimum(t / .5, 1) * np.minimum((3.4 - t) / .5, 1)  # the hole: a drone that wobbles like something heavy turning
save('atom_drone', room((tone(43 + 2 * np.sin(TAU * 1.1 * t)) + .7 * tone(64.6 + 3 * np.sin(TAU * .7 * t)) + .3 * tone(129 - 14 * t) + .5 * norm(band(r.normal(size=len(t)), 90, 420)) * (.5 + .5 * np.sin(TAU * 2.4 * t))) * slow, 1.6, .3))
t = time(.55); x = np.zeros(len(t))  # gone and there again: glassy grains that run together
for i in range(16): at = int(sr * .3 * (i / 16) ** 1.5); n = min(int(sr * .12), len(t) - at); g = time(.12)[:n]; x[at:at + n] += np.sin(TAU * (900 + 260 * (i * 5 % 9)) * g * (1 + .8 * g)) * np.exp(-g / .025)
save('atom_blink', room(x + .8 * norm(band(r.normal(size=len(t)), 500, 3000)) * np.exp(-((t - .3) / .06) ** 2) * np.abs(x).max(), .5, .3))
