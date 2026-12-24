"""Noise that is painted moment by moment: what the sounds of the wind and of the water are made of. No pure tones, no bells, no chords (they sounded like a cartoon)."""
import sys, wave
import numpy as np
from scipy.signal import stft, istft, fftconvolve
from scipy.ndimage import gaussian_filter, gaussian_filter1d
sr, N, HOP = 44100, 1024, 256
r = np.random.default_rng(47)
freq = np.fft.rfftfreq(N, 1 / sr)
octave = np.log2(np.maximum(freq, 20))
norm = lambda x: x / (np.abs(x).max() + 1e-9)
smooth = lambda a, b, x: (lambda k: k * k * (3 - 2 * k))(np.clip((x - a) / (b - a), 0, 1))

def shaped(long, colour, rough=.55, grain=(3, 2.2)):
    """Noise painted moment by moment. colour(f, t) = strength of every pitch at every moment; rough = how torn the air is."""
    x = r.normal(size=int(sr * long)); f, t, Z = stft(x, sr, nperseg=N, noverlap=N - HOP)
    G = colour(octave[:, None], t[None, :]) * np.ones(Z.shape)
    torn = gaussian_filter(r.normal(size=Z.shape), (grain[0] * 4, grain[1])); torn /= torn.std()
    y = istft(Z * G * np.exp(rough * torn), sr, nperseg=N, noverlap=N - HOP)[1]
    return np.pad(y, (0, max(len(x) - len(y), 0)))[:len(x)]
def hump(centre, wide): return lambda o, t: np.exp(-((o - np.log2(centre(t) if callable(centre) else centre)) / wide) ** 2)
def curve(*points): p = np.array(points, float); return lambda t: np.interp(t, p[:, 0], p[:, 1])
def wander(long, speed, depth): # slow uneven breathing, 1 on average
    n = int(sr * long / 64) + 2; w = gaussian_filter1d(r.normal(size=n), sr / 64 / speed / 2.5); w = np.exp(depth * w / w.std()); return np.interp(np.arange(int(sr * long)), np.arange(n) * 64, w / w.mean())
def wind(long, pitch, level, wide=.9, whistle=.35, low=.5, gusts=.35):
    """pitch, level: curves. A broad roar, a narrower voice in it (the howl round an edge) and the deep rumble."""
    t = np.arange(int(sr * long)) / sr
    a = norm(shaped(long, hump(pitch, wide)))
    bent = lambda s: pitch(s) * 1.7 * (1 + .12 * np.sin(5.1 * s + 1) + .08 * np.sin(11.3 * s))
    b = norm(shaped(long, hump(bent, .22), .8))
    c = norm(shaped(long, hump(85, .8), .4))
    return (a + whistle * b + low * c) * wander(long, 5, gusts) * level(t)
def thump(long, low=48, fall=.28): # a push of air: deep noise that sinks, not a note
    t = np.arange(int(sr * long)) / sr
    return norm(shaped(long, hump(curve((0, low * 3.2), (.07, low * 1.5), (.4, low)), .42), .15)) * np.exp(-t / fall) * np.minimum(t / .004, 1)
def crack(long, hard=.012, tail=.09, top=3200): # the snap of torn air: many tiny breaks in a row
    n = int(sr * long); t = np.arange(n) / sr; x = np.zeros(n)
    for at, a in zip(np.r_[0, np.cumsum(r.exponential(hard, 11))], np.r_[1, r.uniform(.25, .9, 11) * np.linspace(1, .3, 11)]):
        i = int(at * sr); m = min(n - i, int(.05 * sr))
        if m > 0: x[i:i + m] += a * r.normal(size=m) * np.exp(-np.arange(m) / sr / .0035)
    return norm(norm(x) + .5 * norm(shaped(long, hump(top, 1.5), .3)) * np.exp(-t / tail))
def stones(long, start, count, size=1): # pieces of the floor that come down again
    n = int(sr * long); x = np.zeros(n)
    for at in np.sort(start + (long - start - .1) * r.beta(1.4, 2.6, count)):
        i, m = int(at * sr), int(.09 * sr); m = min(m, n - i); p = r.uniform(260, 1500) / size; k = np.arange(m) / sr
        knock = sum(np.sin(2 * np.pi * p * q * k + r.uniform(0, 6)) * np.exp(-k * p * q / 9) for q in (1, 1.71, 2.63)) + .8 * r.normal(size=m) * np.exp(-k / .006)
        x[i:i + m] += knock * r.uniform(.15, 1) ** 2
    return norm(x)
def place(x, long=2.2, wet=.3, dark=3., echoes=((.11, .3), (.23, .22), (.41, .16))): # open air: a few late echoes, a tail that gets duller
    n = int(sr * long); tail = norm(shaped(long, lambda o, t: np.exp(-t * (1.6 + dark * np.maximum(o - 8, 0)) * 2.2 / long) * np.exp(-((o - 9.5) / 3.4) ** 2), .2)); tail *= np.minimum(np.arange(n) / sr / .03, 1)
    for at, a in echoes:
        if at < long: i = int(at * sr); tail[i:i + 400] += a * 9 * r.normal(size=len(tail[i:i + 400])) * np.exp(-np.arange(len(tail[i:i + 400])) / 90)
    return norm(x) * (1 - wet) + norm(fftconvolve(x, tail)[:len(x)]) * wet
def save(name, x, drive=1.2, out=.2):
    x = x - gaussian_filter1d(x, sr / 28 / 6.28); x = np.tanh(norm(x) * drive); x = norm(x) * .92; n = min(int(out * sr), len(x) // 2); x[-n:] *= np.linspace(1, 0, n) ** 1.6; x[:40] *= np.linspace(0, 1, 40)
    w = wave.open(f'{sys.argv[1]}/{name}.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x * 32767).astype('<i2').tobytes()); w.close()
def add(*parts): # (moment, strength, sound)
    n = max(int(sr * at) + len(x) for at, _, x in parts); out = np.zeros(n)
    for at, a, x in parts: i = int(sr * at); out[i:i + len(x)] += a * x
    return out
T = lambda long: np.arange(int(sr * long)) / sr
def bubbles(long, rate, low=350, high=2600, size=1.): # little bubbles that ring and rise in pitch. rate: curve, how many a second at every moment
    n = int(sr * long); x = np.zeros(n); t = np.arange(0, long, .001); at = t[r.random(len(t)) < rate(t) * .001]
    for a in at:
        p = np.exp(r.uniform(np.log(low), np.log(high))) / size; m = min(int(sr * min(26 / p, .12)), n - int(a * sr)); k = np.arange(m) / sr
        if m > 20: x[int(a * sr):int(a * sr) + m] += np.sin(2 * np.pi * (p * k + p * r.uniform(.5, 4) * k * k) + r.uniform(0, 6)) * np.exp(-k * p / 5) * np.minimum(k / .0012, 1) * r.uniform(.1, 1) ** 2 * (500 / p) ** .3
    return norm(x)
def roar(long, pitch, level, wide=1.3, rough=.6): return norm(shaped(long, hump(pitch, wide), rough, (2, 1.5))) * level(T(long))
def slap(long, tail=.12): return norm(crack(long, .004, tail, 2400)) + .8 * thump(long, 70, .12)
