"""The smoke of the atom vortex: a funnel of glowing cloud that turns once in 16 pictures, marched through ray by ray.
python3 vortex_texture.py [OUT.png] [size of one picture]"""
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from PIL import Image

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / 'textures/ult_vortex_4x4.png'
N = int(sys.argv[2]) if len(sys.argv) > 2 else 256
STEPS, TILT, ARMS = 72, np.radians(7), 4
PALE, MAIN, DEEP = (np.array(c) / 255 for c in ((250, 225, 255), (212, 80, 255), (92, 24, 225)))
G = 32
cloud = np.random.default_rng(5).random((G, G, G)).astype(np.float32)


def noise(x, y, z):  # smooth random numbers 0..1 that repeat every G steps
    i, j, k = (np.floor(a).astype(np.int32) for a in (x, y, z))
    u, v, w = (t * t * (3 - 2 * t) for t in (x - i, y - j, z - k))
    total = 0
    for a in (0, 1):
        for b in (0, 1):
            for c in (0, 1):
                total = total + cloud[(i + a) % G, (j + b) % G, (k + c) % G] * (u if a else 1 - u) * (v if b else 1 - v) * (w if c else 1 - w)
    return total


def radius(h):  # of the funnel, in heights of the picture
    return .085 + .045 * h + .27 * np.clip(h, 0, 1) ** 2.1


def frame(number):
    s = (np.arange(N, dtype=np.float32) + .5) / N
    u, v = np.meshgrid(s - .5, 1 - s)
    v = (v - .09) / .89
    color, clear = np.zeros((N, N, 3), np.float32), np.ones((N, N), np.float32)
    turn = -number / 16 * 2 * np.pi  # against the climb: the threads seem to run upwards
    shift = np.random.default_rng(1).random((N, N), np.float32)  # hides the steps
    for step in range(STEPS):  # from the front to the back
        depth = (step + shift) / STEPS - .5
        h, z = v - depth * np.sin(TILT), -depth
        rho, theta = np.hypot(u, z) + 1e-5, np.arctan2(z, u)
        up, r = h.clip(0, 1.1), radius(h)
        spin = theta - turn - 9.5 * up ** .72  # stays the same along a line of the flow: the higher, the further round
        c, d = np.cos(spin), np.sin(spin)
        puff = .5 * noise(c * 2.4 + 9, d * 2.4 + 9, h * 6 + 3) + .3 * noise(c * 5 + 5, d * 5 + 21, h * 15 + rho * 14) + .2 * noise(c * 10 + 17, d * 10 + 3, h * 30 + rho * 34)
        wisp = noise(c * 9 + 11, d * 9 + 13, h * 3.5 + rho * 18) * .6 + noise(c * 19 + 27, d * 19 + 25, h * 6 + rho * 30) * .4  # long threads along the flow
        arm = .5 + .5 * np.cos(ARMS * spin + 5 * puff)
        shell = np.exp(-((rho - r * (.8 + .42 * puff)) / (.014 + .055 * up)) ** 2)
        inside = np.exp(-(rho / (r * .7)) ** 2) * .12
        ends = np.clip(h / .04, 0, 1) * np.clip((1.02 - h) / .3, 0, 1) ** 1.3
        skirt = np.exp(-((h - .01) / (.02 + .1 * puff * rho)) ** 2) * np.exp(-((rho - .15) / .11) ** 2) * np.clip(puff * 2.4 - .6, 0, 1.5) * np.clip((.45 - rho) / .1, 0, 1)
        thread = np.clip(wisp * 2.6 - .85, 0, 1.3)
        body = shell * (.22 + 1.1 * arm ** 1.6) * (.25 + thread) * np.clip(puff * 2.4 - .5, 0, 1.4)
        a = 1 - np.exp(-((body + inside * (.3 + thread)) * ends + skirt * .8) * 40 / STEPS)
        bright = np.clip((arm * thread) ** 1.7 * shell * 2.4, 0, 1)[..., None]
        mid = np.clip(arm * .7 + thread * .6 + puff * .3 - .2, 0, 1)[..., None]
        tint = ((DEEP * (1 - mid) + MAIN * mid) * (1 - bright) + PALE * bright) * (1.02 - .5 * depth)[..., None]
        color += tint * (a * clear)[..., None]
        clear *= 1 - a
    alpha = 1 - clear
    edge = np.clip((.5 - np.abs(u)) / .05, 0, 1)
    top = np.clip((1.02 - v) / (.1 + .16 * noise(u * 9 + 7 + np.cos(turn), v * 3, np.full_like(u, 9 + np.sin(turn)))), 0, 1)  # frays out, no straight cut
    edge = edge * top * top * (3 - 2 * top)
    rgb = color / np.maximum(alpha, 1e-4)[..., None]
    alpha = np.clip(alpha * 1.12, 0, 1) * edge
    return np.dstack([np.clip(rgb, 0, 1), alpha])


if __name__ == '__main__':
    with Pool() as pool: frames = pool.map(frame, range(16))
    sheet = np.concatenate([np.concatenate(frames[r * 4:r * 4 + 4], 1) for r in range(4)])
    Image.fromarray((sheet * 255 + .5).astype(np.uint8)).save(OUT)
    print(OUT, sheet.shape)
