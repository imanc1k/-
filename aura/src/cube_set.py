"""One file for Studio's 3D importer: the frame of the glass cube and a card for every new picture, so that one import uploads all of them.
python (with bpy) cube_set.py OUT.glb"""
import sys
from pathlib import Path
import bpy

AURA = Path(__file__).resolve().parent.parent
PICTURES = {'Cosmos': 'cube_cosmos', 'Glass': 'cube_glass', 'Galaxy': 'ult_galaxy', 'Burst': 'ult_burst'}
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(AURA / 'models/cube_frame.glb'))
for i, (name, file) in enumerate(PICTURES.items()):
    bpy.ops.mesh.primitive_plane_add(size=2, location=(3 + 3 * i, 0, 0), rotation=(1.5708, 0, 0))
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
bpy.ops.export_scene.gltf(filepath=sys.argv[-1], export_format='GLB', export_apply=True)
