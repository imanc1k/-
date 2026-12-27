"""The six buttons of the devourer, painted from his own shapes: textures/prism_icons.png, one row of 164 x 166 pixels like the sheets of the other heroes.
/opt/bpy/bin/python src/prism_icons.py"""
import json, struct
from pathlib import Path
import cv2, numpy as np

HERE = Path(__file__).parent.parent
S = 656  # one picture is drawn four times as large
KEYS = [(255, 58, 72), (255, 126, 30), (255, 214, 46), (96, 236, 76), (36, 232, 190), (44, 190, 255), (70, 104, 255), (168, 74, 255), (255, 66, 200)]
def hue(x):
    k = x % 1 * 9; i = int(k); return np.array(KEYS[i % 9]) * (1 - k + i) + np.array(KEYS[(i + 1) % 9]) * (k - i)

data = (HERE / 'models/prism.glb').read_bytes(); size = struct.unpack('<I', data[12:16])[0]; head, body = json.loads(data[20:20 + size]), data[28 + size:]
def read(i):
    a = head['accessors'][i]; v = head['bufferViews'][a['bufferView']]; w = {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
    return np.frombuffer(body, {5126: np.float32, 5123: np.uint16, 5125: np.uint32}[a['componentType']], a['count'] * w, v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, w)
SHAPES = {}
for n in head['nodes']:
    if 'mesh' in n: SHAPES[n['name']] = np.concatenate([read(p['attributes']['POSITION'])[read(p['indices']).ravel()].reshape(-1, 3, 3) for p in head['meshes'][n['mesh']]['primitives']])

def turn(x, y, z):
    x, y, z = np.radians((x, y, z)); c, s = np.cos, np.sin
    return np.array([[c(z), -s(z), 0], [s(z), c(z), 0], [0, 0, 1]]) @ np.array([[c(y), 0, s(y)], [0, 1, 0], [-s(y), 0, c(y)]]) @ np.array([[1, 0, 0], [0, c(x), -s(x)], [0, s(x), c(x)]])
class Icon:
    def __init__(self): self.im, self.a, self.glow = np.zeros((S, S, 3), np.float32), np.zeros((S, S), np.float32), np.zeros((S, S, 3), np.float32)
    def lay(self, mask, color, glow=0.):  # a layer with a dark outline
        edge = cv2.GaussianBlur(cv2.dilate(mask, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (23, 23))), (0, 0), 1.5)[..., None] / 255.; m = mask[..., None] / 255.
        self.im = self.im * (1 - edge) + np.array((14, 10, 40)) * edge; self.a = np.maximum(self.a, edge[..., 0]); self.im = self.im * (1 - m) + color * m
        if glow: self.glow += cv2.GaussianBlur((color * m).astype(np.float32), (0, 0), 26) * glow
    def shape(self, name, at, scale, angles, color, top=None, soft=1., bare=False):  # color at the bottom, `top` at the upper end of the shape
        t = SHAPES[name] * scale; along = SHAPES[name][..., 1].mean(1); along = (along - along.min()) / max(np.ptp(along), 1e-6)
        p = t @ turn(*angles).T; n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); n /= np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-9)
        light = .62 + .5 * np.abs(n @ np.array((.35, .62, .7))); mask, col = np.zeros((S, S), np.uint8), np.zeros((S, S, 3), np.float32); color, top = np.array(color, float), np.array(color if top is None else top, float)
        for i in np.argsort(p[:, :, 2].mean(1)):
            q = np.round(np.stack([S / 2 + (p[i, :, 0] + at[0]) * S / 2, S / 2 - (p[i, :, 1] + at[1]) * S / 2], 1) * 8).astype(np.int32); c = (color * (1 - along[i]) + top * along[i]) * (light[i] if soft else 1)
            cv2.fillPoly(mask, [q], 255, cv2.LINE_AA, 3); cv2.fillPoly(col, [q], c.clip(0, 255).tolist(), cv2.LINE_AA, 3)
        if bare: m = mask[..., None] / 255.; self.im = self.im * (1 - m) + col * m  # no outline of its own
        else: self.lay(mask, col, .55 if soft else .8)
    def done(self):
        y, x = np.mgrid[0:S, 0:S]; r = np.hypot(x - S / 2, y - S / 2) / (S / 2); fade = np.clip((1 - r) / .35, 0, 1)[..., None]
        g = self.glow * fade; ga = g.max(-1).clip(0, 255) / 255 * .85; a = self.a + (1 - self.a) * ga; back = g / np.maximum(g.max(-1, keepdims=True), 1) * 255
        rgb = (self.im * self.a[..., None] + g * .25 * self.a[..., None] + back * ((1 - self.a) * ga)[..., None]) / np.maximum(a, 1e-3)[..., None]
        return cv2.resize(np.dstack([rgb.clip(0, 255), a * 255]).astype(np.float32), (164, 166), interpolation=cv2.INTER_AREA).clip(0, 255).astype(np.uint8)
    def arc(self, r, wide, a, b, colors):
        n = 90; mask, col = np.zeros((S, S), np.uint8), np.zeros((S, S, 3), np.float32)
        for i in range(n):
            u, v = np.radians(a + (b - a) * i / n), np.radians(a + (b - a) * (i + 1.3) / n); w = wide * np.sin(np.pi * (i + .5) / n) ** .7
            q = [(S / 2 + S / 2 * k * np.cos(t), S / 2 - S / 2 * k * np.sin(t)) for t, k in ((u, r), (v, r), (v, r - w), (u, r - w))]; q = np.round(np.array(q) * 8).astype(np.int32)
            cv2.fillPoly(mask, [q], 255, cv2.LINE_AA, 3); cv2.fillPoly(col, [q], colors(i / n).tolist(), cv2.LINE_AA, 3)
        self.lay(mask, col, .7)

NIGHT, STEEL, ICE = (52, 44, 112), (112, 96, 196), (235, 250, 255)
def sword(k, at, scale, angle, light=(60, 220, 255), roll=0): k.shape('PrismSword', at, scale, (0, roll, angle), NIGHT, STEEL); k.shape('PrismSwordLit', at, scale, (0, roll, angle), light, ICE)
def feather(k, name, at, scale, angle, x): c = hue(x); k.shape('PrismShard' + name, at, scale, (0, 0, angle), c, c * .5 + 127); k.shape('PrismCore' + name, at, scale * np.array((.8, .9, 1)), (0, 0, angle), ICE, soft=0, bare=True)
icons = []
k = Icon(); k.arc(.92, .2, 200, 340, lambda t: hue(.5 + .4 * t)); k.shape('PrismCrystal', (.06, .3), np.array((.95, .56, .9)), (0, 20, -12), (255, 110, 30), (255, 226, 90)); k.shape('PrismHand', (.12, -.86), 1.0, (8, 0, 4), (92, 50, 190), (190, 90, 255)); icons.append(k)  # the theft
k = Icon()
for i in (0, 4, 1, 3, 2): feather(k, 'BA'[i % 2], ((i - 2) * .07, -.72), np.array((1.9, 1.45 - .2 * abs(i - 2), 1)), (2 - i) * 27, (.97, .12, .34, .55, .74)[i])
icons.append(k)  # the feathers
k = Icon(); k.arc(.95, .3, 250, 390, lambda t: hue(.05 + .75 * t)); sword(k, (-.66, -.66), np.array((2.0, 1.86, 1)), -45); icons.append(k)  # the blade
k = Icon()
for s in (1, -1):
    for i in range(5):
        c = hue(.72 - .15 * i); k.shape('PrismShard' + 'BA'[i % 2], (s * (.42 - .07 * i), .22 - .1 * i), np.array((s * 1.4, .76 - .05 * i, 1)), (0, 0, -s * (22 + 27 * i)), c, c * .5 + 127)
sword(k, (0, .74), np.array((1.9, 1.5, 1)), 180); icons.append(k)  # the dive
k = Icon()
for i in range(6):
    a = np.radians(60 * i + 30); b = a + np.pi / 3; m = np.zeros((S, S), np.uint8); q = np.round(np.array([(S / 2 + S / 2 * r * np.cos(t), S / 2 - S / 2 * r * np.sin(t)) for t, r in ((a, .86), (b, .86), (b, .5), (a, .5))]) * 8).astype(np.int32); cv2.fillPoly(m, [q], 255, cv2.LINE_AA, 3); k.lay(m, np.ones((S, S, 3)) * hue(i / 6 + .1), .5)
m = np.zeros((S, S), np.uint8); q = np.round(np.array([(S / 2 + S / 2 * .46 * np.cos(np.radians(60 * i + 30)), S / 2 - S / 2 * .46 * np.sin(np.radians(60 * i + 30))) for i in range(6)]) * 8).astype(np.int32); cv2.fillPoly(m, [q], 255, cv2.LINE_AA, 3); y, x = np.mgrid[0:S, 0:S]; k.lay(m, np.dstack([90 + 150 * ((x - y) / S > -.12) * ((x - y) / S < .1) + 0 * x, 200 + 0 * x, 255 + 0 * x]), .3)
icons.append(k)  # the mirror
k = Icon()
for i in range(10):
    c = hue(i / 10); k.shape('PrismShardB', (.3 * np.sin(np.radians(36 * i)), .3 * np.cos(np.radians(36 * i))), np.array((1.4, .62, 1)), (0, 0, -36 * i), c, c * .4 + 150)
sword(k, (0, -.62), np.array((2.3, 1.44, 1)), 0, (255, 255, 255)); icons.append(k)  # all elements

sheet = np.zeros((1024, 1024, 4), np.uint8)
for i, k in enumerate(icons): sheet[2:168, (3, 174, 345, 515, 686, 857)[i]:][:, :164] = k.done()
cv2.imwrite(str(HERE / 'textures/prism_icons.png'), cv2.cvtColor(sheet, cv2.COLOR_RGBA2BGRA))
