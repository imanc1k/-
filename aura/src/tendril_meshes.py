"""The tendrils on the demon's back: a smooth skin like wet glass and the bright liquid in it, each a straight tube with a row of bones that the game bends. python (with bpy) tendril_meshes.py OUT.glb PALETTE.png [ROW]
Up is z (in the game y): the root is at 0, the point at LONG. ROW: the row of the palette in sculpt.py. Import by itself through Studio, the bones have to come along."""
import sys, math
import numpy as np
sys.path.insert(0, __file__.rsplit('/', 1)[0])
from sculpt import *
import bpy

OUT, PALETTE = sys.argv[1:3]
ROW = sys.argv[3] if len(sys.argv) > 3 else 'night'
LONG = 7.  # the great one is twice as long and has 26 bones instead of 14


def thick(t, r):  # swells a little after the root, then runs out into a claw
    return r * (.72 + .4 * smooth(0, .3, t)) * (1 - smooth(.22, 1.04, t)) ** .8 * (t < .999)
def skin(r, long=LONG, sides=16, rings=34):  # dark, with two painted streaks of light along it: they show on every device, whatever its lamps do
    t = np.linspace(0, 1, rings) ** .92
    shine = np.array([0, .12, .68, .16, 0, 0, -.06, 0, .08, .4, .1, 0, -.06, -.06, 0, 0])
    tone = .32 + .2 * smooth(.72, 1, t)[:, None] + shine[None] * (smooth(.03, .14, t) * (1 - .5 * smooth(.8, 1, t)))[:, None]
    m = sweep(np.column_stack([0 * t, 0 * t, t * long]), thick(t, r), sides, .3, ROW)
    m.uv[:rings * sides, 0] = .012 + .976 * np.clip(tone, 0, 1).ravel()
    return m
def core(r, long=LONG, rings=30):  # lumps of light that never quite touch the skin
    t = np.linspace(.0, .95, rings); k = .3 + .12 * np.sin(t * 23) + .07 * np.sin(t * 41 + 1)
    return sweep(np.column_stack([.22 * r * np.sin(t * 17), .22 * r * np.cos(t * 13), t * long]), thick(t, r) * k * (t < .94), 8, .7, ROW)


PARTS = {'FiendCoil': lambda: skin(.5), 'FiendCoilCore': lambda: core(.5), 'FiendLash': lambda: skin(.33), 'FiendLashCore': lambda: core(.33),
         'FiendGreat': lambda: skin(.85, 14., rings=56), 'FiendGreatCore': lambda: core(.85, 14., 52)}
if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    palette(PALETTE)
    for i, (name, f) in enumerate(PARTS.items()):
        BONES, long = (26, 14.) if 'Great' in name else (14, LONG); at = np.linspace(0, long, BONES)
        m = f(); o = publish(name, m, PALETTE)
        rig = bpy.data.objects.new(name + 'Rig', bpy.data.armatures.new(name + 'Rig')); bpy.context.collection.objects.link(rig)
        bpy.context.view_layer.objects.active = rig; bpy.ops.object.mode_set(mode='EDIT')
        for n, z in enumerate(at): b = rig.data.edit_bones.new(f'{name}Joint{n + 1:02}'); b.head, b.tail = (0, 0, z), (0, 0, z + .3)
        bpy.ops.object.mode_set(mode='OBJECT')
        place = np.clip(m.v[:, 2] / long * (BONES - 1), 0, BONES - 1)
        for n in range(BONES):
            group = o.vertex_groups.new(name=f'{name}Joint{n + 1:02}'); w = np.clip(1 - np.abs(place - n), 0, 1)
            for k in np.nonzero(w > .001)[0]: group.add([int(k)], float(w[k]), 'REPLACE')
        o.modifiers.new('Rig', 'ARMATURE').object = rig; o.parent = rig; rig.location.x = i * 3
        size = m.v.max(0) - m.v.min(0); print('SIZE', name, len(m.f), *(f'{v:.4f}' for v in (size[0], size[2], size[1])))
    bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_yup=True, export_animations=False)
