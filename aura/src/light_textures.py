"""Light for Beams: a rushing stream and two flashes of lightning, white on transparent, tinted in the game.
A Beam lays the height of its picture along its length, so everything here runs from top to bottom.
python light_textures.py OUT_DIR   writes fx_stream.png (repeats along its height), fx_bolt.png and fx_bolt_b.png (both ends in the middle)"""
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = sys.argv[1]


def save(name, light):
    light = np.clip(light, 0, 1)
    white = np.full(light.shape, 255, np.uint8)
    Image.fromarray(np.dstack([white] * 3 + [(light * 255).round().astype(np.uint8)])).save(f'{OUT}/{name}.png')


def stream(wide=512, high=1024):
    dice = np.random.default_rng(5)
    v = ((np.arange(wide) + .5) / wide * 2 - 1)[None, :].astype(np.float32)
    u = (np.arange(high) / high * 2 * np.pi)[:, None].astype(np.float32)  # whole waves along the height: no seam
    light = .42 * np.exp(-(v / .34) ** 2) + .3 * np.exp(-(v / .1) ** 2)
    light = light * (1 + .16 * np.sin(u + 3 * v) + .12 * np.sin(2 * u - 5 * v + 1))
    for i in range(64):  # threads of light, each with gaps that rush along it
        at, thin = dice.normal(0, .34), dice.uniform(.004, .03) * (1 if i % 4 else 2.4)
        path = at * (1 + .1 * np.sin(u + dice.uniform(0, 6.28))) + .02 * np.sin(2 * u + dice.uniform(0, 6.28))
        gaps = .5 + .5 * np.sin(dice.integers(1, 5) * u + dice.uniform(0, 6.28))
        light = light + dice.uniform(.25, .8) * gaps ** dice.uniform(1.5, 5) * np.exp(-((v - path) / thin) ** 2) * np.exp(-(at / .62) ** 2)
    edge = np.clip((1 - np.abs(v)) / .5, 0, 1)
    save('fx_stream', 1 - np.exp(-1.5 * light * edge * edge * (3 - 2 * edge)))


def crooked(dice, a, b, rough):  # from a to b, broken again and again
    points = [np.array(a, float), np.array(b, float)]
    while rough > 1.2:
        longer = []
        for p, q in zip(points, points[1:]):
            d = q - p
            longer += [p, (p + q) / 2 + np.array([-d[1], d[0]]) / (np.hypot(*d) + 1e-6) * dice.normal(0, rough)]
        points, rough = longer + [points[-1]], rough * .62
    return points


def bolt(name, seed, wide=256, high=1024, fine=2):
    dice = np.random.default_rng(seed)
    w, h = wide * fine, high * fine
    main = crooked(dice, (w / 2, 0), (w / 2, h), w * .2)
    main = [np.array([np.clip(p[0], w * .2, w * .8), p[1]]) for p in main]
    paths = [(main, 5.5)]
    for i in range(7):  # branches leave it downwards and get thinner
        k = int(len(main) * (.08 + .8 * (i + dice.uniform(0, .8)) / 7))
        side = 1 if i % 2 else -1
        end = main[k] + np.array([side * dice.uniform(.18, .34) * w, dice.uniform(.05, .13) * h])
        end[0] = np.clip(end[0], w * .06, w * .94)
        paths.append((crooked(dice, main[k], end, w * .035), 3.2))
    sharp = Image.new('L', (w, h))
    pen = ImageDraw.Draw(sharp)
    for points, thick in paths:
        count = len(points) - 1
        for i, (p, q) in enumerate(zip(points, points[1:])):
            now = thick * fine * (.8 + .2 * np.sin(i * 40 / count + seed) if thick > 5 else 1 - .8 * i / count)
            pen.line([tuple(p), tuple(q)], fill=255, width=max(round(now), 1))
            r = now / 2
            pen.ellipse([q[0] - r, q[1] - r, q[0] + r, q[1] + r], fill=255)
    sharp = sharp.resize((wide, high), Image.LANCZOS)
    light = np.asarray(sharp, np.float32) / 255
    for far, strong in ((3, 1.1), (9, 1.3), (24, 1.5)):  # its glow
        light = light + strong * np.asarray(sharp.filter(ImageFilter.GaussianBlur(far)), np.float32) / 255
    v = np.abs((np.arange(wide) + .5) / wide * 2 - 1)[None, :]
    save(name, (1 - np.exp(-1.25 * light)) * np.clip((1 - v) / .16, 0, 1))


stream()
bolt('fx_bolt', 4)
bolt('fx_bolt_b', 11)
