"""The music of the game, composed and played by this script alone: a calm piece for the island, a fast one for the two bosses. Both are loops without a seam (everything that rings over the end is laid under the beginning).
Usage: music.py OUT_DIR (needs ffmpeg; writes music_calm.ogg and music_boss.ogg)"""
import subprocess, sys
from pathlib import Path
import numpy as np
SR, OUT = 44100, Path(sys.argv[1])
rng = np.random.default_rng(7)
hz = lambda m: 440 * 2 ** ((m - 69) / 12)

def soft(x, high, low=0, slope=2):  # a filter in the spectrum, no ringing
    f = np.fft.rfftfreq(len(x), 1 / SR); g = 1 / (1 + (f / high) ** (2 * slope))
    if low: g *= 1 - 1 / (1 + (f / low) ** (2 * slope))
    return np.fft.irfft(np.fft.rfft(x) * g, len(x))
def shape(n, a, r):  # fades in and out
    e = np.ones(n); a, r = min(int(a * SR), n // 2), min(int(r * SR), n // 2)
    e[:a] = np.sin(np.linspace(0, np.pi / 2, a)) ** 2; e[n - r:] = np.cos(np.linspace(0, np.pi / 2, r)) ** 2
    return e
def pluck(m, long=2.6, bright=.5):  # a string of a koto: noise that runs round and gets duller
    p = SR / hz(m); n, k = int(long * SR), int(p - .5); x = np.zeros(n + k)
    x[:k] = soft(np.tile(rng.uniform(-1, 1, k), 3), 1500 + 6500 * bright)[k:2 * k]
    for i in range(k, n, k):
        j = min(i + k, n); prev = x[i - k:j - k]; x[i:j] = .997 * (.5 * prev + .5 * np.roll(prev, 1))
    t = np.arange(n) / SR
    y = np.interp(np.arange(n) * (k + .5) / p, np.arange(n + k), x)  # in tune: the round takes half a step longer than k
    return y * np.exp(-t * 1.5) * shape(n, .001, .1)
def saws(m, long, a=.3, r=.6, high=1800, spread=.09, voices=5):
    n = int((long + r) * SR); t = np.arange(n) / SR; x = 0
    for d in np.linspace(-spread, spread, voices):
        f = hz(m + d); ph = rng.uniform(); top = int(min(24, 9000 // f)) or 1
        x = x + sum(np.sin(2 * np.pi * h * (f * t + ph)) / h for h in range(1, top + 1))
    return soft(x / voices, high) * shape(n, a, r)
def flute(m, long):
    n = int((long + .15) * SR); t = np.arange(n) / SR
    vib = .10 * np.clip((t - .25) / .4, 0, 1) * np.sin(2 * np.pi * 5.1 * t); ph = 2 * np.pi * np.cumsum(hz(m + vib - .4 * np.exp(-t * 30))) / SR
    air = soft(rng.normal(size=n), hz(m) * 2.4, hz(m) * .8) * .10
    return (np.sin(ph) + .28 * np.sin(2 * ph) + .10 * np.sin(3 * ph) + air) * shape(n, .06, .14) * (1 + .1 * np.sin(2 * np.pi * 5.1 * t))
def drum(f, long, hit=.3, drop=1.7):
    n = int(long * SR); t = np.arange(n) / SR
    return np.sin(2 * np.pi * np.cumsum(f * (1 + drop * np.exp(-t * 32))) / SR) * np.exp(-t * 5.2 / long) + hit * soft(rng.normal(size=n), 2600, 180) * np.exp(-t * 42)
def tick(long=.07, low=5200): n = int(long * SR); return soft(rng.normal(size=n), 14000, low) * np.exp(-np.arange(n) / SR * 60) * shape(n, .004, .01)

class Piece:
    def __init__(s, bpm, bars): s.beat = 60 / bpm; s.n = int(round(bars * 4 * s.beat * SR)); s.parts = {}
    def add(s, part, at, x, level, pan=0.):  # `at` in beats
        a = s.parts.setdefault(part, np.zeros((2, s.n))); i = int(at * s.beat * SR) + (int(rng.normal(0, .004) * SR) if part in ('koto', 'flute') else 0)
        w = np.arange(i, i + len(x)) % s.n
        for c, g in enumerate((np.cos((pan + 1) * np.pi / 4), np.sin((pan + 1) * np.pi / 4))): np.add.at(a[c], w, x * g * level)
    def mix(s, wet, name, loud):
        k = int(2.8 * SR); t = np.arange(k) / SR; out = np.zeros((2, s.n))
        for c in range(2):
            room = np.zeros(s.n); room[:k] = soft(rng.normal(size=k), 5200, 160) * np.exp(-t * 2.6) * np.clip(t / .02, 0, 1); room /= np.sqrt((room ** 2).sum())
            dry = sum(p[c] for p in s.parts.values()); send = sum(p[c] * wet.get(q, .2) for q, p in s.parts.items())
            out[c] = dry + np.fft.irfft(np.fft.rfft(send) * np.fft.rfft(room), s.n)
        out = np.tanh(out / np.sqrt((out ** 2).mean()) * loud * 1.15) / 1.15
        print(name, round(s.n / SR, 2), 's, loudness', round(20 * np.log10(np.sqrt((out ** 2).mean())), 1), 'dB, peak', round(np.abs(out).max(), 2), 'seam', round(float(np.abs(out[:, 0] - out[:, -1]).max()), 4))
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '5', str(OUT / f'{name}.ogg')], input=out.T.astype('<f4').tobytes(), check=True)

# The island: G A F#m Bm, the way so many anime songs go, and home to D. Koto, flute, a warm carpet, a drum far away. -----------------------------
p = Piece(82, 32)
CH = {'G': (43, 59, 62, 66), 'A': (45, 57, 61, 64), 'F': (42, 57, 61, 66), 'B': (47, 59, 62, 66), 'E': (40, 59, 62, 67), 'D': (38, 57, 62, 66)}
road = 'GAFB GAFB EAFB GADD'.replace(' ', '') * 2
SONG = {8: [(0, 74, 1.5), (1.5, 76, .5), (2, 78, 2)], 9: [(0, 76, 1), (1, 73, 1), (2, 69, 2)], 10: [(0, 73, 1.5), (1.5, 74, .5), (2, 73, 1), (3, 69, 1)], 11: [(0, 71, 3)],
        12: [(0, 71, 1), (1, 74, 1), (2, 79, 2)], 13: [(0, 78, 1), (1, 76, 1), (2, 74, 1), (3, 76, 1)], 14: [(0, 74, 4)],
        16: [(0, 74, 1.5), (1.5, 76, .5), (2, 78, 1), (3, 81, 1)], 17: [(0, 81, 1.5), (1.5, 78, .5), (2, 76, 2)], 18: [(0, 78, 1), (1, 76, 1), (2, 73, 2)], 19: [(0, 74, 3)],
        20: [(0, 79, 1.5), (1.5, 78, .5), (2, 74, 2)], 21: [(0, 76, 1), (1, 78, 1), (2, 73, 2)], 22: [(0, 73, 1), (1, 76, 1), (2, 78, 2)], 23: [(0, 74, 3)],
        24: [(0, 71, 1), (1, 74, 1), (2, 76, 2)], 25: [(0, 76, 1), (1, 73, 1), (2, 69, 2)], 28: [(0, 71, 1), (1, 74, 1), (2, 79, 2)], 29: [(0, 78, 1), (1, 76, 1), (2, 73, 2)], 30: [(0, 74, 5)]}
strings = {}
def koto(m): strings.setdefault(m, pluck(m)); return strings[m]
for bar, c in enumerate(road):
    bass, *up = CH[c]; at = bar * 4
    for i, m in enumerate(up): p.add('pad', at, saws(m, 4 * p.beat, .7, 1.1, 1100), .10, (i - 1) * .6)
    p.add('bass', at, saws(bass, 3.4 * p.beat, .05, .5, 320, .02, 2), .34)
    run = [up[0], up[1], up[2], up[0] + 12, up[2], up[1], up[2], up[1]]
    if bar % 4 == 3: run = [up[0], up[2], up[0] + 12, up[1] + 12, up[2] + 12, up[1] + 12, up[0] + 12, up[2]]
    for i, m in enumerate(run):
        if bar < 4 and i % 2: continue  # it begins quietly
        p.add('koto', at + i / 2, koto(m), .30 * (1.25 if i % 4 == 0 else .85), .35 * (-1) ** i)
    for b, m, long in SONG.get(bar, []): p.add('flute', at + b, flute(m, long * p.beat * .96), .15, .12)
    if bar >= 8:
        for b, l in ((0, .30), (2.5, .16)): p.add('drum', at + b, drum(58, .9, .12), l)
        for i in range(8): p.add('tick', at + i / 2, tick(), .020 + .016 * (i % 2), .4)
p.mix({'pad': .5, 'koto': .5, 'flute': .8, 'drum': .5, 'bass': .05, 'tick': .3}, 'music_calm', .17)

# The bosses: D minor, a restless string figure, big drums, horns that call and are answered. -----------------------------------------------------
p = Piece(148, 32)
CH = {'D': (38, 62, 65, 69), 'B': (34, 62, 65, 70), 'C': (36, 60, 64, 67), 'G': (43, 62, 67, 70), 'A': (33, 61, 64, 69)}
road = 'DDBC DDGA DBCD GBAA'.replace(' ', '') * 2
CALL = {0: [(0, 62, 1.5), (1.5, 65, .5), (2, 69, 2)], 1: [(0, 67, 1), (1, 65, 1), (2, 62, 2)], 2: [(0, 65, 1.5), (1.5, 67, .5), (2, 70, 2)], 3: [(0, 72, 1), (1, 70, 1), (2, 67, 2)],
        4: [(0, 69, 3), (3, 67, 1)], 5: [(0, 65, 2), (2, 62, 2)], 6: [(0, 67, 1.5), (1.5, 70, .5), (2, 74, 2)], 7: [(0, 73, 4)]}
big, mid, small = drum(46, 1.3, .35), drum(74, .7, .45), drum(120, .3, .6, .8)
bite = {}
def bow(m):
    if m not in bite: bite[m] = saws(m, .085, .006, .06, 3200, .05, 3)
    return bite[m]
for bar, c in enumerate(road):
    bass, *up = CH[c]; at = bar * 4
    for i in range(16): p.add('bows', at + i / 4, bow([up[0], up[0], up[1], up[0], up[2], up[0], up[1], up[0]][i % 8] - (12 if bar % 8 < 4 else 0)), .30 if i % 4 == 0 else .18, -.35)
    for i in range(8): p.add('bass', at + i / 2, saws(bass, .16, .004, .08, 520, .03, 2), .42 if i % 4 == 0 else .28)
    if bar >= 8:
        for i, m in enumerate(up): p.add('choir', at, saws(m + 12, 4 * p.beat, .25, .5, 900, .14), .07, (i - 1) * .7)
    if bar % 16 >= 8 or bar >= 16:
        for b, m, long in CALL[bar % 8] if bar % 16 >= 8 else CALL[bar % 8][:1]:
            for o in (0, -12): p.add('horn', at + b, saws(m + o, long * p.beat * .9, .05, .2, 1500, .06, 4), .13, .25)
    for b, d, l in ((0, big, .75), (.75, mid, .25), (1.5, mid, .4), (2, big, .55), (2.75, mid, .25), (3, mid, .4), (3.5, small, .3), (3.75, small, .3)): p.add('drum', at + b, d, l, 0 if d is big else .3)
    if bar % 8 == 7:
        for i in range(8): p.add('drum', at + 2 + i / 4, small, .15 + .05 * i, -.3)
    for i in range(8): p.add('tick', at + i / 2, tick(.05, 6500), .05 if i % 2 else .03, .5)
p.mix({'bows': .25, 'bass': .04, 'choir': .7, 'horn': .5, 'drum': .3, 'tick': .15}, 'music_boss', .2)
