"""The ribbons of light in the atom vortex: three shells of bands that wind up a funnel, every shell one mesh for a neon MeshPart.
python (with bpy) vortex_meshes.py [OUT.glb]. A shell fits a box of 1 x 1 x 1: the game stretches it to the funnel."""
import math, random, sys
from pathlib import Path
import bpy
import bmesh
from mathutils import Vector

OUT = sys.argv[-1] if sys.argv[-1].endswith('.glb') else str(Path(__file__).resolve().parent.parent / 'models/vortex.glb')
TOP = .42  # radius up there in heights of the funnel, the same curve as in vortex_texture.py
def radius(h): return .085 + .045 * h + .27 * h ** 2.1
def turn(h): return 9.5 * h ** .72

# name, bands, width, how far out, how much of the height one band takes, threads beside every band
SHELLS = {'VortexPale': (7, .010, .96, .62, 2), 'VortexMain': (6, .034, 1.02, .74, 1), 'VortexDeep': (5, .062, 1.12, .8, 0)}
bpy.ops.wm.read_factory_settings(use_empty=True)
for number, (name, (bands, width, out, share, threads)) in enumerate(SHELLS.items()):
    dice, mesh = random.Random(number + 3), bmesh.new()
    def band(start, low, high, wide, far):
        rows, count = [], 44
        for i in range(count + 1):
            k = i / count
            h = low + (high - low) * k
            a, r = start + turn(h), radius(h) * far
            def spot(h, extra=0.):  # on the funnel; Blender's Z is up, the game turns Y to the other side of it
                q, s = start + turn(max(h, 0)), radius(max(h, 0)) * far + extra
                return Vector((math.cos(q) * s, -math.sin(q) * s, h))
            here, ahead = spot(h), spot(h + .004) - spot(h - .004)
            ahead.normalize()
            normal = Vector((math.cos(a), -math.sin(a), 0))
            across = ahead.cross(normal).normalized()
            normal = across.cross(ahead).normalized()
            taper = math.sin(math.pi * min(k * 1.02, 1)) ** .55 * (.35 + .65 * k)  # pointed at both ends, broad towards the top
            w, t = wide * taper + .0006, (wide * .16 + .0016) * taper + .0004
            rows.append([mesh.verts.new(here + across * w / 2), mesh.verts.new(here + normal * t), mesh.verts.new(here - across * w / 2), mesh.verts.new(here - normal * t)])
        for p, q in zip(rows, rows[1:]):
            for j in range(4): mesh.faces.new((p[j], p[(j + 1) % 4], q[(j + 1) % 4], q[j]))
        mesh.faces.new(rows[0][::-1]); mesh.faces.new(rows[-1])
    for i in range(bands):
        start, low = i / bands * 2 * math.pi + dice.uniform(-.25, .25), (0 if i % 2 == 0 else dice.uniform(.08, 1 - share))
        high = min(low + share * dice.uniform(.85, 1.15), 1)
        band(start, low, high, width * dice.uniform(.75, 1.3), out * dice.uniform(.95, 1.05))
        for j in range(threads): band(start + .16 * (j + 1), low + .05 * (j + 1), high - .06 * dice.random(), width * .4, out * dice.uniform(.97, 1.08))
    for at in ((TOP * 1.2, TOP * 1.2, 0), (-TOP * 1.2, -TOP * 1.2, 1)):  # two specks hold the box: every shell gets the same size
        a, b, c = (mesh.verts.new(Vector(at) + Vector(d)) for d in ((0, 0, 0), (.0015, 0, 0), (0, .0015, 0)))
        mesh.faces.new((a, b, c))
    bmesh.ops.recalc_face_normals(mesh, faces=mesh.faces)
    bmesh.ops.triangulate(mesh, faces=mesh.faces)
    data = bpy.data.meshes.new(name)
    mesh.to_mesh(data)
    print(name, len(data.polygons), 'triangles')
    item = bpy.data.objects.new(name, data)
    bpy.context.collection.objects.link(item)
    item.location.x = number * 1.5
bpy.ops.export_scene.gltf(filepath=OUT, export_format='GLB', export_apply=True)
