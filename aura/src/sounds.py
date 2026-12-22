"""Synthesised combat sounds. Usage: sounds.py OUT_DIR (writes whoosh.wav, thunder.wav)"""
import numpy as np, wave, sys
sr = 44100; r = np.random.default_rng(8)
def band(x, lo, hi):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1/sr); return np.fft.irfft(F*np.exp(-((np.log(f+1)-np.log((lo*hi)**.5))/np.log((hi/lo)**.5))**2), len(x))
def save(n, x):
    x = np.tanh(x/np.abs(x).max()*1.6); x = x/np.abs(x).max()*.9; w = wave.open(f"{sys.argv[1]}/{n}.wav", 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr); w.writeframes((x*32767).astype('<i2').tobytes()); w.close()
n = int(sr*.32); t = np.arange(n)/n; q = r.normal(size=n)
env = np.sin(np.pi*t**.7)**3; save("whoosh", (band(q, 300, 900)*(1-t)*1.5+band(q, 1200, 4000)*np.exp(-((t-.45)/.18)**2))*env)
n = int(sr*2.2); t = np.arange(n)/sr; q = r.normal(size=n); norm = lambda x: x/np.abs(x).max()
crackle = q*np.exp(-t/.05)*(r.random(n) > .5); boom = np.sin(2*np.pi*np.cumsum(32+90*np.exp(-t/.06))/sr)*np.exp(-t/.4)
rumble = norm(band(q, 40, 220))*np.exp(-t/.6)*(.7+.3*np.sin(2*np.pi*7*t)); snap = norm(band(q, 1500, 7000))*sum(np.exp(-np.abs(t-d)/.012) for d in (.0, .06, .12, .19))
save("thunder", (.5*norm(crackle)+1.1*boom+.9*rumble+.5*snap)*np.minimum(1, (n-np.arange(n))/9000))
