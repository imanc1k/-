"""One file for Studio's 3D importer with the shapes of the atom ultimate and a card for every picture, so that one import uploads all of them.
python (with bpy) cube_set.py OUT.glb [cube | vortex | rocks | light | heroes | titan | pictures]   all if none is named; cube_place.luau takes them out of the place again"""
import sys
from pathlib import Path
import bpy

AURA = Path(__file__).resolve().parent.parent
SETS = {
    'cube': ('cube_frame', {'Cosmos': 'cube_cosmos', 'Glass': 'cube_glass', 'Galaxy': 'ult_galaxy', 'Burst': 'ult_burst'}),
    'vortex': ('vortex', {'Vortex': 'ult_vortex_4x4'}),
    'rocks': ('rocks', {}),
    'light': (None, {'Stream': 'fx_stream', 'Bolt': 'fx_bolt', 'BoltB': 'fx_bolt_b'}),
    'heroes': ('heroes', {}),
    'titan': ('titan', {}),
    'pictures': (None, {'Arm': 'demon_arm', 'Scales': 'scales', 'Chain': 'hell_chain', 'Vine': 'thorn_vine', 'Smoke': 'smoke_4x4', 'Splash': 'splash_4x4', 'Arc': 'arc_4x4', 'Blast': 'blast_4x4',
        'Flame': 'flame_4x4', 'Wisp': 'wisp_4x4', 'Twister': 'twister_4x4', 'Swirl': 'swirl', 'Slash': 'slash', 'Rune': 'rune_4x4', 'Pool': 'blood_pool', 'CrackWhite': 'crack_white', 'Puddle': 'puddle',
        'Claw': 'claw', 'Bubble': 'bubble', 'Feather': 'feather', 'Star': 'star', 'Halo': 'halo', 'Wasp': 'wasp', 'Eclipse': 'eclipse', 'Rift': 'rift', 'Hole': 'black_hole', 'WhichWay': 'which_way',
        'SealDemon': 'circle_demon', 'SealBolt': 'circle_bolt', 'SealWater': 'circle_water', 'SealEarth': 'circle_earth', 'SealWind': 'circle_wind', 'SealLight': 'circle_light', 'SealPoison': 'circle_poison', 'SealTitan': 'circle_titan'}),
}
out = next(a for a in sys.argv if a.endswith('.glb'))
wanted = [name for name in SETS if name in sys.argv] or list(SETS)
bpy.ops.wm.read_factory_settings(use_empty=True)
pictures = {}
for name in wanted:
    model, cards = SETS[name]
    if model: bpy.ops.import_scene.gltf(filepath=str(AURA / f'models/{model}.glb'))
    pictures |= cards
for i, (name, file) in enumerate(pictures.items()):
    bpy.ops.mesh.primitive_plane_add(size=2, location=(3 + 3 * i, 3, 0), rotation=(1.5708, 0, 0))
    card = bpy.context.object
    card.name = card.data.name = 'Card' + name
    material = bpy.data.materials.new('Card' + name)
    material.use_nodes = True
    material.surface_render_method = 'BLENDED'
    nodes, links = material.node_tree.nodes, material.node_tree.links
    picture = nodes.new('ShaderNodeTexImage')
    picture.image = bpy.data.images.load(str(AURA / f'textures/{file}.png'))
    links.new(picture.outputs['Color'], nodes['Principled BSDF'].inputs['Base Color'])
    links.new(picture.outputs['Alpha'], nodes['Principled BSDF'].inputs['Alpha'])
    card.data.materials.append(material)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_apply=True)
print(out, [o.name for o in bpy.data.objects])
