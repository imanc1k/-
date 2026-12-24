"""The new lightning hero: a rod, a bracer, a shoulder guard, a thunder drum, pieces of a bolt that has frozen. python (with bpy) storm_meshes.py OUT.glb PALETTE.png [PREVIEW]
Up is z, forward is y. Palette rows of sculpt.py: 'iron' (dark steel with worn edges) and 'spark' (what is charged)."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]


def steel(seed, lift=0.):  # forged: dark, bright where it is worn, a little dirt
    def tone(v, free):
        top = smooth(-.6, .7, v[:, 2] / max(np.abs(v[:, 2]).max(), .01))
        return np.clip(lift + .1 + .1 * top + .07 * waves(v * 7, seed) + .05 * waves(v * 23, seed + 2) + .5 * smooth(.76, 1., free) ** 2 - .3 * smooth(.55, .28, free), .03, .97)
    return tone
def forged(c, triangles, seed, lift=0.): return c.mesh(triangles, 'iron', steel(seed, lift)).split(.02, seed)
def ring(z, a, b, high, sides=10, tone=(.35, .7, .6, .3), row='iron', at=(0, 0)):  # a turned ring round the z axis
    p = [(at[0], at[1], z + h * high) for h in (-.5, -.2, .2, .5)]
    return sweep(p, (a, b, b, a), sides, tone, row, flat=True)


def rod():  # 1 high, stands on its tip at z = -.5; three prongs above
    m = sweep([(0, 0, -.5), (0, 0, -.36), (0, 0, -.33)], (0, .034, .02), 6, (.9, .6, .4), 'iron', flat=True)
    m = m + sweep([(0, 0, -.35), (0, 0, .2)], (.017, .015), 6, (.34, .5), 'iron', flat=True)
    for i, z in enumerate((-.3, -.08, .02, .12)): m = m + ring(z, .026, .05 - .005 * i, .034, 8)
    coil = [(math.cos(k * .9) * .027, math.sin(k * .9) * .027, -.27 + .17 * k / 28) for k in range(29)]; m = m + sweep(coil, [.007] * 29, 4, .62, 'spark')
    m = m + ring(.22, .02, .045, .05, 8, (.5, .9, .9, .5), 'spark')
    for i in range(3):
        a = 2 * math.pi * i / 3; d = np.array([math.cos(a), math.sin(a), 0]); u = np.array([0, 0, 1])
        m = m + sweep([d * .01 + u * .23, d * .07 + u * .28, d * .085 + u * .36, d * .05 + u * .45], (.018, .017, .013, 0), 5, (.3, .5, .65, .95), 'iron', flat=True)
    return m + sweep([u * .22, u * .34, u * .5], (.014, .016, 0), 5, (.6, .85, 1), 'spark', flat=True)


def bracer():  # round an arm that runs along z (radius 1), 2 high; its back looks along +y
    c = Clay((-1.5, -1.5, -1.25), (1.5, 1.75, 1.25), .042); p = c.p
    a = np.arctan2(p[..., 0], p[..., 1]); rad = np.hypot(p[..., 0], p[..., 1]); z = p[..., 2]; wide = 1.02 + .1 * z
    d = np.maximum(np.abs(rad - wide) - .075, np.abs(z + .1 * np.cos(a * 2)) - .9)
    for k in (-.78, .82): d = np.minimum(d, np.maximum(np.abs(rad - wide - .06) - .12, np.abs(z - k + .1 * np.cos(a * 2)) - .085))
    keel = np.maximum(np.maximum(rad - wide - .42 * smooth(-.8, .5, z) * (1 - smooth(.62, .95, z)) - .08, -(rad - wide + .05)), np.abs(p[..., 0]) - .085); d = np.minimum(d, np.where(p[..., 1] > 0, keel, 9))
    for s in (-1, 1): d = np.minimum(d, np.maximum(np.abs(rad - wide - .1) - .08, np.maximum(np.abs(np.abs(a) - .62) - .1, np.abs(z) - .58)))
    c.d = d.astype(np.float32); m = forged(c, 900, 5)
    for s in (-1, 1):  # charged seams beside the keel
        q = [(math.sin(s * .34) * (1.12 + .1 * z), math.cos(.34) * (1.12 + .1 * z), z) for z in np.linspace(-.6, .66, 6)]; m = m + sweep(q, (.02, .05, .035, .05, .035, .02), 4, .75, 'spark')
    return m


def pauldron():  # a shoulder guard: three plates over each other, the outside looks along +y, up is z; about 1.4 wide
    c = Clay((-.95, -.75, -.95), (.95, 1.05, .95), .03); p = c.p; d = np.full(c.d.shape, 9., np.float32)
    for i, (low, r0, lift) in enumerate(((-.02, .66, .3), (-.36, .7, .06), (-.68, .7, -.2))):
        q = p - np.array([0, .02 + .04 * i, lift - .3], np.float32); rad = np.sqrt((q[..., 0] / 1.02) ** 2 + (q[..., 1] / .95) ** 2 + (q[..., 2] / .92) ** 2)
        shell = np.abs(rad - r0) - .05; edge = np.maximum(-(q[..., 1] - .02 - .1 * np.abs(q[..., 0])), -(p[..., 2] - low + .24 * (1 - np.abs(p[..., 0]) * 1.2))); top = p[..., 2] - low - .52
        lip = np.maximum(np.abs(rad - r0 - .03) - .06, np.abs(p[..., 2] - low + .24 * (1 - np.abs(p[..., 0]) * 1.2) - .05) - .05); lip = np.maximum(lip, -(q[..., 1] - .02 - .1 * np.abs(q[..., 0])))
        d = np.minimum(d, np.minimum(np.maximum(np.maximum(shell, edge), top if i else -9), lip))
    c.d = d.astype(np.float32); m = forged(c, 1000, 11)
    for x, h in ((-.3, .36), (0, .56), (.3, .36)): m = m + sweep([(x, .42, .34), (x * 1.15, .56, .42 + h * .4), (x * 1.2, .52, .4 + h)], (.075, .055, 0), 5, (.35, .55, .95), 'iron', flat=True) + ring(.4, .05, .085, .06, 7, (.6, .9, .9, .6), 'spark', (x, .44))
    return m


def drum():  # a barrel of dark wood, 1 across, its skin looks along +y
    n = 20; m = sweep([(0, y, 0) for y in (-.3, -.22, 0, .22, .3)], (.42, .475, .5, .475, .42), n, (.1, .17, .24, .19, .12), 'iron', flat=True)
    for y in (-.27, .27): m = m + sweep([(0, y - .035, 0), (0, y - .02, 0), (0, y + .02, 0), (0, y + .035, 0)], (.45, .495, .495, .45), n, (.4, .74, .8, .5), 'iron', flat=True)
    for y, s in ((-.3, -1), (.3, 1)):
        m = m + sweep([(0, y, 0), (0, y + s * .022, 0)], (.405, .385), n, (.46, .52), 'bone')
        for i in range(12): a = 2 * math.pi * i / 12; m = m + sweep([(math.cos(a) * .432, y - s * .005, math.sin(a) * .432), (math.cos(a) * .432, y + s * .045, math.sin(a) * .432)], (.03, .012), 5, (.5, .95), 'iron', flat=True)
    def stroke(points, y): return sweep([(x, y, z) for x, z in points], (.012, .05, .042, .036, 0), 4, .16, 'iron', squash=[(1, .16)] * 5)
    for k in range(3):  # three forks of lightning painted on the skin, they run round the middle
        a = 2 * math.pi * k / 3; c, s = math.cos(a), math.sin(a); z = [(x * c - y * s, x * s + y * c) for x, y in ((.05, .0), (.17, .11), (.09, .17), (.22, .22), (.2, .33))]
        m = m + stroke(z, .326) + stroke(z, -.326)
    return m


def limb(seed, twigs):
    """A piece of a bolt that stands still: hard edges like glass, from y = -.5 to y = .5, both ends in the middle."""
    r = np.random.default_rng(seed); n = 9; p = np.zeros((n, 3)); p[:, 1] = np.linspace(-.5, .5, n); p[1:-1, 1] += r.uniform(-.035, .035, n - 2)
    p[1:-1, 0], p[1:-1, 2] = r.uniform(-.075, .075, n - 2), r.uniform(-.045, .045, n - 2); m = sweep(p, [.034] + list(r.uniform(.03, .05, n - 2)) + [.034], 5, r.uniform(.72, .98, n), 'spark', flat=True)
    for i in r.choice(np.arange(1, n - 1), twigs, False):
        a = r.uniform(0, 2 * math.pi); out = np.array([math.cos(a), r.uniform(.5, 1.1), math.sin(a) * .8]); q = [p[i]]; long = r.uniform(.05, .085)
        for k in range(4):
            q.append(q[-1] + (out + r.normal(0, .5, 3)) * long * (1 - .12 * k))
            if k == 1 and r.random() < .6: e = q[-1]; w = out + r.normal(0, .8, 3); m = m + sweep([e, e + w * .05, e + w * .09 + r.normal(0, .015, 3)], (.011, .008, 0), 4, (.8, .6, .4), 'spark', flat=True)
        m = m + sweep(q, (.026, .019, .014, .008, 0), 4, (.9, .8, .65, .5, .35), 'spark', flat=True)
    return m


PARTS = {'StormRod': rod, 'StormBracer': bracer, 'StormPauldron': pauldron, 'StormDrum': drum, 'BoltLimbA': lambda: limb(4, 4), 'BoltLimbB': lambda: limb(19, 5), 'BoltLimbC': lambda: limb(33, 3)}

if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    x, count = 0., 0
    for name, f in PARTS.items():
        m = f(); o = publish(name, m, PALETTE); o.location.x = x; count += len(m.f); x += 2.4
        low, high = m.v.min(0), m.v.max(0); mid = (low + high) / 2; size = high - low
        print('OFFSET', f'\t{name} = Vector3.new({-mid[0]:.3f}, {mid[2]:.3f}, {mid[1]:.3f}),'); print('SIZE', name, *(f'{v:.4f}' for v in (size[0], size[2], size[1])))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
    print(OUT, count, 'triangles')
    if len(sys.argv) > 3:  # a look at all of them
        from mathutils import Vector
        s = bpy.context.scene; s.render.engine = 'CYCLES'; s.cycles.samples = 16; s.cycles.use_denoising = False; s.render.resolution_x, s.render.resolution_y = 1700, 400
        cam = bpy.data.objects.new('c', bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = 20
        sun = bpy.data.objects.new('s', bpy.data.lights.new('s', 'SUN')); sun.data.energy = 4; sun.rotation_euler = (math.radians(-50), math.radians(25), 0); s.collection.objects.link(sun)
        s.world = bpy.data.worlds.new('w'); s.world.color = (.25, .27, .32); s.view_settings.view_transform = 'Standard'
        cam.location = (8.4 - 9, 26, 12); cam.rotation_euler = (Vector((8.4, 0, 0)) - cam.location).to_track_quat('-Z', 'Y').to_euler(); s.render.filepath = sys.argv[3]; bpy.ops.render.render(write_still=True)
