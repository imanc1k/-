"""The pets as meshes for the game: every piece that moves by itself (body, head, wings, tail, what floats around) is one mesh, all share one small picture.
python (with bpy) pet_meshes.py OUT.glb PALETTE.png     prints the lines of PetData.PIECES and PetData.EGGS"""
import sys, collections, bpy
sys.path.insert(0, __file__.rsplit('/', 1)[0])
import pet_shapes
from pet_kit import CELLS

OUT, PALETTE = sys.argv[1:3]
SIZE, WIDE, HIGH = 512, 16, 64  # the picture, and one column of it with a pair of colours
SLOTS = dict(leg='Body', arm='Body', body='Body', scarf='Body', head='Head', tail='Tail', orbit='Float', wind='Float', bubbles='Float', spark='Float', bolt='Float', low='Low', top='Top')
bpy.ops.wm.read_factory_settings(use_empty=True)

def pieces(root):
    out = collections.OrderedDict()
    for o in root.objs:
        name = SLOTS.get(o['slot']) or ('WingL' if o['side'] > 0 else 'WingR')
        pivot = tuple(o['pivot']) if name not in ('Body', 'Float') else (0, 0, .9 if name == 'Float' else 0)
        out.setdefault(name, (pivot, []))[1].append(o)
    return out

material = bpy.data.materials.new('pets'); material.use_nodes = True
made, spots = [], []
def make(pet, root):
    lines = []
    for slot, (pivot, objs) in pieces(root).items():
        v, f, uv = [], [], []
        for o in objs:
            start = len(v); v += [tuple(o.matrix_world @ p.co) for p in o.data.vertices]
            f += [[start + i for i in p.vertices] for p in o.data.polygons]; uv += [tuple(l.uv) for l in o.data.uv_layers[0].data]
            bpy.data.objects.remove(o)
        low, high = [min(p[i] for p in v) for i in range(3)], [max(p[i] for p in v) for i in range(3)]
        mid = [(a + b) / 2 for a, b in zip(low, high)]
        name = 'Pet' + pet[0].upper() + pet[1:] + slot
        me = bpy.data.meshes.new(name); me.from_pydata([[p[i] - mid[i] for i in range(3)] for p in v], [], f)
        layer = me.uv_layers.new(name='UVMap')
        for l, (cell, k) in zip(layer.data, uv):
            c = round(cell); l.uv = ((c % (SIZE // WIDE) + .5) * WIDE / SIZE, (c // (SIZE // WIDE) * HIGH + 8 + k * (HIGH - 16)) / SIZE)
        me.materials.append(material); o = bpy.data.objects.new(name, me); o.location = (len(made) * 4, 0, 0); bpy.context.collection.objects.link(o)
        made.append(sum(len(p) - 2 for p in f))
        # the importer of Studio turns the model: (x, y, z) of Blender becomes (-x, z, y), the pets look along -Z there
        at, off = pivot, [m - p for m, p in zip(mid, pivot)]
        lines.append(f'{slot} = {{ Vector3.new({-at[0]:.3f}, {at[2]:.3f}, {at[1]:.3f}), Vector3.new({-off[0]:.3f}, {off[2]:.3f}, {off[1]:.3f}) }}')
    return lines

for pet, build in pet_shapes.PETS.items():
    before = sum(made); print(f'\t{pet} = {{ ' + ', '.join(make(pet, build())) + ' },', '--', sum(made) - before, 'triangles')
for name, rare in (('EggCoin', False), ('EggShard', True)): print(f'\t{name} = {{ ' + ', '.join(make(name, pet_shapes.egg(rare))) + ' },')

assert len(CELLS) <= (SIZE // WIDE) * (SIZE // HIGH), len(CELLS)
image = bpy.data.images.new('pets', SIZE, SIZE); pixels = [1.] * (SIZE * SIZE * 4)
srgb = lambda x: 12.92 * x if x <= .0031308 else 1.055 * x ** (1 / 2.4) - .055
for (a, b), c in CELLS.items():
    x0, y0 = c % (SIZE // WIDE) * WIDE, c // (SIZE // WIDE) * HIGH
    for y in range(HIGH):
        k = min(1, max(0, (y - 8) / (HIGH - 16))); q = [srgb(p + (r - p) * k) for p, r in zip(a, b)]
        for x in range(WIDE): i = ((y0 + y) * SIZE + x0 + x) * 4; pixels[i:i + 3] = q
image.pixels = pixels; image.filepath_raw = PALETTE; image.file_format = 'PNG'; image.save()
node = material.node_tree.nodes.new('ShaderNodeTexImage'); node.image = bpy.data.images.load(PALETTE)
material.node_tree.links.new(node.outputs['Color'], material.node_tree.nodes['Principled BSDF'].inputs['Base Color'])
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True, export_yup=True)
print('--', len(made), 'pieces', sum(made), 'triangles', len(CELLS), 'colours')
