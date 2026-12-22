"""Three broken stones for everything that is torn out of the floor: chunks cut by flat planes, with narrow bright edges.
python (with bpy) rock_meshes.py [OUT.glb]. A stone fits a box of 1 x 1 x 1: the game stretches it."""
import math, random, sys
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

OUT = sys.argv[-1] if sys.argv[-1].endswith('.glb') else str(Path(__file__).resolve().parent.parent / 'models/rocks.glb')
# name, seed, how many cuts, how deep they go (share of the way to the corner of the box), how much narrower it gets towards the top
ROCKS = {'RockA': (6, 15, (.62, .98), .62), 'RockB': (12, 19, (.6, .92), .1), 'RockC': (31, 14, (.58, .95), .35)}

def cut(mesh, normal, far):
    bmesh.ops.bisect_plane(mesh, geom=mesh.verts[:] + mesh.edges[:] + mesh.faces[:], plane_co=normal * far, plane_no=normal, clear_outer=True)
    rim = [e for e in mesh.edges if e.is_boundary]
    if rim: bmesh.ops.contextual_create(mesh, geom=rim)
    bmesh.ops.remove_doubles(mesh, verts=mesh.verts[:], dist=.004)

bpy.ops.wm.read_factory_settings(use_empty=True)
for number, (name, (seed, cuts, depth, point)) in enumerate(ROCKS.items()):
    dice, mesh = random.Random(seed), bmesh.new()
    bmesh.ops.create_cube(mesh, size=1)
    aside = Vector((dice.uniform(-.2, .2), dice.uniform(-.2, .2), 0)) * point
    for v in mesh.verts:
        if v.co.z > 0: v.co = Vector((v.co.x * (1 - point), v.co.y * (1 - point), v.co.z)) + aside
    for i in range(cuts):
        z = 1 - 2 * (i + .5) / cuts  # evenly round the stone, then shaken
        flat, angle = max(1 - z * z, 0) ** .5, i * 2.4
        way = Vector((flat * math.cos(angle), flat * math.sin(angle), z)) + Vector([dice.uniform(-.35, .35) for _ in range(3)])
        way.normalize()
        reach = max(way.dot(v.co) for v in mesh.verts)  # as far as the stone goes in this direction
        cut(mesh, way, reach * dice.uniform(*depth))
    bmesh.ops.dissolve_limit(mesh, angle_limit=.06, verts=mesh.verts[:], edges=mesh.edges[:])
    bmesh.ops.bevel(mesh, geom=mesh.edges[:], offset=.012, segments=1, affect='EDGES', clamp_overlap=True)
    bmesh.ops.triangulate(mesh, faces=mesh.faces[:])
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces[:])
    low, high = (Vector([f(v.co[i] for v in mesh.verts) for i in range(3)]) for f in (min, max))
    for v in mesh.verts: v.co = Vector([(v.co[i] - (low[i] + high[i]) / 2) / (high[i] - low[i]) for i in range(3)])
    data = bpy.data.meshes.new(name)
    mesh.to_mesh(data)
    print(name, len(data.vertices), 'points', len(data.polygons), 'faces')
    stone = bpy.data.objects.new(name, data)
    stone.location.x = number * 1.6
    bpy.context.collection.objects.link(stone)
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True)
print(OUT)
