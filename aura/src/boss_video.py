"""Finishes the entrance video: glow, film bars, title and sound. Usage: boss_video.py FRAMES SOUNDS OUT.mp4"""
import sys, glob, subprocess, wave, numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageChops
F, SND, OUT = sys.argv[1:4]; FPS, SR = 24, 44100; files = sorted(glob.glob(F+'/*.png')); W, H = Image.open(files[0]).size; T = len(files)/FPS
font = ImageFont.truetype(subprocess.run(['fc-match', '-f', '%{file}', 'DejaVu Sans:bold'], capture_output=True, text=True).stdout, H//10); ss = lambda a, b, x: (lambda t: t*t*(3-2*t))(min(max((x-a)/(b-a), 0), 1))
rng = np.random.default_rng(1); N = int(SR*T)+SR; mix = np.zeros(N)
def add(s, at, gain): i = int(at*SR); s = s[:N-i]; mix[i:i+len(s)] += s*gain
def ogg(n, speed): x = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f'{SND}/{n}.ogg', '-ac', '1', '-ar', str(int(SR/speed)), '-f', 's16le', '-'], capture_output=True).stdout, np.int16)/32768; return x
def low(x, f): X = np.fft.rfft(x); q = np.fft.rfftfreq(len(x), 1/SR); return np.fft.irfft(X/(1+(q/f)**4), len(x))
t = np.arange(N)/SR; rum = low(rng.normal(size=N), 60); rum /= np.abs(rum).max(); mix += rum*np.interp(t, [0, 1, 2.9, 3.3, 4.5, 9], [.1, .45, .8, .9, .15, .08])
def roar(d):
    n = int(d*SR); t = np.arange(n)/SR; f = 58+34*np.sin(np.pi*np.minimum(t/d*1.2, 1))+7*low(rng.normal(size=n), 12)*30; ph = 2*np.pi*np.cumsum(f)/SR; s = sum(np.sin(ph*k+k)/k**.75 for k in range(1, 26)); s *= 1+.55*np.sin(ph*.5)+.3*np.sin(2*np.pi*31*t); br = rng.normal(size=n); s = np.tanh(s*.55)+low(br, 1800)*1.1; s = low(s, 1500)*np.interp(t/d, [0, .06, .6, 1], [0, 1, .8, 0]); return s/np.abs(s).max()
for a, n, sp, g in ((1.5, 'hit', .5, .9), (2.1, 'hit', .45, 1.), (3.1, 'thunder', .7, 1.), (3.15, 'hit', .4, 1.), (4.2, 'whoosh', .5, .9), (4.7, 'thunder', 1.2, .6), (5.4, 'thunder', .6, .5), (7.6, 'thunder', 1.4, .2)): add(ogg(n, sp), a, g)
add(roar(1.9), 5.3, .95); mix = np.tanh(mix*.9)[:int(SR*T)]; w = wave.open(F+'/sound.wav', 'wb'); w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((mix*32000).astype(np.int16).tobytes()); w.close()
p = subprocess.Popen(['ffmpeg', '-v', 'error', '-y', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-i', F+'/sound.wav', '-c:v', 'libx264', '-crf', '18', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '160k', '-movflags', '+faststart', '-shortest', OUT], stdin=subprocess.PIPE)
for i, f in enumerate(files):
    s = i/FPS; im = Image.open(f).convert('RGB'); q = im.resize((W//4, H//4), Image.BILINEAR).point([max(0, min(255, int((v-150)*2.1))) for v in range(256)]*3)
    for r, g in ((3, .75), (9, .55)): im = ImageChops.screen(im, q.filter(ImageFilter.GaussianBlur(r)).resize((W, H), Image.BILINEAR).point([int(v*g) for v in range(256)]*3))
    d = ImageDraw.Draw(im); bar = int(H*.085*ss(0, .4, s)*(1-ss(T-.5, T, s))); d.rectangle((0, 0, W, bar-1), fill=0) if bar else None; d.rectangle((0, H-bar, W, H), fill=0) if bar else None
    k = ss(5.5, 5.75, s)*(1-ss(7.0, 7.4, s))
    if k > 0:
        L = Image.new('L', (W, H)); g = ImageDraw.Draw(L); x, y = W/2-(1-ss(5.5, 5.75, s))*W*.2, H*.80; g.text((x, y), 'ГРОЗОВОЙ ДРАКОН', font=font, anchor='mm', fill=255); im.paste((12, 20, 60), (0, 0), L.filter(ImageFilter.MaxFilter(7)).point(lambda v: int(v*k))); im.paste((205, 232, 255), (0, 0), L.point(lambda v: int(v*k)))
    fade = ss(0, .3, s); p.stdin.write((im if fade >= 1 else im.point(lambda v: int(v*fade))).tobytes())
p.stdin.close(); p.wait()
