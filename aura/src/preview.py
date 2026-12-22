"""Composite the textures over the character like Roblox emitters/beams would. Usage: preview.py TEX_DIR RENDER_DIR OUT.mp4"""
import sys, subprocess, numpy as np, cv2
from multiprocessing import Pool
cv2.setNumThreads(1)
tex, rd, out = sys.argv[1:4]
N, FPS, DUR = 720, 30, 5.0
CX, GY, ST = 360, 582, 67.0            # feet centre, ground line, pixels per stud
ON, OFF = .6, 4.3
def load(n):
    a = cv2.imread(f"{tex}/{n}.png", -1).astype(np.float32)/255
    return a[..., :3]*a[..., 3:]
sheet = load("aura_energy_flipbook_4x4")
flip = [sheet[r*256:r*256+256, c*256:c*256+256] for r in range(4) for c in range(4)]
beam, haze, spark = load("aura_lightning_beam"), load("aura_haze"), load("aura_spark")
rdimg = lambda n: cv2.resize(cv2.imread(f"{rd}/{n}.png", -1).astype(np.float32)/255, (N, N), interpolation=cv2.INTER_AREA)
amb, lit, matte = rdimg("ambient")[..., :3], rdimg("lit")[..., :3], rdimg("matte")[..., 3:]
amb = amb*(.45 + .55*matte)
rng = np.random.default_rng(4)

def quad(dst, im, pts, gain):
    h, w = im.shape[:2]
    M = cv2.getAffineTransform(np.float32([[0,0],[w,0],[0,h]]), np.float32(pts))
    dst += cv2.warpAffine(im, M, (N, N), flags=cv2.INTER_LINEAR)*gain
def sprite(dst, im, x, y, size, rot, gain, pivot=(.5,.5)):
    c, s = np.cos(rot), np.sin(rot)
    f = lambda u, v: (x+((u-pivot[0])*c-(v-pivot[1])*s)*size, y+((u-pivot[0])*s+(v-pivot[1])*c)*size)
    quad(dst, im, [f(0,0), f(1,0), f(0,1)], gain)

def emit(rate, life, **kw):
    P = []
    for t0 in np.arange(ON, OFF, 1/rate): P.append(dict(t0=t0, life=rng.uniform(*life), **{k: rng.uniform(*v) for k, v in kw.items()}))
    return P
E = emit(9, (.8,1.2), x=(-.5,.5), size=(6.2,8.6), rot=(-.22,.22), f=(0,16), layer=(0,1), flipx=(0,1))
H = emit(7, (1.,1.6), x=(-1.6,1.6), y=(.3,3.5), size=(4,7), rot=(0,6.28), vy=(.6,1.6), layer=(0,1))
K = emit(38, (.5,1.1), x=(-2.4,2.4), y=(0,3), size=(.25,.75), vx=(-.8,.8), vy=(2,5.5), layer=(0,1))
ease = lambda a, b, x: (lambda t: t*t*(3-2*t))(np.clip((x-a)/(b-a), 0, 1))

def frame(i):
    t = i/FPS
    env = ease(ON, ON+.12, t)*(1-ease(OFF, OFF+.5, t)); burst = np.exp(-(t-ON)/.13) if t >= ON else 0
    L = [np.zeros((N,N,3), np.float32), np.zeros((N,N,3), np.float32)]
    px = lambda x, y: (CX+x*ST, GY-y*ST)
    for p in E:
        a = (t-p['t0'])/p['life']
        if 0 <= a < 1:
            im = flip[int(p['f']+a*16) % 16]; im = im[:, ::-1] if p['flipx'] > .5 else im
            front = p['layer'] > .68
            sprite(L[front], im, *px(p['x'], -.15), p['size']*ST*(.75+.35*a), p['rot'], ease(0,.15,a)*(1-ease(.6,1,a))*(.55 if front else .95), (.5,1))
    for p in H:
        a = (t-p['t0'])/p['life']
        if 0 <= a < 1: sprite(L[p['layer']>.8], haze, *px(p['x'], p['y']+p['vy']*a), p['size']*ST, p['rot']+a*.5, .20*np.sin(np.pi*a))
    for p in K:
        s = t-p['t0']; a = s/p['life']
        if 0 <= a < 1: sprite(L[p['layer']>.5], spark, *px(p['x']+p['vx']*s, p['y']+p['vy']*s), p['size']*ST*(1-.6*a), 0, 1-a)
    if env > .05:                       # beams re-roll their endpoints every 3 frames
        r = np.random.default_rng(1000+i//3)
        for j in range(5):
            if r.random() < .3: continue
            sd = r.choice([-1,1])
            A = np.array(px(sd*r.uniform(.9,2.2), r.uniform(0,2.2))); B = np.array(px(r.choice([-1,1])*r.uniform(.6,2.6), r.uniform(2.4,6.2)))
            d = B-A; l = np.hypot(*d); nrm = np.array([-d[1], d[0]])/l*max(l*.32, 40)*r.choice([-1,1])
            quad(L[int(r.random()<.4)], beam, [A-nrm/2, B-nrm/2, A+nrm/2], env*(.9-.25*(i%3)))
    if t >= ON and t < ON+.6:           # activation: expanding ground ring + flash
        q = (t-ON)/.6; y, x = np.mgrid[0:N,0:N]; e = np.hypot((x-CX)/ST, (y-GY)/ST/.28)
        L[0] += (np.exp(-((e-7*q**.5)/.28)**2)*(1-q)**1.5*1.2)[...,None]*np.float32([1,.8,.45])
    flick = .8+.2*np.sin(t*37)*np.sin(t*23+1)+.12*np.random.default_rng(i//2).normal()
    base = amb + lit*(env*flick*.85+burst*1.3)
    img = (base + L[0])*(1-matte) + base*matte + L[1] + L[0]*matte*.06
    img += burst*.22*np.float32([1,.75,.4])
    small = cv2.resize(np.maximum(img-.45,0), (N//4,N//4), interpolation=cv2.INTER_AREA)
    bloom = cv2.GaussianBlur(small,(0,0),4)*.55 + cv2.GaussianBlur(small,(0,0),14)*.5
    img += cv2.resize(bloom, (N,N))
    img = np.where(img > .8, .8+.2*np.tanh((img-.8)/.2*.6), img)
    return (np.clip(img,0,1)*255+.5).astype(np.uint8).tobytes()

if __name__ == "__main__":
    ff = subprocess.Popen(f"ffmpeg -v error -y -f rawvideo -pix_fmt bgr24 -s {N}x{N} -r {FPS} -i - -c:v libx264 -crf 16 -pix_fmt yuv420p -movflags +faststart".split()+[out], stdin=subprocess.PIPE)
    with Pool(4) as p:
        for b in p.imap(frame, range(int(FPS*DUR)), 4): ff.stdin.write(b)
    ff.stdin.close(); sys.exit(ff.wait())
